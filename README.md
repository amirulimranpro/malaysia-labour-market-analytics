# Malaysia Labour Market & Salary Analysis

## 1. Project Overview
This project analyses Malaysia's monthly employment trends, state-level formal-sector median wages, and historical salary progression using official open data from the **Department of Statistics Malaysia (DOSM)**. Because government labour series span different survey periods, units (`'000` vs. exact persons), and geographic totals, the analysis models each dataset cleanly through conformed date and state dimensions without mixing incompatible scopes.

### Executive Overview Dashboard
![Executive Labour Market Overview](screenshots/powerbi/page1_executive_overview.jpg)

*(Additional pages: [Regional Wage Analysis](screenshots/powerbi/page2_regional_wages.jpg) • [Historical & Demographic Analysis](screenshots/powerbi/page3_historical_demographic.jpg))*

---

## 2. Dataset
Three official DOSM CSV datasets downloaded from `data.gov.my` (`data/raw/`, preserved unmodified with SHA-256 checksums in [`data/raw/download_manifest.json`](data/raw/download_manifest.json)):

| Dataset | Coverage | Grain | Rows | Units & Key Scope Notes |
|---|---|---|---|---|
| `lfs_month.csv` | Jan 2010 – Oct 2026 | Month (National) | `202` | Headcounts in `'000` persons; rates in `%` |
| `formal_wages_state.csv` | Jan 2022 – Jun 2026 | `(state, date)` | `918` | Malaysian citizens in EPF/SOCSO formal jobs by employer location; `employees` in exact persons; `wages_median` in nominal RM |
| `wages_state.csv` | 2010 – 2025 (Annual) | `(state, date, sex)` | `816` | Public and private paid employees aged 15–64 by residence; `recipients` in `'000`; nominal RM |

Source metadata and column definitions: [`data/DATA_SOURCES.md`](data/DATA_SOURCES.md) and [`docs/data_dictionary.md`](docs/data_dictionary.md).

---

## 3. Tools Used
- **MySQL 8:** Relational Star Schema (`PK`/`FK`/`CHECK` constraints), portable CSV loading (`sql/02_load_data.sql`), validation checks, joins, CTEs, and window functions (`LAG`, `RANK`, `DENSE_RANK`).
- **Microsoft Excel:** Multi-sheet data quality and cleaning workbook ([`excel/malaysia_labour_market_cleaning_and_qa.xlsx`](excel/malaysia_labour_market_cleaning_and_qa.xlsx)) using `SUMIFS`, `INDEX/MATCH`, `VLOOKUP`, `IFERROR`, and `COUNTBLANK`.
- **Power BI Desktop:** Star Schema model (`PBIP`/`TMDL`), `DataFolderPath` parameter, 27 guarded DAX measures ([`docs/dax_measures.md`](docs/dax_measures.md)), and 3-page report (`PBIR`).
- **Python (Pandas — supporting):** Download, schema inspection, data quality checks, and clean CSV export.

---

## 4. Analysis and Dashboard
1. **Excel Data Preparation:** Profiled raw CSVs for missing values, duplicates, and rounding variances, separating `is_national = 1` (`Malaysia`) from the 16 states and territories in [`excel/malaysia_labour_market_cleaning_and_qa.xlsx`](excel/malaysia_labour_market_cleaning_and_qa.xlsx) ([cleaning log](docs/cleaning_log.md) • [formula validation checks](screenshots/excel/01_data_quality_checks.jpg)).

![Excel PivotTable — Formal Median Wages by State (June 2026)](screenshots/excel/02_pivottable_formal_wages.jpg)
2. **Power BI Modelling & Report Pages:** Linked all three fact tables solely through conformed `dim_date` (`202` months) and `dim_state` (`17` rows), guarding median measures with `HASONEVALUE` and stock employment measures with `MAX(date)` ([`powerbi/POWER_BI_GUIDE.md`](powerbi/POWER_BI_GUIDE.md)). Completed pages in `screenshots/powerbi/`:
   - [Page 1 — Executive Overview](screenshots/powerbi/page1_executive_overview.jpg)
   - [Page 2 — Regional Wage Analysis](screenshots/powerbi/page2_regional_wages.jpg)
   - [Page 3 — Historical & Demographic Analysis](screenshots/powerbi/page3_historical_demographic.jpg)
3. **SQL Data Analysis:** Loaded five Star Schema tables into MySQL ([`01_create_schema_and_tables.sql`](sql/01_create_schema_and_tables.sql), [`02_load_data.sql`](sql/02_load_data.sql)), verified row counts and the Jan 2025 census break ([`03_data_validation_checks.sql`](sql/03_data_validation_checks.sql)), and answered all 8 business questions in [`04_exploratory_analysis.sql`](sql/04_exploratory_analysis.sql) and [`05_business_analysis_queries.sql`](sql/05_business_analysis_queries.sql).

Example query from [`sql/05_business_analysis_queries.sql`](sql/05_business_analysis_queries.sql) ranking states by YoY formal-sector median wage growth using `LAG(..., 12)` and `DENSE_RANK()`:

```sql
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
```

---

