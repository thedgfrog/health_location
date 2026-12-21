USE healthcare_location;


-- M01: Locations per Healthcare Center

WITH CenterLocation AS (
    SELECT
        HealthCenterID,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM healthcare_location.gold.fact_health_center_site
    GROUP BY HealthCenterID
),

Percentiles AS (
    SELECT DISTINCT
        PERCENTILE_CONT(0.25)
            WITHIN GROUP (ORDER BY TotalLocations)
            OVER () AS Q1,

        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY TotalLocations)
            OVER () AS MedianLocations,

        PERCENTILE_CONT(0.75)
            WITHIN GROUP (ORDER BY TotalLocations)
            OVER () AS Q3
    FROM CenterLocation
)

SELECT
    COUNT(*) AS TotalHealthCenters,
    MIN(TotalLocations) AS MinimumLocations,
    MAX(TotalLocations) AS MaximumLocations,
    CAST(AVG(CAST(TotalLocations AS DECIMAL(10,2))) AS DECIMAL(10,2))
        AS AverageLocations,
    MAX(Q1) AS Q1,
    MAX(MedianLocations) AS MedianLocations,
    MAX(Q3) AS Q3
FROM CenterLocation
CROSS JOIN Percentiles;



--M01.1 — Distribution of locations per healthcare center
WITH CenterLocation AS (
    SELECT
        HealthCenterID,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM healthcare_location.gold.fact_health_center_site
    GROUP BY HealthCenterID
)

SELECT
    TotalLocations,
    COUNT(*) AS TotalHealthCenters,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS CenterPercentage
FROM CenterLocation
GROUP BY TotalLocations
ORDER BY TotalLocations;

--M01.2 — Validate the proposed segments


WITH CenterLocation AS (
    SELECT
        HealthCenterID,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM healthcare_location.gold.fact_health_center_site
    GROUP BY HealthCenterID
),

SegmentedCenters AS (
    SELECT
        HealthCenterID,
        TotalLocations,
        CASE
            WHEN TotalLocations <= 2 THEN 'Small'
            WHEN TotalLocations <= 6 THEN 'Medium'
            ELSE 'Large'
        END AS CenterSizeSegment
    FROM CenterLocation
)

SELECT
    CenterSizeSegment,
    COUNT(*) AS TotalHealthCenters,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS CenterPercentage,
    MIN(TotalLocations) AS MinimumLocations,
    MAX(TotalLocations) AS MaximumLocations
FROM SegmentedCenters
GROUP BY CenterSizeSegment
ORDER BY
    CASE CenterSizeSegment
        WHEN 'Small' THEN 1
        WHEN 'Medium' THEN 2
        WHEN 'Large' THEN 3
    END;




USE healthcare_location;


-- M02: Operating Hours Distribution

SELECT
    COUNT(*) AS TotalScheduleRows,
    COUNT(DISTINCT ScheduleID) AS TotalSchedules,
    COUNT(OperatingHoursPerWeek) AS NonNullHours,
    COUNT(DISTINCT OperatingHoursPerWeek) AS DistinctHourValues,
    MIN(OperatingHoursPerWeek) AS MinimumHours,
    MAX(OperatingHoursPerWeek) AS MaximumHours,
    CAST(AVG(OperatingHoursPerWeek) AS DECIMAL(10,2)) AS AverageHours
FROM healthcare_location.gold.fact_health_center_schedule;



--M02.1 — Inspect operating-hour distribution

SELECT
    OperatingHoursPerWeek,
    COUNT(*) AS TotalScheduleRows,
    COUNT(DISTINCT HealthCenterID) AS TotalHealthCenters
FROM healthcare_location.gold.fact_health_center_schedule
GROUP BY OperatingHoursPerWeek
ORDER BY OperatingHoursPerWeek;

--M02.2 — Investigate schedule fact-table grain

USE healthcare_location;


-- M02.2: Schedule ID and Fact Table Grain

SELECT ScheduleID,
    COUNT(*) AS TotalFactRows,
    COUNT(DISTINCT SourceRowID) AS DistinctSourceRows,
    COUNT(DISTINCT HealthCenterID) AS TotalHealthCenters,
    COUNT(DISTINCT LocationID) AS TotalLocations,
    COUNT(DISTINCT OperatingHoursPerWeek) AS DistinctHourValues,
    MIN(OperatingHoursPerWeek) AS MinimumHours,
    MAX(OperatingHoursPerWeek) AS MaximumHours
