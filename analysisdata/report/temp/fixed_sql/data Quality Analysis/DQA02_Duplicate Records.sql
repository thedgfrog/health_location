--DQA02.1 — Exact duplicate business records
	SELECT
    'healthcare_location.gold.fact_health_center_site' AS TableName,
    HealthCenterID,
    LocationID,
    StatusID,
    ScheduleID,
    DateID,
    COUNT(*) AS DuplicateCount
FROM healthcare_location.gold.fact_health_center_site
GROUP BY
    HealthCenterID,
    LocationID,
    StatusID,
    ScheduleID,
    DateID
HAVING COUNT(*) > 1

UNION ALL

SELECT
    'healthcare_location.gold.fact_health_center_schedule',
    HealthCenterID,
    LocationID,
    StatusID,
    ScheduleID,
    DateID,
    COUNT(*)
FROM healthcare_location.gold.fact_health_center_schedule
GROUP BY
    HealthCenterID,
    LocationID,
    StatusID,
    ScheduleID,
    DateID
HAVING COUNT(*) > 1

ORDER BY TableName, DuplicateCount DESC;



--DQA02.2 — Inspect one repeated combination
SELECT
    FactSiteKey,
    SourceRowID,
    HealthCenterID,
    LocationID,
    StatusID,
    ScheduleID,
    DateID,
    SiteName,
    MedicareBillingNumber,
    NPINumber
FROM healthcare_location.gold.fact_health_center_site
WHERE HealthCenterID = 3318
  AND LocationID = 28008
  AND StatusID = 2
  AND ScheduleID = 694
  AND DateID = 20190705
ORDER BY SourceRowID;



SELECT
    FactScheduleKey,
    SourceRowID,
    HealthCenterID,
    LocationID,
    StatusID,
    ScheduleID,
    DateID,
    OperatingHoursPerWeek,
    ScheduleCount
FROM healthcare_location.gold.fact_health_center_schedule
WHERE HealthCenterID = 3318
  AND LocationID = 28008
  AND StatusID = 2
  AND ScheduleID = 694
  AND DateID = 20190705
ORDER BY SourceRowID;




--DQA02.3 — Check whether this pattern occurs across the database
SELECT
    HealthCenterID,
    LocationID,
    StatusID,
    ScheduleID,
    DateID,

    COUNT(*) AS TotalRows,
    COUNT(DISTINCT SourceRowID) AS DistinctSourceRows,

    COUNT(DISTINCT SiteName) AS DistinctSiteNames,
    COUNT(DISTINCT MedicareBillingNumber) AS DistinctMedicareNumbers,
    COUNT(DISTINCT NPINumber) AS DistinctNPINumbers

FROM healthcare_location.gold.fact_health_center_site

GROUP BY
    HealthCenterID,
    LocationID,
    StatusID,
    ScheduleID,
    DateID

HAVING COUNT(*) > 1

ORDER BY TotalRows DESC;



--inspect the conflicting records
SELECT
    f.FactSiteKey,
    f.SourceRowID,
    f.HealthCenterID,
    h.HealthCenterName,
    f.LocationID,
    f.DateID,
    f.ScheduleID,
    f.SiteName,
    f.MedicareBillingNumber,
    f.NPINumber
FROM healthcare_location.gold.fact_health_center_site f
LEFT JOIN healthcare_location.gold.dim_health_center h
    ON f.HealthCenterID = h.HealthCenterID
WHERE f.HealthCenterID = 3211
  AND f.LocationID = 25752
  AND f.StatusID = 2
  AND f.ScheduleID = 814
  AND f.DateID = 19910101
ORDER BY f.SourceRowID;



--— compare the two dates
SELECT
    f.DateID,
    f.SiteName,
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT f.SourceRowID) AS DistinctSourceRows,
    MIN(f.SourceRowID) AS FirstSourceRowID,
    MAX(f.SourceRowID) AS LastSourceRowID
FROM healthcare_location.gold.fact_health_center_site f
WHERE f.HealthCenterID = 3211
  AND f.LocationID = 25752
  AND f.StatusID = 2
  AND f.ScheduleID = 814
  AND f.DateID IN (19910101, 19940101)
