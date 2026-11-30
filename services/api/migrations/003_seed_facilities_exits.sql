-- +goose Up
-- +goose StatementBegin

-- =====================================================
-- SEED: STATION FACILITIES (Demo data for pilot stations)
-- All entries are demonstration data. verification_status = 'demo'
-- =====================================================

-- Rajiv Chowk facilities
INSERT INTO station_facilities (station_id, facility_type, description, operating_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000001', 'lift',       'Lifts available to platforms (count unverified) [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'escalator',  'Escalators to platforms (count unverified) [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'toilet',     'Public toilets available at station [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'atm',        'ATM reported near exit area [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'customer_service', 'DMRC Customer Care counter [DEMO]', 'unknown', 'demo');

-- Kashmere Gate facilities
INSERT INTO station_facilities (station_id, facility_type, description, operating_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000002', 'lift',       'Lifts available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000002', 'escalator',  'Escalators available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000002', 'toilet',     'Toilets available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000002', 'customer_service', 'DMRC Customer Care [DEMO]', 'unknown', 'demo');

-- Hauz Khas facilities
INSERT INTO station_facilities (station_id, facility_type, description, operating_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000003', 'lift',       'Lifts available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000003', 'escalator',  'Escalators available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000003', 'toilet',     'Toilets available [DEMO]', 'unknown', 'demo');

-- Central Secretariat facilities
INSERT INTO station_facilities (station_id, facility_type, description, operating_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000004', 'lift',       'Lifts available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000004', 'escalator',  'Escalators to both platforms [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000004', 'toilet',     'Toilets available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000004', 'customer_service', 'DMRC Customer Care [DEMO]', 'unknown', 'demo');

-- Millennium City Centre facilities
INSERT INTO station_facilities (station_id, facility_type, description, operating_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000005', 'lift',       'Lifts available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000005', 'escalator',  'Escalators available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000005', 'toilet',     'Toilets available [DEMO]', 'unknown', 'demo'),
  ('b0000001-0000-0000-0000-000000000005', 'parking',    'P&R parking available near station [DEMO]', 'unknown', 'demo');

-- =====================================================
-- SEED: STATION EXITS (Demo data)
-- =====================================================

-- Rajiv Chowk exits
INSERT INTO station_exits (station_id, exit_identifier, nearby_landmark, walking_notes, accessibility_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000001', 'Gate 1', 'Connaught Place - Block A', 'Leads to inner circle, Block A. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'Gate 2', 'Connaught Place - Block B', 'Leads to inner circle, Block B. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'Gate 3', 'Palika Bazaar', 'Underground Palika Bazar entrance. [DEMO]', 'limited', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'Gate 4', 'Connaught Place - Outer Ring', 'Leads to outer circle. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'Gate 5', 'Janpath', 'Exit towards Janpath. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'Gate 6', 'Connaught Place - Block L', 'Leads to Block L area. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'Gate 7', 'Patel Chowk Road', 'Exit towards Patel Chowk direction. [DEMO]', 'limited', 'demo'),
  ('b0000001-0000-0000-0000-000000000001', 'Gate 8', 'Kasturba Gandhi Marg', 'Exit towards KG Marg. [DEMO]', 'accessible', 'demo');

-- Kashmere Gate exits
INSERT INTO station_exits (station_id, exit_identifier, nearby_landmark, walking_notes, accessibility_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000002', 'Gate 1', 'Kashmere Gate Bus Terminus', 'Main bus interchange exit. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000002', 'Gate 2', 'Old Delhi area', 'Towards old Kashmere Gate. [DEMO]', 'limited', 'demo'),
  ('b0000001-0000-0000-0000-000000000002', 'Gate 3', 'ISBT Kashmere Gate', 'Interstate bus terminal exit. [DEMO]', 'accessible', 'demo');

-- Hauz Khas exits
INSERT INTO station_exits (station_id, exit_identifier, nearby_landmark, walking_notes, accessibility_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000003', 'Gate 1', 'IIT Delhi Gate', 'Towards IIT Delhi main entrance. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000003', 'Gate 2', 'Hauz Khas Village', 'Towards Hauz Khas Village market. [DEMO]', 'limited', 'demo'),
  ('b0000001-0000-0000-0000-000000000003', 'Gate 3', 'Green Park Market', 'Towards Green Park. [DEMO]', 'accessible', 'demo');

-- Central Secretariat exits
INSERT INTO station_exits (station_id, exit_identifier, nearby_landmark, walking_notes, accessibility_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000004', 'Gate 1', 'India Gate (North)', 'Towards India Gate from north side. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000004', 'Gate 2', 'Vigyan Bhawan', 'Towards Vigyan Bhawan. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000004', 'Gate 3', 'South Block / Rail Bhawan', 'Government office area exit. [DEMO]', 'limited', 'demo'),
  ('b0000001-0000-0000-0000-000000000004', 'Gate 4', 'Rajpath / Kartavya Path', 'Towards ceremonial avenue. [DEMO]', 'accessible', 'demo');

-- Millennium City Centre exits
INSERT INTO station_exits (station_id, exit_identifier, nearby_landmark, walking_notes, accessibility_status, verification_status) VALUES
  ('b0000001-0000-0000-0000-000000000005', 'Gate 1', 'Cyber Hub', 'Towards DLF Cyber Hub business district. [DEMO]', 'accessible', 'demo'),
  ('b0000001-0000-0000-0000-000000000005', 'Gate 2', 'Golf Course Road', 'Towards Golf Course Road. [DEMO]', 'accessible', 'demo');

-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DELETE FROM station_exits    WHERE station_id LIKE 'b0000001%';
DELETE FROM station_facilities WHERE station_id LIKE 'b0000001%';
-- +goose StatementEnd
