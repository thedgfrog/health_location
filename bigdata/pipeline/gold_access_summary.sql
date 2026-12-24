-- Gold: county-level access summary v2 — silver (streaming) joined with Census county population.
-- access_score = 100 * (0.35 PR(centers) + 0.25 PR(locations) + 0.25 PR(avg_hours) + 0.15 PR(centers_per_100k))
CREATE OR REFRESH MATERIALIZED VIEW healthcare_location.gold.healthcare_access_summary_v2
COMMENT 'County healthcare access score v2: latest site state from streaming silver_events joined with Census POPESTIMATE2023. Owned by the healthcare-access-streaming pipeline.'
AS
WITH agg AS (
  SELECT
    e.StateName,
    e.SiteStateAbbreviation,
    e.StateFIPSCode,
    e.CountyName,
    e.CountyFIPS,
    MAX(l.HHSRegionCode) AS HHSRegionCode,
    MAX(l.HHSRegionName) AS HHSRegionName,
    COUNT(DISTINCT e.LocationID) AS locations,
    COUNT(DISTINCT e.HealthCenterNumber, e.LocationID) AS centers,
    ROUND(AVG(e.OperatingHoursPerWeek), 2) AS avg_hours_per_week,
    SUM(CASE WHEN e.OperatingHoursPerWeek IS NULL THEN 1 ELSE 0 END) AS missing_hours_records,
    COUNT(*) AS schedule_records,
    ROUND(AVG(e.Latitude), 4) AS centroid_lat,
    ROUND(AVG(e.Longitude), 4) AS centroid_lng
  FROM healthcare_location.lakehouse.silver_events e
  LEFT JOIN healthcare_location.gold.dim_location l ON e.LocationID = l.LocationID
  GROUP BY 1, 2, 3, 4, 5
),
joined AS (
  SELECT
    a.*,
    c.population_2023
  FROM agg a
  LEFT JOIN healthcare_location.gold.census_population_counties c
    ON UPPER(a.StateName) = UPPER(c.state_name)
   AND UPPER(a.CountyName) = UPPER(c.county_name)
),
scored AS (
  SELECT
    *,
    CASE WHEN CountyName IS NULL OR TRIM(CountyName) = '' OR LOWER(CountyName) = 'not determined'
         THEN SiteStateAbbreviation || ' - Unknown/Other'
         ELSE SiteStateAbbreviation || ' - ' || CountyName END AS county_label,
    ROUND(100.0 * missing_hours_records / NULLIF(schedule_records, 0), 2) AS missing_hours_pct,
    ROUND(centers * 100000.0 / NULLIF(population_2023, 0), 2) AS centers_per_100k
  FROM joined
)
SELECT
  StateName,
  SiteStateAbbreviation,
  StateFIPSCode,
  HHSRegionCode,
  HHSRegionName,
  CountyName,
  county_label,
  CountyFIPS,
  population_2023,
  locations,
  centers,
  centers_per_100k,
  avg_hours_per_week,
  missing_hours_records,
  schedule_records,
  missing_hours_pct,
  centroid_lat,
  centroid_lng,
  ROUND(100 * (
    0.35 * PERCENT_RANK() OVER (ORDER BY centers) +
    0.25 * PERCENT_RANK() OVER (ORDER BY locations) +
    0.25 * PERCENT_RANK() OVER (ORDER BY COALESCE(avg_hours_per_week, 0)) +
    0.15 * PERCENT_RANK() OVER (ORDER BY COALESCE(centers_per_100k, 0))
  ), 1) AS access_score
FROM scored;
