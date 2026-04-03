# User profile model
class User(Base):
    """
    Stores user profile information.
    """
    __tablename__ = "users"

    id = Column(String, primary_key=True, index=True)
    name = Column(String, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)
    phone = Column(String, nullable=True)
    location = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    def to_dict(self):
        return {
            "id": self.id,
            "name": self.name,
            "email": self.email,
            "phone": self.phone,
            "location": self.location,
            "created_at": self.created_at.isoformat(),
            "updated_at": self.updated_at.isoformat(),
        }
from sqlalchemy import Column, String, Integer, Float, DateTime, Text
from geoalchemy2 import Geometry
from database import Base
from datetime import datetime


class Hotspot(Base):
    """
    Represents a high-risk area with incident data.
    Uses PostGIS geometry for spatial queries.
    """
    __tablename__ = "hotspots"

    id = Column(String, primary_key=True, index=True)
    name = Column(String, index=True)
    description = Column(Text)
    
    # PostGIS Point geometry: (longitude, latitude) in SRID 4326
    location = Column(Geometry("POINT", srid=4326))
    
    latitude = Column(Float)  # Denormalized for easy access
    longitude = Column(Float)
    
    incident_count = Column(Integer, default=0)
    risk_level = Column(Float, default=0.5)  # 0.0 to 1.0
    last_updated = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    
    def to_dict(self):
        return {
            "id": self.id,
            "name": self.name,
            "description": self.description,
            "latitude": self.latitude,
            "longitude": self.longitude,
            "incident_count": self.incident_count,
            "risk_level": self.risk_level,
            "last_updated": self.last_updated.isoformat(),
        }


class SafeRouteCache(Base):
    """
    Caches calculated safe routes to avoid recalculation.
    In production, consider using Redis instead.
    """
    __tablename__ = "safe_route_cache"

    id = Column(String, primary_key=True, index=True)
    start_latitude = Column(Float)
    start_longitude = Column(Float)
    end_latitude = Column(Float)
    end_longitude = Column(Float)
    
    # Route as GeoJSON LineString
    route_geometry = Column(Geometry("LINESTRING", srid=4326))
    safety_score = Column(Float)
    distance = Column(Float)  # in kilometers
    estimated_minutes = Column(Integer)
    
    created_at = Column(DateTime, default=datetime.utcnow)
    
    def to_dict(self):
        return {
            "id": self.id,
            "start_latitude": self.start_latitude,
            "start_longitude": self.start_longitude,
            "end_latitude": self.end_latitude,
            "end_longitude": self.end_longitude,
            "safety_score": self.safety_score,
            "distance": self.distance,
            "estimated_minutes": self.estimated_minutes,
            "route_points": [
                {"latitude": 37.7749, "longitude": -122.4194},
                {"latitude": 37.7849, "longitude": -122.4294},
            ]
        }


class IncidentReport(Base):
    """
    User-submitted incident reports that contribute to hotspot data.
    """
    __tablename__ = "incident_reports"

    id = Column(String, primary_key=True, index=True)
    latitude = Column(Float)
    longitude = Column(Float)
    
    # PostGIS Point for spatial indexing
    location = Column(Geometry("POINT", srid=4326))
    
    incident_type = Column(String, index=True)  # "Harassment", "Theft", "Assault", etc.
    description = Column(Text)
    timestamp = Column(DateTime, index=True)
    reported_at = Column(DateTime, default=datetime.utcnow)
    
    def to_dict(self):
        return {
            "id": self.id,
            "latitude": self.latitude,
            "longitude": self.longitude,
            "incident_type": self.incident_type,
            "description": self.description,
            "timestamp": self.timestamp.isoformat(),
            "reported_at": self.reported_at.isoformat(),
        }


class EmergencyContact(Base):
    """
    Stores emergency contacts for a user.
    """
    __tablename__ = "emergency_contacts"

    id = Column(String, primary_key=True, index=True)
    user_id = Column(String, index=True)  # For now, can be email or phone or a dummy value
    name = Column(String, nullable=False)
    phone = Column(String, nullable=False)
    relation = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

    def to_dict(self):
        return {
            "id": self.id,
            "user_id": self.user_id,
            "name": self.name,
            "phone": self.phone,
            "relation": self.relation,
            "created_at": self.created_at.isoformat(),
        }

