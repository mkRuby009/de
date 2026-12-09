# Data Engineering Projects
 
Batch and OLAP workloads. Repo has numbered projects with an intended Project Objective,
result, and the observations/Learnings.
 
## Finished Projects
 
| # | Project | Objective | Stack | Outcome |
|---|---|---|---|---|
| [01](01-clv-pipeline) | Customer Lifetime Value (CLV) Pipeline | Turn raw shop exports into a tested per-customer CLV table, refreshed daily with Airflow | dbt, DuckDB, Airflow 3 | Airflow orchestrates `dbt build` as a test-gated daily task; dev and prod are isolated on separate DuckDB targets |
| [02](02-iceberg-vs-delta-with-spark) | Iceberg vs Delta Lake with Spark | Testing the main features of both table formats in Spark, and read what each one records in its own metadata. A living lab: checks get added over time | PySpark, Iceberg, Delta Lake, Databricks | Deletion vectors and merge-on-read avoid file rewrites for small deletes. Iceberg changes schema and partitions in metadata only; Delta needs the column mapping table feature for renames and drops |
| [03](03-scd-type2-snowflake) | SCD Type 2: Snapshot vs Stream vs Change Log | Build one SCD Type 2 dimension three ways, and find which build keeps every version | Snowflake, dbt, Snowflake Streams | Only the change log kept every version; snapshot and stream missed quick double updates |
| [04](04-pg18-pipeline-lab) | PostgreSQL 18 CDC and Partitioning | Build CDC on native Postgres, and keep a large partitioned table fast and maintained | PostgreSQL 18, wal2json, pg_partman, pg_cron | Replay-safe CDC; partition pruning keeps time-range reads fast |
| [06](06-spark-connect-usecase) | Spark Connect: Thin Client, Remote Driver | Run Spark 4.3 from a thin Python client while the driver stays on the cluster, and mark what changes compared with classic Spark | PySpark, Spark Connect, Docker | The client only sends plans: file paths, session state and Python UDFs all resolve ONLY on the server |
 
## WIP
 
| # | Project | Objective | Stack |
|---|---|---|---|
| [05](05-spark-tuning-exercises) | Spark Tuning approaches | Frequent issues with Spark job (reads, shuffle, joins, skew, spill) and which setting fixes each | PySpark |
 
## Learning Curve Projects
 
Few Projects commited as built, with learning mistakes, flow included.
 
- [airflow-3-full-latest-project](airflow-3-full-latest-project): one DAG per Airflow 3 feature
- [dbt-databricks-project](dbt-databricks-project): dbt on Databricks, with medallion layers and snapshots
- [dbt-snowflake-simple-usecase](dbt-snowflake-simple-usecase): dbt Cloud on Snowflake
---

 
Copyright (c) 2026 [mkruby009]. All rights reserved.
