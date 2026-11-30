# MetroMate — Intelligent Delhi Metro Companion

> **Every Metro Journey, Made Smarter.**

MetroMate is an intelligent, full-stack metro companion designed for Delhi Metro commuters. While conventional transit applications focus purely on static station-to-station routing, MetroMate addresses the challenges commuters face throughout the journey:
- Finding the exact station entrance & exit gates for nearby landmarks.
- Navigating complex interchange stations (Rajiv Chowk, Kashmere Gate, Hauz Khas).
- Locating operational lifts and escalators for accessibility.
- Understanding real-time crowd conditions powered by fellow commuters (CrowdSense).
- Reporting station problems (broken escalators, heavy ticketing queues).
- Contextual journey assistance via an AI Journey Assistant with server-side tool calling and deterministic fallback.

---

## Architecture Overview

MetroMate is engineered as a production-ready monorepo:

```
metromate/
├── apps/
│   └── mobile/              # Flutter cross-platform mobile application (Android-first)
├── services/
│   ├── api/                 # Golang REST API & Graph Routing Engine (Chi + pgx)
│   └── ai/                  # Python FastAPI AI Assistant (Tool Calling + Fallback)
├── data/
│   ├── metro/               # Verified pilot station datasets & CSV sources
│   └── sample/              # Delhi Metro line codes and color palettes
├── infra/
│   ├── docker/              # Dockerfile and PostgreSQL PostGIS initialization scripts
│   └── deployment/          # Render and cloud configuration manifests
└── docs/                    # Technical specs, architecture, database schemas, and guides
```

```
┌──────────────────────────────────────┐
│       Flutter Mobile Client          │
│   (Riverpod, GoRouter, FlutterMap)   │
└──────────────────┬───────────────────┘
                   │ HTTPS REST
                   ▼
┌──────────────────────────────────────┐
│         Golang API Server            │
│       (Chi Router + pgxpool)         │
│                                      │
│  • Dijkstra Routing Engine           │
│  • JWT Auth & bcrypt (Cost 12)       │
│  • CrowdSense Aggregation Engine     │
│  • Community Reports Lifecycle       │
│  • Deterministic DB Fallback         │
└──────────┬───────────────────┬───────┘
           │                   │
           ▼                   ▼
┌────────────────────┐   ┌───────────────────────┐
│ PostgreSQL 16      │   │  Python AI Service    │
│ + PostGIS          │   │  (FastAPI + LLM Tools)│
└────────────────────┘   └───────────────────────┘
```

---

## Technology Stack

| Layer | Technologies |
|---|---|
| **Mobile Client** | Flutter 3.22+, Dart, Riverpod, GoRouter, Dio, FlutterMap (OpenStreetMap), Geolocator |
| **Backend API** | Golang 1.22+, Chi Router, pgx v5, Goose Migrations, JWT (`golang-jwt/jwt/v5`), bcrypt |
| **Database** | PostgreSQL 16+ with PostGIS spatial extension |
| **AI / Assistant** | Python 3.11+, FastAPI, Gemini API / OpenAI function calling, scikit-learn |
| **DevOps / Infra** | Docker, Docker Compose, Render, Supabase |

---

## Core Routing Engine

The routing engine (`services/api/internal/journey/engine.go`) implements **Dijkstra's Shortest Path Algorithm** with a priority queue (min-heap) over a directed network graph:
- **Station-Line Nodes (`StationLineNode`)**: Each station's appearance on a specific line is modeled as a distinct graph node (e.g., `Rajiv Chowk (Yellow)` and `Rajiv Chowk (Blue)`).
- **Edge Weight Function**:
  $$\text{Cost} = \text{Travel Time} + \text{Transfer Penalty} + (\text{Walking Distance} \times \text{Multiplier})$$
- **Routing Preferences Supported**:
  - `fastest`: Minimizes overall journey duration.
  - `fewest_interchanges`: Heavily penalizes line transfers to favor single-train rides.
  - `accessible`: Eliminates inaccessible transfer edges to ensure step-free travel.

---

## Quick Start (Local Development)

### 1. Clone the repository
```bash
git clone https://github.com/metromate/metromate.git
cd kunalproject
```

### 2. Configure Environment Variables
Copy the example environment file:
```bash
cp .env.example .env
```

### 3. Run with Docker Compose (Recommended)
This starts PostgreSQL 16 with PostGIS, the Go API server, and the Python AI service simultaneously:
```bash
docker compose up --build
```
The services will be available at:
- **Go API Backend:** `http://localhost:8080`
- **Health Check:** `http://localhost:8080/health`
- **AI Microservice:** `http://localhost:8090/health`
- **PostgreSQL Database:** `localhost:5432`

---

## Manual Component Setup

### Database & Migrations
Ensure PostgreSQL 15+ is installed with the PostGIS extension.
```bash
# Windows / Linux
psql -U postgres -c "CREATE DATABASE metromate;"
psql -U postgres -c "CREATE USER metromate WITH PASSWORD 'metromate_dev';"
psql -U postgres -c "GRANT ALL PRIVILEGES ON DATABASE metromate TO metromate;"
psql -U metromate -d metromate -c "CREATE EXTENSION IF NOT EXISTS postgis;"

# Run migrations
cd services/api
go install github.com/pressly/goose/v3/cmd/goose@latest
goose -dir migrations postgres "postgres://metromate:metromate_dev@localhost:5432/metromate?sslmode=disable" up
```

### Running the Go Backend
```bash
cd services/api
go run cmd/server/main.go
```

### Running the Python AI Assistant
```bash
cd services/ai
python -m venv venv
# On Windows:
.\venv\Scripts\activate
# On Linux/macOS:
source venv/bin/activate

pip install -r requirements.txt
uvicorn app.main:app --port 8090 --reload
```

### Running the Flutter Mobile App
```bash
cd apps/mobile
flutter pub get
flutter run
```

---

## Testing

Run tests across all layers:

```bash
# Go unit tests & Dijkstra routing tests
cd services/api
go test -v ./...

# Flutter widget and serialization tests
cd apps/mobile
flutter test
```

---

## Documentation Index

- [Architecture & Design Details](docs/ARCHITECTURE.md)
- [Database Schema & Migrations](docs/DATABASE_SCHEMA.md)
- [REST API Documentation](docs/API_DOCUMENTATION.md)
- [Testing & Quality Verification](docs/TESTING.md)
- [Data Sources & Integrity Policy](docs/DATA_SOURCES.md)
- [Production Deployment Guide](docs/DEPLOYMENT.md)
- [Development Status](docs/DEVELOPMENT_STATUS.md)

---

## License

This project is licensed under the MIT License.
OpenStreetMap map data © OpenStreetMap contributors under ODbL.
