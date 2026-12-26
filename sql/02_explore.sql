USE PivotalGeneral;
GO
-- How many rows did we import?
SELECT 'patients' AS table_name, COUNT(*) AS row_count FROM raw_patients
UNION ALL SELECT 'er_visits', COUNT(*) FROM raw_er_visits
UNION ALL SELECT 'admissions', COUNT(*) FROM raw_admissions
UNION ALL SELECT 'wards', COUNT(*) FROM raw_wards;

-- Look at the first rows
SELECT TOP 10 * FROM raw_er_visits;

-- Problem 1: duplicate rows
SELECT visit_id, COUNT(*) AS copies
FROM raw_er_visits
GROUP BY visit_id
HAVING COUNT(*) > 1;

SELECT patient_id, COUNT(*) AS copies
FROM raw_patients
GROUP BY patient_id
HAVING COUNT(*) > 1;

-- Problem 2: the same thing written different ways
SELECT gender, COUNT(*) AS patients
FROM raw_patients
GROUP BY gender;

SELECT department, COUNT(*) AS admissions
FROM raw_admissions
GROUP BY department
ORDER BY department;

-- Problem 3: numbers stored as text
SELECT triage_level, COUNT(*) AS visits
FROM raw_er_visits
GROUP BY triage_level
ORDER BY triage_level;

-- Problem 4: test records
SELECT * FROM raw_patients WHERE city = 'TEST PATIENT';

-- Problem 5: impossible times
SELECT COUNT(*) AS impossible_visits
FROM raw_er_visits
WHERE departure_time < arrival_time;

-- Not a problem: patients still in hospital
SELECT COUNT(*) AS still_in_hospital
FROM raw_admissions
WHERE discharge_time IS NULL;
