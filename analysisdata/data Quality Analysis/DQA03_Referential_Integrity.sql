--DQA03 — Referential Integrity
SELECT
    'FactHealthCenterSite' AS FactTable,
    'HealthCenterID' AS ForeignKeyColumn,
    COUNT(*) AS TotalRows,
    SUM(CASE WHEN f.HealthCenterID IS NULL THEN 1 ELSE 0 END) AS NullKeys,
    SUM(CASE WHEN f.HealthCenterID IS NOT NULL
              AND d.HealthCenterID IS NULL THEN 1 ELSE 0 END) AS UnmatchedKeys
FROM gold.FactHealthCenterSite f
LEFT JOIN gold.DimHealthCenter d
    ON f.HealthCenterID = d.HealthCenterID

UNION ALL

SELECT
    'FactHealthCenterSite',
    'LocationID',
    COUNT(*),
    SUM(CASE WHEN f.LocationID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.LocationID IS NOT NULL
              AND d.LocationID IS NULL THEN 1 ELSE 0 END)
FROM gold.FactHealthCenterSite f
LEFT JOIN gold.DimLocation d
    ON f.LocationID = d.LocationID

UNION ALL

SELECT
    'FactHealthCenterSite',
    'StatusID',
    COUNT(*),
    SUM(CASE WHEN f.StatusID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.StatusID IS NOT NULL
              AND d.StatusID IS NULL THEN 1 ELSE 0 END)
FROM gold.FactHealthCenterSite f
LEFT JOIN gold.DimStatus d
    ON f.StatusID = d.StatusID

UNION ALL

SELECT
    'FactHealthCenterSite',
    'ScheduleID',
    COUNT(*),
    SUM(CASE WHEN f.ScheduleID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.ScheduleID IS NOT NULL
              AND d.ScheduleID IS NULL THEN 1 ELSE 0 END)
FROM gold.FactHealthCenterSite f
LEFT JOIN gold.DimSchedule d
    ON f.ScheduleID = d.ScheduleID

UNION ALL

SELECT
    'FactHealthCenterSite',
    'DateID',
    COUNT(*),
    SUM(CASE WHEN f.DateID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.DateID IS NOT NULL
              AND d.DateID IS NULL THEN 1 ELSE 0 END)
FROM gold.FactHealthCenterSite f
LEFT JOIN gold.DimDate d
    ON f.DateID = d.DateID

UNION ALL

SELECT
    'FactHealthCenterSchedule',
    'HealthCenterID',
    COUNT(*),
    SUM(CASE WHEN f.HealthCenterID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.HealthCenterID IS NOT NULL
              AND d.HealthCenterID IS NULL THEN 1 ELSE 0 END)
FROM gold.FactHealthCenterSchedule f
LEFT JOIN gold.DimHealthCenter d
    ON f.HealthCenterID = d.HealthCenterID

UNION ALL

SELECT
    'FactHealthCenterSchedule',
    'LocationID',
    COUNT(*),
    SUM(CASE WHEN f.LocationID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.LocationID IS NOT NULL
              AND d.LocationID IS NULL THEN 1 ELSE 0 END)
FROM gold.FactHealthCenterSchedule f
LEFT JOIN gold.DimLocation d
    ON f.LocationID = d.LocationID

UNION ALL

SELECT
    'FactHealthCenterSchedule',
    'StatusID',
    COUNT(*),
    SUM(CASE WHEN f.StatusID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.StatusID IS NOT NULL
              AND d.StatusID IS NULL THEN 1 ELSE 0 END)
FROM gold.FactHealthCenterSchedule f
LEFT JOIN gold.DimStatus d
    ON f.StatusID = d.StatusID

UNION ALL

SELECT
    'FactHealthCenterSchedule',
    'ScheduleID',
    COUNT(*),
    SUM(CASE WHEN f.ScheduleID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.ScheduleID IS NOT NULL
              AND d.ScheduleID IS NULL THEN 1 ELSE 0 END)
FROM gold.FactHealthCenterSchedule f
LEFT JOIN gold.DimSchedule d
    ON f.ScheduleID = d.ScheduleID

UNION ALL

SELECT
    'FactHealthCenterSchedule',
    'DateID',
    COUNT(*),
    SUM(CASE WHEN f.DateID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.DateID IS NOT NULL
              AND d.DateID IS NULL THEN 1 ELSE 0 END)
FROM gold.FactHealthCenterSchedule f
LEFT JOIN gold.DimDate d
    ON f.DateID = d.DateID;

    --DQA03.2 — Check dimension primary-key uniqueness
    SELECT
    'DimHealthCenter' AS TableName,
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT HealthCenterID) AS DistinctKeys,
    SUM(CASE WHEN HealthCenterID IS NULL THEN 1 ELSE 0 END) AS NullKeys
FROM gold.DimHealthCenter

UNION ALL

SELECT
    'DimLocation',
    COUNT(*),
    COUNT(DISTINCT LocationID),
    SUM(CASE WHEN LocationID IS NULL THEN 1 ELSE 0 END)
FROM gold.DimLocation

UNION ALL

SELECT
    'DimStatus',
    COUNT(*),
    COUNT(DISTINCT StatusID),
    SUM(CASE WHEN StatusID IS NULL THEN 1 ELSE 0 END)
FROM gold.DimStatus

UNION ALL

SELECT
    'DimSchedule',
    COUNT(*),
    COUNT(DISTINCT ScheduleID),
    SUM(CASE WHEN ScheduleID IS NULL THEN 1 ELSE 0 END)
FROM gold.DimSchedule

UNION ALL

SELECT
    'DimDate',
    COUNT(*),
    COUNT(DISTINCT DateID),
    SUM(CASE WHEN DateID IS NULL THEN 1 ELSE 0 END)
FROM gold.DimDate;