-- +goose Up
-- +goose StatementBegin

-- =====================================================
-- EXPANDED DELHI METRO NETWORK SEED
-- Adds major interchange stations across Yellow, Blue, Violet, Magenta, and Airport Express lines.
-- All data labeled as verification_status = 'demo'.
-- =====================================================

INSERT INTO stations (id, official_name, display_name, aliases, latitude, longitude, zone, description, verification_status) VALUES
  -- Airport Express / Yellow
  (
    'b0000001-0000-0000-0000-000000000006',
    'New Delhi',
    'New Delhi',
    ARRAY['NDLS Metro', 'Pahar Ganj', 'New Delhi Railway Station'],
    28.6431, 77.2223,
    '1',
    'Interchange station connecting Yellow Line and Airport Express. Direct pedestrian connection to New Delhi Railway Station. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000007',
    'Chandni Chowk',
    'Chandni Chowk',
    ARRAY['Old Delhi Railway Station', 'Chandni Chowk Metro', 'Red Fort Metro'],
    28.6578, 77.2301,
    '1',
    'Yellow Line station serving Old Delhi commercial hub and Old Delhi Railway Station. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000008',
    'Vishwavidyalaya',
    'Vishwavidyalaya',
    ARRAY['Delhi University', 'DU North Campus', 'University Metro'],
    28.6947, 77.2155,
    '1',
    'Yellow Line station serving Delhi University North Campus. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000009',
    'AIIMS',
    'AIIMS',
    ARRAY['AIIMS Delhi', 'Safdarjung Hospital', 'AIIMS Metro'],
    28.5684, 77.2078,
    '2',
    'Yellow Line station directly connected to All India Institute of Medical Sciences. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000010',
    'Dilli Haat - INA',
    'INA',
    ARRAY['Dilli Haat INA', 'INA Colony', 'INA Market'],
    28.5744, 77.2094,
    '2',
    'Interchange station connecting Yellow Line and Pink Line. Serves Dilli Haat and INA market. [DEMO]',
    'demo'
  ),
  -- Blue Line / Airport Express
  (
    'b0000001-0000-0000-0000-000000000011',
    'IGI Airport',
    'IGI Airport (T3)',
    ARRAY['Airport Metro', 'Terminal 3', 'Indira Gandhi International Airport', 'T3 Metro'],
    28.5562, 77.0856,
    '4',
    'Airport Express Line underground station inside Terminal 3 of Indira Gandhi International Airport. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000012',
    'Dwarka Sector 21',
    'Dwarka Sector 21',
    ARRAY['Dwarka 21', 'Dwarka Sec 21 Metro'],
    28.5523, 77.0583,
    '4',
    'Major western interchange station connecting Blue Line and Airport Express Line. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000013',
    'Botanical Garden',
    'Botanical Garden',
    ARRAY['Noida Botanical Garden', 'BG Metro'],
    28.5644, 77.3342,
    '3',
    'Interchange station in Noida connecting Blue Line and Magenta Line. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000014',
    'Mandi House',
    'Mandi House',
    ARRAY['Mandi House Metro', 'Cultural Hub'],
    28.6258, 77.2342,
    '1',
    'Interchange station in central Delhi connecting Blue Line and Violet Line. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000015',
    'Janakpuri West',
    'Janakpuri West',
    ARRAY['Janakpuri West Metro', 'Janakpuri Metro'],
    28.6294, 77.0778,
    '3',
    'Interchange station in West Delhi connecting Blue Line and Magenta Line. [DEMO]',
    'demo'
  )
ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- STATION LINE NODES FOR EXPANDED STATIONS
-- =====================================================

