-- Batch 3: one host joins, one host leaves.
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE scd_wh;

-----------tx starts-------------
BEGIN TRANSACTION;
INSERT INTO scd_lab.raw.hosts_src
   (host_id, host_name, host_since, is_superhost, response_rate, updated_at)
VALUES
    (6, 'Nancy Turner', '2016-11-03', FALSE, 96, '2026-04-01 09:00:00');


INSERT INTO scd_lab.raw.host_change_log
   (host_id, host_name, host_since, is_superhost, response_rate, updated_at, op)
SELECT host_id, host_name, host_since, is_superhost, response_rate, updated_at, 'I'
FROM scd_lab.raw.hosts_src
WHERE host_id = 6;

/* host 5 leaves. logging the delete in the change log.
After DELETE, the row is gone. So source table has no column for "deleted_at".
Only log keeps that time.
*/
INSERT INTO scd_lab.raw.host_change_log
   (host_id, host_name, host_since, is_superhost, response_rate, updated_at, op)
SELECT host_id, host_name, host_since, is_superhost, response_rate, '2026-04-01 09:00:00', 'D'
FROM scd_lab.raw.hosts_src
WHERE host_id = 5;

DELETE FROM scd_lab.raw.hosts_src  WHERE host_id = 5;

COMMIT;
-----------tx ends-------------