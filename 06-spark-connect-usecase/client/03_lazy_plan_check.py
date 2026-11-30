# Check 3: the client sends an unresolved plan for a wrong query that should fail.
# Expected outcome: wrong query fails only once server analyzes the plan at an action!
# Extra check of sparkcontext added to understand that the client has no access to JVM; it can only query to gRPC 
import logging

from pyspark.errors import AnalysisException

from lab import TRIPS, connect

logging.getLogger("DataFrameQueryContextLogger").setLevel(logging.CRITICAL)

spark = connect()

trips = spark.read.parquet(TRIPS)

#sending qrong column name for intentional test (correct column name: fare_amount)
bad_query = trips.select("fare_amt")
print("1] Built a DataFrame with a wrong column name. No error: only a plan exists.")

try:
    bad_query.count()
except AnalysisException as err:
    print(f"2] The action failed on the server: {err.getCondition()}")
    # The server's message shows the plan it got. A leading ' marks an unresolved node.
    print("   Plan in the server's error message:")
    for line in str(err).splitlines()[1:4]:
        print(f"   {line[:90]}")

try:
    spark.sparkContext
except Exception as err:
    print(f"3] No sparkContext on a connect client: {type(err).__name__}")

