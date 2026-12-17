-- Q01 - Worst Initial Inspections
SELECT inspection_id, est_id, inspection_date,
       score AS inspection_score
FROM inspections
WHERE inspection_type = 'Cycle / Initial'
ORDER BY score DESC, inspection_id
LIMIT 10;

-- Q02 - Distinct Grades by Inspection Type
SELECT DISTINCT inspection_type, grade
FROM inspections
ORDER BY inspection_type, grade;

-- Q03 - Establishments in Harbor Heights
SELECT est_id, name, borough, cuisine
FROM establishments
WHERE borough = 'Harbor Heights'
ORDER BY name, est_id
LIMIT 10;

-- Q04 - Average Score by Cuisine
SELECT LOWER(e.cuisine) AS cuisine,
       COUNT(*) AS visits,
       ROUND(AVG(i.score), 2) AS avg_score
FROM inspections i
JOIN establishments e ON i.est_id = e.est_id
WHERE i.inspection_type = 'Cycle / Initial'
GROUP BY LOWER(e.cuisine)
HAVING COUNT(*) >= 30
ORDER BY avg_score DESC
LIMIT 10;

-- Q05 - Score Bands by Borough
SELECT e.borough,
       COUNT(*) AS total_visits,
       SUM(CASE WHEN i.score_band = 'A' THEN 1 ELSE 0 END) AS band_a,
       SUM(CASE WHEN i.score_band = 'B' THEN 1 ELSE 0 END) AS band_b,
       SUM(CASE WHEN i.score_band = 'C' THEN 1 ELSE 0 END) AS band_c,
       ROUND(100.0 * SUM(CASE WHEN i.score_band = 'C'
       THEN 1 ELSE 0 END) / COUNT(*), 2) AS c_pct
FROM inspections i
JOIN establishments e ON i.est_id = e.est_id
WHERE i.inspection_type = 'Cycle / Initial'
GROUP BY e.borough
ORDER BY c_pct DESC;

-- Q06 - Monthly Seasonality
SELECT month,
       COUNT(*) AS visits,
       ROUND(AVG(score), 2) AS avg_score,
       ROUND(100.0 * SUM(CASE WHEN score >= 28
       THEN 1 ELSE 0 END) / COUNT(*), 2) AS c_pct
FROM inspections
WHERE inspection_type = 'Cycle / Initial'
GROUP BY month
ORDER BY month;

-- Q07 - Critical Violations by Category
SELECT c.category,
       COUNT(*) AS total_violations,
       SUM(CASE WHEN v.critical_flag = 1
       THEN 1 ELSE 0 END) AS critical_count,
       SUM(CASE WHEN v.critical_flag = 0
       THEN 1 ELSE 0 END) AS noncritical_count,
       ROUND(100.0 * SUM(v.critical_flag)
       / COUNT(*), 2) AS critical_pct
FROM violations v
JOIN violation_codes c
ON v.violation_code = c.violation_code
GROUP BY c.category
ORDER BY critical_pct DESC;

-- Q08 - Four Table INNER JOIN
SELECT e.name, e.borough, i.inspection_date,
       i.score, c.description, v.critical_flag
FROM establishments e
INNER JOIN inspections i ON e.est_id = i.est_id
INNER JOIN violations v ON i.inspection_id = v.inspection_id
INNER JOIN violation_codes c
ON v.violation_code = c.violation_code
WHERE v.critical_flag = 1
ORDER BY i.score DESC, v.violation_id
LIMIT 10;

-- Q09 - LEFT JOIN Never Inspected
SELECT e.est_id, e.name, e.borough
FROM establishments e
LEFT JOIN inspections i ON e.est_id = i.est_id
WHERE i.inspection_id IS NULL
ORDER BY e.est_id;

-- Q10 - RIGHT JOIN No Initial Inspection in 2025
SELECT e.borough,
       COUNT(*) AS establishments_without_initial
FROM inspections i
RIGHT JOIN establishments e
ON i.est_id = e.est_id
AND i.year = 2025
AND i.inspection_type = 'Cycle / Initial'
WHERE i.inspection_id IS NULL
GROUP BY e.borough
ORDER BY establishments_without_initial DESC;

-- Q11 - Join Fan Out and Correction
SELECT COUNT(*) AS joined_rows,
       COUNT(DISTINCT i.inspection_id) AS actual_inspections
FROM inspections i
INNER JOIN violations v
ON i.inspection_id = v.inspection_id;

-- Q12 - Repeat Offenders by Borough
WITH repeat_offenders AS (
    SELECT est_id,
           COUNT(*) AS bad_inspections
    FROM inspections
    WHERE inspection_type = 'Cycle / Initial'
    AND score >= 28
    GROUP BY est_id
    HAVING COUNT(*) >= 2
)
SELECT e.borough,
       COUNT(*) AS repeat_offenders,
       SUM(r.bad_inspections) AS total_bad_inspections
FROM repeat_offenders r
JOIN establishments e ON r.est_id = e.est_id
GROUP BY e.borough
ORDER BY repeat_offenders DESC;

-- Q13 - Repeat Offender Watchlist
WITH initial_visits AS (
    SELECT est_id,
           COUNT(*) AS total_visits,
           AVG(score) AS avg_score,
           SUM(CASE WHEN score >= 28
           THEN 1 ELSE 0 END) AS bad_visits
    FROM inspections
    WHERE inspection_type = 'Cycle / Initial'
    GROUP BY est_id
),
watchlist AS (
    SELECT *
    FROM initial_visits
    WHERE bad_visits >= 2
)
SELECT e.est_id, e.name, e.borough,
       w.total_visits, w.bad_visits,
       ROUND(w.avg_score, 2) AS avg_score
