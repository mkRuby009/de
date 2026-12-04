WITH ordered AS (
    SELECT
        approach,
        host_id,
        valid_from,
        valid_to,
        LEAD(valid_from) OVER (
            PARTITION BY approach, host_id
            ORDER BY valid_from
        ) AS next_valid_from
    FROM {{ ref('scd_all_approaches') }}
)

SELECT *
FROM ordered
WHERE 
    (next_valid_from IS NOT NULL AND valid_to IS NULL)
    OR
    (next_valid_from IS NOT NULL AND valid_to <> next_valid_from)
    OR
    (valid_to IS NOT NULL AND valid_to << valid_from)