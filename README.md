# Obesity Clinical Trials Landscape

A Python pipeline that downloads every obesity trial from ClinicalTrials.gov, loads it into PostgreSQL
and turns it into a Power BI dashboard and a one-page market brief. It refreshes itself every week on
GitHub Actions and feeds the [TrialScope](https://trialscope-theta.vercel.app) website.

![Power BI dashboard: KPIs, trial starts per year, leading sponsors, drugs and countries](docs/dashboard.png)

**Read the findings:** [one-page landscape brief](docs/landscape_brief.md) ·
**Website built on this data:** [TrialScope](https://trialscope-theta.vercel.app) ([code](https://github.com/vibinprabhutr-cloud/trialscope))

## Problem

A business-development team weighing an entry into obesity drugs needs three answers: how crowded is the
field, who leads it, and where is it heading? ClinicalTrials.gov holds the evidence in more than 15,000
registry records, but as nested JSON that can only be read one trial at a time.

This project turns those records into tidy, constrained tables, answers the questions in SQL, presents them
as a dashboard and a brief with recommendations, and keeps the data current by reloading it every week and
recording what changed.

## Architecture

```mermaid
flowchart LR
    A[ClinicalTrials.gov API v2] --> B["ingest.py<br>JSON pages"]
    B --> C["transform.py<br>3 CSV tables"]
    C --> D["load.py<br>one transaction"]
    D --> E[(PostgreSQL)]
    E --> F[analysis.sql]
    E --> G[Power BI dashboard]
    E --> H[TrialScope website]
```

| Step | Files | What it does |
|---|---|---|
| Download | `src/ingest.py` | Pages through the API 1,000 trials at a time with `nextPageToken`, retrying rate limits (429) and server errors with backoff. Then it re-reads every saved page to check that each trial appears exactly once. |
| Flatten | `src/transform.py` | Flattens the nested JSON with pandas into three tables: `studies` (one row per trial, 13 columns), `interventions` and `countries` (one row per trial and item). It stops if any trial is lost, duplicated or orphaned. |
| Load | `src/load.py`, `sql/schema.sql` | In **one transaction**: snapshots the current trials, recreates the tables with primary keys, foreign keys and `CHECK` constraints, and bulk-loads them with `COPY`. If the new download has under 95% of the previous trial count, it rolls back and the old data stays. |
| Track changes | `sql/changes.sql` | Compares the snapshot with the fresh load. `EXCEPT` finds added and removed trials, and `IS DISTINCT FROM` finds changes in status, phase, enrollment, start and completion dates, and results. Each change is appended to `trial_changes`, which is kept across reloads. |
| Analyse | `sql/analysis.sql` | Nine queries behind the brief: trends, leading sponsors, drugs and geography. |
| Report | views in `sql/schema.sql`, `dashboard/` | The `trial_facts` and `trial_drugs` views give Power BI clean columns (active flag, industry group, start year). The dashboard is saved as a Power BI Project (PBIP), so the report is text files that git can track. |
| Schedule | `.github/workflows/weekly-refresh.yml` | Every Monday at 01:23 UTC, runs download, flatten and load against a Neon serverless PostgreSQL database. The host is a repository variable; the password is an encrypted secret given only to the load step. |
| Share | `sql/web_role.sql` | Creates TrialScope's read-only login. Default privileges give it read access to the tables each reload recreates. |

`src/probe_api.py` is the first look at the API: it prints five trials and saves one full record, to study the JSON's structure.

**Tools:** Python 3.11 (requests, pandas, psycopg 3), PostgreSQL (local, and Neon in production),
SQL, Power BI Desktop, GitHub Actions.

## Key findings

From the download of 10 December 2026 (15,278 trials). Each figure is traced to its query in the
[brief](docs/landscape_brief.md).

- **The field is getting crowded and commercial.** Companies sponsored 10% of obesity trials starting in 2021
  but 31% of those starting in 2026 (342 trials, up from 79), accounting for three-quarters of all growth.
- **Two companies lead today and tomorrow.** Novo Nordisk (74) and Eli Lilly (58) run 26% of the 506 active
  industry trials. Their drugs tirzepatide (140 trials since 2022) and semaglutide (120) appear in more trials
  than the next eight drugs combined, and three of the four leading next-wave molecules are also theirs.
- **Industry research has gone global.** 21% of industry trials run in more than one country, against 1% of
  academic trials. The share of industry trials with a site in China rose from 5% (2017–21) to 27% (2022–26).
- **The registry changes faster than anyone can follow by hand.** The first comparison of two downloads,
  two days apart, recorded 90 changes: 14 new trials, 26 status changes, 34 moved dates, 13 enrollment
  changes, 2 sets of posted results and 1 phase change.

**Recommendation for a new entrant:** don't compete head-on with Novo Nordisk and Eli Lilly. Differentiate
(a different mechanism or an underserved patient group) or partner with them, and plan multinational
recruitment from day one.

The database is reloaded every week, so running the queries today gives slightly different numbers.

## How to run

You need **Python 3.11** and **PostgreSQL 15 or later**, with `psql` on your PATH. The load uses
`COPY … HEADER MATCH`, which arrived in PostgreSQL 15. The dashboard also needs Power BI Desktop (Windows).

**1. Create the database.** In `psql`, connected as a superuser such as `postgres`:

```sql
CREATE ROLE trials_app LOGIN;
\password trials_app
CREATE DATABASE clinical_trials OWNER trials_app;
```

**2. Set up the project:**

```bash
git clone https://github.com/vibinprabhutr-cloud/clinical-trials-landscape.git
cd clinical-trials-landscape
python -m venv .venv
source .venv/bin/activate       # Windows: .venv\Scripts\Activate.ps1
pip install -r requirements.txt
cp .env.example .env            # Windows: copy .env.example .env
```

Open `.env` and set `PGPASSWORD` to the password you chose. `.env` is in `.gitignore`, so it is never committed.

**3. Run the pipeline:**

```bash
python src/ingest.py       # a minute or two: about 16 pages into data/raw/obesity/
python src/transform.py    # data/processed/studies.csv, interventions.csv, countries.csv
python src/load.py         # loads PostgreSQL; prints "First load" the first time
```

Run the three again on a later day: `load.py` then prints how many trials changed and records them in `trial_changes`.

**4. Explore the results:**

```bash
psql -h localhost -U trials_app -d clinical_trials -f sql/analysis.sql
```

**5. Open the dashboard:** open `dashboard/obesity_landscape.pbip` in Power BI Desktop, enter `trials_app`
and its password when asked for database credentials, and click **Refresh**. It reads `localhost` / `clinical_trials`.

**Weekly refresh on your own copy.** In your repository's **Settings → Secrets and variables → Actions**, add a
variable `PGHOST` and a secret `PGPASSWORD`. If your database or user isn't `neondb` / `neondb_owner`, change
`PGDATABASE` and `PGUSER` in `.github/workflows/weekly-refresh.yml`. Then start the first run from the
**Actions** tab with **Run workflow**.

**Read-only login for TrialScope (optional).** Run `sql/web_role.sql` as the role that loads the data, so its
default privileges cover the tables each reload creates. That role needs the `CREATEROLE` privilege: Neon's
owner role has it; locally, grant it once as `postgres` with `ALTER ROLE trials_app CREATEROLE;`. Then:

```bash
psql -h localhost -U trials_app -d clinical_trials -v pw=choose-a-password -f sql/web_role.sql
```
