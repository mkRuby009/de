#!/usr/bin/env bash
# Stop what start-server.sh started, in reverse order.
set -euo pipefail

: "${SPARK_HOME:?Set SPARK_HOME to the unpacked spark-4.3.0-bin-hadoop3 folder}"

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
export SPARK_CONF_DIR="$PROJECT_DIR/conf"
export SPARK_WORKER_INSTANCES=2

"$SPARK_HOME/sbin/stop-connect-server.sh"
"$SPARK_HOME/sbin/stop-worker.sh"
"$SPARK_HOME/sbin/stop-master.sh"