-- New Delhi: Yellow Line (seq 12) + Orange/Airport Line (seq 1)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000011', 'b0000001-0000-0000-0000-000000000006', 'a0000001-0000-0000-0000-000000000002', 12, 'Yellow Line Underground Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000012', 'b0000001-0000-0000-0000-000000000006', 'a0000001-0000-0000-0000-000000000006', 1,  'Airport Express Origin Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Chandni Chowk: Yellow Line (seq 8)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000013', 'b0000001-0000-0000-0000-000000000007', 'a0000001-0000-0000-0000-000000000002', 8, 'Yellow Line Island Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Vishwavidyalaya: Yellow Line (seq 3)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000014', 'b0000001-0000-0000-0000-000000000008', 'a0000001-0000-0000-0000-000000000002', 3, 'Yellow Line Underground Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Dilli Haat - INA: Yellow Line (seq 20)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000015', 'b0000001-0000-0000-0000-000000000010', 'a0000001-0000-0000-0000-000000000002', 20, 'Yellow Line Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- AIIMS: Yellow Line (seq 22)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000016', 'b0000001-0000-0000-0000-000000000009', 'a0000001-0000-0000-0000-000000000002', 22, 'Yellow Line Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- IGI Airport: Airport Express Line (seq 5)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000017', 'b0000001-0000-0000-0000-000000000011', 'a0000001-0000-0000-0000-000000000006', 5, 'Terminal 3 Concourse Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Dwarka Sector 21: Blue Line (seq 1) + Airport Express (seq 6)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000018', 'b0000001-0000-0000-0000-000000000012', 'a0000001-0000-0000-0000-000000000003', 1, 'Blue Line Western Terminal Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000019', 'b0000001-0000-0000-0000-000000000012', 'a0000001-0000-0000-0000-000000000006', 6, 'Airport Express Terminal Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Janakpuri West: Blue Line (seq 10) + Magenta Line (seq 1)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000020', 'b0000001-0000-0000-0000-000000000015', 'a0000001-0000-0000-0000-000000000003', 10, 'Blue Line Elevated Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000021', 'b0000001-0000-0000-0000-000000000015', 'a0000001-0000-0000-0000-000000000007', 1,  'Magenta Line Deep Underground Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Mandi House: Blue Line (seq 22) + Violet Line (seq 7)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000022', 'b0000001-0000-0000-0000-000000000014', 'a0000001-0000-0000-0000-000000000003', 22, 'Blue Line Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000023', 'b0000001-0000-0000-0000-000000000014', 'a0000001-0000-0000-0000-000000000005', 7,  'Violet Line Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Botanical Garden: Blue Line (seq 35) + Magenta Line (seq 25)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000024', 'b0000001-0000-0000-0000-000000000013', 'a0000001-0000-0000-0000-000000000003', 35, 'Blue Line Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000025', 'b0000001-0000-0000-0000-000000000013', 'a0000001-0000-0000-0000-000000000007', 25, 'Magenta Line Terminal Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- =====================================================
-- EXPANDED RAIL CONNECTIONS
-- =====================================================

