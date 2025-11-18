-- Example monthly reporting queries for the vehicle movement database
-- Usage (from the project root):
--   sqlite3 vehicle_movement.sqlite ".read database/examples_month_report_queries.sql"

-- Set your month key here (YYYY-MM)
.param set :month '2025-10'

-- Trips within the month
SELECT
  t.trip_id,
  v.registration_number,
  d.full_name AS driver,
  t.start_time_utc,
  t.end_time_utc,
  ROUND(COALESCE(t.distance_km, t.odometer_end_km - t.odometer_start_km), 2) AS distance_km,
  t.purpose
FROM trips t
LEFT JOIN vehicles v ON v.vehicle_id = t.vehicle_id
LEFT JOIN drivers d ON d.driver_id = t.driver_id
WHERE substr(t.start_time_utc,1,7) = :month
ORDER BY t.start_time_utc;

-- Distance per vehicle for the month
SELECT
  v.registration_number,
  ROUND(SUM(COALESCE(t.distance_km, t.odometer_end_km - t.odometer_start_km)), 2) AS total_distance_km,
  COUNT(*) AS trip_count
FROM trips t
JOIN vehicles v ON v.vehicle_id = t.vehicle_id
WHERE substr(t.start_time_utc,1,7) = :month
GROUP BY v.registration_number
ORDER BY total_distance_km DESC;

-- Refuels per vehicle during the month
SELECT
  v.registration_number,
  COUNT(*) AS refuel_events,
  ROUND(SUM(r.liters), 2) AS liters,
  ROUND(SUM(r.cost_total), 2) AS cost_total,
  MIN(r.at_time_utc) AS first_refuel,
  MAX(r.at_time_utc) AS last_refuel
FROM refuels r
JOIN vehicles v ON v.vehicle_id = r.vehicle_id
WHERE substr(r.at_time_utc,1,7) = :month
GROUP BY v.registration_number
ORDER BY liters DESC;


