USE healthcare_location;



SELECT * FROM healthcare_location.healthcare_location.gold.fact_health_center_site;

-- => null or unknown values in MedicareBillingNumber,NPINumber
SELECT * FROM healthcare_location.healthcare_location.gold.fact_health_center_schedule;

--=> OperatingHoursPerWeek
SELECT * FROM healthcare_location.healthcare_location.gold.dim_status;

SELECT * FROM healthcare_location.healthcare_location.gold.dim_schedule;

--=>OperatingCalendar,OperatingHoursPerWeek
SELECT * FROM healthcare_location.healthcare_location.gold.dim_location;

--=>Site Address,SiteCity,PostalCode,WebAddress,Longtude,latitude,CountyEquivalientName,CountyDescription,CountyFIPS
--=>HHSRegionCode,HHSRegionName.
SELECT * FROM healthcare_location.healthcare_location.gold.dim_health_center;

--=>HealthCenterNumber,HealthCenterName,OrganizationStreetAddress,OrganizationCity,OrganizationState,OrganizationZIPCode,GranteeOrganizationType.
SELECT * FROM healthcare_location.healthcare_location.gold.dim_date;




USE healthcare_location;


SELECT
    s.name AS SchemaName,
    t.name AS TableName,
    c.column_id AS ColumnOrder,
    c.name AS ColumnName,
    ty.name AS DataType,
    CASE
        WHEN ty.name IN ('varchar', 'char', 'varbinary', 'binary')
            THEN CAST(c.max_length AS VARCHAR(10))
        WHEN ty.name IN ('nvarchar', 'nchar')
            THEN CAST(c.max_length / 2 AS VARCHAR(10))
        ELSE NULL
    END AS MaxLength,
    CASE
        WHEN c.is_nullable = 1 THEN 'YES'
        ELSE 'NO'
    END AS IsNullable,
    CASE
        WHEN pk.column_id IS NOT NULL THEN 'YES'
        ELSE 'NO'
    END AS IsPrimaryKey,
    CASE
        WHEN fk.parent_column_id IS NOT NULL THEN 'YES'
        ELSE 'NO'
    END AS IsForeignKey
FROM sys.tables t
JOIN sys.schemas s
    ON t.schema_id = s.schema_id
JOIN sys.columns c
    ON t.object_id = c.object_id
JOIN sys.types ty
    ON c.user_type_id = ty.user_type_id
LEFT JOIN (
    SELECT
        ic.object_id,
        ic.column_id
    FROM sys.indexes i
    JOIN sys.index_columns ic
        ON i.object_id = ic.object_id
        AND i.index_id = ic.index_id
    WHERE i.is_primary_key = 1
) pk
    ON c.object_id = pk.object_id
    AND c.column_id = pk.column_id
LEFT JOIN sys.foreign_key_columns fk
    ON c.object_id = fk.parent_object_id
    AND c.column_id = fk.parent_column_id
WHERE s.name = 'gold'
ORDER BY
    t.name,
    c.column_id;




USE healthcare_location;


SELECT
    t.name AS TableName,
    SUM(p.rows) AS TotalRows
FROM sys.tables t
JOIN sys.schemas s
    ON t.schema_id = s.schema_id
JOIN sys.partitions p
    ON t.object_id = p.object_id
WHERE s.name = 'gold'
    AND p.index_id IN (0, 1)
GROUP BY t.name
ORDER BY t.name;





USE healthcare_location;


-- 1. Inspect all status records
SELECT *
FROM healthcare_location.gold.dim_status;


-- 2. Understand the date range
SELECT
    MIN(FullDate) AS EarliestDate,
    MAX(FullDate) AS LatestDate,
    COUNT(*) AS TotalDates,
    COUNT(DISTINCT Year) AS TotalYears
FROM healthcare_location.gold.dim_date;


-- 3. Count records by year
SELECT
    Year,
    COUNT(*) AS TotalDates
FROM healthcare_location.gold.dim_date
GROUP BY Year
ORDER BY Year;




-- healthcare_location.gold.fact_health_center_site
SELECT
    'healthcare_location.gold.fact_health_center_site' AS TableName,
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT HealthCenterID) AS UniqueHealthCenters,
    COUNT(DISTINCT LocationID) AS UniqueLocations,
    SUM(CASE WHEN StatusID IS NULL THEN 1 ELSE 0 END) AS MissingStatus,
    SUM(CASE WHEN ScheduleID IS NULL THEN 1 ELSE 0 END) AS MissingSchedule,
    SUM(CASE WHEN DateID IS NULL THEN 1 ELSE 0 END) AS MissingDate
FROM healthcare_location.gold.fact_health_center_site

UNION ALL

-- healthcare_location.gold.fact_health_center_schedule
SELECT
    'healthcare_location.gold.fact_health_center_schedule',
    COUNT(*),
    COUNT(DISTINCT HealthCenterID),
    COUNT(DISTINCT LocationID),
    SUM(CASE WHEN StatusID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN ScheduleID IS NULL THEN 1 ELSE 0 END),
    SUM(CASE WHEN DateID IS NULL THEN 1 ELSE 0 END)
FROM healthcare_location.gold.fact_health_center_schedule;




--T01 — Healthcare site records by year
USE healthcare_location;


SELECT
    d.Year,
    COUNT(*) AS TotalFactRecords,
    SUM(f.SiteCount) AS TotalSiteCount,
    COUNT(DISTINCT f.HealthCenterID) AS UniqueHealthCenters,
    COUNT(DISTINCT f.LocationID) AS UniqueLocations
