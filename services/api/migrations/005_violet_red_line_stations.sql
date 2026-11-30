-- +goose Up
-- +goose StatementBegin

-- =====================================================
-- RED, VIOLET, AND BLUE LINE EXTENSION SEED
-- Adds 10 additional stations expanding the network to 25 stations.
-- Covers Red Line (Rithala to Shaheed Sthal),
-- Violet Line (Lajpat Nagar, Kalkaji Mandir, Badarpur),
-- and Blue Line Noida extension.
-- All data labeled as verification_status = 'demo'.
-- =====================================================

INSERT INTO stations (id, official_name, display_name, aliases, latitude, longitude, zone, description, verification_status) VALUES
  -- Red Line
  (
    'b0000001-0000-0000-0000-000000000016',
    'Dilshad Garden',
    'Dilshad Garden',
    ARRAY['Dilshad Garden Metro', 'GTB Hospital Metro'],
    28.6759, 77.3215,
    '2',
    'Red Line elevated station serving East Delhi and border areas of Ghaziabad. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000017',
    'Shaheed Sthal (New Bus Adda)',
    'Shaheed Sthal',
    ARRAY['New Bus Adda', 'Ghaziabad Metro Terminal', 'Shaheed Sthal Metro'],
    28.6705, 77.4286,
    '3',
    'Eastern terminus of Red Line located in Ghaziabad, Uttar Pradesh. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000018',
    'Inderlok',
    'Inderlok',
    ARRAY['Inderlok Interchange', 'Inderlok Metro'],
    28.6734, 77.1704,
    '1',
    'Major interchange station connecting Red Line and Green Line. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000019',
    'Netaji Subhash Place',
    'NSP',
    ARRAY['Netaji Subhash Place Metro', 'NSP Complex', 'Pitampura NSP'],
    28.6953, 77.1528,
    '2',
    'Interchange station connecting Red Line and Pink Line in North West Delhi commercial hub. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000020',
    'Rithala',
    'Rithala',
    ARRAY['Rithala Terminal', 'Rohini Metro'],
    28.7208, 77.1072,
    '2',
    'Western terminus of the Red Line serving Rohini sub-city. [DEMO]',
    'demo'
  ),

  -- Violet Line
  (
    'b0000001-0000-0000-0000-000000000021',
    'Lajpat Nagar',
    'Lajpat Nagar',
    ARRAY['Central Market Metro', 'Lajpat Nagar Interchange'],
    28.5707, 77.2374,
    '2',
    'Interchange station connecting Violet Line and Pink Line serving popular Central Market. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000022',
    'Kalkaji Mandir',
    'Kalkaji Mandir',
    ARRAY['Kalkaji Interchange', 'Lotus Temple Metro', 'Kalkaji Temple'],
    28.5496, 77.2587,
    '2',
    'Major interchange between Violet Line and Magenta Line near Lotus Temple. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000023',
    'Badarpur Border',
    'Badarpur',
    ARRAY['Badarpur Metro', 'Delhi Faridabad Border'],
    28.4947, 77.3019,
    '3',
    'Violet Line elevated station near the Delhi-Haryana border. [DEMO]',
    'demo'
  ),

  -- Blue Line extension
  (
    'b0000001-0000-0000-0000-000000000024',
    'Noida Sector 18',
    'Noida Sec 18',
    ARRAY['Atta Market', 'Mall of India Metro', 'Wave Silver Tower'],
    28.5708, 77.3261,
    '3',
    'Blue Line elevated station serving major shopping district in Noida. [DEMO]',
    'demo'
  ),
  (
    'b0000001-0000-0000-0000-000000000025',
    'Noida Electronic City',
    'Noida Electronic City',
    ARRAY['Electronic City Metro', 'Noida Sec 62', 'NEC Terminal'],
    28.6277, 77.3725,
    '3',
    'Eastern terminus of Blue Line Main line in Noida IT zone. [DEMO]',
    'demo'
  )
ON CONFLICT (id) DO NOTHING;

-- Seed admin user (password: admin123)
INSERT INTO users (id, name, email, password_hash, role) VALUES
  (
    'e0000001-0000-0000-0000-000000000001',
    'MetroMate Admin',
    'admin@metromate.in',
    '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy',
    'admin'
  )
ON CONFLICT (email) DO NOTHING;

-- =====================================================
-- STATION LINE NODES
-- =====================================================

