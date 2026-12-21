--DQA06 — Outlier Investigation


--DQA06.1 — Geographic Coordinate Outliers
SELECT
    LocationID,
    SiteAddress,
    SiteCity,
    StateAbbreviation,
    PostalCode,
    Latitude,
    Longitude,
    StateName,
    CountyName
FROM healthcare_location.gold.dim_location
WHERE Latitude IS NOT NULL
  AND Longitude IS NOT NULL
  AND (
       Latitude < 17
       OR Latitude > 72
       OR Longitude < -180
       OR Longitude > -60
  )
ORDER BY Latitude, Longitude;


--DQA06.2 — Detect shared coordinates
SELECT
    Latitude,
    Longitude,
    COUNT(*) AS LocationCount,
    COUNT(DISTINCT StateAbbreviation) AS StateCount
FROM healthcare_location.gold.dim_location
WHERE Latitude IS NOT NULL
  AND Longitude IS NOT NULL
GROUP BY
    Latitude,
    Longitude
HAVING COUNT(*) > 1
ORDER BY LocationCount DESC;



--Next: DQA06.3 — Inspect the largest shared-coordinate groups
SELECT
    LocationID,
    SiteAddress,
    SiteCity,
    StateAbbreviation,
    PostalCode,
    Latitude,
    Longitude,
    CountyName,
    LocationTypeDescription,
    LocationSettingDescription
FROM healthcare_location.gold.dim_location
WHERE
    (Latitude = 25.82406327 AND Longitude = -80.27942067)
    OR
    (Latitude = 25.88311185 AND Longitude = -80.16573784)
ORDER BY
    Latitude,
    Longitude,
    SiteCity,
    SiteAddress;


    --DQA06.4 — Check repeated addresses
    SELECT
    SiteAddress,
    SiteCity,
    StateAbbreviation,
    PostalCode,
    COUNT(*) AS LocationCount,
    COUNT(DISTINCT Latitude) AS DistinctLatitudes,
    COUNT(DISTINCT Longitude) AS DistinctLongitudes
FROM healthcare_location.gold.dim_location
WHERE SiteAddress IS NOT NULL
GROUP BY
    SiteAddress,
    SiteCity,
    StateAbbreviation,
    PostalCode
HAVING COUNT(*) > 1
ORDER BY LocationCount DESC;



--DQA06.5 — Investigate repeated addresses across healthcare centers
SELECT
    l.SiteAddress,
    l.SiteCity,
    l.StateAbbreviation,
    l.PostalCode,
    COUNT(*) AS LocationCount,
    COUNT(DISTINCT f.HealthCenterID) AS DistinctHealthCenters,
    COUNT(DISTINCT f.LocationID) AS DistinctLocationIDs
FROM healthcare_location.gold.dim_location l
JOIN healthcare_location.gold.fact_health_center_site f
    ON l.LocationID = f.LocationID
GROUP BY
    l.SiteAddress,
    l.SiteCity,
    l.StateAbbreviation,
    l.PostalCode
HAVING COUNT(DISTINCT f.LocationID) > 1
ORDER BY DistinctHealthCenters DESC, LocationCount DESC;



--DQA06.6 — Investigate same center and same address
SELECT
    f.HealthCenterID,
    h.HealthCenterName,
    l.SiteAddress,
    l.SiteCity,
    l.StateAbbreviation,
    l.PostalCode,
    COUNT(DISTINCT f.LocationID) AS DistinctLocationIDs
FROM healthcare_location.gold.fact_health_center_site f
JOIN healthcare_location.gold.dim_health_center h
    ON f.HealthCenterID = h.HealthCenterID
JOIN healthcare_location.gold.dim_location l
    ON f.LocationID = l.LocationID
WHERE l.SiteAddress IS NOT NULL
GROUP BY
    f.HealthCenterID,
    h.HealthCenterName,
    l.SiteAddress,
    l.SiteCity,
    l.StateAbbreviation,
    l.PostalCode
HAVING COUNT(DISTINCT f.LocationID) > 1
ORDER BY DistinctLocationIDs DESC;
