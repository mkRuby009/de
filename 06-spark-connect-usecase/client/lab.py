# Helper functions used by other code in project

import os
import socket
import sys
from urllib.parse import urlparse

from pyspark.sql import SparkSession
#envs
REMOTE = os.environ.get("SPARK_REMOTE", "sc://localhost:15002")
DATA_DIR = os.environ.get("TAXI_DATA_DIR", "/data")

TRIPS = f"{DATA_DIR}/yellow_tripdata_2026-09.parquet"
ZONES= f"{DATA_DIR}/taxi_zone_lookup.csv"


def connect() -> SparkSession:
    url = urlparse(REMOTE)
    # Ensuring that client is/can actually connect to spark connect server
    try:
        socket.create_connection((url.hostname, url.port or 15002), timeout=3).close()
    except OSError as err:
        sys.exit(f"Opps! There is no spark server at {REMOTE} ({err}). Start/check the server first!!")
    return SparkSession\
        .builder\
        .remote(REMOTE)\
        .getOrCreate()



