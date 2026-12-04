-- Test: total versions per approach after the four batches.
--   A and B: 8 = 1 + 2 + 2 + 1 + 1 + 1   (hosts 1..6)
--   C:       9 = 1 + 2 + 3 + 1 + 1 + 1
-- A second run with no new changes must not move these numbers.
-- keeping same shape(query is similar too) as test_host3_versions, for all hosts.

-- actual: what each approach really kept, all hosts. One row per approach.
WITH actual AS (
    SELECT approach, COUNT(*) AS versions
    FROM {{ ref('scd_all_approaches') }}
    GROUP BY approach
)

-- expected: a 3-row table typed inline with VALUES.
-- LEFT JOIN puts the actual count next to each expected count.
SELECT
    expected.approach,
    expected.versions AS expected_versions,
    actual.versions   AS actual_versions
FROM (VALUES ('A', 8), ('B', 8), ('C', 9)) AS expected (approach, versions)
LEFT JOIN actual
    ON actual.approach = expected.approach
-- Keep only the rows where the counts differ. Any row returned = the test fails.
WHERE COALESCE(actual.versions, 0) <> expected.versions   -- a missing approach counts as 0