# Spark Tuning Exercises
 
**Objective:** Reproduce the common causes of slow Spark jobs on a small cluster, apply a fix for each, and verify the fix in the query plan and the Spark UI.
 
## Setup
 
- **Data:** about 1.64M employee rows in 2 CSV files and a 10-row department table. Departments 9 and 10 are skewed on purpose (420k rows each, the others about 100k).
- **Cluster:** Spark 4.3.0 standalone on a laptop, 2 executors with 4 cores and 512 MB each. The executors are kept small so that skew and spill show up at this data size.
- **Method:** one change per run, each run twice. The evidence is the plan and the Spark UI metrics (tasks, shuffle read, spill, written files). Wall times at this scale are only indicative.
- AQE and broadcast thresholds are scaled down to the data size where needed. The default value is noted next to each setting in the notebooks.
 
## Experiments
 
| # | Problem | Fixes tested |
|---|---|---|
| [1](01-read.ipynb) | How a file read is split into partitions | `spark.sql.files.maxPartitionBytes`, CSV vs Parquet |
| [2](02-shuffle.ipynb) | 200 shuffle tasks for a 10-key aggregation | `spark.sql.shuffle.partitions`, AQE partition coalescing |
| [3](03-join.ipynb) | A 1.64M-row table shuffled to join a 10-row table | Broadcast join, shuffled hash join (hint and AQE), bucketed tables |
| [4](04-skew-tests.ipynb) | A few tasks much slower than the rest | AQE skew join, salting |
| [5](05-spill.ipynb) | Spill on every task during a sort | Column pruning, more shuffle partitions, fewer cores per executor |
| [6](06-small-files-problem.ipynb) | Many small files from a partitioned write | `coalesce`, `repartition`, rebalance hint, `maxRecordsPerFile` |
| [7](07-udf-tests.ipynb) | A Python UDF for a simple string transformation | Built-in function |
| [8](08-null-join-keys.ipynb) | NULL join keys collected in one task of an outer join | `spark.sql.shuffle.spreadNullJoinKeys.enabled`, split and union |
| [9](09-table-stats.ipynb) | A small aggregate not broadcast, for lack of statistics | `ANALYZE TABLE` with CBO, AQE at runtime |
 
Each notebook ends with its own observations.
 
## Spark UI snapshots
 
**Shuffle partitions.** AQE coalesced the 200 shuffle partitions of a 10-key aggregation into one, at runtime.
 
![AQE coalesce](docs/img/exp2-aqe-coalesce.png)
 
**Joins.** Left to right: sort merge join (Exchange and Sort on both sides), broadcast hash join (no Exchange on emp), and the same sort merge join converted by AQE to a shuffled hash join (no Sort).
 
<img src="docs/img/exp3-smj-plan.png" width="32%"> <img src="docs/img/exp3-bhj-plan.png" width="32%"> <img src="docs/img/exp3-aqe-shj-plan.png" width="32%">
 
**Skew.** The tasks holding the hot departments run far longer than the median task. AQE splits the skewed partitions at runtime (`SortMergeJoin(skew=true)`).
 
![skewed join before the fix](docs/img/exp4-skew-before.png)
 
![AQE skew join plan](docs/img/exp4-aqe-skew-plan.png)
 
**Spill.** Every task spills about the same amount, so the cause is memory per task, not skew. With only the needed columns, the sort fits in memory.
 
![spill before](docs/img/exp5-spill-before.png)
 
![spill after](docs/img/exp5-spill-after.png)
 
**Small files.** With the rebalance hint, the partitioned write produced 14 files instead of 54 with `partitionBy` alone. The hot departments got a few files each, the others one.
 
![rebalance write](docs/img/exp6-files-rebalance.png)
 
**NULL join keys.** Before: one task reads every row with a NULL key. After `spreadNullJoinKeys`: the NULL rows are spread over all tasks.
 
![NULL keys before](docs/img/exp8-null-skew-before.png)
 
![NULL keys spread](docs/img/exp8-null-spread-after.png)
 
**Table statistics.** Left: with CBO and column statistics, the aggregate is broadcast at planning time and emp is never shuffled. Right: AQE reaches the same broadcast join only at runtime, after emp has already been shuffled.
 
<img src="docs/img/exp9-cbo-plan.png" width="48%"> <img src="docs/img/exp9-aqe-plan.png" width="48%">
 
## Tuning approach

Experiments in this project follow below order to debug a slow Spark job:-

1. **Find the slow stage.** In the Spark UI, compare the slowest task with the median task for duration, shuffle read and spill.
2. **Name the cause from the symptom.** A few slow tasks point to skew, from hot keys or NULL keys. Spill on every task points to too little memory per task. Many near-empty tasks point to the partition count. Many small output files point to the write.
3. **Remove work before tuning it.** Broadcasting the small side, pruning columns and using built-in functions instead of Python UDFs save more than any configuration change.
4. **Let the engine adapt.** AQE corrects partition counts, skewed joins and join strategies at runtime. Table statistics let the planner choose correctly before the first shuffle runs.
5. **Verify in the plan.** Every fix is checked in the physical plan and the task metrics, not in wall time alone.
 
## Potential TODOs
 
- Storage partition join on Iceberg tables: two tables bucketed the same way on the join key, joined without a shuffle.
 
## References
 
- https://spark.apache.org/docs/latest/sql-performance-tuning.html
- https://spark.apache.org/docs/latest/configuration.html
 
