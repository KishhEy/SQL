-- ============================================================================
-- IoT Telemetry & Industrial Sensor Monitoring Schema (SQLite / PostgreSQL)
-- ============================================================================

BEGIN TRANSACTION;

-- 1. Deployment Zones / Facilities
CREATE TABLE zones (
    zone_id INTEGER PRIMARY KEY,
    zone_name TEXT NOT NULL UNIQUE,
    building TEXT NOT NULL,
    target_temp_c REAL NOT NULL CHECK (target_temp_c BETWEEN -20.0 AND 80.0)
);

-- 2. Edge Sensor Nodes
CREATE TABLE sensor_nodes (
    node_id INTEGER PRIMARY KEY,
    node_code TEXT NOT NULL UNIQUE,
    zone_id INTEGER NOT NULL,
    sensor_type TEXT NOT NULL CHECK (sensor_type IN ('TEMPERATURE', 'PRESSURE', 'FLOW_RATE', 'PROXIMITY')),
    firmware_version TEXT NOT NULL,
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    installed_at TEXT NOT NULL,
    FOREIGN KEY (zone_id) REFERENCES zones(zone_id) ON DELETE CASCADE
);

-- 3. Time-Series Telemetry Readings
CREATE TABLE telemetry_readings (
    reading_id INTEGER PRIMARY KEY,
    node_id INTEGER NOT NULL,
    recorded_at TEXT NOT NULL,
    metric_value REAL NOT NULL,
    battery_voltage REAL CHECK (battery_voltage BETWEEN 0.0 AND 5.5),
    FOREIGN KEY (node_id) REFERENCES sensor_nodes(node_id) ON DELETE CASCADE
);

-- 4. Threshold Breach & Anomaly Alerts
CREATE TABLE anomaly_alerts (
    alert_id INTEGER PRIMARY KEY,
    reading_id INTEGER NOT NULL UNIQUE,
    severity TEXT NOT NULL CHECK (severity IN ('LOW', 'MEDIUM', 'CRITICAL')),
    alert_message TEXT NOT NULL,
    resolved INTEGER NOT NULL DEFAULT 0 CHECK (resolved IN (0, 1)),
    FOREIGN KEY (reading_id) REFERENCES telemetry_readings(reading_id) ON DELETE CASCADE
);

-- Composite Indexes for time-series filtering and joins
CREATE INDEX idx_telemetry_node_time ON telemetry_readings(node_id, recorded_at);
CREATE INDEX idx_nodes_zone ON sensor_nodes(zone_id);

-- Seed Data
INSERT INTO zones (zone_id, zone_name, building, target_temp_c) VALUES
(1, 'Cleanroom_Alpha', 'Block A', 21.5),
(2, 'Fluid_Tank_Bay', 'Block B', 28.0),
(3, 'Server_Rack_Room', 'Block A', 19.0);

INSERT INTO sensor_nodes (node_id, node_code, zone_id, sensor_type, firmware_version, is_active, installed_at) VALUES
(101, 'ESP32-TEMP-01', 1, 'TEMPERATURE', 'v2.1.0', 1, '2026-01-10'),
(102, 'STM32-FLOW-02', 2, 'FLOW_RATE', 'v1.4.2', 1, '2026-01-15'),
(103, 'ESP32-TEMP-03', 3, 'TEMPERATURE', 'v2.1.0', 1, '2026-02-01'),
(104, 'PLC-PRES-04', 2, 'PRESSURE', 'v3.0.1', 1, '2026-02-05');

INSERT INTO telemetry_readings (reading_id, node_id, recorded_at, metric_value, battery_voltage) VALUES
(1, 101, '2026-03-01 08:00:00', 21.4, 3.30),
(2, 101, '2026-03-01 09:00:00', 22.8, 3.28),
(3, 101, '2026-03-01 10:00:00', 25.6, 3.25),
(4, 102, '2026-03-01 08:00:00', 14.2, 4.95),
(5, 102, '2026-03-01 09:00:00', 18.9, 4.92),
(6, 103, '2026-03-01 08:00:00', 19.1, 3.29),
(7, 103, '2026-03-01 09:00:00', 24.5, 3.10),
(8, 104, '2026-03-01 08:00:00', 101.3, 5.00);

INSERT INTO anomaly_alerts (alert_id, reading_id, severity, alert_message, resolved) VALUES
(1, 3, 'CRITICAL', 'Cleanroom temperature exceeded target by >4C', 0),
(2, 7, 'MEDIUM', 'Server room thermal spike detected', 1);

COMMIT;