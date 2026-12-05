-- ============================================================
-- 01. Schema, data load & data-quality checks (MySQL 8)
-- Source: CMS (US Centers for Medicare & Medicaid Services) Hospital Compare
--   * hospital_general_information : 5,317 US hospitals, star ratings, quality-measure counts
--   * unplanned_hospital_visits    : 67,872 readmission / return-visit measures (2018-2021)
-- Cleaning done before load: '-' / 'Not Available' -> NULL, 6-digit facility IDs
-- restored (Excel had dropped leading zeros), mis-parsed start dates corrected.
-- ============================================================

CREATE DATABASE IF NOT EXISTS healthcare_analytics;
USE healthcare_analytics;

DROP TABLE IF EXISTS unplanned_hospital_visits;
DROP TABLE IF EXISTS hospital_general_information;

CREATE TABLE hospital_general_information (
    facility_id                              VARCHAR(10) PRIMARY KEY,
    facility_name                            VARCHAR(120),
    address                                  VARCHAR(120),
    city                                     VARCHAR(60),
    state                                    CHAR(2),
    zip_code                                 VARCHAR(10),
    county_name                              VARCHAR(60),
    phone_number                             VARCHAR(20),
    hospital_type                            VARCHAR(60),
    hospital_ownership                       VARCHAR(60),
    emergency_services                       VARCHAR(3),
    meets_ehr_interoperability               CHAR(1),
    hospital_overall_rating                  TINYINT,
    hospital_overall_rating_footnote         VARCHAR(20),
    mort_group_measure_count                 INT,
    count_of_facility_mort_measures          INT,
    count_of_mort_measures_better            INT,
    count_of_mort_measures_no_different      INT,
    count_of_mort_measures_worse             INT,
    mort_group_footnote                      VARCHAR(20),
    safety_group_measure_count               INT,
    count_of_facility_safety_measures        INT,
    count_of_safety_measures_better          INT,
    count_of_safety_measures_no_different    INT,
    count_of_safety_measures_worse           INT,
    safety_group_footnote                    VARCHAR(20),
    readm_group_measure_count                INT,
    count_of_facility_readm_measures         INT,
    count_of_readm_measures_better           INT,
    count_of_readm_measures_no_different     INT,
    count_of_readm_measures_worse            INT,
    readm_group_footnote                     VARCHAR(20),
    pt_exp_group_measure_count               INT,
    count_of_facility_pt_exp_measures        INT,
    pt_exp_group_footnote                    VARCHAR(20),
    te_group_measure_count                   INT,
    count_of_facility_te_measures            INT,
    te_group_footnote                        VARCHAR(20),
    year_of_start                            INT,
    month_of_start                           INT
);

CREATE TABLE unplanned_hospital_visits (
    facility_id                              VARCHAR(10) NOT NULL,
    measure_id                               VARCHAR(20) NOT NULL,
    measure_name                             VARCHAR(150),
    compared_to_national                     VARCHAR(60),
    denominator                              INT,
    score                                    DECIMAL(8,2),
    lower_estimate                           DECIMAL(8,2),
    higher_estimate                          DECIMAL(8,2),
    number_of_patients                       INT,
    number_of_patients_returned              INT,
    footnote                                 VARCHAR(20),
    start_date                               DATE,
    end_date                                 DATE,
    PRIMARY KEY (facility_id, measure_id),
    INDEX idx_facility (facility_id)
    -- no FOREIGN KEY: 137 facilities in this file are missing from the hospital list (see check below)
);

