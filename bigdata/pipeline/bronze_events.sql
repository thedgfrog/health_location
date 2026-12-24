-- Bronze: ingest simulated HRSA CDC events from the streaming volume (Auto Loader, incremental).
-- Each pipeline update processes only JSON batch files that arrived since the last update.
CREATE OR REFRESH STREAMING TABLE healthcare_location.lakehouse.bronze_events (
  CONSTRAINT valid_hours EXPECT (OperatingHoursPerWeek IS NULL OR OperatingHoursPerWeek >= 0)
    ON VIOLATION DROP ROW,
  CONSTRAINT known_county EXPECT (CountyName IS NOT NULL AND TRIM(CountyName) <> '')
)
COMMENT 'Raw CDC events ingested by Auto Loader from JSON batches in /Volumes/healthcare_location/default/streaming/incoming. Negative hours are dropped; missing county is flagged (warn).'
AS SELECT
  *,
  _metadata.file_name AS source_file,
  _metadata.file_modification_time AS file_modification_time
FROM STREAM read_files(
  '/Volumes/healthcare_location/default/streaming/incoming_flat',
  format => 'json',
  pathGlobFilter => '*.json',
  schemaHints => 'batch_id INT, CountyFIPS BIGINT, Latitude DOUBLE, Longitude DOUBLE, OperatingHoursPerWeek DOUBLE'
);