GROUP BY
    f.DateID,
    f.SiteName
ORDER BY
    f.DateID,
    f.SiteName;


    --verify whether the seven repetitions come from seven source blocks
    SELECT
    ((SourceRowID - 1) / 18057) + 1 AS SourceBlock,
    COUNT(*) AS TotalRows,
    MIN(SourceRowID) AS MinSourceRowID,
    MAX(SourceRowID) AS MaxSourceRowID,
    COUNT(DISTINCT HealthCenterID) AS DistinctCenters,
    COUNT(DISTINCT LocationID) AS DistinctLocations
FROM healthcare_location.gold.fact_health_center_site
GROUP BY ((SourceRowID - 1) / 18057) + 1
ORDER BY SourceBlock;


--compare matching row positions across all seven blocks

;
WITH RowPattern AS
(
    SELECT
        ((SourceRowID - 1) % 18057) + 1 AS RowPosition,
        COUNT(*) AS TotalRows,
        COUNT(DISTINCT HealthCenterID) AS DistinctCenters,
        COUNT(DISTINCT LocationID) AS DistinctLocations,
        COUNT(DISTINCT StatusID) AS DistinctStatuses,
        COUNT(DISTINCT ScheduleID) AS DistinctSchedules,
        COUNT(DISTINCT DateID) AS DistinctDates,
        COUNT(DISTINCT SiteName) AS DistinctSiteNames
    FROM healthcare_location.gold.fact_health_center_site
    GROUP BY ((SourceRowID - 1) % 18057) + 1
)
SELECT
    COUNT(*) AS TotalRowPositions,

    SUM(CASE WHEN TotalRows = 7 THEN 1 ELSE 0 END)
        AS PositionsPresentInAllSevenBlocks,

    SUM(CASE WHEN DistinctCenters = 1
              AND DistinctLocations = 1
              AND DistinctStatuses = 1
              AND DistinctSchedules = 1
             THEN 1 ELSE 0 END)
        AS PositionsWithSameCenterLocationStatusSchedule,

    SUM(CASE WHEN DistinctDates > 1 THEN 1 ELSE 0 END)
        AS PositionsWithDifferentDates,

    SUM(CASE WHEN DistinctSiteNames > 1 THEN 1 ELSE 0 END)
        AS PositionsWithDifferentSiteNames
FROM RowPattern;


--DQA02.4 — Check all remaining site attributes
;
WITH RowPattern AS
(
    SELECT
        ((SourceRowID - 1) % 18057) + 1 AS RowPosition,
        COUNT(*) AS TotalRows,

        COUNT(DISTINCT SiteCount) AS DistinctSiteCounts,

        COUNT(DISTINCT SiteName) AS DistinctSiteNames,
        COUNT(SiteName) AS NonNullSiteNames,

        COUNT(DISTINCT MedicareBillingNumber) AS DistinctMedicareNumbers,
        COUNT(MedicareBillingNumber) AS NonNullMedicareNumbers,

        COUNT(DISTINCT NPINumber) AS DistinctNPINumbers,
        COUNT(NPINumber) AS NonNullNPINumbers

    FROM healthcare_location.gold.fact_health_center_site
    GROUP BY ((SourceRowID - 1) % 18057) + 1
)
SELECT
    COUNT(*) AS TotalRowPositions,

    SUM(CASE WHEN TotalRows = 7 THEN 1 ELSE 0 END) AS CompleteSevenRowGroups,

    SUM(CASE WHEN DistinctSiteCounts > 1 THEN 1 ELSE 0 END) AS DifferentSiteCounts,

    SUM(CASE WHEN DistinctSiteNames > 1
              OR (NonNullSiteNames > 0 AND NonNullSiteNames < 7)
             THEN 1 ELSE 0 END) AS InconsistentSiteNames,

    SUM(CASE WHEN DistinctMedicareNumbers > 1
              OR (NonNullMedicareNumbers > 0 AND NonNullMedicareNumbers < 7)
             THEN 1 ELSE 0 END) AS InconsistentMedicareNumbers,

    SUM(CASE WHEN DistinctNPINumbers > 1
              OR (NonNullNPINumbers > 0 AND NonNullNPINumbers < 7)
             THEN 1 ELSE 0 END) AS InconsistentNPINumbers

