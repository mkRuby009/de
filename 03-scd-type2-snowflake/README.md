# SCD Type 2 on Snowflake: Snapshot vs Stream vs Log

**Objective:** Implement one SCD Type 2 dimension three approaches, from the same source, and find which approach keeps every version.

## Project Purpose

`dbt snapshot` is undoubtedly a smart tool to implement Slowly Changing Dimension Type 2 and it works, without hassles.  
But in comparison I wanted to explore cases where it can fail and other approaches would be needed.

My testing goal: If a row changes twice between two pipeline runs, which approach keeps both versions?


## Project Overview

One source table holds host records. Four SQL scripts load five hosts, then update, insert and delete rows. In one batch, host 3 changes twice, in two commits, before any approach runs. Host 3 is the test case.

Three approaches turn the source into a Type 2 dimension:

- **A — dbt snapshot.** Timestamp strategy, with `hard_deletes: new_record`. It reads the source table on each run.
- **B — Snowflake stream and MERGE.** A standard stream feeds a stored procedure. In one transaction, a `MERGE` ends the current version and an `INSERT` adds the new one.
- **C — Append-only change log.** Every change is a row in a log table. A `LEAD` window function turns the log into validity ranges. No `MERGE`.

A comparison model counts the versions each approach kept. dbt tests hold those counts in place.

## Results

| Approach | Versions kept for host 3 |
|---|---|
| A — dbt snapshot | `<your count>` |
| B — stream and MERGE | `<your count>` |
| C — change log | `<your count>` |

## Learnings

- **A snapshot reads the source as it is now.** The earlier value was already overwritten, so the middle version is gone.
- **A standard stream returns the net change since it was last consumed.** Two changes to the same row collapse into one. A stream is not an event log.
- **Only an append-only log keeps every version.** Nothing collapses it.
- **dbt snapshots are still the right tool for most dimensions.** They are far less work. If a dimension must record every change, for audit, you need a change feed first.

## NOTE

The change log is written by the same script that updates the source. In production, a CDC tool writes that log.

## Stack

Snowflake, dbt, SQL.