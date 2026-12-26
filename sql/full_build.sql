-- Pivotal General Hospital: full build in one script (database, raw tables, clean tables, calendar, views)
-- Step 1: create the database for the project
CREATE DATABASE PivotalGeneral;
GO
USE PivotalGeneral;
GO

-- Alternative to the Import Flat File wizard: create the raw tables and load the CSVs with BULK INSERT.
-- 1. Copy the four CSV files to C:\PivotalGeneral\data\ (SQL Server's service account must be able
--    to read the folder; a folder in your user profile, like Downloads, usually fails with 'access denied').
-- 2. Run this script after 01_create_database.sql.
USE PivotalGeneral;
GO
DROP TABLE IF EXISTS raw_patients;
CREATE TABLE raw_patients (
    patient_id NVARCHAR(50) NULL,
    gender NVARCHAR(50) NULL,
    date_of_birth DATETIME2 NULL,
    city NVARCHAR(50) NULL
);
BULK INSERT raw_patients FROM 'C:\PivotalGeneral\data\patients.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0a', KEEPNULLS, TABLOCK);
GO
DROP TABLE IF EXISTS raw_er_visits;
CREATE TABLE raw_er_visits (
    visit_id NVARCHAR(50) NULL,
    patient_id NVARCHAR(50) NULL,
    arrival_time DATETIME2 NULL,
    triage_level NVARCHAR(50) NULL,
    seen_time DATETIME2 NULL,
    departure_time DATETIME2 NULL,
    disposition NVARCHAR(50) NULL,
    chief_complaint NVARCHAR(50) NULL
);
BULK INSERT raw_er_visits FROM 'C:\PivotalGeneral\data\er_visits.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0a', KEEPNULLS, TABLOCK);
GO
DROP TABLE IF EXISTS raw_admissions;
CREATE TABLE raw_admissions (
    admission_id NVARCHAR(50) NULL,
    patient_id NVARCHAR(50) NULL,
    er_visit_id NVARCHAR(50) NULL,
    admit_time DATETIME2 NULL,
    discharge_time DATETIME2 NULL,
    ward_id NVARCHAR(50) NULL,
    department NVARCHAR(50) NULL,
    admission_type NVARCHAR(50) NULL,
    discharge_disposition NVARCHAR(50) NULL
);
BULK INSERT raw_admissions FROM 'C:\PivotalGeneral\data\admissions.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0a', KEEPNULLS, TABLOCK);
GO
DROP TABLE IF EXISTS raw_wards;
CREATE TABLE raw_wards (
    ward_id NVARCHAR(50) NULL,
    ward_name NVARCHAR(50) NULL,
    department NVARCHAR(50) NULL,
    bed_count INT NULL
);
BULK INSERT raw_wards FROM 'C:\PivotalGeneral\data\wards.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0a', KEEPNULLS, TABLOCK);
GO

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

USE PivotalGeneral;
GO
-- A calendar table: one row per day, built with a recursive CTE
DROP TABLE IF EXISTS calendar;
WITH days AS (
    SELECT CAST('2024-01-01' AS DATE) AS [date]
    UNION ALL
    SELECT DATEADD(DAY, 1, [date]) FROM days WHERE [date] < '2025-12-31'
)
SELECT [date],
       YEAR([date])                                  AS [year],
       MONTH([date])                                 AS month_num,
       LEFT(DATENAME(MONTH, [date]), 3)              AS month_name,
       DATEFROMPARTS(YEAR([date]), MONTH([date]), 1) AS month_start,
       -- Monday = 1 on any server (1 January 1900 was a Monday)
       DATEDIFF(DAY, '19000101', [date]) % 7 + 1     AS weekday_num,
       LEFT(DATENAME(WEEKDAY, [date]), 3)            AS weekday_name
INTO calendar
FROM days
OPTION (MAXRECURSION 0);
GO

