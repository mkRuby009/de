-- Drop Approach A so the next dbt snapshot will start from scratch
USE ROLE ACCOUNTADMIN;
DROP TABLE IF EXISTS scd_lab.snapshots.host_snapshot;