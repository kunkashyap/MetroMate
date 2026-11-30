# MetroMate — Database Schema

## Entity Relationship Overview

```
users ──────────────────────────────────────────────────┐
  │                                                      │
  ├── saved_journeys                                     │
  ├── user_preferences                                   │
  ├── community_reports ──── report_confirmations        │
  └── crowd_reports                                      │
                                                         │
stations ──────────────────────────────────────────────-─┘
  │
  ├── station_line_nodes ──── metro_lines
  │       │
  │       ├── rail_connections (from_node ↔ to_node)
  │       └── transfer_connections (from_node ↔ to_node)
  │
  ├── station_exits
  └── station_facilities
```

---

## Table Definitions

### users
```sql
CREATE TABLE users (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name          VARCHAR(100) NOT NULL,
    email         VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role          VARCHAR(20)  NOT NULL DEFAULT 'user'
                  CHECK (role IN ('user', 'admin')),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

### metro_lines
```sql
CREATE TABLE metro_lines (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    line_name    VARCHAR(100) NOT NULL,
    line_code    VARCHAR(20)  NOT NULL UNIQUE,
    official_color VARCHAR(7) NOT NULL,
    status       VARCHAR(20)  NOT NULL DEFAULT 'operational'
                 CHECK (status IN ('operational', 'partial', 'suspended')),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

### stations
```sql
CREATE TABLE stations (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    official_name       VARCHAR(200) NOT NULL,
    display_name        VARCHAR(200) NOT NULL,
    aliases             TEXT[]       NOT NULL DEFAULT '{}',
    latitude            NUMERIC(9,6) NOT NULL,
    longitude           NUMERIC(9,6) NOT NULL,
    location            GEOGRAPHY(POINT, 4326),
    zone                VARCHAR(10),
    description         TEXT,
    verification_status VARCHAR(20)  NOT NULL DEFAULT 'demo'
                        CHECK (verification_status IN ('verified','estimated','demo')),
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_stations_location ON stations USING GIST(location);
CREATE INDEX idx_stations_name ON stations USING GIN(to_tsvector('english', official_name || ' ' || display_name));
```

### station_line_nodes
```sql
CREATE TABLE station_line_nodes (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    station_id           UUID NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    line_id              UUID NOT NULL REFERENCES metro_lines(id) ON DELETE CASCADE,
    sequence_index       INT  NOT NULL,
    platform_information TEXT,
    UNIQUE(station_id, line_id)
);
CREATE INDEX idx_sln_station ON station_line_nodes(station_id);
CREATE INDEX idx_sln_line    ON station_line_nodes(line_id);
```

### rail_connections
```sql
CREATE TABLE rail_connections (
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    from_node_id      UUID NOT NULL REFERENCES station_line_nodes(id) ON DELETE CASCADE,
    to_node_id        UUID NOT NULL REFERENCES station_line_nodes(id) ON DELETE CASCADE,
    estimated_minutes NUMERIC(5,2) NOT NULL CHECK (estimated_minutes > 0),
    distance_meters   INT,
    direction         VARCHAR(50),
    UNIQUE(from_node_id, to_node_id)
);
```

### transfer_connections
```sql
CREATE TABLE transfer_connections (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    from_node_id         UUID NOT NULL REFERENCES station_line_nodes(id) ON DELETE CASCADE,
    to_node_id           UUID NOT NULL REFERENCES station_line_nodes(id) ON DELETE CASCADE,
    transfer_minutes     NUMERIC(5,2) NOT NULL DEFAULT 5.0,
    walking_distance     INT,
    accessibility_status VARCHAR(20) NOT NULL DEFAULT 'unknown'
                         CHECK (accessibility_status IN ('accessible','limited','inaccessible','unknown')),
    verification_source  TEXT,
    UNIQUE(from_node_id, to_node_id)
);
```

### station_exits
```sql
CREATE TABLE station_exits (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    station_id          UUID NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    exit_identifier     VARCHAR(10) NOT NULL,
    latitude            NUMERIC(9,6),
    longitude           NUMERIC(9,6),
    location            GEOGRAPHY(POINT, 4326),
    nearby_landmark     TEXT,
    walking_notes       TEXT,
    accessibility_status VARCHAR(20) NOT NULL DEFAULT 'unknown'
                         CHECK (accessibility_status IN ('accessible','limited','inaccessible','unknown')),
    verification_status VARCHAR(20) NOT NULL DEFAULT 'demo'
                        CHECK (verification_status IN ('verified','estimated','demo')),
    last_verified_at    TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

### station_facilities
```sql
CREATE TABLE station_facilities (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    station_id       UUID NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    facility_type    VARCHAR(50) NOT NULL
                     CHECK (facility_type IN (
                       'lift','escalator','toilet','parking',
                       'atm','water','medical','waiting_area',
                       'lost_found','customer_service','retail'
                     )),
    latitude         NUMERIC(9,6),
    longitude        NUMERIC(9,6),
    description      TEXT,
    operating_status VARCHAR(20) NOT NULL DEFAULT 'unknown'
                     CHECK (operating_status IN ('operational','out_of_service','unknown')),
    verification_status VARCHAR(20) NOT NULL DEFAULT 'demo',
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

### community_reports
```sql
CREATE TABLE community_reports (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE SET NULL,
    station_id  UUID NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    category    VARCHAR(50) NOT NULL
                CHECK (category IN (
                  'crowded_platform','heavy_queue','broken_lift',
                  'broken_escalator','blocked_entrance','cleanliness',
                  'facility_issue','other'
                )),
    description TEXT,
    status      VARCHAR(20) NOT NULL DEFAULT 'pending'
                CHECK (status IN ('pending','under_review','verified','rejected','expired')),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    expires_at  TIMESTAMPTZ NOT NULL DEFAULT now() + INTERVAL '24 hours',
    verified_at TIMESTAMPTZ,
    verified_by UUID REFERENCES users(id)
);
CREATE INDEX idx_reports_station ON community_reports(station_id);
CREATE INDEX idx_reports_status  ON community_reports(status);
CREATE INDEX idx_reports_expires ON community_reports(expires_at);
```

### report_confirmations
```sql
CREATE TABLE report_confirmations (
    id        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    report_id UUID NOT NULL REFERENCES community_reports(id) ON DELETE CASCADE,
    user_id   UUID NOT NULL REFERENCES users(id)  ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE(report_id, user_id)
);
```

### crowd_reports
```sql
CREATE TABLE crowd_reports (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id        UUID NOT NULL REFERENCES users(id) ON DELETE SET NULL,
    station_id     UUID NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    node_id        UUID REFERENCES station_line_nodes(id),
    crowd_level    VARCHAR(20) NOT NULL
                   CHECK (crowd_level IN ('low','moderate','high','very_high')),
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    expires_at     TIMESTAMPTZ NOT NULL DEFAULT now() + INTERVAL '2 hours'
);
CREATE INDEX idx_crowd_station   ON crowd_reports(station_id);
CREATE INDEX idx_crowd_created   ON crowd_reports(created_at);
CREATE INDEX idx_crowd_expires   ON crowd_reports(expires_at);
```

### saved_journeys
```sql
CREATE TABLE saved_journeys (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id              UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    source_station_id    UUID NOT NULL REFERENCES stations(id),
    destination_station_id UUID NOT NULL REFERENCES stations(id),
    label                VARCHAR(100),
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_saved_journeys_user ON saved_journeys(user_id);
```

### user_preferences
```sql
CREATE TABLE user_preferences (
    user_id                  UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    preferred_theme          VARCHAR(10)  NOT NULL DEFAULT 'system'
                             CHECK (preferred_theme IN ('light','dark','system')),
    walking_preference       VARCHAR(20)  NOT NULL DEFAULT 'moderate'
                             CHECK (walking_preference IN ('minimal','moderate','active')),
    accessibility_preference BOOLEAN      NOT NULL DEFAULT false,
    notification_preferences JSONB        NOT NULL DEFAULT '{}'::jsonb,
    updated_at               TIMESTAMPTZ  NOT NULL DEFAULT now()
);
```

---

## Indexes Summary

| Table | Index | Type |
|---|---|---|
| stations | location | GIST (PostGIS) |
| stations | name text search | GIN |
| station_line_nodes | station_id | BTREE |
| station_line_nodes | line_id | BTREE |
| community_reports | station_id | BTREE |
| community_reports | expires_at | BTREE |
| crowd_reports | station_id | BTREE |
| crowd_reports | expires_at | BTREE |
| saved_journeys | user_id | BTREE |

---

## Relationships

- One station → many station_line_nodes (one per line it appears on)
- One metro_line → many station_line_nodes
- Two station_line_nodes → one rail_connection (directed)
- Two station_line_nodes → one transfer_connection (at interchange)
- One station → many exits, facilities, reports, crowd_reports
- One user → many reports, confirmations, saved_journeys, one preference record
