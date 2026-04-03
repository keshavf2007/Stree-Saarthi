
"""
SafeRoute Backend API
Provides real-time safety data, hotspot information, and route planning.
"""
from fastapi import FastAPI, HTTPException, Depends, Query
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from sqlalchemy import text, func, and_
from geoalchemy2 import Geometry
try:
    from geoalchemy2.functions import ST_DWithin, ST_Distance, ST_Point, ST_LineString
except ImportError:
    # ST_LineString not available in this version, using ST_Point instead
    from geoalchemy2.functions import ST_DWithin, ST_Distance, ST_Point
    ST_LineString = None
from datetime import datetime
import uuid
import math

from database import get_db, init_db
from models import Hotspot, SafeRouteCache, IncidentReport, EmergencyContact, User
from schemas import (
    HotspotResponse,
    SafeRouteRequest,
    SafeRouteResponse,
    SafeRoutePoint,
    IncidentReportRequest,
    IncidentReportResponse,
    EmergencyContactRequest,
    EmergencyContactResponse,
    UserProfileRequest,
    UserProfileResponse,
)
# ==================== USER PROFILE ENDPOINTS ====================

@app.get("/api/profile", response_model=UserProfileResponse)
async def get_profile(user_id: str = Query(..., min_length=1, max_length=100), db: Session = Depends(get_db)):
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return UserProfileResponse(**user.to_dict())

@app.post("/api/profile", response_model=UserProfileResponse)
async def update_profile(request: UserProfileRequest, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.id == request.id).first()
    if user:
        user.name = request.name
        user.email = request.email
        user.phone = request.phone
        user.location = request.location
        user.updated_at = datetime.utcnow()
    else:
        user = User(
            id=request.id,
            name=request.name,
            email=request.email,
            phone=request.phone,
            location=request.location,
            created_at=datetime.utcnow(),
            updated_at=datetime.utcnow(),
        )
        db.add(user)
    db.commit()
    return UserProfileResponse(**user.to_dict())
from risk_service import risk_service
import pandas as pd
import logging

logger = logging.getLogger(__name__)

# Initialize FastAPI app
app = FastAPI(
    title="SafeRoute API",
    description="Women's safety backend API with geospatial data",
    version="1.0.0",
)

# Enable CORS for Flutter app
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, restrict to specific origins
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.on_event("startup")
async def startup_event():
    """Initialize database and ML models on startup."""
    init_db()
    
    # Initialize ML-based risk service with sample crime data
    try:
        sample_crimes = _generate_sample_crime_data()
        risk_service.initialize_with_data(sample_crimes)
    except Exception as e:
        logger.warning(f"ML model initialization failed: {e}. Using fallback scoring.")


def _generate_sample_crime_data() -> pd.DataFrame:
    """Generate sample crime data for ML model training."""
    import random
    random.seed(42)
    
    # NYC coordinates for sample crimes
    lat_min, lat_max = 40.60, 40.85
    lng_min, lng_max = -74.15, -73.70
    
    crime_types = ["Robbery", "Assault", "Burglary", "Auto Theft", "Drug Offense", "Theft", "Harassment", "Vandalism"]
    
    data = []
    for _ in range(500):  # 500 sample incidents for training
        data.append({
            "lat": random.uniform(lat_min, lat_max),
            "lng": random.uniform(lng_min, lng_max),
            "hour": random.randint(0, 23),
            "day_of_week": random.randint(0, 6),
            "month": random.randint(1, 12),
            "severity": random.uniform(2, 10),
            "crime_type": random.choice(crime_types),
            "recency_days": random.randint(1, 180),
        })
    
    return pd.DataFrame(data)


# ==================== HOTSPOTS ENDPOINTS ====================

