\echo '1. Trials started per year: all sponsors vs industry'
SELECT extract(year FROM start_date):: int
AS start_year,
        count(*)
AS trials, 
        count(*) FILTER (WHERE sponsor_class = 'INDUSTRY') AS industry
FROM studies
WHERE start_date >= '2010-01-01' AND start_date < '2027-01-01'
GROUP BY start_year
ORDER BY start_year;

\echo '2. Industry sponsors with the most active trials'
SELECT sponsor_name,
        count(*) AS trials
        count(*) FILTER (WHERE status IN ('RECRUITING', 'NOT_YET_RECRUITING', 'ACTIVE_NOT_RECRUITING', 'ENROLLING_BY_INVITATION' )) AS active
FROM studies
WHERE sponsor_class = 'INDUSTRY'
GROUP BY sponsor_name
ORDER BY active DESC, trials DESC
LIMIT 10;

\echo '3. Most-tested drugs in trials started since 2022'
SELECT lower(i.intervention_name) AS drug,
        count(DISTINCT i.nct_id) AS trials
FROM interventions AS i 
JOIN studies AS s ON s.nct_id = i.nct_id
WHERE i.intervention_type = 'DRUG' AND s.start_date >= '2022-01-01' AND i_intervention NOT ILIKE '%placebo%'
GROUP BY drug
ORDER BY trials DESC, drug
LIMIT 10;

\echo '4. Share of trials run in more than one country, by sponsor class'
WITH countries_per_trial AS (
    SELECT nct_id, count(*) AS n_countries
    FROM countries
    GROUP BY nct_id
)
SELECT s.sponsor_class,
        count(*) AS trials_with_sites,
        round(100.0*count(*) FILTER(WHERE c.n_countries > 1) / count(*), 1) AS pct_multinational
FROM countries_per_trial AS c
JOIN studies AS s ON s.nct_id = c.nct_id
GROUP BY s.sponsor_class
ORDER BY trials_with_sites DESC;

\echo '5. The top 10 countries by number of industry-sponsored trials.'
SELECT c.country,
        count(*) as industry_trials
FROM countries AS c
JOIN studies as s on s.nct_id = c.nct_id
WHERE s.sponsor_class = 'INDUSTRY'
GROUP BY c.country
ORDER BY industry_trials DESC
LIMIT 10;

