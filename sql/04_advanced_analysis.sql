-- ============================================================
-- 04. Advanced analysis — quality, readmission risk & benchmarking
--     CTEs, window functions (RANK, ROW_NUMBER, NTILE), conditional aggregation
-- ============================================================
USE healthcare_analytics;

-- ------------------------------------------------------------
-- A1. Do star ratings reflect readmission performance?
-- Problem: validate whether patients can trust the star rating
-- ------------------------------------------------------------
SELECT h.hospital_overall_rating                                         AS star_rating,
       COUNT(*)                                                          AS hospitals,
       ROUND(AVG(u.score), 2)                                            AS avg_hospital_wide_readmission_pct,
       ROUND(100 * AVG(u.compared_to_national LIKE 'Worse%'), 1)         AS pct_worse_than_national,
       ROUND(100 * AVG(u.compared_to_national LIKE 'Better%'), 1)        AS pct_better_than_national
FROM hospital_general_information h
JOIN unplanned_hospital_visits u
  ON h.facility_id = u.facility_id AND u.measure_id = 'READM_30_HOSP_WIDE'
WHERE h.hospital_overall_rating IS NOT NULL AND u.score IS NOT NULL
GROUP BY h.hospital_overall_rating
ORDER BY star_rating;

-- ------------------------------------------------------------
-- A2. State quality league table
-- Problem: where are high-quality hospitals concentrated? (states with 20+ rated hospitals)
-- ------------------------------------------------------------
WITH state_quality AS (
    SELECT state,
           COUNT(hospital_overall_rating)                                 AS rated_hospitals,
           ROUND(AVG(hospital_overall_rating), 2)                         AS avg_stars,
           ROUND(100 * SUM(hospital_overall_rating >= 4)
                 / COUNT(hospital_overall_rating), 1)                     AS pct_4_5_star
    FROM hospital_general_information
    GROUP BY state
    HAVING COUNT(hospital_overall_rating) >= 20
)
SELECT RANK() OVER (ORDER BY pct_4_5_star DESC) AS state_rank,
       state, rated_hospitals, avg_stars, pct_4_5_star
FROM state_quality
ORDER BY state_rank;

-- ------------------------------------------------------------
-- A3. Readmission watch-list
-- Problem: hospitals worse than the national rate on 2+ readmission measures
-- ------------------------------------------------------------
SELECT h.facility_name, h.city, h.state, h.hospital_overall_rating AS stars,
       COUNT(*)                                       AS measures_worse_than_national,
       GROUP_CONCAT(u.measure_id ORDER BY u.measure_id SEPARATOR ', ') AS which_measures
FROM unplanned_hospital_visits u
JOIN hospital_general_information h ON u.facility_id = h.facility_id
WHERE u.measure_id LIKE 'READM%'
  AND u.compared_to_national LIKE 'Worse%'
GROUP BY h.facility_id, h.facility_name, h.city, h.state, h.hospital_overall_rating
HAVING COUNT(*) >= 2
ORDER BY measures_worse_than_national DESC, h.facility_name;

-- Summary of the watch-list size
SELECT COUNT(*) AS hospitals_on_watchlist
FROM (
    SELECT facility_id
    FROM unplanned_hospital_visits
    WHERE measure_id LIKE 'READM%' AND compared_to_national LIKE 'Worse%'
    GROUP BY facility_id
    HAVING COUNT(*) >= 2
) w;

-- ------------------------------------------------------------
-- A4. Ownership model vs quality
-- Problem: do non-profit, government or for-profit hospitals score better?
-- ------------------------------------------------------------
SELECT CASE
         WHEN hospital_ownership LIKE 'Voluntary non-profit%' THEN 'Non-profit'
         WHEN hospital_ownership LIKE 'Government%'           THEN 'Government'
         WHEN hospital_ownership IN ('Proprietary', 'Physician') THEN 'For-profit'
         ELSE 'Other (DoD / Tribal)' END                           AS ownership_group,
       COUNT(*)                                                    AS hospitals,
       COUNT(hospital_overall_rating)                              AS rated,
       ROUND(AVG(hospital_overall_rating), 2)                      AS avg_stars,
       ROUND(100 * SUM(hospital_overall_rating = 5)
             / COUNT(hospital_overall_rating), 1)                  AS pct_5_star
FROM hospital_general_information
GROUP BY ownership_group
ORDER BY avg_stars DESC;

