--Cummulative analysis

--C01:
Use healthcare_location;

WITH FirstObserved AS (
    SELECT
        f.HealthCenterID,
        MIN(d.FullDate) AS FirstObservedDate
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_date d
        ON f.DateID = d.DateID
    GROUP BY
        f.HealthCenterID
),

YearlyNewCenters AS (
    SELECT
        YEAR(FirstObservedDate) AS ObservationYear,
        COUNT(*) AS NewHealthcareCenters
    FROM FirstObserved
    GROUP BY
        YEAR(FirstObservedDate)
)

SELECT
    ObservationYear,
    NewHealthcareCenters,

    SUM(NewHealthcareCenters) OVER (
        ORDER BY ObservationYear
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS CumulativeHealthcareCenters

FROM YearlyNewCenters
ORDER BY ObservationYear;


--C02 — Cumulative Healthcare Locations
WITH FirstObserved AS (
    SELECT
        f.LocationID,
        MIN(d.FullDate) AS FirstObservedDate
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_date d
        ON f.DateID = d.DateID
    GROUP BY
        f.LocationID
),

YearlyNewLocations AS (
    SELECT
        YEAR(FirstObservedDate) AS ObservationYear,
        COUNT(*) AS NewLocations
    FROM FirstObserved
    GROUP BY
        YEAR(FirstObservedDate)
)

SELECT
    ObservationYear,
    NewLocations,

    SUM(NewLocations) OVER (
        ORDER BY ObservationYear
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS CumulativeLocations

FROM YearlyNewLocations
ORDER BY ObservationYear;


--C03 — Cumulative Healthcare Sites
WITH FirstObserved AS (
    SELECT
        f.HealthCenterID,
        f.LocationID,
        MIN(d.FullDate) AS FirstObservedDate
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_date d
        ON f.DateID = d.DateID
    GROUP BY
        f.HealthCenterID,
        f.LocationID
),

YearlyNewSites AS (
    SELECT
        YEAR(FirstObservedDate) AS ObservationYear,
        COUNT(*) AS NewSites
    FROM FirstObserved
    GROUP BY
        YEAR(FirstObservedDate)
)

SELECT
    ObservationYear,
    NewSites,

    SUM(NewSites) OVER (
        ORDER BY ObservationYear
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS CumulativeSites

FROM YearlyNewSites
ORDER BY ObservationYear;


-- C04: Cumulative Schedule Records
S
--error analysis
SELECT
    COUNT(*) AS TotalRecords,
    COUNT(DISTINCT HealthCenterID) AS UniqueCenters,
    COUNT(DISTINCT LocationID) AS UniqueLocations,
    COUNT(DISTINCT CONCAT(
        HealthCenterID, '-', LocationID
    )) AS UniqueCenterLocationPairs
FROM healthcare_location.gold.fact_health_center_site;


SELECT
    LocationID,
    COUNT(DISTINCT HealthCenterID) AS CenterCount
FROM healthcare_location.gold.fact_health_center_site
GROUP BY LocationID
HAVING COUNT(DISTINCT HealthCenterID) > 1
ORDER BY CenterCount DESC;


SELECT *
FROM healthcare_location.gold.fact_health_center_schedule
LIMIT 20;



SELECT
    COUNT(*) AS LocationsWithMultipleCenters,
    SUM(CenterCount) AS TotalCenterLocationPairs
FROM (
    SELECT
        LocationID,
        COUNT(DISTINCT HealthCenterID) AS CenterCount
    FROM healthcare_location.gold.fact_health_center_site
    GROUP BY LocationID
    HAVING COUNT(DISTINCT HealthCenterID) > 1
) x;


select * from healthcare_location.healthcare_location.gold.fact_health_center_schedule;




SELECT
    f.*
FROM healthcare_location.gold.fact_health_center_site f
LEFT JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID
WHERE d.DateID IS NULL;



SELECT
    HealthCenterID,
    LocationID,
    DateID,
    ScheduleID,
    StatusID,
    COUNT(*) AS RecordCount,
    SUM(OperatingHoursPerWeek) AS TotalWeeklyHours
FROM healthcare_location.gold.fact_health_center_schedule
GROUP BY
    HealthCenterID,
    LocationID,
    DateID,
    ScheduleID,
    StatusID
HAVING COUNT(*) > 1
ORDER BY RecordCount DESC;
