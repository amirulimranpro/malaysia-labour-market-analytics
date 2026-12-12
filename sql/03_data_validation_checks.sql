-- =============================================================================
-- 03_data_validation_checks.sql
-- Malaysia Labour Market & Salary Analysis
-- Purpose: Post-load data quality, row-count, rounding, and structural break checks
-- =============================================================================

USE malaysia_labour_analytics;

-- 1. Row Count Reconciliation (Expected: dim_date=202, dim_state=17, lfs=202, fws=918, ws=816)
SELECT 'dim_date'                   AS table_name, COUNT(*) AS actual_rows, 202 AS expected_rows, IF(COUNT(*) = 202, 'PASS', 'FAIL') AS status FROM dim_date
UNION ALL
SELECT 'dim_state',                                COUNT(*),                17,                    IF(COUNT(*) = 17,  'PASS', 'FAIL')           FROM dim_state
UNION ALL
SELECT 'fact_lfs_monthly',                         COUNT(*),                202,                   IF(COUNT(*) = 202, 'PASS', 'FAIL')           FROM fact_lfs_monthly
UNION ALL
SELECT 'fact_formal_wages_monthly',                COUNT(*),                918,                   IF(COUNT(*) = 918, 'PASS', 'FAIL')           FROM fact_formal_wages_monthly
UNION ALL
SELECT 'fact_annual_wages_state_sex',              COUNT(*),                816,                   IF(COUNT(*) = 816, 'PASS', 'FAIL')           FROM fact_annual_wages_state_sex;

-- 2. Verify Zero Duplicate Keys Across Fact Tables (beyond PK enforcement)
SELECT 'lfs_dup_dates' AS check_name, COUNT(*) AS issue_count
FROM (SELECT date FROM fact_lfs_monthly GROUP BY date HAVING COUNT(*) > 1) t
UNION ALL
SELECT 'fws_dup_state_date', COUNT(*)
FROM (SELECT state_code, date FROM fact_formal_wages_monthly GROUP BY state_code, date HAVING COUNT(*) > 1) t
UNION ALL
SELECT 'ws_dup_state_date_sex', COUNT(*)
FROM (SELECT state_code, date, sex FROM fact_annual_wages_state_sex GROUP BY state_code, date, sex HAVING COUNT(*) > 1) t;

-- 3. Verify LFS Mathematical Identities (Rounding Tolerance <= 0.1k / <= 0.06 pp)
SELECT
    MAX(ABS(lf - (lf_employed + lf_unemployed)))                      AS max_lf_sum_diff_k,
    ROUND(MAX(ABS(u_rate - (lf_unemployed / lf * 100))), 4)           AS max_urate_diff_pp,
    ROUND(MAX(ABS(p_rate - (lf / (lf + lf_outside) * 100))), 4)       AS max_prate_diff_pp
FROM fact_lfs_monthly;

-- 4. Verify Census Benchmark Break (Dec 2024 vs Jan 2025)
SELECT
    date,
    census_benchmark,
    lf,
    lf_employed,
    u_rate,
    p_rate,
    ROUND(lf - LAG(lf) OVER (ORDER BY date), 1)                 AS lf_mom_change_k,
    ROUND(lf_employed - LAG(lf_employed) OVER (ORDER BY date), 1) AS emp_mom_change_k,
    ROUND(u_rate - LAG(u_rate) OVER (ORDER BY date), 2)         AS urate_mom_pp
FROM fact_lfs_monthly
WHERE date BETWEEN '2024-11-01' AND '2025-02-01'
ORDER BY date;

-- 5. Reconcile Malaysia Row vs Sum of 16 States in Formal Sector Wages
SELECT
    date,
    MAX(CASE WHEN is_national = 1 THEN employees END) AS malaysia_employees,
    SUM(CASE WHEN is_national = 0 THEN employees END) AS sum_16_states_employees,
    MAX(CASE WHEN is_national = 1 THEN employees END)
      - SUM(CASE WHEN is_national = 0 THEN employees END) AS rounding_diff_persons
FROM fact_formal_wages_monthly
GROUP BY date
HAVING ABS(rounding_diff_persons) > 0
ORDER BY date DESC
LIMIT 10;

-- 6. Reconcile Annual Wages: both vs (male + female) Recipients & Skewness Check
SELECT
    MAX(ABS(both_rec - (male_rec + female_rec))) AS max_sex_sum_diff_k,
    SUM(CASE WHEN wages_mean_lt_median > 0 THEN 1 ELSE 0 END) AS skewness_violations
FROM (
    SELECT
        date,
        state_code,
        MAX(CASE WHEN sex = 'both'   THEN recipients END) AS both_rec,
        MAX(CASE WHEN sex = 'male'   THEN recipients END) AS male_rec,
        MAX(CASE WHEN sex = 'female' THEN recipients END) AS female_rec,
        SUM(CASE WHEN wages_mean < wages_median THEN 1 ELSE 0 END) AS wages_mean_lt_median
    FROM fact_annual_wages_state_sex
    GROUP BY date, state_code
) sub;