FROM healthcare_location.gold.fact_health_center_schedule
GROUP BY ScheduleID
ORDER BY TotalFactRows DESC
LIMIT 30;



--run this second query to check whether the schedule dimension's hours match the fact table:

SELECT
    f.ScheduleID,
    d.OperatingHoursPerWeek AS DimensionHours,
    MIN(f.OperatingHoursPerWeek) AS FactMinimumHours,
    MAX(f.OperatingHoursPerWeek) AS FactMaximumHours,
    COUNT(*) AS TotalFactRows
FROM healthcare_location.gold.fact_health_center_schedule f
LEFT JOIN healthcare_location.gold.dim_schedule d
    ON f.ScheduleID = d.ScheduleID
GROUP BY
    f.ScheduleID,
    d.OperatingHoursPerWeek
ORDER BY TotalFactRows DESC;



-- M02.3: Check Schedule Dimension Matching

SELECT
    COUNT(*) AS TotalFactRows,

    COUNT(d.ScheduleID) AS MatchedDimensionRows,

    COUNT(*) - COUNT(d.ScheduleID) AS UnmatchedDimensionRows,

    COUNT(DISTINCT f.ScheduleID) AS DistinctFactScheduleIDs,

    COUNT(DISTINCT d.ScheduleID) AS DistinctMatchedScheduleIDs

FROM healthcare_location.gold.fact_health_center_schedule f
LEFT JOIN healthcare_location.gold.dim_schedule d
    ON f.ScheduleID = d.ScheduleID;



    --=>Conclusion: Every schedule in the fact table has a matching record in healthcare_location.gold.dim_schedule
--M02.4 — Missing Operating Hours Investigation

SELECT
    f.ScheduleID,
    d.OperatingHoursPerWeek AS DimensionHours,
    COUNT(*) AS TotalFactRows,
    COUNT(DISTINCT f.HealthCenterID) AS TotalHealthCenters,
    COUNT(DISTINCT f.LocationID) AS TotalLocations
FROM healthcare_location.gold.fact_health_center_schedule f
LEFT JOIN healthcare_location.gold.dim_schedule d
    ON f.ScheduleID = d.ScheduleID
WHERE f.OperatingHoursPerWeek IS NULL
GROUP BY
    f.ScheduleID,
    d.OperatingHoursPerWeek
ORDER BY TotalFactRows DESC;

--M02.5 — Inspect schedule complexity per healthcare center

WITH CenterSchedule AS (
    SELECT
        HealthCenterID,
        COUNT(DISTINCT ScheduleID) AS TotalSchedules,
        COUNT(DISTINCT LocationID) AS TotalLocations,
        COUNT(DISTINCT OperatingHoursPerWeek) AS DistinctHourValues
    FROM healthcare_location.gold.fact_health_center_schedule
    GROUP BY HealthCenterID
)

SELECT
    TotalSchedules,
    COUNT(*) AS TotalHealthCenters,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS CenterPercentage
FROM CenterSchedule
GROUP BY TotalSchedules
ORDER BY TotalSchedules;


--M02.6 — Investigate schedules per location


WITH LocationSchedule AS (
    SELECT
        HealthCenterID,
        LocationID,
        COUNT(*) AS FactRows,
        COUNT(DISTINCT ScheduleID) AS DistinctSchedules,
        COUNT(DISTINCT OperatingHoursPerWeek) AS DistinctHourValues
    FROM healthcare_location.gold.fact_health_center_schedule
    GROUP BY
        HealthCenterID,
        LocationID
)

SELECT
    DistinctSchedules,
    COUNT(*) AS TotalCenterLocationPairs,
    SUM(FactRows) AS TotalFactRows,
    SUM(CASE WHEN DistinctHourValues = 0 THEN 1 ELSE 0 END)
        AS PairsWithMissingHours
FROM LocationSchedule
GROUP BY DistinctSchedules
ORDER BY DistinctSchedules;

--M02.7 — Check whether repeated rows have identical hours

SELECT
    HealthCenterID,
    LocationID,
    ScheduleID,
    COUNT(*) AS FactRows,
    COUNT(DISTINCT OperatingHoursPerWeek) AS DistinctHourValues,
    MIN(OperatingHoursPerWeek) AS MinimumHours,
    MAX(OperatingHoursPerWeek) AS MaximumHours
