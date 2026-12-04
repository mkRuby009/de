SELECT
    host_id,
    COUNT(CASE WHEN approach = 'A' THEN 1 END) AS approach_a_versions,
    COUNT(CASE WHEN approach = 'B' THEN 1 END) AS approach_b_versions,
    COUNT(CASE WHEN approach = 'C' THEN 1 END) AS approach_c_versions
FROM {{ ref('scd_all_approaches') }}
GROUP BY host_id