"""
02_inspect_and_profile.py
Profiles the three raw DOSM datasets: schema, data types, row counts,
date coverage, missing values, duplicates, distinct categorical values,
and basic mathematical integrity checks. Saves a JSON summary to data/processed/.
"""

from __future__ import annotations

import json
from pathlib import Path
import pandas as pd

PROJECT_ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = PROJECT_ROOT / "data" / "raw"
PROCESSED_DIR = PROJECT_ROOT / "data" / "processed"
PROCESSED_DIR.mkdir(parents=True, exist_ok=True)

FILES = {
    "lfs_month": RAW_DIR / "lfs_month.csv",
    "formal_wages_state": RAW_DIR / "formal_wages_state.csv",
    "wages_state": RAW_DIR / "wages_state.csv",
}


def profile_dataframe(name: str, df: pd.DataFrame) -> dict:
    print("=" * 80)
    print(f"DATASET: {name}")
    print("=" * 80)
    print(f"Shape: {df.shape[0]} rows x {df.shape[1]} columns")
    print(f"Columns: {list(df.columns)}")
    print("\nDtypes & Null Counts:")
    for col in df.columns:
        null_cnt = int(df[col].isna().sum())
        nunique = int(df[col].nunique(dropna=True))
        sample_vals = df[col].dropna().unique()[:5].tolist()
        print(f"  - {col:<20} dtype={str(df[col].dtype):<10} nulls={null_cnt:<4} unique={nunique:<5} samples={sample_vals}")

    dup_rows = int(df.duplicated().sum())
    print(f"\nExact duplicate rows: {dup_rows}")

    if "date" in df.columns:
        dates = pd.to_datetime(df["date"], errors="coerce")
        invalid_dates = int(dates.isna().sum())
        print(f"Date range: {dates.min().strftime('%Y-%m-%d')} to {dates.max().strftime('%Y-%m-%d')} (invalid: {invalid_dates})")
        print(f"Unique dates: {dates.nunique()}")

    cat_summary = {}
    for col in df.select_dtypes(include=["object", "string"]).columns:
        if col != "date":
            vals = sorted(df[col].dropna().unique().tolist())
            cat_summary[col] = vals
            print(f"Distinct '{col}' ({len(vals)}): {vals}")

    print("\nFirst 5 rows:")
    print(df.head(5).to_string(index=False))
    print("\nLast 5 rows:")
    print(df.tail(5).to_string(index=False))

    num_desc = df.describe().round(3).to_dict()

    return {
        "name": name,
        "rows": int(df.shape[0]),
        "columns": list(df.columns),
        "dtypes": {col: str(df[col].dtype) for col in df.columns},
        "null_counts": {col: int(df[col].isna().sum()) for col in df.columns},
        "unique_counts": {col: int(df[col].nunique(dropna=True)) for col in df.columns},
        "exact_duplicates": dup_rows,
        "date_min": str(df["date"].min()) if "date" in df.columns else None,
        "date_max": str(df["date"].max()) if "date" in df.columns else None,
        "categorical_values": cat_summary,
        "numeric_summary": num_desc,
    }


def main() -> None:
    report = {}
    for name, path in FILES.items():
        df = pd.read_csv(path)
        report[name] = profile_dataframe(name, df)

    # Specific grain & key checks
    print("\n" + "=" * 80)
    print("GRAIN & CONSISTENCY CHECKS")
    print("=" * 80)

    lfs = pd.read_csv(FILES["lfs_month"])
    lfs["date_dt"] = pd.to_datetime(lfs["date"])
    print(f"lfs_month unique key (date) duplicates: {int(lfs.duplicated(subset=['date']).sum())}")
    # Check monthly gaps
    full_months = pd.date_range(lfs["date_dt"].min(), lfs["date_dt"].max(), freq="MS")
    missing_months = sorted(set(full_months) - set(lfs["date_dt"]))
    print(f"lfs_month missing calendar months: {[d.strftime('%Y-%m-%d') for d in missing_months]}")
    # Check lf ≈ lf_employed + lf_unemployed and u_rate ≈ lf_unemployed / lf * 100
    if {"lf", "lf_employed", "lf_unemployed"}.issubset(lfs.columns):
        diff_lf = (lfs["lf"] - (lfs["lf_employed"] + lfs["lf_unemployed"])).abs().max()
        print(f"lfs_month max |lf - (lf_employed + lf_unemployed)|: {diff_lf:.4f}")
    if {"u_rate", "lf_unemployed", "lf"}.issubset(lfs.columns):
        calc_urate = (lfs["lf_unemployed"] / lfs["lf"]) * 100
        diff_ur = (lfs["u_rate"] - calc_urate).abs().max()
        print(f"lfs_month max |u_rate - (lf_unemployed/lf*100)|: {diff_ur:.4f} pp")
    if {"p_rate", "lf", "lf_outside"}.issubset(lfs.columns):
        calc_prate = (lfs["lf"] / (lfs["lf"] + lfs["lf_outside"])) * 100
        diff_pr = (lfs["p_rate"] - calc_prate).abs().max()
        print(f"lfs_month max |p_rate - (lf/(lf+lf_outside)*100)|: {diff_pr:.4f} pp")

    fws = pd.read_csv(FILES["formal_wages_state"])
    fws_key = [c for c in ["date", "state", "sex", "ethnicity", "age"] if c in fws.columns]
    print(f"formal_wages_state candidate key {fws_key} duplicates: {int(fws.duplicated(subset=fws_key).sum())}")
    fws_dates = pd.to_datetime(fws["date"])
    fws_full = pd.date_range(fws_dates.min(), fws_dates.max(), freq="MS")
    fws_missing = sorted(set(fws_full) - set(fws_dates))
    print(f"formal_wages_state missing months: {[d.strftime('%Y-%m-%d') for d in fws_missing]}")
    print("formal_wages_state rows per state:")
    print(fws["state"].value_counts().sort_index().to_string())

    ws = pd.read_csv(FILES["wages_state"])
    ws_key = [c for c in ["date", "state", "sex"] if c in ws.columns]
    print(f"\nwages_state candidate key {ws_key} duplicates: {int(ws.duplicated(subset=ws_key).sum())}")
    print("wages_state dates:", sorted(ws["date"].unique().tolist()))
    print("wages_state rows per state:")
    print(ws["state"].value_counts().sort_index().to_string())
    if "sex" in ws.columns:
        print("wages_state rows per sex:")
        print(ws["sex"].value_counts().to_string())

    # Check state name alignment between formal_wages_state and wages_state
    fws_states = set(fws["state"].dropna().unique())
    ws_states = set(ws["state"].dropna().unique())
    print(f"\nStates in formal_wages_state only: {sorted(fws_states - ws_states)}")
    print(f"States in wages_state only: {sorted(ws_states - fws_states)}")

    out_path = PROCESSED_DIR / "profile_summary.json"
    out_path.write_text(json.dumps(report, indent=2, default=str), encoding="utf-8")
    print(f"\nProfile summary written to: {out_path}")


if __name__ == "__main__":
    main()

