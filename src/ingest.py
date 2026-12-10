import json 
import time
from pathlib import Path

import requests
from requests.adapters import HTTPAdapter
from requests.packages.urllib3.util.retry import Retry

API_URL = "https://clinicaltrials.gov/api/v2/studies"
CONDITION = "obesity"
PAGE_SIZE = 1000
PAUSE_SECONDS = 1.0
OUT_DIR = Path(__file__).resolve().parent.parent / "data" / "raw" / CONDITION

def make_session() -> requests.Session:
    """A session that retries by itself on rate limiting (429) and server errors (5xx)."""
    retry = Retry(total=5, backoff_factor=2, status_forcelist=[429, 500, 502, 503, 504])
    session = requests.Session()
    session.mount("https://", HTTPAdapter(max_retries=retry))
    return session

def download_all(session: requests.Session) -> int:
    """Follow nextPageToken until last page, saving each page to its own file. returns the API's total."""
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for old_page in OUT_DIR.glob("page_*.json"):
        old_page.unlink()  
        
    params = {"query.cond": CONDITION, "pageSize": PAGE_SIZE, "countTotal": "true"}
    page_number, saved, total = 0, 0, None
    while True:
        response = session.get(API_URL, params=params, timeout=60)
        response.raise_for_status()
        data = response.json()
        total = total or data["totalCount"]
        
        page_number += 1
        studies = data["studies"]
        saved += len(studies)
        (OUT_DIR / f"page_{page_number:03d}.json").write_text(json.dumps(studies), encoding="utf-8")
        print(f"Page {page_number:>3}: {len(studies):>4} studies ({saved}/{total})")
        
        token = data.get("nextPageToken")
        if not token:
            return total
        params["pageToken"] = token
        time.sleep(PAUSE_SECONDS)
        
def verify(expected_total: int) -> None:
    """Re-read every saved page: each file must parse, nd each trial must appear exactly once."""
    nct_ids = []
    for page_path in sorted(OUT_DIR.glob("page_*.json")):
        studies = json.loads(page_path.read_text(encoding="utf-8"))
        nct_ids += [s["protocolSection"]["identificationModule"]["nctId"] for s in studies]
    
    assert len(nct_ids) == len(set(nct_ids)), "Duplicate trials on disk: pagination went wrong"
    print(f"\nVerified: {len(nct_ids)} unique trials on disk(API reported {expected_total}).")
    if len(nct_ids) != expected_total:
        print("Note: counts differ, so trials were probably added or removed during downloaded.")

if __name__ == "__main__":
    total = download_all(make_session())
    verify(total)
