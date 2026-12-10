import json
from pathlib import Path

import requests

API_URL = "https://clinicaltrials.gov/api/v2/studies"
RAW_DIR = Path(__file__).resolve().parent.parent /"data" / "raw"


def fetch_sample(condition: str, page_size: int = 5) -> dict:
    
    params = {"query.cond": condition, "countTotal": "true", "pageSize": page_size}
    response = requests.get(API_URL, params=params, timeout=30)
    response.raise_for_status()
    return response.json()

def main() -> None: 
    data = fetch_sample("obesity")
    print(f"Total obesity trials on ClinicalTrials.gov: {data['totalCount']}\n")
    
    for study in data["studies"]: 
        protocol = study["protocolSection"]
        nct_id = protocol["identificationModule"]["nctId"]
        title = protocol["identificationModule"]["briefTitle"]
        status = protocol["statusModule"]["overallStatus"]
        
        phases = protocol.get("designModule", {}).get("phases", ["N/A"])
        print(f"{nct_id} | {status:<20} | {','.join(phases):<14} | {title[:55]}")
        
        RAW_DIR.mkdir(parents=True, exist_ok=True)
        sample_path = RAW_DIR/"sample_study.json"
        sample_path.write_text(json.dumps(data["studies"][0], indent=2), encoding = "utf-8")
        print(f"\nSaved one full study record to {sample_path}")

if __name__ == "__main__": 
    main()