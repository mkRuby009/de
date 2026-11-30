# Check 3: the client sends an unresolved plan; the server checks it.
# The client has no catalog or schema, so a misspelled column passes when the
# DataFrame is built and fails only at the first action, in the server's analyzer
# (UNRESOLVED_COLUMN).
# + Extra check of sparkcontext added to understand that the client has no access to JVM; 
# hence no RDD API supported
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

spark.stop()