FROM healthcare_location.gold.fact_health_center_schedule
GROUP BY
    HealthCenterID,
    LocationID,
    ScheduleID
HAVING
    COUNT(DISTINCT OperatingHoursPerWeek) > 1
    OR (
        COUNT(OperatingHoursPerWeek) > 0
        AND COUNT(OperatingHoursPerWeek) < COUNT(*)
    )
ORDER BY FactRows DESC;



--M02.8 — Operating hours per healthcare center


WITH LocationSchedule AS (
    SELECT DISTINCT
        HealthCenterID,
        LocationID,
        ScheduleID,
        OperatingHoursPerWeek
    FROM healthcare_location.gold.fact_health_center_schedule
),

LocationHours AS (
    SELECT
        HealthCenterID,
        LocationID,
        AVG(OperatingHoursPerWeek) AS AverageHoursPerLocation
    FROM LocationSchedule
    GROUP BY
        HealthCenterID,
        LocationID
),

CenterHours AS (
    SELECT
        HealthCenterID,
        COUNT(*) AS TotalLocations,
        COUNT(AverageHoursPerLocation) AS LocationsWithHours,
        AVG(AverageHoursPerLocation) AS AverageHoursPerCenter
    FROM LocationHours
    GROUP BY HealthCenterID
),

Percentiles AS (
    SELECT DISTINCT
        PERCENTILE_CONT(0.25)
            WITHIN GROUP (ORDER BY AverageHoursPerCenter)
            OVER () AS Q1,

        PERCENTILE_CONT(0.50)
            WITHIN GROUP (ORDER BY AverageHoursPerCenter)
            OVER () AS MedianHours,

        PERCENTILE_CONT(0.75)
            WITHIN GROUP (ORDER BY AverageHoursPerCenter)
            OVER () AS Q3
    FROM CenterHours
    WHERE AverageHoursPerCenter IS NOT NULL
)

SELECT
    COUNT(*) AS TotalHealthCenters,
    COUNT(AverageHoursPerCenter) AS CentersWithHours,
    COUNT(*) - COUNT(AverageHoursPerCenter) AS CentersWithoutHours,
    MIN(AverageHoursPerCenter) AS MinimumAverageHours,
    MAX(AverageHoursPerCenter) AS MaximumAverageHours,
    CAST(AVG(AverageHoursPerCenter) AS DECIMAL(10,2))
        AS OverallAverageHours,
    MAX(Q1) AS Q1,
    MAX(MedianHours) AS MedianHours,
    MAX(Q3) AS Q3
FROM CenterHours
CROSS JOIN Percentiles;



--M02.9 — Inspect operating-hour outliers

WITH LocationSchedule AS (
    SELECT DISTINCT
        HealthCenterID,
        LocationID,
        ScheduleID,
        OperatingHoursPerWeek
    FROM healthcare_location.gold.fact_health_center_schedule
),
LocationHours AS (
    SELECT
        HealthCenterID,
        LocationID,
        AVG(OperatingHoursPerWeek) AS AverageHoursPerLocation
    FROM LocationSchedule
    GROUP BY HealthCenterID, LocationID
),
CenterHours AS (
    SELECT
        HealthCenterID,
        AVG(AverageHoursPerLocation) AS AverageHoursPerCenter
    FROM LocationHours
    GROUP BY HealthCenterID
)
SELECT c.HealthCenterID,
    h.HealthCenterName,
    c.AverageHoursPerCenter
FROM CenterHours c
JOIN healthcare_location.gold.dim_health_center h
    ON c.HealthCenterID = h.HealthCenterID
ORDER BY c.AverageHoursPerCenter DESC
LIMIT 30;

--M02.10 — Inspect the distribution of centers by operating-hour ranges

