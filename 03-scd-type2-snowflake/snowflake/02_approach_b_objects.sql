USE ROLE ACCOUNTADMIN;
USE WAREHOUSE scd_wh;

CREATE OR REPLACE TABLE scd_lab.marts.dim_host_approach_b (
    host_version_key VARCHAR       NOT NULL,  -- surrogate key: one value per version
    host_id          NUMBER        NOT NULL,  -- business key
    host_name        VARCHAR,
    host_since       DATE,
    is_superhost     BOOLEAN,
    response_rate    NUMBER,
    valid_from       TIMESTAMP_NTZ NOT NULL,
    valid_to         TIMESTAMP_NTZ,
    is_current       BOOLEAN       NOT NULL
);

CREATE OR REPLACE STREAM scd_lab.raw.hosts_src_stream ON TABLE scd_lab.raw.hosts_src;

-- I'm using a stored procedure to perform all actions for approach B in one place within a transaction 

CREATE OR REPLACE PROCEDURE scd_lab.raw.apply_host_stream()
RETURNS VARCHAR
LANGUAGE SQL
AS
$$
BEGIN
    BEGIN TRANSACTION;

    -- pass 1: expire the version(setting is_current = FALSE) of the host that was updated or deleted
    MERGE INTO scd_lab.marts.dim_host_approach_b AS target
    USING (
        SELECT
            host_id,
            CASE WHEN METADATA$ACTION = 'INSERT' THEN updated_at
                ELSE CAST(CURRENT_TIMESTAMP AS TIMESTAMP_NTZ)
            END AS change_ts
        FROM scd_lab.raw.hosts_src_stream
        -- keep one row per host: inserts, updates (new values) and real deletes; drop the old values of an update
        WHERE
            METADATA$ACTION = 'INSERT' OR
            (METADATA$ACTION = 'DELETE' AND METADATA$ISUPDATE = FALSE)
    ) AS source
    ON
      target.host_id = source.host_id AND
      target.is_current = TRUE
    WHEN MATCHED THEN
        UPDATE SET
            valid_to = source.change_ts,
            is_current = FALSE;
    -- No WHEN NOT MATCHED: a host with no current version (a new host, or every
    -- host on the first CALL) is not touched here. Pass 2 will insert it.

    -- pass 2: insert the new version of the host that was updated or inserted
    INSERT INTO scd_lab.marts.dim_host_approach_b 
        (host_version_key, host_id, host_name, host_since, is_superhost,
         response_rate, valid_from, valid_to, is_current)
    SELECT
        MD5(CAST(host_id AS VARCHAR) || '|' || CAST(updated_at AS VARCHAR)),
        host_id, host_name, host_since, is_superhost, response_rate,
        updated_at, NULL, TRUE
    FROM scd_lab.raw.hosts_src_stream
    WHERE METADATA$ACTION = 'INSERT';

    COMMIT;
    RETURN 'Approach B applied successfully';
END;
$$;