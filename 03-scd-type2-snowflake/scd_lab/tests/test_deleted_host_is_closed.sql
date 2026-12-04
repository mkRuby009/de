-- Experiment: host 5 was deleted in batch 3. No approach may still show it as current.
SELECT approach, host_id, valid_from
FROM {{ ref('scd_all_approaches') }}
WHERE host_id = 5
  AND valid_to IS NULL