"""
01_download_datasets.py
Downloads the three mandatory official DOSM / data.gov.my datasets into data/raw/
without modifying their contents, and records provenance metadata in download_manifest.json.
"""

from __future__ import annotations

import argparse
import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path
import requests

PROJECT_ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = PROJECT_ROOT / "data" / "raw"

DATASETS = [
    {
        "id": "lfs_month",
        "name": "Monthly Principal Labour Force Statistics",
        "catalogue_url": "https://data.gov.my/data-catalogue/lfs_month",
        "csv_url": "https://storage.dosm.gov.my/labour/lfs_month.csv",
        "filename": "lfs_month.csv",
    },
    {
        "id": "formal_wages_state",
        "name": "Monthly Formal Sector Wages by State",
        "catalogue_url": "https://data.gov.my/data-catalogue/formal_wages_state",
        "csv_url": "https://storage.dosm.gov.my/labour/formal_wages_state.csv",
        "filename": "formal_wages_state.csv",
    },
    {
        "id": "wages_state",
        "name": "Annual Salaries & Wages by State & Sex",
        "catalogue_url": "https://data.gov.my/data-catalogue/wages_state",
        "csv_url": "https://storage.dosm.gov.my/labour/wages_state.csv",
        "filename": "wages_state.csv",
    },
]


def sha256_bytes(content: bytes) -> str:
    return hashlib.sha256(content).hexdigest()


def download_datasets(force: bool = False) -> None:
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    manifest = {
        "retrieved_at_utc": datetime.now(timezone.utc).isoformat(),
        "provider": "Department of Statistics Malaysia (DOSM) via data.gov.my",
        "licence": "Creative Commons Attribution 4.0 International (CC BY 4.0)",
        "files": [],
    }

    for ds in DATASETS:
        dest = RAW_DIR / ds["filename"]
        if dest.exists() and not force:
            raw_bytes = dest.read_bytes()
            print(f"[SKIP] {dest.name} already exists ({len(raw_bytes):,} bytes). Use --force to re-download.")
            manifest["files"].append(
                {
                    **ds,
                    "status": "existing",
                    "bytes": len(raw_bytes),
                    "sha256": sha256_bytes(raw_bytes),
                }
            )
            continue

        print(f"[DOWNLOADING] {ds['csv_url']} -> {dest.name}")
        resp = requests.get(ds["csv_url"], timeout=60)
        resp.raise_for_status()
        raw_bytes = resp.content
        dest.write_bytes(raw_bytes)
        digest = sha256_bytes(raw_bytes)
        print(f"[OK] Saved {dest.name} ({len(raw_bytes):,} bytes, SHA-256: {digest[:12]}...)")
        manifest["files"].append(
            {
                **ds,
                "status": "downloaded",
                "http_status": resp.status_code,
                "last_modified": resp.headers.get("Last-Modified"),
                "bytes": len(raw_bytes),
                "sha256": digest,
            }
        )

    manifest_path = RAW_DIR / "download_manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"\nManifest written to: {manifest_path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Download official DOSM datasets.")
    parser.add_argument("--force", action="store_true", help="Overwrite existing raw CSV files.")
    args = parser.parse_args()
    download_datasets(force=args.force)

