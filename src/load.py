from pathlib import Path

import psycopg
from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parent.parent
SCHEMA = ROOT / "sql" / "schema.sql"
PROCESSED = ROOT / "data" / "processed"
TABLES = ["studies", "interventions", "countries"]


def main() -> None:
    if not load_dotenv(ROOT / ".env"):
        raise SystemExit("No database settings found: copy .env.example to .env and fill in your password.")
    with psycopg.connect() as conn:
        conn.execute(SCHEMA.read_text(encoding="utf-8"))
        for  table in TABLES:
            with conn.cursor() as cur:
                with cur.copy(f"COPY {table} FROM STDIN WITH (FORMAT CSV, HEADER MATCH)") as copy:
                    copy.write((PROCESSED / f"{table}.csv").read_text(encoding="utf-8"))
                print(f"{table:<14} {cur.rowcount:>6} rows copied")
    print("Committed: the database now matches data/processed/.")
            

if __name__ == "__main__":
    main()