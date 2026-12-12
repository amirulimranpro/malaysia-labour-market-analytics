# Data Sources & Provenance — Project 01

**Project:** Malaysia Labour Market & Salary Analysis (`malaysia-labour-market-analytics`)  
**Retrieval Date:** 2026-12-12 (UTC)  
**Data Provider:** Department of Statistics Malaysia (DOSM) via Malaysia Open Data Portal (`data.gov.my` / OpenDOSM)  
**Licence:** Creative Commons Attribution 4.0 International (**CC BY 4.0**)  

---

## Mandatory Official Datasets

### 1. Monthly Principal Labour Force Statistics (`lfs_month.csv`)
| Field | Details |
|---|---|
| **Dataset Name** | Monthly Principal Labour Force Statistics |
| **Catalogue URL** | https://data.gov.my/data-catalogue/lfs_month |
| **Direct CSV URL** | https://storage.dosm.gov.my/labour/lfs_month.csv |
| **Raw File Path** | `data/raw/lfs_month.csv` (10,976 bytes, SHA-256: `bc19a299fc61...`) |
| **Provider & Licence** | Department of Statistics Malaysia (DOSM) — CC BY 4.0 |
| **Coverage** | January 2010 (`2010-01-01`) to October 2026 (`2026-10-01`) — 202 consecutive months |
| **Grain** | 1 row per calendar month (National level — Malaysia only) |
| **Row / Column Count** | 202 rows × 8 columns |
| **Units** | Headcount columns (`lf`, `lf_employed`, `lf_unemployed`, `lf_outside`) in **thousands (`'000`)**; rate columns (`p_rate`, `ep_ratio`, `u_rate`) in **percent (`%`)** rounded to 1 decimal place |
| **Source Methodology** | Monthly Labour Force Survey (LFS), household-based survey covering working-age population (15–64 years) |
| **Known Limitations** | **Census Benchmark Structural Break:** Observations prior to January 2025 use **2010 Census** population benchmarks; observations from January 2025 onward use **2020 Census** benchmarks, producing a `-75.0k` one-month step-down in labour force headcount between Dec 2024 and Jan 2025 (while `u_rate` and `p_rate` remained unchanged at `3.1%` and `70.6%`). Monthly figures are point-in-time stock estimates and must not be summed across months. Subject to DOSM periodic benchmark revisions. |

### 2. Monthly Formal Sector Wages by State (`formal_wages_state.csv`)
| Field | Details |
|---|---|
| **Dataset Name** | Monthly Formal Sector Wages by State |
| **Catalogue URL** | https://data.gov.my/data-catalogue/formal_wages_state |
| **Direct CSV URL** | https://storage.dosm.gov.my/labour/formal_wages_state.csv |
| **Raw File Path** | `data/raw/formal_wages_state.csv` (30,004 bytes, SHA-256: `f6159ee5980d...`) |
| **Provider & Licence** | Department of Statistics Malaysia (DOSM) — CC BY 4.0 |
| **Coverage** | January 2022 (`2022-01-01`) to June 2026 (`2026-06-01`) — 54 consecutive months |
| **Grain** | 1 row per `(state, date)` across 17 geographic entities (`Malaysia` national aggregate + 16 states & federal territories) |
| **Row / Column Count** | 918 rows × 4 columns (`54 months × 17 entities`) |
| **Units** | `employees` in **exact headcount (persons)** (note: NOT thousands); `wages_median` in **RM (Malaysian Ringgit, integer)** |
| **Source Methodology** | Administrative data linkage (EPF/KWSP, SOCSO/PERKESO, and DOSM registers), covering **Malaysian citizen formal-sector employees** only. State reflects **employer location** (not employee residence). Wages recorded on accrual basis (basic pay, bonuses, commissions, regular allowances; excludes overtime, service charges, gratuities, termination/travel benefits). Multi-job holders counted once with aggregated wages. |
| **Known Limitations** | Excludes non-citizens, informal sector workers, self-employed/gig workers, and pensionable civil servants outside EPF/SOCSO administrative coverage (notably visible in W.P. Putrajaya). Includes both `Malaysia` and 16 states in the same column — national row must be isolated via `is_national` flag. Median wages cannot be averaged or summed across states. Early period counts were rounded to nearest 100, creating up to ±300 variance between `Malaysia` and sum of 16 states. Quarterly publication lag (data through June 2026 as of December 2026). |

### 3. Annual Salaries & Wages by State & Sex (`wages_state.csv`)
| Field | Details |
|---|---|
| **Dataset Name** | Annual Salaries & Wages by State & Sex |
| **Catalogue URL** | https://data.gov.my/data-catalogue/wages_state |
| **Direct CSV URL** | https://storage.dosm.gov.my/labour/wages_state.csv |
| **Raw File Path** | `data/raw/wages_state.csv` (34,565 bytes, SHA-256: `5cbb63c087f0...`) |
| **Provider & Licence** | Department of Statistics Malaysia (DOSM) — CC BY 4.0 |
| **Coverage** | Annual, 2010 (`2010-01-01`) to 2025 (`2025-01-01`) — 16 annual observations |
| **Grain** | 1 row per `(state, date, sex)` across 17 geographic entities and 3 sex categories (`both`, `male`, `female`) |
| **Row / Column Count** | 816 rows × 6 columns (`16 years × 17 entities × 3 sex categories`) |
| **Units** | `recipients` in **thousands (`'000`)**; `wages_median` and `wages_mean` in **RM (Malaysian Ringgit, nominal integer)** |
| **Source Methodology** | Annual Salaries & Wages Survey (SWS), household-based survey aligned with LFS, covering **paid employees aged 15–64 in both public and private sectors** by **place of residence**. Wage definition covers monthly cash/near-cash remuneration from principal job (basic pay, COLA, regular allowances, overtime; excludes bonuses, gratuities, employer social security). |
| **Known Limitations** | Nominal Ringgit values (not CPI inflation-adjusted). Excludes employers, self-employed, unpaid family workers, domestic workers, and casual workers. Contains both `Malaysia` and 16 states AND both `both` and `male`/`female` in the same table — requires explicit filtering to avoid double- or triple-counting. Directly comparing `wages_state` and `formal_wages_state` requires caution due to differing target populations (public+private residence-based survey vs. formal citizen EPF/SOCSO employer-based register) and differing wage definitions (overtime vs. bonuses). |

---

## Attribution Statement

> Data sourced from the **Department of Statistics Malaysia (DOSM)** via the official Malaysia Open Data Portal ([data.gov.my](https://data.gov.my)) and OpenDOSM, licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/). Full raw download checksums and timestamps are preserved in `data/raw/download_manifest.json`.

