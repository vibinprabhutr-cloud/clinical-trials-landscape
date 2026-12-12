-- TrialScope milestone 6: record how the fresh load (studies) differs from the trials as they were (previous).
-- load.py runs this inside the load's transaction, so now() is the same for every row of one run.

-- Trials that are new since the last load.
INSERT INTO trial_changes (nct_id, field)
SELECT nct_id, 'added'
FROM (SELECT nct_id FROM studies EXCEPT SELECT nct_id FROM previous) AS added;

-- Trials that were in the last load but aren't any more.
INSERT INTO trial_changes (nct_id, field)
SELECT nct_id, 'removed'
FROM (SELECT nct_id FROM previous EXCEPT SELECT nct_id FROM studies) AS removed;

-- Trials in both loads: one row per tracked column whose value changed.
-- Values are stored as text so that one table can hold dates, numbers and words.
INSERT INTO trial_changes (nct_id, field, old_value, new_value)
SELECT nct_id, c.field, c.old_value, c.new_value
FROM previous AS o
JOIN studies AS n USING (nct_id)
CROSS JOIN LATERAL (VALUES
    ('status',          o.status,                n.status),
    ('phase',           o.phase,                 n.phase),
    ('enrollment',      o.enrollment::text,      n.enrollment::text),
    ('start_date',      o.start_date::text,      n.start_date::text),
    ('completion_date', o.completion_date::text, n.completion_date::text),
    ('has_results',     o.has_results::text,     n.has_results::text)
) AS c (field, old_value, new_value)
WHERE c.old_value IS DISTINCT FROM c.new_value;