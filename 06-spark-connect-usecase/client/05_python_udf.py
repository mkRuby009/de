# Check 5: Python UDF code runs in the server's Python, not the client's.

# The UDF is pickled here and run by Python workers beside the executors, which need
# the client's Python minor version and pyarrow. 
# Expected observations
# on the official Docker image: we get PYTHON_VERSION_MISMATCH  (Python 3.10); 
# on the native server: code works ( whose workers use the client's .venv (Python 3.12))

import logging
import platform

from pyspark.sql import functions as F
from pyspark.sql.types import StringType

from lab import TRIPS, connect

logging.getLogger("DataFrameQueryContextLogger").setLevel(logging.CRITICAL)

#pure python UDF
@F.udf(StringType())
def trip_length(miles):
    if miles is None:
        return "unknown"
    if miles < 2:
        return "short (< 2 mi)"
    if miles < 10:
        return "medium (2-10 mi)"
    return "long (10+ mi)"

spark = connect()
print(f"python in this vclient: { platform.python_version()}")

trips = spark.read.parquet(TRIPS)
ordered_trips = (
    trips.groupBy(trip_length("trip_distance").alias("trip_length"))
    .count()
    .orderBy("count",ascending=False)
)

try:
    print(ordered_trips.toPandas().to_string(index=False))
except Exception as err:
    print("UDF failed on the server: ")
    for line in str(err).splitlines():
        if "[PYTHON_VERSION_MISMATCH]" in line:
            start = line.index("[PYTHON_VERSION_MISMATCH]")
            print(f"   {line[start:].split(', PySpark')[0]}")
            break

spark.stop()

