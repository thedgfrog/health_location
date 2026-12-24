-- Silver: clean + keep latest schedule state per site via Auto CDC (SCD Type 1).
CREATE TEMPORARY VIEW silver_clean AS
SELECT
  event_id,
  batch_id,
  event_type,
  HealthCenterNumber,
  HealthCenterName,
  LocationID,
  SiteAddress,
  SiteCity,
  SiteStateAbbreviation,
  StateName,
  CountyName,
  CountyFIPS,
  StateFIPSCode,
  Latitude,
  Longitude,
  OperatingHoursPerWeek,
  ScopeDate,
  CAST(event_time AS TIMESTAMP) AS event_time
FROM STREAM(healthcare_location.lakehouse.bronze_events);

CREATE OR REFRESH STREAMING TABLE healthcare_location.lakehouse.silver_events
COMMENT 'Latest schedule state per (HealthCenterNumber, LocationID), deduplicated from CDC events via Auto CDC SCD Type 1, sequenced by event_time.';

CREATE FLOW silver_cdc_flow AS AUTO CDC INTO healthcare_location.lakehouse.silver_events
FROM STREAM(silver_clean)
KEYS (HealthCenterNumber, LocationID)
SEQUENCE BY event_time
APPLY AS DELETE WHEN event_type = 'DELETE'
STORED AS SCD TYPE 1;
