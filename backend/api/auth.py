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

from fastapi import APIRouter, Depends, HTTPException
from passlib.context import CryptContext
from sqlalchemy.orm import Session

from database.database import SessionLocal
from database.user_model import User
from models.user_schema import UserLogin, UserOut, UserRegister

router = APIRouter(prefix="/auth", tags=["auth"])

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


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
