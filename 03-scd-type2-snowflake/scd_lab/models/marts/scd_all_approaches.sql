-- Comparison of 3 approaches, implemented in very simplistic way to understand the runs
-- One row is added per host version in each approach run

SELECT
    'A' as approach,
    host_id,
    is_superhost,
    response_rate,
    dbt_valid_from AS valid_from,
    dbt_valid_to AS valid_to
FROM {{ ref('host_snapshot') }}
WHERE dbt_is_deleted = 'False' --ignoring delete since it doesnt represent versioning

UNION ALL

SELECT 
    'B',
    host_id,
    is_superhost,
    response_rate,
    valid_from,
    valid_to
FROM {{ source ('approach_b', 'dim_host_approach_b') }}

UNION ALL

SELECT
    'C',
    host_id,
    is_superhost,
    response_rate,
    valid_from,
    valid_to
FROM {{ ref('dim_host_log') }}