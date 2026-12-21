-- P01: Schedule Records by Healthcare Center

SELECT
    HealthCenterID,
    COUNT(*) AS TotalScheduleRecords,
    AVG(OperatingHoursPerWeek) AS AverageOperatingHours,
    MIN(OperatingHoursPerWeek) AS MinimumOperatingHours,
    MAX(OperatingHoursPerWeek) AS MaximumOperatingHours

FROM healthcare_location.gold.fact_health_center_schedule

GROUP BY HealthCenterID

ORDER BY TotalScheduleRecords DESC;

-- 	P02 — Operating Hours by Healthcare Center.

SELECT
    f.HealthCenterID,
    h.HealthCenterName,
    COUNT(*) AS TotalScheduleRecords,
    AVG(f.OperatingHoursPerWeek) AS AvgOperatingHoursPerWeek,
    SUM(f.ScheduleCount) AS TotalScheduleCount,
    RANK() OVER (
        ORDER BY AVG(f.OperatingHoursPerWeek) DESC
    ) AS OperatingHoursRank
FROM healthcare_location.gold.fact_health_center_schedule f
JOIN healthcare_location.gold.dim_health_center h
    ON f.HealthCenterID = h.HealthCenterID
GROUP BY
    f.HealthCenterID,
    h.HealthCenterName
ORDER BY
    OperatingHoursRank;



--P03 — Distribution of Weekly Operating Hours

WITH HoursDistribution AS (
    SELECT
        CASE
            WHEN OperatingHoursPerWeek IS NULL THEN 'Unknown'
            WHEN OperatingHoursPerWeek < 0 THEN 'Invalid (< 0)'
            WHEN OperatingHoursPerWeek < 40 THEN '0–39 hours'
            WHEN OperatingHoursPerWeek < 80 THEN '40–79 hours'
            WHEN OperatingHoursPerWeek < 120 THEN '80–119 hours'
            WHEN OperatingHoursPerWeek < 168 THEN '120–167 hours'
            WHEN OperatingHoursPerWeek = 168 THEN '168 hours (24/7)'
            ELSE 'Above 168 hours'
        END AS OperatingHoursBand,
        COUNT(*) AS TotalScheduleRecords,
        COUNT(DISTINCT HealthCenterID) AS TotalHealthcareCenters
    FROM healthcare_location.gold.fact_health_center_schedule
    GROUP BY
        CASE
            WHEN OperatingHoursPerWeek IS NULL THEN 'Unknown'
            WHEN OperatingHoursPerWeek < 0 THEN 'Invalid (< 0)'
            WHEN OperatingHoursPerWeek < 40 THEN '0–39 hours'
            WHEN OperatingHoursPerWeek < 80 THEN '40–79 hours'
            WHEN OperatingHoursPerWeek < 120 THEN '80–119 hours'
            WHEN OperatingHoursPerWeek < 168 THEN '120–167 hours'
            WHEN OperatingHoursPerWeek = 168 THEN '168 hours (24/7)'
            ELSE 'Above 168 hours'
        END
)
SELECT
    OperatingHoursBand,
    TotalScheduleRecords,
    TotalHealthcareCenters,
    CAST(
        TotalScheduleRecords * 100.0 /
        SUM(TotalScheduleRecords) OVER ()
        AS DECIMAL(6,2)
    ) AS RecordPercentage
FROM HoursDistribution
ORDER BY
    CASE OperatingHoursBand
        WHEN 'Unknown' THEN 1
        WHEN 'Invalid (< 0)' THEN 2
        WHEN '0–39 hours' THEN 3
        WHEN '40–79 hours' THEN 4
        WHEN '80–119 hours' THEN 5
        WHEN '120–167 hours' THEN 6
        WHEN '168 hours (24/7)' THEN 7
        WHEN 'Above 168 hours' THEN 8
    END;





--P04 — Operating Hours Consistency by Healthcare Center

SELECT
    f.HealthCenterID,
    h.HealthCenterName,
    COUNT(f.OperatingHoursPerWeek) AS ValidScheduleRecords,
    MIN(f.OperatingHoursPerWeek) AS MinOperatingHours,
    MAX(f.OperatingHoursPerWeek) AS MaxOperatingHours,
    AVG(f.OperatingHoursPerWeek) AS AvgOperatingHours,
    STDEV(f.OperatingHoursPerWeek) AS StdDevOperatingHours,
    MAX(f.OperatingHoursPerWeek)
        - MIN(f.OperatingHoursPerWeek) AS HoursRange
FROM healthcare_location.gold.fact_health_center_schedule f
JOIN healthcare_location.gold.dim_health_center h
    ON f.HealthCenterID = h.HealthCenterID
WHERE f.OperatingHoursPerWeek IS NOT NULL
GROUP BY
    f.HealthCenterID,
    h.HealthCenterName
HAVING COUNT(f.OperatingHoursPerWeek) >= 2
ORDER BY
    StdDevOperatingHours DESC;

--P05 — Operating Hours Trend Over Time

SELECT
    YEAR(d.FullDate) AS ScheduleYear,
    COUNT(*) AS TotalScheduleRecords,
    COUNT(f.OperatingHoursPerWeek) AS ValidHoursRecords,
    CAST(
        AVG(f.OperatingHoursPerWeek) AS DECIMAL(10,2)
    ) AS AvgOperatingHoursPerWeek,
    SUM(
        CASE
            WHEN f.OperatingHoursPerWeek = 168 THEN 1
            ELSE 0
        END
    ) AS RecordsWith168Hours,
    COUNT(DISTINCT f.HealthCenterID) AS HealthcareCenters
FROM healthcare_location.gold.fact_health_center_schedule f
JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID
GROUP BY YEAR(d.FullDate)
ORDER BY ScheduleYear;


--P06 — Missing Operating Hours by Year


SELECT
    YEAR(d.FullDate) AS ScheduleYear,
    COUNT(*) AS TotalScheduleRecords,
    SUM(
        CASE
            WHEN f.OperatingHoursPerWeek IS NULL THEN 1
            ELSE 0
        END
    ) AS MissingHoursRecords,
    SUM(
        CASE
            WHEN f.OperatingHoursPerWeek IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS ValidHoursRecords,
    CAST(
        SUM(
            CASE
                WHEN f.OperatingHoursPerWeek IS NULL THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*)
        AS DECIMAL(6,2)
    ) AS MissingPercentage
FROM healthcare_location.gold.fact_health_center_schedule f
JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID
GROUP BY YEAR(d.FullDate)
ORDER BY ScheduleYear;

--P07: MOST MISSING 

SELECT
    f.HealthCenterID,
    h.HealthCenterName,
    COUNT(*) AS TotalScheduleRecords,
    SUM(
        CASE
            WHEN f.OperatingHoursPerWeek IS NULL THEN 1
            ELSE 0
        END
    ) AS MissingHoursRecords,
    CAST(
        SUM(
            CASE
                WHEN f.OperatingHoursPerWeek IS NULL THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*)
        AS DECIMAL(6,2)
    ) AS MissingPercentage
FROM healthcare_location.gold.fact_health_center_schedule f
JOIN healthcare_location.gold.dim_health_center h
    ON f.HealthCenterID = h.HealthCenterID
GROUP BY
    f.HealthCenterID,
    h.HealthCenterName
HAVING
    SUM(
        CASE
            WHEN f.OperatingHoursPerWeek IS NULL THEN 1
            ELSE 0
        END
    ) > 0
ORDER BY
    MissingPercentage DESC,
    MissingHoursRecords DESC;
