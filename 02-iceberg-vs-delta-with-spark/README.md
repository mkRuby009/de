# Iceberg vs Delta Lake with Spark
 
**Status:** v1 done (Dec 2026). This is a living project: I plan to improve and update this as I test new features for these Lakehouse formats.
 
Iceberg and Delta solve the same problem, ACID tables on plain files, but they keep table state in different ways:  
Iceberg as a tree of snapshots committed through a catalog, Delta as an ordered transaction log.  
I have tested the main features of these 2 open-table formats in Spark notebooks, and checked every result against the table's own metadata: Iceberg's metadata tables
and Delta's `DESCRIBE HISTORY`.
 
## Setup
 
| | Iceberg | Delta Lake |
|---|---|---|
| Runs on | `docker-spark-iceberg` in Docker, on local machine (image rebuilt for Spark 4.1) | Databricks serverless |
| Engine | Apache Spark 4.1.4, Iceberg 1.12.0 | Databricks Runtime 19.16 with Photon, Spark 4.2.0, through a Spark Connect session |
| Catalog | Hadoop catalog (a local folder) | Unity Catalog |
| Data | A small `orders` table created manually | A sales transactions Parquet file and the Databricks sample retail data |
 
The two sides run on different platforms, so I compare behaviour, not speed.
 
**Why I rebuilt the Iceberg image:** the published `tabulario/spark-iceberg` image is still on Spark 3.5.5 and Iceberg 1.8.1 (March 2025). I rebuilt it from its Dockerfile for Spark 4.1.4 and Iceberg 1.12.0, the latest stable Iceberg release, which has runtime jars up to Spark 4.1. Spark 4 needs the Scala 2.13 Iceberg jars and a newer py4j, and the old Debian bullseye base no longer installs its packages, so I moved it to bookworm.
 
| Notebook | Features tested |
|---|---|
| [iceberg/iceberg-quick-hands](iceberg/iceberg-quick-hands.ipynb) | Hidden partitioning and partition evolution, schema evolution, snapshots, time travel, rollback, tags and branches, `MERGE`, merge-on-read, change feed, Z-order compaction, snapshot expiry |
| [delta/01-delta-basics-time-travel](delta/01-delta-basics-time-travel.ipynb) | `UPDATE` with deletion vectors, time travel, `RESTORE`, `mergeSchema`, column mapping, change data feed, `VACUUM` retention, Iceberg tables written by Databricks |
| [delta/02-deletion-vectors-liquid-clustering](delta/02-deletion-vectors-liquid-clustering.ipynb) | Deletion vectors off and on, `REORG … APPLY (PURGE)`, liquid clustering on an existing and a new table |
| [delta/03-data-skipping-zorder](delta/03-data-skipping-zorder.ipynb) | Min/max stats per file, `OPTIMIZE … ZORDER BY`, the files one filter must read before and after Z-order |
 
## Feature-wise Observations
 
| Topic | Iceberg | Delta |
|---|---|---|
| Small deletes and updates | Copy-on-write by default: a one-row `UPDATE` replaced the data file. After I switched to merge-on-read, a `DELETE` wrote only a small position delete file. | Deletion vectors were already on in my workspace. With them off, a small `DELETE` rewrote the whole file. With them on, nothing was rewritten: Delta wrote a deletion vector instead. |
| Folding deletes back in | `rewrite_data_files` applied the delete file and then dropped it | `REORG TABLE … APPLY (PURGE)` rewrote the file and removed the deletion vector |
| Schema changes | Add, rename and drop are metadata only. An older snapshot still reads with its old column names. | `mergeSchema` adds columns easily. A rename failed until I turned on column mapping. That adds a table feature, so every reader of the table must support it. |
| Partitioning | Hidden partitioning on `days(order_ts)`. Adding `bucket(4, customer)` changed only new data; old files kept the old spec. | Not used here; I used liquid clustering instead |
| Liquid clustering | No direct equivalent; partition evolution and sort order are the closest tools | `CLUSTER BY` on a new table and on an existing one. Changing the keys is a metadata commit; old files keep their layout until `OPTIMIZE`. |
| Z-order and data skipping | `rewrite_data_files` with a `zorder` sort. My table is tiny, so this shows the command, not a gain. | With rows spread at random, every file covered the whole `InvoiceNo` range, so min/max stats could skip nothing. `OPTIMIZE FULL ZORDER BY (Country, InvoiceNo)` halved the files and grouped most countries into one or two of them. For one invoice, all 16 files had to be read before, and 2 of 8 after. |
| History and undo | Snapshots, tags and branches. I wrote to a branch, checked it, then fast-forwarded `main`. Rollback is metadata only. | Numbered versions and `RESTORE`, also metadata only. No branches or tags. |
| Cleanup | `expire_snapshots` removed what I asked for, with no minimum age. The tagged snapshot stayed. | `VACUUM` refused a retention shorter than 7 days |
| Change feed | The changelog view worked on copy-on-write history, and failed once delete files existed | Change data feed gave the before and after row of an `UPDATE`, but could not be read across the rename |
| `MERGE` with a repeated key | Refused: two source rows matched one target row | Refused as well |
| Other engines | — | Databricks wrote managed Iceberg tables from the same data |
 
