-- +goose Up
-- +goose StatementBegin

-- Enable required extensions (PostGIS if available)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_available_extensions WHERE name = 'postgis') THEN
        CREATE EXTENSION IF NOT EXISTS "postgis";
    END IF;
END $$;

-- =====================================================
-- USERS
-- =====================================================
CREATE TABLE IF NOT EXISTS users (
    id            UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    name          VARCHAR(100) NOT NULL,
    email         VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role          VARCHAR(20)  NOT NULL DEFAULT 'user'
                  CHECK (role IN ('user', 'admin')),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);

-- =====================================================
-- REFRESH TOKENS
-- =====================================================
CREATE TABLE IF NOT EXISTS refresh_tokens (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash VARCHAR(255) NOT NULL UNIQUE,
    expires_at TIMESTAMPTZ NOT NULL,
    revoked    BOOLEAN     NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_refresh_tokens_user    ON refresh_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_refresh_tokens_expires ON refresh_tokens(expires_at);

-- =====================================================
-- METRO LINES
-- =====================================================
CREATE TABLE IF NOT EXISTS metro_lines (
    id             UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    line_name      VARCHAR(100) NOT NULL,
    line_code      VARCHAR(20)  NOT NULL UNIQUE,
    official_color VARCHAR(7)   NOT NULL,
    status         VARCHAR(20)  NOT NULL DEFAULT 'operational'
                   CHECK (status IN ('operational', 'partial', 'suspended')),
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- =====================================================
-- STATIONS
-- =====================================================
CREATE TABLE IF NOT EXISTS stations (
    id                  UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    official_name       VARCHAR(200) NOT NULL,
    display_name        VARCHAR(200) NOT NULL,
    aliases             TEXT[]       NOT NULL DEFAULT '{}',
    latitude            NUMERIC(9,6) NOT NULL,
    longitude           NUMERIC(9,6) NOT NULL,
    zone                VARCHAR(10),
    description         TEXT,
    verification_status VARCHAR(20)  NOT NULL DEFAULT 'demo'
                        CHECK (verification_status IN ('verified','estimated','demo')),
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_stations_coords ON stations(latitude, longitude);
CREATE INDEX IF NOT EXISTS idx_stations_name_fts ON stations USING GIN(
    to_tsvector('english', official_name || ' ' || display_name)
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'postgis') THEN
        ALTER TABLE stations ADD COLUMN IF NOT EXISTS location GEOGRAPHY(POINT, 4326);
        CREATE INDEX IF NOT EXISTS idx_stations_location ON stations USING GIST(location);
    END IF;
END $$;

-- =====================================================
-- STATION LINE NODES
-- A node represents a station's presence on a specific line
-- =====================================================
CREATE TABLE IF NOT EXISTS station_line_nodes (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    station_id           UUID NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    line_id              UUID NOT NULL REFERENCES metro_lines(id) ON DELETE CASCADE,
    sequence_index       INT  NOT NULL,
    platform_information TEXT,
    UNIQUE(station_id, line_id)
);

CREATE INDEX IF NOT EXISTS idx_sln_station ON station_line_nodes(station_id);
CREATE INDEX IF NOT EXISTS idx_sln_line    ON station_line_nodes(line_id);

-- =====================================================
-- RAIL CONNECTIONS (between adjacent stations on same line)
-- =====================================================
CREATE TABLE IF NOT EXISTS rail_connections (
    id                UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    from_node_id      UUID         NOT NULL REFERENCES station_line_nodes(id) ON DELETE CASCADE,
    to_node_id        UUID         NOT NULL REFERENCES station_line_nodes(id) ON DELETE CASCADE,
    estimated_minutes NUMERIC(5,2) NOT NULL CHECK (estimated_minutes > 0),
    distance_meters   INT,
    direction         VARCHAR(50),
    UNIQUE(from_node_id, to_node_id)
);

CREATE INDEX IF NOT EXISTS idx_rail_from ON rail_connections(from_node_id);
CREATE INDEX IF NOT EXISTS idx_rail_to   ON rail_connections(to_node_id);

-- =====================================================
-- TRANSFER CONNECTIONS (between lines at interchange stations)
-- =====================================================
CREATE TABLE IF NOT EXISTS transfer_connections (
    id                   UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    from_node_id         UUID         NOT NULL REFERENCES station_line_nodes(id) ON DELETE CASCADE,
    to_node_id           UUID         NOT NULL REFERENCES station_line_nodes(id) ON DELETE CASCADE,
    transfer_minutes     NUMERIC(5,2) NOT NULL DEFAULT 5.0,
    walking_distance     INT,
    accessibility_status VARCHAR(20)  NOT NULL DEFAULT 'unknown'
                         CHECK (accessibility_status IN ('accessible','limited','inaccessible','unknown')),
    verification_source  TEXT,
    UNIQUE(from_node_id, to_node_id)
);

CREATE INDEX IF NOT EXISTS idx_transfer_from ON transfer_connections(from_node_id);
CREATE INDEX IF NOT EXISTS idx_transfer_to   ON transfer_connections(to_node_id);

-- =====================================================
-- STATION EXITS
-- =====================================================
CREATE TABLE IF NOT EXISTS station_exits (
    id                   UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    station_id           UUID        NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    exit_identifier      VARCHAR(10) NOT NULL,
    latitude             NUMERIC(9,6),
    longitude            NUMERIC(9,6),
    nearby_landmark      TEXT,
    walking_notes        TEXT,
    accessibility_status VARCHAR(20) NOT NULL DEFAULT 'unknown'
                         CHECK (accessibility_status IN ('accessible','limited','inaccessible','unknown')),
    verification_status  VARCHAR(20) NOT NULL DEFAULT 'demo'
                         CHECK (verification_status IN ('verified','estimated','demo')),
    last_verified_at     TIMESTAMPTZ,
    created_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'postgis') THEN
        ALTER TABLE station_exits ADD COLUMN IF NOT EXISTS location GEOGRAPHY(POINT, 4326);
    END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_exits_station ON station_exits(station_id);

-- =====================================================
-- STATION FACILITIES
-- =====================================================
CREATE TABLE IF NOT EXISTS station_facilities (
    id               UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    station_id       UUID        NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    facility_type    VARCHAR(50) NOT NULL
                     CHECK (facility_type IN (
                       'lift','escalator','toilet','parking','atm',
                       'water','medical','waiting_area','lost_found',
                       'customer_service','retail'
                     )),
    latitude         NUMERIC(9,6),
    longitude        NUMERIC(9,6),
    description      TEXT,
    operating_status VARCHAR(20) NOT NULL DEFAULT 'unknown'
                     CHECK (operating_status IN ('operational','out_of_service','unknown')),
    verification_status VARCHAR(20) NOT NULL DEFAULT 'demo'
                        CHECK (verification_status IN ('verified','estimated','demo')),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_facilities_station ON station_facilities(station_id);
CREATE INDEX IF NOT EXISTS idx_facilities_type    ON station_facilities(facility_type);

-- =====================================================
-- COMMUNITY REPORTS
-- =====================================================
CREATE TABLE IF NOT EXISTS community_reports (
    id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     UUID        REFERENCES users(id) ON DELETE SET NULL,
    station_id  UUID        NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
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
    expires_at  TIMESTAMPTZ NOT NULL DEFAULT (now() + INTERVAL '24 hours'),
    verified_at TIMESTAMPTZ,
    verified_by UUID REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_reports_station ON community_reports(station_id);
CREATE INDEX IF NOT EXISTS idx_reports_status  ON community_reports(status);
CREATE INDEX IF NOT EXISTS idx_reports_expires ON community_reports(expires_at);
CREATE INDEX IF NOT EXISTS idx_reports_user    ON community_reports(user_id);

-- =====================================================
-- REPORT CONFIRMATIONS
-- =====================================================
CREATE TABLE IF NOT EXISTS report_confirmations (
    id         UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    report_id  UUID        NOT NULL REFERENCES community_reports(id) ON DELETE CASCADE,
    user_id    UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE(report_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_confirmations_report ON report_confirmations(report_id);

-- =====================================================
-- CROWD REPORTS
-- =====================================================
CREATE TABLE IF NOT EXISTS crowd_reports (
    id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     UUID        REFERENCES users(id) ON DELETE SET NULL,
    station_id  UUID        NOT NULL REFERENCES stations(id) ON DELETE CASCADE,
    node_id     UUID        REFERENCES station_line_nodes(id) ON DELETE SET NULL,
    crowd_level VARCHAR(20) NOT NULL
                CHECK (crowd_level IN ('low','moderate','high','very_high')),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    expires_at  TIMESTAMPTZ NOT NULL DEFAULT (now() + INTERVAL '2 hours')
);

CREATE INDEX IF NOT EXISTS idx_crowd_station ON crowd_reports(station_id);
CREATE INDEX IF NOT EXISTS idx_crowd_created ON crowd_reports(created_at);
CREATE INDEX IF NOT EXISTS idx_crowd_expires ON crowd_reports(expires_at);

-- =====================================================
-- SAVED JOURNEYS
-- =====================================================
CREATE TABLE IF NOT EXISTS saved_journeys (
    id                     UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                UUID         NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    source_station_id      UUID         NOT NULL REFERENCES stations(id),
    destination_station_id UUID         NOT NULL REFERENCES stations(id),
    label                  VARCHAR(100),
    created_at             TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_saved_journeys_user ON saved_journeys(user_id);

-- =====================================================
-- USER PREFERENCES
-- =====================================================
CREATE TABLE IF NOT EXISTS user_preferences (
    user_id                  UUID        PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    preferred_theme          VARCHAR(10) NOT NULL DEFAULT 'system'
                             CHECK (preferred_theme IN ('light','dark','system')),
    walking_preference       VARCHAR(20) NOT NULL DEFAULT 'moderate'
                             CHECK (walking_preference IN ('minimal','moderate','active')),
    accessibility_preference BOOLEAN     NOT NULL DEFAULT false,
    notification_preferences JSONB       NOT NULL DEFAULT '{}'::jsonb,
    updated_at               TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- =====================================================
-- HELPER FUNCTION: auto-update updated_at
-- =====================================================
CREATE OR REPLACE FUNCTION trigger_set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER set_updated_at_users
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER set_updated_at_stations
    BEFORE UPDATE ON stations
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER set_updated_at_facilities
    BEFORE UPDATE ON station_facilities
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DROP TRIGGER IF EXISTS set_updated_at_facilities ON station_facilities;
DROP TRIGGER IF EXISTS set_updated_at_stations ON stations;
DROP TRIGGER IF EXISTS set_updated_at_users ON users;
DROP FUNCTION IF EXISTS trigger_set_updated_at();
DROP TABLE IF EXISTS user_preferences;
DROP TABLE IF EXISTS saved_journeys;
DROP TABLE IF EXISTS crowd_reports;
DROP TABLE IF EXISTS report_confirmations;
DROP TABLE IF EXISTS community_reports;
DROP TABLE IF EXISTS station_facilities;
DROP TABLE IF EXISTS station_exits;
DROP TABLE IF EXISTS transfer_connections;
DROP TABLE IF EXISTS rail_connections;
DROP TABLE IF EXISTS station_line_nodes;
DROP TABLE IF EXISTS stations;
DROP TABLE IF EXISTS metro_lines;
DROP TABLE IF EXISTS refresh_tokens;
DROP TABLE IF EXISTS users;
-- +goose StatementEnd
