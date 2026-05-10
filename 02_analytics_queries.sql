-- ============================================================
-- Chimes Analytics Suite
-- File: 02_analytics_queries.sql
-- Purpose: Operational and executive BI queries
-- ============================================================

-- ─── 1. EXECUTIVE KPI SUMMARY ────────────────────────────────
-- Total active clients, billable hours, and avg outcome score
SELECT
    COUNT(DISTINCT c.client_id)                          AS total_active_clients,
    SUM(se.duration_minutes) / 60.0                      AS total_billable_hours,
    ROUND(AVG(o.score), 1)                               AS avg_outcome_score,
    SUM(b.billed_amount)                                 AS total_billed_ytd,
    ROUND(SUM(b.collected_amount) /
          NULLIF(SUM(b.billed_amount),0) * 100, 1)       AS collection_rate_pct
FROM clients c
LEFT JOIN service_events se ON se.client_id = c.client_id
                            AND se.billable = TRUE
                            AND se.event_date >= DATE_TRUNC('year', CURRENT_DATE)
LEFT JOIN outcomes o        ON o.client_id   = c.client_id
LEFT JOIN billing  b        ON b.client_id   = c.client_id
                            AND b.service_month >= DATE_TRUNC('year', CURRENT_DATE)
WHERE c.status = 'active';


-- ─── 2. CLIENTS BY PROGRAM & FUNDING SOURCE ──────────────────
SELECT
    p.program_name,
    p.program_type,
    c.funding_source,
    COUNT(c.client_id)  AS client_count,
    ROUND(AVG(
        CURRENT_DATE - c.admission_date
    ), 0)               AS avg_days_enrolled
FROM clients c
JOIN programs p ON p.program_id = c.program_id
WHERE c.status = 'active'
GROUP BY p.program_name, p.program_type, c.funding_source
ORDER BY p.program_name, client_count DESC;


-- ─── 3. OUTCOME TRENDS BY DOMAIN (LAST 12 MONTHS) ────────────
SELECT
    domain,
    DATE_TRUNC('quarter', assessment_date)   AS quarter,
    ROUND(AVG(score), 1)                     AS avg_score,
    COUNT(*)                                 AS assessments_completed
FROM outcomes
WHERE assessment_date >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY domain, DATE_TRUNC('quarter', assessment_date)
ORDER BY domain, quarter;


-- ─── 4. DATA QUALITY AUDIT ───────────────────────────────────
-- Identifies records missing critical fields or with anomalies
SELECT
    'clients'                    AS table_name,
    'missing primary_diagnosis'  AS issue,
    COUNT(*)                     AS affected_rows
FROM clients WHERE primary_diagnosis IS NULL
UNION ALL
SELECT
    'service_events',
    'zero or negative duration',
    COUNT(*)
FROM service_events WHERE duration_minutes <= 0
UNION ALL
SELECT
    'billing',
    'collected exceeds billed',
    COUNT(*)
FROM billing WHERE collected_amount > billed_amount
UNION ALL
SELECT
    'incidents',
    'unresolved high/critical (>30 days)',
    COUNT(*)
FROM incidents
WHERE severity IN ('high','critical')
  AND resolved = FALSE
  AND incident_date < CURRENT_DATE - INTERVAL '30 days';


-- ─── 5. INCIDENT RATE BY PROGRAM ─────────────────────────────
SELECT
    p.program_name,
    COUNT(i.incident_id)                     AS total_incidents,
    COUNT(DISTINCT c.client_id)              AS clients_served,
    ROUND(COUNT(i.incident_id) * 1.0 /
          NULLIF(COUNT(DISTINCT c.client_id),0), 2) AS incidents_per_client,
    SUM(CASE WHEN i.severity = 'critical' THEN 1 ELSE 0 END) AS critical_count,
    ROUND(AVG(i.resolution_days), 1)         AS avg_resolution_days
FROM incidents i
JOIN clients  c ON c.client_id  = i.client_id
JOIN programs p ON p.program_id = c.program_id
WHERE i.incident_date >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY p.program_name
ORDER BY incidents_per_client DESC;


-- ─── 6. BILLING LEAKAGE ANALYSIS ─────────────────────────────
-- Compares billable service hours delivered vs billed revenue
SELECT
    p.program_name,
    DATE_TRUNC('month', b.service_month)     AS month,
    SUM(b.billed_amount)                     AS billed,
    SUM(b.collected_amount)                  AS collected,
    SUM(b.billed_amount) - SUM(b.collected_amount) AS leakage,
    COUNT(CASE WHEN b.claim_status='denied' THEN 1 END) AS denied_claims
FROM billing  b
JOIN clients  c ON c.client_id  = b.client_id
JOIN programs p ON p.program_id = c.program_id
WHERE b.service_month >= DATE_TRUNC('year', CURRENT_DATE)
GROUP BY p.program_name, DATE_TRUNC('month', b.service_month)
ORDER BY month, leakage DESC;


-- ─── 7. STAFF PRODUCTIVITY REPORT ───────────────────────────
SELECT
    staff_id,
    COUNT(DISTINCT event_date)              AS days_active,
    COUNT(event_id)                         AS total_sessions,
    ROUND(SUM(duration_minutes) / 60.0, 1) AS total_hours,
    ROUND(AVG(duration_minutes), 0)         AS avg_session_min,
    COUNT(DISTINCT client_id)               AS unique_clients
FROM service_events
WHERE event_date >= DATE_TRUNC('month', CURRENT_DATE)
GROUP BY staff_id
ORDER BY total_hours DESC;
