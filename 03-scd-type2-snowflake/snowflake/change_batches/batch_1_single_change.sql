-- batch 1: one normal change. Host 2's response rate changes from 95 to 88
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE scd_wh;

BEGIN TRANSACTION;

UPDATE scd_lab.raw.hosts_src
    SET response_rate = 88,
        updated_at    = '2026-02-01 10:00:00'
WHERE host_id = 2;

-- copying the row as it is into the log..
INSERT INTO scd_lab.raw.host_change_log
   (host_id, host_name, host_since, is_superhost, response_rate, updated_at, op)
SELECT host_id, host_name, host_since, is_superhost, response_rate, updated_at, 'U'
FROM scd_lab.raw.hosts_src
WHERE host_id = 2;

COMMIT;