USE PivotalGeneral;
GO
CREATE OR ALTER VIEW vw_patients AS
SELECT patient_id, gender, date_of_birth, city FROM patients;
GO
CREATE OR ALTER VIEW vw_wards AS
SELECT ward_id, ward_name, department, bed_count FROM wards;
GO
CREATE OR ALTER VIEW vw_date AS
SELECT [date], [year], month_num, month_name, month_start, weekday_num, weekday_name
FROM calendar;
GO
CREATE OR ALTER VIEW vw_er_visits AS
WITH t AS (
    SELECT *,
           CASE WHEN is_valid_time = 1
                THEN DATEDIFF(MINUTE, arrival_time,
                              COALESCE(seen_time, departure_time)) END AS wait_min,
           CASE WHEN is_valid_time = 1
                THEN DATEDIFF(MINUTE, arrival_time, departure_time) END AS er_min
    FROM er_visits
)
SELECT visit_id,
       patient_id,
       CAST(arrival_time AS DATE)                         AS arrival_date,
       DATEPART(HOUR, arrival_time)                       AS arrival_hour,
       DATEDIFF(DAY, '19000101', arrival_time) % 7 + 1    AS weekday_num,
       triage_level,
       disposition,
       chief_complaint,
       is_valid_time,
       wait_min,
       er_min,
       CASE WHEN disposition = 'Left Without Being Seen' THEN 1 ELSE 0 END AS is_lwbs,
       CASE WHEN is_valid_time = 1
            THEN CASE WHEN er_min > 240 THEN 1 ELSE 0 END END   AS is_over_4h,
       CASE WHEN wait_min < 60  THEN '0-1 h'
            WHEN wait_min < 120 THEN '1-2 h'
            WHEN wait_min < 180 THEN '2-3 h'
            WHEN wait_min < 240 THEN '3-4 h'
            WHEN wait_min IS NOT NULL THEN '4 h+' END     AS wait_band,
       CASE WHEN wait_min < 60  THEN 1
            WHEN wait_min < 120 THEN 2
            WHEN wait_min < 180 THEN 3
            WHEN wait_min < 240 THEN 4
            WHEN wait_min IS NOT NULL THEN 5 END          AS wait_band_order
FROM t;
GO
CREATE OR ALTER VIEW vw_admissions AS
WITH nxt AS (
    SELECT *,
           LEAD(admit_time) OVER (
               PARTITION BY patient_id ORDER BY admit_time, admission_id
           ) AS next_admit_time,
           LEAD(admission_type) OVER (
               PARTITION BY patient_id ORDER BY admit_time, admission_id
           ) AS next_admission_type
    FROM admissions
)
SELECT admission_id,
       patient_id,
       er_visit_id,
       ward_id,
       department,
       admission_type,
       discharge_disposition,
       CAST(admit_time AS DATE)                              AS admit_date,
       CAST(discharge_time AS DATE)                          AS discharge_date,
       DATEDIFF(DAY, '19000101', discharge_time) % 7 + 1     AS discharge_weekday_num,
       DATEDIFF(MINUTE, admit_time, discharge_time) / 1440.0 AS los_days,
       CASE
           WHEN discharge_time IS NULL
             OR discharge_time >= '2025-12-02'
             OR discharge_disposition = 'Died' THEN NULL
           WHEN next_admission_type = 'Emergency'
            AND next_admit_time <= DATEADD(DAY, 30, discharge_time) THEN 1
           ELSE 0
       END                                                   AS readmit_30
FROM nxt;
GO
CREATE OR ALTER VIEW vw_daily_census AS
SELECT c.[date],
       w.ward_id,
       w.bed_count,
       COUNT(a.admission_id)                      AS occupied_beds,
       COUNT(a.admission_id) * 1.0 / w.bed_count  AS occupancy
FROM calendar AS c
CROSS JOIN wards AS w
LEFT JOIN admissions AS a
       ON a.ward_id = w.ward_id
      AND CAST(a.admit_time AS DATE) <= c.[date]
      AND (a.discharge_time IS NULL OR CAST(a.discharge_time AS DATE) > c.[date])
GROUP BY c.[date], w.ward_id, w.bed_count;
GO