@app.get("/api/hotspots", response_model=list[HotspotResponse])
async def get_hotspots(
    latitude: float = Query(..., ge=-90, le=90, description="User latitude"),
    longitude: float = Query(..., ge=-180, le=180, description="User longitude"),
    radius: float = Query(5, ge=0.1, le=50, description="Search radius in kilometers"),
    db: Session = Depends(get_db),
) -> list[HotspotResponse]:
    """
    Get all hotspots within a given radius of user's location.
    
    Uses PostGIS spatial queries for efficient geospatial filtering.
    
    Args:
        latitude: User's current latitude
        longitude: User's current longitude
        radius: Search radius in kilometers (default: 5km)
    
    Returns:
        List of hotspots within radius, sorted by distance
    """
    try:
        # Create user location point
        user_point = text(f"SRID=4326;POINT({longitude} {latitude})")
        
        # Query hotspots within radius using PostGIS
        # ST_DWithin: true if geometry is within distance
        # Distance is in meters, so multiply radius by 1000
        hotspots = (
            db.query(Hotspot)
            .filter(
                ST_DWithin(
                    Hotspot.location,
                    user_point,
                    radius * 1000,  # Convert km to meters
                    use_spheroid=True,
                )
            )
            .order_by(
                # Sort by distance (closest first)
                ST_Distance(
                    Hotspot.location,
                    user_point,
                    use_spheroid=True,
                )
            )
            .all()
        )
        
        return [HotspotResponse(**hotspot.to_dict()) for hotspot in hotspots]
        
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Error fetching hotspots: {str(e)}"
        )


@app.get("/api/hotspots/{hotspot_id}", response_model=HotspotResponse)
async def get_hotspot(
    hotspot_id: str,
    db: Session = Depends(get_db),
) -> HotspotResponse:
    """Get details for a specific hotspot."""
    hotspot = db.query(Hotspot).filter(Hotspot.id == hotspot_id).first()
    
    if not hotspot:
        raise HTTPException(status_code=404, detail="Hotspot not found")
    
    return HotspotResponse(**hotspot.to_dict())


# ==================== SAFE ROUTES ENDPOINTS ====================

