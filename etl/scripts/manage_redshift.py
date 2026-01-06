import redshift_connector
import sys
import os

# --- CONFIGURATION ---
# 1. Run 'terraform output' in your terminal to get these values.
# 2. Update the variables below.

HOST = "secure-stream-warehouse.xxxxxxx.us-east-1.redshift.amazonaws.com" 

DATABASE = "securestream_db"
USER = "admin_user"
PASSWORD = "SecurePass123!" 

IAM_ROLE_ARN = "arn:aws:iam::123456789012:role/secure-stream-redshift-role"

BUCKET_PROCESSED = "secure-stream-processed-xxxx"

def get_connection():
    print("🔌 Connecting to Redshift...")
    try:
        conn = redshift_connector.connect(
            host=HOST,
            database=DATABASE,
            user=USER,
            password=PASSWORD
        )
        conn.autocommit = True
        return conn
    except Exception as e:
        print(f"❌ Connection failed: {e}")
        sys.exit(1)

def create_tables(cursor):
    print("🏗️  Creating Schema/Tables...")
    
    # 1. DROP the table first so we can redefine the schema cleanly
    try:
        cursor.execute("DROP TABLE IF EXISTS public.fact_access_logs;")
        print("✅ Old table dropped.")
    except Exception as e:
        print(f"⚠️ Warning dropping table: {e}")

    # 2. DEFINE Schema that matches the Glue Parquet output EXACTLY
    # Columns in Parquet: log_id, timestamp, action, protocol, bytes_sent, bytes_received, 
    # severity, region, event_timestamp, source_ip_hash, user_id_hash
    sql_ddl = """
    CREATE TABLE public.fact_access_logs (
        log_id          VARCHAR(64),
        timestamp       VARCHAR(64),
        action          VARCHAR(20),
        protocol        VARCHAR(10),
        bytes_sent      BIGINT,
        bytes_received  BIGINT,
        severity        VARCHAR(20),
        region          VARCHAR(20),
        event_timestamp TIMESTAMP encode az64,
        source_ip_hash  VARCHAR(256),
        user_id_hash    VARCHAR(256)
    )
    DISTSTYLE EVEN
    SORTKEY (event_timestamp);
    """
    
    try:
        cursor.execute(sql_ddl)
        print("✅ Fact Table 'fact_access_logs' created with corrected schema.")
    except Exception as e:
        print(f"❌ Error creating tables: {e}")

def load_data(cursor):
    print(f"🚚 Loading Data from s3://{BUCKET_PROCESSED}/curated/ ...")
    
    # The COPY command moves data from S3 Parquet to Redshift Table
    copy_query = f"""
    COPY public.fact_access_logs 
    FROM 's3://{BUCKET_PROCESSED}/curated/' 
    IAM_ROLE '{IAM_ROLE_ARN}' 
    FORMAT AS PARQUET;
    """
    
    try:
        cursor.execute(copy_query)
        print("✅ Data Load (COPY) initiated successfully.")
    except Exception as e:
        print(f"❌ Error loading data: {e}")

def validate_count(cursor):
    print("🔎 Validating Data Count...")
    try:
        cursor.execute("SELECT COUNT(*) FROM public.fact_access_logs;")
        result = cursor.fetchall()
        count = result[0][0]
        print(f"📊 Total Rows in Warehouse: {count}")
        
        if count > 0:
            print("🎉 SUCCESS: Data is live in Redshift!")
        else:
            print("⚠️  WARNING: Table is empty. Check if Glue job wrote data to S3.")
            
    except Exception as e:
        print(f"❌ Error validating count: {e}")

def run_analytics(cursor):
    print("\n📊 Running Security Analytics Demo...")
    print("---------------------------------------")
    try:
        # Query 1: Threats by Severity
        print("1️⃣  Threats by Severity:")
        cursor.execute("""
            SELECT severity, COUNT(*) as count 
            FROM public.fact_access_logs 
            GROUP BY severity 
            ORDER BY count DESC;
        """)
        for row in cursor.fetchall():
            print(f"   - {row[0]}: {row[1]}")

        # Query 2: Top Blocked Actions
        print("\n2️⃣  Action Distribution:")
        cursor.execute("""
            SELECT action, COUNT(*) as count 
            FROM public.fact_access_logs 
            GROUP BY action 
            ORDER BY count DESC;
        """)
        for row in cursor.fetchall():
            print(f"   - {row[0]}: {row[1]}")
            
    except Exception as e:
        print(f"❌ Analytics failed: {e}")

if __name__ == "__main__":
    # Check if configuration is updated
    if "xxxx" in HOST or "xxxx" in BUCKET_PROCESSED:
        print("❌ ERROR: Please update the CONFIGURATION variables at the top of the script with your Terraform outputs.")
        sys.exit(1)

    conn = get_connection()
    cursor = conn.cursor()
    
    # 1. Run DDL (Create Table)
    create_tables(cursor)
    
    # 2. Run Copy (Load Data)
    load_data(cursor)
    
    # 3. Check Results
    validate_count(cursor)

    # 4. Run Analytics (Demo)
    run_analytics(cursor)
    
    cursor.close()
    conn.close()