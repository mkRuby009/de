#!/usr/bin/env bash
# Start the compose.yaml cluster from the Spark tarball, on this machine:
# 1 master, 2 workers (2 cores, 2 GiB each) and the Spark Connect server.
# A thin wrapper over $SPARK_HOME/sbin: it adds the shared conf/, the worker count and
# the UDF Python. Not start-all.sh: it starts workers over SSH and skips Connect.
# Needs: Java 17 or 21, and SPARK_HOME set to the unpacked Spark folder.
set -euo pipefail

: "${SPARK_HOME:?Set SPARK_HOME to the unpacked spark-4.3.0-bin-hadoop3 folder}"

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
export SPARK_CONF_DIR="$PROJECT_DIR/conf"        # same conf/ as the Docker path
export SPARK_MASTER_HOST="${SPARK_MASTER_HOST:-localhost}"
export SPARK_WORKER_INSTANCES=2                  # two workers, like compose.yaml
# Python for UDF workers: same version as the client, with pyarrow (check 5).
export PYSPARK_PYTHON="${PYSPARK_PYTHON:-$PROJECT_DIR/client/.venv/bin/python}"
MASTER_URL="spark://${SPARK_MASTER_HOST}:7077"

"$SPARK_HOME/sbin/start-master.sh"
"$SPARK_HOME/sbin/start-worker.sh" "$MASTER_URL" --cores 2 --memory 2g
"$SPARK_HOME/sbin/start-connect-server.sh" --master "$MASTER_URL"

echo
echo "Master UI : http://localhost:8080"
echo "Driver UI : http://localhost:4040   (Connect tab: /connect/)"
echo "Connect   : sc://localhost:15002"
echo "Logs      : $SPARK_HOME/logs"