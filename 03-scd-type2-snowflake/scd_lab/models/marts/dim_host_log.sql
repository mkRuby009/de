{{ config(materialized='table') }}

WITH log_rows AS (
    SELECT 
        host_id,
        host_name,
        host_since,
        is_superhost,
        response_rate,
        op,
        updated_at as valid_from,
        LEAD(updated_at) OVER (
            PARTITION BY host_id
            ORDER BY updated_at, change_seq
        ) AS valid_to
    FROM {{ source ('raw', 'host_change_log') }}
)

SELECT
    MD5(CAST(host_id AS VARCHAR) || '|' || CAST(valid_from AS VARCHAR)) AS host_version_key,
    host_id,
    host_name,
    host_since,
    is_superhost,
    response_rate,
    valid_from,
    valid_to,
    CASE WHEN valid_to IS NULL THEN TRUE ELSE FALSE
    END AS is_current
FROM log_rows
-- Delete op doesnt need versioning, since it only gives end time for a previous version
WHERE op <> 'D'