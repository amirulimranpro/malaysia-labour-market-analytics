# Data Dictionary — Malaysia Labour Market & Salary Analysis

This dictionary documents the conformed star-schema tables in `data/processed/` (used identically by Excel, MySQL 8, and Power BI) alongside their raw DOSM source mappings.

---

## 1. Conformed Dimension Tables

### `dim_date.csv` (202 rows — Grain: 1 row per month, `2010-01-01` to `2026-10-01`)
| Column | Data Type | Nullable | Description |
|---|---|---|---|
| `date_key` | DATE (`YYYY-MM-DD`) | No (PK) | First day of calendar month (`YYYY-MM-01`) |
| `year` | INT | No | Calendar year (`2010`–`2026`) |
| `quarter` | TINYINT | No | Calendar quarter (`1`–`4`) |
| `year_quarter` | VARCHAR(7) | No | Formatted year-quarter (`2026-Q4`) |
| `month_num` | TINYINT | No | Calendar month number (`1`–`12`) |
| `month_name` | VARCHAR(15) | No | Full English month name (`January`–`December`) |
| `month_short` | CHAR(3) | No | 3-letter month abbreviation (`Jan`–`Dec`) |
| `year_month` | CHAR(7) | No | Sortable `YYYY-MM` label |
| `is_year_start` | TINYINT(1) | No | `1` if January (`month_num = 1`), else `0` (links annual `YYYY-01-01` observations cleanly) |
| `census_benchmark` | VARCHAR(15) | No | DOSM LFS population benchmark: `2010 Census` (< 2025) or `2020 Census` (>= 2025) |

### `dim_state.csv` (17 rows — Grain: 1 row per geographic entity)
| Column | Data Type | Nullable | Description |
|---|---|---|---|
| `state_code` | VARCHAR(4) | No (PK) | Standardized 2–3 character code (`MY`, `SGR`, `KUL`, `PNG`, `JHR`, etc.) |
| `state_name` | VARCHAR(50) | No (Unique) | Official DOSM state/territory name matching raw CSVs |
| `geo_level` | VARCHAR(20) | No | `National`, `State`, or `Federal Territory` |
| `macro_region` | VARCHAR(25) | No | `National`, `Peninsular Malaysia`, or `East Malaysia` |
| `sub_region` | VARCHAR(20) | No | `National`, `Central`, `Northern`, `Southern`, `East Coast`, `Borneo` |
| `is_national` | TINYINT(1) | No | `1` for `Malaysia` aggregate row, `0` for the 16 states/FTs |
| `is_klang_valley_core` | TINYINT(1) | No | `1` for `Selangor`, `W.P. Kuala Lumpur`, `W.P. Putrajaya`, else `0` |

---

## 2. Analytical Fact Tables

### `fact_lfs_monthly.csv` (202 rows — Raw source: `lfs_month.csv`)
- **Grain:** 1 row per calendar month (`date`), National Malaysia level.
- **Aggregation Rule:** Non-additive stock/rate table — **never sum across months**.

| Column | Data Type | Unit | Raw Source Column | Description |
|---|---|---|---|---|
| `date` | DATE (PK, FK→`dim_date`) | `YYYY-MM-DD` | `date` | Reference month |
| `lf` | DECIMAL(10,1) | `'000` persons | `lf` | Total labour force (employed + unemployed) |
| `lf_employed` | DECIMAL(10,1) | `'000` persons | `lf_employed` | Employed persons |
| `lf_unemployed` | DECIMAL(10,1) | `'000` persons | `lf_unemployed` | Unemployed persons actively seeking work |
| `lf_outside` | DECIMAL(10,1) | `'000` persons | `lf_outside` | Working-age population outside labour force |
| `p_rate` | DECIMAL(5,1) | `%` | `p_rate` | Labour force participation rate (`lf / (lf + lf_outside) × 100`) |
| `ep_ratio` | DECIMAL(5,1) | `%` | `ep_ratio` | Employment-to-population ratio (`lf_employed / (lf + lf_outside) × 100`) |
| `u_rate` | DECIMAL(5,1) | `%` | `u_rate` | Unemployment rate (`lf_unemployed / lf × 100`) |
| `year` | INT | Year | *Derived* | Calendar year |
| `month_num` | TINYINT | Month (1–12) | *Derived* | Calendar month number |
| `census_benchmark` | VARCHAR(15) | Category | *Derived* | `2010 Census` (< 2025) or `2020 Census` (>= 2025) |
| `working_age_pop_k` | DECIMAL(10,1) | `'000` persons | *Derived* | `lf + lf_outside` |
| `u_rate_yoy_pp` | DECIMAL(6,2) | `pp` (Nullable) | *Derived* | YoY change in unemployment rate (`t` minus `t - 12m`), NULL for 2010 |
| `lf_employed_yoy_pct` | DECIMAL(6,2) | `%` (Nullable) | *Derived* | YoY % growth in employed persons, NULL for 2010 |

