# Verified Business Insights & Recommendations — Project 01

**Project:** Malaysia Labour Market & Salary Analysis (`malaysia-labour-market-analytics`)  
**Data Cutoff:** LFS through `2026-10-01` | Formal Sector Wages through `2026-06-01` | Annual SWS through `2025`  
**Verification Basis:** Reconciled across Python (`analytics_validation_results.json`), Excel QA formulas, MySQL 8.4, and Power BI Desktop.

---

## 1. Verified Key Findings (Mapped to All 8 Business Questions)

### BQ1 & BQ2 — National Labour Market Resilience & Structural Tightness
- **Full Post-COVID Recovery to Tight Labour Conditions:** Malaysia's unemployment rate spiked from `3.3%` pre-pandemic (`Dec 2019`) to a 16-year peak of **`5.3%`** (`826.1k` unemployed) in **May 2020**, before steadily declining to **`3.0%`** (`516.7k` unemployed) by **October 2026** (`0.00 pp` YoY change vs. Oct 2025; `-2.3 pp` below peak).
- **Record Labour Force Engagement:** Labour force participation rose from `64.1%` in Jan 2010 to **`71.0%`** in Oct 2026 (`17,406.8k` total labour force; `16,890.1k` employed, `+1.04%` YoY).
- **Critical Caveat — 2025 Census Benchmark Break:** Between Dec 2024 (`2010 Census`) and Jan 2025 (`2020 Census`), total labour force fell artificially by `-75.0k` (`17,168.4k` → `17,093.4k`) and employment by `-68.7k`, while `u_rate` (`3.1%`) and `p_rate` (`70.6%`) did not move (`0.00 pp`). Workforce planners must evaluate 2025 employment growth using rates or post-Jan-2025 baselines rather than raw 2024–2025 headcount differences.

### BQ3, BQ4 & BQ5 — Regional Formal-Sector Wages & Klang Valley Concentration
- **Sharp Regional Wage Hierarchy (Jun 2026):** Against Malaysia's official formal-sector median of **`RM 3,000`** (`+4.75%` YoY across `7,196,639` formal Malaysian citizen employees):
  - **Top 3:** **W.P. Kuala Lumpur (`RM 4,245`, `+41.5%` / `+RM 1,245` above national)**, **Selangor (`RM 3,245`, `+8.2%` / `+RM 245` above national)**, and **Pulau Pinang (`RM 3,000`, at national benchmark)**.
  - **Bottom 3:** **Kelantan (`RM 1,827`)**, **Perlis (`RM 1,864`)**, and **Sabah (`RM 2,045`)** — KL's formal median is **`2.32×`** Kelantan's.
- **Klang Valley Workforce Dominance:** Selangor (`2,033,500`) and W.P. Kuala Lumpur (`1,470,589`) together account for **`3,504,089`** formal citizen employees — **`48.7%`** of Malaysia's entire formal citizen workforce!
- **Fastest YoY Formal Wage Growth (Jun 2026 vs. Jun 2025):** **W.P. Putrajaya (`+5.30%`)**, **Johor (`+4.88%`, `RM 2,727`)**, **W.P. Kuala Lumpur (`+4.45%`)**, **Perak (`+4.09%`, `RM 2,264`)**, and **Melaka (`+3.93%`, `RM 2,645`)**. Johor's strong `+4.88%` YoY momentum alongside its large formal base (`776,158` employees, 3rd largest in Malaysia) reflects expanding cross-border economic activity and industrial investment.

### BQ6 — 15-Year Historical Wage Growth & Right-Skewness (`wages_state`, 2010–2025)
- **Near-Doubling of Nominal Monthly Pay:** National SWS median monthly wages grew **`+96.0%`** from `RM 1,500` (2010) to **`RM 2,940`** (2025, `4.59%` CAGR), while mean wages grew **`+96.44%`** from `RM 1,936` to **`RM 3,803`** (`4.60%` CAGR).
- **Persistent Right-Skewness:** Across all `816/816` state-year-sex observations, `wages_mean >= wages_median`. Nationally in 2025, mean (`RM 3,803`) exceeded median (`RM 2,940`) by **`RM 863`** (`1.29x` ratio), confirming that high earners pull averages up—making **median** the appropriate primary benchmark for entry-level and mid-level compensation planning.

