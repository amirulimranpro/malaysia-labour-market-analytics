"""
03_clean_validate_and_export.py
Performs comprehensive data quality checks, builds conformed dimensions (dim_date, dim_state)
and clean analytical fact tables in data/processed/ without altering data/raw/.
Also computes verified reference metrics for all 8 business questions so SQL and Power BI
outputs can be strictly reconciled.
"""

from __future__ import annotations

import json
from pathlib import Path
import pandas as pd
import numpy as np

PROJECT_ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = PROJECT_ROOT / "data" / "raw"
PROC_DIR = PROJECT_ROOT / "data" / "processed"
PROC_DIR.mkdir(parents=True, exist_ok=True)

STATE_META = [
    ("MY", "Malaysia", "National", "National", "National"),
    ("JHR", "Johor", "State", "Peninsular Malaysia", "Southern"),
    ("KDH", "Kedah", "State", "Peninsular Malaysia", "Northern"),
    ("KTN", "Kelantan", "State", "Peninsular Malaysia", "East Coast"),
    ("MLK", "Melaka", "State", "Peninsular Malaysia", "Southern"),
    ("NSN", "Negeri Sembilan", "State", "Peninsular Malaysia", "Southern"),
    ("PHG", "Pahang", "State", "Peninsular Malaysia", "East Coast"),
    ("PRK", "Perak", "State", "Peninsular Malaysia", "Northern"),
    ("PLS", "Perlis", "State", "Peninsular Malaysia", "Northern"),
    ("PNG", "Pulau Pinang", "State", "Peninsular Malaysia", "Northern"),
    ("SBH", "Sabah", "State", "East Malaysia", "Borneo"),
    ("SWK", "Sarawak", "State", "East Malaysia", "Borneo"),
    ("SGR", "Selangor", "State", "Peninsular Malaysia", "Central"),
    ("TRG", "Terengganu", "State", "Peninsular Malaysia", "East Coast"),
    ("KUL", "W.P. Kuala Lumpur", "Federal Territory", "Peninsular Malaysia", "Central"),
    ("LBN", "W.P. Labuan", "Federal Territory", "East Malaysia", "Borneo"),
    ("PJY", "W.P. Putrajaya", "Federal Territory", "Peninsular Malaysia", "Central"),
]


def build_dim_state() -> pd.DataFrame:
    df = pd.DataFrame(
        STATE_META,
        columns=["state_code", "state_name", "geo_level", "macro_region", "sub_region"],
    )
    df["is_national"] = (df["state_name"] == "Malaysia").astype(int)
    df["is_klang_valley_core"] = df["state_name"].isin(["Selangor", "W.P. Kuala Lumpur", "W.P. Putrajaya"]).astype(int)
    return df


def build_dim_date(start_date: str, end_date: str) -> pd.DataFrame:
    dates = pd.date_range(start=start_date, end=end_date, freq="MS")
    df = pd.DataFrame({"date_key": dates.strftime("%Y-%m-%d")})
    df["year"] = dates.year
    df["quarter"] = dates.quarter
    df["year_quarter"] = df["year"].astype(str) + "-Q" + df["quarter"].astype(str)
    df["month_num"] = dates.month
    df["month_name"] = dates.strftime("%B")
    df["month_short"] = dates.strftime("%b")
    df["year_month"] = dates.strftime("%Y-%m")
    df["is_year_start"] = (dates.month == 1).astype(int)
    df["census_benchmark"] = np.where(dates < pd.Timestamp("2025-01-01"), "2010 Census", "2020 Census")
    return df


