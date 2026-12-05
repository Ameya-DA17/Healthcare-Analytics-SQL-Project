-- ============================================================
-- 03. Unplanned hospital visits & readmissions (KPI 2.1 – 2.3)
-- ============================================================
USE healthcare_analytics;

-- KPI 2.1  How do hospitals compare to the national rate, per measure?
SELECT u.measure_id,
       -- return-day (EDAC) measures use 'Fewer/Average/More Days' wording for the same idea
       SUM(u.compared_to_national LIKE 'Better%' OR u.compared_to_national LIKE 'Fewer Days%')      AS better,
       SUM(u.compared_to_national LIKE 'No Different%' OR u.compared_to_national LIKE 'Average Days%') AS no_different,
       SUM(u.compared_to_national LIKE 'Worse%' OR u.compared_to_national LIKE 'More Days%')        AS worse,
       SUM(u.compared_to_national LIKE 'Number of cases too small%')      AS too_few_cases
FROM unplanned_hospital_visits u
GROUP BY u.measure_id
ORDER BY worse DESC;

-- KPI 2.2  Patients and returns (return-days measures report patient counts)
SELECT measure_name,
       SUM(number_of_patients)          AS patients,
       SUM(number_of_patients_returned) AS patients_returned,
       ROUND(100 * SUM(number_of_patients_returned) / SUM(number_of_patients), 1) AS return_rate_pct
FROM unplanned_hospital_visits
WHERE number_of_patients IS NOT NULL
GROUP BY measure_name
ORDER BY return_rate_pct DESC;

-- KPI 2.3  Hospital-wide readmission rate by state (states with 20+ reporting hospitals)
SELECT h.state,
       COUNT(*)              AS hospitals_reporting,
       ROUND(AVG(u.score), 2) AS avg_readmission_rate
FROM unplanned_hospital_visits u
JOIN hospital_general_information h ON u.facility_id = h.facility_id
WHERE u.measure_id = 'READM_30_HOSP_WIDE' AND u.score IS NOT NULL
GROUP BY h.state
HAVING COUNT(*) >= 20
ORDER BY avg_readmission_rate DESC;
