-- +goose Up
-- +goose StatementBegin

-- =====================================================
-- SEED: METRO LINES (Delhi Metro)
-- All data is labeled as DEMO / demonstration fixtures.
-- Verify against official DMRC sources before production use.
-- =====================================================

INSERT INTO metro_lines (id, line_name, line_code, official_color, status) VALUES
  ('a0000001-0000-0000-0000-000000000001', 'Red Line',           'RED',          '#E63946', 'operational'),
  ('a0000001-0000-0000-0000-000000000002', 'Yellow Line',        'YELLOW',       '#F4C430', 'operational'),
  ('a0000001-0000-0000-0000-000000000003', 'Blue Line',          'BLUE',         '#2563EB', 'operational'),
  ('a0000001-0000-0000-0000-000000000004', 'Green Line',         'GREEN',        '#16A34A', 'operational'),
  ('a0000001-0000-0000-0000-000000000005', 'Violet Line',        'VIOLET',       '#7C3AED', 'operational'),
  ('a0000001-0000-0000-0000-000000000006', 'Orange Line',        'ORANGE',       '#EA580C', 'operational'),
  ('a0000001-0000-0000-0000-000000000007', 'Magenta Line',       'MAGENTA',      '#DB2777', 'operational'),
  ('a0000001-0000-0000-0000-000000000008', 'Pink Line',          'PINK',         '#EC4899', 'operational'),
  ('a0000001-0000-0000-0000-000000000009', 'Grey Line',          'GREY',         '#6B7280', 'operational'),
  ('a0000001-0000-0000-0000-000000000010', 'Aqua Line',          'AQUA',         '#06B6D4', 'operational'),
  ('a0000001-0000-0000-0000-000000000011', 'Rapid Metro',        'RAPID',        '#1E3A5F', 'operational'),
  ('a0000001-0000-0000-0000-000000000012', 'Green Branch Line',  'GREEN_BRANCH', '#4ADE80', 'operational')
ON CONFLICT (line_code) DO NOTHING;

-- =====================================================
-- SEED: PILOT STATIONS
-- 5 priority stations for MVP demonstration.
-- Coordinates approximate — verify against DMRC before production.
-- verification_status = 'demo' throughout.
-- =====================================================

INSERT INTO stations (id, official_name, display_name, aliases, latitude, longitude, location, zone, description, verification_status) VALUES
  (
    'b0000001-0000-0000-0000-000000000001',
    'Rajiv Chowk',
    'Rajiv Chowk',
    ARRAY['Connaught Place', 'CP Metro', 'Rajiv Chowk Metro'],
    28.6328, 77.2197,
    ST_SetSRID(ST_MakePoint(77.2197, 28.6328), 4326)::geography,
    '1',
    'Major interchange station at Connaught Place, connecting Yellow and Blue lines. One of the busiest stations in the Delhi Metro network. [DEMO DATA]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000002',
    'Kashmere Gate',
    'Kashmere Gate',
    ARRAY['Kashmiri Gate', 'Kashmere Gate Metro'],
    28.6673, 77.2284,
    ST_SetSRID(ST_MakePoint(77.2284, 28.6673), 4326)::geography,
    '1',
    'Major interchange station connecting Red, Yellow, and Violet lines. Gateway to Old Delhi. [DEMO DATA]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000003',
    'Hauz Khas',
    'Hauz Khas',
    ARRAY['Hauz Khas Metro', 'HK Metro'],
    28.5431, 77.2066,
    ST_SetSRID(ST_MakePoint(77.2066, 28.5431), 4326)::geography,
    '2',
    'Interchange station connecting Yellow and Magenta lines. Serves South Delhi residential and commercial areas. [DEMO DATA]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000004',
    'Central Secretariat',
    'Central Secretariat',
    ARRAY['Secretariat Metro', 'CS Metro'],
    28.6151, 77.2097,
    ST_SetSRID(ST_MakePoint(77.2097, 28.6151), 4326)::geography,
    '1',
    'Interchange station connecting Yellow and Violet lines. Serves government offices in Lutyens Delhi. [DEMO DATA]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000005',
    'Millennium City Centre Gurugram',
    'Millennium City Centre',
    ARRAY['MCC', 'Gurugram Metro', 'Gurgaon Metro', 'Millennium City'],
    28.4595, 77.0266,
    ST_SetSRID(ST_MakePoint(77.0266, 28.4595), 4326)::geography,
    '6',
    'Southern terminus of the Yellow Line, serving the Gurugram business district. [DEMO DATA]',
    'demo'
  )
ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- SEED: STATION LINE NODES
-- Each station-line combination = one node in the routing graph
-- =====================================================

