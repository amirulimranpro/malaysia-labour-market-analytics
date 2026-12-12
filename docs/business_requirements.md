# Business Requirements Document — Malaysia Labour Market & Salary Analysis

**Project:** `malaysia-labour-market-analytics` (Portfolio Project 01)  
**Version:** 1.0  
**Date:** 2026-12-12  

---

## 1. Project Background
Organizations operating or expanding in Malaysia need accurate labour market data to guide hiring budgets, compensation benchmarking, regional site selection, and workforce planning. Public salary aggregators often rely on small, self-reported samples with high selection bias. Official datasets published by the Department of Statistics Malaysia (DOSM) on `data.gov.my` offer rigorous national and state-level statistics across employment, formal-sector wages, and historical earnings—but span three separate tables with different grains, units, populations, and methodological caveats.

## 2. Business Problem
A workforce planning and business strategy team needs a unified, analytically sound reporting solution to answer core questions on Malaysian employment resilience, regional salary competitiveness (especially Kuala Lumpur and Selangor vs. national benchmarks), year-over-year wage inflation, and long-term demographic wage trends—without falling into common aggregation pitfalls (double-counting national totals, averaging medians, or ignoring census benchmark breaks).

## 3. Stakeholders
- **Head of Workforce Planning & HR Compensation:** Uses regional median wage benchmarks and YoY wage growth to calibrate salary bands and campus/lateral hiring offers.
- **Business Strategy & Expansion Lead:** Evaluates state-level talent pool size (formal employees) vs. labour cost differentials (e.g., Klang Valley vs. Pulau Pinang, Johor, Sarawak).
- **Executive Leadership / General Management:** Monitors macroeconomic labour market tightness (unemployment rate, labour force participation rate) for headcount and expansion timing.

## 4. Analytical Objectives
1. Track Malaysia's monthly labour market trajectory (2010–2026), highlighting COVID-19 shock recovery and the 2025 Census re-benchmarking.
2. Benchmark state-level formal-sector median wages and formal employee concentrations across all 16 states & federal territories against the official national benchmark (`Malaysia`).
3. Measure annual historical nominal wage progression (2010–2025), right-skewness (`mean` vs. `median`), and male vs. female wage differentials across states.
4. Deliver an audited end-to-end analytical pipeline spanning Python, Excel, MySQL 8, and Power BI Desktop (Free) with full reconciliation across tools.

## 5. Business Questions
1. How has Malaysia's unemployment rate changed over time?
2. How has employment grown?
3. Which states report the highest median formal-sector wages?
4. Which states experience the strongest year-over-year wage growth?
5. How do Selangor and Kuala Lumpur compare with national benchmarks?
6. How have median and mean wages changed historically?
7. What wage differences are observable across sex categories?
8. What are the limitations of the available data?

## 6. KPI Definitions & Calculation Rules

| KPI | Dataset | Formula / Rule | Unit / Format |
|---|---|---|---|
| **Latest Unemployment Rate** | `fact_lfs_monthly` | `u_rate` at `MAX(date)` (`2026-10-01`: `3.0%`) | `%` (1 decimal) |
| **Unemployment Rate YoY Change** | `fact_lfs_monthly` | `u_rate(t) - u_rate(t - 12 months)` | **Percentage points (`pp`)** |
| **Latest Employment Level** | `fact_lfs_monthly` | `lf_employed` at `MAX(date)` (`16,890.1k`) — never summed across months | Thousands (`'000`) |
| **Employment YoY Growth** | `fact_lfs_monthly` | `(lf_employed(t) / lf_employed(t - 12m) - 1) × 100` (flagged for 2025 census break) | `%` (2 decimals) |
| **Labour Force Participation Rate** | `fact_lfs_monthly` | `p_rate` at selected/latest month (`71.0%` in Oct 2026) | `%` (1 decimal) |
| **National Formal Median Wage** | `fact_formal_wages_monthly` | `wages_median` WHERE `state = 'Malaysia'` at selected/latest month (`RM 3,000` in Jun 2026) | `RM` (integer) |
| **State Formal Median Wage** | `fact_formal_wages_monthly` | `wages_median` for single selected state & single month (never averaged across states) | `RM` (integer) |
| **Formal Wage YoY Growth** | `fact_formal_wages_monthly` | `(wages_median(t) / wages_median(t - 12m) - 1) × 100` | `%` (2 decimals) |
| **State Premium vs. National** | `fact_formal_wages_monthly` | `State Median - National Median` (RM) and `(State / National - 1) × 100` (%) | `RM` & `%` |
| **Historical Median / Mean Wage** | `fact_annual_wages_state_sex` | `wages_median`, `wages_mean` filtered to explicit `state` and `sex` (`both`, `male`, or `female`) | `RM` (integer) |
| **Wage Skewness Ratio** | `fact_annual_wages_state_sex` | `wages_mean / wages_median` | Ratio (2 decimals) |
| **Gender Wage Gap (Nominal)** | `fact_annual_wages_state_sex` | `Male Wage - Female Wage` (RM) and `Female / Male × 100` (%) for same `(state, year)` | `RM` & `%` |

