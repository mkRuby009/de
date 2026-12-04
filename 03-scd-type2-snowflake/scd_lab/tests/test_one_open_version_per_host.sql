-- testing integrity of SCD approach: in each approach, a host has at most ONE current version (valid_to IS NULL).
SELECT
    approach,
    host_id,
    COUNT(*) AS open_versions
FROM {{ ref('scd_all_approaches') }}
WHERE valid_to IS NULL
GROUP BY approach, host_id
HAVING COUNT(*) > 1