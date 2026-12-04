USE ROLE ACCOUNTADMIN;

-- Without this setting, Snowflake uses its default time zone, America/Los_Angeles
-- So setting the time zone to UTC to avoid any time zone differences when testing approaches for SCD
ALTER ACCOUNT SET TIMEZONE = 'UTC';

CREATE WAREHOUSE IF NOT EXISTS scd_wh
    WAREHOUSE_SIZE = 'XSMALL'
    AUTO_SUSPEND = 60
    AUTO_RESUME = TRUE
    INITIALLY_SUSPENDED = TRUE;

USE WAREHOUSE scd_wh;

CREATE DATABASE IF NOT EXISTS scd_lab;
CREATE SCHEMA IF NOT EXISTS scd_lab.raw;
CREATE SCHEMA IF NOT EXISTS scd_lab.snapshots;
CREATE SCHEMA IF NOT EXISTS scd_lab.marts;

SELECT CURRENT_ORGANIZATION_NAME() || '-' || CURRENT_ACCOUNT_NAME() AS account_identifier,
       CURRENT_USER() AS login_name;