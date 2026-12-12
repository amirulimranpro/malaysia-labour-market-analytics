-- =============================================================================
-- 05_business_analysis_queries.sql
-- Malaysia Labour Market & Salary Analysis
-- Purpose: Business analysis queries covering employment, wages, and gender pay.
-- =============================================================================

USE malaysia_labour_analytics;

-- -----------------------------------------------------------------------------
-- BQ1 & BQ2: How has Malaysia's unemployment rate changed over time, and how has
--            employment grown? (Percentage points for u_rate; % for employment)
-- -----------------------------------------------------------------------------
WITH lfs_window AS (
    SELECT
        f.date,
        d.year,
        d.month_short,
        f.census_benchmark,
        f.lf,
        f.lf_employed,
        f.lf_unemployed,
        f.u_rate,
        f.p_rate,
        LAG(f.u_rate, 12)      OVER (ORDER BY f.date) AS u_rate_prev_yr,
        LAG(f.lf_employed, 12) OVER (ORDER BY f.date) AS emp_prev_yr,
        ROUND(AVG(f.u_rate) OVER (ORDER BY f.date ROWS BETWEEN 11 PRECEDING AND CURRENT ROW), 2) AS u_rate_rolling_12m
    FROM fact_lfs_monthly f
    JOIN dim_date d ON f.date = d.date_key
)
SELECT
    date,
    census_benchmark,
    lf_employed                                                        AS employed_k,
    u_rate                                                             AS u_rate_pct,
    u_rate_rolling_12m,
    ROUND(u_rate - u_rate_prev_yr, 2)                                  AS u_rate_yoy_pp,
    ROUND(((lf_employed - emp_prev_yr) / emp_prev_yr) * 100, 2)        AS employed_yoy_pct,
    CASE
        WHEN date BETWEEN '2020-03-01' AND '2021-12-01' THEN 'COVID-19 Shock & Recovery'
        WHEN year = 2025                                THEN '2020 Census Re-Benchmarked Year'
        WHEN u_rate <= 3.0                              THEN 'Tight Labour Market (<=3.0%)'
        ELSE 'Standard Expansion'
    END AS labour_market_regime
FROM lfs_window
WHERE date >= '2019-01-01'
ORDER BY date DESC;

-- -----------------------------------------------------------------------------
-- BQ3: Which states report the highest median formal-sector wages? (Latest Month)
--      Demonstrates RANK(), DENSE_RANK(), and strict exclusion of Malaysia row.
-- -----------------------------------------------------------------------------
WITH latest_period AS (
    SELECT MAX(date) AS latest_date FROM fact_formal_wages_monthly
),
nat_bench AS (
    SELECT f.wages_median AS my_median_rm
    FROM fact_formal_wages_monthly f
    JOIN latest_period lp ON f.date = lp.latest_date
    WHERE f.is_national = 1
)
SELECT
    ROW_NUMBER() OVER (ORDER BY f.wages_median DESC, f.employees DESC) AS row_num_tiebreak,
    RANK()       OVER (ORDER BY f.wages_median DESC) AS wage_rank,
    DENSE_RANK() OVER (ORDER BY f.wages_median DESC) AS wage_dense_rank,
    d.state_name,
    d.macro_region,
    d.sub_region,
    f.date                                           AS reference_month,
    f.wages_median                                   AS formal_median_rm,
    nb.my_median_rm                                  AS national_median_rm,
    (f.wages_median - nb.my_median_rm)               AS diff_vs_national_rm,
    ROUND(((f.wages_median / nb.my_median_rm) - 1) * 100, 2) AS pct_vs_national,
    f.employees                                      AS formal_employees,
    CASE
        WHEN f.wages_median >  nb.my_median_rm THEN 'Above National Benchmark'
        WHEN f.wages_median =  nb.my_median_rm THEN 'At National Benchmark'
        ELSE 'Below National Benchmark'
    END AS benchmark_tier
FROM fact_formal_wages_monthly f
JOIN dim_state d      ON f.state_code = d.state_code
JOIN latest_period lp ON f.date = lp.latest_date
CROSS JOIN nat_bench nb
WHERE d.is_national = 0
ORDER BY wage_rank, f.employees DESC;

