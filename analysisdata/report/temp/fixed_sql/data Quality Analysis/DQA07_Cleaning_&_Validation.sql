--DQA07 — Cleaning & Validation


--DQA07.1 — Create the Data Cleaning Rules Inventory
SELECT
    IssueID,
    Category,
    Finding,
    RecommendedAction,
    CleaningDecision,
    Priority
FROM (
    VALUES
    ('DQA01', 'Missing Values',
     '7 records have NULL DateID in both fact tables',
     'Flag records and investigate source dates',
     'Preserve and flag', 'Medium'),

    ('DQA02', 'Missing Values',
     'MedicareBillingNumber and NPINumber have substantial missingness',
     'Keep NULL values;
 do not fabricate identifiers',
     'Preserve NULL', 'Medium'),

    ('DQA03', 'Missing Values',
     'Some healthcare centers and locations have missing descriptive attributes',
     'Flag missing names, addresses, and geographic attributes',
     'Preserve and flag', 'Medium'),

    ('DQA04', 'Missing Values',
     'Some schedules have NULL OperatingHoursPerWeek',
     'Keep missing hours distinct from zero hours',
     'Preserve NULL', 'Medium'),

    ('DQA05', 'Repeated Records',
     'Fact tables contain systematic sevenfold repetition',
     'Investigate upstream extraction and ETL before deduplication',
     'Do not blindly deduplicate', 'High'),

    ('DQA06', 'Categorical Values',
     'NA and Unknown are explicit recorded categories',
     'Preserve categories unless source documentation defines replacements',
     'Preserve categories', 'Low'),

    ('DQA07', 'Geographic Coordinates',
     'Coordinates outside the contiguous US include legitimate territories',
     'Validate against geographic jurisdiction before flagging as invalid',
     'Preserve valid coordinates', 'Low'),

    ('DQA08', 'Repeated Locations',
     'Multiple LocationIDs can share addresses or coordinates',
     'Investigate using center, site name, and identifiers',
     'Flag for investigation', 'Medium'),

    ('DQA09', 'Operating Hours',
     'Zero and 168 hours are within the observed range',
     'Retain values and investigate their operational meaning if needed',
     'Preserve values', 'Low'),

    ('DQA10', 'Fact Measures',
     'SiteCount and ScheduleCount are repeated across fact records',
     'Avoid interpreting repeated rows as independent sites or schedules',
     'Validate aggregation logic', 'High')
) AS CleaningRules (
    IssueID,
    Category,
    Finding,
    RecommendedAction,
    CleaningDecision,
    Priority
)
ORDER BY IssueID;


--DQA07.2 — Define Safe Cleaning Transformations
SELECT
    TransformationID,
    DataIssue,
    ProposedTransformation,
    Risk,
    Decision
FROM (
    VALUES
    ('C01', 'NULL DateID',
     'Keep NULL;
 create a data-quality flag',
     'Low', 'Approved'),

    ('C02', 'Missing MedicareBillingNumber',
     'Keep NULL;
 do not generate replacement identifiers',
     'High', 'Approved'),

    ('C03', 'Missing NPINumber',
     'Keep NULL;
 do not generate replacement identifiers',
     'High', 'Approved'),

    ('C04', 'Missing OperatingHoursPerWeek',
     'Keep NULL;
 do not replace with zero',
     'High', 'Approved'),

    ('C05', 'Missing descriptive attributes',
     'Keep original values;
 add missing-value indicators',
     'Low', 'Approved'),

    ('C06', 'NA and Unknown categories',
     'Preserve original category values',
     'Low', 'Approved'),

    ('C07', 'Repeated fact records',
     'Do not remove records until business-key validation is complete',
     'High', 'Pending investigation'),

    ('C08', 'Repeated locations',
     'Do not merge LocationIDs based only on matching addresses',
     'High', 'Pending investigation'),

    ('C09', 'Zero operating hours',
     'Preserve zero as a valid recorded value',
     'Low', 'Approved'),

    ('C10', '168 operating hours',
     'Preserve value;
 flag only if business rules identify it as invalid',
     'Low', 'Approved'),

    ('C11', 'Overseas geographic coordinates',
     'Preserve valid coordinates outside contiguous US',
     'Low', 'Approved'),

    ('C12', 'Fact count measures',
     'Validate aggregation grain before calculating totals',
     'High', 'Approved')
) AS CleaningPlan (
    TransformationID,
    DataIssue,
    ProposedTransformation,
    Risk,
    Decision
)
ORDER BY TransformationID;

--DQA07.3 — Final Data Quality Summary
SELECT
    'Missing Values' AS Category,
    4 AS IssuesIdentified,
    'Preserve NULLs and add quality flags' AS RecommendedAction

UNION ALL

SELECT
    'Duplicate / Repeated Records',
    2,
    'Investigate before deduplication'

UNION ALL

SELECT
    'Referential Integrity',
    1,
    'Preserve valid relationships;
 flag 7 NULL DateIDs'

UNION ALL

SELECT
    'Invalid Values',
    1,
    'No confirmed invalid numeric or date values'

UNION ALL

SELECT
    'Inconsistent Categories',
    1,
    'Preserve NA and Unknown;
 no obvious formatting issues'

UNION ALL

SELECT
    'Outliers',
    1,
    'Preserve legitimate geographic and operational outliers'

UNION ALL

SELECT
    'Cleaning Decisions',
    12,
    '10 approved;
 2 pending investigation'

ORDER BY Category;
