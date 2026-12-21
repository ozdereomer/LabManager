
import os

from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.database_tls import tls_connect_args

DATABASE_URL = os.getenv("DATABASE_URL")

if not DATABASE_URL:
    raise RuntimeError("DATABASE_URL environment variable is missing")

engine = create_engine(
    DATABASE_URL,
    connect_args=tls_connect_args(DATABASE_URL),
    pool_pre_ping=True
)

SessionLocal = sessionmaker(
    autocommit=False,
    autoflush=False,
    bind=engine
)


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
