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
-- Business questions, answered in SQL before Power BI
-- 1. Average ER wait by year
--    (note the * 1.0: AVG of whole numbers would drop the decimals)
SELECT YEAR(arrival_time) AS [year],
       COUNT(*) AS visits,
       AVG(DATEDIFF(MINUTE, arrival_time,
                    COALESCE(seen_time, departure_time)) * 1.0) AS avg_wait_min
FROM er_visits
WHERE is_valid_time = 1
GROUP BY YEAR(arrival_time)
ORDER BY [year];

-- 2. Length of stay by department
SELECT department,
       AVG(DATEDIFF(MINUTE, admit_time, discharge_time) / 1440.0) AS avg_los_days
FROM admissions
WHERE discharge_time IS NOT NULL
GROUP BY department
ORDER BY avg_los_days DESC;

-- 3. Each patient's next admission with LEAD
SELECT TOP 20 patient_id, admission_id, admit_time, discharge_time, admission_type,
       LEAD(admit_time) OVER (
           PARTITION BY patient_id ORDER BY admit_time, admission_id
       ) AS next_admit_time,
       LEAD(admission_type) OVER (
           PARTITION BY patient_id ORDER BY admit_time, admission_id
       ) AS next_admission_type
FROM admissions
ORDER BY patient_id, admit_time;
GO
