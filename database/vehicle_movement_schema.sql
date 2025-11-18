-- SQLite schema for tracking vehicle movements for a month (and beyond)
-- Usage: sqlite3 vehicle_movement.sqlite ".read database/vehicle_movement_schema.sql"

PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;

-- Core reference tables
CREATE TABLE IF NOT EXISTS vehicles (
  vehicle_id          INTEGER PRIMARY KEY,
  registration_number TEXT NOT NULL UNIQUE,
  make                TEXT,
  model               TEXT,
  manufacture_year    INTEGER,
  capacity_desc       TEXT,
  active              INTEGER NOT NULL DEFAULT 1,
  created_at          TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE IF NOT EXISTS drivers (
  driver_id      INTEGER PRIMARY KEY,
  full_name      TEXT NOT NULL,
  license_number TEXT,
  phone          TEXT,
  active         INTEGER NOT NULL DEFAULT 1,
  created_at     TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE IF NOT EXISTS locations (
  location_id INTEGER PRIMARY KEY,
  name        TEXT NOT NULL,
  location_type TEXT, -- depot, customer, checkpoint, other
  address     TEXT,
  latitude    REAL,
  longitude   REAL,
  created_at  TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

-- Trip is the main movement unit (start -> end)
CREATE TABLE IF NOT EXISTS trips (
  trip_id            INTEGER PRIMARY KEY,
  vehicle_id         INTEGER NOT NULL REFERENCES vehicles(vehicle_id) ON DELETE RESTRICT,
  driver_id          INTEGER REFERENCES drivers(driver_id) ON DELETE SET NULL,
  start_time_utc     TEXT NOT NULL,
  end_time_utc       TEXT, -- nullable until trip completes
  start_location_id  INTEGER REFERENCES locations(location_id) ON DELETE SET NULL,
  end_location_id    INTEGER REFERENCES locations(location_id) ON DELETE SET NULL,
  purpose            TEXT, -- delivery, pickup, service, commute, other
  distance_km        REAL, -- optionally computed from odometer or gps
  odometer_start_km  REAL,
  odometer_end_km    REAL,
  fuel_used_l        REAL,
  notes              TEXT,
  created_at         TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

-- Optional granular checkpoints during a trip
CREATE TABLE IF NOT EXISTS trip_checkpoints (
  checkpoint_id INTEGER PRIMARY KEY,
  trip_id       INTEGER NOT NULL REFERENCES trips(trip_id) ON DELETE CASCADE,
  at_time_utc   TEXT NOT NULL,
  location_id   INTEGER REFERENCES locations(location_id) ON DELETE SET NULL,
  latitude      REAL,
  longitude     REAL,
  odometer_km   REAL,
  speed_kph     REAL,
  note          TEXT
);

-- Refueling log (can be linked to trips or standalone)
CREATE TABLE IF NOT EXISTS refuels (
  refuel_id    INTEGER PRIMARY KEY,
  vehicle_id   INTEGER NOT NULL REFERENCES vehicles(vehicle_id) ON DELETE RESTRICT,
  at_time_utc  TEXT NOT NULL,
  liters       REAL NOT NULL,
  cost_total   REAL,
  currency     TEXT,
  odometer_km  REAL,
  station_name TEXT,
  note         TEXT
);

-- Helpful indexes for month queries
CREATE INDEX IF NOT EXISTS idx_trips_vehicle_start ON trips(vehicle_id, start_time_utc);
CREATE INDEX IF NOT EXISTS idx_trips_end_time ON trips(end_time_utc);
CREATE INDEX IF NOT EXISTS idx_checkpoints_trip_time ON trip_checkpoints(trip_id, at_time_utc);
CREATE INDEX IF NOT EXISTS idx_refuels_vehicle_time ON refuels(vehicle_id, at_time_utc);

-- Derived helpers
-- View: trips with computed month (YYYY-MM) based on start time
CREATE VIEW IF NOT EXISTS v_trips_with_month AS
SELECT
  t.trip_id,
  t.vehicle_id,
  t.driver_id,
  t.start_time_utc,
  t.end_time_utc,
  substr(t.start_time_utc, 1, 7) AS month_yyyy_mm,
  t.start_location_id,
  t.end_location_id,
  t.purpose,
  t.distance_km,
  t.odometer_start_km,
  t.odometer_end_km,
  (t.odometer_end_km - t.odometer_start_km) AS odometer_delta_km,
  t.fuel_used_l,
  t.notes
FROM trips t;

-- Example monthly rollups
-- Total distance per vehicle for a given month key like '2025-10'
CREATE VIEW IF NOT EXISTS v_monthly_distance_per_vehicle AS
SELECT
  month_yyyy_mm,
  vehicle_id,
  SUM(
    COALESCE(distance_km, odometer_end_km - odometer_start_km)
  ) AS total_distance_km,
  COUNT(*) AS trip_count
FROM v_trips_with_month
GROUP BY month_yyyy_mm, vehicle_id;

-- Seed minimal data for convenience (safe to delete)
INSERT INTO vehicles (registration_number, make, model, manufacture_year, capacity_desc)
VALUES ('ABC-123', 'Toyota', 'HiAce', 2019, 'Van');

INSERT INTO drivers (full_name, license_number, phone)
VALUES ('Sample Driver', 'D-0001', '+1-555-0100');

INSERT INTO locations (name, location_type, address, latitude, longitude)
VALUES ('Main Depot', 'depot', '123 Depot St', 0.0, 0.0);

-- Example trip within a month (timestamps are ISO-8601 UTC)
INSERT INTO trips (
  vehicle_id, driver_id, start_time_utc, end_time_utc,
  start_location_id, end_location_id, purpose,
  distance_km, odometer_start_km, odometer_end_km, fuel_used_l, notes
) VALUES (
  (SELECT vehicle_id FROM vehicles WHERE registration_number='ABC-123'),
  (SELECT driver_id FROM drivers WHERE full_name='Sample Driver'),
  '2025-10-05T08:15:00Z',
  '2025-10-05T12:05:00Z',
  (SELECT location_id FROM locations WHERE name='Main Depot'),
  NULL,
  'delivery',
  120.5,
  50210.0,
  50330.5,
  12.3,
  'Demo trip example'
);

-- Example refuel
INSERT INTO refuels (
  vehicle_id, at_time_utc, liters, cost_total, currency, odometer_km, station_name, note
) VALUES (
  (SELECT vehicle_id FROM vehicles WHERE registration_number='ABC-123'),
  '2025-10-05T12:30:00Z',
  35.0,
  52.50,
  'USD',
  50331.0,
  'Fuel Station A',
  'Post-trip refuel'
);

-- Example queries (copy/paste to run):
-- .mode table
-- SELECT * FROM v_monthly_distance_per_vehicle WHERE month_yyyy_mm = '2025-10';
-- SELECT * FROM trips WHERE start_time_utc >= '2025-10-01' AND start_time_utc < '2025-11-01';


