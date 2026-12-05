-- ============================================================
-- 02. Hospital overview KPIs (KPI 1.1 – 1.7)
-- ============================================================
USE healthcare_analytics;

-- KPI 1.1  Hospitals by state (top 10) and by city
SELECT state, COUNT(*) AS hospitals,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_us
FROM hospital_general_information
GROUP BY state
ORDER BY hospitals DESC
LIMIT 10;

SELECT state, county_name, city, COUNT(*) AS hospitals
FROM hospital_general_information
GROUP BY state, county_name, city
ORDER BY hospitals DESC
LIMIT 10;

-- KPI 1.2  Hospitals by type and ownership
SELECT hospital_type, hospital_ownership, COUNT(*) AS hospitals
FROM hospital_general_information
GROUP BY hospital_type, hospital_ownership
ORDER BY hospital_type, hospitals DESC;

-- KPI 1.3  Emergency services coverage
SELECT emergency_services, COUNT(*) AS hospitals,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM hospital_general_information
GROUP BY emergency_services;

-- KPI 1.4  Star-rating distribution (1 = worst, 5 = best)
SELECT COALESCE(CAST(hospital_overall_rating AS CHAR), 'Not rated') AS star_rating,
       COUNT(*) AS hospitals,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM hospital_general_information
GROUP BY hospital_overall_rating
ORDER BY hospital_overall_rating;

-- KPI 1.5  Quality performance vs national benchmark, by quality group
-- (share of each group's measures that were better / no different / worse than the US average)
SELECT 'Mortality' AS quality_group,
       SUM(count_of_mort_measures_better)       AS better,
       SUM(count_of_mort_measures_no_different) AS no_different,
       SUM(count_of_mort_measures_worse)        AS worse,
       ROUND(100 * SUM(count_of_mort_measures_better) / SUM(count_of_facility_mort_measures), 1) AS pct_better,
       ROUND(100 * SUM(count_of_mort_measures_worse)  / SUM(count_of_facility_mort_measures), 1) AS pct_worse
FROM hospital_general_information
UNION ALL
SELECT 'Safety of care',
       SUM(count_of_safety_measures_better), SUM(count_of_safety_measures_no_different),
       SUM(count_of_safety_measures_worse),
       ROUND(100 * SUM(count_of_safety_measures_better) / SUM(count_of_facility_safety_measures), 1),
       ROUND(100 * SUM(count_of_safety_measures_worse)  / SUM(count_of_facility_safety_measures), 1)
FROM hospital_general_information
UNION ALL
SELECT 'Readmission',
       SUM(count_of_readm_measures_better), SUM(count_of_readm_measures_no_different),
       SUM(count_of_readm_measures_worse),
       ROUND(100 * SUM(count_of_readm_measures_better) / SUM(count_of_facility_readm_measures), 1),
       ROUND(100 * SUM(count_of_readm_measures_worse)  / SUM(count_of_facility_readm_measures), 1)
FROM hospital_general_information;

-- KPI 1.6  Years in service, by hospital type
SELECT hospital_type,
       COUNT(*)                                       AS hospitals,
       ROUND(AVG(YEAR(CURDATE()) - year_of_start), 1) AS avg_years_in_service,
       MAX(YEAR(CURDATE()) - year_of_start)           AS oldest_years
FROM hospital_general_information
GROUP BY hospital_type
ORDER BY avg_years_in_service DESC;

-- KPI 1.7  Calendar view: hospitals opened by decade and financial quarter (Apr–Mar year)
WITH calendar AS (
    SELECT facility_id,
           MAKEDATE(year_of_start, 1) + INTERVAL (month_of_start - 1) MONTH AS start_date
    FROM hospital_general_information
)
SELECT CONCAT(FLOOR(YEAR(start_date) / 10) * 10, 's') AS decade,
       COUNT(*)                                         AS hospitals_opened,
       SUM(MONTH(start_date) BETWEEN 4 AND 6)           AS fq1_apr_jun,
       SUM(MONTH(start_date) BETWEEN 7 AND 9)           AS fq2_jul_sep,
       SUM(MONTH(start_date) BETWEEN 10 AND 12)         AS fq3_oct_dec,
       SUM(MONTH(start_date) BETWEEN 1 AND 3)           AS fq4_jan_mar
FROM calendar
GROUP BY decade
ORDER BY decade;
