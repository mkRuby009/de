# Helper functions used by other code in project

import os

from pyspark.sql import SparkSession

REMOTE = os.environ.get("SPARK_REMOTE", "sc://localhost:15002")

def connect() -> SparkSession:
    return SparkSession\
        .builder\
        .remote(REMOTE)\
        .getOrCreate()