-- Yellow Line North: Vishwavidyalaya <-> Kashmere Gate (~5 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000014', 'c0000001-0000-0000-0000-000000000004', 5.0, 'Southbound to Millennium City Centre'),
  ('c0000001-0000-0000-0000-000000000004', 'c0000001-0000-0000-0000-000000000014', 5.0, 'Northbound to Samaypur Badli')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Yellow Line: Kashmere Gate <-> Chandni Chowk (~2 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000004', 'c0000001-0000-0000-0000-000000000013', 2.0, 'Southbound'),
  ('c0000001-0000-0000-0000-000000000013', 'c0000001-0000-0000-0000-000000000004', 2.0, 'Northbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Yellow Line: Chandni Chowk <-> New Delhi (~2 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000013', 'c0000001-0000-0000-0000-000000000011', 2.0, 'Southbound'),
  ('c0000001-0000-0000-0000-000000000011', 'c0000001-0000-0000-0000-000000000013', 2.0, 'Northbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Yellow Line: New Delhi <-> Rajiv Chowk (~2 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000011', 'c0000001-0000-0000-0000-000000000002', 2.0, 'Southbound'),
  ('c0000001-0000-0000-0000-000000000002', 'c0000001-0000-0000-0000-000000000011', 2.0, 'Northbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Yellow Line: Central Secretariat <-> INA (~4 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000008', 'c0000001-0000-0000-0000-000000000015', 4.0, 'Southbound'),
  ('c0000001-0000-0000-0000-000000000015', 'c0000001-0000-0000-0000-000000000008', 4.0, 'Northbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Yellow Line: INA <-> AIIMS (~2 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000015', 'c0000001-0000-0000-0000-000000000016', 2.0, 'Southbound'),
  ('c0000001-0000-0000-0000-000000000016', 'c0000001-0000-0000-0000-000000000015', 2.0, 'Northbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Yellow Line: AIIMS <-> Hauz Khas (~4 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000016', 'c0000001-0000-0000-0000-000000000006', 4.0, 'Southbound'),
  ('c0000001-0000-0000-0000-000000000006', 'c0000001-0000-0000-0000-000000000016', 4.0, 'Northbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Blue Line: Janakpuri West <-> Rajiv Chowk (~20 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000020', 'c0000001-0000-0000-0000-000000000001', 20.0, 'Eastbound to Noida/Vaishali'),
  ('c0000001-0000-0000-0000-000000000001', 'c0000001-0000-0000-0000-000000000020', 20.0, 'Westbound to Dwarka')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Blue Line: Rajiv Chowk <-> Mandi House (~3 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000001', 'c0000001-0000-0000-0000-000000000022', 3.0, 'Eastbound'),
  ('c0000001-0000-0000-0000-000000000022', 'c0000001-0000-0000-0000-000000000001', 3.0, 'Westbound')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Blue Line: Mandi House <-> Botanical Garden (~18 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000022', 'c0000001-0000-0000-0000-000000000024', 18.0, 'Eastbound to Noida'),
  ('c0000001-0000-0000-0000-000000000024', 'c0000001-0000-0000-0000-000000000022', 18.0, 'Westbound to Dwarka')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Airport Express: New Delhi <-> IGI Airport (~19 min express non-stop)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000012', 'c0000001-0000-0000-0000-000000000017', 19.0, 'Outbound to Airport'),
  ('c0000001-0000-0000-0000-000000000017', 'c0000001-0000-0000-0000-000000000012', 19.0, 'Inbound to New Delhi')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Airport Express: IGI Airport <-> Dwarka Sector 21 (~4 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000017', 'c0000001-0000-0000-0000-000000000019', 4.0, 'Outbound to Dwarka 21'),
  ('c0000001-0000-0000-0000-000000000019', 'c0000001-0000-0000-0000-000000000017', 4.0, 'Inbound to Airport / New Delhi')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Magenta Line: Janakpuri West <-> Hauz Khas (~26 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000021', 'c0000001-0000-0000-0000-000000000007', 26.0, 'Eastbound to Botanical Garden'),
  ('c0000001-0000-0000-0000-000000000007', 'c0000001-0000-0000-0000-000000000021', 26.0, 'Westbound to Janakpuri West')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Magenta Line: Hauz Khas <-> Botanical Garden (~22 min)
INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, direction) VALUES
  ('c0000001-0000-0000-0000-000000000007', 'c0000001-0000-0000-0000-000000000025', 22.0, 'Eastbound to Botanical Garden'),
  ('c0000001-0000-0000-0000-000000000025', 'c0000001-0000-0000-0000-000000000007', 22.0, 'Westbound to Janakpuri West')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- =====================================================
-- EXPANDED INTERCHANGE TRANSFERS
-- =====================================================

-- New Delhi: Yellow Line <-> Airport Express (~5 min transfer through concourse)
INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  ('c0000001-0000-0000-0000-000000000011', 'c0000001-0000-0000-0000-000000000012', 5.0, 180, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000012', 'c0000001-0000-0000-0000-000000000011', 5.0, 180, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Dwarka Sector 21: Blue Line <-> Airport Express (~3 min)
INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  ('c0000001-0000-0000-0000-000000000018', 'c0000001-0000-0000-0000-000000000019', 3.0, 100, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000019', 'c0000001-0000-0000-0000-000000000018', 3.0, 100, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Janakpuri West: Blue Line <-> Magenta Line (~6 min via high-speed travelators)
INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  ('c0000001-0000-0000-0000-000000000020', 'c0000001-0000-0000-0000-000000000021', 6.0, 250, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000021', 'c0000001-0000-0000-0000-000000000020', 6.0, 250, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Mandi House: Blue Line <-> Violet Line (~4 min)
INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  ('c0000001-0000-0000-0000-000000000022', 'c0000001-0000-0000-0000-000000000023', 4.0, 120, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000023', 'c0000001-0000-0000-0000-000000000022', 4.0, 120, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- Botanical Garden: Blue Line <-> Magenta Line (~5 min)
INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  ('c0000001-0000-0000-0000-000000000024', 'c0000001-0000-0000-0000-000000000025', 5.0, 150, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000025', 'c0000001-0000-0000-0000-000000000024', 5.0, 150, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DELETE FROM transfer_connections WHERE from_node_id LIKE 'c0000001-0000-0000-0000-00000000002%';
DELETE FROM rail_connections WHERE from_node_id LIKE 'c0000001-0000-0000-0000-00000000002%';
DELETE FROM station_line_nodes WHERE id LIKE 'c0000001-0000-0000-0000-00000000002%';
DELETE FROM stations WHERE id LIKE 'b0000001-0000-0000-0000-00000000001%';
-- +goose StatementEnd
