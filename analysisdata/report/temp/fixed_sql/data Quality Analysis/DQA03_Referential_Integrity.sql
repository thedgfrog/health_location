--DQA03 — Referential Integrity
SELECT
    'healthcare_location.gold.fact_health_center_site' AS FactTable,
    'HealthCenterID' AS ForeignKeyColumn,
    COUNT(*) AS TotalRows,
    SUM(CASE WHEN f.HealthCenterID IS NULL THEN 1 ELSE 0 END) AS NullKeys,
    SUM(CASE WHEN f.HealthCenterID IS NOT NULL
              AND d.HealthCenterID IS NULL THEN 1 ELSE 0 END) AS UnmatchedKeys
FROM healthcare_location.gold.fact_health_center_site f
LEFT JOIN healthcare_location.gold.dim_health_center d
    ON f.HealthCenterID = d.HealthCenterID

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_site',
    'LocationID',
    COUNT(*),
    SUM(CASE WHEN f.LocationID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.LocationID IS NOT NULL
              AND d.LocationID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_site f
LEFT JOIN healthcare_location.gold.dim_location d
    ON f.LocationID = d.LocationID

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_site',
    'StatusID',
    COUNT(*),
    SUM(CASE WHEN f.StatusID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.StatusID IS NOT NULL
              AND d.StatusID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_site f
LEFT JOIN healthcare_location.gold.dim_status d
    ON f.StatusID = d.StatusID

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_site',
    'ScheduleID',
    COUNT(*),
    SUM(CASE WHEN f.ScheduleID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.ScheduleID IS NOT NULL
              AND d.ScheduleID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_site f
LEFT JOIN healthcare_location.gold.dim_schedule d
    ON f.ScheduleID = d.ScheduleID

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_site',
    'DateID',
    COUNT(*),
    SUM(CASE WHEN f.DateID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.DateID IS NOT NULL
              AND d.DateID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_site f
LEFT JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_schedule',
    'HealthCenterID',
    COUNT(*),
    SUM(CASE WHEN f.HealthCenterID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.HealthCenterID IS NOT NULL
              AND d.HealthCenterID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_schedule f
LEFT JOIN healthcare_location.gold.dim_health_center d
    ON f.HealthCenterID = d.HealthCenterID

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_schedule',
    'LocationID',
    COUNT(*),
    SUM(CASE WHEN f.LocationID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.LocationID IS NOT NULL
              AND d.LocationID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_schedule f
LEFT JOIN healthcare_location.gold.dim_location d
    ON f.LocationID = d.LocationID

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_schedule',
    'StatusID',
    COUNT(*),
    SUM(CASE WHEN f.StatusID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.StatusID IS NOT NULL
              AND d.StatusID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_schedule f
LEFT JOIN healthcare_location.gold.dim_status d
    ON f.StatusID = d.StatusID

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_schedule',
    'ScheduleID',
    COUNT(*),
    SUM(CASE WHEN f.ScheduleID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.ScheduleID IS NOT NULL
              AND d.ScheduleID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_schedule f
LEFT JOIN healthcare_location.gold.dim_schedule d
    ON f.ScheduleID = d.ScheduleID

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_schedule',
    'DateID',
    COUNT(*),
    SUM(CASE WHEN f.DateID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN f.DateID IS NOT NULL
              AND d.DateID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_schedule f
LEFT JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID;


    --DQA03.2 — Check dimension primary-key uniqueness
    SELECT
    'healthcare_location.gold.dim_health_center' AS TableName,
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT HealthCenterID) AS DistinctKeys,
    SUM(CASE WHEN HealthCenterID IS NULL THEN 1 ELSE 0 END) AS NullKeys
FROM healthcare_location.gold.dim_health_center

UNION ALL

SELECT
    'healthcare_location.gold.dim_location',
    COUNT(*),
    COUNT(DISTINCT LocationID),
    SUM(CASE WHEN LocationID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.dim_location

UNION ALL

SELECT
    'healthcare_location.gold.dim_status',
    COUNT(*),
    COUNT(DISTINCT StatusID),
    SUM(CASE WHEN StatusID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.dim_status

UNION ALL

SELECT
    'healthcare_location.gold.dim_schedule',
    COUNT(*),
    COUNT(DISTINCT ScheduleID),
    SUM(CASE WHEN ScheduleID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.dim_schedule

UNION ALL

SELECT
    'healthcare_location.gold.dim_date',
    COUNT(*),
    COUNT(DISTINCT DateID),
    SUM(CASE WHEN DateID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.dim_date;
