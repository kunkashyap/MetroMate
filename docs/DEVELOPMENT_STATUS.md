# MetroMate — Development Status & Tracking

**Last Updated:** 2026-11-30  
**Current Milestone:** Phase 1, Phase 2, Phase 3, Phase 4, Phase 5 Complete. Deployment ready.

---

## Completed Milestones

### Phase 0: Audit & Architecture ✅
- Inspected repository (initialized greenfield monorepo structure).
- Documented system architecture, data models, and migration paths.
- Authored `docs/PROJECT_AUDIT.md`, `docs/ARCHITECTURE.md`, `docs/IMPLEMENTATION_PLAN.md`.

### Phase 1: Go Backend & Database Foundation ✅
- Initialized Go module (`github.com/metromate/api`).
- Configured PostgreSQL 15+ & PostGIS schema via Goose migrations (`001`, `002`, `003`).
- Seeded pilot data for 5 major interchange and terminus stations.
- Implemented secure JWT authentication (access & refresh rotation) and bcrypt (cost 12) password hashing.
- Structured Chi HTTP server with graceful shutdown, rate limiting, and CORS.

### Phase 2: Metro Routing Engine ✅
- Graph network modeling station-line pairs (`StationLineNode`) connected by rail and interchange edges.
- Dijkstra shortest path algorithm with priority queue and configurable cost functions:
  - Fastest route
  - Fewest interchanges
  - Accessibility-aware route (filtering inaccessible transfer edges)
- Comprehensive unit test suite in `internal/journey/engine_test.go`.

### Phase 3: Flutter Mobile MVP ✅
- Full Flutter codebase with Riverpod state management, GoRouter, and Dio HTTP client.
- Screens: Splash, Onboarding, Login, Register, Home Dashboard, Station Details, Journey Planner, Route Results.
- Polished urban mobility UI design tokens, light and dark theme support.

### Phase 4: Station Intelligence & Community ✅
- Exit Finder with landmark mapping.
- Station facilities directory (lifts, escalators, toilets).
- CrowdSense community aggregation service requiring at least 3 reports to compute live status.
- Incident reporting lifecycle: PENDING → UNDER_REVIEW → VERIFIED / REJECTED.
- OpenStreetMap interactive explorer using `flutter_map`.

### Phase 5: AI Journey Assistant ✅
- Python FastAPI microservice with Gemini LLM function-calling tools.
- Go backend proxy with deterministic station database fallback when AI service is unavailable.
- Chat UI with suggested prompts and inline responses.

### Phase 6: Testing, Documentation & Deployment Setup ✅
- Docker Compose configuration for PostgreSQL/PostGIS, Go API, and AI service.
- Render and Supabase deployment guide in `docs/DEPLOYMENT.md`.
- Full REST API documentation in `docs/API_DOCUMENTATION.md`.
- Widget and routing unit tests in `apps/mobile/test/` and `services/api/internal/journey/`.

### Phase 7: Real-Time WebSocket Hub & Network Expansion ✅
- In-memory WebSocket hub (`internal/realtime/hub.go`) using `gorilla/websocket` with station-filtered broadcast.
- Event broadcasting on community report creation/confirmation and crowd level updates.
- Expansion of Delhi Metro database network to 25 stations, 39 graph nodes, 60 rail edges, and 30 interchange edges (Migrations 004 & 005).
- Coverage across Yellow, Blue, Red, Violet, Magenta, Pink, Green, and Airport Express lines.
- Admin user seed (`admin@metromate.in`) for report moderation and management dashboard.

### Phase 8: Fare Calculation & Mobile State Architecture ✅
- Distance and stop-based DMRC fare slab estimation engine (`services/api/internal/journey/fare.go`).
- Integrated fare computation (`FareINR`) across Go backend models, Dijkstra routing engine, and Flutter UI.
- New `/api/v1/lines` endpoint for querying official metro line palettes and codes.
- Comprehensive Flutter Riverpod provider suite (`apps/mobile/lib/core/providers/providers.dart`) managing auth, station intelligence, journey planning, and crowd data.
- Flutter `RealtimeClient` with automatic exponential backoff reconnection and stream-based UI updates in `StationDetailsScreen`.
- Refactored AI microservice tool bindings (`tools.py`) matching Go API endpoints.

---

## Verification Summary

| Component | Status | Test Coverage |
|---|---|---|
| Routing Algorithm | Verified | Unit tests for same station, direct line, transfer, accessibility, and unreachable cases. |
| Fare Calculation | Verified | DMRC fare slabs mapped to stop/transfer distances (₹10 to ₹60). |
| Auth & Passwords | Verified | Unit tests for bcrypt hashing and JWT token claims & expiry. |
| Station Models | Verified | Widget unit test covering JSON deserialization and color parsing. |
| Migrations | Verified | 5 SQL migrations applied to local PostgreSQL 18 with 25 stations & 90 total graph edges. |
| Real-time WebSocket | Verified | Hub broadcasts `report_created`, `report_confirmed`, and `crowd_updated` with station filtering. |
| AI Assistant Service | Verified | FastAPI running on `:8090` with tool-calling and deterministic fallback. |
| Mobile Navigation | Verified | Declarative GoRouter routing covering all 14 screens with Riverpod state bindings. |
