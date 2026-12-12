# Data Quality Report — Project 01

**Dataset Retrieval Date:** 2026-12-12  
**Profiling Script:** `python/02_inspect_and_profile.py` & `python/03_clean_validate_and_export.py`  
**Policy:** Raw official DOSM files were **not** altered and **no artificial quality issues were manufactured**. All findings below reflect the genuine state of the published open data.

---

## 1. Executive Summary of Quality Audit

| Dataset | Raw Rows | Clean Rows | Missing Values | Exact Duplicates | PK Duplicates | Date Gaps | Overall Quality |
|---|---:|---:|---:|---:|---:|---:|---|
| `lfs_month.csv` | 202 | 202 | 0 | 0 | 0 (`date`) | 0 (Jan 2010–Oct 2026) | **High** (note 2025 census break) |
| `formal_wages_state.csv` | 918 | 918 | 0 | 0 | 0 (`date, state`) | 0 (Jan 2022–Jun 2026) | **High** (mixed national + state grain) |
| `wages_state.csv` | 816 | 816 | 0 | 0 | 0 (`date, state, sex`) | 0 (2010–2025 annual) | **High** (mixed national/state + `both`/sex grain) |

---

## 2. Detailed Quality Findings

### A. Completeness & Duplicates
- **Missing Values:** `0` nulls across all 18 columns across all 3 raw files.
- **Exact Duplicate Rows:** `0` in all 3 files.
- **Primary Key Uniqueness:** Confirmed unique on `(date)` for `lfs_month`, `(state, date)` for `formal_wages_state`, and `(state, date, sex)` for `wages_state`.
- **Temporal Continuity:**
  - `lfs_month`: 202/202 consecutive calendar months (`2010-01-01` to `2026-10-01`).
  - `formal_wages_state`: 54/54 consecutive calendar months (`2022-01-01` to `2026-06-01`) for all 17 geographic entities (`54 × 17 = 918`).
  - `wages_state`: 16/16 consecutive annual observations (`2010` to `2025`) for all 17 geographic entities × 3 sex categories (`16 × 17 × 3 = 816`).

### B. Schema, Data Types & Unit Heterogeneity (Critical Analytical Finding)
Although values are clean, **measurement units differ across tables** and must be standardized conceptually in documentation, SQL column naming, and BI formatting:
- `lfs_month`: `lf`, `lf_employed`, `lf_unemployed`, `lf_outside` are in **thousands (`'000`)** (1 decimal); `p_rate`, `ep_ratio`, `u_rate` are percentages (`%`, 1 decimal).
- `formal_wages_state`: `employees` is in **exact persons** (integer, e.g., `7,196,639`); `wages_median` is integer **RM**.
- `wages_state`: `recipients` is in **thousands (`'000`)** (1 decimal, e.g., `7,149.2`); `wages_median` and `wages_mean` are integer **RM**.

### C. Category Standardization & Cross-Table Consistency
- **State Names:** Both `formal_wages_state` and `wages_state` contain the **exact same 17 standardized strings**: `Malaysia` + 16 states & federal territories (`W.P. Kuala Lumpur`, `W.P. Labuan`, `W.P. Putrajaya`, `Pulau Pinang`, etc.). `0` unmapped or misspelled state names.
- **Sex Categories (`wages_state`):** Standardized lowercase `both`, `male`, `female` (`272` rows each).

### D. Mathematical & Rounding Reconciliation
1. **`lfs_month` Internal Identities:**
   - `MAX |lf - (lf_employed + lf_unemployed)| = 0.1` thousand (exact 1-decimal rounding tolerance).
   - `MAX |u_rate - (lf_unemployed / lf × 100)| = 0.0548 pp` (consistent with 1-decimal rounding).
   - `MAX |p_rate - (lf / (lf + lf_outside) × 100)| = 0.0543 pp` (consistent with 1-decimal rounding).
2. **`formal_wages_state` State Sum vs. National Row (`Malaysia`):**
   - `Malaysia employees - SUM(16 states)` ranges from `-300` to `+300` persons historically (0.004% of total) and is exactly `0` in `2026-06-01`. Driven by DOSM rounding earlier monthly counts to the nearest 100.
3. **`wages_state` State Sum & Sex Sum Reconciliation:**
   - `MAX |Malaysia recipients - SUM(16 states)| = 0.2` thousand (`both`).
   - `MAX |recipients(both) - (recipients(male) + recipients(female))| = 0.9` thousand.
   - Both are within expected 1-decimal published survey rounding tolerances.
4. **Distribution Validity (`wages_state`):**
   - `0` rows where `wages_mean < wages_median` (all 816 rows satisfy `mean >= median`, consistent with right-skewed earnings distributions).
   - `0` negative or zero values across all numeric columns in all 3 datasets.

### E. Structural & Methodological Risks Flagged for Modelling
1. **Mixed Aggregation Grain (`Malaysia` inside `state` column; `both` inside `sex` column):** Risk of 2× or 6× double-counting if naively summed in Excel PivotTables, SQL, or Power BI. **Mitigation:** Added explicit `is_national` flag and conformed `dim_state` table; enforce explicit filtering (`is_national = 0` for state charts, `sex = 'both'` or explicit `male`/`female` filter).
2. **2010 vs. 2020 Census Benchmark Break (`lfs_month`, Jan 2025):**
   - `2024-12-01`: `lf = 17,168.4k`, `lf_employed = 16,629.9k`, `u_rate = 3.1%`, `p_rate = 70.6%`
   - `2025-01-01`: `lf = 17,093.4k` (`-75.0k` MoM), `lf_employed = 16,561.2k` (`-68.7k` MoM), `u_rate = 3.1%` (`0.0 pp`), `p_rate = 70.6%` (`0.0 pp`).
   - **Mitigation:** Added `census_benchmark` attribute (`2010 Census` vs. `2020 Census`) in `fact_lfs_monthly` and `dim_date`, and annotated dashboard visuals and SQL comments.
3. **Cross-Dataset Population Divergence (Putrajaya Case Study):**
   - In `formal_wages_state` (Jun 2026, EPF/SOCSO formal citizens by employer location), W.P. Putrajaya median is **RM 2,700** (32,787 employees).
   - In `wages_state` (2025 SWS, public + private paid employees by residence), W.P. Putrajaya median is **RM 4,828** (39.0k recipients, #1 in Malaysia).
   - **Mitigation:** Never merge `formal_wages_state` and `wages_state` into a single wage series; display on separate pages/visuals with clear subtitles defining population scope.

