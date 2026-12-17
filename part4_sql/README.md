# FoodSafety Insights — Part 4
Run the notebook from this folder (or its parent) with Python, pandas, numpy and SQLite >=3.39. It recreates an in-memory database from schema and loads the four cleaned CSVs in foreign-key order. No uploads required.

Data preparation: stripped whitespace, removed duplicate IDs and duplicate visits, excluded invalid dates and orphan records, normalized violation codes before filtering, mapped borough aliases and ZIP fallback, standardized cuisines using Part 3 aliases and fuzzy matching, repaired invalid scores using violation points (zero if no linked violation), normalized grades and critical flags, added year/month and score bands. Plausible original scores retained. Duplicate visits were checked before inspection type normalization. Critical flags use recorded values with code-master fallback. Fuzzy cuisine mapping and zero-score imputation are limitations. 

Schema: primary and foreign keys, CHECK constraints and foreign-key indexes. INNER JOIN returns matched rows; LEFT JOIN retains uninspected establishments; RIGHT JOIN retains establishments lacking 2025 initial visits (filters in ON). Q11 counts distinct inspections with violations, not all visits. Q14 requires two visits to avoid single-visit rankings; window filtering uses outer queries. Q15 shows rank gaps for ties. Q19 averages latest two available initial scores (one if only one exists), plus 10 for any closure; unvalidated rule. Percentages use 100.0 to avoid integer truncation. Q20 uses SQLite julianday; MySQL equivalent is DATEDIFF(b.inspection_date,a.inspection_date). MySQL not tested.

## Task 10 - SQLite vs MySQL Dialect Comparison

| Feature | SQLite | MySQL |
|---|---|---|
| Date extraction | strftime() | YEAR(), MONTH() |
| Integer division | Integer / integer truncates | DIV truncates; / returns decimal |
| Reserved identifiers | Double quotes | Backticks |
| RIGHT JOIN | Supported from 3.39 | Supported |
| Foreign keys | PRAGMA foreign_keys = ON | InnoDB enforces foreign keys by default |
| Window functions | Supported from 3.25 | Supported in MySQL 8.0+ |
| CTE | WITH clause | WITH clause in MySQL 8.0+ |

### Compatibility Notes

- All queries were executed using SQLite 3.45.1.
- MySQL compatibility is discussed but not tested.
- Year and month are stored as integer columns.
- Percentage calculations use 100.0 to avoid integer truncation.
- RIGHT JOIN can also be rewritten as a reversed LEFT JOIN.
- PRAGMA commands are SQLite-specific.

## Task 11 — Commissioner briefing
1. 31,739 inspections; 21,288 initial visits averaged 13.41 points (higher is worse).
2. Highest known borough C-band rate: Westbrook, 13.17% (Q05). Unknown geography is not a borough.
3. June–September shows elevated C-band rates (Q06); prioritize seasonal coverage.
4. Temperature control recorded 14,196 critical flags (Q07); target training.
5. 518 repeat offenders (Q12); past poor scores are a risk signal, not a validated forecast.
6. Review the top 20 in Q19; the first is Golden Owl (75.5 points).
7. 2,346 establishments had no 2025 cycle initial visit (Q10); 872 eligible poor visits lacked a recorded reinspection within 60 days (Q20).
8. Synthetic data; associations are not causal. Closure bonus is judgment-based; overlapping initial visits can share a follow-up. Missing visits are not proof of noncompliance.

## Cross-check
```
               Metric          SQL       Pandas  Match
  Initial Inspections 21288.000000 21288.000000   True
Average Initial Score    13.411499    13.411499   True
     Repeat Offenders   518.000000   518.000000   True
```

## AI disclosure
ChatGPT assisted with code, debugging, review and documentation.


