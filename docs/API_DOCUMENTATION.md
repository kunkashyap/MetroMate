# MetroMate — REST API Documentation

**Base Path:** `/api/v1`  
**Authentication:** Bearer token via `Authorization: Bearer <access_token>` header.

All API responses follow a consistent JSON envelope format:
```json
{
  "data": <payload or null>,
  "error": <error message string or null>
}
```

---

## 1. System Health

### GET `/health`
Returns service status.

**Response (200 OK):**
```json
{
  "status": "healthy",
  "service": "metromate-api"
}
```

### GET `/ready`
Returns readiness probe verifying database connectivity.

**Response (200 OK):**
```json
{
  "status": "ready"
}
```

---

## 2. Authentication

### POST `/api/v1/auth/register`
Creates a new commuter account and issues access/refresh tokens.

**Request Body:**
```json
{
  "name": "Kunal Sharma",
  "email": "kunal@example.com",
  "password": "SecurePassword123"
}
```

**Response (201 Created):**
```json
{
  "data": {
    "access_token": "eyJhbGciOi...",
    "refresh_token": "eyJhbGciOi..."
  },
  "error": null
}
```

### POST `/api/v1/auth/login`
Authenticates with email and password.

**Request Body:**
```json
{
  "email": "kunal@example.com",
  "password": "SecurePassword123"
}
```

**Response (200 OK):**
```json
{
  "data": {
    "access_token": "eyJhbGciOi...",
    "refresh_token": "eyJhbGciOi..."
  },
  "error": null
}
```

### POST `/api/v1/auth/refresh`
Rotates and issues a new access token using a valid refresh token.

**Request Body:**
```json
{
  "refresh_token": "eyJhbGciOi..."
}
```

### POST `/api/v1/auth/logout`
Revokes the refresh token.

### GET `/api/v1/users/me` *(Protected)*
Returns the current authenticated user's profile.

---

## 3. Stations

### GET `/api/v1/stations`
Lists stations with optional pagination (`?limit=50&offset=0`).

### GET `/api/v1/stations/search?q={query}`
Searches stations by name or aliases.

### GET `/api/v1/stations/nearby?lat={lat}&lng={lng}&radius={meters}`
PostGIS spatial query returning stations within a specified radius (default: 5000 meters).

### GET `/api/v1/stations/{id}`
Returns details for a single station, including its connected metro lines.

### GET `/api/v1/stations/{id}/exits`
Returns all cataloged station gates and exit points with landmarks and accessibility tags.

### GET `/api/v1/stations/{id}/facilities`
Returns station facilities (lifts, escalators, toilets, customer care).

---

## 4. Journey Planning

### POST `/api/v1/journeys/plan`
Computes the optimal route between stations using the graph-based Dijkstra engine. Also supports `GET /api/v1/journeys/plan?from={id}&to={id}&preference={pref}`.

**Request Body:**
```json
{
  "from_station_id": "b0000001-0000-0000-0000-000000000001",
  "to_station_id": "b0000001-0000-0000-0000-000000000005",
  "preference": "fastest"
}
```
*Preferences:* `fastest`, `fewest_interchanges`, `accessible`.

**Response (200 OK):**
```json
{
  "data": {
    "source_station_id": "b0000001-0000-0000-0000-000000000001",
    "destination_station_id": "b0000001-0000-0000-0000-000000000005",
    "total_minutes": 44.0,
    "total_stops": 3,
    "total_transfers": 0,
    "preference": "fastest",
    "steps": [
      {
        "type": "board",
        "from_station_id": "b0000001-0000-0000-0000-000000000001",
        "from_station_name": "Rajiv Chowk",
        "to_station_id": "b0000001-0000-0000-0000-000000000005",
        "to_station_name": "Millennium City Centre Gurugram",
        "line_name": "Yellow Line",
        "line_color": "#F4C430",
        "duration_minutes": 44.0,
        "stops_count": 3,
        "is_transfer": false
      },
      {
        "type": "exit",
        "from_station_id": "b0000001-0000-0000-0000-000000000005",
        "from_station_name": "Millennium City Centre Gurugram",
        "to_station_id": "b0000001-0000-0000-0000-000000000005",
        "to_station_name": "Millennium City Centre Gurugram",
        "duration_minutes": 0.0,
        "is_transfer": false
      }
    ]
  },
  "error": null
}
```

### GET `/api/v1/journeys/saved` *(Protected)*
Returns the user's bookmarked journeys.

### POST `/api/v1/journeys/saved` *(Protected)*
Bookmarks a journey for quick access.

### DELETE `/api/v1/journeys/saved/{id}` *(Protected)*
Deletes a saved journey.

---

## 5. Community Reports & CrowdSense

### POST `/api/v1/reports` *(Protected)*
Submits a station problem report (broken lift, heavy queue, platform crowding).

### GET `/api/v1/reports?station_id={id}`
Returns active non-expired reports.

### POST `/api/v1/reports/{id}/confirm` *(Protected)*
Confirms an existing commuter report. Once 3 commuters confirm, report status upgrades to `verified`.

### POST `/api/v1/crowd/reports` *(Protected)*
Submits a crowd level (`low`, `moderate`, `high`, `very_high`).

### GET `/api/v1/crowd/stations/{stationId}`
Returns aggregated crowd conditions. Returns `insufficient_data` unless at least 3 reports exist in the last 2 hours.

---

## 6. AI Assistant

### POST `/api/v1/assistant/chat`
Conversational endpoint backed by LLM tool calling or deterministic station database fallback.

**Request Body:**
```json
{
  "messages": [
    {
      "role": "user",
      "content": "How do I reach Rajiv Chowk from Hauz Khas?"
    }
  ]
}
```

**Response (200 OK):**
```json
{
  "data": {
    "message": "To reach Rajiv Chowk from Hauz Khas, take the Yellow Line northbound towards Samaypur Badli (approx 16 minutes)...",
    "source_mode": "ai"
  },
  "error": null
}
```

---

## 7. Admin Moderation *(Role: admin)*

### GET `/api/v1/admin/reports/pending`
Lists unmoderated community reports.

### PATCH `/api/v1/admin/reports/{id}/status`
Sets report status to `verified` or `rejected`.

### GET `/api/v1/admin/dashboard`
Returns total counts for users, stations, pending reports, and active crowd reports.
