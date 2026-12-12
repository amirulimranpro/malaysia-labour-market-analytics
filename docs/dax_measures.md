# DAX Measures Specification — Malaysia Labour Market & Salary Analysis

**Semantic Model:** Conformed Star Schema (`dim_date` 1:* to all 3 fact tables; `dim_state` 1:* to `fact_formal_wages_monthly` and `fact_annual_wages_state_sex`).  
**Measure Table:** `_Measures` (`27` measures organized across 3 Display Folders — 100% synced with `powerbi/.../tables/_Measures.tmdl`).

---

## Folder 1: `01. Labour Force (LFS)` (7 Measures)

| Measure | DAX Expression | Format | Verified Value (Oct 2026) |
|---|---|---|---|
| `Unemployment Rate (%)` | `VAR LatestDate = MAX(fact_lfs_monthly[date]) RETURN IF(NOT ISBLANK(LatestDate), CALCULATE(MAX(fact_lfs_monthly[u_rate]), fact_lfs_monthly[date] = LatestDate) / 100)` | `0.0%` | `3.0%` |
| `Unemployment Rate YoY (pp)` | `VAR LatestDate = MAX(fact_lfs_monthly[date]) VAR PrevYearDate = IF(NOT ISBLANK(LatestDate), EDATE(LatestDate, -12)) VAR CurrRate = CALCULATE(MAX(fact_lfs_monthly[u_rate]), fact_lfs_monthly[date] = LatestDate) VAR PrevRate = CALCULATE(MAX(fact_lfs_monthly[u_rate]), REMOVEFILTERS(dim_date), fact_lfs_monthly[date] = PrevYearDate) RETURN IF(NOT ISBLANK(CurrRate) && NOT ISBLANK(PrevRate), CurrRate - PrevRate)` | `+0.00" pp";-0.00" pp";0.00" pp"` | `0.00 pp` |
| `Employed Persons (Thousands)` | `VAR LatestDate = MAX(fact_lfs_monthly[date]) RETURN IF(NOT ISBLANK(LatestDate), CALCULATE(MAX(fact_lfs_monthly[lf_employed]), fact_lfs_monthly[date] = LatestDate))` | `#,##0.0` | `16,890.1` |
| `Employed Persons YoY (%)` | `VAR LatestDate = MAX(fact_lfs_monthly[date]) VAR PrevYearDate = IF(NOT ISBLANK(LatestDate), EDATE(LatestDate, -12)) VAR CurrEmp = CALCULATE(MAX(fact_lfs_monthly[lf_employed]), fact_lfs_monthly[date] = LatestDate) VAR PrevEmp = CALCULATE(MAX(fact_lfs_monthly[lf_employed]), REMOVEFILTERS(dim_date), fact_lfs_monthly[date] = PrevYearDate) RETURN DIVIDE(CurrEmp - PrevEmp, PrevEmp)` | `+0.00%;-0.00%;0.00%` | `+1.04%` |
| `Labour Force (Thousands)` | `VAR LatestDate = MAX(fact_lfs_monthly[date]) RETURN IF(NOT ISBLANK(LatestDate), CALCULATE(MAX(fact_lfs_monthly[lf]), fact_lfs_monthly[date] = LatestDate))` | `#,##0.0` | `17,406.8` |
| `Unemployed Persons (Thousands)` | `VAR LatestDate = MAX(fact_lfs_monthly[date]) RETURN IF(NOT ISBLANK(LatestDate), CALCULATE(MAX(fact_lfs_monthly[lf_unemployed]), fact_lfs_monthly[date] = LatestDate))` | `#,##0.0` | `516.7` |
| `Participation Rate (%)` | `VAR LatestDate = MAX(fact_lfs_monthly[date]) RETURN IF(NOT ISBLANK(LatestDate), CALCULATE(MAX(fact_lfs_monthly[p_rate]), fact_lfs_monthly[date] = LatestDate) / 100)` | `0.0%` | `71.0%` |

---

## Folder 2: `02. Formal Sector Wages (Monthly)` (9 Measures)

