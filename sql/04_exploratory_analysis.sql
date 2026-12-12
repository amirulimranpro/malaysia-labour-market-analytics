-- =============================================================================
-- 04_exploratory_analysis.sql
-- Malaysia Labour Market & Salary Analysis
-- =============================================================================

USE malaysia_labour_analytics;

-- State and federal territory coverage (excluding the Malaysia aggregate row)
SELECT DISTINCT
    state_code,
    state_name,
    geo_level,
    macro_region
FROM dim_state
WHERE is_national = 0
ORDER BY macro_region, state_name;

-- Date coverage across the three labour market fact tables
SELECT 'fact_lfs_monthly'            AS dataset, MIN(date) AS min_date, MAX(date) AS max_date, COUNT(DISTINCT date) AS periods FROM fact_lfs_monthly
UNION ALL
SELECT 'fact_formal_wages_monthly',              MIN(date),             MAX(date),             COUNT(DISTINCT date)            FROM fact_formal_wages_monthly
UNION ALL
SELECT 'fact_annual_wages_state_sex',            MIN(date),             MAX(date),             COUNT(DISTINCT date)            FROM fact_annual_wages_state_sex;

-- Annual average labour force, employment, unemployment rate, and participation rate (2010-2026)
SELECT
    year,
    MAX(census_benchmark)      AS census_benchmark,
    COUNT(*)                   AS months_reported,
    ROUND(AVG(lf), 1)          AS avg_labour_force_k,
    ROUND(AVG(lf_employed), 1) AS avg_employed_k,
    ROUND(AVG(u_rate), 2)      AS avg_u_rate_pct,
    MAX(u_rate)                AS peak_u_rate_pct,
    MIN(u_rate)                AS min_u_rate_pct,
    ROUND(AVG(p_rate), 2)      AS avg_p_rate_pct
FROM fact_lfs_monthly
GROUP BY year
ORDER BY year;

-- Regional distribution of formal citizen employees and median wage range (June 2026)
SELECT
    d.macro_region,
    d.sub_region,
    COUNT(DISTINCT d.state_code) AS states_count,
    SUM(f.employees)             AS formal_employees,
    ROUND(SUM(f.employees) / (
        SELECT employees FROM fact_formal_wages_monthly
        WHERE is_national = 1 AND date = '2026-06-01'
    ) * 100, 2)                  AS share_of_national_pct,
    MIN(f.wages_median)          AS lowest_state_median_rm,
    MAX(f.wages_median)          AS highest_state_median_rm
FROM fact_formal_wages_monthly f
JOIN dim_state d ON f.state_code = d.state_code
WHERE f.date = '2026-06-01'
  AND d.is_national = 0
GROUP BY d.macro_region, d.sub_region
ORDER BY formal_employees DESC;

-- States with formal median monthly wages at or above RM 3,000 in 2026
SELECT
    d.state_name,
    d.sub_region,
    COUNT(*)            AS months_in_2026,
    MIN(f.wages_median) AS min_2026_median_rm,
    MAX(f.wages_median) AS max_2026_median_rm,
    SUM(CASE WHEN f.wages_median >= 3000 THEN 1 ELSE 0 END) AS months_at_or_above_3000
FROM fact_formal_wages_monthly f
JOIN dim_state d ON f.state_code = d.state_code
WHERE f.year = 2026
  AND d.is_national = 0
GROUP BY d.state_name, d.sub_region
HAVING months_at_or_above_3000 >= 1
ORDER BY max_2026_median_rm DESC;

-- Calendar months without formal sector wage observations across the dim_date span
SELECT
    MIN(d.date_key) AS first_uncovered_month,
    MAX(d.date_key) AS last_uncovered_month,
    COUNT(*)        AS months_without_formal_wages
FROM dim_date d
LEFT JOIN fact_formal_wages_monthly f
    ON d.date_key = f.date AND f.is_national = 1
WHERE f.date IS NULL;
