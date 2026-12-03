# SCD Type 2 on Snowflake: Snapshot vs Stream vs Log

`dbt snapshot` is the usual way to build a Slowly Changing Dimension Type 2, and it works without hassle. I wanted to find where it fails and what to use instead. So I built one host dimension three ways, from the same source, to answer one question:

**If a row changes twice between two pipeline runs, which approach keeps both versions?**

## Stack

Snowflake (streams, stored procedures), dbt Core 1.12

## Project Scaffolding

Four SQL scripts change the source table in batches: load five hosts, update one, update host 3 twice in two commits with no pipeline run in between, then insert one host and delete another. After each batch, every approach runs once.

| Approach | How it builds history |
|---|---|
| A — dbt snapshot | Timestamp strategy with `hard_deletes: new_record`. Compares the source table with the snapshot on each run. |
| B — Snowflake stream + procedure | A standard stream returns the changes since it was last consumed. A stored procedure ends the current version (`MERGE`) and inserts the new one (`INSERT`) in one transaction, because the stream offset moves only at commit. |
| C — Append-only change log | Every change is appended to a log table. A `LEAD` window function turns the log into validity ranges. |

One model puts the three results in the same shape, and dbt tests lock the expected counts in place.

## Results

| Approach | Versions of host 3 | Host 5 delete time |
|---|---|---|
| A — dbt snapshot | `<count>` | `<time>` |
| B — stream + procedure | `<count>` | `<time>` |
| C — change log | `<count>` | `<time>` |

## Learnings

- A snapshot sees only the current state of the source. By its next run, host 3's superhost version was already overwritten, so that version is gone.
- A standard stream returns the net change since it was last consumed. Two updates to the same row come back as one. A stream is not an event log.
- Only the append-only log keeps every version and the real delete time. A and B can only date a hard delete with their own run time.
- dbt snapshots are still the right tool for most dimensions. They are far less work. If a dimension must record every change, for audit, you need a change feed first.

## Note

The change log is written by the same scripts that change the source. In production, a CDC tool writes it.