FROM watchlist w
JOIN establishments e ON w.est_id = e.est_id
ORDER BY w.bad_visits DESC,
         w.avg_score DESC, e.est_id
LIMIT 20;

-- Q14 - Worst Establishments per Borough
WITH ranked AS (
    SELECT e.borough, e.est_id, e.name,
           COUNT(*) AS visits,
           ROUND(AVG(i.score), 2) AS avg_score,
           ROW_NUMBER() OVER (
               PARTITION BY e.borough
               ORDER BY AVG(i.score) DESC, e.est_id
           ) AS rn
    FROM establishments e
    JOIN inspections i ON e.est_id = i.est_id
    WHERE i.inspection_type = 'Cycle / Initial'
    GROUP BY e.borough, e.est_id, e.name
    HAVING COUNT(*) >= 2
)
SELECT *
FROM ranked
WHERE rn <= 3
ORDER BY borough, rn;

-- Q15 - RANK and DENSE_RANK
SELECT inspection_id, est_id, score,
       RANK() OVER (
           ORDER BY score DESC
       ) AS score_rank,
       DENSE_RANK() OVER (
           ORDER BY score DESC
       ) AS dense_rank
FROM inspections
WHERE inspection_type = 'Cycle / Initial'
ORDER BY score DESC, inspection_id
LIMIT 15;

-- Q16 - Risk Quartiles using NTILE
WITH quartiles AS (
    SELECT inspection_id, score,
           NTILE(4) OVER (
               ORDER BY score DESC, inspection_id
           ) AS risk_quartile
    FROM inspections
    WHERE inspection_type = 'Cycle / Initial'
)
SELECT risk_quartile,
       COUNT(*) AS visits,
       MIN(score) AS min_score,
       MAX(score) AS max_score,
       ROUND(AVG(score), 2) AS avg_score
FROM quartiles
GROUP BY risk_quartile
ORDER BY risk_quartile;

-- Q17 - Running Total of Inspections
WITH monthly AS (
    SELECT year, month, COUNT(*) AS visits
    FROM inspections
    GROUP BY year, month
)
SELECT year, month, visits,
       SUM(visits) OVER (
           ORDER BY year, month
           ROWS BETWEEN UNBOUNDED PRECEDING
           AND CURRENT ROW
       ) AS cumulative_visits
FROM monthly
ORDER BY year, month;

-- Q18 - Score Change using LAG
WITH previous_scores AS (
    SELECT est_id, inspection_id,
           inspection_date, score,
           LAG(score) OVER (
               PARTITION BY est_id
               ORDER BY inspection_date, inspection_id
           ) AS previous_score
    FROM inspections
)
SELECT est_id, inspection_date, score,
       previous_score,
       score - previous_score AS score_change
FROM previous_scores
WHERE previous_score IS NOT NULL
ORDER BY score_change DESC, inspection_id
LIMIT 15;

-- Q19 - Inspector Priority Top 20
WITH recent_inspections AS (
    SELECT est_id, score,
           ROW_NUMBER() OVER (
               PARTITION BY est_id
               ORDER BY inspection_date DESC,
                        inspection_id DESC
           ) AS rn
    FROM inspections
    WHERE inspection_type = 'Cycle / Initial'
),
recent_average AS (
    SELECT est_id,
           COUNT(*) AS recent_visits,
           AVG(score) AS recent_avg
    FROM recent_inspections
    WHERE rn <= 2
    GROUP BY est_id
),
closure_history AS (
    SELECT est_id,
           MAX(CASE WHEN LOWER(TRIM(action)) = 'closed by doh'
           THEN 1 ELSE 0 END) AS past_closure
    FROM inspections
    GROUP BY est_id
),
priority AS (
    SELECT e.est_id, e.name, e.borough,
           r.recent_visits,
           ROUND(r.recent_avg, 2) AS recent_avg,
           COALESCE(c.past_closure, 0) AS past_closure,
           ROUND(r.recent_avg +
           10 * COALESCE(c.past_closure, 0), 2)
           AS priority_score
    FROM recent_average r
    JOIN establishments e ON r.est_id = e.est_id
    LEFT JOIN closure_history c ON r.est_id = c.est_id
)
SELECT ROW_NUMBER() OVER (
           ORDER BY priority_score DESC, est_id
       ) AS priority_rank,
       *
FROM priority
ORDER BY priority_rank
LIMIT 20;

-- Q20 - Follow-up within 60 days
WITH eligible AS (
 SELECT inspection_id, est_id, inspection_date FROM inspections
 WHERE inspection_type='Cycle / Initial' AND score>=14 AND inspection_date <= '2025-11-01'
), matched AS (
 SELECT a.inspection_id, MAX(CASE WHEN b.inspection_id IS NOT NULL THEN 1 ELSE 0 END) AS followed
 FROM eligible a LEFT JOIN inspections b ON a.est_id=b.est_id AND b.inspection_type='Cycle / Re-inspection'
 AND b.inspection_date>a.inspection_date AND julianday(b.inspection_date)-julianday(a.inspection_date)<=60
 GROUP BY a.inspection_id
) SELECT COUNT(*) AS eligible, SUM(followed) AS followed, COUNT(*)-SUM(followed) AS gap FROM matched;