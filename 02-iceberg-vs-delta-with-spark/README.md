# Iceberg vs Delta Lake with Spark

**Status:** v1 done (Dec 2026). Living project - I'll keep adding to it as I try more features of these lakehouse formats.

Iceberg and Delta solve the same problem (ACID tables on plain files) but keep table state differently:
Iceberg as a tree of snapshots committed through a catalog, Delta as an ordered transaction log.
I have tested the main features of these 2 open table formats in Spark notebooks, and checked the results in the table's own metadata - Iceberg metadata tables on one side, `DESCRIBE HISTORY` on the other.

## Setup

| | Iceberg | Delta Lake |
|---|---|---|
| Runs on | local Docker, `docker-spark-iceberg` (image rebuilt for Spark 4.1) | Databricks serverless |
| Engine | Spark 4.1.4 + Iceberg 1.12.0 | DBR 19.16 (Photon), Spark 4.2, via Spark Connect |
| Catalog | Hadoop catalog on a local folder | Unity Catalog |
| Data | small `orders` table, rows inserted by hand | a sales transactions parquet file + Databricks sample retail data |

Different platforms on each side, so this compares behaviour, not speed.

About the Iceberg image: the published `tabulario/spark-iceberg` image is still on Spark 3.5 / Iceberg 1.8, so I rebuilt it from its Dockerfile for Spark 4.1 and Iceberg 1.12 (latest stable, has runtime jars up to Spark 4.1). Had to switch to the Scala 2.13 Iceberg jar, bump py4j, and move the base image from bullseye to bookworm since the bullseye apt repos don't work anymore. MinIO images are also gone from Docker Hub now, so I only start the Spark and REST containers - the notebook doesn't need MinIO anyway.

| Notebook | What's in it |
|---|---|
| [iceberg/iceberg-quick-hands](iceberg/iceberg-quick-hands.ipynb) | hidden partitioning, schema and partition evolution, snapshots, time travel, rollback, tags/branches, `MERGE`, merge-on-read, changelog view, z-order compaction, snapshot expiry |
| [delta/01-delta-basics-time-travel](delta/01-delta-basics-time-travel.ipynb) | `UPDATE` with deletion vectors, time travel, `RESTORE`, `mergeSchema`, column mapping, change data feed, `VACUUM` retention, Iceberg tables written from Databricks |
| [delta/02-deletion-vectors-liquid-clustering](delta/02-deletion-vectors-liquid-clustering.ipynb) | deletion vectors off vs on, `REORG TABLE ... APPLY (PURGE)`, liquid clustering on an existing and a new table |
| [delta/03-data-skipping-zorder](delta/03-data-skipping-zorder.ipynb) | min/max stats per file, `OPTIMIZE ZORDER BY`, files one filter has to read before vs after z-order |

## Feature-wise Observations

| Topic | Iceberg | Delta |
|---|---|---|
| Small deletes / updates | Copy-on-write by default, a 1-row `UPDATE` replaced the whole data file. After switching to merge-on-read, `DELETE` only wrote a small position delete file | Deletion vectors (DVs) were already on in my workspace. DVs off: a small `DELETE` rewrote the full file. DVs on: no rewrite, just a deletion vector |
| Folding deletes back in | `rewrite_data_files` applied the delete file and removed it | `REORG TABLE ... APPLY (PURGE)` rewrote the file and dropped the DV |
| Schema changes | add / rename / drop are metadata only, an older snapshot still reads with its old columns | `mergeSchema` adds columns fine. Rename failed until I enabled column mapping, which is a table feature every reader needs to support |
| Partitioning | hidden partitioning on `days(order_ts)`. Adding `bucket(4, customer)` only applied to new data, old files kept the old spec | didn't use partitions here, used liquid clustering instead |
| Liquid clustering | nothing direct, partition evolution + sort order are the closest | `CLUSTER BY` on a new table and on an existing one. Changing keys is just a metadata commit, old files keep their layout until `OPTIMIZE` |
| Z-order / data skipping | `rewrite_data_files` with a zorder sort. The table is tiny, so it only shows the command, no real gain | rows were spread randomly, so every file covered the whole `InvoiceNo` range and nothing could be skipped. After `OPTIMIZE FULL ZORDER BY (Country, InvoiceNo)`: half the files, most countries in 1-2 files, and one invoice lookup went from all 16 files to 2 of 8 |
| History / undo | snapshots, tags, branches. Wrote to a branch, checked it, then fast-forwarded main. Rollback is metadata only | versions + `RESTORE`, also metadata only. No branches or tags |
| Cleanup | `expire_snapshots` removed what I asked for, no minimum age. The tagged snapshot stayed | `VACUUM` refuses a retention below 7 days |
| Change feed | changelog view worked on copy-on-write history, failed once delete files existed | CDF gave the before/after rows of an `UPDATE`, but can't be read across the rename |
| `MERGE` with a duplicate key | refused (2 source rows matching 1 target row) | refused too |
| Other engines | - | Databricks wrote managed Iceberg tables from the same data |