FROM RowPattern;

--check healthcare_location.gold.fact_health_center_schedule

;
WITH RowPattern AS
(
    SELECT
        ((SourceRowID - 1) % 18057) + 1 AS RowPosition,
        COUNT(*) AS TotalRows,

        COUNT(DISTINCT HealthCenterID) AS DistinctCenters,
        COUNT(DISTINCT LocationID) AS DistinctLocations,
        COUNT(DISTINCT StatusID) AS DistinctStatuses,
        COUNT(DISTINCT ScheduleID) AS DistinctSchedules,
        COUNT(DISTINCT DateID) AS DistinctDates,
        COUNT(DISTINCT OperatingHoursPerWeek) AS DistinctHours,
        COUNT(DISTINCT ScheduleCount) AS DistinctScheduleCounts

    FROM healthcare_location.gold.fact_health_center_schedule
    GROUP BY ((SourceRowID - 1) % 18057) + 1
)
SELECT
    COUNT(*) AS TotalRowPositions,

    SUM(CASE WHEN TotalRows = 7 THEN 1 ELSE 0 END)
        AS CompleteSevenRowGroups,

    SUM(CASE WHEN DistinctCenters = 1
              AND DistinctLocations = 1
              AND DistinctStatuses = 1
              AND DistinctSchedules = 1
              AND DistinctDates = 1
              AND DistinctHours <= 1
              AND DistinctScheduleCounts <= 1
             THEN 1 ELSE 0 END)
        AS IdenticalBusinessAttributeGroups

FROM RowPattern;


--DQA02.5 — Find the exceptional group
SELECT
    ((SourceRowID - 1) % 18057) + 1 AS RowPosition,
    COUNT(*) AS TotalRows,

    COUNT(DISTINCT HealthCenterID) AS DistinctCenters,
    COUNT(DISTINCT LocationID) AS DistinctLocations,
    COUNT(DISTINCT StatusID) AS DistinctStatuses,
    COUNT(DISTINCT ScheduleID) AS DistinctSchedules,
    COUNT(DISTINCT DateID) AS DistinctDates,
    COUNT(DISTINCT OperatingHoursPerWeek) AS DistinctHours,
    COUNT(DISTINCT ScheduleCount) AS DistinctScheduleCounts,

    COUNT(DateID) AS NonNullDates,
    COUNT(OperatingHoursPerWeek) AS NonNullHours,
    COUNT(ScheduleCount) AS NonNullScheduleCounts

FROM healthcare_location.gold.fact_health_center_schedule
GROUP BY ((SourceRowID - 1) % 18057) + 1
HAVING
       COUNT(DISTINCT HealthCenterID) > 1
    OR COUNT(DISTINCT LocationID) > 1
    OR COUNT(DISTINCT StatusID) > 1
    OR COUNT(DISTINCT ScheduleID) > 1
    OR COUNT(DISTINCT DateID) > 1
    OR COUNT(DISTINCT OperatingHoursPerWeek) > 1
    OR COUNT(DISTINCT ScheduleCount) > 1
    OR (COUNT(DateID) BETWEEN 1 AND 6)
    OR (COUNT(OperatingHoursPerWeek) BETWEEN 1 AND 6)
    OR (COUNT(ScheduleCount) BETWEEN 1 AND 6);


    /*
    Interpretation
1. Both fact tables contain seven consecutive blocks of 18,057 records.
2. The Site fact has identical business attributes across all seven copies.
3. The Schedule fact has one exceptional group in the initial comparison. The subsequent investigation did not identify a clear conflicting group.
4. The repeated records are likely caused by an upstream data-loading or extraction process, but we cannot confirm the exact cause without examining the source/ETL process.


    */