### Q01 - Worst Initial Inspections
```sql
SELECT inspection_id, est_id, inspection_date,
       score AS inspection_score
FROM inspections
WHERE inspection_type = 'Cycle / Initial'
ORDER BY score DESC, inspection_id
LIMIT 10;
```
```
inspection_id   est_id inspection_date  inspection_score
      4012356 61795549      2023-07-23                76
      4003856 37679704      2022-06-03                73
      4011723 73255584      2023-06-22                73
      4021945 47829552      2024-09-28                73
      4011495 16712673      2023-06-11                72
      4013585 96954542      2023-09-12                72
      4004109 64750149      2022-06-12                71
      4005085 84388590      2022-07-16                71
      4011907 80213515      2023-07-01                71
      4012249 87997436      2023-07-18                71
```

### Q02 - Distinct Grades by Inspection Type
```sql
SELECT DISTINCT inspection_type, grade
FROM inspections
ORDER BY inspection_type, grade;
```
```
      inspection_type grade
      Cycle / Initial  None
      Cycle / Initial     A
      Cycle / Initial     Z
Cycle / Re-inspection  None
Cycle / Re-inspection     A
Cycle / Re-inspection     B
Cycle / Re-inspection     C
 Pre-permit / Initial  None
 Pre-permit / Initial     N
```

### Q03 - Establishments in Harbor Heights
```sql
SELECT est_id, name, borough, cuisine
FROM establishments
WHERE borough = 'Harbor Heights'
ORDER BY name, est_id
LIMIT 10;
```
```
  est_id                name        borough        cuisine
32901642    AMBER MILL GRILL Harbor Heights  Fried Chicken
56981699    AMBER OLIVE CAFE Harbor Heights     Coffee/Tea
88500045        Amber Cinder Harbor Heights        Burgers
58793739 Amber Crown Kitchen Harbor Heights Latin American
27603629          Amber Door Harbor Heights Latin American
61696895        Amber Garden Harbor Heights       American
50766960  Amber Garden House Harbor Heights         French
28391806           Amber Hen Harbor Heights     Coffee/Tea
21298119    Amber Hen Eatery Harbor Heights         French
87368956    Amber Heron Cafe Harbor Heights  Mediterranean
```

### Q04 - Average Score by Cuisine
```sql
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
```
```
         cuisine  visits  avg_score
         seafood     614      18.46
   sushi/raw bar     546      17.65
   fried chicken    1022      17.22
         unknown     143      16.85
        barbecue     248      16.40
eastern european     164      15.85
        peruvian     107      15.16
        armenian      41      14.78
       caribbean     347      14.59
 sandwiches/deli    1495      14.58
```

### Q05 - Score Bands by Borough
```sql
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
```
```
       borough  total_visits  band_a  band_b  band_c  c_pct
     Westbrook          3281    2046     803     432  13.17
Harbor Heights          5154    3109    1379     666  12.92
     Southgate          4412    2619    1234     559  12.67
    Northfield          4669    2828    1267     574  12.29
   Old Quarter          3755    2376     960     419  11.16
       Unknown            17      12       5       0   0.00
```

### Q06 - Monthly Seasonality
```sql
SELECT month,
       COUNT(*) AS visits,
       ROUND(AVG(score), 2) AS avg_score,
       ROUND(100.0 * SUM(CASE WHEN score >= 28
       THEN 1 ELSE 0 END) / COUNT(*), 2) AS c_pct
FROM inspections
WHERE inspection_type = 'Cycle / Initial'
GROUP BY month
ORDER BY month;
```
```
 month  visits  avg_score  c_pct
     1    1545      12.39  10.87
     2    1563      12.12   9.72
     3    1803      12.32  10.98
     4    1709      12.46  10.36
     5    1769      12.39  10.68
     6    1779      15.31  16.36
     7    1947      15.26  16.08
     8    1926      15.33  15.42
     9    2035      14.98  15.33
    10    1981      12.71  11.46
    11    1816      12.04   8.87
    12    1415      12.70  11.66
```