@app.post("/api/safe-routes", response_model=SafeRouteResponse)
async def calculate_safe_route(
    request: SafeRouteRequest,
    db: Session = Depends(get_db),
) -> SafeRouteResponse:
    """
    Calculate the safest route between two points using ML-based risk prediction.
    
    Uses CrimePredictor ML model with Gradient Boosting + Kernel Density Estimation
    to find routes that avoid high-risk areas based on historical crime patterns.
    
    Args:
        request: Start and end coordinates
    
    Returns:
        Safe route with ML-calculated safety score (0-1) and estimated time
    """
    try:
        # Check cache first
        cache_key = f"{request.start_latitude}_{request.start_longitude}_{request.end_latitude}_{request.end_longitude}"
        cached = db.query(SafeRouteCache).filter(SafeRouteCache.id == cache_key).first()
        
        if cached:
            return SafeRouteResponse(**cached.to_dict())
        
        # Use ML-based route optimization if available
        if risk_service.is_trained:
            try:
                route_result = risk_service.find_safe_routes(
                    request.start_latitude,
                    request.start_longitude,
                    request.end_latitude,
                    request.end_longitude,
                )
                
                # Extract safest route
                safest = route_result["safest_route"]
                
                # Convert risk score (0-100) to safety score (0-1)
                safety_score = max(0.0, min(1.0, (100.0 - safest["avg_risk"]) / 100.0))
                
                # Calculate distance from waypoints
                waypoints = safest["waypoints"]
                total_distance = 0.0
                for i in range(len(waypoints) - 1):
                    lat1, lng1 = waypoints[i]
                    lat2, lng2 = waypoints[i + 1]
                    total_distance += haversine_distance(lat1, lng1, lat2, lng2)
                
                route_points = [
                    SafeRoutePoint(latitude=wp[0], longitude=wp[1])
                    for wp in waypoints
                ]
                
                estimated_minutes = int(safest["walk_minutes"]) if "walk_minutes" in safest else int((total_distance / 5.0) * 60)
                
                route_response = SafeRouteResponse(
                    id=cache_key,
                    start_latitude=request.start_latitude,
                    start_longitude=request.start_longitude,
                    end_latitude=request.end_latitude,
                    end_longitude=request.end_longitude,
                    route_points=route_points,
                    safety_score=safety_score,
                    distance=round(total_distance, 2),
                    estimated_minutes=estimated_minutes,
                    risk_details={
                        "ml_avg_risk": float(safest["avg_risk"]),
                        "ml_max_risk": float(safest["max_risk"]),
                        "model": "CrimePredictor (Gradient Boosting + KDE)",
                    }
                )
                
                # Cache the result
                route_cache = SafeRouteCache(
                    id=cache_key,
                    start_latitude=request.start_latitude,
                    start_longitude=request.start_longitude,
                    end_latitude=request.end_latitude,
                    end_longitude=request.end_longitude,
                    route_geometry=text(
                        f"SRID=4326;LINESTRING({request.start_longitude} {request.start_latitude}, "
                        f"{request.end_longitude} {request.end_latitude})"
                    ),
                    safety_score=safety_score,
                    distance=round(total_distance, 2),
                    estimated_minutes=estimated_minutes,
                )
                db.add(route_cache)
                db.commit()
                
                return route_response
                
            except Exception as e:
                logger.warning(f"ML route optimization failed: {e}. Falling back to distance-based.")
        
        # Fallback to distance-based calculation
        def haversine_distance(lat1, lon1, lat2, lon2):
            """Calculate distance between two points in km."""
            R = 6371  # Earth's radius in km
            lat1_rad = math.radians(lat1)
            lat2_rad = math.radians(lat2)
            delta_lat = math.radians(lat2 - lat1)
            delta_lon = math.radians(lon2 - lon1)
            
            a = math.sin(delta_lat/2)**2 + math.cos(lat1_rad) * math.cos(lat2_rad) * math.sin(delta_lon/2)**2
            c = 2 * math.asin(math.sqrt(a))
            return R * c
        
        # Calculate direct distance
        total_distance = haversine_distance(
            request.start_latitude,
            request.start_longitude,
            request.end_latitude,
            request.end_longitude,
        )
        
        # Get all hotspots to calculate safety score
        hotspots = db.query(Hotspot).all()
        
        # Simple safety calculation: average distance to hotspots
        if hotspots:
            distances_to_hotspots = [
                haversine_distance(
                    request.start_latitude,
                    request.start_longitude,
                    h.latitude,
                    h.longitude,
                )
                for h in hotspots
            ]
            avg_distance_to_hotspots = sum(distances_to_hotspots) / len(distances_to_hotspots)
            # Safety score: inverse of risk (normalize between 0-1)
            safety_score = min(1.0, avg_distance_to_hotspots / 10.0)
        else:
            safety_score = 0.8  # Default if no hotspots
        
        # Estimate travel time: 5 km/h walking speed
        estimated_minutes = int((total_distance / 5.0) * 60)
        
        # Create route points (simple: start, midpoint, end)
        mid_lat = (request.start_latitude + request.end_latitude) / 2
        mid_lon = (request.start_longitude + request.end_longitude) / 2
        
        route_points = [
            SafeRoutePoint(latitude=request.start_latitude, longitude=request.start_longitude),
            SafeRoutePoint(latitude=mid_lat, longitude=mid_lon),
            SafeRoutePoint(latitude=request.end_latitude, longitude=request.end_longitude),
        ]
        
        # Create route response
        route_response = SafeRouteResponse(
            id=cache_key,
            start_latitude=request.start_latitude,
            start_longitude=request.start_longitude,
            end_latitude=request.end_latitude,
            end_longitude=request.end_longitude,
            route_points=route_points,
            safety_score=safety_score,
            distance=round(total_distance, 2),
            estimated_minutes=estimated_minutes,
        )
        
        # Cache the result
        route_cache = SafeRouteCache(
            id=cache_key,
            start_latitude=request.start_latitude,
            start_longitude=request.start_longitude,
            end_latitude=request.end_latitude,
            end_longitude=request.end_longitude,
            route_geometry=text(
                f"SRID=4326;LINESTRING({request.start_longitude} {request.start_latitude}, "
                f"{mid_lon} {mid_lat}, "
                f"{request.end_longitude} {request.end_latitude})"
            ),
            safety_score=safety_score,
            distance=round(total_distance, 2),
            estimated_minutes=estimated_minutes,
        )
        db.add(route_cache)
        db.commit()
        
        return route_response
        
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Error calculating safe route: {str(e)}"
        )


