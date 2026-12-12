-- =============================================================================
-- 02_load_data.sql
-- Malaysia Labour Market & Salary Analysis
-- Target RDBMS: MySQL 8.0+ (Community Edition)
--
-- RUN FROM REPOSITORY ROOT:
--   cd malaysia-labour-market-analytics
--   mysql --local-infile=1 -u root -p < sql/02_load_data.sql
-- (If the server blocks local_infile, run: SET GLOBAL local_infile = 1;)
-- =============================================================================

USE malaysia_labour_analytics;

-- Load dimensions first (required by foreign key constraints)
LOAD DATA LOCAL INFILE 'data/processed/dim_date.csv'
INTO TABLE dim_date
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(date_key, year, quarter, year_quarter, month_num, month_name, month_short, `year_month`, is_year_start, @census_benchmark)
SET census_benchmark = TRIM(TRAILING '\r' FROM @census_benchmark);

LOAD DATA LOCAL INFILE 'data/processed/dim_state.csv'
INTO TABLE dim_state
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(state_code, state_name, geo_level, macro_region, sub_region, is_national, @is_klang_valley_core)
SET is_klang_valley_core = TRIM(TRAILING '\r' FROM @is_klang_valley_core);

-- Load Fact 1: Monthly LFS
LOAD DATA LOCAL INFILE 'data/processed/fact_lfs_monthly.csv'
INTO TABLE fact_lfs_monthly
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(date, lf, lf_employed, lf_unemployed, lf_outside, p_rate, ep_ratio, u_rate, year, month_num, census_benchmark, working_age_pop_k, @u_yoy, @emp_yoy)
SET
    u_rate_yoy_pp       = NULLIF(TRIM(TRAILING '\r' FROM @u_yoy), ''),
    lf_employed_yoy_pct = NULLIF(TRIM(TRAILING '\r' FROM @emp_yoy), '');

-- Load Fact 2: Monthly Formal Sector Wages
LOAD DATA LOCAL INFILE 'data/processed/fact_formal_wages_monthly.csv'
INTO TABLE fact_formal_wages_monthly
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(state, date, employees, wages_median, state_code, is_national, year, month_num, @w_yoy, @e_yoy)
SET
    wages_median_yoy_pct = NULLIF(TRIM(TRAILING '\r' FROM @w_yoy), ''),
    employees_yoy_pct    = NULLIF(TRIM(TRAILING '\r' FROM @e_yoy), '');

-- Load Fact 3: Annual Salaries & Wages by State & Sex
LOAD DATA LOCAL INFILE 'data/processed/fact_annual_wages_state_sex.csv'
INTO TABLE fact_annual_wages_state_sex
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(state, date, sex, recipients, wages_median, wages_mean, year, state_code, is_national, mean_to_median_ratio, @wm_yoy, @wmean_yoy)
SET
    wages_median_yoy_pct = NULLIF(TRIM(TRAILING '\r' FROM @wm_yoy), ''),
    wages_mean_yoy_pct   = NULLIF(TRIM(TRAILING '\r' FROM @wmean_yoy), '');