### Q07 - Critical Violations by Category
```sql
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
```
```
                 category  total_violations  critical_count  noncritical_count  critical_pct
                Chemicals              1629            1629                  0        100.00
      Temperature control             17261           14196               3065         82.24
      Cross-contamination             13964            9963               4001         71.35
         Personal hygiene             14004            8979               5025         64.12
                    Pests             11877            7493               4384         63.09
Food source and labelling             11604            4415               7189         38.05
 Facility and maintenance             22538            1698              20840          7.53
            Documentation              8575               0               8575          0.00
```

### Q08 - Four Table INNER JOIN
```sql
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
```
```
            name    borough inspection_date  score                               description  critical_flag
Sunny Basil Cafe  Southgate      2023-07-23     76     Food not protected from contamination              1
     Humble Mill Northfield      2025-01-19     76    Hand-wash station lacks soap or towels              1
     Humble Mill Northfield      2025-01-19     76   Workers not washing hands when required              1
     Humble Mill Northfield      2025-01-19     76        Food-contact surface not sanitised              1
     Humble Mill Northfield      2025-01-19     76     Food not protected from contamination              1
     Humble Mill Northfield      2025-01-19     76                          Evidence of mice              1
     Humble Mill Northfield      2025-01-19     76 Raw and ready-to-eat food stored together              1
     Humble Mill Northfield      2025-01-19     76          Evidence of cockroaches or flies              1
Sunny Basil Cafe  Southgate      2023-07-23     76          Evidence of cockroaches or flies              1
     Humble Mill Northfield      2025-01-19     76     Cold food held above safe temperature              1
```

### Q09 - LEFT JOIN Never Inspected
```sql
SELECT e.est_id, e.name, e.borough
FROM establishments e
LEFT JOIN inspections i ON e.est_id = i.est_id
WHERE i.inspection_id IS NULL
ORDER BY e.est_id;
```
```
  est_id              name    borough
18824282   Old Cinder & Co Northfield
81710051 Twin Ridge Bistro  Southgate
98176959   Cozy Acorn Cafe Northfield
```

### Q10 - RIGHT JOIN No Initial Inspection in 2025
```sql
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
```
```
       borough  establishments_without_initial
Harbor Heights                             572
    Northfield                             511
     Southgate                             492
   Old Quarter                             419
     Westbrook                             351
       Unknown                               1
```

### Q11 - Join Fan Out and Correction
```sql
SELECT COUNT(*) AS joined_rows,
       COUNT(DISTINCT i.inspection_id) AS actual_inspections
FROM inspections i
INNER JOIN violations v
ON i.inspection_id = v.inspection_id;
```
```
 joined_rows  actual_inspections
      101452               27055
```

### Q12 - Repeat Offenders by Borough
```sql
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
```
```
       borough  repeat_offenders  total_bad_inspections
Harbor Heights               131                    303
     Southgate               113                    249
    Northfield               104                    234
     Westbrook                91                    210
   Old Quarter                79                    178
```

### Q13 - Repeat Offender Watchlist
```sql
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
```
```
  est_id                    name        borough  total_visits  bad_visits  avg_score
51169233              Happy Pier    Old Quarter             4           4      54.50
47527031            Blue Sparrow      Westbrook             4           4      52.25
36768418    Hidden Cellar Bistro Harbor Heights             4           4      51.00
49488702         Crisp Mill Cafe      Westbrook             4           4      49.75
64750149           Salty Terrace Harbor Heights             4           4      48.25
98735531     Cozy Cellar Kitchen Harbor Heights             4           4      47.50
41237562        Humble Owl House     Northfield             4           4      46.75
21521486       Humble Bison & Co      Southgate             4           4      46.25
59766529             Willow Pier      Southgate             4           4      45.50
23096485               DailyWrap Harbor Heights             4           4      41.25
66276225             Green Alley      Westbrook             4           4      41.00
56153042       Crimson Cart & Co      Westbrook             5           4      39.40
93394449     Hidden Hearth House Harbor Heights             4           4      38.50
56619405        Wandering Clover     Northfield             4           4      37.75
28855061       Amber Window Cafe      Southgate             4           4      35.50
32885492   Harvest Bridge Bistro     Northfield             4           4      34.00
62872507     Morning Cellar Cafe     Northfield             3           3      64.33
76085793     Windy Meadow Bistro Harbor Heights             3           3      63.67
30287661        Iron Plum Bistro Harbor Heights             3           3      53.33
40229470 Morning Sparrow Kitchen Harbor Heights             4           3      53.00
```