### `fact_formal_wages_monthly.csv` (918 rows — Raw source: `formal_wages_state.csv`)
- **Grain:** 1 row per `(state, date)`.
- **Aggregation Rule:** `wages_median` is non-additive (never sum or average across states); filter `is_national = 0` for state comparisons and `is_national = 1` for national benchmark.

| Column | Data Type | Unit | Raw Source Column | Description |
|---|---|---|---|---|
| `state` | VARCHAR(50) (PK) | Name | `state` | Official state name or `Malaysia` |
| `date` | DATE (PK, FK→`dim_date`) | `YYYY-MM-DD` | `date` | Reference month (`2022-01-01` to `2026-06-01`) |
| `employees` | INT | Exact persons | `employees` | Count of Malaysian citizen formal-sector employees by employer location |
| `wages_median` | INT | RM (nominal) | `wages_median` | Median monthly formal-sector wage (RM) |
| `state_code` | VARCHAR(4) (FK→`dim_state`) | Code | *Derived* | Conformed state key |
| `is_national` | TINYINT(1) | Flag (0/1) | *Derived* | `1` = `Malaysia`, `0` = State/FT |
| `year` | INT | Year | *Derived* | Calendar year |
| `month_num` | TINYINT | Month (1–12) | *Derived* | Calendar month number |
| `wages_median_yoy_pct` | DECIMAL(6,2) | `%` (Nullable) | *Derived* | YoY % growth in median wage, NULL for 2022 |
| `employees_yoy_pct` | DECIMAL(6,2) | `%` (Nullable) | *Derived* | YoY % growth in formal employees, NULL for 2022 |

### `fact_annual_wages_state_sex.csv` (816 rows — Raw source: `wages_state.csv`)
- **Grain:** 1 row per `(state, date, sex)`.
- **Aggregation Rule:** Always filter to explicit `sex` (`both` OR `male`/`female`) and separate `is_national = 1` vs `0`. Never average medians across states or years.

| Column | Data Type | Unit | Raw Source Column | Description |
|---|---|---|---|---|
| `state` | VARCHAR(50) (PK) | Name | `state` | Official state name or `Malaysia` |
| `date` | DATE (PK, FK→`dim_date`) | `YYYY-MM-DD` | `date` | Annual reference date (`YYYY-01-01`, 2010–2025) |
| `sex` | VARCHAR(10) (PK) | Category | `sex` | `both`, `male`, or `female` |
| `recipients` | DECIMAL(10,1) | `'000` persons | `recipients` | Estimated paid employee recipients (aged 15–64, public & private) |
| `wages_median` | INT | RM (nominal) | `wages_median` | Annual survey median monthly salary & wage (RM) |
| `wages_mean` | INT | RM (nominal) | `wages_mean` | Annual survey mean monthly salary & wage (RM) |
| `year` | INT | Year | *Derived* | Reference survey year |
| `state_code` | VARCHAR(4) (FK→`dim_state`) | Code | *Derived* | Conformed state key |
| `is_national` | TINYINT(1) | Flag (0/1) | *Derived* | `1` = `Malaysia`, `0` = State/FT |
| `mean_to_median_ratio` | DECIMAL(5,3) | Ratio | *Derived* | `wages_mean / wages_median` (measures right-skewness) |
| `wages_median_yoy_pct` | DECIMAL(6,2) | `%` (Nullable) | *Derived* | YoY % change in median wage, NULL for 2010 |
| `wages_mean_yoy_pct` | DECIMAL(6,2) | `%` (Nullable) | *Derived* | YoY % change in mean wage, NULL for 2010 |