## 7. Scope
- **In Scope:** Official DOSM data from `lfs_month`, `formal_wages_state`, and `wages_state`; Python ingestion and validation; Excel data quality workbook; MySQL 8 relational schema and analytical queries; Power BI Desktop 3-page interactive report (`Executive Labour Market Overview`, `Regional Wage Analysis`, `Historical and Demographic Analysis`); technical documentation.
- **Out of Scope:** Predictive forecasting / machine learning models, CPI inflation deflation (dataset `wages_state` is nominal RM), paid Power BI Pro / Fabric cloud deployment, and sub-state / industry / occupation breakdowns not present in the three mandatory CSVs.

## 8. Assumptions
- DOSM published figures represent authoritative official statistics; small rounding variances (≤ 0.1k in LFS, ≤ ±300 persons in formal wages, ≤ 0.9k in SWS) are accepted as source rounding rather than altered.
- All currency values are nominal Malaysian Ringgit (MYR / RM) unless otherwise specified.
- Annual `wages_state` records stamped `YYYY-01-01` represent full-year annual survey estimates for calendar year `YYYY`.

## 9. Limitations
1. **Census Benchmark Break (Jan 2025):** `lfs_month` switches from 2010 Census to 2020 Census population benchmarks in January 2025, creating a non-economic `-75.0k` shift in labour force headcount.
2. **Non-Comparable Populations Across Wage Datasets:** `formal_wages_state` covers Malaysian citizen EPF/SOCSO formal employees by **employer location** (excluding non-citizens, informal workers, and pensionable civil service); `wages_state` covers all paid employees aged 15–64 in both public & private sectors by **residence**.
3. **Nominal Wages Only:** Neither wage dataset adjusts for regional cost-of-living or CPI inflation.
4. **No Industry or Occupation Granularity:** State wage differences reflect industry mix (e.g., finance/tech headquarters in KL, manufacturing in Pulau Pinang/Selangor, federal administration in Putrajaya) that cannot be decomposed within these three datasets alone.
5. **Publication Lag:** `lfs_month` extends through Oct 2026, `formal_wages_state` through Jun 2026, and `wages_state` through 2025.

## 10. Acceptance Criteria
- [ ] All three official datasets preserved unmodified in `data/raw/` with documented provenance and SHA-256 checksums.
- [ ] Zero fabricated data quality errors; every cleaning/enrichment decision logged in `cleaning_log.md`.
- [ ] Conformed Star Schema (`dim_date`, `dim_state`, and 3 fact tables) cleanly separates national totals (`is_national = 1`) from states (`is_national = 0`) and avoids direct monthly-to-annual joins.
- [ ] Excel workbook, Python validation script, MySQL 8 SQL scripts, and Power BI DAX measures reconcile to the exact decimal/Ringgit on verified KPIs.
- [ ] Every check in `validation_report.md` is truthfully labelled `PASS`, `FAIL`, or `NOT TESTED`.