-- -----------------------------------------------------------------------------
-- BQ4: Which states experience the strongest YoY formal-sector wage growth?
--      Computed directly via SQL LAG(..., 12) to reconcile with Python & DAX.
-- -----------------------------------------------------------------------------
WITH yoy_calc AS (
    SELECT
        f.state_code,
        d.state_name,
        d.macro_region,
        f.date,
        f.wages_median,
        LAG(f.wages_median, 12) OVER (PARTITION BY f.state_code ORDER BY f.date) AS wages_median_prev_yr,
        f.employees,
        LAG(f.employees, 12)    OVER (PARTITION BY f.state_code ORDER BY f.date) AS employees_prev_yr
    FROM fact_formal_wages_monthly f
    JOIN dim_state d ON f.state_code = d.state_code
    WHERE d.is_national = 0
)
SELECT
    DENSE_RANK() OVER (ORDER BY ((wages_median - wages_median_prev_yr) / wages_median_prev_yr) DESC) AS growth_rank,
    state_name,
    macro_region,
    date                                                                        AS reference_month,
    wages_median_prev_yr                                                        AS prev_yr_median_rm,
    wages_median                                                                AS current_median_rm,
    (wages_median - wages_median_prev_yr)                                       AS yoy_change_rm,
    ROUND(((wages_median - wages_median_prev_yr) / wages_median_prev_yr) * 100, 2) AS wages_yoy_growth_pct,
    ROUND(((employees - employees_prev_yr) / employees_prev_yr) * 100, 2)       AS employees_yoy_growth_pct
FROM yoy_calc
WHERE date = (SELECT MAX(date) FROM fact_formal_wages_monthly)
ORDER BY growth_rank, current_median_rm DESC;

-- -----------------------------------------------------------------------------
-- BQ5: How do Selangor and W.P. Kuala Lumpur compare with national benchmarks?
--      Tracks monthly RM premium and % premium from Jan 2022 to Jun 2026.
-- -----------------------------------------------------------------------------
WITH national_series AS (
    SELECT date, wages_median AS my_median_rm, employees AS my_employees
    FROM fact_formal_wages_monthly
    WHERE is_national = 1
)
SELECT
    f.date,
    d.state_name,
    f.wages_median                                                AS state_median_rm,
    n.my_median_rm                                                AS malaysia_median_rm,
    (f.wages_median - n.my_median_rm)                             AS premium_rm,
    ROUND(((f.wages_median / n.my_median_rm) - 1) * 100, 2)       AS premium_pct,
    f.employees                                                   AS state_formal_employees,
    ROUND((f.employees / n.my_employees) * 100, 2)                AS share_of_national_formal_workforce_pct
FROM fact_formal_wages_monthly f
JOIN dim_state d       ON f.state_code = d.state_code
JOIN national_series n ON f.date = n.date
WHERE d.state_code IN ('KUL', 'SGR')
ORDER BY f.date DESC, d.state_name;

-- -----------------------------------------------------------------------------
-- BQ6: How have median and mean wages changed historically (2010–2025)?
--      Uses SWS annual national series (sex = 'both') + skewness & cumulative index.
-- -----------------------------------------------------------------------------
WITH nat_annual AS (
    SELECT
        year,
        recipients,
        wages_median,
        wages_mean,
        mean_to_median_ratio,
        LAG(wages_median, 1) OVER (ORDER BY year) AS prev_yr_median,
        LAG(wages_mean, 1)   OVER (ORDER BY year) AS prev_yr_mean,
        FIRST_VALUE(wages_median) OVER (ORDER BY year) AS base_2010_median,
        FIRST_VALUE(wages_mean)   OVER (ORDER BY year) AS base_2010_mean
    FROM fact_annual_wages_state_sex
    WHERE is_national = 1
      AND sex = 'both'
)
SELECT
    year,
    recipients                                                             AS recipients_k,
    wages_median                                                           AS median_rm,
    wages_mean                                                             AS mean_rm,
    (wages_mean - wages_median)                                            AS mean_minus_median_rm,
    mean_to_median_ratio,
    ROUND(((wages_median - prev_yr_median) / prev_yr_median) * 100, 2)     AS median_yoy_pct,
    ROUND(((wages_mean - prev_yr_mean) / prev_yr_mean) * 100, 2)           AS mean_yoy_pct,
    ROUND(((wages_median / base_2010_median) - 1) * 100, 2)                AS cum_median_growth_since_2010_pct,
    ROUND(((wages_mean   / base_2010_mean)   - 1) * 100, 2)                AS cum_mean_growth_since_2010_pct
FROM nat_annual
ORDER BY year;

