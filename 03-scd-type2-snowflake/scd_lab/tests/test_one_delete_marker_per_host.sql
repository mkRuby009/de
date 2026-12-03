SELECT host_id, count(*) AS delete_markers
FROM {{ ref('host_snapshot') }}
WHERE dbt_is_deleted = 'True' -- damn- wasted time here! dbt_is_deleted is a string, not a boolean
group by host_id
having count(*) > 1