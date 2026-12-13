# Quality Assurance & Validation Report — Malaysia Labour Market & Salary Analysis

**Verification Statuses:** **`PASS`** | **`FAIL`** | **`NOT TESTED`** (untested checks are never marked as passed).

---

| Check ID | Domain | Verification Check | Status | Evidence |
|---|---|---|---|---|
| **QA-01** | Data Acquisition | Official DOSM CSV download, CC BY 4.0 licence, SHA-256 checksums | **PASS** | Unmodified raw CSVs in `data/raw/` with `download_manifest.json` |
| **QA-02** | Data Profiling | Row counts, zero nulls, zero duplicates, unique keys (`date`, `(state,date)`, `(state,date,sex)`) | **PASS** | `lfs_month` (`202`), `formal_wages_state` (`918`), `wages_state` (`816`) |
| **QA-03** | Temporal Continuity | Complete month/year sequences with zero gaps | **PASS** | `202/202` months (`2010-01`–`2026-10`), `54/54` months (`2022-01`–`2026-06`), `16/16` years (`2010`–`2025`) |
| **QA-04** | Conformed Dimensions | `dim_date` (`202`) & `dim_state` (`17`) 100% foreign-key coverage | **PASS** | `0` unmapped states, `0` invalid dates |
| **QA-05** | Analytical Rules | National (`is_national=1`) isolated from 16 states (`is_national=0`); no averaged medians; `pp` vs `%` | **PASS** | Enforced across Python, SQL, and Power BI DAX |
| **QA-06** | Domain Integrity | LFS identities, rounding tolerance (`<= 0.1k` / `<= 300` persons), `mean >= median` skewness | **PASS** | `0` skewness violations; Jan 2025 `-75.0k` census shift documented |
| **QA-07** | Excel Build | `.xlsx` OOXML structure & formula creation (10 sheets) | **PASS** | `excel/malaysia_labour_market_cleaning_and_qa.xlsx` validated |
| **QA-08** | Excel Runtime & PivotTable | Open workbook in Microsoft Excel, run `Ctrl+Alt+F9`, verify `DQ-01`–`DQ-09` show `PASS`, and build state wage PivotTable | **PASS** | Verified in Excel screenshots (`01_data_quality_checks.jpg`, `02_pivottable_formal_wages.jpg`): `DQ-01`–`DQ-09` `PASS` and `7,196,639` formal employees / `RM 4,245` KL median |
| **QA-09** | MySQL 8 Execution | Run `sql/01`–`05` from repo root against MySQL `8.4.9` | **PASS** | `dim_date=202`, `dim_state=17`, `lfs=202`, `fws=918`, `ws=816`, `0` duplicates |
| **QA-10** | Power BI Model & Report | TMDL schema (`6` tables, `5` relationships, `27` measures), `DataFolderPath` parameter, 3 PBIR pages | **PASS** | Model & visuals reconciled against MySQL; screenshots in `screenshots/powerbi/` |

---

## Methodological Caveats
1. **2025 Census Benchmark Transition (`lfs_month`):** Dec 2024 uses `2010 Census` benchmarks while Jan 2025 onward uses `2020 Census` benchmarks (`-75.0k` labour force shift while rates stayed flat at `3.1%`).
2. **Dataset Scope Divergence:** `formal_wages_state` (Malaysian citizens in EPF/SOCSO formal jobs by employer location) and `wages_state` (public and private paid employees aged 15–64 by residence) cannot be combined directly.
3. **Nominal Values:** Wage figures are nominal RM and not CPI-adjusted.
