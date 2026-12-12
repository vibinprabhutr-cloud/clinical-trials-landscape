DROP VIEW IF EXISTS trial_facts, trial_drugs;
DROP Table IF EXISTS interventions, countries, studies;

CREATE TABLE studies(
    nct_id text PRIMARY KEY,
    title text NOT NULL,
    status text NOT NULL,
    why_stopped text,
    start_date date,
    completion_date date,
    sponsor_name text NOT NULL,
    sponsor_class text NOT NULL,
    study_type text NOT NULL,
    phase text,
    enrollment integer CHECK (enrollment >= 0),
    enrollment_type text,
    has_results boolean NOT NULL
);

CREATE TABLE interventions(
    nct_id text not null REFERENCES studies(nct_id),
    intervention_type text NOT NULL,
    intervention_name text NOT NULL,
    PRIMARY KEY (nct_id, intervention_type, intervention_name)
);

CREATE TABLE countries(
    nct_id text not null REFERENCES studies(nct_id),
    country text NOT NULL,
    PRIMARY KEY (nct_id, country)
);

CREATE VIEW trial_facts AS
SELECT nct_id, title, status, status IN ('RECRUITING', 'NOT_YET_RECRUITING', 'ACTIVE_NOT_RECRUITING', 'ENROLLING_BY_INVITATION') AS is_active, 
        sponsor_name, 
        sponsor_class, 
        CASE WHEN sponsor_class = 'INDUSTRY' THEN
    'Industry' ELSE 'Non-industry' END AS sponsor_group,
    study_type,
    phase,
    enrollment,
    has_results,
    start_date,
    extract(year FROM start_date) :: int AS start_year
FROM studies;

CREATE VIEW trial_drugs AS
SELECT DISTINCT nct_id, lower(intervention_name) AS drug
FROM interventions
WHERE intervention_type = 'DRUG'
    AND intervention_name NOT ILIKE '%placebo%';

CREATE TABLE IF NOT EXISTS trial_changes (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    detected_at timestamptz NOT NULL DEFAULT now(),
    nct_id      text NOT NULL,
    field       text NOT NULL,  -- 'added', 'removed', or the studies column that changed
    old_value   text,
    new_value   text
);