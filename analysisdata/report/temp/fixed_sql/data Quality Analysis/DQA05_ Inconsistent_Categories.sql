--DQA05 — Inconsistent Categories
--DQA05.1 — Healthcare Center Type
SELECT
    HealthCenterType,
    COUNT(*) AS TotalCenters,
    LENGTH(HealthCenterType) AS CharacterLength,
    LENGTH(LTRIM(RTRIM(HealthCenterType))) AS TrimmedLength
FROM healthcare_location.gold.dim_health_center
GROUP BY
    HealthCenterType,
    LENGTH(HealthCenterType),
    LENGTH(LTRIM(RTRIM(HealthCenterType)))
ORDER BY TotalCenters DESC;


--DQA05.2 — Healthcare Center Operator
SELECT
    OperatorDescription,
    COUNT(*) AS TotalCenters,
    LENGTH(OperatorDescription) AS CharacterLength,
    LENGTH(LTRIM(RTRIM(OperatorDescription))) AS TrimmedLength
FROM healthcare_location.gold.dim_health_center
GROUP BY
    OperatorDescription,
    LENGTH(OperatorDescription),
    LENGTH(LTRIM(RTRIM(OperatorDescription)))
ORDER BY TotalCenters DESC;


--DQA05.3 — Grantee Organization Type
SELECT
    GranteeOrganizationType,
    COUNT(*) AS TotalCenters,
    LENGTH(GranteeOrganizationType) AS CharacterLength,
    LENGTH(LTRIM(RTRIM(GranteeOrganizationType))) AS TrimmedLength
FROM healthcare_location.gold.dim_health_center
GROUP BY
    GranteeOrganizationType,
    LENGTH(GranteeOrganizationType),
    LENGTH(LTRIM(RTRIM(GranteeOrganizationType)))
ORDER BY TotalCenters DESC;

--DQA05.4 — Location Type and Location Setting
SELECT
    'LocationTypeDescription' AS CategoryColumn,
    LocationTypeDescription AS CategoryValue,
    COUNT(*) AS TotalLocations,
    LENGTH(LocationTypeDescription) AS CharacterLength,
    LENGTH(LTRIM(RTRIM(LocationTypeDescription))) AS TrimmedLength
FROM healthcare_location.gold.dim_location
GROUP BY
    LocationTypeDescription,
    LENGTH(LocationTypeDescription),
    LENGTH(LTRIM(RTRIM(LocationTypeDescription)))

UNION ALL

SELECT
    'LocationSettingDescription',
    LocationSettingDescription,
    COUNT(*),
    LENGTH(LocationSettingDescription),
    LENGTH(LTRIM(RTRIM(LocationSettingDescription)))
FROM healthcare_location.gold.dim_location
GROUP BY
    LocationSettingDescription,
    LENGTH(LocationSettingDescription),
    LENGTH(LTRIM(RTRIM(LocationSettingDescription)))
ORDER BY CategoryColumn, TotalLocations DESC;

--DQA05.5 — Schedule Description
SELECT
    OperationalScheduleDescription,
    COUNT(*) AS TotalSchedules,
    LENGTH(OperationalScheduleDescription) AS CharacterLength,
    LENGTH(LTRIM(RTRIM(OperationalScheduleDescription))) AS TrimmedLength
FROM healthcare_location.gold.dim_schedule
GROUP BY
    OperationalScheduleDescription,
    LENGTH(OperationalScheduleDescription),
    LENGTH(LTRIM(RTRIM(OperationalScheduleDescription)))
ORDER BY TotalSchedules DESC;