WITH LocationSchedule AS (
    SELECT DISTINCT
        HealthCenterID,
        LocationID,
        ScheduleID,
        OperatingHoursPerWeek
    FROM healthcare_location.gold.fact_health_center_schedule
),
LocationHours AS (
    SELECT
        HealthCenterID,
        LocationID,
        AVG(OperatingHoursPerWeek) AS AverageHoursPerLocation
    FROM LocationSchedule
    GROUP BY HealthCenterID, LocationID
),
CenterHours AS (
    SELECT
        HealthCenterID,
        AVG(AverageHoursPerLocation) AS AverageHoursPerCenter
    FROM LocationHours
    GROUP BY HealthCenterID
),
HourRanges AS (
    SELECT
        HealthCenterID,
        AverageHoursPerCenter,
        CASE
            WHEN AverageHoursPerCenter = 0 THEN '0 hours'
            WHEN AverageHoursPerCenter > 0
                 AND AverageHoursPerCenter <= 20 THEN 'Above 0–20'
            WHEN AverageHoursPerCenter <= 40 THEN '20–40'
            WHEN AverageHoursPerCenter <= 60 THEN '40–60'
            WHEN AverageHoursPerCenter <= 80 THEN '60–80'
            WHEN AverageHoursPerCenter <= 100 THEN '80–100'
            ELSE 'Above 100'
        END AS OperatingHoursRange
    FROM CenterHours
    WHERE AverageHoursPerCenter IS NOT NULL
)
SELECT
    OperatingHoursRange,
    COUNT(*) AS TotalHealthCenters,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS CenterPercentage,
    MIN(AverageHoursPerCenter) AS MinimumHours,
    MAX(AverageHoursPerCenter) AS MaximumHours
FROM HourRanges
GROUP BY OperatingHoursRange
ORDER BY
    CASE OperatingHoursRange
        WHEN '0 hours' THEN 1
        WHEN 'Above 0–20' THEN 2
        WHEN '20–40' THEN 3
        WHEN '40–60' THEN 4
        WHEN '60–80' THEN 5
        WHEN '80–100' THEN 6
        ELSE 7
    END;





--M02_Healthcare_Center_Operating_Hours_Segmentation

WITH LocationSchedule AS (
    SELECT DISTINCT
        HealthCenterID,
        LocationID,
        ScheduleID,
        OperatingHoursPerWeek
    FROM healthcare_location.gold.fact_health_center_schedule
),
LocationHours AS (
    SELECT
        HealthCenterID,
        LocationID,
        AVG(OperatingHoursPerWeek) AS AverageHoursPerLocation
    FROM LocationSchedule
    GROUP BY HealthCenterID, LocationID
),
CenterHours AS (
    SELECT
        HealthCenterID,
        AVG(AverageHoursPerLocation) AS AverageHoursPerCenter
    FROM LocationHours
    GROUP BY HealthCenterID
),
SegmentedCenters AS (
    SELECT
        HealthCenterID,
        AverageHoursPerCenter,
        CASE
            WHEN AverageHoursPerCenter < 38 THEN 'Low'
            WHEN AverageHoursPerCenter < 47.37125 THEN 'Medium'
            ELSE 'High'
        END AS OperatingHoursSegment
    FROM CenterHours
    WHERE AverageHoursPerCenter IS NOT NULL
)
SELECT
    OperatingHoursSegment,
    COUNT(*) AS TotalHealthCenters,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS CenterPercentage,
    MIN(AverageHoursPerCenter) AS MinimumHours,
    MAX(AverageHoursPerCenter) AS MaximumHours
FROM SegmentedCenters
GROUP BY OperatingHoursSegment
ORDER BY
    CASE OperatingHoursSegment
        WHEN 'Low' THEN 1
        WHEN 'Medium' THEN 2
        WHEN 'High' THEN 3
    END;




    --M3:overview Healthcare Center Schedule Complexity
    
WITH CenterSchedules AS (
    SELECT
        HealthCenterID,
        COUNT(DISTINCT ScheduleID) AS TotalSchedules
    FROM healthcare_location.gold.fact_health_center_schedule
    GROUP BY HealthCenterID
),
Percentiles AS (
    SELECT DISTINCT
        PERCENTILE_CONT(0.25) WITHIN GROUP (
            ORDER BY TotalSchedules
        ) OVER () AS Q1,
        PERCENTILE_CONT(0.50) WITHIN GROUP (
            ORDER BY TotalSchedules
        ) OVER () AS MedianSchedules,
        PERCENTILE_CONT(0.75) WITHIN GROUP (
            ORDER BY TotalSchedules
        ) OVER () AS Q3
    FROM CenterSchedules
)
SELECT
    COUNT(*) AS TotalHealthCenters,
    MIN(TotalSchedules) AS MinimumSchedules,
    MAX(TotalSchedules) AS MaximumSchedules,
    CAST(AVG(TotalSchedules * 1.0) AS DECIMAL(10,2)) AS AverageSchedules,
    MAX(Q1) AS Q1,
    MAX(MedianSchedules) AS MedianSchedules,
    MAX(Q3) AS Q3
FROM CenterSchedules
CROSS JOIN Percentiles;
