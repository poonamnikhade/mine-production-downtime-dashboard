-- ============================================================================
-- File: sql/03_analysis_queries.sql
-- Project: Mine Production & Equipment Downtime Analytics Dashboard
-- Purpose: 8 analytical SQL queries using GROUP BY, aggregate functions,
--          CASE expressions, and subqueries on the synthetic dataset.
-- ============================================================================

USE mine_analytics_db;

-- ----------------------------------------------------------------------------
-- Query 1: Overall Production & Downtime KPI Summary
-- Business Question: What is the full-year plan vs actual tonnage attainment
--                    and total equipment downtime recorded?
-- ----------------------------------------------------------------------------
SELECT
    COUNT(*) AS total_production_records,
    ROUND(SUM(planned_tonnage), 2) AS total_planned_tonnage,
    ROUND(SUM(actual_tonnage), 2) AS total_actual_tonnage,
    ROUND(SUM(planned_tonnage) - SUM(actual_tonnage), 2) AS total_tonnage_shortfall,
    ROUND((SUM(actual_tonnage) / SUM(planned_tonnage)) * 100, 2) AS overall_attainment_pct,
    ROUND(SUM(operating_hours), 2) AS total_operating_hours,
    (SELECT COUNT(*) FROM equipment_downtime) AS total_downtime_events,
    (SELECT ROUND(SUM(downtime_hours), 2) FROM equipment_downtime) AS total_downtime_hours
FROM production_records;


-- ----------------------------------------------------------------------------
-- Query 2: Monthly Production Attainment & Downtime Trend
-- Business Question: How do planned tonnage, actual tonnage, attainment %,
--                    and downtime hours change across the 12 months?
-- ----------------------------------------------------------------------------
SELECT
    p.month_num,
    p.month_name,
    ROUND(SUM(p.planned_tonnage), 2) AS planned_tonnage,
    ROUND(SUM(p.actual_tonnage), 2) AS actual_tonnage,
    ROUND((SUM(p.actual_tonnage) / SUM(p.planned_tonnage)) * 100, 2) AS attainment_pct,
    COALESCE(d.downtime_events, 0) AS downtime_events,
    COALESCE(d.downtime_hours, 0.00) AS downtime_hours
FROM production_records p
LEFT JOIN (
    SELECT
        month_num,
        COUNT(*) AS downtime_events,
        ROUND(SUM(downtime_hours), 2) AS downtime_hours
    FROM equipment_downtime
    GROUP BY month_num
) d ON p.month_num = d.month_num
GROUP BY p.month_num, p.month_name, d.downtime_events, d.downtime_hours
ORDER BY p.month_num;


-- ----------------------------------------------------------------------------
-- Query 3: Seasonal Comparison — Monsoon (Jul-Sep) vs Non-Monsoon Months
-- Business Question: Does production attainment drop during the Jul-Sep
--                    monsoon quarter compared with the rest of the year?
-- ----------------------------------------------------------------------------
SELECT
    CASE
        WHEN month_num IN (7, 8, 9) THEN 'Monsoon (Jul-Sep)'
        ELSE 'Non-Monsoon (Oct-Jun)'
    END AS season_group,
    COUNT(*) AS record_count,
    ROUND(SUM(planned_tonnage), 2) AS planned_tonnage,
    ROUND(SUM(actual_tonnage), 2) AS actual_tonnage,
    ROUND((SUM(actual_tonnage) / SUM(planned_tonnage)) * 100, 2) AS attainment_pct
FROM production_records
GROUP BY season_group
ORDER BY attainment_pct ASC;


-- ----------------------------------------------------------------------------
-- Query 4: Shift-Wise Production Performance vs Overall Average
-- Business Question: Which shifts outperform or fall behind the overall
--                    plant attainment average, and how much downtime occurs?
-- ----------------------------------------------------------------------------
SELECT
    p.shift,
    ROUND(SUM(p.planned_tonnage), 2) AS planned_tonnage,
    ROUND(SUM(p.actual_tonnage), 2) AS actual_tonnage,
    ROUND((SUM(p.actual_tonnage) / SUM(p.planned_tonnage)) * 100, 2) AS shift_attainment_pct,
    ROUND(
        ((SUM(p.actual_tonnage) / SUM(p.planned_tonnage)) * 100) -
        (SELECT (SUM(actual_tonnage) / SUM(planned_tonnage)) * 100 FROM production_records),
        2
    ) AS variance_vs_overall_pct_pts,
    COALESCE(d.downtime_events, 0) AS downtime_events,
    COALESCE(d.downtime_hours, 0.00) AS downtime_hours
