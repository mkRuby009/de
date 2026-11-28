import pathlib
import platform
import shutil

import pyspark

from lab import REMOTE, connect

pkg_dir = pathlib.Path(pyspark.__file__).parent
print(f"package directory: {pkg_dir}")

jar_count = sum(1 for _ in pkg_dir.rglob("*.jar"))

print(f"Python on this machine      : {platform.python_version()}")
print(f"Client package version      : {pyspark.__version__}")
print(f"Jars inside the client pkg  : {jar_count}")
print(f"'java' on this machine PATH : {shutil.which('java') or 'not found'}")

spark = connect()

print(f"Connected to                : {REMOTE}")
print(f"Server Spark version        : {spark.version}")
print(f"Session id                  : {spark.session_id}")
print(f"spark.range(1000).count()   : {spark.range(1000).count()}  (computed on the cluster)")

spark.stop()
