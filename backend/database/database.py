import logging

from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base, sessionmaker

from config import settings

logger = logging.getLogger("agriai.database")

# PostgreSQL connection string, e.g.:
# postgresql://<user>:<password>@<host>:5432/<database_name>
DATABASE_URL = settings.DATABASE_URL

if DATABASE_URL.startswith("sqlite"):
    # Safety net: this backend is designed to run on PostgreSQL (see
    # docker-compose.yml / pgAdmin). If DATABASE_URL ever resolves to a
    # sqlite:// URL (e.g. a stale/misconfigured .env), fail loudly instead
    # of silently writing datasets to a local .db file again.
    raise RuntimeError(
        "DATABASE_URL is pointing at SQLite (%r). This project stores all "
        "data in PostgreSQL. Fix DATABASE_URL in your .env, e.g.:\n"
        "  DATABASE_URL=postgresql://agriai:<password>@localhost:5432/agriai"
        % DATABASE_URL
    )

engine = create_engine(
    DATABASE_URL,
    pool_pre_ping=True,  # detect/replace dead connections instead of failing silently
)

SessionLocal = sessionmaker(
    autocommit=False,
    autoflush=False,
    bind=engine
)

Base = declarative_base()


def check_db_connection() -> bool:
    """Verify we can actually reach PostgreSQL. Called on app startup."""
    from sqlalchemy import text

    try:
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
        logger.info("[database] Connected to PostgreSQL at %s", engine.url)
        return True
    except Exception as exc:
        logger.error(
            "[database] Could NOT connect to PostgreSQL (%s). "
            "Datasets will NOT be saved until this is fixed. "
            "Is the Postgres container/service running? Check DATABASE_URL in .env.",
            exc,
        )
        return False