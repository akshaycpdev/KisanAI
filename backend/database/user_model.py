"""
SQLAlchemy model for farmer accounts, using the same Base/engine as the
rest of the app (see database/database.py — Base.metadata.create_all is
already called on startup in main.py, so this table is created
automatically the first time the app boots with this model imported).

Password handling: only a bcrypt HASH is ever written to password_hash
(see api/auth.py) — the plaintext password is never stored or logged.
"""

from sqlalchemy import Column, DateTime, Integer, String
from sqlalchemy.sql import func

from database.database import Base


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)
    phone = Column(String, nullable=False)
    password_hash = Column(String, nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    # --- Forgot-password flow ---
    # A 6-digit OTP-style code, hashed the same way as the password (never
    # stored or emailed in plaintext-at-rest) plus its expiry. Both are
    # cleared out again once the code is used or superseded by a newer
    # request, so a stale code never lingers as a live credential.
    reset_code_hash = Column(String, nullable=True)
    reset_code_expires_at = Column(DateTime(timezone=True), nullable=True)