-- ------------------------------------------------------------
-- A5. Best hospital in each state for hospital-wide readmission
-- Problem: a "best local option" list; ROW_NUMBER picks one per state
-- (only hospitals with 500+ eligible discharges, to avoid tiny samples; 15 best states shown)
-- ------------------------------------------------------------
WITH ranked AS (
    SELECT h.state, h.facility_name, h.city, u.score, u.denominator,
           ROW_NUMBER() OVER (PARTITION BY h.state ORDER BY u.score, u.denominator DESC) AS rn
    FROM unplanned_hospital_visits u
    JOIN hospital_general_information h ON u.facility_id = h.facility_id
    WHERE u.measure_id = 'READM_30_HOSP_WIDE'
      AND u.score IS NOT NULL
      AND u.denominator >= 500
)
SELECT state, facility_name, city, score AS readmission_rate_pct, denominator AS discharges
FROM ranked
WHERE rn = 1
ORDER BY readmission_rate_pct
LIMIT 15;

-- ------------------------------------------------------------
-- A6. Readmission quartiles vs star rating (NTILE)
-- Problem: are hospitals in the worst readmission quartile also lower rated?
-- ------------------------------------------------------------
WITH q AS (
    SELECT h.facility_id, h.hospital_overall_rating, u.score,
           NTILE(4) OVER (ORDER BY u.score) AS readmission_quartile   -- 1 = lowest (best) rates
    FROM unplanned_hospital_visits u
    JOIN hospital_general_information h ON u.facility_id = h.facility_id
    WHERE u.measure_id = 'READM_30_HOSP_WIDE' AND u.score IS NOT NULL
)
SELECT readmission_quartile,
       COUNT(*)                               AS hospitals,
       ROUND(MIN(score), 1)                   AS min_rate,
       ROUND(MAX(score), 1)                   AS max_rate,
       ROUND(AVG(hospital_overall_rating), 2) AS avg_stars
FROM q
GROUP BY readmission_quartile
ORDER BY readmission_quartile;

-- ------------------------------------------------------------
-- A7. Emergency services vs quality
-- ------------------------------------------------------------
SELECT emergency_services,
       COUNT(*)                                     AS hospitals,
       ROUND(100 * AVG(hospital_overall_rating IS NOT NULL), 1) AS pct_rated,
       ROUND(AVG(hospital_overall_rating), 2)       AS avg_stars
FROM hospital_general_information
GROUP BY emergency_services;

-- ------------------------------------------------------------
-- A8. Composite quality score & national / state ranking
-- Problem: one comparable score per hospital across mortality, safety and readmission:
--          (measures better - measures worse) / measures reported
-- ------------------------------------------------------------
WITH scores AS (
    SELECT facility_id, facility_name, city, state, hospital_overall_rating AS stars,
           COALESCE(count_of_mort_measures_better, 0) + COALESCE(count_of_safety_measures_better, 0)
             + COALESCE(count_of_readm_measures_better, 0)                     AS better,
           COALESCE(count_of_mort_measures_worse, 0) + COALESCE(count_of_safety_measures_worse, 0)
             + COALESCE(count_of_readm_measures_worse, 0)                      AS worse,
           COALESCE(count_of_facility_mort_measures, 0) + COALESCE(count_of_facility_safety_measures, 0)
             + COALESCE(count_of_facility_readm_measures, 0)                   AS reported
    FROM hospital_general_information
),
ranked AS (
    SELECT *,
           ROUND((better - worse) / reported, 3)                               AS quality_score,
           DENSE_RANK() OVER (ORDER BY (better - worse) / reported DESC)        AS national_rank,
           DENSE_RANK() OVER (PARTITION BY state
                              ORDER BY (better - worse) / reported DESC)        AS state_rank
    FROM scores
    WHERE reported >= 20                -- enough measures for a fair comparison
)
SELECT national_rank, state_rank, facility_name, city, state, stars,
       better, worse, reported, quality_score
FROM ranked
WHERE national_rank <= 5
ORDER BY national_rank, facility_name;

-- ------------------------------------------------------------
-- A9. Hospital age cohort vs rating
-- ------------------------------------------------------------
SELECT CASE WHEN YEAR(CURDATE()) - year_of_start >= 60 THEN '60+ years'
            WHEN YEAR(CURDATE()) - year_of_start >= 40 THEN '40-59 years'
            ELSE 'Under 40 years' END                AS age_cohort,
       COUNT(*)                                       AS hospitals,
       ROUND(AVG(hospital_overall_rating), 2)         AS avg_stars
FROM hospital_general_information
GROUP BY age_cohort
ORDER BY age_cohort;
