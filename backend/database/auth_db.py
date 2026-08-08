"""
SQLite storage for farmer accounts (register/login).

This mirrors the pattern already used elsewhere in the KISANAI backend
(see services/scheme_service.py reading from a `data/` folder, and the
various api/*.py modules calling into `database.crud`). If your project
already has a `database/db.py` with a shared `get_connection()`, prefer
merging the `users` table creation below into that file's init function
instead of keeping this as a second, separate connection helper.

Password handling: only a bcrypt HASH is ever written to the `users`
table (see api/auth.py) — the plaintext password is never stored or
logged.
"""

import os
import sqlite3

# backend/data/kisanai.db  (sits next to schemes.json etc.)
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_PATH = os.path.join(BASE_DIR, "data", "kisanai.db")


def get_connection() -> sqlite3.Connection:
    os.makedirs(os.path.dirname(DB_PATH), exist_ok=True)
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    # Enforce the UNIQUE(email) constraint below on every connection.
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


def init_auth_db() -> None:
    """Create the users table if it doesn't already exist. Safe to call
    on every app startup (e.g. from main.py)."""
    conn = get_connection()
    try:
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS users (
                id            INTEGER PRIMARY KEY AUTOINCREMENT,
                name          TEXT NOT NULL,
                email         TEXT NOT NULL UNIQUE,
                phone         TEXT NOT NULL,
                password_hash TEXT NOT NULL,
                created_at    TEXT NOT NULL DEFAULT (datetime('now'))
            )
            """
        )
        conn.commit()
    finally:
        conn.close()