| Measure | DAX Expression Summary | Format | Verified Value (Jun 2026) |
|---|---|---|---|
| `National Formal Median Wage (RM)` | `CALCULATE(MAX(fact_formal_wages_monthly[wages_median]), REMOVEFILTERS(dim_state), dim_state[is_national] = 1, fact_formal_wages_monthly[date] = LatestDate)` | `"RM "#,##0` | `RM 3,000` |
| `National Formal Wage YoY (%)` | `DIVIDE(CurrWage - PrevWage, PrevWage)` using `EDATE(LatestDate, -12)` for `is_national = 1` | `+0.00%;-0.00%;0.00%` | `+4.75%` |
| `State Formal Median Wage (RM)` | `IF(HASONEVALUE(dim_state[state_name]) && SELECTEDVALUE(dim_state[is_national]) = 0 && NOT ISBLANK(LatestDate), CALCULATE(MAX(fact_formal_wages_monthly[wages_median]), fact_formal_wages_monthly[date] = LatestDate))` | `"RM "#,##0` | KL `RM 4,245`, SGR `RM 3,245` |
| `State Formal Wage YoY (%)` | `DIVIDE(CurrWage - PrevWage, PrevWage)` guarded by `HASONEVALUE(dim_state[state_name]) && SELECTEDVALUE(dim_state[is_national]) = 0` | `+0.00%;-0.00%;0.00%` | Putrajaya `+5.30%`, Johor `+4.88%` |
| `State Premium vs National (RM)` | `IF(NOT ISBLANK(StateMed) && NOT ISBLANK(NatMed), StateMed - NatMed)` | `+"RM "#,##0;-"RM "#,##0;"RM "0` | KL `+RM 1,245`, SGR `+RM 245` |
| `State Premium vs National (%)` | `DIVIDE([State Premium vs National (RM)], [National Formal Median Wage (RM)])` | `+0.0%;-0.0%;0.0%` | KL `+41.5%`, SGR `+8.2%` |
| `Formal Employees (Latest Snapshot)` | Uses `ISINSCOPE(dim_state[state_name])` for `is_national = 0` rows, otherwise `is_national = 1` snapshot at `MAX(date)` | `#,##0` | `7,196,639` |
| `KL Formal Median Wage (RM)` | `CALCULATE(MAX(fact_formal_wages_monthly[wages_median]), REMOVEFILTERS(dim_state), dim_state[state_code] = "KUL", fact_formal_wages_monthly[date] = LatestDate)` | `"RM "#,##0` | `RM 4,245` |
| `Selangor Formal Median Wage (RM)` | `CALCULATE(MAX(fact_formal_wages_monthly[wages_median]), REMOVEFILTERS(dim_state), dim_state[state_code] = "SGR", fact_formal_wages_monthly[date] = LatestDate)` | `"RM "#,##0` | `RM 3,245` |

---

## Folder 3: `03. Annual Historical & Sex Wages (SWS)` (11 Measures)

| Measure | DAX Expression Summary | Format | Verified Value (2025) |
|---|---|---|---|
| `Annual Median Wage - Both (RM)` | `TargetState = IF(HASONEVALUE(dim_state[state_name]), SELECTEDVALUE(dim_state[state_name]), "Malaysia")`; filters `sex = "both"` at `MAX(date)` | `"RM "#,##0` | `RM 2,940` |
| `Annual Mean Wage - Both (RM)` | Same pattern for `wages_mean` and `sex = "both"` | `"RM "#,##0` | `RM 3,803` |
| `Mean-to-Median Skewness Ratio` | `DIVIDE([Annual Mean Wage - Both (RM)], [Annual Median Wage - Both (RM)])` | `0.00"x"` | `1.29x` |
| `Male Median Wage (RM)` | Same pattern for `wages_median` and `sex = "male"` | `"RM "#,##0` | `RM 3,014` |
| `Female Median Wage (RM)` | Same pattern for `wages_median` and `sex = "female"` | `"RM "#,##0` | `RM 2,788` |
| `Gender Median Gap (M - F, RM)` | `IF(NOT ISBLANK(M) && NOT ISBLANK(F), M - F)` | `+"RM "#,##0;-"RM "#,##0;"RM "0` | `+RM 226` |
| `Female-to-Male Median Ratio (%)` | `DIVIDE([Female Median Wage (RM)], [Male Median Wage (RM)])` | `0.0%` | `92.5%` |
| `State Annual Median (RM)` | `IF(HASONEVALUE(dim_state[state_name]) && SELECTEDVALUE(dim_state[is_national]) = 0, [Annual Median Wage - Both (RM)])` | `"RM "#,##0` | Putrajaya `RM 4,828` |
| `State Annual Male Median (RM)` | `IF(HASONEVALUE(dim_state[state_name]) && SELECTEDVALUE(dim_state[is_national]) = 0, [Male Median Wage (RM)])` | `"RM "#,##0` | Putrajaya `RM 4,826` |
| `State Annual Female Median (RM)` | `IF(HASONEVALUE(dim_state[state_name]) && SELECTEDVALUE(dim_state[is_national]) = 0, [Female Median Wage (RM)])` | `"RM "#,##0` | Putrajaya `RM 4,932` |
| `State Female-to-Male Ratio (%)` | `DIVIDE([State Annual Female Median (RM)], [State Annual Male Median (RM)])` | `0.0%` | Kelantan `109.0%` |
