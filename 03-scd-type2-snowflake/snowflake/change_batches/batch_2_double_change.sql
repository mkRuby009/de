-- batch 2: Intentional double change in host 3 added to understand difference in 3 approaches we have used
-- 2 separate consecutive txs with commits happen 
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE scd_wh;

-----------tx starts-------------
-- 10:00 — Crystal becomes a superhost..
BEGIN TRANSACTION;
UPDATE scd_lab.raw.hosts_src
    SET is_superhost = TRUE,
        response_rate = 98,
        updated_at = '2026-03-01 10:00:00'
WHERE host_id = 3;

INSERT INTO scd_lab.raw.host_change_log
   (host_id, host_name, host_since, is_superhost, response_rate, updated_at, op)
SELECT host_id, host_name, host_since, is_superhost, response_rate, updated_at, 'U'
FROM scd_lab.raw.hosts_src
WHERE host_id = 3;
COMMIT;
-----------tx ends-------------

-- 14:00 — Crystal loses the badge(reason not important here)-> Response rate falls to 70.
-----------tx starts-------------
BEGIN TRANSACTION;
UPDATE scd_lab.raw.hosts_src
    SET is_superhost = FALSE,
        response_rate = 70,
        updated_at = '2026-03-01 14:00:00'
WHERE host_id = 3;

INSERT INTO scd_lab.raw.host_change_log
   (host_id, host_name, host_since, is_superhost, response_rate, updated_at, op)
SELECT host_id, host_name, host_since, is_superhost, response_rate, updated_at, 'U'
FROM scd_lab.raw.hosts_src
WHERE host_id = 3;
COMMIT;
-----------tx ends-------------