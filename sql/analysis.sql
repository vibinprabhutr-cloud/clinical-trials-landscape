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
        count(*) AS trials,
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
WHERE i.intervention_type = 'DRUG' AND s.start_date >= '2022-01-01' AND i.intervention_name NOT ILIKE '%placebo%'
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

\echo '6. Industry share of new trial starts'
SELECT extract(year FROM start_date)::int AS start_year,
        count(*) AS trials,
       round(100.0 * count(*) FILTER (WHERE sponsor_class = 'INDUSTRY') / count(*), 1) AS industry_pct
FROM studies
WHERE start_date >= '2019-01-01' AND start_date < '2027-01-01'
GROUP BY start_year
ORDER BY start_year;

\echo '7. Share of active industry trials run by each sponsor'
SELECT sponsor_name,
        count(*) AS active_trials,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS pct_of_active_industry
FROM trial_facts
WHERE sponsor_group = 'Industry' AND is_active
GROUP BY sponsor_name
ORDER BY active_trials DESC
LIMIT 5;

\echo '8. Industry trials with a site in China, before and after 2022'
SELECT CASE WHEN s.start_date < '2022-01-01' THEN '2017-2021' ELSE '2022-2026' END AS period,
        count(DISTINCT s.nct_id)                                    AS industry_trials,
        count(DISTINCT s.nct_id) FILTER (WHERE c.country = 'China') AS with_china_site
FROM studies AS s
LEFT JOIN countries AS c ON c.nct_id = s.nct_id
WHERE s.sponsor_class = 'INDUSTRY'
AND s.start_date >= '2017-01-01' AND s.start_date < '2027-01-01'
GROUP BY period
ORDER BY period;

\echo '9. Sponsors of the leading and next-wave drugs, trials since 2022'
SELECT d.drug, f.sponsor_name, count(DISTINCT d.nct_id) AS trials
FROM trial_drugs AS d
JOIN trial_facts AS f ON f.nct_id = d.nct_id
WHERE f.start_date >= '2022-01-01'
AND d.drug IN ('tirzepatide', 'semaglutide', 'orforglipron',
                'maridebart cafraglutide', 'cagrilintide', 'eloralintide')
GROUP BY d.drug, f.sponsor_name
HAVING count(DISTINCT d.nct_id) >= 3
ORDER BY d.drug, trials DESC;