## Learnings

- Metadata tables / `DESCRIBE HISTORY` answered pretty much everything, never had to go list the storage folder.
- An update is delete + insert in both formats. The real difference is whether the delete rewrites the file or writes a small marker that readers apply at read time.
- Defaults can hide things - DVs were on by default in my workspace, I had to turn them off to even see copy-on-write.
- DVs stay until the file gets rewritten. `OPTIMIZE` may fold them in, `REORG ... APPLY (PURGE)` always does, `VACUUM` never does (but you still need `VACUUM` after, to remove the old files that still have the deleted rows).
- Delta table features like column mapping and DVs raise the table protocol, so every reader has to support them. They can be dropped with `ALTER TABLE ... DROP FEATURE`, but dropping column mapping rewrites all data files - not something to flip casually.
- Serverless needs Unity Catalog and blocks most spark confs. Table properties like `delta.targetFileSize` work instead.
- String keys skip badly: `InvoiceNo` cancellations start with `C`, which sorts after all the numbers, so every file's max was a C value.
- Iceberg's bucket transform is murmur3 - worked out a row's bucket by hand with `mmh3` and it matched.
- Hadoop catalog is ok for a local lab only. Iceberg docs say it's not safe for concurrent writes on local FS or S3, a real setup needs REST / Glue etc.
- A running Spark session ignores new `spark.jars.packages`. My first notebook asked for Iceberg 1.9.1 but actually ran the 1.8.1 bundled in the old image - that's what made me rebuild the image.

## Future TODOs

- two writers on the same table - who fails and why
- streaming reads from a table that gets `UPDATE`s
- Iceberg v3 deletion vectors vs Delta DVs
- switch from the Hadoop catalog to the image's REST catalog
- load the sales parquet into Iceberg too, for a real z-order / skipping test
- asserts on the history numbers after each check

## Change Log

| Date | Change |
|---|---|
| 2026-12-07 | v1 - Iceberg notebook on local Spark, 3 Delta notebooks on Databricks |
| 2026-12-08 | Iceberg moved to Spark 4.1.4 + Iceberg 1.12.0 (rebuilt image). Delta: added CDF, column mapping, VACUUM retention and REORG PURGE checks |
| 2026-12-09 | Iceberg notebook re-run on the new image, with tags/branches, merge-on-read, changelog, z-order compaction and expiry checks |

## References

- [Iceberg Spark procedures](https://iceberg.apache.org/docs/latest/spark-procedures/)
- [Iceberg evolution](https://iceberg.apache.org/docs/latest/evolution/)
- [Iceberg branching and tagging](https://iceberg.apache.org/docs/latest/branching/)
- [Iceberg Hadoop catalog](https://iceberg.apache.org/docs/latest/java-api-quickstart/#using-a-hadoop-catalog)
- [docker-spark-iceberg](https://github.com/databricks/docker-spark-iceberg)
- [mmh3](https://github.com/hajimes/mmh3)
- [Databricks deletion vectors](https://docs.databricks.com/aws/en/tables/features/deletion-vectors)
- [Databricks liquid clustering](https://docs.databricks.com/aws/en/tables/clustering)
- [Databricks column mapping](https://docs.databricks.com/aws/en/tables/features/column-mapping)
- [Databricks drop a table feature](https://docs.databricks.com/aws/en/tables/features/drop-feature)
- [Databricks change data feed](https://docs.databricks.com/aws/en/tables/features/change-data-feed)
- [Databricks VACUUM](https://docs.databricks.com/aws/en/sql/language-manual/delta-vacuum)
