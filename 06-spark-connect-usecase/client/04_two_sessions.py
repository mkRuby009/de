# check 4: one shared driver, isolated sessions.

# Run in two terminals with two boroughs, e.g. Manhattan and Queens. Both sessions
# create a temp view named my_trips, yet each sees only its own rows: views and
# settings are per session. Ctrl+C ends one client; the other and the server go on.

import sys
import time

from lab import TRIPS, ZONES, connect

borough = sys.argv[1] if len(sys.argv) > 1 else "Manhattan"

spark = connect()
s_id = spark.session_id[:8]

spark.read.parquet(TRIPS).createOrReplaceTempView("trips")
spark.read.csv(ZONES, header = True, inferSchema=True)\
.createOrReplaceTempView("zones")

spark.sql(f"""
    CREATE OR REPLACE TEMP VIEW my_trips AS
        SELECT t.*
        FROM trips AS t
        JOIN zones AS z ON t.PULocationID = z.LocationID
        WHERE z.borough = '{borough}'
""")

print(f"Session {s_id}: my_trips = pickups in {borough}")

try:
    n = 0
    while True:
        n+= 1
        row = spark.sql(
            "SELECT COUNT(*) AS trips, ROUND(AVG(fare_amount), 2) AS avg_fare FROM my_trips"
        ).first()
        print(f"[{s_id}] query {n}: {row.trips:,} trips, average fare {row.avg_fare} USD", flush=True)
        time.sleep(5)
except KeyboardInterrupt:
    print(f"\n[{s_id}] Stopping this client only..")
finally:
    spark.stop()