-- -----------------------------------------------------------------------------
-- BQ7A: National Sex Wage Gap Trend (2010–2025)
-- -----------------------------------------------------------------------------
SELECT
    year,
    MAX(CASE WHEN sex = 'male'   THEN wages_median END) AS male_median_rm,
    MAX(CASE WHEN sex = 'female' THEN wages_median END) AS female_median_rm,
    MAX(CASE WHEN sex = 'male'   THEN wages_median END)
      - MAX(CASE WHEN sex = 'female' THEN wages_median END) AS median_gap_m_minus_f_rm,
    ROUND(
        MAX(CASE WHEN sex = 'female' THEN wages_median END)
        / MAX(CASE WHEN sex = 'male' THEN wages_median END) * 100, 2
    ) AS female_to_male_median_pct,
    MAX(CASE WHEN sex = 'male'   THEN wages_mean END)   AS male_mean_rm,
    MAX(CASE WHEN sex = 'female' THEN wages_mean END)   AS female_mean_rm,
    ROUND(
        MAX(CASE WHEN sex = 'female' THEN wages_mean END)
        / MAX(CASE WHEN sex = 'male' THEN wages_mean END) * 100, 2
    ) AS female_to_male_mean_pct
FROM fact_annual_wages_state_sex
WHERE is_national = 1
  AND sex IN ('male', 'female')
GROUP BY year
ORDER BY year;

-- -----------------------------------------------------------------------------
-- BQ7B: State-Level Sex Wage Differentials in 2025 (Excludes Malaysia row)
-- -----------------------------------------------------------------------------
SELECT
    d.state_name,
    d.macro_region,
    MAX(CASE WHEN f.sex = 'male'   THEN f.wages_median END) AS male_median_rm,
    MAX(CASE WHEN f.sex = 'female' THEN f.wages_median END) AS female_median_rm,
    MAX(CASE WHEN f.sex = 'male'   THEN f.wages_median END)
      - MAX(CASE WHEN f.sex = 'female' THEN f.wages_median END) AS median_gap_m_minus_f_rm,
    ROUND(
        MAX(CASE WHEN f.sex = 'female' THEN f.wages_median END)
        / MAX(CASE WHEN f.sex = 'male' THEN f.wages_median END) * 100, 2
    ) AS female_to_male_median_pct,
    CASE
        WHEN MAX(CASE WHEN f.sex = 'female' THEN f.wages_median END)
           > MAX(CASE WHEN f.sex = 'male'   THEN f.wages_median END) THEN 'Female Median Higher'
        ELSE 'Male Median Higher'
    END AS median_parity_direction
FROM fact_annual_wages_state_sex f
JOIN dim_state d ON f.state_code = d.state_code
WHERE f.year = 2025
  AND d.is_national = 0
  AND f.sex IN ('male', 'female')
GROUP BY d.state_name, d.macro_region
ORDER BY female_to_male_median_pct DESC;

-- -----------------------------------------------------------------------------
-- BQ8: Methodological Divergence Audit — Formal Sector (EPF/SOCSO Employer Loc)
--      vs Annual SWS (Public + Private Residence Survey) for Reference Year 2025
--      Illustrates why the two wage tables must NEVER be merged blindly.
-- -----------------------------------------------------------------------------
WITH fws_2025 AS (
    SELECT
        state_code,
        MIN(wages_median) AS fws_2025_min_median_rm,
        MAX(wages_median) AS fws_2025_max_median_rm,
        ROUND(AVG(employees), 0) AS fws_2025_avg_employees
    FROM fact_formal_wages_monthly
    WHERE year = 2025
    GROUP BY state_code
),
sws_2025 AS (
    SELECT
        state_code,
        wages_median AS sws_2025_median_rm,
        wages_mean   AS sws_2025_mean_rm,
        ROUND(recipients * 1000, 0) AS sws_2025_recipients_persons
    FROM fact_annual_wages_state_sex
    WHERE year = 2025
      AND sex = 'both'
)
SELECT
    d.state_name,
    s.sws_2025_median_rm,
    f.fws_2025_min_median_rm,
    f.fws_2025_max_median_rm,
    s.sws_2025_recipients_persons,
    f.fws_2025_avg_employees,
    (s.sws_2025_median_rm - f.fws_2025_max_median_rm) AS sws_minus_fws_max_rm
FROM dim_state d
JOIN fws_2025 f ON d.state_code = f.state_code
JOIN sws_2025 s ON d.state_code = s.state_code
ORDER BY ABS(s.sws_2025_median_rm - f.fws_2025_max_median_rm) DESC;

