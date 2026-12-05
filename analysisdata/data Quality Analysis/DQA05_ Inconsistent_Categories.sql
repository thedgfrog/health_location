--DQA05 — Inconsistent Categories
--DQA05.1 — Healthcare Center Type
SELECT
    HealthCenterType,
    COUNT(*) AS TotalCenters,
    LEN(HealthCenterType) AS CharacterLength,
    LEN(LTRIM(RTRIM(HealthCenterType))) AS TrimmedLength
FROM gold.DimHealthCenter
GROUP BY
    HealthCenterType,
    LEN(HealthCenterType),
    LEN(LTRIM(RTRIM(HealthCenterType)))
ORDER BY TotalCenters DESC;

--DQA05.2 — Healthcare Center Operator
SELECT
    OperatorDescription,
    COUNT(*) AS TotalCenters,
    LEN(OperatorDescription) AS CharacterLength,
    LEN(LTRIM(RTRIM(OperatorDescription))) AS TrimmedLength
FROM gold.DimHealthCenter
GROUP BY
    OperatorDescription,
    LEN(OperatorDescription),
    LEN(LTRIM(RTRIM(OperatorDescription)))
ORDER BY TotalCenters DESC;

--DQA05.3 — Grantee Organization Type
SELECT
    GranteeOrganizationType,
    COUNT(*) AS TotalCenters,
    LEN(GranteeOrganizationType) AS CharacterLength,
    LEN(LTRIM(RTRIM(GranteeOrganizationType))) AS TrimmedLength
FROM gold.DimHealthCenter
GROUP BY
    GranteeOrganizationType,
    LEN(GranteeOrganizationType),
    LEN(LTRIM(RTRIM(GranteeOrganizationType)))
ORDER BY TotalCenters DESC;
--DQA05.4 — Location Type and Location Setting
SELECT
    'LocationTypeDescription' AS CategoryColumn,
    LocationTypeDescription AS CategoryValue,
    COUNT(*) AS TotalLocations,
    LEN(LocationTypeDescription) AS CharacterLength,
    LEN(LTRIM(RTRIM(LocationTypeDescription))) AS TrimmedLength
FROM gold.DimLocation
GROUP BY
    LocationTypeDescription,
    LEN(LocationTypeDescription),
    LEN(LTRIM(RTRIM(LocationTypeDescription)))

UNION ALL

SELECT
    'LocationSettingDescription',
    LocationSettingDescription,
    COUNT(*),
    LEN(LocationSettingDescription),
    LEN(LTRIM(RTRIM(LocationSettingDescription)))
FROM gold.DimLocation
GROUP BY
    LocationSettingDescription,
    LEN(LocationSettingDescription),
    LEN(LTRIM(RTRIM(LocationSettingDescription)))
ORDER BY CategoryColumn, TotalLocations DESC;
--DQA05.5 — Schedule Description
SELECT
    OperationalScheduleDescription,
    COUNT(*) AS TotalSchedules,
    LEN(OperationalScheduleDescription) AS CharacterLength,
    LEN(LTRIM(RTRIM(OperationalScheduleDescription))) AS TrimmedLength
FROM gold.DimSchedule
GROUP BY
    OperationalScheduleDescription,
    LEN(OperationalScheduleDescription),
    LEN(LTRIM(RTRIM(OperationalScheduleDescription)))
ORDER BY TotalSchedules DESC;