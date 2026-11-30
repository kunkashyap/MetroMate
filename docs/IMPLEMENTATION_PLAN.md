# MetroMate — Implementation Plan

## Project Overview

MetroMate is a full-stack metro companion application for Delhi Metro.  
Stack: Flutter + Golang + PostgreSQL/PostGIS + Python AI Service.

---

## Phase 0 — Audit and Planning ✅

**Status: Complete**

- [x] Repository inspected (greenfield)
- [x] Architecture documented
- [x] Technology stack finalized
- [x] Implementation order established

---

## Phase 1 — Backend and Database Foundation

**Target:** Functional Go API with authentication, station data, and PostgreSQL.

### 1.1 Go Project Setup
- [ ] `go.mod` initialization
- [ ] Chi router setup
- [ ] Configuration via environment variables
- [ ] Structured logging (slog)
- [ ] Health endpoints
- [ ] Graceful shutdown
- [ ] CORS middleware
- [ ] Rate limiting middleware

### 1.2 Database
- [ ] PostgreSQL schema design
- [ ] Goose migrations
- [ ] PostGIS extension
- [ ] Connection pooling (pgx)
- [ ] Geospatial indexes

### 1.3 Authentication
- [ ] User registration (bcrypt)
- [ ] Login + JWT generation
- [ ] Access + refresh token rotation
- [ ] Protected middleware
- [ ] Role-based authorization

### 1.4 Station Data
- [ ] Station, Line, StationLineNode models
- [ ] Rail connections, Transfer connections
- [ ] Seed data: 5 priority stations
- [ ] Station search API
- [ ] Nearby stations (PostGIS)

---

## Phase 2 — Metro Routing Engine

**Target:** Tested graph-based Dijkstra route engine.

- [ ] Graph representation (StationLineNodes)
- [ ] Dijkstra implementation with priority queue
- [ ] Multiple optimization modes
- [ ] Interchange handling
- [ ] Route result serialization
- [ ] Journey plan API endpoint
- [ ] Unit tests with known fixtures

---

## Phase 3 — Flutter Mobile MVP

**Target:** Functional Android app connected to real backend.

- [ ] Flutter project initialization (Riverpod, GoRouter, Dio)
- [ ] Design system (tokens, theme, components)
- [ ] Splash + Onboarding
- [ ] Authentication screens
- [ ] Home Dashboard
- [ ] Station search + autocomplete
- [ ] Journey planner
- [ ] Route results display
- [ ] Journey details timeline
- [ ] Station details screen
- [ ] API integration layer
- [ ] Error states, loading states, empty states

---

## Phase 4 — Station Intelligence and Community

**Target:** Reports, CrowdSense, exits, facilities.

- [ ] Exit finder screen
- [ ] Facility directory
- [ ] Accessibility information
- [ ] Report submission
- [ ] Report verification lifecycle
- [ ] CrowdSense aggregation
- [ ] Interactive station map
- [ ] Admin moderation endpoints

---

## Phase 5 — AI and Analytics

**Target:** Working AI journey assistant.

- [ ] Python FastAPI service
- [ ] Tool-calling bridge in Go
- [ ] AI chat interface in Flutter
- [ ] Crowd trend analysis
- [ ] Fallback when LLM unavailable

---

## Phase 6 — Testing, Optimization, Deployment

**Target:** Deployable, tested product.

- [ ] Go unit tests
- [ ] Flutter widget tests
- [ ] Security review
- [ ] Performance optimization
- [ ] Render deployment configuration
- [ ] Android release APK
- [ ] Complete documentation

---

## Pilot Station Coverage

| Station | Lines | Priority |
|---|---|---|
| Rajiv Chowk | Blue, Yellow | P0 |
| Kashmere Gate | Red, Yellow, Violet | P0 |
| Hauz Khas | Yellow, Magenta | P0 |
| Central Secretariat | Yellow, Violet | P0 |
| Millennium City Centre Gurugram | Yellow | P0 |

Additional stations will be added as the network graph is populated.

---

## Data Policy

All data displayed in the application must be labeled with one of:

| Label | Meaning |
|---|---|
| `verified` | Confirmed from official/trusted source |
| `community` | User-submitted, unverified |
| `estimated` | Calculated estimate, not measured |
| `demo` | Synthetic fixture data for development |
| `static` | Official schedule, may not reflect current operations |
