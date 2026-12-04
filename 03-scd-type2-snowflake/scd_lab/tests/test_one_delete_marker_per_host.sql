SELECT host_id, count(*) AS delete_markers
FROM {{ ref('host_snapshot') }}
WHERE dbt_is_deleted = 'True' -- dbt stores dbt_is_deleted as text ('True'/'False'), not BOOLEAN
GROUP BY host_id
HAVING COUNT(*) > 1