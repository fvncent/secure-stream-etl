import boto3
import json
import random
import time
import uuid
from datetime import datetime, timezone

BUCKET_NAME = "secure-stream-raw-xxxx" 
REGION = "us-east-1"
FILE_COUNT = 5
RECORDS_PER_FILE = 100

def generate_secure_log():
    """Generates a realistic firewall access log."""
    actions = ["ALLOW", "BLOCK", "DENY", "ALERT"]
    protocols = ["TCP", "UDP", "ICMP"]
    severities = ["LOW", "MEDIUM", "HIGH", "CRITICAL"]
    regions = ["us-east-1", "eu-central-1", "ap-southeast-1"]
    
    # Simulate a realistic IP address
    ip_octets = [str(random.randint(1, 255)) for _ in range(4)]
    source_ip = ".".join(ip_octets)
    
    return {
        "log_id": str(uuid.uuid4()),
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "source_ip": source_ip, # PII: This will be hashed by Glue
        "user_id": f"user_{random.randint(1000, 9999)}", # PII: This will be hashed
        "action": random.choice(actions),
        "protocol": random.choice(protocols),
        "bytes_sent": random.randint(100, 10000),
        "bytes_received": random.randint(100, 10000),
        "severity": random.choice(severities),
        "region": random.choice(regions)
    }

def upload_to_s3(data, filename):
    s3 = boto3.client('s3', region_name=REGION)
    try:
        s3.put_object(
            Bucket=BUCKET_NAME,
            Key=f"firewall_logs/{filename}",
            Body=json.dumps(data, indent=2)
        )
        print(f"✅ Uploaded {filename} to {BUCKET_NAME}")
    except Exception as e:
        print(f"❌ Error uploading to S3: {str(e)}")

def main():
    print(f"🚀 Starting Ingestion Simulation to {BUCKET_NAME}...")
    
    for i in range(FILE_COUNT):
        batch = [generate_secure_log() for _ in range(RECORDS_PER_FILE)]
        filename = f"access_log_{int(time.time())}_{i}.json"
        
        upload_to_s3(batch, filename)
        time.sleep(1) # Sleep to simulate streaming

    print("🎉 Ingestion Complete. Next Step: Trigger your Glue Job.")

if __name__ == "__main__":
    main()