FROM healthcare_location.gold.fact_health_center_site AS f
INNER JOIN healthcare_location.gold.dim_date AS d
    ON f.DateID = d.DateID
GROUP BY
    d.Year
ORDER BY
    d.Year




-- T02: Healthcare site records by month

SELECT
    YEAR(d.FullDate) AS Year,
    MONTH(d.FullDate) AS Month,
    COUNT(*) AS TotalFactRecords,
    SUM(f.SiteCount) AS TotalSiteCount,
    COUNT(DISTINCT f.HealthCenterID) AS UniqueHealthCenters,
    COUNT(DISTINCT f.LocationID) AS UniqueLocations
FROM healthcare_location.gold.fact_health_center_site AS f
INNER JOIN healthcare_location.gold.dim_date AS d
    ON f.DateID = d.DateID
GROUP BY
    YEAR(d.FullDate),
    MONTH(d.FullDate)
ORDER BY
    Year,
    Month;



--T03 — First observed record for each healthcare center
    SELECT
    f.HealthCenterID,
    h.HealthCenterName,
    MIN(d.FullDate) AS FirstObservedDate
FROM healthcare_location.gold.fact_health_center_site f
JOIN healthcare_location.gold.dim_health_center h
    ON f.HealthCenterID = h.HealthCenterID
JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID
GROUP BY
    f.HealthCenterID,
    h.HealthCenterName
ORDER BY FirstObservedDate;


--T04 — Healthcare locations by year
SELECT
    d.Year,
    COUNT(*) AS TotalRecords,
    COUNT(DISTINCT f.LocationID) AS UniqueLocations,
    COUNT(DISTINCT l.StateAbbreviation) AS UniqueStates,
    COUNT(DISTINCT l.CountyFIPS) AS UniqueCounties
FROM healthcare_location.gold.fact_health_center_site f
JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID
JOIN healthcare_location.gold.dim_location l
    ON f.LocationID = l.LocationID
GROUP BY d.Year
ORDER BY d.Year;


--T05 — Operating hours by year
SELECT
    d.Year,
    COUNT(*) AS TotalScheduleRecords,
    AVG(f.OperatingHoursPerWeek) AS AverageOperatingHours,
    MIN(f.OperatingHoursPerWeek) AS MinimumOperatingHours,
    MAX(f.OperatingHoursPerWeek) AS MaximumOperatingHours
FROM healthcare_location.gold.fact_health_center_schedule f
JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID
GROUP BY d.Year
ORDER BY d.Year;


/*
Có hai điểm mình muốn kiểm tra:
1. DateID có thực sự đại diện cho ngày ghi nhận dữ liệu không?
2. SiteCount có luôn bằng 1 không? Nếu có, COUNT(*) và SUM(SiteCount) đang đo cùng một thứ, nên không cần giữ cả hai KPI.
*/
USE healthcare_location;


-- 1. Check SiteCount distribution
SELECT
    SiteCount,
    COUNT(*) AS RecordCount
FROM healthcare_location.gold.fact_health_center_site
GROUP BY SiteCount
ORDER BY SiteCount;



-- 2. Check DateID distribution
SELECT
    d.FullDate,
    COUNT(*) AS RecordCount,
    COUNT(DISTINCT f.HealthCenterID) AS UniqueHealthCenters,
    COUNT(DISTINCT f.LocationID) AS UniqueLocations
FROM healthcare_location.gold.fact_health_center_site f
JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID
GROUP BY d.FullDate
ORDER BY d.FullDate;



-- 3. Check missing DateID
USE healthcare_location;


-- 1. Check SiteCount distribution
SELECT
    SiteCount,
    COUNT(*) AS RecordCount
FROM healthcare_location.gold.fact_health_center_site
GROUP BY SiteCount
ORDER BY SiteCount;



-- 2. Check DateID distribution
SELECT
    d.FullDate,
    COUNT(*) AS RecordCount,
    COUNT(DISTINCT f.HealthCenterID) AS UniqueHealthCenters,
    COUNT(DISTINCT f.LocationID) AS UniqueLocations
FROM healthcare_location.gold.fact_health_center_site f
JOIN healthcare_location.gold.dim_date d
    ON f.DateID = d.DateID
GROUP BY d.FullDate
ORDER BY d.FullDate;



-- 3. Check missing DateID
SELECT
    COUNT(*) AS TotalRecords,
    SUM(CASE WHEN DateID IS NULL THEN 1 ELSE 0 END) AS MissingDateID
FROM healthcare_location.gold.fact_health_center_site;





-- T06: Operating Hours Data Quality Check

SELECT
    COUNT(*) AS TotalRecords,

    COUNT(OperatingHoursPerWeek) AS NonNullRecords,

    SUM(CASE
        WHEN OperatingHoursPerWeek IS NULL
        THEN 1 ELSE 0
    END) AS NullRecords,

    SUM(CASE
        WHEN OperatingHoursPerWeek = 0
        THEN 1 ELSE 0
    END) AS ZeroHoursRecords,

    SUM(CASE
        WHEN OperatingHoursPerWeek < 0
        THEN 1 ELSE 0
    END) AS NegativeHoursRecords,

    SUM(CASE
        WHEN OperatingHoursPerWeek > 168
        THEN 1 ELSE 0
    END) AS Above168HoursRecords,

    MIN(OperatingHoursPerWeek) AS MinimumHours,
    MAX(OperatingHoursPerWeek) AS MaximumHours

FROM healthcare_location.gold.fact_health_center_schedule;
