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
