from sqlalchemy import create_engine
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker, Session
from geoalchemy2 import Geometry
import os
from dotenv import load_dotenv

load_dotenv()

# Database URL - uses SQLite for development, PostgreSQL for production
# Set DATABASE_URL environment variable to use PostgreSQL
DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "sqlite:///./saferoute.db"
)

engine = create_engine(
    DATABASE_URL,
    connect_args={"check_same_thread": False} if "sqlite" in DATABASE_URL else {}
)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

def get_db() -> Session:
    """
    Dependency injection for database sessions.
    Used in FastAPI endpoints to get a DB session.
    """
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

def init_db():
    """Initialize database tables."""
    # Only create PostGIS extension for PostgreSQL
    if "postgresql" in DATABASE_URL:
        with engine.connect() as conn:
            conn.execute("CREATE EXTENSION IF NOT EXISTS postgis")
            conn.commit()
    
    # Create tables
    Base.metadata.create_all(bind=engine)
    print("✅ Database initialized successfully")
