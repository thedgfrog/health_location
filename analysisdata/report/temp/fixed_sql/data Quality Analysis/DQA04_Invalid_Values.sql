SELECT
    COUNT(*) AS TotalLocations,

    SUM(CASE WHEN Latitude IS NULL THEN 1 ELSE 0 END) AS MissingLatitude,
    SUM(CASE WHEN Longitude IS NULL THEN 1 ELSE 0 END) AS MissingLongitude,

    SUM(CASE
        WHEN Latitude IS NOT NULL
         AND (Latitude < -90 OR Latitude > 90)
        THEN 1 ELSE 0
    END) AS InvalidLatitude,

    SUM(CASE
        WHEN Longitude IS NOT NULL
         AND (Longitude < -180 OR Longitude > 180)
        THEN 1 ELSE 0
    END) AS InvalidLongitude

FROM healthcare_location.gold.dim_location;


--DQA04.2 — Operating Hours Validation
SELECT
    COUNT(*) AS TotalRows,

    SUM(CASE WHEN OperatingHoursPerWeek IS NULL
        THEN 1 ELSE 0 END) AS MissingHours,

    SUM(CASE WHEN OperatingHoursPerWeek < 0
        THEN 1 ELSE 0 END) AS NegativeHours,

    SUM(CASE WHEN OperatingHoursPerWeek > 168
        THEN 1 ELSE 0 END) AS Above168Hours,

    SUM(CASE WHEN OperatingHoursPerWeek = 0
        THEN 1 ELSE 0 END) AS ZeroHours,

    MIN(OperatingHoursPerWeek) AS MinimumHours,
    MAX(OperatingHoursPerWeek) AS MaximumHours

FROM healthcare_location.gold.fact_health_center_schedule;


--DQA04.3 — Validate site and schedule counts
SELECT
    'healthcare_location.gold.fact_health_center_site' AS TableName,
    COUNT(*) AS TotalRows,
    SUM(CASE WHEN SiteCount IS NULL THEN 1 ELSE 0 END) AS MissingCount,
    SUM(CASE WHEN SiteCount = 0 THEN 1 ELSE 0 END) AS ZeroCount,
    SUM(CASE WHEN SiteCount < 0 THEN 1 ELSE 0 END) AS NegativeCount,
    MIN(SiteCount) AS MinimumCount,
    MAX(SiteCount) AS MaximumCount
FROM healthcare_location.gold.fact_health_center_site

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_schedule',
    COUNT(*),
    SUM(CASE WHEN ScheduleCount IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN ScheduleCount = 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN ScheduleCount < 0 THEN 1 ELSE 0 END),
    MIN(ScheduleCount),
    MAX(ScheduleCount)
FROM healthcare_location.gold.fact_health_center_schedule;


--DQA04.4 — Date validity
SELECT
    COUNT(*) AS TotalRows,

    SUM(CASE
        WHEN FullDate IS NULL THEN 1
        ELSE 0
    END) AS MissingFullDate,

    SUM(CASE
        WHEN FullDate IS NOT NULL
         AND TRY_CONVERT(INT, CONVERT(CHAR(8), FullDate, 112)) <> DateID
        THEN 1
        ELSE 0
    END) AS DateIDMismatch,

    MIN(FullDate) AS EarliestDate,
    MAX(FullDate) AS LatestDate

FROM healthcare_location.gold.dim_date;