-- Rajiv Chowk: Blue Line (node 1) + Yellow Line (node 2)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000001', 'b0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000003', 20, 'Blue Line Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000002', 'b0000001-0000-0000-0000-000000000001', 'a0000001-0000-0000-0000-000000000002', 15, 'Yellow Line Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Kashmere Gate: Red Line + Yellow Line + Violet Line
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000003', 'b0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000001', 10, 'Red Line Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000004', 'b0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000002', 5,  'Yellow Line Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000005', 'b0000001-0000-0000-0000-000000000002', 'a0000001-0000-0000-0000-000000000005', 3,  'Violet Line Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Hauz Khas: Yellow Line + Magenta Line
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000006', 'b0000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000002', 25, 'Yellow Line Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000007', 'b0000001-0000-0000-0000-000000000003', 'a0000001-0000-0000-0000-000000000007', 10, 'Magenta Line Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Central Secretariat: Yellow Line + Violet Line
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000008', 'b0000001-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000002', 18, 'Yellow Line Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000009', 'b0000001-0000-0000-0000-000000000004', 'a0000001-0000-0000-0000-000000000005', 5,  'Violet Line Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Millennium City Centre: Yellow Line only (terminus)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000010', 'b0000001-0000-0000-0000-000000000005', 'a0000001-0000-0000-0000-000000000002', 37, 'Yellow Line Terminal Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- =====================================================
-- SEED: RAIL CONNECTIONS (Yellow Line segment)
-- Kashmere Gate → Rajiv Chowk → Central Secretariat → Hauz Khas → Millennium City Centre
-- Travel times are estimates based on published DMRC averages. [DEMO]
-- =====================================================

-- Yellow Line: Kashmere Gate ↔ Rajiv Chowk (~6 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000004', 'c0000001-0000-0000-0000-000000000002', 6.0, 'Southbound'),
  ('c0000001-0000-0000-0000-000000000002', 'c0000001-0000-0000-0000-000000000004', 6.0, 'Northbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Yellow Line: Rajiv Chowk ↔ Central Secretariat (~4 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000002', 'c0000001-0000-0000-0000-000000000008', 4.0, 'Southbound'),
  ('c0000001-0000-0000-0000-000000000008', 'c0000001-0000-0000-0000-000000000002', 4.0, 'Northbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Yellow Line: Central Secretariat ↔ Hauz Khas (~12 min, multiple intermediate stops)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000008', 'c0000001-0000-0000-0000-000000000006', 12.0, 'Southbound'),
  ('c0000001-0000-0000-0000-000000000006', 'c0000001-0000-0000-0000-000000000008', 12.0, 'Northbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Yellow Line: Hauz Khas ↔ Millennium City Centre (~28 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000006', 'c0000001-0000-0000-0000-000000000010', 28.0, 'Southbound to Gurugram'),
  ('c0000001-0000-0000-0000-000000000010', 'c0000001-0000-0000-0000-000000000006', 28.0, 'Northbound to Delhi')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- =====================================================
-- SEED: TRANSFER CONNECTIONS (at interchange stations)
-- =====================================================

-- Rajiv Chowk: Blue ↔ Yellow (5 min transfer estimate [DEMO])
INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  ('c0000001-0000-0000-0000-000000000001', 'c0000001-0000-0000-0000-000000000002', 5.0, 150, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000002', 'c0000001-0000-0000-0000-000000000001', 5.0, 150, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Kashmere Gate: Red ↔ Yellow ↔ Violet (5 min each [DEMO])
INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  ('c0000001-0000-0000-0000-000000000003', 'c0000001-0000-0000-0000-000000000004', 5.0, 200, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000004', 'c0000001-0000-0000-0000-000000000003', 5.0, 200, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000003', 'c0000001-0000-0000-0000-000000000005', 7.0, 300, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000005', 'c0000001-0000-0000-0000-000000000003', 7.0, 300, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000004', 'c0000001-0000-0000-0000-000000000005', 5.0, 200, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000005', 'c0000001-0000-0000-0000-000000000004', 5.0, 200, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Hauz Khas: Yellow ↔ Magenta (6 min [DEMO])
INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  ('c0000001-0000-0000-0000-000000000006', 'c0000001-0000-0000-0000-000000000007', 6.0, 250, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000007', 'c0000001-0000-0000-0000-000000000006', 6.0, 250, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Central Secretariat: Yellow ↔ Violet (5 min [DEMO])
INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  ('c0000001-0000-0000-0000-000000000008', 'c0000001-0000-0000-0000-000000000009', 5.0, 200, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000009', 'c0000001-0000-0000-0000-000000000008', 5.0, 200, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DELETE FROM transfer_connections WHERE verification_source = 'demo';
DELETE FROM rail_connections WHERE from_node_id LIKE 'c0000001%';
DELETE FROM station_line_nodes WHERE id LIKE 'c0000001%';
DELETE FROM stations WHERE id LIKE 'b0000001%';
DELETE FROM metro_lines WHERE id LIKE 'a0000001%';
-- +goose StatementEnd
