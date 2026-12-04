USE ROLE ACCOUNTADMIN;
USE WAREHOUSE scd_wh;
USE SCHEMA scd_lab.raw;

CREATE OR REPLACE TABLE hosts_src (
    host_id NUMBER NOT NULL,
    host_name VARCHAR,
    host_since DATE,
    is_superhost BOOLEAN,
    response_rate NUMBER,
    updated_at TIMESTAMP_NTZ NOT NULL,   -- set on EVERY change (business time)
    CONSTRAINT pk_hosts_src PRIMARY KEY (host_id)   -- documents the key; Snowflake does not enforce it
);

-- Startinf recording row changes now. A stream sees nothing from before this line.
ALTER TABLE hosts_src SET CHANGE_TRACKING = TRUE;

-- The append-only change log.
CREATE OR REPLACE TABLE host_change_log (
    change_seq NUMBER IDENTITY(1,1) ORDER,  -- ORDER: numbers grow in insert order; breaks timestamp ties
    host_id NUMBER NOT NULL,
    host_name VARCHAR,
    host_since DATE,
    is_superhost BOOLEAN,
    response_rate NUMBER,
    updated_at TIMESTAMP_NTZ NOT NULL,   -- set on EVERY change (business time)
    op VARCHAR(1) NOT NULL   -- I=insert, U=update, D=delete
);