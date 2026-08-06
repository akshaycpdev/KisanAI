"""
Diagnostic: print row counts / sample rows from each table in PostgreSQL
(the same DATABASE_URL used by the running app / config.py).

Run this instead of poking at agriai.db - that file is a leftover
from before the project switched to PostgreSQL and is no longer
used by the app.
"""
from sqlalchemy import text
from database.database import engine

TABLES = [
    "prediction_history",
    "severity_history",
    "scheme_queries",
    "market_queries",
    "fertilizer_queries",
    "chat_history",
]

print(f"Connected to: {engine.url}\n")

with engine.connect() as conn:
    for table in TABLES:
        try:
            rows = conn.execute(text(f"SELECT * FROM {table}")).fetchall()
            print(f"{table} -> {len(rows)} row(s)")
            for r in rows[:5]:
                print("   ", r)
        except Exception as exc:
            print(f"{table} -> ERROR: {exc}")
