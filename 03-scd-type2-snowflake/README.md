# SCD Type 2 on Snowflake: Snapshot vs Stream vs Log

`dbt snapshot` is the quick and smart approach to build a Slowly Changing Dimension Type 2, and it works without hassle. I wanted to find where it fails and what to use instead. So I built one host dimension three ways, from the same source, to answer one question:

**If a row changes twice between two pipeline runs, which approach keeps both versions?**

## Stack

Snowflake (streams, stored procedures), dbt Core 1.12

## Project Scaffolding

Four SQL scripts change the source table in batches: load five hosts, update one, update host 3 twice in two commits with no pipeline run in between, then insert one host and delete another. After each batch, every approach runs once.

| Approach | How it builds history |
|---|---|
| A — dbt snapshot | Timestamp strategy with `hard_deletes: new_record`. Compares the source table with the snapshot on each run. |
| B — Snowflake stream  | A standard stream returns the changes since it was last consumed. I have created stored procedure that ends the current version (`MERGE`) and inserts the new one (`INSERT`) in one transaction, because the stream offset moves only at commit. |
| C — Append-only change log | Every change is appended to a log table. A `LEAD` window function turns the log into validity ranges. |

One model puts the three results in the same shape, and dbt tests lock the expected counts in place.

## Results

| Approach | Versions of host 3 | Host 5 delete time |
|---|---|---|
| A — dbt snapshot | 2 | 2026-12-04 11:29:30 (run time) |
| B — snowflake stream  | 2 | 2026-12-04 11:29:19 (run time) |
| C — change log | 3 | 2026-04-01 09:00 (actual time as per data) |

## Inside dbt snapshot

The first `dbt snapshot` creates the table. After that, every run on Snowflake is one `MERGE`. This is the statement from `logs/dbt.log`:

![dbt snapshot MERGE from dbt.log](images/snapshot_merge.png)

dbt first compares the source table with the snapshot's current rows and stages the differences in a temporary table (`HOST_SNAPSHOT__dbt_tmp`).  
A changed host gets two staging rows: an `update` row with the current version's `dbt_scd_id`, and an `insert` row with a new one.  
So one `MERGE` ends the old version (`when matched`) and adds the new one (`when not matched`).

## Learnings

- DBT snapshot compares the source with its own current rows, so it sees only the state at run time. Host 3's superhost value was overwritten before the next run, so it never reached the `MERGE`.
- A standard stream returns the net change since it was last consumed. Two updates to the same row come back as one. A stream is not an event log.
- Only the append-only log keeps every version and the real delete time. A and B can only date a hard delete with their own run time.
- dbt snapshots are still the right tool for most dimensions. They are far less work. If a dimension must record every change, for audit, you need a change feed first.

## Note for Production

The change log in this project is written by the same scripts that change the source.   
In production, a log-based CDC tool (such as Debezium) or a loader with history mode (such as Fivetran) writes it.
