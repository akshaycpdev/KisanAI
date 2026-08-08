"""
Register / login endpoints for KISANAI farmers.

POST /auth/register  { name, email, phone, password } -> user (no password back)
POST /auth/login      { email, password }              -> user (no password back)

Passwords are hashed with bcrypt (via passlib) before they ever touch the
database — only the hash is stored, never the plaintext password. Email is
stored lower-cased so lookups on login are case-insensitive.

Wire this into your app the same way the other routers are wired in
main.py, e.g.:

    from api import auth
    app.include_router(auth.router)

Requires: pip install passlib[bcrypt] email-validator
"""

from fastapi import APIRouter, HTTPException
from passlib.context import CryptContext

from database.auth_db import get_connection, init_auth_db
from models.user_schema import UserLogin, UserOut, UserRegister

router = APIRouter(prefix="/auth", tags=["auth"])

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

# Make sure the users table exists as soon as this module is imported,
# same idea as SchemeService reading its json file lazily — no separate
# migration step needed for a fresh clone of the project.
init_auth_db()


@router.post("/register", response_model=UserOut, status_code=201)
def register(user: UserRegister):
    conn = get_connection()
    try:
        email = user.email.lower().strip()

        existing = conn.execute(
            "SELECT id FROM users WHERE email = ?", (email,)
        ).fetchone()
        if existing is not None:
            raise HTTPException(
                status_code=400,
                detail="An account with this email already exists.",
            )

        password_hash = pwd_context.hash(user.password)

        cursor = conn.execute(
            "INSERT INTO users (name, email, phone, password_hash) "
            "VALUES (?, ?, ?, ?)",
            (user.name.strip(), email, user.phone.strip(), password_hash),
        )
        conn.commit()

        return UserOut(
            id=cursor.lastrowid,
            name=user.name.strip(),
            email=email,
            phone=user.phone.strip(),
        )
    finally:
        conn.close()


@router.post("/login", response_model=UserOut)
def login(credentials: UserLogin):
    conn = get_connection()
    try:
        row = conn.execute(
            "SELECT id, name, email, phone, password_hash FROM users WHERE email = ?",
            (credentials.email.lower().strip(),),
        ).fetchone()

        if row is None or not pwd_context.verify(credentials.password, row["password_hash"]):
            # Deliberately the same error for "no such user" and "wrong
            # password" so a caller can't use this endpoint to discover
            # which emails are registered.
            raise HTTPException(status_code=401, detail="Invalid email or password.")

        return UserOut(id=row["id"], name=row["name"], email=row["email"], phone=row["phone"])
    finally:
        conn.close()
