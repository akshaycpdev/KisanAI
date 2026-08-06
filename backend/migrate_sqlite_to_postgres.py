"""
One-time migration: copy any existing rows from the old local
agriai.db (SQLite) into PostgreSQL, then you can safely delete agriai.db.

This exists because earlier versions of this project saved data to
SQLite before it was switched over to PostgreSQL. Run this ONCE after
setting up Postgres (docker-compose up -d db && python create_db.py)
to avoid losing your existing chat/market/scheme/fertilizer history.

Usage:
    python migrate_sqlite_to_postgres.py
"""
import sqlite3
from datetime import datetime
from pathlib import Path

from database.database import SessionLocal, engine, Base
from database.models import (
    ChatHistory,
    PredictionHistory,
    SeverityHistory,
    SchemeQuery,
    MarketQuery,
    FertilizerQuery,
)

SQLITE_PATH = Path(__file__).resolve().parent / "agriai.db"

TABLE_TO_MODEL = {
    "chat_history": ChatHistory,
    "prediction_history": PredictionHistory,
    "severity_history": SeverityHistory,
    "scheme_queries": SchemeQuery,
    "market_queries": MarketQuery,
    "fertilizer_queries": FertilizerQuery,
}


def migrate():
    if not SQLITE_PATH.exists():
        print(f"No agriai.db found at {SQLITE_PATH} - nothing to migrate.")
        return

    # Make sure Postgres tables exist first.
    Base.metadata.create_all(bind=engine)

    con = sqlite3.connect(SQLITE_PATH)
    con.row_factory = sqlite3.Row

    db = SessionLocal()
    total_migrated = 0
    try:
        for table, model in TABLE_TO_MODEL.items():
            try:
                rows = con.execute(f"SELECT * FROM {table}").fetchall()
            except sqlite3.OperationalError:
                # table doesn't exist in this sqlite file - skip
                continue

            migrated_this_table = 0
            for row in rows:
                data = dict(row)
                data.pop("id", None)  # let Postgres assign new primary keys

                created_at = data.get("created_at")
                if isinstance(created_at, str):
                    try:
                        data["created_at"] = datetime.fromisoformat(created_at)
                    except ValueError:
                        data.pop("created_at", None)  # let DB default fill it in

                db.add(model(**data))
                migrated_this_table += 1

            db.commit()
            total_migrated += migrated_this_table
            print(f"{table}: migrated {migrated_this_table} row(s)")
    finally:
        db.close()
        con.close()

    print(f"\nDone. Migrated {total_migrated} total row(s) into PostgreSQL.")
    print("Verify in pgAdmin, then you can delete agriai.db.")


if __name__ == "__main__":
    migrate()
