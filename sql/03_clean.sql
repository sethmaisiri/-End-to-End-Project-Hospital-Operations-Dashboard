USE PivotalGeneral;
GO
-- Clean patients: one row per patient, one way to write gender, no test records
DROP TABLE IF EXISTS patients;
WITH numbered AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY patient_id ORDER BY patient_id) AS row_num
    FROM raw_patients
)
SELECT patient_id,
       CASE
           WHEN UPPER(TRIM(gender)) IN ('M', 'MALE')   THEN 'Male'
           WHEN UPPER(TRIM(gender)) IN ('F', 'FEMALE') THEN 'Female'
           ELSE 'Unknown'
       END AS gender,
       date_of_birth,
       city
INTO patients
FROM numbered
WHERE row_num = 1
  AND city <> 'TEST PATIENT';
GO
-- Clean ER visits: no duplicates, triage as a number, impossible times flagged
DROP TABLE IF EXISTS er_visits;
WITH numbered AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY visit_id ORDER BY visit_id) AS row_num
    FROM raw_er_visits
)
SELECT visit_id,
       patient_id,
       arrival_time,
       CAST(REPLACE(triage_level, 'Level ', '') AS TINYINT) AS triage_level,
       seen_time,
       departure_time,
       disposition,
       chief_complaint,
       CASE WHEN departure_time >= arrival_time THEN 1 ELSE 0 END AS is_valid_time
INTO er_visits
FROM numbered
WHERE row_num = 1
  AND patient_id IN (SELECT patient_id FROM patients);
GO
-- Wards are already clean: copy them
DROP TABLE IF EXISTS wards;
SELECT ward_id, ward_name, department, bed_count
INTO wards
FROM raw_wards;
GO
-- Clean admissions: take the department from the wards table (one source of truth)
DROP TABLE IF EXISTS admissions;
SELECT a.admission_id,
       a.patient_id,
       a.er_visit_id,
       a.admit_time,
       a.discharge_time,
       a.ward_id,
       w.department,
       a.admission_type,
       a.discharge_disposition
INTO admissions
FROM raw_admissions AS a
JOIN wards AS w ON w.ward_id = a.ward_id
WHERE a.patient_id IN (SELECT patient_id FROM patients);
GO
-- Check the clean tables
SELECT gender, COUNT(*) AS patients
FROM patients
GROUP BY gender;

SELECT triage_level, COUNT(*) AS visits
FROM er_visits
GROUP BY triage_level
ORDER BY triage_level;

SELECT department, COUNT(*) AS admissions
FROM admissions
GROUP BY department
ORDER BY department;

SELECT is_valid_time, COUNT(*) AS visits
FROM er_visits
GROUP BY is_valid_time;
