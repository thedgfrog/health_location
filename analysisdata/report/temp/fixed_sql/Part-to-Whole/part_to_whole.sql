USE healthcare_location;



-- PTW01_Healthcare_Location_Distribution_by_State.CSV

WITH LocationBase AS (
    SELECT DISTINCT
        f.LocationID,
        l.StateAbbreviation
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_location l
        ON f.LocationID = l.LocationID
),

StateDistribution AS (
    SELECT
        StateAbbreviation,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM LocationBase
    GROUP BY StateAbbreviation
)

SELECT
    StateAbbreviation,
    TotalLocations,
    SUM(TotalLocations) OVER () AS OverallLocations,
    CAST(
        TotalLocations * 100.0 /
        SUM(TotalLocations) OVER ()
        AS DECIMAL(10,2)
    ) AS LocationPercentage
FROM StateDistribution
ORDER BY TotalLocations DESC;




-- P02: Healthcare Location Distribution by HHS Region

WITH LocationBase AS (
    SELECT DISTINCT
        f.LocationID,
        l.HHSRegionCode,
        l.HHSRegionName
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_location l
        ON f.LocationID = l.LocationID
),

RegionDistribution AS (
    SELECT
        HHSRegionCode,
        HHSRegionName,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM LocationBase
    GROUP BY
        HHSRegionCode,
        HHSRegionName
)

SELECT
    HHSRegionCode,
    HHSRegionName,
    TotalLocations,
    SUM(TotalLocations) OVER () AS OverallLocations,
    CAST(
        TotalLocations * 100.0 /
        SUM(TotalLocations) OVER ()
        AS DECIMAL(10,2)
    ) AS LocationPercentage
FROM RegionDistribution
ORDER BY TotalLocations DESC;


-- P03: Healthcare Location Distribution by County

WITH LocationBase AS (
    SELECT DISTINCT
        f.LocationID,
        l.StateAbbreviation,
        l.CountyFIPS,
        l.CountyDescription
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_location l
        ON f.LocationID = l.LocationID
),

CountyDistribution AS (
    SELECT
        StateAbbreviation,
        CountyFIPS,
        CountyDescription,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM LocationBase
    GROUP BY
        StateAbbreviation,
        CountyFIPS,
        CountyDescription
)

SELECT
    StateAbbreviation,
    CountyFIPS,
    CountyDescription,
    TotalLocations,
    SUM(TotalLocations) OVER () AS OverallLocations,
    CAST(
        TotalLocations * 100.0 /
        SUM(TotalLocations) OVER ()
        AS DECIMAL(10,2)
    ) AS LocationPercentage
FROM CountyDistribution
ORDER BY TotalLocations DESC;



USE healthcare_location;


-- P04: Healthcare Location Distribution by Location Type

WITH LocationBase AS (
    SELECT DISTINCT
        f.LocationID,
        l.LocationTypeDescription
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_location l
        ON f.LocationID = l.LocationID
),

TypeDistribution AS (
    SELECT
        COALESCE(
            LocationTypeDescription,
            'Unknown / Missing'
        ) AS LocationTypeDescription,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM LocationBase
    GROUP BY LocationTypeDescription
)

SELECT
    LocationTypeDescription,
    TotalLocations,
    SUM(TotalLocations) OVER () AS OverallLocations,
    CAST(
        TotalLocations * 100.0 /
        NULLIF(SUM(TotalLocations) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS LocationPercentage
FROM TypeDistribution
ORDER BY TotalLocations DESC;


USE healthcare_location;


-- P05: Healthcare Location Distribution by Location Setting

WITH LocationBase AS (
    SELECT DISTINCT
        f.LocationID,
        l.LocationSettingDescription
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_location l
        ON f.LocationID = l.LocationID
),

SettingDistribution AS (
    SELECT
        COALESCE(
            LocationSettingDescription,
            'Unknown / Missing'
        ) AS LocationSettingDescription,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM LocationBase
    GROUP BY LocationSettingDescription
)

SELECT
    LocationSettingDescription,
    TotalLocations,
    SUM(TotalLocations) OVER () AS OverallLocations,
    CAST(
        TotalLocations * 100.0 /
        NULLIF(SUM(TotalLocations) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS LocationPercentage
FROM SettingDistribution
ORDER BY TotalLocations DESC;



USE healthcare_location;


-- P06: Healthcare Location Distribution by State and Location Type

WITH LocationBase AS (
    SELECT DISTINCT
        f.LocationID,
        l.StateAbbreviation,
        l.LocationTypeDescription
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_location l
        ON f.LocationID = l.LocationID
),

StateTypeDistribution AS (
    SELECT
        StateAbbreviation,
        LocationTypeDescription,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM LocationBase
    GROUP BY
        StateAbbreviation,
        LocationTypeDescription
)

SELECT
    StateAbbreviation,
    LocationTypeDescription,
    TotalLocations,
    SUM(TotalLocations) OVER (
        PARTITION BY StateAbbreviation
    ) AS StateTotalLocations,
    CAST(
        TotalLocations * 100.0 /
        NULLIF(
            SUM(TotalLocations) OVER (
                PARTITION BY StateAbbreviation
            ), 0
        )
        AS DECIMAL(10,2)
    ) AS PercentageWithinState
FROM StateTypeDistribution
ORDER BY
    StateAbbreviation,
    TotalLocations DESC;



    USE healthcare_location;


-- P07: Healthcare Location Distribution by HHS Region and Location Type

WITH LocationBase AS (
    SELECT DISTINCT
        f.LocationID,
        l.HHSRegionCode,
        l.HHSRegionName,
        l.LocationTypeDescription
    FROM healthcare_location.gold.fact_health_center_site f
    JOIN healthcare_location.gold.dim_location l
        ON f.LocationID = l.LocationID
),

RegionTypeDistribution AS (
    SELECT
        HHSRegionCode,
        HHSRegionName,
        LocationTypeDescription,
        COUNT(DISTINCT LocationID) AS TotalLocations
    FROM LocationBase
    GROUP BY
        HHSRegionCode,
        HHSRegionName,
        LocationTypeDescription
)

SELECT
    HHSRegionCode,
    HHSRegionName,
    LocationTypeDescription,
    TotalLocations,
    SUM(TotalLocations) OVER (
        PARTITION BY HHSRegionCode, HHSRegionName
    ) AS RegionTotalLocations,
    CAST(
        TotalLocations * 100.0 /
        NULLIF(
            SUM(TotalLocations) OVER (
                PARTITION BY HHSRegionCode, HHSRegionName
            ), 0
        )
        AS DECIMAL(10,2)
    ) AS PercentageWithinRegion
FROM RegionTypeDistribution
ORDER BY
    HHSRegionCode,
    TotalLocations DESC;
