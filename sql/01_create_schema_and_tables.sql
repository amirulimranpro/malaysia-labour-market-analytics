-- =============================================================================
-- 01_create_schema_and_tables.sql
-- Malaysia Labour Market & Salary Analysis
-- Target RDBMS: MySQL 8.0+ (Community Edition)
-- Description: Creates conformed Star Schema (2 dimensions + 3 fact tables)
--              preventing national/state double-counting and direct monthly-to-annual joins.
-- =============================================================================

CREATE DATABASE IF NOT EXISTS malaysia_labour_analytics
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE malaysia_labour_analytics;

-- Drop in dependency order for idempotent local rebuilds
DROP TABLE IF EXISTS fact_annual_wages_state_sex;
DROP TABLE IF EXISTS fact_formal_wages_monthly;
DROP TABLE IF EXISTS fact_lfs_monthly;
DROP TABLE IF EXISTS dim_state;
DROP TABLE IF EXISTS dim_date;

-- -----------------------------------------------------------------------------
-- 1. Conformed Date Dimension (Monthly Grain: 2010-01-01 to 2026-10-01)
-- -----------------------------------------------------------------------------
CREATE TABLE dim_date (
    date_key         DATE        NOT NULL,
    year             SMALLINT    NOT NULL,
    quarter          TINYINT     NOT NULL,
    year_quarter     CHAR(7)     NOT NULL,
    month_num        TINYINT     NOT NULL,
    month_name       VARCHAR(15) NOT NULL,
    month_short      CHAR(3)     NOT NULL,
    `year_month`     CHAR(7)     NOT NULL,
    is_year_start    TINYINT(1)  NOT NULL,
    census_benchmark VARCHAR(15) NOT NULL,
    PRIMARY KEY (date_key),
    INDEX idx_dim_date_year (year),
    CONSTRAINT chk_dim_date_quarter CHECK (quarter BETWEEN 1 AND 4),
    CONSTRAINT chk_dim_date_month   CHECK (month_num BETWEEN 1 AND 12)
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 2. Conformed State Dimension (Malaysia + 16 States & Federal Territories)
-- -----------------------------------------------------------------------------
CREATE TABLE dim_state (
    state_code           VARCHAR(4)  NOT NULL,
    state_name           VARCHAR(50) NOT NULL,
    geo_level            VARCHAR(20) NOT NULL,
    macro_region         VARCHAR(25) NOT NULL,
    sub_region           VARCHAR(20) NOT NULL,
    is_national          TINYINT(1)  NOT NULL,
    is_klang_valley_core TINYINT(1)  NOT NULL,
    PRIMARY KEY (state_code),
    UNIQUE KEY uq_dim_state_name (state_name),
    INDEX idx_dim_state_national (is_national)
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 3. Fact Table 1: Monthly Principal Labour Force Statistics (National)
--    Units: Headcounts in '000 persons; Rates in %
--    Guardrail: Stock metrics must NEVER be summed across months.
-- -----------------------------------------------------------------------------
CREATE TABLE fact_lfs_monthly (
    date                DATE          NOT NULL,
    lf                  DECIMAL(10,1) NOT NULL COMMENT 'Total labour force (thousands)',
    lf_employed         DECIMAL(10,1) NOT NULL COMMENT 'Employed persons (thousands)',
    lf_unemployed       DECIMAL(10,1) NOT NULL COMMENT 'Unemployed persons (thousands)',
    lf_outside          DECIMAL(10,1) NOT NULL COMMENT 'Outside labour force (thousands)',
    p_rate              DECIMAL(5,1)  NOT NULL COMMENT 'Participation rate (%)',
    ep_ratio            DECIMAL(5,1)  NOT NULL COMMENT 'Employment-to-population ratio (%)',
    u_rate              DECIMAL(5,1)  NOT NULL COMMENT 'Unemployment rate (%)',
    year                SMALLINT      NOT NULL,
    month_num           TINYINT       NOT NULL,
    census_benchmark    VARCHAR(15)   NOT NULL,
    working_age_pop_k   DECIMAL(10,1) NOT NULL,
    u_rate_yoy_pp       DECIMAL(6,2)  NULL COMMENT 'YoY change in percentage points',
    lf_employed_yoy_pct DECIMAL(6,2)  NULL COMMENT 'YoY % change in employed persons',
    PRIMARY KEY (date),
    CONSTRAINT fk_lfs_date FOREIGN KEY (date) REFERENCES dim_date (date_key),
    CONSTRAINT chk_lfs_positive CHECK (lf > 0 AND lf_employed > 0 AND u_rate >= 0)
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 4. Fact Table 2: Monthly Formal Sector Wages by State
--    Units: employees in EXACT persons; wages_median in nominal RM
--    Guardrail: Separate is_national=1 vs 0; NEVER sum or average wages_median.
-- -----------------------------------------------------------------------------
CREATE TABLE fact_formal_wages_monthly (
    state                 VARCHAR(50)  NOT NULL,
    date                  DATE         NOT NULL,
    employees             INT          NOT NULL COMMENT 'Malaysian citizen formal employees (exact persons)',
    wages_median          INT          NOT NULL COMMENT 'Median monthly formal wage (RM)',
    state_code            VARCHAR(4)   NOT NULL,
    is_national           TINYINT(1)   NOT NULL,
    year                  SMALLINT     NOT NULL,
    month_num             TINYINT      NOT NULL,
    wages_median_yoy_pct  DECIMAL(6,2) NULL,
    employees_yoy_pct     DECIMAL(6,2) NULL,
    PRIMARY KEY (state_code, date),
    INDEX idx_fws_date_nat (date, is_national),
    CONSTRAINT fk_fws_date  FOREIGN KEY (date)       REFERENCES dim_date (date_key),
    CONSTRAINT fk_fws_state FOREIGN KEY (state_code) REFERENCES dim_state (state_code),
    CONSTRAINT chk_fws_positive CHECK (employees > 0 AND wages_median > 0)
) ENGINE=InnoDB;

-- -----------------------------------------------------------------------------
-- 5. Fact Table 3: Annual Salaries & Wages by State & Sex (SWS)
--    Units: recipients in '000 persons; wages_median & wages_mean in nominal RM
--    Guardrail: Always filter sex ('both' OR 'male'/'female') and is_national.
-- -----------------------------------------------------------------------------
CREATE TABLE fact_annual_wages_state_sex (
    state                VARCHAR(50)   NOT NULL,
    date                 DATE          NOT NULL,
    sex                  ENUM('both', 'male', 'female') NOT NULL,
    recipients           DECIMAL(10,1) NOT NULL COMMENT 'Paid employees aged 15-64 (thousands)',
    wages_median         INT           NOT NULL COMMENT 'Median monthly salary & wage (RM)',
    wages_mean           INT           NOT NULL COMMENT 'Mean monthly salary & wage (RM)',
    year                 SMALLINT      NOT NULL,
    state_code           VARCHAR(4)    NOT NULL,
    is_national          TINYINT(1)    NOT NULL,
    mean_to_median_ratio DECIMAL(5,3)  NOT NULL,
    wages_median_yoy_pct DECIMAL(6,2)  NULL,
    wages_mean_yoy_pct   DECIMAL(6,2)  NULL,
    PRIMARY KEY (state_code, date, sex),
    INDEX idx_ws_year_sex_nat (year, sex, is_national),
    CONSTRAINT fk_ws_date  FOREIGN KEY (date)       REFERENCES dim_date (date_key),
    CONSTRAINT fk_ws_state FOREIGN KEY (state_code) REFERENCES dim_state (state_code),
    CONSTRAINT chk_ws_positive CHECK (recipients > 0 AND wages_median > 0 AND wages_mean >= wages_median)
) ENGINE=InnoDB;

