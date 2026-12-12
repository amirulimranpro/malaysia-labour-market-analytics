# Data Cleaning & Transformation Log — Project 01

**Execution Date:** 2026-12-12  
**Pipeline Script:** `python/03_clean_validate_and_export.py`  
**Principle:** Preserve official raw DOSM CSVs untouched in `data/raw/`. Apply only transparent, non-destructive standardization, key enrichment, and analytical helper columns in `data/processed/`. Zero rows dropped; zero values imputed or altered.

---

## 1. Before-and-After Row Count Reconciliation

| Source Raw File | Raw Rows | Processed Output File | Clean Rows | Rows Dropped | Reason |
|---|---:|---|---:|---:|---|
| `data/raw/lfs_month.csv` | 202 | `data/processed/fact_lfs_monthly.csv` | 202 | 0 | No invalid, duplicate, or null rows |
| `data/raw/formal_wages_state.csv` | 918 | `data/processed/fact_formal_wages_monthly.csv` | 918 | 0 | No invalid, duplicate, or null rows |
| `data/raw/wages_state.csv` | 816 | `data/processed/fact_annual_wages_state_sex.csv` | 816 | 0 | No invalid, duplicate, or null rows |
| *(Derived)* | — | `data/processed/dim_date.csv` | 202 | — | Continuous monthly calendar `2010-01-01` to `2026-10-01` |
| *(Derived)* | — | `data/processed/dim_state.csv` | 17 | — | Conformed geographic dimension (`Malaysia` + 16 states/FTs) |

---

## 2. Step-by-Step Transformation Log

| Step | Target Table | Transformation Applied | Analytical Rationale | Verification Result |
|---|---|---|---|---|
| 1 | All 3 raw CSVs | Parsed `date` strings strictly via `pd.to_datetime` and standardized ISO `YYYY-MM-DD` format | Ensures identical date key parsing across Excel, MySQL `DATE`, and Power BI `Date` types | `0` parse failures across 1,936 total fact rows |
| 2 | `fact_formal_wages_monthly`, `fact_annual_wages_state_sex` | Trimmed whitespace (`str.strip()`) on `state` and lowercased `sex` | Prevents silent join failures on trailing spaces or mixed case | `0` unmapped states; `sex` strictly in `{both, male, female}` |
| 3 | `dim_state` + both wage facts | Mapped `state` to standardized `state_code` (`MY`, `KUL`, `SGR`, etc.), `geo_level`, `macro_region`, `sub_region`, and `is_national` flag | Separates national totals (`is_national = 1`) from 16 states (`is_national = 0`) to prevent double-counting and enable Peninsular vs. East Malaysia slicing | `100%` match (`0` nulls in `state_code`) |
| 4 | `dim_date` + `fact_lfs_monthly` | Added `census_benchmark` (`2010 Census` for `< 2025-01-01`; `2020 Census` for `>= 2025-01-01`) | Makes the DOSM 2025 Census benchmark break explicit in SQL, Excel, and Power BI visuals | Verified `-75.0k` LF jump between `2024-12-01` and `2025-01-01` |
| 5 | `fact_lfs_monthly` | Added `working_age_pop_k`, `u_rate_yoy_pp` (percentage-point diff vs. 12 months prior), and `lf_employed_yoy_pct` (% growth vs. 12 months prior) | Enforces percentage-point convention for unemployment rate deltas and percentage convention for headcount growth | Reconciled `2026-10-01`: `u_rate_yoy_pp = 0.00`, `lf_employed_yoy_pct = 1.04%` |
| 6 | `fact_formal_wages_monthly` | Sorted by `(state, date)` and computed `wages_median_yoy_pct` and `employees_yoy_pct` within each state partition (`shift(12)`) | Allows immediate verification against SQL `LAG(..., 12)` and DAX `SAMEPERIODLASTYEAR` | Reconciled Jun 2026: Malaysia `+4.75%`, KL `+4.45%`, Selangor `+3.18%`, Putrajaya `+5.30%` |
| 7 | `fact_annual_wages_state_sex` | Sorted by `(state, sex, date)` and computed `mean_to_median_ratio`, `wages_median_yoy_pct`, and `wages_mean_yoy_pct` (`shift(1)`) | Quantifies wage distribution right-skewness and annual nominal wage growth | Verified `mean >= median` on 816/816 rows (`0` anomalies) |

---

## 3. Decisions NOT to Alter Source Data
- **Rounding Discrepancies Retained:** Small differences between `Malaysia` totals and the sum of 16 states (`≤ ±300` persons in `formal_wages_state`; `≤ 0.2k` in `wages_state`) and between `both` and `male + female` (`≤ 0.9k`) were **preserved as published** so all portfolio numbers tie out exactly to official DOSM tables.
- **No Synthetic Imputation:** Because zero missing values exist, no imputation was performed. First-year YoY columns (`2010` for LFS/Annual Wages; `2022` for Formal Wages) are legitimately blank/`NULL` because prior-year observations do not exist in the dataset.