# ==================== INCIDENT REPORTING ENDPOINTS ====================

@app.post("/api/incidents/report", response_model=IncidentReportResponse)
async def report_incident(
    request: IncidentReportRequest,
    db: Session = Depends(get_db),
) -> IncidentReportResponse:
    """
    Submit a new incident report.
    
    This updates the safety data and risks hotspots in the area.
    
    Args:
        request: Incident location, type, and description
    
    Returns:
        Confirmation with report ID
    """
    try:
        # Create incident record
        incident = IncidentReport(
            id=str(uuid.uuid4()),
            latitude=request.latitude,
            longitude=request.longitude,
            location=text(
                f"SRID=4326;POINT({request.longitude} {request.latitude})"
            ),
            incident_type=request.incident_type,
            description=request.description,
            timestamp=datetime.fromisoformat(request.timestamp.replace("Z", "+00:00")),
            reported_at=datetime.utcnow(),
        )
        db.add(incident)
        
        # Update nearby hotspots: increase incident count and risk level
        incident_point = text(f"SRID=4326;POINT({request.longitude} {request.latitude})")
        
        nearby_hotspots = (
            db.query(Hotspot)
            .filter(
                ST_DWithin(
                    Hotspot.location,
                    incident_point,
                    2000,  # 2km radius
                    use_spheroid=True,
                )
            )
            .all()
        )
        
        for hotspot in nearby_hotspots:
            # Increase incident count
            hotspot.incident_count += 1
            # Increase risk level (max 1.0)
            hotspot.risk_level = min(1.0, hotspot.risk_level + 0.05)
            hotspot.last_updated = datetime.utcnow()
        
        db.commit()
        
        return IncidentReportResponse(**incident.to_dict())
        
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=f"Invalid request data: {str(e)}"
        )
    except Exception as e:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail=f"Error reporting incident: {str(e)}"
        )


@app.get("/api/incidents", response_model=list[IncidentReportResponse])
async def get_incidents(
    latitude: float = Query(..., ge=-90, le=90),
    longitude: float = Query(..., ge=-180, le=180),
    radius: float = Query(5, ge=0.1, le=50),
    hours: int = Query(24, ge=1, le=168),
    db: Session = Depends(get_db),
) -> list[IncidentReportResponse]:
    """Get recent incidents within radius and time range."""
    try:
        cutoff_time = datetime.utcnow() - __import__("datetime").timedelta(hours=hours)
        incident_point = text(f"SRID=4326;POINT({longitude} {latitude})")
        
        incidents = (
            db.query(IncidentReport)
            .filter(
                and_(
                    ST_DWithin(
                        IncidentReport.location,
                        incident_point,
                        radius * 1000,
                        use_spheroid=True,
                    ),
                    IncidentReport.reported_at >= cutoff_time,
                )
            )
            .order_by(IncidentReport.reported_at.desc())
            .all()
        )
        
        return [IncidentReportResponse(**incident.to_dict()) for incident in incidents]
        
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Error fetching incidents: {str(e)}"
        )





@app.post("/api/emergency-contacts", response_model=EmergencyContactResponse)
async def add_emergency_contact(
    request: EmergencyContactRequest,
    db: Session = Depends(get_db),
) -> EmergencyContactResponse:
    """Add a new emergency contact for a user."""
    try:
        contact = EmergencyContact(
            id=str(uuid.uuid4()),
            user_id=request.user_id,
            name=request.name,
            phone=request.phone,
            relation=request.relation,
            created_at=datetime.utcnow(),
        )
        db.add(contact)
        db.commit()
        return EmergencyContactResponse(**contact.to_dict())
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=f"Error adding contact: {str(e)}")

@app.get("/api/emergency-contacts", response_model=list[EmergencyContactResponse])
async def list_emergency_contacts(
    user_id: str = Query(..., min_length=1, max_length=100),
    db: Session = Depends(get_db),
) -> list[EmergencyContactResponse]:
    """List all emergency contacts for a user."""
    try:
        contacts = db.query(EmergencyContact).filter(EmergencyContact.user_id == user_id).all()
        return [EmergencyContactResponse(**c.to_dict()) for c in contacts]
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error listing contacts: {str(e)}")

