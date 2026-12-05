--DQA01 — Missing Values Analysis

USE Heathcare_location;
GO

SELECT
    'FactHealthCenterSite' AS TableName,
    COUNT(*) AS TotalRows,
    SUM(CASE WHEN HealthCenterID IS NULL THEN 1 ELSE 0 END) AS MissingHealthCenterID,
    SUM(CASE WHEN LocationID IS NULL THEN 1 ELSE 0 END) AS MissingLocationID,
    SUM(CASE WHEN StatusID IS NULL THEN 1 ELSE 0 END) AS MissingStatusID,
    SUM(CASE WHEN ScheduleID IS NULL THEN 1 ELSE 0 END) AS MissingScheduleID,
    SUM(CASE WHEN DateID IS NULL THEN 1 ELSE 0 END) AS MissingDateID,
    SUM(CASE WHEN SiteName IS NULL THEN 1 ELSE 0 END) AS MissingSiteName,
    SUM(CASE WHEN MedicareBillingNumber IS NULL THEN 1 ELSE 0 END) AS MissingMedicareBillingNumber,
    SUM(CASE WHEN NPINumber IS NULL THEN 1 ELSE 0 END) AS MissingNPINumber
FROM gold.FactHealthCenterSite

UNION ALL

SELECT
    'FactHealthCenterSchedule',
    COUNT(*),
    SUM(CASE WHEN HealthCenterID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN LocationID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN StatusID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN ScheduleID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN DateID IS NULL THEN 1 ELSE 0 END),
    NULL,
    NULL,
    NULL
FROM gold.FactHealthCenterSchedule;
--DQA01.1 — Investigate the 7 missing DateIDs

-- Missing DateID in FactHealthCenterSite
WITH MissingDateRecords AS (
    SELECT
        'FactHealthCenterSite' AS TableName,
        FactSiteKey AS FactKey,
        SourceRowID,
        HealthCenterID,
        LocationID,
        StatusID,
        ScheduleID,
        DateID
    FROM gold.FactHealthCenterSite
    WHERE DateID IS NULL

    UNION ALL

    SELECT
        'FactHealthCenterSchedule' AS TableName,
        FactScheduleKey AS FactKey,
        SourceRowID,
        HealthCenterID,
        LocationID,
        StatusID,
        ScheduleID,
        DateID
    FROM gold.FactHealthCenterSchedule
    WHERE DateID IS NULL
)
SELECT *
FROM MissingDateRecords
ORDER BY TableName, SourceRowID;

--DQA01.2 — Check surrounding records
SELECT
    f.SourceRowID,
    f.HealthCenterID,
    h.HealthCenterName,
    f.LocationID,
    f.ScheduleID,
    s.OperatingScheduleID,
    s.OperationalScheduleDescription,
    s.OperatingHoursPerWeek,
    f.DateID,
    d.FullDate,
    f.SiteName
FROM gold.FactHealthCenterSite f
LEFT JOIN gold.DimHealthCenter h
    ON f.HealthCenterID = h.HealthCenterID
LEFT JOIN gold.DimSchedule s
    ON f.ScheduleID = s.ScheduleID
LEFT JOIN gold.DimDate d
    ON f.DateID = d.DateID
WHERE f.HealthCenterID = 4327
  AND f.LocationID = 29998
ORDER BY f.SourceRowID;
--DQA01.3 — Investigate missing Medicare and NPI numbers

SELECT
    h.HealthCenterType,
    COUNT(*) AS TotalRecords,

    SUM(CASE
        WHEN f.MedicareBillingNumber IS NULL THEN 1
        ELSE 0
    END) AS MissingMedicare,

    CAST(
        100.0 * SUM(CASE
            WHEN f.MedicareBillingNumber IS NULL THEN 1
            ELSE 0
        END) / COUNT(*) AS DECIMAL(5,2)
    ) AS MissingMedicarePct,

    SUM(CASE
        WHEN f.NPINumber IS NULL THEN 1
        ELSE 0
    END) AS MissingNPI,

    CAST(
        100.0 * SUM(CASE
            WHEN f.NPINumber IS NULL THEN 1
            ELSE 0
        END) / COUNT(*) AS DECIMAL(5,2)
    ) AS MissingNPIPct,

    SUM(CASE
        WHEN f.MedicareBillingNumber IS NULL
         AND f.NPINumber IS NULL THEN 1
        ELSE 0
    END) AS MissingBoth

