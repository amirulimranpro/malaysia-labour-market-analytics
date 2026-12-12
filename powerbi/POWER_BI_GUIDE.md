# Power BI Guide — Project 01 (`malaysia-labour-market-analytics`)

**Format:** Power BI Project (`powerbi/malaysia_labour_market.pbip`) using **TMDL** (`SemanticModel`) + **PBIR** (`Report`).  
**Cost:** Built in free local **Power BI Desktop**.

---

## 1. How Data Connections Work (`DataFolderPath` Parameter)
All 5 CSV tables load from `data/processed/` via a single Power Query parameter named **`DataFolderPath`** defined in `SemanticModel/definition/expressions.tmdl`.
- If you clone this repository into another folder on your PC:
  1. Open `powerbi/malaysia_labour_market.pbip`.
  2. Click **Home → Transform data → Edit parameters**.
  3. Paste the full path to your local `data/processed` folder (no trailing backslash).
  4. Click **OK** and **Apply changes / Refresh**.

## 2. Star Schema & Relationships
- **`dim_date`** (`date_key`, `year`, `quarter`, `year_month`, `census_benchmark`) filters all 3 fact tables (`1:*`, single direction):
  - `fact_lfs_monthly[date]`
  - `fact_formal_wages_monthly[date]`
  - `fact_annual_wages_state_sex[date]`
- **`dim_state`** (`state_code`, `state_name`, `macro_region`, `sub_region`, `is_national`) filters both state wage tables (`1:*`, single direction):
  - `fact_formal_wages_monthly[state_code]`
  - `fact_annual_wages_state_sex[state_code]`
- **Why this design?** Monthly (`lfs_month`, `formal_wages_state`) and annual (`wages_state`) facts have different grains and populations, so they never join directly to each other.

## 3. Key DAX Measures & Guardrails (`_Measures` Table)
- **Snapshot Stock Rule:** `Employed Persons (Thousands)` and `Formal Employees (Latest Snapshot)` read `MAX(date)` instead of `SUM()` across months.
- **Median Guardrail:** `State Formal Median Wage (RM)` checks `HASONEVALUE(dim_state[state_name]) && SELECTEDVALUE(dim_state[is_national]) = 0` so multi-state totals return blank instead of an invalid average of medians.
- **Units:** `Unemployment Rate YoY (pp)` uses subtraction (`CurrRate - PrevRate`) to show percentage points (`pp`), while `State Formal Wage YoY (%)` uses `DIVIDE(CurrWage - PrevWage, PrevWage)` for relative percentage growth.

Full list of all 27 measures: [`../docs/dax_measures.md`](../docs/dax_measures.md).