## Learnings
 
- **The metadata answered every question.** I never had to list a storage folder to see what a command did.
- **An update is a delete plus an insert, in both formats.** The real choice is whether the delete rewrites a file or writes a small marker that readers apply later.
- **Defaults hide behaviour.** My workspace had deletion vectors on for new tables, so I had to switch them off to see copy-on-write.
- **Deletion vectors stay until a file is rewritten.** `OPTIMIZE` may fold them in, `REORG … APPLY (PURGE)` always does, and `VACUUM` never does. `VACUUM` is still needed after that, to delete the old files that hold the deleted rows.
- **Delta table features are a long-term choice.** Column mapping and deletion vectors raise the table protocol, so every reader must support them. Databricks can drop them again with `ALTER TABLE … DROP FEATURE`, but removing column mapping rewrites every data file.
- **Serverless needs Unity Catalog and blocks most Spark settings.** Table properties such as `delta.targetFileSize` are the way to tune it there.
- **Text keys skip badly.** `InvoiceNo` sorts cancellations (`C…`) after every number, so the max value of every file is a `C` value.
- **Iceberg's bucket transform is murmur3.** I worked out a row's bucket by hand with `mmh3`, and it matched Iceberg's.
- **The Hadoop catalog is only good for a lab like this one.** Iceberg's docs say concurrent writes through it are not safe on a local file system or S3. A shared setup needs a REST, Glue or similar catalog.
- **A running Spark session ignores new `spark.jars.packages`.** My first notebook asked for Iceberg 1.9.1, but it ran the 1.8.1 that came with the old image. That is what led me to rebuild the image.
 
## Future TODOs
 
- Two writers on one table: which one fails, and why
- Streaming reads from a table that gets `UPDATE`s
- Iceberg format v3 deletion vectors, next to Delta's
- The image's Iceberg REST catalog instead of the Hadoop catalog
- The sales Parquet file in Iceberg too, for a real Z-order and skipping test
- An `assert` on the history numbers at the end of each check
 
## Change Log
 
| Date | Change |
|---|---|
| 2026-12-07 | v1: one Iceberg notebook on local Spark and three Delta notebooks on Databricks |
| 2026-12-08 | Iceberg side moved to Spark 4.1.4 and Iceberg 1.12.0 (rebuilt image). Added Delta checks: change data feed, column mapping, `VACUUM` retention, `REORG … APPLY (PURGE)` |
 
 
## References
 
- Iceberg: [Spark procedures](https://iceberg.apache.org/docs/latest/spark-procedures/), [evolution](https://iceberg.apache.org/docs/latest/evolution/), [branching and tagging](https://iceberg.apache.org/docs/latest/branching/), [Hadoop catalog](https://iceberg.apache.org/docs/latest/java-api-quickstart/#using-a-hadoop-catalog)
- Tools: [`docker-spark-iceberg`](https://github.com/databricks/docker-spark-iceberg) (Spark, Iceberg and Jupyter in one container, plus a REST catalog and MinIO), [`mmh3`](https://github.com/hajimes/mmh3) (MurmurHash3 for Python, to check Iceberg's bucket transform by hand)
- Databricks: [deletion vectors](https://docs.databricks.com/en/delta/deletion-vectors.html), [liquid clustering](https://docs.databricks.com/aws/en/tables/clustering), [column mapping](https://docs.databricks.com/aws/en/tables/features/column-mapping), [drop a table feature](https://docs.databricks.com/aws/en/tables/features/drop-feature), [change data feed](https://docs.databricks.com/aws/en/tables/features/change-data-feed), [VACUUM](https://docs.databricks.com/aws/sql/language-manual/delta-vacuum)
 
 
