USE healthcare_location;


---	S01 — Healthcare Centers by Type 
WITH CenterBase AS (
    SELECT DISTINCT
        f.HealthCenterID,
        h.HealthCenterTypeDescription
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_health_center h
        ON f.HealthCenterID = h.HealthCenterID
),
TypeDistribution AS (
    SELECT
        COALESCE(
            HealthCenterTypeDescription,
            'Unknown / Missing'
        ) AS HealthCenterTypeDescription,
        COUNT(DISTINCT HealthCenterID) AS TotalHealthCenters
    FROM CenterBase
    GROUP BY HealthCenterTypeDescription
)
SELECT
    HealthCenterTypeDescription,
    TotalHealthCenters,
    SUM(TotalHealthCenters) OVER () AS OverallHealthCenters,
    CAST(
        TotalHealthCenters * 100.0
        / NULLIF(SUM(TotalHealthCenters) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS CenterPercentage
FROM TypeDistribution
ORDER BY TotalHealthCenters DESC;


--SE02 — Healthcare Center Operator Distribution

WITH OperatorDistribution AS (
    SELECT
        h.OperatorDescription,
        COUNT(DISTINCT f.HealthCenterID) AS TotalHealthCenters
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_health_center h
        ON f.HealthCenterID = h.HealthCenterID
    GROUP BY h.OperatorDescription
)
SELECT
    COALESCE(OperatorDescription, 'Unknown / Missing') AS OperatorDescription,
    TotalHealthCenters,
    SUM(TotalHealthCenters) OVER () AS OverallHealthCenters,
    CAST(
        TotalHealthCenters * 100.0
        / NULLIF(SUM(TotalHealthCenters) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS CenterPercentage
FROM OperatorDistribution
ORDER BY TotalHealthCenters DESC;

--SE03 — Healthcare Center Organization Type

SELECT
    COALESCE(
        GranteeOrganizationType,
        'Unknown / Missing'
    ) AS GranteeOrganizationType,
    COUNT(DISTINCT HealthCenterID) AS TotalHealthCenters,
    CAST(
        COUNT(DISTINCT HealthCenterID) * 100.0
        / SUM(COUNT(DISTINCT HealthCenterID)) OVER ()
        AS DECIMAL(10,2)
    ) AS CenterPercentage
FROM healthcare_location.gold.dim_health_center
GROUP BY GranteeOrganizationType
ORDER BY TotalHealthCenters DESC;



---	SE04 — Healthcare Center Type × Organization Type


SELECT
    h.HealthCenterTypeDescription,
    h.GranteeOrganizationType,
    COUNT(DISTINCT f.HealthCenterID) AS TotalHealthCenters,
    CAST(
        COUNT(DISTINCT f.HealthCenterID) * 100.0
        / SUM(COUNT(DISTINCT f.HealthCenterID)) OVER (
            PARTITION BY h.HealthCenterTypeDescription
        )
        AS DECIMAL(10,2)
    ) AS PercentageWithinCenterType
FROM healthcare_location.gold.fact_health_center_site f
JOIN healthcare_location.gold.dim_health_center h
    ON f.HealthCenterID = h.HealthCenterID
GROUP BY
    h.HealthCenterTypeDescription,
    h.GranteeOrganizationType
ORDER BY
    h.HealthCenterTypeDescription,
    TotalHealthCenters DESC;



--o	SE05 — Healthcare Center Size Segmentation by Type

WITH CenterLocations AS (
    SELECT
        HealthCenterID,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM healthcare_location.gold.fact_health_center_site
    GROUP BY HealthCenterID
),
CenterBase AS (
    SELECT
        c.HealthCenterID,
        c.TotalLocations,
        h.HealthCenterTypeDescription,
        CASE
            WHEN c.TotalLocations <= 2 THEN 'Small'
            WHEN c.TotalLocations <= 6 THEN 'Medium'
            ELSE 'Large'
        END AS CenterSize
    FROM CenterLocations c
    JOIN healthcare_location.gold.dim_health_center h
        ON c.HealthCenterID = h.HealthCenterID
)
SELECT
    HealthCenterTypeDescription,
    CenterSize,
    COUNT(*) AS TotalHealthCenters,
    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (
            PARTITION BY HealthCenterTypeDescription
        )
        AS DECIMAL(10,2)
    ) AS PercentageWithinCenterType
FROM CenterBase
GROUP BY
    HealthCenterTypeDescription,
    CenterSize
ORDER BY
    HealthCenterTypeDescription,
    CASE CenterSize
        WHEN 'Small' THEN 1
        WHEN 'Medium' THEN 2
        WHEN 'Large' THEN 3
    END;



--SE06 — Operating Hours Segment by Healthcare Center Type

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
CenterBase AS (
    SELECT DISTINCT
        f.HealthCenterID,
        h.HealthCenterTypeDescription,
        ch.AverageHoursPerCenter,
        CASE
            WHEN ch.AverageHoursPerCenter IS NULL
                THEN 'No Available Hours'
            WHEN ch.AverageHoursPerCenter < 38
                THEN 'Low'
            WHEN ch.AverageHoursPerCenter < 47.37125
                THEN 'Medium'
            ELSE 'High'
        END AS OperatingHoursSegment
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_health_center h
        ON f.HealthCenterID = h.HealthCenterID
    LEFT JOIN CenterHours ch
        ON f.HealthCenterID = ch.HealthCenterID
)
SELECT
    HealthCenterTypeDescription,
    OperatingHoursSegment,
    COUNT(*) AS TotalHealthCenters,
    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (
            PARTITION BY HealthCenterTypeDescription
        )
        AS DECIMAL(10,2)
    ) AS PercentageWithinCenterType
FROM CenterBase
GROUP BY
    HealthCenterTypeDescription,
    OperatingHoursSegment
ORDER BY
    HealthCenterTypeDescription,
    CASE OperatingHoursSegment
        WHEN 'Low' THEN 1
        WHEN 'Medium' THEN 2
        WHEN 'High' THEN 3
        ELSE 4
    END;



--SE07 — Schedule Complexity by Healthcare Center Type

WITH CenterSchedules AS (
    SELECT
        HealthCenterID,
        COUNT(DISTINCT ScheduleID) AS TotalSchedules
    FROM healthcare_location.gold.fact_health_center_schedule
    GROUP BY HealthCenterID
),
CenterBase AS (
    SELECT
        cs.HealthCenterID,
        h.HealthCenterTypeDescription,
        cs.TotalSchedules,
        CASE
            WHEN cs.TotalSchedules = 1 THEN 'Low'
            WHEN cs.TotalSchedules <= 4 THEN 'Medium'
            ELSE 'High'
        END AS ScheduleComplexity
    FROM CenterSchedules cs
    JOIN healthcare_location.gold.dim_health_center h
        ON cs.HealthCenterID = h.HealthCenterID
)
SELECT
    HealthCenterTypeDescription,
    ScheduleComplexity,
    COUNT(*) AS TotalHealthCenters,
    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (
            PARTITION BY HealthCenterTypeDescription
        )
        AS DECIMAL(10,2)
    ) AS PercentageWithinCenterType
FROM CenterBase
GROUP BY
    HealthCenterTypeDescription,
    ScheduleComplexity
ORDER BY
    HealthCenterTypeDescription,
    CASE ScheduleComplexity
        WHEN 'Low' THEN 1
        WHEN 'Medium' THEN 2
        WHEN 'High' THEN 3
    END;

--SE08 — Geographic Region × Healthcare Center Type

SELECT
    l.HHSRegionName,
    h.HealthCenterTypeDescription,
    COUNT(DISTINCT f.HealthCenterID) AS TotalHealthCenters,
    CAST(
        COUNT(DISTINCT f.HealthCenterID) * 100.0 /
        SUM(COUNT(DISTINCT f.HealthCenterID)) OVER (
            PARTITION BY l.HHSRegionName
        )
        AS DECIMAL(10,2)
    ) AS PercentageWithinRegion
FROM healthcare_location.gold.fact_health_center_site f
JOIN healthcare_location.gold.dim_health_center h
    ON f.HealthCenterID = h.HealthCenterID
JOIN healthcare_location.gold.dim_location l
    ON f.LocationID = l.LocationID
WHERE l.HHSRegionName IS NOT NULL
GROUP BY
    l.HHSRegionName,
    h.HealthCenterTypeDescription
ORDER BY
    l.HHSRegionName,
    TotalHealthCenters DESC;
