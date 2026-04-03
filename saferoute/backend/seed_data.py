"""
Seed script to populate initial hotspot data into the database.
Run this after initializing the database.
"""
from database import SessionLocal, init_db
from models import Hotspot
from geoalchemy2 import Geometry
from sqlalchemy import text
from datetime import datetime
import uuid

MOCK_HOTSPOTS = [
    {
        "name": "Downtown District",
        "description": "Moderate risk area with street activity",
        "latitude": 37.7749,
        "longitude": -122.4194,
        "incident_count": 12,
        "risk_level": 0.6,
    },
    {
        "name": "Market Square",
        "description": "High risk area with reported incidents",
        "latitude": 37.7849,
        "longitude": -122.4294,
        "incident_count": 25,
        "risk_level": 0.85,
    },
    {
        "name": "Park Zone",
        "description": "Low risk residential area",
        "latitude": 37.7649,
        "longitude": -122.4094,
        "incident_count": 3,
        "risk_level": 0.2,
    },
    {
        "name": "Industrial Hub",
        "description": "Moderate-high risk area with limited lighting",
        "latitude": 37.7549,
        "longitude": -122.3994,
        "incident_count": 18,
        "risk_level": 0.7,
    },
    {
        "name": "Transit Station",
        "description": "High traffic, moderate risk",
        "latitude": 37.7900,
        "longitude": -122.4000,
        "incident_count": 14,
        "risk_level": 0.65,
    },
]

def seed_hotspots():
    """Populate database with initial hotspot seed data."""
    init_db()  # Initialize database tables and PostGIS
    
    db = SessionLocal()
    try:
        # Check if hotspots already exist
        existing_count = db.query(Hotspot).count()
        if existing_count > 0:
            print(f"✅ Database already contains {existing_count} hotspots. Skipping seed.")
            return
        
        # Create hotspots
        for hotspot_data in MOCK_HOTSPOTS:
            hotspot = Hotspot(
                id=str(uuid.uuid4()),
                name=hotspot_data["name"],
                description=hotspot_data["description"],
                latitude=hotspot_data["latitude"],
                longitude=hotspot_data["longitude"],
                
                # Create PostGIS Point: 'POINT(longitude latitude) srid:4326'
                location=text(
                    f"SRID=4326;POINT({hotspot_data['longitude']} {hotspot_data['latitude']})"
                ),
                
                incident_count=hotspot_data["incident_count"],
                risk_level=hotspot_data["risk_level"],
                last_updated=datetime.utcnow(),
            )
            db.add(hotspot)
        
        db.commit()
        print(f"✅ Seeded {len(MOCK_HOTSPOTS)} hotspots into database")
        
    except Exception as e:
        db.rollback()
        print(f"❌ Error seeding data: {e}")
        raise
    finally:
        db.close()

if __name__ == "__main__":
    seed_hotspots()
