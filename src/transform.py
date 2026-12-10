import json
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "data" / "raw" / "obesity"
OUT_DIR = ROOT / "data" / "processed" 

p = "protocolSection."

NCT_ID = p + "identificationModule.nctId"

STUDY_COLUMNS = {
    NCT_ID: "nct_id",
    p + "identificationModule.briefTitle": "title",
    p + "statusModule.overallStatus": "status",
    p + "statusModule.whyStopped": "why_stopped",
    p + "statusModule.startDateStruct.date": "start_date",
    p + "statusModule.completionDateStruct.date": "completion_date",
    p + "sponsorCollaboratorsModule.leadSponsor.name": "sponsor_name",
    p + "sponsorCollaboratorsModule.leadSponsor.class": "sponsor_class",
    p + "designModule.studyType": "study_type",
    p + "designModule.phases": "phase",
    p + "designModule.enrollmentInfo.count": "enrollment",
    p + "designModule.enrollmentInfo.type": "enrollment_type",
    "hasResults": "has_results",
}

def load_raw() -> pd.DataFrame:
    """Read every raw page and flatten nested keys into dotted column names."""
    studies = []
    for page_path in sorted(RAW_DIR.glob("*.json")):
        studies += json.loads(page_path.read_text(encoding="utf-8"))
    return pd.json_normalize(studies)

def join_phases(phase) -> str | None:
    """['Phase 1', 'Phase 2'] -> 'Phase 1, Phase 2'. The API"s 'NA' (not applicable) gets a name that csv readers won't mistake for a missing value."""
    if not isinstance(phase, list):
        return None
    return "/".join("NOT_APPLICABLE" if p == "NA" else p for p in phase)

def build_studies(raw: pd.DataFrame) -> pd.DataFrame:
    df = raw[list(STUDY_COLUMNS.keys())].rename(columns=STUDY_COLUMNS)
    df["phase"] = df["phase"].apply(join_phases)
    for col in ["start_date", "completion_date"]:
        df[col] = pd.to_datetime(df[col], format = "ISO8601", errors="coerce")
    df["enrollment"] = df["enrollment"].astype("Int64")
    return df   

def build_child_table(raw: pd.DataFrame, list_column: str, fields: dict) -> pd.DataFrame:
    """one row per (trial, item) for a column that holds a list of dicts"""
    df  = raw[[NCT_ID, list_column]].set_axis(["nct_id","item"], axis=1)
    df = df.explode("item").dropna(subset=["item"])
    for key, column in fields.items():
        df[column] = df["item"].str.get(key)
    return df.drop(columns="item").dropna().drop_duplicates()

def check(studies: pd.DataFrame, children: dict, raw_rows: int) -> None:
    """Fail loudly if flattening lost, duplicated, or orphaned any rows"""
    assert len(studies) == raw_rows, "Lost or duplicated trials while flattening"
    assert studies["nct_id"].is_unique, "nct_id must identify exactly one trial"
    for name, child in children.items():
        assert child["nct_id"].isin(studies["nct_id"]).all(), f"{name} has rows for unknown trials"

if __name__ == "__main__":
    raw = load_raw()
    studies = build_studies(raw)
    children = {
        "interventions": build_child_table(
            raw, p + "armsInterventionsModule.interventions", {"type": "intervention_type", "name": "intervention_name"}
        ),
        "countries": build_child_table(
            raw, p + "contactsLocationsModule.locations", {"country": "country"}),
    }
    check(studies, children, len(raw))
    
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for name, table in {"studies": studies, **children}.items():
        table.to_csv(OUT_DIR / f"{name}.csv", index=False)
        print(f"{name:<14} {len(table):>6} rows -> data/processed/{name}.csv")
    print("\nMissing values in studies (% of trials):")
    print((studies.isna().mean() * 100).round(1).sort_values(ascending=False).head(5).to_string())    