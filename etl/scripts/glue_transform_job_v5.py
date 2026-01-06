import sys
import datetime
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.sql.functions import sha2, concat, lit, col, to_timestamp, to_date

args = getResolvedOptions(sys.argv, ['JOB_NAME', 'S3_INPUT_PATH', 'S3_OUTPUT_PATH'])
sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args['JOB_NAME'], args)

current_time = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
print(f"--- STARTING JOB: v4_VERIFICATION_MODE at {current_time} ---")

print(f"Reading data from {args['S3_INPUT_PATH']}")
datasource0 = glueContext.create_dynamic_frame.from_options(
    format_options={"multiline": False},
    connection_type="s3",
    format="json",
    connection_options={"paths": [args['S3_INPUT_PATH']], "recurse": True},
    transformation_ctx="datasource0"
)

df = datasource0.toDF()


df_cleaned = df.withColumn("event_timestamp", to_timestamp(col("timestamp"))) \
               .fillna({"severity": "UNKNOWN", "region": "global"})

SALT_KEY = "s3cur3_s@lt_v1"

df_anonymized = df_cleaned.withColumn(
    "source_ip_hash", 
    sha2(concat(col("source_ip"), lit(SALT_KEY)), 256)
).withColumn(
    "user_id_hash",
    sha2(concat(col("user_id"), lit(SALT_KEY)), 256)
)

df_temp = df_anonymized.drop("source_ip", "user_id")

print("--- ADDING DATE COLUMN ---")
df_final = df_temp.withColumn("date", to_date(col("event_timestamp")))

print("--- FINAL SCHEMA CHECK (Must contain 'date') ---")
df_final.printSchema()


print(f"Writing data to {args['S3_OUTPUT_PATH']}")
try:
    df_final.write.mode("append") \
        .partitionBy("date") \
        .parquet(args['S3_OUTPUT_PATH'])
    print("--- WRITE SUCCESSFUL ---")
except Exception as e:
    print(f"--- WRITE FAILED: {str(e)} ---")
    raise e

job.commit()