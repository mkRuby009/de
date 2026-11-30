# Check 2: the server, not the client, reads the data.

# TRIPS and ZONES are server paths (/data inside the containers), so this client
# never sees the files. It sends SQL; the cluster reads 3.9M trips, joins the zone
# table and returns only 8 rows (trips per pickup borough) as Arrow.


import os
from lab import TRIPS, ZONES, connect

spark = connect()

print(f"Trips file (server path) : {TRIPS}")
print(f"checking if above path exists on this client : {os.path.exists(TRIPS)}")

trips = spark.read.parquet(TRIPS)
zones = spark.read.csv(ZONES, header= True, inferSchema=True)

#Creating temp views on server
trips.createOrReplaceTempView("trips")
zones.createOrReplaceTempView("zones")

print(f"Trips in the file  : {trips.count():,}")

report = spark.sql("""
    SELECT 
        z.borough AS pickup_borough,
        COUNT(*) AS trips,
        ROUND(AVG(t.trip_distance), 2) AS avg_miles,
        ROUND(AVG(t.fare_amount),2) AS avg_fare
    FROM
        trips AS t
        JOIN zones AS z
    ON t.PUlocationID = z.LocationID
    WHERE t.fare_amount > 0
    GROUP BY z.borough
    ORDER BY trips DESC
""")

print("\n Trips per pickup borough (computed on the cluster):")
print(report.toPandas().to_string(index=False))

spark.stop()