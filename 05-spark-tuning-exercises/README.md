# Spark Tuning exercises

**Status:** done. I add runs here over time.

**Objective:** find the usual causes of slow Spark jobs and a fix for each. One change per run, measured every time.

## Setup

- **Data:** about 1.64M employee rows in 2 CSV files (about 157 MB). Departments 9 and 10 are made heavy on purpose, 420k rows each, the others about 100k.
- **Cluster:** Spark 4.3.0 standalone on my laptop. 2 workers, 2 executors with 4 cores and 512 MB each. Small on purpose, so skew and spill show up.
- **Method:** one change per run. Each run twice; I report the second, because the first warms the cache. Times come from `%%time` in the notebooks. Tasks, skew and spill come from the Spark UI (Stages and SQL tabs).

## Experiments

| # | Area | Question | Change tested | What I measure |
|---|---|---|---|---|
| [1](01-read.ipynb) | Read | How many partitions does a file read make, and why? | `spark.sql.files.maxPartitionBytes`; CSV vs Parquet | Partition count, read time |
| [2](02-shuffle.ipynb) | Shuffle | Is the shuffle partition count right for this data? | `spark.sql.shuffle.partitions`; AQE coalescing on and off | Task count, time |
| [3](03-join.ipynb) | Join | When does a broadcast join beat a sort-merge join? | Broadcast hint, shuffle hash hint, bucketed tables | Exchanges in the plan, stages, time |
| [4](04-skew.ipynb) | Skew | Why does one task run much longer than the rest? | AQE skew join settings; salting | Slowest task vs median task |
| [5](05-spill.ipynb) | Spill | Why does a task spill to disk? | Fewer columns; more shuffle partitions; cores per executor | Spill (memory and disk) |

## Results

| # | Before | After | What made the difference |
|---|---|---|---|
| 1 | CSV, 2 columns: <t> s | Parquet, 2 columns: <t> s | Parquet reads only the columns asked for |
| 2 | 200 partitions: 200 tasks, <t> s | AQE coalesce: <n> task, <t> s | 10 keys don't need 200 tasks |
| 3 | Sort-merge: 2 exchanges, <t> s | Broadcast: no exchange on emp, <t> s | The small side is copied, the big side never moves |
| 4 | Slowest task <t> s, median <t> s | AQE: <t> s / <t> s. Salting: <t> s / <t> s | The fat partition is cut into pieces |
| 5 | Spill <m> MiB memory, <d> MiB disk | 3 columns: <m> / <d>. 32 partitions: <m> / <d>. 2 cores: <m> / <d> | Smaller rows, smaller partitions, or more memory per task |

![skewed join before the fix](docs/img/exp4-skew-before.png)

![AQE skew join plan](docs/img/exp4-aqe-skew-plan.png)

## What I learned

- A read is split by bytes, about one split per core. `maxPartitionBytes` is only a ceiling.
- More shuffle partitions can't split one key, and with few keys most tasks stay empty.
- AQE marks a partition as skewed only above both the byte threshold and factor x median. The median counts empty partitions.
- `explain()` before an action shows the plan before AQE. The real plan is in the SQL tab.
- Spill that is the same on every task is a memory problem, not skew.

## Cluster notes

- Small executors (512 MB, 4 cores) leave each task only a few tens of MB to sort with. Fewer cores per executor gives each task more.

## Future TODOs

- Table statistics: `ANALYZE TABLE`, `explain(mode="cost")`
- `REBALANCE` hint before a write, against small files
- AQE switch from sort-merge to shuffle hash join
- Storage partition join on Iceberg tables
- Python UDF vs built-in function