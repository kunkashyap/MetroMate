# MetroMate — System Architecture

## Overview

MetroMate is a monorepo containing three deployable services and one Flutter mobile application.

```
┌─────────────────────────────────────────────────────────────┐
│                     MetroMate Monorepo                      │
│                                                             │
│  apps/mobile          Flutter Android/iOS Application       │
│  services/api         Golang REST API (primary backend)      │
│  services/ai          Python FastAPI AI Assistant Service    │
│  data/                Static metro datasets                  │
│  infra/               Docker and deployment configuration    │
│  docs/                Project documentation                  │
└─────────────────────────────────────────────────────────────┘
```

---

## Component Architecture

```
┌──────────────────────────────────┐
│         Flutter Mobile App       │
│                                  │
│  Riverpod State Management       │
│  GoRouter Navigation             │
│  Dio HTTP Client                 │
│  Flutter Map (OpenStreetMap)     │
│  Geolocator                      │
└───────────────┬──────────────────┘
                │ HTTPS REST / WebSocket
                ▼
┌──────────────────────────────────┐
│         Golang API Server        │
│         (Chi Router)             │
│                                  │
│  Auth      → JWT + bcrypt        │
│  Stations  → Search + Details    │
│  Journey   → Route Engine        │
│  Reports   → Community           │
│  CrowdSense→ Aggregation         │
│  Admin     → Moderation          │
│  AI Proxy  → Tool-calling bridge │
└───────┬──────────────┬───────────┘
        │              │
        ▼              ▼
┌───────────────┐  ┌──────────────────────┐
│  PostgreSQL   │  │  Python AI Service   │
│  + PostGIS    │  │  (FastAPI)           │
│               │  │                      │
│  Stations     │  │  LLM Tool Calling    │
│  Lines        │  │  Journey Explain     │
│  Routes       │  │  Station Q&A         │
│  Reports      │  │  Fallback Handler    │
│  Users        │  └──────────────────────┘
│  Journeys     │
└───────────────┘
```

---

## Routing Engine Design

The metro network is modeled as a directed weighted graph.

### Node Types

```
StationLineNode: (station_id, line_id) pair
  Example: Rajiv Chowk–Blue, Rajiv Chowk–Yellow
```

### Edge Types

| Type | Description | Weight |
|---|---|---|
| Rail | Adjacent stations on same line | Travel time (minutes) |
| Transfer | Same station, different lines | Transfer penalty (minutes) |
| Walking | Verified pedestrian connections | Walking time (minutes) |

### Algorithm

Dijkstra's shortest path with configurable cost function:

```
cost = travel_time
     + (transfers × transfer_penalty)
     + (walking_distance × walking_weight)
     + accessibility_penalties
```

The penalty weights are adjusted by route preference:
- **Fastest**: minimize travel_time, low transfer_penalty
- **Fewest interchanges**: high transfer_penalty
- **Least walking**: high walking_weight
- **Accessible**: infinite cost for non-accessible edges

---

## Security Architecture

| Layer | Control |
|---|---|
| Passwords | bcrypt (cost 12) |
| Sessions | JWT access (15min) + refresh (7d) |
| Authorization | Role-based (user, admin) |
| Input | Validated at handler level |
| Queries | Parameterized (pgx) |
| Secrets | Environment variables only |
| Rate limiting | Per-IP middleware on auth and report endpoints |
| CORS | Configurable origin allowlist |

---

## Data Flow: Journey Planning

```
1. Flutter sends POST /api/v1/journeys/plan
   {from_station_id, to_station_id, preferences}

2. Go handler validates input

3. RouteEngine.Plan() called:
   a. Load graph nodes and edges from DB (or in-memory cache)
   b. Run Dijkstra with preference weights
   c. Reconstruct path from parent map
   d. Build RouteResult with steps

4. Response returned with:
   - Route steps (board, ride, transfer, exit)
   - Estimated time
   - Interchange count
   - Accessibility warnings
   - Data source labels

5. Flutter renders Journey Details screen
```

---

## Data Flow: Community Reports

```
1. User submits report via mobile
2. POST /api/v1/reports (authenticated)
3. Rate limiting check
4. Duplicate detection (same station, category, last 2h)
5. Saved with status=PENDING
6. CrowdSense aggregator picks up crowd reports
7. Admin can VERIFY / REJECT
8. Users can CONFIRM existing reports
9. Reports expire after configurable TTL
10. Expired reports excluded from active display
```

---

## Metro Line Color Codes (Delhi Metro)

| Line | Color | Hex |
|---|---|---|
| Red Line | Red | #E63946 |
| Yellow Line | Yellow | #F4C430 |
| Blue Line | Blue | #2563EB |
| Green Line | Green | #16A34A |
| Violet Line | Violet | #7C3AED |
| Orange Line (Airport) | Orange | #EA580C |
| Magenta Line | Magenta | #DB2777 |
| Pink Line | Pink | #EC4899 |
| Grey Line | Grey | #6B7280 |
| Aqua Line | Aqua | #06B6D4 |
| Rapid Metro | Navy | #1E3A5F |
| Green Branch | Light Green | #4ADE80 |

---

## Deployment Architecture

```
Android APK
    │
    └──► Render (Golang API)
              │
              ├──► Supabase / Neon PostgreSQL + PostGIS
              │
              └──► Python AI Service (Render / Railway)
                        │
                        └──► LLM Provider API (server-side only)
```