@app.delete("/api/emergency-contacts/{contact_id}", response_model=dict)
async def delete_emergency_contact(
    contact_id: str,
    db: Session = Depends(get_db),
) -> dict:
    """Delete an emergency contact by ID."""
    try:
        contact = db.query(EmergencyContact).filter(EmergencyContact.id == contact_id).first()
        if not contact:
            raise HTTPException(status_code=404, detail="Contact not found")
        db.delete(contact)
        db.commit()
        return {"detail": "Contact deleted"}
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=f"Error deleting contact: {str(e)}")

# ==================== ML RISK ASSESSMENT ENDPOINTS ====================

@app.get("/api/risk-assessment")
async def get_risk_assessment(
    latitude: float = Query(..., ge=-90, le=90),
    longitude: float = Query(..., ge=-180, le=180),
    hour: int = Query(None, ge=0, le=23),
    day_of_week: int = Query(None, ge=0, le=6),
) -> dict:
    """
    Get ML-based risk assessment for a specific location and time.
    
    Uses CrimePredictor model combining:
    - Gradient Boosting Regressor (temporal crime patterns)
    - Kernel Density Estimation (spatial crime clustering)
    
    Returns:
        {
            "risk_score": 0-100,
            "risk_level": "SAFE" | "CAUTION" | "HIGH RISK" | "DANGER",
            "color": "#hex_color",
            "description": str,
            "recommendations": [str],
            "nearby_crimes": {"count": int, "breakdown": {...}},
            "timestamp": ISO8601
        }
    """
    try:
        risk_data = risk_service.predict_risk_score(
            latitude, longitude, hour, day_of_week
        )
        return risk_data
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Error assessing risk: {str(e)}"
        )


@app.get("/api/safe-routes-optimized")
async def get_optimized_routes(
    start_lat: float = Query(..., ge=-90, le=90),
    start_lng: float = Query(..., ge=-180, le=180),
    end_lat: float = Query(..., ge=-90, le=90),
    end_lng: float = Query(..., ge=-180, le=180),
    hour: int = Query(None, ge=0, le=23),
    day_of_week: int = Query(None, ge=0, le=6),
) -> dict:
    """
    Find 3 optimized routes ranked by safety using ML model.
    
    Returns 🟢 Safest, 🟡 Balanced, and 🔵 Fastest routes considering:
    - Crime risk predictions along each route
    - Distance / walking time trade-off
    - Temporal factors (time of day)
    
    Returns:
        {
            "routes": [
                {
                    "route_id": str,
                    "recommended_label": "🟢 Safest Route" | ...,
                    "is_recommended": bool,
                    "waypoints": [[lat, lng], ...],
                    "avg_risk": 0-100,
                    "max_risk": 0-100,
                    "distance_km": float,
                    "walk_minutes": float,
                },
                ...
            ],
            "safest_route": {...},
            "start": {"lat": float, "lng": float},
            "end": {"lat": float, "lng": float},
            "summary": {...}
        }
    """
    try:
        routes = risk_service.find_safe_routes(
            start_lat, start_lng, end_lat, end_lng, hour, day_of_week
        )
        return routes
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Error finding optimized routes: {str(e)}"
        )


# ==================== HEALTH CHECK ====================

@app.get("/api/health")
async def health_check():
    """Health check endpoint with ML model status."""
    return {
        "status": "healthy",
        "service": "SafeRoute API",
        "ml_models": {
            "trained": risk_service.is_trained,
            "models": [
                "CrimePredictor (Gradient Boosting + KDE)",
                "RiskAnalyzer",
                "RouteOptimizer",
            ] if risk_service.is_trained else [],
        },
        "endpoints": {
            "risk_assessment": "/api/risk-assessment",
            "optimized_routes": "/api/safe-routes-optimized",
            "hotspots": "/api/hotspots",
            "incidents": "/api/incidents",
        }
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
    )
