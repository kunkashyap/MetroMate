# MetroMate — Testing Guide

MetroMate includes test coverage across the Go backend, the graph-based routing engine, and the Flutter mobile application.

---

## 1. Go Backend Tests

### Running Unit Tests
From the `services/api` directory:
```bash
cd services/api
go test -v ./...
```

### Routing Engine Fixture Tests (`internal/journey/engine_test.go`)
Tests include:
- `TestSameStationRoute`: Verifies 0 minutes and 0 transfers when origin equals destination.
- `TestSingleLineDirectRoute`: Tests accurate travel time calculation on a single line.
- `TestInterchangeRoute`: Tests transfer penalty calculation and line change tracking.
- `TestUnreachableStation`: Asserts error return when no path connects two stations.
- `TestAccessibilityFiltering`: Verifies that `accessible` preference eliminates inaccessible interchange edges.

### Authentication & Token Tests (`internal/auth/service_test.go`)
Tests include:
- `TestPasswordHashingAndVerification`: bcrypt cost 12 verification and mismatch rejection.
- `TestTokenGenerationAndValidation`: JWT creation, claim checks, and refresh vs access token type segregation.

---

## 2. Flutter Mobile Application Tests

### Running Widget Tests
From the `apps/mobile` directory:
```bash
cd apps/mobile
flutter test
```

### Static Analysis
```bash
cd apps/mobile
flutter analyze
```

### Tested Scenarios (`apps/mobile/test/widget_test.dart`)
- **Station Model Deserialization**: Validates parsing of JSON station entities, aliases, and coordinates.
- **RouteResult Model Serialization**: Validates parsing of multi-step routes with transfers.
- **MetroLineBadge Rendering**: Verifies color parsing and badge labeling for metro lines.
- **VerificationBadge**: Validates status chip text mapping for `verified`, `estimated`, `community`, and `demo`.

---

## 3. End-to-End Integration Verification

Run the full stack locally via Docker Compose:
```bash
docker compose up --build
```
Verify the health endpoint:
```bash
curl http://localhost:8080/health
curl http://localhost:8080/ready
```
Verify station search:
```bash
curl "http://localhost:8080/api/v1/stations/search?q=Rajiv"
```
Verify journey routing:
```bash
curl -X POST http://localhost:8080/api/v1/journeys/plan \
  -H "Content-Type: application/json" \
  -d '{"from_station_id":"b0000001-0000-0000-0000-000000000001","to_station_id":"b0000001-0000-0000-0000-000000000005","preference":"fastest"}'
```
