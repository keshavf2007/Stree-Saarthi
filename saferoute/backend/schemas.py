# User profile schemas
from typing import Optional

class UserProfileRequest(BaseModel):
    id: str = Field(..., min_length=1, max_length=100)
    name: str = Field(..., min_length=1, max_length=100)
    email: str = Field(..., min_length=3, max_length=100)
    phone: Optional[str] = Field(None, max_length=20)
    location: Optional[str] = Field(None, max_length=100)

class UserProfileResponse(BaseModel):
    id: str
    name: str
    email: str
    phone: Optional[str] = None
    location: Optional[str] = None
    created_at: str
    updated_at: str

    class Config:
        from_attributes = True
from pydantic import BaseModel, Field
from typing import List
from datetime import datetime


class HotspotResponse(BaseModel):
    """Response model for hotspot data."""
    id: str
    name: str
    description: str
    latitude: float
    longitude: float
    incident_count: int
    risk_level: float = Field(..., ge=0.0, le=1.0)
    last_updated: str

    class Config:
        from_attributes = True


class SafeRoutePoint(BaseModel):
    """Individual point on a safe route."""
    latitude: float
    longitude: float


class SafeRouteResponse(BaseModel):
    """Response model for safe route data."""
    id: str
    start_latitude: float
    start_longitude: float
    end_latitude: float
    end_longitude: float
    route_points: List[SafeRoutePoint]
    safety_score: float = Field(..., ge=0.0, le=1.0)
    distance: float  # in kilometers
    estimated_minutes: int

    class Config:
        from_attributes = True


class SafeRouteRequest(BaseModel):
    """Request model for calculating safe routes."""
    start_latitude: float = Field(..., ge=-90, le=90)
    start_longitude: float = Field(..., ge=-180, le=180)
    end_latitude: float = Field(..., ge=-90, le=90)
    end_longitude: float = Field(..., ge=-180, le=180)


class IncidentReportRequest(BaseModel):
    """Request model for submitting incident reports."""
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    incident_type: str = Field(..., min_length=1, max_length=50)
    description: str = Field(..., min_length=1, max_length=500)
    timestamp: str  # ISO8601 format


class IncidentReportResponse(BaseModel):
    """Response model for incident reports."""
    id: str
    latitude: float
    longitude: float
    incident_type: str
    description: str
    timestamp: str
    reported_at: str

    class Config:
        from_attributes = True


class EmergencyContactRequest(BaseModel):
    """Request model for adding an emergency contact."""
    user_id: str = Field(..., min_length=1, max_length=100)
    name: str = Field(..., min_length=1, max_length=100)
    phone: str = Field(..., min_length=5, max_length=20)
    relation: str = Field(None, max_length=50)


class EmergencyContactResponse(BaseModel):
    """Response model for emergency contact."""
    id: str
    user_id: str
    name: str
    phone: str
    relation: str | None = None
    created_at: str

    class Config:
        from_attributes = True


class ErrorResponse(BaseModel):
    """Standard error response."""
    detail: str
    status_code: int