### Q14 - Worst Establishments per Borough
```sql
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
```
```
       borough   est_id                name  visits  avg_score  rn
Harbor Heights 76085793 Windy Meadow Bistro       3      63.67   1
Harbor Heights 74921543           Brisk Fox       2      54.00   2
Harbor Heights 30287661    Iron Plum Bistro       3      53.33   3
    Northfield 62872507 Morning Cellar Cafe       3      64.33   1
    Northfield 36994763            PureWrap       2      56.50   2
    Northfield 47829552           Salt Fork       3      53.00   3
   Old Quarter 51169233          Happy Pier       4      54.50   1
   Old Quarter 19976779  Urban Heron Eatery       3      48.67   2
   Old Quarter 28278315          Golden Owl       4      47.50   3
     Southgate 78158829        Gentle Heron       2      51.50   1
     Southgate 13223904    Grand Fox Eatery       3      51.33   2
     Southgate 60297387  Harvest Lark House       4      48.00   3
       Unknown 53593770  Smoky Otter Bistro       4      15.25   1
       Unknown 84725665      Red Table Cafe       4      14.50   2
       Unknown 36983263   Daily Dune Eatery       3      13.67   3
     Westbrook 95302175       Sweet Terrace       2      57.50   1
     Westbrook 47527031        Blue Sparrow       4      52.25   2
     Westbrook 49394168   Windy Dune Eatery       2      50.50   3
```

### Q15 - RANK and DENSE_RANK
```sql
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
```
```
inspection_id   est_id  score  score_rank  dense_rank
      4012356 61795549     76           1           1
      4003856 37679704     73           2           2
      4011723 73255584     73           2           2
      4021945 47829552     73           2           2
      4011495 16712673     72           5           3
      4013585 96954542     72           5           3
      4004109 64750149     71           7           4
      4005085 84388590     71           7           4
      4011907 80213515     71           7           4
      4012249 87997436     71           7           4
      4014052 78446303     71           7           4
      4022130 20733607     71           7           4
      4030297 94080283     71           7           4
      4001751 31065390     70          14           5
      4008922 92920910     70          14           5
```

### Q16 - Risk Quartiles using NTILE
```sql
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
```
```
 risk_quartile  visits  min_score  max_score  avg_score
             1    5322         19         76      31.15
             2    5322         10         19      14.24
             3    5322          4         10       7.07
             4    5322          0          4       1.19
```

### Q17 - Running Total of Inspections
```sql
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
```
```
 year  month  visits  cumulative_visits
 2022      1     545                545
 2022      2     671               1216
 2022      3     858               2074
 2022      4     866               2940
 2022      5     857               3797
 2022      6     794               4591
 2022      7     966               5557
 2022      8     888               6445
 2022      9     899               7344
 2022     10     904               8248
 2022     11     857               9105
 2022     12     376               9481
 2023      1     277               9758
 2023      2     275              10033
 2023      3     393              10426
 2023      4     391              10817
 2023      5     507              11324
 2023      6     569              11893
 2023      7     635              12528
 2023      8     725              13253
 2023      9     802              14055
 2023     10     788              14843
 2023     11     666              15509
 2023     12     681              16190
 2024      1     673              16863
 2024      2     628              17491
 2024      3     664              18155
 2024      4     586              18741
 2024      5     580              19321
 2024      6     636              19957
 2024      7     639              20596
 2024      8     689              21285
 2024      9     704              21989
 2024     10     681              22670
 2024     11     631              23301
 2024     12     606              23907
 2025      1     636              24543
 2025      2     633              25176
 2025      3     707              25883
 2025      4     625              26508
 2025      5     673              27181
 2025      6     656              27837
 2025      7     704              28541
 2025      8     729              29270
 2025      9     730              30000
 2025     10     650              30650
 2025     11     540              31190
 2025     12     549              31739
```

