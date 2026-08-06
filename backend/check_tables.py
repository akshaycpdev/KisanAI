"""
Diagnostic: list tables that exist in the PostgreSQL database
(the same DATABASE_URL used by the running app / config.py).

Run this instead of poking at agriai.db - that file is a leftover
from before the project switched to PostgreSQL and is no longer
used by the app.
"""
from sqlalchemy import inspect
from database.database import engine

inspector = inspect(engine)
tables = inspector.get_table_names()
print(f"Connected to: {engine.url}")
print("Tables in PostgreSQL:", tables)
