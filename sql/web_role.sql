-- The read-only login the TrialScope website uses. Run it once per database, as the owner role:
--   psql -v pw=<password> -f sql/web_role.sql
\set ON_ERROR_STOP on

CREATE ROLE trialscope_web LOGIN PASSWORD :'pw';
GRANT SELECT ON ALL TABLES IN SCHEMA public TO trialscope_web;
-- load.py drops and recreates the tables on every load. This gives each new table the same read access.
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO trialscope_web;