### BQ7 — Observable Sex Wage Differentials (National vs. State Nuance)
- **National Gap (2025):** Male median (`RM 3,014`) exceeded female median (`RM 2,788`) by **`RM 226`** (female median = **`92.5%`** of male median; mean ratio = `92.7%`, `RM 3,635` vs `RM 3,921`). Noticeably, the national median gap widened relative to 2010 (`RM 1,500` male vs `RM 1,498` female).
- **Critical State-Level Inversion Discovery:** Urban private-sector hubs show the widest male median premiums — **Selangor (`78.1%`, `RM 3,024` F vs `RM 3,873` M)** and **W.P. Kuala Lumpur (`79.5%`, `RM 3,440` F vs `RM 4,325` M)**. Conversely, in five non-Klang-Valley / public-sector-heavy territories — **Kelantan (`109.0%`)**, **Pahang (`104.0%`)**, **Sabah (`103.2%`)**, **W.P. Putrajaya (`102.2%`)**, and **Sarawak (`102.2%`)** — **female median wages exceed male median wages**, likely reflecting a higher concentration of female paid employees in formal public-sector professions (education, healthcare, federal administration) versus male concentration in lower-paid manual/agricultural wage jobs.

### BQ8 — Data Limitations & The Putrajaya Methodological Case Study
- **Why Wage Datasets Cannot Be Merged Directly:** In 2025 SWS (`wages_state`, residence-based, includes public + private sector), **W.P. Putrajaya ranks #1 in Malaysia at `RM 4,828` median**. In Jun 2026 Formal Sector Wages (`formal_wages_state`, EPF/SOCSO administrative linkage by employer location), Putrajaya ranks **#5 at `RM 2,700`** with only `32,787` formal employees. Why? Pensionable federal civil servants residing in Putrajaya are captured in SWS but fall outside EPF/SOCSO private-sector registries. Similarly, KL shows `1.47M` formal employees (employer location — includes Selangor commuters) vs. `769.7k` SWS recipients (residents).

---

## 2. Actionable Business Recommendations

1. **Adopt Tiered Regional Salary Bands Rather Than a Single National Rate:**
   - **Tier 1 (Klang Valley Premium):** Anchor KL offers `+35%–42%` above national median (`RM 4,245` formal median) and Selangor `+8%–12%` (`RM 3,245`) to stay competitive in Malaysia's tight `3.0%` unemployment market.
   - **Tier 2 (High-Value Regional Hubs):** Consider **Pulau Pinang (`RM 3,000`, `585k` formal base)** and **Johor (`RM 2,727`, `776k` formal base)** for shared services, engineering, or analytics hubs—offering substantial talent scale at `29%–36%` lower median formal wage cost than KL (while budgeting `~5%` annual wage inflation in Johor given its `+4.88%` YoY growth).
2. **Use Median (Not Mean) for Entry-to-Mid Salary Benchmarking:** Because the mean is inflated `+29%` above the median (`RM 3,803` vs `RM 2,940`), budgeting off mean figures risks overstating typical market compensation for junior/mid roles.
3. **Conduct Urban Pay-Equity Audits in KL & Selangor:** Given the `~21%–22%` unadjusted female-to-male median wage gap observed in Selangor (`78.1%`) and KL (`79.5%`), HR teams in Klang Valley should audit internal pay bands by role and seniority to ensure competitive, equitable retention of female talent.
4. **Standardize Internal BI Governance Around Census Breaks & Dataset Scope:** Maintain separate fact tables for administrative formal wages (quarterly hiring/cost pulse) vs. annual SWS (long-term demographic trends), and annotate Jan 2025 LFS charts to prevent misinterpreting the 2020 Census benchmark shift as an economic slowdown.