FROM production_records p
LEFT JOIN (
    SELECT
        shift,
        COUNT(*) AS downtime_events,
        ROUND(SUM(downtime_hours), 2) AS downtime_hours
    FROM equipment_downtime
    GROUP BY shift
) d ON p.shift = d.shift
GROUP BY p.shift, d.downtime_events, d.downtime_hours
ORDER BY shift_attainment_pct DESC;


-- ----------------------------------------------------------------------------
-- Query 5: Section-Wise Plan vs Actual Tonnage & Variance
-- Business Question: How does each mine section perform against its plan?
-- ----------------------------------------------------------------------------
SELECT
    p.section,
    ROUND(SUM(p.planned_tonnage), 2) AS planned_tonnage,
    ROUND(SUM(p.actual_tonnage), 2) AS actual_tonnage,
    ROUND(SUM(p.planned_tonnage) - SUM(p.actual_tonnage), 2) AS tonnage_gap,
    ROUND((SUM(p.actual_tonnage) / SUM(p.planned_tonnage)) * 100, 2) AS attainment_pct,
    COALESCE(d.downtime_hours, 0.00) AS total_downtime_hours
FROM production_records p
LEFT JOIN (
    SELECT
        section,
        ROUND(SUM(downtime_hours), 2) AS downtime_hours
    FROM equipment_downtime
    GROUP BY section
) d ON p.section = d.section
GROUP BY p.section, d.downtime_hours
ORDER BY planned_tonnage DESC;


-- ----------------------------------------------------------------------------
-- Query 6: Downtime Breakdown by Cause Category & Share of Total Hours
-- Business Question: Which downtime categories account for the most lost
--                    hours and what % of total downtime does each cause?
-- ----------------------------------------------------------------------------
SELECT
    downtime_category,
    COUNT(*) AS event_count,
    ROUND(SUM(downtime_hours), 2) AS total_downtime_hours,
    ROUND(AVG(downtime_hours), 2) AS avg_hours_per_event,
    ROUND(
        (SUM(downtime_hours) / (SELECT SUM(downtime_hours) FROM equipment_downtime)) * 100,
        2
    ) AS share_of_total_downtime_pct
FROM equipment_downtime
GROUP BY downtime_category
ORDER BY total_downtime_hours DESC;


-- ----------------------------------------------------------------------------
-- Query 7: Unplanned vs Scheduled Split & Top Specific Downtime Reasons
-- Business Question: What share of downtime is unplanned, and which specific
--                    reasons drive the highest cumulative downtime hours?
-- ----------------------------------------------------------------------------
-- Part A: Unplanned vs Scheduled Summary
SELECT
    CASE WHEN is_unplanned = 1 THEN 'Unplanned Downtime' ELSE 'Scheduled Maintenance' END AS downtime_type,
    COUNT(*) AS event_count,
    ROUND(SUM(downtime_hours), 2) AS total_hours,
    ROUND(
        (SUM(downtime_hours) / (SELECT SUM(downtime_hours) FROM equipment_downtime)) * 100,
        2
    ) AS share_pct
FROM equipment_downtime
GROUP BY is_unplanned
ORDER BY total_hours DESC;

-- Part B: Top 10 Specific Downtime Reasons
SELECT
    downtime_category,
    downtime_reason,
    COUNT(*) AS event_count,
    ROUND(SUM(downtime_hours), 2) AS total_hours,
    ROUND(AVG(downtime_hours), 2) AS avg_hours_per_event
FROM equipment_downtime
GROUP BY downtime_category, downtime_reason
ORDER BY total_hours DESC
LIMIT 10;


-- ----------------------------------------------------------------------------
-- Query 8: Equipment Units With Above-Average Downtime Hours
-- Business Question: Which individual equipment units experience more
--                    downtime hours than the fleet average per unit?
-- ----------------------------------------------------------------------------
SELECT
    equipment_id,
    equipment_type,
    section,
    COUNT(*) AS downtime_events,
    ROUND(SUM(downtime_hours), 2) AS total_downtime_hours,
    ROUND(AVG(downtime_hours), 2) AS avg_hours_per_event
FROM equipment_downtime
GROUP BY equipment_id, equipment_type, section
HAVING SUM(downtime_hours) > (
    SELECT AVG(eq_hours)
    FROM (
        SELECT SUM(downtime_hours) AS eq_hours
        FROM equipment_downtime
        GROUP BY equipment_id
    ) fleet_totals
)
ORDER BY total_downtime_hours DESC;

