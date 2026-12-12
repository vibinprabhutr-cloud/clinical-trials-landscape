"""Rebuild the clinical_trials database from data/processed/*.csv and record what changed, all or nothing."""
import os
from pathlib import Path

import psycopg
from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parent.parent
SCHEMA = ROOT / "sql" / "schema.sql"
CHANGES = ROOT / "sql" / "changes.sql"
PROCESSED = ROOT / "data" / "processed"
TABLES = ["studies", "interventions", "countries"]  # parents first, so every foreign key has a row to point to
MIN_SHARE_KEPT = 0.95  # far fewer trials than last time almost always means a broken download, not real removals


def main() -> None:
    # On your PC the settings come from .env. On GitHub Actions there is no .env: the workflow sets them instead.
    load_dotenv(ROOT / ".env")
    if not os.environ.get("PGHOST"):
        raise SystemExit("No database settings found: copy .env.example to .env and fill in your password.")

    # An empty connection string makes psycopg read PGHOST, PGUSER, PGPASSWORD... from the environment.
    # The with-block is one transaction: it commits only if every step succeeds, otherwise nothing changes.
    with psycopg.connect() as conn:
        # Keep a copy of the trials as they are now, to compare with after the reload. It is dropped at commit.
        has_previous = conn.execute("SELECT to_regclass('studies') IS NOT NULL").fetchone()[0]
        if has_previous:
            conn.execute("CREATE TEMP TABLE previous ON COMMIT DROP AS SELECT * FROM studies")

        conn.execute(SCHEMA.read_text(encoding="utf-8"))
        for table in TABLES:
            with conn.cursor() as cur:
                # f-string is safe here only because table names are our own constants, never user input
                with cur.copy(f"COPY {table} FROM STDIN WITH (FORMAT csv, HEADER match)") as copy:
                    copy.write((PROCESSED / f"{table}.csv").read_text(encoding="utf-8"))
                print(f"{table:<14} {cur.rowcount:>6} rows copied")

        if not has_previous:
            print("First load: nothing to compare with yet.")
        else:
            before, after = conn.execute("SELECT (SELECT count(*) FROM previous), (SELECT count(*) FROM studies)").fetchone()
            if after < before * MIN_SHARE_KEPT:
                # Leaving the with-block with an error rolls everything back, so the old data stays in place.
                raise SystemExit(f"Refusing to load: {after} trials now, {before} last time. Run ingest.py again.")
            conn.execute(CHANGES.read_text(encoding="utf-8"))
            counts = conn.execute(
                "SELECT field, count(*) FROM trial_changes WHERE detected_at = now() GROUP BY field ORDER BY 2 DESC"
            ).fetchall()
            print(f"\nChanges since the last load: {sum(n for _, n in counts)}")
            for field, n in counts:
                print(f"  {field:<16} {n:>5}")
    print("Committed: the database now matches data/processed/.")


if __name__ == "__main__":
    main()