-- ============================================================================
-- Analytical Queries, CTEs, Window Functions & Views
-- ============================================================================

-- 1. Reusable View: Latest health status and alert count per sensor node
CREATE VIEW vw_node_health_summary AS
SELECT
    n.node_code,
    z.zone_name,
    n.sensor_type,
    COUNT(r.reading_id) AS total_readings,
    ROUND(AVG(r.metric_value), 2) AS avg_metric_value,
    MIN(r.battery_voltage) AS min_battery_v,
    COUNT(a.alert_id) AS total_alerts
FROM sensor_nodes n
INNER JOIN zones z ON n.zone_id = z.zone_id
LEFT JOIN telemetry_readings r ON n.node_id = r.node_id
LEFT JOIN anomaly_alerts a ON r.reading_id = a.reading_id
GROUP BY n.node_id, n.node_code, z.zone_name, n.sensor_type;

-- 2. Window Function Query: Moving average & delta from previous reading
SELECT
    n.node_code,
    r.recorded_at,
    r.metric_value,
    ROUND(
        AVG(r.metric_value) OVER (
            PARTITION BY r.node_id
            ORDER BY r.recorded_at
            ROWS BETWEEN 1 PRECEDING AND CURRENT ROW
        ), 2
    ) AS two_point_moving_avg,
    ROUND(
        r.metric_value - LAG(r.metric_value) OVER (
            PARTITION BY r.node_id
            ORDER BY r.recorded_at
        ), 2
    ) AS delta_from_prev
FROM telemetry_readings r
INNER JOIN sensor_nodes n ON r.node_id = n.node_id
ORDER BY n.node_code, r.recorded_at;

-- 3. CTE Query: Identify temperature sensors exceeding zone targets
WITH temp_deviations AS (
    SELECT
        z.zone_name,
        n.node_code,
        r.recorded_at,
        r.metric_value AS actual_temp,
        z.target_temp_c,
        ROUND(r.metric_value - z.target_temp_c, 2) AS variance_c,
        RANK() OVER (PARTITION BY z.zone_id ORDER BY (r.metric_value - z.target_temp_c) DESC) AS spike_rank
    FROM telemetry_readings r
    INNER JOIN sensor_nodes n ON r.node_id = n.node_id
    INNER JOIN zones z ON n.zone_id = z.zone_id
    WHERE n.sensor_type = 'TEMPERATURE'
)
SELECT
    zone_name,
    node_code,
    recorded_at,
    actual_temp,
    target_temp_c,
    variance_c
FROM temp_deviations
WHERE variance_c > 1.0 AND spike_rank = 1;