-- Dilshad Garden (Red)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000026', 'b0000001-0000-0000-0000-000000000016', 'a0000001-0000-0000-0000-000000000001', 18, 'Red Line Elevated Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Shaheed Sthal (Red)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000027', 'b0000001-0000-0000-0000-000000000017', 'a0000001-0000-0000-0000-000000000001', 25, 'Red Line Terminal Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Inderlok (Red + Green)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000028', 'b0000001-0000-0000-0000-000000000018', 'a0000001-0000-0000-0000-000000000001', 6, 'Red Line Platform 1 & 2 [DEMO]'),
  ('c0000001-0000-0000-0000-000000000029', 'b0000001-0000-0000-0000-000000000018', 'a0000001-0000-0000-0000-000000000004', 1, 'Green Line Origin Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Netaji Subhash Place (Red + Pink)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000030', 'b0000001-0000-0000-0000-000000000019', 'a0000001-0000-0000-0000-000000000001', 4, 'Red Line Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000031', 'b0000001-0000-0000-0000-000000000019', 'a0000001-0000-0000-0000-000000000008', 6, 'Pink Line Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Rithala (Red)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000032', 'b0000001-0000-0000-0000-000000000020', 'a0000001-0000-0000-0000-000000000001', 1, 'Red Line Terminal Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Lajpat Nagar (Violet + Pink)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000033', 'b0000001-0000-0000-0000-000000000021', 'a0000001-0000-0000-0000-000000000005', 10, 'Violet Line Underground Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000034', 'b0000001-0000-0000-0000-000000000021', 'a0000001-0000-0000-0000-000000000008', 15, 'Pink Line Underground Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Kalkaji Mandir (Violet + Magenta)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000035', 'b0000001-0000-0000-0000-000000000022', 'a0000001-0000-0000-0000-000000000005', 14, 'Violet Line Elevated Platform [DEMO]'),
  ('c0000001-0000-0000-0000-000000000036', 'b0000001-0000-0000-0000-000000000022', 'a0000001-0000-0000-0000-000000000007', 18, 'Magenta Line Underground Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Badarpur Border (Violet)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000037', 'b0000001-0000-0000-0000-000000000023', 'a0000001-0000-0000-0000-000000000005', 20, 'Violet Line Elevated Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Noida Sector 18 (Blue)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000038', 'b0000001-0000-0000-0000-000000000024', 'a0000001-0000-0000-0000-000000000003', 36, 'Blue Line Elevated Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- Noida Electronic City (Blue Terminal)
INSERT INTO station_line_nodes (id, station_id, line_id, sequence_index, platform_information) VALUES
  ('c0000001-0000-0000-0000-000000000039', 'b0000001-0000-0000-0000-000000000025', 'a0000001-0000-0000-0000-000000000003', 44, 'Blue Line Terminal Platform [DEMO]')
ON CONFLICT (station_id, line_id) DO NOTHING;

-- =====================================================
-- RAIL CONNECTIONS (EDGES)
-- =====================================================

INSERT INTO rail_connections (from_node_id, to_node_id, estimated_minutes, distance_meters, direction) VALUES
  -- Red Line: Rithala (32) <-> NSP (30)
  ('c0000001-0000-0000-0000-000000000032', 'c0000001-0000-0000-0000-000000000030', 6.0, 4200, 'Eastbound to Shaheed Sthal'),
  ('c0000001-0000-0000-0000-000000000030', 'c0000001-0000-0000-0000-000000000032', 6.0, 4200, 'Westbound to Rithala'),

  -- Red Line: NSP (30) <-> Inderlok (28)
  ('c0000001-0000-0000-0000-000000000030', 'c0000001-0000-0000-0000-000000000028', 5.0, 3100, 'Eastbound to Shaheed Sthal'),
  ('c0000001-0000-0000-0000-000000000028', 'c0000001-0000-0000-0000-000000000030', 5.0, 3100, 'Westbound to Rithala'),

  -- Red Line: Inderlok (28) <-> Kashmere Gate Red (03)
  ('c0000001-0000-0000-0000-000000000028', 'c0000001-0000-0000-0000-000000000003', 8.0, 5600, 'Eastbound to Shaheed Sthal'),
  ('c0000001-0000-0000-0000-000000000003', 'c0000001-0000-0000-0000-000000000028', 8.0, 5600, 'Westbound to Rithala'),

  -- Red Line: Kashmere Gate Red (03) <-> Dilshad Garden (26)
  ('c0000001-0000-0000-0000-000000000003', 'c0000001-0000-0000-0000-000000000026', 14.0, 9800, 'Eastbound to Shaheed Sthal'),
  ('c0000001-0000-0000-0000-000000000026', 'c0000001-0000-0000-0000-000000000003', 14.0, 9800, 'Westbound to Rithala'),

  -- Red Line: Dilshad Garden (26) <-> Shaheed Sthal (27)
  ('c0000001-0000-0000-0000-000000000026', 'c0000001-0000-0000-0000-000000000027', 12.0, 8500, 'Eastbound to Shaheed Sthal'),
  ('c0000001-0000-0000-0000-000000000027', 'c0000001-0000-0000-0000-000000000026', 12.0, 8500, 'Westbound to Rithala'),

  -- Violet Line: Mandi House Violet (23) <-> Lajpat Nagar Violet (33)
  ('c0000001-0000-0000-0000-000000000023', 'c0000001-0000-0000-0000-000000000033', 8.0, 5200, 'Southbound to Badarpur'),
  ('c0000001-0000-0000-0000-000000000033', 'c0000001-0000-0000-0000-000000000023', 8.0, 5200, 'Northbound to Kashmere Gate'),

  -- Violet Line: Lajpat Nagar Violet (33) <-> Kalkaji Mandir Violet (35)
  ('c0000001-0000-0000-0000-000000000033', 'c0000001-0000-0000-0000-000000000035', 7.0, 4800, 'Southbound to Badarpur'),
  ('c0000001-0000-0000-0000-000000000035', 'c0000001-0000-0000-0000-000000000033', 7.0, 4800, 'Northbound to Kashmere Gate'),

  -- Violet Line: Kalkaji Mandir Violet (35) <-> Badarpur Border (37)
  ('c0000001-0000-0000-0000-000000000035', 'c0000001-0000-0000-0000-000000000037', 12.0, 8900, 'Southbound to Badarpur'),
  ('c0000001-0000-0000-0000-000000000037', 'c0000001-0000-0000-0000-000000000035', 12.0, 8900, 'Northbound to Kashmere Gate'),

  -- Magenta Line connection: Hauz Khas Magenta (07) <-> Kalkaji Mandir Magenta (36)
  ('c0000001-0000-0000-0000-000000000007', 'c0000001-0000-0000-0000-000000000036', 10.0, 6800, 'Eastbound to Botanical Garden'),
  ('c0000001-0000-0000-0000-000000000036', 'c0000001-0000-0000-0000-000000000007', 10.0, 6800, 'Westbound to Janakpuri West'),

  -- Magenta Line: Kalkaji Mandir Magenta (36) <-> Botanical Garden Magenta (25)
  ('c0000001-0000-0000-0000-000000000036', 'c0000001-0000-0000-0000-000000000025', 12.0, 8500, 'Eastbound to Botanical Garden'),
  ('c0000001-0000-0000-0000-000000000025', 'c0000001-0000-0000-0000-000000000036', 12.0, 8500, 'Westbound to Janakpuri West'),

  -- Blue Line: Botanical Garden Blue (24) <-> Noida Sector 18 (38)
  ('c0000001-0000-0000-0000-000000000024', 'c0000001-0000-0000-0000-000000000038', 3.0, 1800, 'Westbound to Dwarka'),
  ('c0000001-0000-0000-0000-000000000038', 'c0000001-0000-0000-0000-000000000024', 3.0, 1800, 'Eastbound to Noida Electronic City'),

  -- Blue Line: Botanical Garden Blue (24) <-> Noida Electronic City (39)
  ('c0000001-0000-0000-0000-000000000024', 'c0000001-0000-0000-0000-000000000039', 14.0, 9500, 'Eastbound to Noida Electronic City'),
  ('c0000001-0000-0000-0000-000000000039', 'c0000001-0000-0000-0000-000000000024', 14.0, 9500, 'Westbound to Dwarka')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- =====================================================
-- TRANSFER CONNECTIONS (INTERCHANGES)
-- =====================================================

INSERT INTO transfer_connections (from_node_id, to_node_id, transfer_minutes, walking_distance, accessibility_status, verification_source) VALUES
  -- Inderlok: Red (28) <-> Green (29)
  ('c0000001-0000-0000-0000-000000000028', 'c0000001-0000-0000-0000-000000000029', 4.0, 140, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000029', 'c0000001-0000-0000-0000-000000000028', 4.0, 140, 'accessible', 'demo'),

  -- Netaji Subhash Place: Red (30) <-> Pink (31)
  ('c0000001-0000-0000-0000-000000000030', 'c0000001-0000-0000-0000-000000000031', 5.0, 180, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000031', 'c0000001-0000-0000-0000-000000000030', 5.0, 180, 'accessible', 'demo'),

  -- Lajpat Nagar: Violet (33) <-> Pink (34)
  ('c0000001-0000-0000-0000-000000000033', 'c0000001-0000-0000-0000-000000000034', 5.0, 190, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000034', 'c0000001-0000-0000-0000-000000000033', 5.0, 190, 'accessible', 'demo'),

  -- Kalkaji Mandir: Violet (35) <-> Magenta (36)
  ('c0000001-0000-0000-0000-000000000035', 'c0000001-0000-0000-0000-000000000036', 5.0, 170, 'accessible', 'demo'),
  ('c0000001-0000-0000-0000-000000000036', 'c0000001-0000-0000-0000-000000000035', 5.0, 170, 'accessible', 'demo')
ON CONFLICT (from_node_id, to_node_id) DO NOTHING;

-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DELETE FROM transfer_connections WHERE from_node_id LIKE 'c0000001-0000-0000-0000-00000000003%';
DELETE FROM rail_connections WHERE from_node_id LIKE 'c0000001-0000-0000-0000-00000000003%' OR from_node_id LIKE 'c0000001-0000-0000-0000-00000000002%';
DELETE FROM station_line_nodes WHERE id LIKE 'c0000001-0000-0000-0000-00000000003%' OR id LIKE 'c0000001-0000-0000-0000-00000000002%';
DELETE FROM users WHERE email = 'admin@metromate.in';
DELETE FROM stations WHERE id >= 'b0000001-0000-0000-0000-000000000016' AND id <= 'b0000001-0000-0000-0000-000000000025';
-- +goose StatementEnd
