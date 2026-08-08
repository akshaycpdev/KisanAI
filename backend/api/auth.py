"""
Register / login endpoints for KISANAI farmers, backed by the same
PostgreSQL database as the rest of the app (via SQLAlchemy's Session,
not a separate SQLite file — Render's filesystem is ephemeral, so a
local SQLite file would lose every registered farmer on the next
deploy/restart).

POST /auth/register  { name, email, phone, password } -> user (no password back)
POST /auth/login      { email, password }              -> user (no password back)

Passwords are hashed with bcrypt (via passlib) before they ever touch the
database — only the hash is stored, never the plaintext password. Email is
stored lower-cased so lookups on login are case-insensitive.

Wire this into main.py the same way the other routers are wired:

    from api.auth import router as auth_router
    app.include_router(auth_router)

Requires: pip install passlib[bcrypt] email-validator
"""

import secrets
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException
from passlib.context import CryptContext
from sqlalchemy.orm import Session

from database.database import SessionLocal
from database.user_model import User
from models.user_schema import (
    ForgotPasswordRequest,
    MessageResponse,
    ResetPasswordRequest,
    UserLogin,
    UserOut,
    UserRegister,
)
from services.email_service import send_password_reset_code

router = APIRouter(prefix="/auth", tags=["auth"])

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

# How long a reset code stays valid after it's requested.
RESET_CODE_TTL = timedelta(minutes=15)

# Generic response used for forgot-password regardless of whether the email
# is registered — this is the same "don't reveal which emails exist"
# principle already used for login's error message.
_FORGOT_PASSWORD_GENERIC_MESSAGE = (
    "If an account exists for that email, a reset code has been sent."
)


def get_db():
    """Per-request DB session, closed automatically when the request ends."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


@router.post("/register", response_model=UserOut, status_code=201)
def register(user: UserRegister, db: Session = Depends(get_db)):
    email = user.email.lower().strip()

    existing = db.query(User).filter(User.email == email).first()
    if existing is not None:
        raise HTTPException(
            status_code=400,
            detail="An account with this email already exists.",
        )

    new_user = User(
        name=user.name.strip(),
        email=email,
        phone=user.phone.strip(),
        password_hash=pwd_context.hash(user.password),
    )
    db.add(new_user)
    db.commit()
    db.refresh(new_user)

    return UserOut(id=new_user.id, name=new_user.name, email=new_user.email, phone=new_user.phone)


@router.post("/login", response_model=UserOut)
def login(credentials: UserLogin, db: Session = Depends(get_db)):
    email = credentials.email.lower().strip()
    user = db.query(User).filter(User.email == email).first()

    if user is None or not pwd_context.verify(credentials.password, user.password_hash):
        # Deliberately the same error for "no such user" and "wrong
        # password" so a caller can't use this endpoint to discover
        # which emails are registered.
        raise HTTPException(status_code=401, detail="Invalid email or password.")

    return UserOut(id=user.id, name=user.name, email=user.email, phone=user.phone)


@router.post("/forgot-password", response_model=MessageResponse)
def forgot_password(payload: ForgotPasswordRequest, db: Session = Depends(get_db)):
    """
    Emails a 6-digit reset code if the address is registered. Always
    returns the same generic message either way, so this endpoint can't be
    used to check which emails have accounts (same reasoning as /login).
    """
    email = payload.email.lower().strip()
    user = db.query(User).filter(User.email == email).first()

    if user is not None:
        code = f"{secrets.randbelow(1_000_000):06d}"
        user.reset_code_hash = pwd_context.hash(code)
        user.reset_code_expires_at = datetime.now(timezone.utc) + RESET_CODE_TTL
        db.commit()

        send_password_reset_code(to_email=user.email, code=code)

    return MessageResponse(message=_FORGOT_PASSWORD_GENERIC_MESSAGE)


@router.post("/reset-password", response_model=MessageResponse)
def reset_password(payload: ResetPasswordRequest, db: Session = Depends(get_db)):
    """Verifies the emailed code and, if valid and unexpired, sets the new password."""
    email = payload.email.lower().strip()
    user = db.query(User).filter(User.email == email).first()

    invalid_code_error = HTTPException(status_code=400, detail="Invalid or expired reset code.")

    if user is None or user.reset_code_hash is None or user.reset_code_expires_at is None:
        raise invalid_code_error

    expires_at = user.reset_code_expires_at
    if expires_at.tzinfo is None:
        expires_at = expires_at.replace(tzinfo=timezone.utc)
    if datetime.now(timezone.utc) > expires_at:
        raise invalid_code_error

    if not pwd_context.verify(payload.code, user.reset_code_hash):
        raise invalid_code_error

    user.password_hash = pwd_context.hash(payload.new_password)
    # Burn the code immediately so it can't be reused, whether by the
    # legitimate user retrying or anyone else who saw the email.
    user.reset_code_hash = None
    user.reset_code_expires_at = None
    db.commit()

    return MessageResponse(message="Password reset successfully. You can now log in.")
