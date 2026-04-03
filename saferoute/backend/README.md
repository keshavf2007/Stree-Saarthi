# SafeRoute Backend API

A production-ready FastAPI backend for the SafeRoute women's safety application.

## Features

- ✅ **Geospatial Queries** - PostGIS for efficient spatial searches
- ✅ **3 Core API Endpoints** - Hotspots, Safe Routes, Incident Reporting
- ✅ **Automatic Hotspot Updates** - Incidents update nearby risk zones
- ✅ **Route Caching** - Fast responses for repeated route calculations
- ✅ **Docker Support** - One-command setup with PostgreSQL + PostGIS
- ✅ **Mock Data** - Pre-populated hotspots for testing

## Tech Stack

- **Framework**: FastAPI (async, high performance)
- **Database**: PostgreSQL 16 with PostGIS 3.4 (geospatial queries)
- **ORM**: SQLAlchemy 2.0 (with GeoAlchemy2)
- **Server**: Uvicorn (ASGI)
- **Containerization**: Docker + Docker Compose

## Quick Start

### Option 1: Docker (Recommended)

```bash
cd backend

# Copy environment file
cp .env.example .env

# Start containers
docker-compose up -d

# Container startup log
docker-compose logs -f backend
```

The API will be available at `http://localhost:8000`

**View API docs**: http://localhost:8000/docs (Swagger UI)

To stop:
```bash
docker-compose down
```

### Option 2: Local Development

Prerequisites:
- Python 3.11+
- PostgreSQL 16 with PostGIS extension

```bash
cd backend

# Create virtual environment
python -m venv venv

# Activate environment
# On Windows:
venv\Scripts\activate
# On macOS/Linux:
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Copy environment file
cp .env.example .env

# Edit .env with your database credentials
# Ensure PostgreSQL is running with PostGIS installed

# Seed initial data
python seed_data.py

# Start server
uvicorn main:app --reload
```

## API Endpoints

### 1. Get Hotspots (Danger Zones)

**GET** `/api/hotspots`

Find all high-risk areas within a radius of the user's location.

```bash
curl "http://localhost:8000/api/hotspots?latitude=37.7749&longitude=-122.4194&radius=5"
```

**Query Parameters:**
- `latitude` (float, required): User's latitude (-90 to 90)
- `longitude` (float, required): User's longitude (-180 to 180)
- `radius` (float, optional): Search radius in kilometers (default: 5, max: 50)

**Response:**
```json
[
  {
    "id": "uuid",
    "name": "Downtown District",
    "description": "Moderate risk area",
    "latitude": 37.7749,
    "longitude": -122.4194,
    "incident_count": 12,
    "risk_level": 0.6,
    "last_updated": "2024-03-28T10:30:00"
  }
]
```

**Status Codes:**
- `200` - Success
- `400` - Invalid parameters
- `500` - Server error

---

### 2. Calculate Safe Route

**POST** `/api/safe-routes`

Find the safest route between two points, avoiding high-risk areas.

```bash
curl -X POST "http://localhost:8000/api/safe-routes" \
  -H "Content-Type: application/json" \
  -d '{
    "start_latitude": 37.7749,
    "start_longitude": -122.4194,
    "end_latitude": 37.7849,
    "end_longitude": -122.4294
  }'
```

**Request Body:**
```json
{
  "start_latitude": 37.7749,
  "start_longitude": -122.4194,
  "end_latitude": 37.7849,
  "end_longitude": -122.4294
}
```

**Response:**
```json
{
  "id": "route_cache_key",
  "start_latitude": 37.7749,
  "start_longitude": -122.4194,
  "end_latitude": 37.7849,
  "end_longitude": -122.4294,
  "route_points": [
    {"latitude": 37.7749, "longitude": -122.4194},
    {"latitude": 37.7799, "longitude": -122.4244},
    {"latitude": 37.7849, "longitude": -122.4294}
  ],
  "safety_score": 0.75,
  "distance": 7.2,
  "estimated_minutes": 14
}
```

**Status Codes:**
- `200` - Success
- `400` - Invalid coordinates
- `500` - Calculation error

---

### 3. Report Incident

**POST** `/api/incidents/report`

Submit a new incident to update safety data in the area.

```bash
curl -X POST "http://localhost:8000/api/incidents/report" \
  -H "Content-Type: application/json" \
  -d '{
    "latitude": 37.7750,
    "longitude": -122.4195,
    "incident_type": "Harassment",
    "description": "Verbal harassment near market",
    "timestamp": "2024-03-28T10:15:00Z"
  }'
```

**Request Body:**
```json
{
  "latitude": 37.7750,
  "longitude": -122.4195,
  "incident_type": "Harassment",
  "description": "Verbal harassment near market area",
  "timestamp": "2024-03-28T10:15:00Z"
}
```

**Incident Types:**
- Harassment
- Theft
- Assault
- Traffic Violation
- Suspicious Activity
- Other

