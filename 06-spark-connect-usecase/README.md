# Spark Connect: Thin Client, Remote Driver 
## Status - WIP

**Objective:** Run Spark 4.3 from a thin Python client while the driver stays on the cluster, and measure what crosses the wire between them.

## Why this project?

In classic client mode, my laptop is the driver. It plans the job, holds the results, and has to stay up. Spark Connect splits that. The client only sends a plan and gets results back. I wanted to see how much that changes in practice, on the newest Spark, with a setup I can explain end to end.

## Setup

| Part | What I used |
|---|---|
| Spark | 4.3.0 |
| Server, with Docker | Official `apache/spark:4.3.0` image: a standalone master, two workers and the Spark Connect server, in one `compose.yaml` |
| Server, without Docker | The same 4.3.0 release tarball on Java 21, started by `native/start-server.sh` with the same `conf/` |
| Client | `pyspark-client` 4.3.0 in a uv venv on Python 3.12: no jars, no JVM |

Tools that were new to me:

- [pyspark-client](https://github.com/apache/spark/tree/master/python/packaging/client): the pure-Python Spark Connect client. It only talks to a server over an `sc://` URL. It cannot run Spark by itself.
- [apache/spark-docker](https://github.com/apache/spark-docker): where the official Spark images come from.

## What runs where

```text
Thin client (laptop)                    Server (Docker or plain install)
  pyspark-client, no JVM                  Spark Connect server = the driver
     │                                       plans and schedules the job
     │── plan, as protobuf over gRPC ──►     │
     │◄── results, as Arrow batches ───      executors on 2 workers
                                             (shuffle: Spark's own row format over Netty)
```

The client only knows `sc://localhost:15002`. The same four scripts in `client/` ran unchanged against both servers.

## Results

| # | Check | Result |
|---|---|---|
| 1 | The client is thin | 0 jars in the client package. It also ran from `python:3.12-slim`, which has no Java. |
| 2 | What crosses the wire: 20M rows generated and aggregated on the cluster | 12.5 MiB shuffled inside the cluster; 365 rows, 10 KiB of Arrow, back to the client |
| 3 | The client sends an unresolved plan | A wrong column name failed only at `count()`, on the server: `UNRESOLVED_COLUMN.WITH_SUGGESTION` |
| 4 | One server, many sessions | Two clients ran at once. Stopping one left the other client and the server running. |

The Docker server and the tarball server gave the same numbers.

![Query plan in the Spark UI](docs/img/wire-check.png)

![Two sessions in the Connect tab](docs/img/two-sessions.png)

## What I learned

- **Client and server versions.** I pin the client to the server's version, 4.3.0. As a test, an older 4.2.0 client still ran every check against the 4.3.0 server. On 3.5.5 I had matched them exactly.
- **The client gets DataFrames and SQL only.** No RDD API and no `SparkContext`.
- **Arrow is not the shuffle format.** Arrow carries results to the client. Executors shuffle Spark's own row format over Netty.
- **The Connect server is one long-running driver.** It took all 4 cores of the cluster and kept them with no client connected. In production it needs a core limit or dynamic allocation.
- `<add what surprised you on your run>`

My first try used Spark 3.5.5 on tutorial Docker images. The client needed full PySpark, `setuptools` on Python 3.12, and a clean `PYTHONPATH`. On 4.3 the client is one small package.

## How this maps to production

One long-running Spark server, many thin clients: notebooks, IDEs and apps, with no local Spark install. Spark Connect has no built-in authentication, so in production it sits behind an authenticating proxy or inside a private network.