FROM gold.FactHealthCenterSite f
JOIN gold.DimHealthCenter h
    ON f.HealthCenterID = h.HealthCenterID
GROUP BY h.HealthCenterType
ORDER BY TotalRecords DESC;
--DQA01.4 — Check missing identifiers by healthcare center
SELECT
    f.HealthCenterID,
    h.HealthCenterName,
    h.HealthCenterType,

    COUNT(*) AS TotalSiteRecords,

    SUM(CASE
        WHEN f.MedicareBillingNumber IS NULL THEN 1
        ELSE 0
    END) AS MissingMedicare,

    SUM(CASE
        WHEN f.NPINumber IS NULL THEN 1
        ELSE 0
    END) AS MissingNPI,

    SUM(CASE
        WHEN f.MedicareBillingNumber IS NULL
         AND f.NPINumber IS NULL THEN 1
        ELSE 0
    END) AS MissingBoth

FROM gold.FactHealthCenterSite f
JOIN gold.DimHealthCenter h
    ON f.HealthCenterID = h.HealthCenterID

GROUP BY
    f.HealthCenterID,
    h.HealthCenterName,
    h.HealthCenterType

HAVING
    SUM(CASE
        WHEN f.MedicareBillingNumber IS NULL
         AND f.NPINumber IS NULL THEN 1
        ELSE 0
    END) > 0
    ORDER BY MissingBoth DESC;






    --DQA01.5 — Missing values in dimension tables
SELECT
    'DimHealthCenter' AS TableName,
    COUNT(*) AS TotalRows,
    SUM(CASE WHEN HealthCenterName IS NULL THEN 1 ELSE 0 END) AS MissingName,
    SUM(CASE WHEN HealthCenterType IS NULL THEN 1 ELSE 0 END) AS MissingType,
    SUM(CASE WHEN OperatorDescription IS NULL THEN 1 ELSE 0 END) AS MissingOperator,
    SUM(CASE WHEN GranteeOrganizationType IS NULL THEN 1 ELSE 0 END) AS MissingOrganizationType
FROM gold.DimHealthCenter

UNION ALL

SELECT
    'DimLocation',
    COUNT(*),
    SUM(CASE WHEN SiteAddress IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN SiteCity IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN StateAbbreviation IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN CountyName IS NULL THEN 1 ELSE 0 END)
FROM gold.DimLocation

UNION ALL

SELECT
    'DimSchedule',
    COUNT(*),
    SUM(CASE WHEN OperationalScheduleDescription IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN OperatingCalendar IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN OperatingHoursPerWeek IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN OperatingCalendarKey IS NULL THEN 1 ELSE 0 END)
FROM gold.DimSchedule;

--DQA01.6 — Inspect the affected dimension records
SELECT
    'DimHealthCenter' AS TableName,
    CAST(HealthCenterID AS VARCHAR(50)) AS RecordID,
    HealthCenterName AS Description,
    HealthCenterType AS Category
FROM gold.DimHealthCenter
WHERE HealthCenterName IS NULL

UNION ALL

SELECT
    'DimLocation',
    CAST(LocationID AS VARCHAR(50)),
    SiteAddress,
    SiteCity
FROM gold.DimLocation
WHERE SiteAddress IS NULL
   OR SiteCity IS NULL
   OR CountyName IS NULL

UNION ALL

SELECT
    'DimSchedule',
    CAST(ScheduleID AS VARCHAR(50)),
    OperationalScheduleDescription,
    CAST(OperatingHoursPerWeek AS VARCHAR(50))
FROM gold.DimSchedule
WHERE OperatingHoursPerWeek IS NULL;


--DQA01.7 — Final inspection of missing location attributes
SELECT
    LocationID,
    SiteAddress,
    SiteCity,
    StateAbbreviation,
    PostalCode,
    CountyName,
    CountyEquivalentName,
    CountyDescription,
    CountyFIPS,
    LocationTypeDescription,
    LocationSettingDescription
FROM gold.DimLocation
WHERE SiteAddress IS NULL
   OR SiteCity IS NULL
   OR CountyName IS NULL
ORDER BY LocationID;