### Q18 - Score Change using LAG
```sql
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
```
```
  est_id inspection_date  score  previous_score  score_change
26044661      2025-05-27     69               0            69
29103073      2022-11-18     68               0            68
32727894      2023-06-20     68               0            68
19203121      2025-08-05     68               0            68
49955902      2025-12-22     67               0            67
18060662      2023-02-24     68               2            66
56153042      2023-05-06     66               0            66
16052010      2023-06-17     66               0            66
80213515      2023-07-01     71               5            66
87997436      2023-07-18     71               5            66
49394168      2023-11-01     66               0            66
38958233      2024-09-02     66               0            66
94080283      2025-10-14     71               5            66
57240051      2023-10-08     65               0            65
28455954      2024-07-24     66               2            64
```

### Q19 - Inspector Priority Top 20
```sql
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
```
```
 priority_rank   est_id                   name        borough  recent_visits  recent_avg  past_closure  priority_score
             1 28278315             Golden Owl    Old Quarter              2        65.5             1            75.5
             2 47829552              Salt Fork     Northfield              2        64.5             1            74.5
             3 76085793    Windy Meadow Bistro Harbor Heights              2        64.5             1            74.5
             4 52085333         Wandering Dune    Old Quarter              2        64.0             1            74.0
             5 79458918            Coral Crown    Old Quarter              2        64.0             1            74.0
             6 62872507    Morning Cellar Cafe     Northfield              2        63.5             1            73.5
             7 30287661       Iron Plum Bistro Harbor Heights              2        63.0             1            73.0
             8 36176679              Zesty Key     Northfield              1        63.0             1            73.0
             9 14526350            Sleepy Cart     Northfield              1        61.0             1            71.0
            10 60297387     Harvest Lark House      Southgate              2        60.5             1            70.5
            11 75774851 Crimson Cellar Kitchen Harbor Heights              2        60.0             1            70.0
            12 80402163   Evening Acorn Eatery      Westbrook              2        59.0             1            69.0
            13 50443882      Green Pearl House      Westbrook              1        58.0             1            68.0
            14 57382849    Zesty Pantry Eatery Harbor Heights              2        57.5             1            67.5
            15 95302175          Sweet Terrace      Westbrook              2        57.5             1            67.5
            16 49156973    Humble Pepper House Harbor Heights              1        67.0             0            67.0
            17 22780476       VELVET OWL HOUSE      Westbrook              2        56.5             1            66.5
            18 36994763               PureWrap     Northfield              2        56.5             1            66.5
            19 86302787          Lantern Ridge Harbor Heights              2        65.0             0            65.0
            20 20487394            Sweet Basil Harbor Heights              2        54.5             1            64.5
```

### Q20 - Follow-up within 60 days
```sql
WITH eligible AS (
 SELECT inspection_id, est_id, inspection_date FROM inspections
 WHERE inspection_type='Cycle / Initial' AND score>=14 AND inspection_date <= '2025-11-01'
), matched AS (
 SELECT a.inspection_id, MAX(CASE WHEN b.inspection_id IS NOT NULL THEN 1 ELSE 0 END) AS followed
 FROM eligible a LEFT JOIN inspections b ON a.est_id=b.est_id AND b.inspection_type='Cycle / Re-inspection'
 AND b.inspection_date>a.inspection_date AND julianday(b.inspection_date)-julianday(a.inspection_date)<=60
 GROUP BY a.inspection_id
) SELECT COUNT(*) AS eligible, SUM(followed) AS followed, COUNT(*)-SUM(followed) AS gap FROM matched;
```
```
 eligible  followed  gap
     8024      7152  872
```
# FoodSafety Insights

Restaurant Inspection Intelligence

## Project Navigation

- [Main Project](../README.md)
- [Part 1](../part1_python_foundations/)
- [Part 2](../part2_numpy_pandas/)
- [Part 3](../part3_visualization_eda/)
