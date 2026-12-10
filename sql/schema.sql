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