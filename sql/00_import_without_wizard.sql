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
