Vehicle Movement Database (SQLite)
==================================

This schema tracks vehicle movements, trips, checkpoints, and refueling for any month.

Quick start
-----------

1) Create the SQLite database and load schema/seed data:

```bash
sqlite3 vehicle_movement.sqlite ".read database/vehicle_movement_schema.sql"
```

2) Run example monthly queries (edit the month inside the file if needed):

```bash
sqlite3 vehicle_movement.sqlite ".read database/examples_month_report_queries.sql"
```

3) Insert your own data

```sql
-- Add a vehicle
INSERT INTO vehicles (registration_number, make, model, manufacture_year, capacity_desc)
VALUES ('KXY-902', 'Ford', 'Transit', 2021, 'Panel Van');

-- Add a driver
INSERT INTO drivers (full_name, license_number, phone)
VALUES ('Jane Doe', 'LIC-9981', '+1-555-0199');

-- Start and complete a trip
INSERT INTO trips (
  vehicle_id, driver_id, start_time_utc, end_time_utc,
  start_location_id, end_location_id, purpose,
  distance_km, odometer_start_km, odometer_end_km, fuel_used_l, notes
) VALUES (
  (SELECT vehicle_id FROM vehicles WHERE registration_number='KXY-902'),
  (SELECT driver_id FROM drivers WHERE full_name='Jane Doe'),
  '2025-10-10T07:30:00Z',
  '2025-10-10T11:20:00Z',
  NULL, NULL,
  'delivery',
  145.2,
  12050.0,
  12195.2,
  14.8,
  'Morning deliveries'
);
```

Notes
-----

- The schema is SQLite-compatible and uses ISO-8601 UTC timestamps (e.g., `2025-10-05T08:15:00Z`).
- For monthly reporting, filter on `substr(start_time_utc,1,7) = 'YYYY-MM'`.
- Indexes are included for efficient month queries.


