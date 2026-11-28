# Helper functions used by other code in project

import os

from pyspark.sql import SparkSession
#envs
REMOTE = os.environ.get("SPARK_REMOTE", "sc://localhost:15002")
UI_URL = os.environ.get("SPARL_UI_URL","http://localhost:4040")

def connect() -> SparkSession:
    return SparkSession\
        .builder\
        .remote(REMOTE)\
        .getOrCreate()