## 5. Key Findings
1. **Unemployment & Employment Trends:** Malaysia's unemployment rate peaked at `5.3%` (`826.1k` unemployed) in May 2020 and declined to **`3.0%`** (`516.7k` unemployed; `0.00 pp` YoY) in October 2026 alongside a **`71.0%`** participation rate (approximately **`16.89 million`** employed, `16,890.1k`).
2. **Regional Formal Wages (June 2026):** Against the national formal median of **`RM 3,000`** (`7,196,639` citizen employees), **W.P. Kuala Lumpur (`RM 4,245`, `41.5%` above national median)** and **Selangor (`RM 3,245`, `8.2%` above national median)** led Malaysia and accounted for **`48.7%`** (`3.50M`) of formal citizen employment. **Kelantan (`RM 1,827`)** and **Perlis (`RM 1,864`)** recorded the lowest medians.
3. **YoY Formal Wage Growth (June 2025 – June 2026):** **W.P. Putrajaya (`+5.30%` YoY to `RM 2,700`)**, **Johor (`+4.88%` YoY to `RM 2,727`)**, and **W.P. Kuala Lumpur (`+4.45%` YoY)** posted the strongest annual median growth.
4. **Historical Salary Skewness & Sex Differences (2010–2025):** Annual Salaries & Wages Survey (SWS) medians rose `+96.0%` from `RM 1,500` to **`RM 2,940`**, while mean wages rose `+96.44%` from `RM 1,936` to **`RM 3,803`** (`1.29x` mean-to-median ratio). In 2025, national female median pay (`RM 2,788`) was `92.5%` of male median pay (`RM 3,014`), while five states/territories—including **Kelantan (`109.0%`)** and **W.P. Putrajaya (`102.2%`)**—showed higher female medians.
5. **Structural Data Notes:** Between Dec 2024 and Jan 2025 (when DOSM updated its population benchmark from the 2010 Census to the 2020 Census), total labour force headcount shifted by `-75.0k` while the unemployment rate remained at `3.1%`. Putrajaya ranks `#1` in annual SWS (`RM 4,828`, covering federal civil servants by residence) yet `#5` in monthly formal wages (`RM 2,700`, excluding pensionable civil servants and measured by employer location).

---

## 6. Recommendations
*These recommendations are analytical proposals for workforce planning scenarios based on DOSM data, not implemented corporate initiatives.*

1. **Tier Compensation Bands by State:** Budget Kuala Lumpur hires around `RM 4,245` (`+41.5%` vs. the national formal median) and Selangor around `RM 3,245` (`+8.2%`), while evaluating Pulau Pinang (`RM 3,000`) or Johor (`RM 2,727`, noting `+4.88%` YoY wage growth) for regional expansion.
2. **Use Median Over Mean for Entry-Level Salary Ranges:** Because top earners pull national mean pay (`RM 3,803`) `29%` above median pay (`RM 2,940`), medians provide a more realistic baseline for junior and mid-level benchmarking.
3. **Separate Workforce Indicators by Dataset Scope:** Use monthly formal wages (`formal_wages_state`) for timely private formal pay tracking, annual SWS (`wages_state`) for public-plus-private demographic comparisons, and annotate Jan 2025 census benchmark shifts when plotting multi-year LFS headcount.

---

## 7. How to Run
1. **Python (Optional data refresh):**
   ```bash
   pip install -r python/requirements.txt
   python python/01_download_datasets.py
   python python/02_inspect_and_profile.py
   python python/03_clean_validate_and_export.py
   ```
2. **Excel:** Open [`excel/malaysia_labour_market_cleaning_and_qa.xlsx`](excel/malaysia_labour_market_cleaning_and_qa.xlsx) and press **`Ctrl + Alt + F9`** in Microsoft Excel to evaluate all `DQ-01`–`DQ-09` formula checks.
3. **MySQL 8:** From the repository root directory, run:
   ```bash
   mysql --local-infile=1 -u root -p < sql/01_create_schema_and_tables.sql
   mysql --local-infile=1 -u root -p < sql/02_load_data.sql
   mysql -u root -p < sql/03_data_validation_checks.sql
   ```
   Then run `sql/04_exploratory_analysis.sql` and `sql/05_business_analysis_queries.sql`.
4. **Power BI Desktop:** Open `powerbi/malaysia_labour_market.pbip`. Before clicking **Refresh**, go to **Home → Transform data → Edit parameters**, set `DataFolderPath` to your local `data\processed` folder path, and click **OK → Apply changes**.

---

## 8. Repository Structure
```text
malaysia-labour-market-analytics/
├── data/
│   ├── raw/                  # Unmodified DOSM CSVs + SHA-256 download_manifest.json
│   ├── processed/            # Conformed dim_date, dim_state & 3 cleaned fact CSVs
│   └── DATA_SOURCES.md
├── docs/                     # Requirements, data dictionary, quality/cleaning logs, DAX & validation report
├── excel/                    # Formula-based QA & cleaning workbook
├── powerbi/                  # PBIP/TMDL/PBIR project, theme & POWER_BI_GUIDE.md
├── python/                   # Core Pandas scripts & requirements.txt
├── screenshots/
│   ├── excel/                # Excel formula validation & PivotTable screenshots
│   └── powerbi/              # Verified Power BI report screenshots (Pages 1-3)
├── sql/                      # MySQL 8 schema, relative load script, validation & analysis queries
└── README.md
```

---

## 9. Limitations and Attribution
- **Limitations:** Pre-2025 and 2025+ LFS figures reflect different census benchmarks (2010 vs. 2020 Census); `formal_wages_state` and `wages_state` cover non-identical populations and pay components; all wage series are nominal RM (not CPI inflation-adjusted) and exclude industry/occupation breakdowns.
- **Attribution:** Data sourced from the **Department of Statistics Malaysia (DOSM)** via [data.gov.my](https://data.gov.my) and OpenDOSM under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/).
