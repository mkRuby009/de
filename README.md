# Data Engineering Projects
 
Batch and OLAP workloads. Repo has numbered projects with an intended Project Objective,
result, and the observations/Learnings.
 
## Finished Projects
 
| # | Project | Objective | Stack | Engineering Focus |
|---|---|---|---|---|
| [01](01-clv-pipeline) | Customer Lifetime Value (CLV) Pipeline | Turn raw shop exports into a tested per-customer CLV table, refreshed daily with Airflow | dbt, DuckDB, Airflow 3 | Orchestration, test-gated builds, dev/prod isolation |
| [02](02-iceberg-vs-delta-with-spark) | Iceberg vs Delta Lake with Spark | Test the main features of both table formats in Spark and see what each one records in its own metadata. Living lab, I keep adding checks | PySpark, Iceberg, Delta Lake, Databricks, Docker | Table formats, delete strategies, schema evolution, data skipping |
| [03](03-scd-type2-snowflake) | SCD Type 2: Snapshot vs Stream vs Change Log | Build one SCD Type 2 dimension three ways, and find which build keeps every version | Snowflake, dbt, Snowflake Streams | SCD Type 2, change capture, point-in-time history |
| [04](04-pg18-pipeline-lab) | PostgreSQL 18 CDC and Partitioning | Build CDC on native Postgres, and keep a large partitioned table fast and maintained | PostgreSQL 18, wal2json, pg_partman, pg_cron | Log-based CDC, safe replay, partition upkeep |
| [05](05-spark-tuning-exercises) | Spark Tuning approaches | Reproduce the common causes of slow Spark jobs and verify each fix in the query plan and the Spark UI | PySpark, Spark 4.3 | Shuffle and join tuning, skew and spill diagnosis, AQE and table statistics |
| [06](06-spark-connect-usecase) | Spark Connect: Thin Client, Remote Driver | Run Spark 4.3 from a thin Python client while the driver stays on the cluster, and mark what changes compared with classic Spark | PySpark, Spark Connect, Docker | Remote driver, server-side execution, session isolation |

 
## Learning Curve Projects
 
A few projects committed as built, with learning mistakes and flow included.
 
- [airflow-3-full-latest-project](airflow-3-full-latest-project): one DAG per Airflow 3 feature
- [dbt-databricks-project](dbt-databricks-project): dbt on Databricks, with medallion layers and snapshots
- [dbt-snowflake-simple-usecase](dbt-snowflake-simple-usecase): dbt Cloud on Snowflake
---

 
Copyright (c) 2026 [mkruby009]. All rights reserved.
