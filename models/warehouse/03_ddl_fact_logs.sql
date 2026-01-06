-- ==========================================
-- FACT TABLE: Network Access Logs
-- Optimized for: Time-series analysis & Threat filtering
-- ==========================================

CREATE TABLE IF NOT EXISTS public.fact_access_logs (
    log_id          VARCHAR(64)   NOT NULL,
    event_timestamp TIMESTAMP     NOT NULL encode az64, -- Compression for performance
    
    -- Dimensions (Foreign Keys)
    user_key        VARCHAR(64)   REFERENCES public.dim_users(user_key),
    threat_key      INT           REFERENCES public.dim_threats(threat_key),
    location_key    INT,
    
    -- Metrics
    bytes_sent      BIGINT,
    bytes_received  BIGINT,
    duration_ms     INT,
    
    -- Metadata
    severity        VARCHAR(20)   encode text255,
    action_taken    VARCHAR(20),  -- e.g., 'BLOCKED', 'ALLOWED'
    
    -- Audit
    etl_job_id      VARCHAR(50),
    loaded_at       TIMESTAMP DEFAULT SYSDATE
)
-- DISTRIBUTION STYLE: KEY
-- We distribute by User Key because analysts often join Fact_Logs with Dim_Users
DISTSTYLE KEY
DISTKEY (user_key)

-- SORT KEY
-- We sort by Timestamp because 90% of queries filter by a date range
COMPOUND SORTKEY (event_timestamp, severity);