def main() -> None:
    # 1. Load raw data (read-only)
    lfs_raw = pd.read_csv(RAW_DIR / "lfs_month.csv")
    fws_raw = pd.read_csv(RAW_DIR / "formal_wages_state.csv")
    ws_raw = pd.read_csv(RAW_DIR / "wages_state.csv")

    # 2. Build conformed dimensions
    dim_state = build_dim_state()
    state_code_map = dict(zip(dim_state["state_name"], dim_state["state_code"]))

    min_date = min(lfs_raw["date"].min(), fws_raw["date"].min(), ws_raw["date"].min())
    max_date = max(lfs_raw["date"].max(), fws_raw["date"].max(), ws_raw["date"].max())
    dim_date = build_dim_date(min_date, max_date)

    # 3. Clean & enrich fact_lfs_monthly
    lfs = lfs_raw.copy()
    lfs["date"] = pd.to_datetime(lfs["date"]).dt.strftime("%Y-%m-%d")
    lfs["year"] = pd.to_datetime(lfs["date"]).dt.year
    lfs["month_num"] = pd.to_datetime(lfs["date"]).dt.month
    lfs["census_benchmark"] = np.where(lfs["year"] < 2025, "2010 Census", "2020 Census")
    lfs["working_age_pop_k"] = (lfs["lf"] + lfs["lf_outside"]).round(1)
    lfs = lfs.sort_values("date").reset_index(drop=True)
    # YoY changes (percentage points for rates, % for counts)
    lfs["u_rate_yoy_pp"] = (lfs["u_rate"] - lfs["u_rate"].shift(12)).round(2)
    lfs["lf_employed_yoy_pct"] = (((lfs["lf_employed"] / lfs["lf_employed"].shift(12)) - 1) * 100).round(2)

    # 4. Clean & enrich fact_formal_wages_monthly
    fws = fws_raw.copy()
    fws["state"] = fws["state"].str.strip()
    fws["date"] = pd.to_datetime(fws["date"]).dt.strftime("%Y-%m-%d")
    fws["state_code"] = fws["state"].map(state_code_map)
    fws["is_national"] = (fws["state"] == "Malaysia").astype(int)
    fws["year"] = pd.to_datetime(fws["date"]).dt.year
    fws["month_num"] = pd.to_datetime(fws["date"]).dt.month
    fws = fws.sort_values(["state", "date"]).reset_index(drop=True)
    fws["wages_median_yoy_pct"] = (
        fws.groupby("state")["wages_median"]
        .transform(lambda s: ((s / s.shift(12)) - 1) * 100)
        .round(2)
    )
    fws["employees_yoy_pct"] = (
        fws.groupby("state")["employees"]
        .transform(lambda s: ((s / s.shift(12)) - 1) * 100)
        .round(2)
    )

    # 5. Clean & enrich fact_annual_wages_state_sex
    ws = ws_raw.copy()
    ws["state"] = ws["state"].str.strip()
    ws["sex"] = ws["sex"].str.strip().str.lower()
    ws["date"] = pd.to_datetime(ws["date"]).dt.strftime("%Y-%m-%d")
    ws["year"] = pd.to_datetime(ws["date"]).dt.year
    ws["state_code"] = ws["state"].map(state_code_map)
    ws["is_national"] = (ws["state"] == "Malaysia").astype(int)
    ws["mean_to_median_ratio"] = (ws["wages_mean"] / ws["wages_median"]).round(3)
    ws = ws.sort_values(["state", "sex", "date"]).reset_index(drop=True)
    ws["wages_median_yoy_pct"] = (
        ws.groupby(["state", "sex"])["wages_median"]
        .transform(lambda s: ((s / s.shift(1)) - 1) * 100)
        .round(2)
    )
    ws["wages_mean_yoy_pct"] = (
        ws.groupby(["state", "sex"])["wages_mean"]
        .transform(lambda s: ((s / s.shift(1)) - 1) * 100)
        .round(2)
    )

    # 6. Export processed CSVs
    dim_state.to_csv(PROC_DIR / "dim_state.csv", index=False)
    dim_date.to_csv(PROC_DIR / "dim_date.csv", index=False)
    lfs.to_csv(PROC_DIR / "fact_lfs_monthly.csv", index=False)
    fws.to_csv(PROC_DIR / "fact_formal_wages_monthly.csv", index=False)
    ws.to_csv(PROC_DIR / "fact_annual_wages_state_sex.csv", index=False)

    # 7. Deep Validation & Reference Metrics Computation
    # Check A: Sum of 16 states vs Malaysia in formal_wages_state
    fws_state_sums = fws[fws["is_national"] == 0].groupby("date")["employees"].sum()
    fws_my = fws[fws["is_national"] == 1].set_index("date")["employees"]
    fws_emp_diff = (fws_my - fws_state_sums)

    # Check B: Sum of 16 states vs Malaysia in wages_state (sex='both')
    ws_both = ws[ws["sex"] == "both"]
    ws_state_sums = ws_both[ws_both["is_national"] == 0].groupby("date")["recipients"].sum()
    ws_my = ws_both[ws_both["is_national"] == 1].set_index("date")["recipients"]
    ws_rec_diff = (ws_my - ws_state_sums)

    # Check C: both vs male+female in wages_state
    ws_piv = ws.pivot(index=["date", "state"], columns="sex", values="recipients")
    ws_sex_diff = (ws_piv["both"] - (ws_piv["male"] + ws_piv["female"])).abs()

    # Check D: Census benchmark break Dec 2024 vs Jan 2025 in lfs_month
    lfs_dec24 = lfs[lfs["date"] == "2024-12-01"].iloc[0]
    lfs_jan25 = lfs[lfs["date"] == "2025-01-01"].iloc[0]

    # Check E: Business Question Verification Numbers
    # Q1 & Q2: LFS trends
    lfs_latest = lfs.iloc[-1]
    lfs_first = lfs.iloc[0]
    lfs_peak_u = lfs.loc[lfs["u_rate"].idxmax()]
    lfs_min_u = lfs.loc[lfs["u_rate"].idxmin()]
    lfs_pre_covid = lfs[lfs["date"] == "2019-12-01"].iloc[0]

    # Q3, Q4, Q5: Formal sector wages latest month & YoY
    fws_latest_date = fws["date"].max()
    fws_prev_yr_date = (pd.to_datetime(fws_latest_date) - pd.DateOffset(years=1)).strftime("%Y-%m-%d")
    fws_latest_all = fws[fws["date"] == fws_latest_date].copy()
    fws_latest_states = fws_latest_all[fws_latest_all["is_national"] == 0].sort_values("wages_median", ascending=False)
    fws_latest_my = fws_latest_all[fws_latest_all["is_national"] == 1].iloc[0]

    # Top/Bottom states by YoY growth on latest formal wages date
    fws_latest_yoy_rank = fws_latest_states.sort_values("wages_median_yoy_pct", ascending=False)

    # Also check Dec-to-Dec or full-year average median wages (2025 vs 2024) for context
    fws_kl = fws_latest_all[fws_latest_all["state"] == "W.P. Kuala Lumpur"].iloc[0]
    fws_sgr = fws_latest_all[fws_latest_all["state"] == "Selangor"].iloc[0]
    fws_pjy = fws_latest_all[fws_latest_all["state"] == "W.P. Putrajaya"].iloc[0]

    # Q6 & Q7: Historical annual wages (2010 to 2025) and Sex gap
    ws_my_both = ws[(ws["state"] == "Malaysia") & (ws["sex"] == "both")].sort_values("year")
    ws_my_2010 = ws_my_both[ws_my_both["year"] == 2010].iloc[0]
    ws_my_2025 = ws_my_both[ws_my_both["year"] == 2025].iloc[0]
    ws_my_2025_m = ws[(ws["state"] == "Malaysia") & (ws["sex"] == "male") & (ws["year"] == 2025)].iloc[0]
    ws_my_2025_f = ws[(ws["state"] == "Malaysia") & (ws["sex"] == "female") & (ws["year"] == 2025)].iloc[0]
    ws_my_2010_m = ws[(ws["state"] == "Malaysia") & (ws["sex"] == "male") & (ws["year"] == 2010)].iloc[0]
    ws_my_2010_f = ws[(ws["state"] == "Malaysia") & (ws["sex"] == "female") & (ws["year"] == 2010)].iloc[0]

    ws_2025_states_both = ws[(ws["year"] == 2025) & (ws["sex"] == "both") & (ws["is_national"] == 0)].sort_values("wages_median", ascending=False)

    # Check skewness (mean vs median)
    mean_lt_median = int((ws["wages_mean"] < ws["wages_median"]).sum())

    summary = {
        "row_counts": {
            "dim_state": int(len(dim_state)),
            "dim_date": int(len(dim_date)),
            "fact_lfs_monthly_raw": int(len(lfs_raw)),
            "fact_lfs_monthly_clean": int(len(lfs)),
            "fact_formal_wages_raw": int(len(fws_raw)),
            "fact_formal_wages_clean": int(len(fws)),
            "fact_annual_wages_raw": int(len(ws_raw)),
            "fact_annual_wages_clean": int(len(ws)),
        },
        "integrity_checks": {
            "unmapped_states_fws": int(fws["state_code"].isna().sum()),
            "unmapped_states_ws": int(ws["state_code"].isna().sum()),
            "fws_my_minus_sum_states_min": int(fws_emp_diff.min()),
            "fws_my_minus_sum_states_max": int(fws_emp_diff.max()),
            "fws_my_minus_sum_states_latest": int(fws_emp_diff.loc[fws_latest_date]),
            "ws_my_minus_sum_states_max_abs_k": float(ws_rec_diff.abs().max().round(3)),
            "ws_both_minus_male_plus_female_max_abs_k": float(ws_sex_diff.max().round(3)),
            "ws_rows_where_mean_lt_median": mean_lt_median,
            "lfs_census_break_dec24_to_jan25": {
                "dec2024_lf_k": float(lfs_dec24["lf"]),
                "jan2025_lf_k": float(lfs_jan25["lf"]),
                "lf_mom_change_k": round(float(lfs_jan25["lf"] - lfs_dec24["lf"]), 1),
                "dec2024_emp_k": float(lfs_dec24["lf_employed"]),
                "jan2025_emp_k": float(lfs_jan25["lf_employed"]),
                "emp_mom_change_k": round(float(lfs_jan25["lf_employed"] - lfs_dec24["lf_employed"]), 1),
                "dec2024_u_rate": float(lfs_dec24["u_rate"]),
                "jan2025_u_rate": float(lfs_jan25["u_rate"]),
                "u_rate_mom_pp": round(float(lfs_jan25["u_rate"] - lfs_dec24["u_rate"]), 2),
                "dec2024_p_rate": float(lfs_dec24["p_rate"]),
                "jan2025_p_rate": float(lfs_jan25["p_rate"]),
            },
        },
        "verified_business_metrics": {
            "lfs_first_month": {
                "date": lfs_first["date"],
                "lf_k": float(lfs_first["lf"]),
                "employed_k": float(lfs_first["lf_employed"]),
                "unemployed_k": float(lfs_first["lf_unemployed"]),
                "u_rate": float(lfs_first["u_rate"]),
                "p_rate": float(lfs_first["p_rate"]),
            },
            "lfs_latest_month": {
                "date": lfs_latest["date"],
                "lf_k": float(lfs_latest["lf"]),
                "employed_k": float(lfs_latest["lf_employed"]),
                "unemployed_k": float(lfs_latest["lf_unemployed"]),
                "u_rate": float(lfs_latest["u_rate"]),
                "p_rate": float(lfs_latest["p_rate"]),
                "u_rate_yoy_pp": float(lfs_latest["u_rate_yoy_pp"]),
                "employed_yoy_pct": float(lfs_latest["lf_employed_yoy_pct"]),
            },
            "lfs_peak_unemployment": {
                "date": lfs_peak_u["date"],
                "u_rate": float(lfs_peak_u["u_rate"]),
                "unemployed_k": float(lfs_peak_u["lf_unemployed"]),
            },
            "lfs_lowest_unemployment": {
                "date": lfs_min_u["date"],
                "u_rate": float(lfs_min_u["u_rate"]),
            },
            "lfs_pre_covid_dec2019": {
                "date": lfs_pre_covid["date"],
                "u_rate": float(lfs_pre_covid["u_rate"]),
                "employed_k": float(lfs_pre_covid["lf_employed"]),
            },
            "formal_wages_latest_date": fws_latest_date,
            "formal_wages_prev_year_date": fws_prev_yr_date,
            "formal_wages_national_latest": {
                "employees": int(fws_latest_my["employees"]),
                "wages_median_rm": int(fws_latest_my["wages_median"]),
                "yoy_pct": float(fws_latest_my["wages_median_yoy_pct"]),
            },
            "formal_wages_kl_vs_selangor_vs_my": {
                "W.P. Kuala Lumpur": {
                    "wages_median_rm": int(fws_kl["wages_median"]),
                    "premium_vs_my_rm": int(fws_kl["wages_median"] - fws_latest_my["wages_median"]),
                    "premium_vs_my_pct": round((fws_kl["wages_median"] / fws_latest_my["wages_median"] - 1) * 100, 2),
                    "yoy_pct": float(fws_kl["wages_median_yoy_pct"]),
                    "employees": int(fws_kl["employees"]),
                },
                "Selangor": {
                    "wages_median_rm": int(fws_sgr["wages_median"]),
                    "premium_vs_my_rm": int(fws_sgr["wages_median"] - fws_latest_my["wages_median"]),
                    "premium_vs_my_pct": round((fws_sgr["wages_median"] / fws_latest_my["wages_median"] - 1) * 100, 2),
                    "yoy_pct": float(fws_sgr["wages_median_yoy_pct"]),
                    "employees": int(fws_sgr["employees"]),
                },
                "W.P. Putrajaya": {
                    "wages_median_rm": int(fws_pjy["wages_median"]),
                    "yoy_pct": float(fws_pjy["wages_median_yoy_pct"]),
                    "employees": int(fws_pjy["employees"]),
                },
            },
            "formal_wages_top5_states_latest": fws_latest_states[["state", "wages_median", "wages_median_yoy_pct", "employees"]].head(5).to_dict(orient="records"),
            "formal_wages_bottom5_states_latest": fws_latest_states[["state", "wages_median", "wages_median_yoy_pct", "employees"]].tail(5).to_dict(orient="records"),
            "formal_wages_top5_yoy_growth_latest": fws_latest_yoy_rank[["state", "wages_median", "wages_median_yoy_pct"]].head(5).to_dict(orient="records"),
            "annual_wages_national_2010_vs_2025": {
                "2010_median_rm": int(ws_my_2010["wages_median"]),
                "2010_mean_rm": int(ws_my_2010["wages_mean"]),
                "2025_median_rm": int(ws_my_2025["wages_median"]),
                "2025_mean_rm": int(ws_my_2025["wages_mean"]),
                "median_total_growth_pct": round((ws_my_2025["wages_median"] / ws_my_2010["wages_median"] - 1) * 100, 2),
                "mean_total_growth_pct": round((ws_my_2025["wages_mean"] / ws_my_2010["wages_mean"] - 1) * 100, 2),
                "median_cagr_pct": round(((ws_my_2025["wages_median"] / ws_my_2010["wages_median"]) ** (1 / 15) - 1) * 100, 2),
                "mean_cagr_pct": round(((ws_my_2025["wages_mean"] / ws_my_2010["wages_mean"]) ** (1 / 15) - 1) * 100, 2),
            },
            "annual_wages_sex_comparison_national": {
                "2010_male_median": int(ws_my_2010_m["wages_median"]),
                "2010_female_median": int(ws_my_2010_f["wages_median"]),
                "2010_male_mean": int(ws_my_2010_m["wages_mean"]),
                "2010_female_mean": int(ws_my_2010_f["wages_mean"]),
                "2025_male_median": int(ws_my_2025_m["wages_median"]),
                "2025_female_median": int(ws_my_2025_f["wages_median"]),
                "2025_male_mean": int(ws_my_2025_m["wages_mean"]),
                "2025_female_mean": int(ws_my_2025_f["wages_mean"]),
                "2025_median_gap_m_minus_f_rm": int(ws_my_2025_m["wages_median"] - ws_my_2025_f["wages_median"]),
                "2025_mean_gap_m_minus_f_rm": int(ws_my_2025_m["wages_mean"] - ws_my_2025_f["wages_mean"]),
                "2025_female_to_male_median_pct": round((ws_my_2025_f["wages_median"] / ws_my_2025_m["wages_median"]) * 100, 2),
                "2025_female_to_male_mean_pct": round((ws_my_2025_f["wages_mean"] / ws_my_2025_m["wages_mean"]) * 100, 2),
            },
            "annual_wages_2025_top5_states_both": ws_2025_states_both[["state", "wages_median", "wages_mean", "recipients"]].head(5).to_dict(orient="records"),
        },
    }

    out_json = PROC_DIR / "analytics_validation_results.json"
    out_json.write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(json.dumps(summary, indent=2))
    print(f"\nExported clean CSVs and validation JSON to: {PROC_DIR}")


if __name__ == "__main__":
    main()

