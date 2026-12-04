-- Batch 0: the first five hosts arrive.
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE scd_wh;

BEGIN TRANSACTION;

INSERT INTO scd_lab.raw.hosts_src
   (host_id, host_name, host_since, is_superhost, response_rate, updated_at)
VALUES
    (1, 'Timothy Parker', '2018-03-20', FALSE,  99, '2026-01-01 09:00:00'),
    (2, 'Hannah Evans',   '2024-01-01', FALSE,  95, '2026-01-01 09:00:00'),
    (3, 'Crystal Green',  '2016-08-06', FALSE,  74, '2026-01-01 09:00:00'),
    (4, 'Kevin Johnson',  '2020-02-25', FALSE, 100, '2026-01-01 09:00:00'),
    (5, 'Monica Johnson', '2024-11-11', FALSE,  77, '2026-01-01 09:00:00');


INSERT INTO scd_lab.raw.host_change_log
   (host_id, host_name, host_since, is_superhost, response_rate, updated_at, op)
SELECT host_id, host_name, host_since, is_superhost, response_rate, updated_at, 'I'
FROM scd_lab.raw.hosts_src;

COMMIT;
