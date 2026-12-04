--: Project finding concluded from this test
-- Host 3 changed twice between two pipeline runs (batch 2).
-- Approach C keeps every change: 3 versions (original, superhost, final).
--Approaches A and B keep only the net result: 2 versions

WITH actual AS (
    SELECT approach, COUNT(*) AS versions
    FROM {{ ref('scd_all_approaches') }}
    WHERE host_id = 3
    GROUP BY approach
)

SELECT
    expected.approach,
    expected.versions AS expected_versions,
    actual.versions AS actual_versions
FROM (VALUES(('A', 2), ('B', 2), ('C', 3))) AS expected(approach, versions)
LEFT JOIN actual
    ON actual.approach = expected.approach
WHERE COALESCE(actual.versions, 0) <> expected.versions