LOAD DATA LOCAL INFILE 'data/hospital_general_information.csv'
INTO TABLE hospital_general_information
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@facility_id, @facility_name, @address, @city, @state, @zip_code, @county_name, @phone_number, @hospital_type, @hospital_ownership, @emergency_services, @meets_ehr_interoperability, @hospital_overall_rating, @hospital_overall_rating_footnote, @mort_group_measure_count, @count_of_facility_mort_measures, @count_of_mort_measures_better, @count_of_mort_measures_no_different, @count_of_mort_measures_worse, @mort_group_footnote, @safety_group_measure_count, @count_of_facility_safety_measures, @count_of_safety_measures_better, @count_of_safety_measures_no_different, @count_of_safety_measures_worse, @safety_group_footnote, @readm_group_measure_count, @count_of_facility_readm_measures, @count_of_readm_measures_better, @count_of_readm_measures_no_different, @count_of_readm_measures_worse, @readm_group_footnote, @pt_exp_group_measure_count, @count_of_facility_pt_exp_measures, @pt_exp_group_footnote, @te_group_measure_count, @count_of_facility_te_measures, @te_group_footnote, @year_of_start, @month_of_start)
SET facility_id = NULLIF(@facility_id, ''),
    facility_name = NULLIF(@facility_name, ''),
    address = NULLIF(@address, ''),
    city = NULLIF(@city, ''),
    state = NULLIF(@state, ''),
    zip_code = NULLIF(@zip_code, ''),
    county_name = NULLIF(@county_name, ''),
    phone_number = NULLIF(@phone_number, ''),
    hospital_type = NULLIF(@hospital_type, ''),
    hospital_ownership = NULLIF(@hospital_ownership, ''),
    emergency_services = NULLIF(@emergency_services, ''),
    meets_ehr_interoperability = NULLIF(@meets_ehr_interoperability, ''),
    hospital_overall_rating = NULLIF(@hospital_overall_rating, ''),
    hospital_overall_rating_footnote = NULLIF(@hospital_overall_rating_footnote, ''),
    mort_group_measure_count = NULLIF(@mort_group_measure_count, ''),
    count_of_facility_mort_measures = NULLIF(@count_of_facility_mort_measures, ''),
    count_of_mort_measures_better = NULLIF(@count_of_mort_measures_better, ''),
    count_of_mort_measures_no_different = NULLIF(@count_of_mort_measures_no_different, ''),
    count_of_mort_measures_worse = NULLIF(@count_of_mort_measures_worse, ''),
    mort_group_footnote = NULLIF(@mort_group_footnote, ''),
    safety_group_measure_count = NULLIF(@safety_group_measure_count, ''),
    count_of_facility_safety_measures = NULLIF(@count_of_facility_safety_measures, ''),
    count_of_safety_measures_better = NULLIF(@count_of_safety_measures_better, ''),
    count_of_safety_measures_no_different = NULLIF(@count_of_safety_measures_no_different, ''),
    count_of_safety_measures_worse = NULLIF(@count_of_safety_measures_worse, ''),
    safety_group_footnote = NULLIF(@safety_group_footnote, ''),
    readm_group_measure_count = NULLIF(@readm_group_measure_count, ''),
    count_of_facility_readm_measures = NULLIF(@count_of_facility_readm_measures, ''),
    count_of_readm_measures_better = NULLIF(@count_of_readm_measures_better, ''),
    count_of_readm_measures_no_different = NULLIF(@count_of_readm_measures_no_different, ''),
    count_of_readm_measures_worse = NULLIF(@count_of_readm_measures_worse, ''),
    readm_group_footnote = NULLIF(@readm_group_footnote, ''),
    pt_exp_group_measure_count = NULLIF(@pt_exp_group_measure_count, ''),
    count_of_facility_pt_exp_measures = NULLIF(@count_of_facility_pt_exp_measures, ''),
    pt_exp_group_footnote = NULLIF(@pt_exp_group_footnote, ''),
    te_group_measure_count = NULLIF(@te_group_measure_count, ''),
    count_of_facility_te_measures = NULLIF(@count_of_facility_te_measures, ''),
    te_group_footnote = NULLIF(@te_group_footnote, ''),
    year_of_start = NULLIF(@year_of_start, ''),
    month_of_start = NULLIF(@month_of_start, '');

LOAD DATA LOCAL INFILE 'data/unplanned_hospital_visits.csv'
INTO TABLE unplanned_hospital_visits
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(@facility_id, @measure_id, @measure_name, @compared_to_national, @denominator, @score, @lower_estimate, @higher_estimate, @number_of_patients, @number_of_patients_returned, @footnote, @start_date, @end_date)
SET facility_id = NULLIF(@facility_id, ''),
    measure_id = NULLIF(@measure_id, ''),
    measure_name = NULLIF(@measure_name, ''),
    compared_to_national = NULLIF(@compared_to_national, ''),
    denominator = NULLIF(@denominator, ''),
    score = NULLIF(@score, ''),
    lower_estimate = NULLIF(@lower_estimate, ''),
    higher_estimate = NULLIF(@higher_estimate, ''),
    number_of_patients = NULLIF(@number_of_patients, ''),
    number_of_patients_returned = NULLIF(@number_of_patients_returned, ''),
    footnote = NULLIF(@footnote, ''),
    start_date = NULLIF(@start_date, ''),
    end_date = NULLIF(@end_date, '');

-- ---------- Data quality checks ----------
SELECT COUNT(*) AS hospitals,
       SUM(hospital_overall_rating IS NULL) AS hospitals_without_rating
FROM hospital_general_information;

SELECT COUNT(*)                              AS measure_rows,
       COUNT(DISTINCT measure_id)            AS measures,
       SUM(score IS NULL)                    AS rows_without_score,
       MIN(start_date) AS period_start, MAX(end_date) AS period_end
FROM unplanned_hospital_visits;

-- Orphan check: facilities with visit data but no hospital record
SELECT COUNT(DISTINCT u.facility_id) AS orphan_facilities, COUNT(*) AS orphan_rows
FROM unplanned_hospital_visits u
LEFT JOIN hospital_general_information h ON u.facility_id = h.facility_id
WHERE h.facility_id IS NULL;