**Response:**
```json
{
  "id": "uuid",
  "latitude": 37.7750,
  "longitude": -122.4195,
  "incident_type": "Harassment",
  "description": "Verbal harassment near market area",
  "timestamp": "2024-03-28T10:15:00",
  "reported_at": "2024-03-28T10:20:00"
}
```

**Status Codes:**
- `200` - Success
- `201` - Created
- `400` - Invalid data
- `500` - Submission error

**Side Effects:**
- Automatically updates incident count for nearby hotspots
- Increases risk level for hotspots within 2km
- Updates `last_updated` timestamp for affected hotspots

---

### 4. Get Recent Incidents

**GET** `/api/incidents`

Retrieve incident reports within a radius and time window.

```bash
curl "http://localhost:8000/api/incidents?latitude=37.7749&longitude=-122.4194&radius=3&hours=24"
```

**Query Parameters:**
- `latitude` (float, required): Center latitude
- `longitude` (float, required): Center longitude
- `radius` (float, optional): Search radius in km (default: 5)
- `hours` (int, optional): Hours to look back (default: 24, max: 168)

---

### 5. Health Check

**GET** `/api/health`

```bash
curl http://localhost:8000/api/health
```

**Response:**
```json
{"status": "healthy", "service": "SafeRoute API"}
```

---

## Database Schema

### Tables

#### `hotspots`
```sql
id: UUID (Primary Key)
name: VARCHAR
description: TEXT
location: POINT (PostGIS geometry)
latitude: FLOAT
longitude: FLOAT
incident_count: INTEGER
risk_level: FLOAT (0.0 to 1.0)
last_updated: DATETIME
```

#### `incident_reports`
```sql
id: UUID (Primary Key)
latitude: FLOAT
longitude: FLOAT
location: POINT (PostGIS geometry)
incident_type: VARCHAR
description: TEXT
timestamp: DATETIME
reported_at: DATETIME
```

#### `safe_route_cache`
```sql
id: VARCHAR (Primary Key)
start_latitude: FLOAT
start_longitude: FLOAT
end_latitude: FLOAT
end_longitude: FLOAT
route_geometry: LINESTRING (PostGIS geometry)
safety_score: FLOAT
distance: FLOAT
estimated_minutes: INTEGER
created_at: DATETIME
```

## PostGIS Spatial Functions Used

- **ST_DWithin()** - Find geometries within a distance
- **ST_Distance()** - Calculate distance between geometries
- **ST_Point()** - Create point geometries
- **ST_LineString()** - Create linestring geometries

## Configuration

Environment variables in `.env`:

```bash
DATABASE_URL=postgresql://user:password@host:port/database
```

For local Docker development, the compose file handles this automatically.

## Integration with Flutter App

Connection in Flutter app (`lib/services/api_service.dart`):

```dart
static const String baseUrl = 'http://localhost:8000/api';  // Local dev
// For production: 'https://api.saferoute.example.com/api'
```

**Update for your deployment:**

1. **Local Testing**: Keep `localhost:8000`
2. **Device Testing**: Replace with machine IP: `http://192.168.x.x:8000/api`
3. **Cloud Deployment**: Update to cloud URL: `https://api.example.com/api`

## Development

### Adding New Endpoints

1. Create model in `models.py`
2. Create schema in `schemas.py`
3. Add endpoint in `main.py`
4. Test with `http://localhost:8000/docs`

### Database Migrations

For production, use Alembic:

```bash
pip install alembic
alembic init alembic
alembic revision --autogenerate -m "Initial migration"
alembic upgrade head
```

### Testing

```bash
pip install pytest httpx
pytest
```

## Troubleshooting

### Port Already in Use

```bash
# Find process using port 5432
lsof -i :5432

# Or for Docker:
docker ps
docker kill <container_id>
```

### Database Connection Error

```bash
# Check PostgreSQL is running
docker logs saferoute_postgres

# Verify credentials in .env
# Ensure PostGIS extension exists
docker-compose exec postgres psql -U saferoute_user -d saferoute_db -c "CREATE EXTENSION IF NOT EXISTS postgis"
```

### API Returns 500 Errors

```bash
# Check backend logs
docker-compose logs backend

# Or locally:
# Check database is accessible with credentials in .env
```

## Performance Tips

- Hotspot queries use spatial indexes via PostGIS
- Route calculations are cached (TTL: infinite, cache hits on exact coordinates)
- Incident reports within 2km of hotspots trigger batch updates
- Add Redis for distributed caching in production

## API Documentation

Once running, visit:
- **Swagger UI**: http://localhost:8000/docs
- **ReDoc**: http://localhost:8000/redoc

## Next Steps

1. ✅ Backend running locally
2. Update Flutter app to point to your backend
3. Test with real data
4. Add authentication (JWT tokens)
5. Deploy to cloud (AWS, GCP, Heroku)
6. Set up CI/CD pipeline
7. Add analytics/monitoring

## License

Part of SafeRoute project
