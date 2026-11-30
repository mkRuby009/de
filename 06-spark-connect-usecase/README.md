# Spark Connect: Thin Client, Remote Driver 
## Status - Completed (but may commit enhancements in upcoming days)



## Goals

Run Spark 4.3 from a thin Python client while the driver stays on the cluster, on one month of real NYC taxi data, and see what changes compared with classic Spark.

## Setup

| Part | What I used |
|---|---|
| Spark | 4.3.0 |
| Server, with Docker | Official `apache/spark:4.3.0` image: a standalone master, two workers and the Spark Connect server, in one `compose.yaml` |
| Server, without Docker | The same 4.3.0 release tarball on Java 21, started by `native/start-server.sh` with the same `conf/` |
| Client | `pyspark-client` 4.3.0 in a uv venv on Python 3.12: no jars, no JVM |
| Data | [NYC TLC yellow taxi trips](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page), September 2026: one Parquet file (3.9M trips) and the taxi zone lookup CSV, kept in a git-ignored `data/` folder |  

New tool for me:

- [pyspark-client](https://github.com/apache/spark/tree/master/python/packaging/client): the pure-Python Spark Connect client. It only talks to a server over an `sc://` URL. It cannot run Spark by itself.


## Project skeleton 

```text
Thin client (laptop)                    Server (Docker or plain install)
  pyspark-client, no JVM                  Spark Connect server = the driver
     │                                       plans and schedules the job
     │── plan, as protobuf over gRPC ──►     │
     │◄── results, as Arrow batches ───      executors on 2 workers
                                             (shuffle: Spark's own row format over Netty)
```

The client only knows `sc://localhost:15002`. The 5 scripts in `client/` ran unchanged against both servers, except only TAXI_DATA_DIR changes for the native one.
## Results

| # | Check | What I saw |
|---|---|---|
| 1 | The client is thin | 0 jars in the client package. It also ran from `python:3.12-slim`, which has no Java. |
| 2 | The server reads the data | The client passed `/data/...parquet`, a path that does not exist on the laptop. The server read 3,876,044 trips, joined the zone table and sent back 8 rows, one per pickup borough. |
| 3 | The client sends an unresolved plan | A misspelled column failed only at `count()`, on the server: `UNRESOLVED_COLUMN.WITH_SUGGESTION`. The client has no `SparkContext`. |
| 4 | One server, many sessions | Two clients made a temp view with the same name, `my_trips`: one for Manhattan, one for Queens. Each saw only its own rows. Stopping one left the other running. |
| 5 | Python code runs on the server | A Python UDF failed on the Docker server with `PYTHON_VERSION_MISMATCH` (3.10 vs 3.12). It worked on the native server with Python 3.12. |

**Connect tab (check 4):** two sessions online. Each request shows the plan as the client sent it, in protobuf text.

![Spark Connect tab: two sessions, and each request as a protobuf plan](docs/img/connect-tab.png)

**Master UI (check 4):** one Spark application, the Connect server, serves both clients.

![Master UI: one application, the Connect server, serves both clients](docs/img/master-app-page.png)

**SQL tab (check 2):** the borough query, tagged with its Connect session id. The server scans the Parquet file (3,876,044 rows) and the zone CSV (265 rows), then joins and aggregates.

![SQL tab: the borough query, planned and run on the server](docs/img/taxi-query-plan.png)

## Learnings

- **File paths belong to the server.** My first try passed the laptop path of the Parquet file. The Docker server answered `PATH_NOT_FOUND`, because the driver resolves the path, not the client.
- **A session object is not a connection.** I once ran a script with the server down. `getOrCreate()` returned at once, and the first real call kept retrying for minutes. Now `connect()` checks the port first and stops with a clear message.
- **Session state lives on the server.** Temp views and settings belong to one session. Many clients share one driver but not each other's views. A global temp view is different: every client on the server can read it, as `global_temp.<name>`.
- **Python UDFs need the server's Python to match.** The official 4.3.0 image has Python 3.10, while the 4.3 client needs 3.11 or newer. So Python UDFs do not run on that image. DataFrame and SQL code is fine.
- **Client and server versions.** I pin the client to the server's version, 4.3.0. As a test, an older 4.2.0 client still ran checks 1 to 3 against the 4.3.0 server.
- **The Connect server is one long-running driver.** It took all 4 cores of the cluster and kept them with no client connected. In production it needs a core limit or dynamic allocation.

My first attempt to learn spark connect used Spark 3.5.5 on Docker images. The client needed full PySpark, `setuptools` on Python 3.12, and a clean `PYTHONPATH`. On 4.3 the client is one small package.

## How this maps to production?

One long-running Spark server, many thin clients: notebooks, IDEs and apps, with no local Spark install. Data lives in storage that the cluster can reach, not on the clients. Spark Connect has no built-in authentication, so in production it sits behind an authenticating proxy or inside a private network.