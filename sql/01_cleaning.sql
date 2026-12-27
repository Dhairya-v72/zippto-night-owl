CREATE DATABASE IF NOT EXISTS zippto_night_owl;

USE zippto_night_owl;

SET GLOBAL local_infile = 1;
SHOW GLOBAL VARIABLES LIKE 'local_infile';
CREATE TABLE orders_raw (
    order_id          VARCHAR(30),
    customer_id       VARCHAR(30),
    store_id          VARCHAR(30),
    rider_id          VARCHAR(30),
    city              VARCHAR(50),
    created_at        VARCHAR(40),
    source_system     VARCHAR(30),
    status            VARCHAR(20),
    gmv               DECIMAL(12, 2),
    discount          DECIMAL(12, 2),
    delivery_fee      DECIMAL(12, 2),
    promo_code        VARCHAR(30),
    promised_minutes  INT,
    delivered_minutes VARCHAR(20),
    is_test           VARCHAR(10)
);
USE zippto_night_owl;

TRUNCATE TABLE orders_raw;

LOAD DATA LOCAL INFILE 'C:/Users/Victus/OneDrive/Desktop/zippto-night-owl/data/raw/orders.csv'
INTO TABLE orders_raw
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;



SELECT COUNT(*) AS raw_row_count
FROM orders_raw;

SELECT *
FROM orders_raw
LIMIT 10;


USE zippto_night_owl;

DROP TABLE IF EXISTS riders_raw;
CREATE TABLE riders_raw (
    rider_id VARCHAR(30),
    city     VARCHAR(50)
);

DROP TABLE IF EXISTS stores_raw;
CREATE TABLE stores_raw (
    store_id      VARCHAR(30),
    city          VARCHAR(50),
    night_enabled VARCHAR(10)
);

DROP TABLE IF EXISTS experiment_assignment_raw;
CREATE TABLE experiment_assignment_raw (
    customer_id      VARCHAR(30),
    experiment_group VARCHAR(30),
    assigned_at      VARCHAR(40)
);

DROP TABLE IF EXISTS customers_raw;
CREATE TABLE customers_raw (
    customer_id VARCHAR(30),
    city        VARCHAR(50),
    signup_date VARCHAR(40)
);

DROP TABLE IF EXISTS cost_rider_by_hour_raw;
CREATE TABLE cost_rider_by_hour_raw (
    hour                 INT,
    rider_cost_per_order DECIMAL(10, 2)
);


SELECT 'orders_raw' AS table_name, COUNT(*) AS row_count FROM orders_raw
UNION ALL
SELECT 'riders_raw', COUNT(*) FROM riders_raw
UNION ALL
SELECT 'stores_raw', COUNT(*) FROM stores_raw
UNION ALL
SELECT 'experiment_assignment_raw', COUNT(*) FROM experiment_assignment_raw
UNION ALL
SELECT 'customers_raw', COUNT(*) FROM customers_raw
UNION ALL
SELECT 'cost_rider_by_hour_raw', COUNT(*) FROM cost_rider_by_hour_raw;


-- 1. Check for duplicate order_ids
SELECT 
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS distinct_orders,
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows
FROM orders_raw;

-- 2. Check distinct city names (look for spelling variants like Bombay/Mumbai)
SELECT city, COUNT(*) AS cnt
FROM orders_raw
GROUP BY city
ORDER BY cnt DESC;

-- 3. Check status, is_test (also catches any trailing '\r'), and source_system
SELECT status, COUNT(*) AS cnt FROM orders_raw GROUP BY status;
SELECT is_test, LENGTH(is_test) AS str_len, COUNT(*) AS cnt FROM orders_raw GROUP BY is_test, LENGTH(is_test);
SELECT source_system, COUNT(*) AS cnt FROM orders_raw GROUP BY source_system;

-- 4. Inspect mixed created_at formats (sample 5 per pattern)
SELECT 
    CASE 
        WHEN created_at LIKE '%Z' THEN 'UTC (ends with Z)'
        ELSE 'Local / Other'
    END AS ts_format,
    COUNT(*) AS cnt,
    MIN(created_at) AS sample_min,
    MAX(created_at) AS sample_max
FROM orders_raw
GROUP BY ts_format;

-- 5. Check negative/zero GMV and blank delivered_minutes
SELECT 
    SUM(CASE WHEN gmv < 0 THEN 1 ELSE 0 END) AS negative_gmv,
    SUM(CASE WHEN gmv = 0 THEN 1 ELSE 0 END) AS zero_gmv,
    SUM(CASE WHEN TRIM(delivered_minutes) = '' OR delivered_minutes IS NULL THEN 1 ELSE 0 END) AS blank_delivered_mins
FROM orders_raw;


-- =========================================================================
-- CLEANING & STANDARDIZATION (Raw -> Clean Layer)
-- =========================================================================

-- 1. Clean Orders Table
DROP TABLE IF EXISTS orders_clean;

CREATE TABLE orders_clean AS
WITH deduped AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY created_at ASC) AS rn
    FROM orders_raw
    WHERE TRIM(is_test) = 'False'
)
SELECT
    TRIM(order_id) AS order_id,
    TRIM(customer_id) AS customer_id,
    TRIM(store_id) AS store_id,
    TRIM(rider_id) AS rider_id,
    CASE
        WHEN LOWER(TRIM(city)) IN ('mumbai', 'bombay') THEN 'Mumbai'
        WHEN LOWER(TRIM(city)) IN ('bengaluru', 'bangalore', 'blr') THEN 'Bengaluru'
        WHEN LOWER(TRIM(city)) IN ('gurugram', 'gurgaon') THEN 'Gurugram'
        WHEN LOWER(TRIM(city)) IN ('hyderabad', 'hyd') THEN 'Hyderabad'
        ELSE TRIM(city)
    END AS city,
    -- Convert UTC ('legacy_pos' ending in 'Z') to IST (+05:30); keep 'app' as IST
    CASE
        WHEN created_at LIKE '%Z' THEN
            DATE_ADD(
                STR_TO_DATE(REPLACE(REPLACE(TRIM(created_at), 'T', ' '), 'Z', ''), '%Y-%m-%d %H:%i:%s'),
                INTERVAL 330 MINUTE
            )
        ELSE
            STR_TO_DATE(TRIM(created_at), '%Y-%m-%d %H:%i:%s')
    END AS created_at_ist,
    TRIM(source_system) AS source_system,
    UPPER(TRIM(status)) AS status,
    gmv,
    discount,
    delivery_fee,
    NULLIF(TRIM(promo_code), '') AS promo_code,
    promised_minutes,
    CAST(CAST(NULLIF(TRIM(delivered_minutes), '') AS DECIMAL(10, 2)) AS UNSIGNED) AS delivered_minutes
FROM deduped
WHERE rn = 1;

-- Add derived date/hour columns and indexes for fast analysis
ALTER TABLE orders_clean
    ADD COLUMN order_date DATE GENERATED ALWAYS AS (DATE(created_at_ist)) STORED,
    ADD COLUMN order_hour TINYINT GENERATED ALWAYS AS (HOUR(created_at_ist)) STORED,
    ADD COLUMN is_night_order TINYINT GENERATED ALWAYS AS (CASE WHEN HOUR(created_at_ist) BETWEEN 0 AND 3 THEN 1 ELSE 0 END) STORED,
    ADD PRIMARY KEY (order_id),
    ADD INDEX idx_customer (customer_id),
    ADD INDEX idx_store (store_id),
    ADD INDEX idx_city_date (city, order_date),
    ADD INDEX idx_order_hour (order_hour);

-- 2. Clean Riders Table
DROP TABLE IF EXISTS riders_clean;

CREATE TABLE riders_clean AS
SELECT DISTINCT
    TRIM(rider_id) AS rider_id,
    CASE
        WHEN LOWER(TRIM(city)) IN ('mumbai', 'bombay') THEN 'Mumbai'
        WHEN LOWER(TRIM(city)) IN ('bengaluru', 'bangalore', 'blr') THEN 'Bengaluru'
        WHEN LOWER(TRIM(city)) IN ('gurugram', 'gurgaon') THEN 'Gurugram'
        WHEN LOWER(TRIM(city)) IN ('hyderabad', 'hyd') THEN 'Hyderabad'
        ELSE TRIM(city)
    END AS city
FROM riders_raw;

-- 3. Clean Stores Table
DROP TABLE IF EXISTS stores_clean;

CREATE TABLE stores_clean AS
SELECT DISTINCT
    TRIM(store_id) AS store_id,
    CASE
        WHEN LOWER(TRIM(city)) IN ('mumbai', 'bombay') THEN 'Mumbai'
        WHEN LOWER(TRIM(city)) IN ('bengaluru', 'bangalore', 'blr') THEN 'Bengaluru'
        WHEN LOWER(TRIM(city)) IN ('gurugram', 'gurgaon') THEN 'Gurugram'
        WHEN LOWER(TRIM(city)) IN ('hyderabad', 'hyd') THEN 'Hyderabad'
        ELSE TRIM(city)
    END AS city,
    CASE WHEN LOWER(TRIM(night_enabled)) = 'true' THEN 1 ELSE 0 END AS night_enabled
FROM stores_raw;

-- 4. Clean Experiment Assignment Table
DROP TABLE IF EXISTS experiment_assignment_clean;

CREATE TABLE experiment_assignment_clean AS
SELECT DISTINCT
    TRIM(customer_id) AS customer_id,
    TRIM(experiment_group) AS experiment_group,
    CASE
        WHEN assigned_at LIKE '%Z' THEN
            DATE_ADD(
                STR_TO_DATE(REPLACE(REPLACE(TRIM(assigned_at), 'T', ' '), 'Z', ''), '%Y-%m-%d %H:%i:%s'),
                INTERVAL 330 MINUTE
            )
        ELSE
            STR_TO_DATE(TRIM(assigned_at), '%Y-%m-%d %H:%i:%s')
    END AS assigned_at_ist
FROM experiment_assignment_raw;

-- 5. Clean Customers Table
DROP TABLE IF EXISTS customers_clean;

CREATE TABLE customers_clean AS
SELECT DISTINCT
    TRIM(customer_id) AS customer_id,
    CASE
        WHEN LOWER(TRIM(city)) IN ('mumbai', 'bombay') THEN 'Mumbai'
        WHEN LOWER(TRIM(city)) IN ('bengaluru', 'bangalore', 'blr') THEN 'Bengaluru'
        WHEN LOWER(TRIM(city)) IN ('gurugram', 'gurgaon') THEN 'Gurugram'
        WHEN LOWER(TRIM(city)) IN ('hyderabad', 'hyd') THEN 'Hyderabad'
        ELSE TRIM(city)
    END AS city,
    STR_TO_DATE(LEFT(TRIM(signup_date), 10), '%Y-%m-%d') AS signup_date
FROM customers_raw;

-- 6. Clean Cost Rider By Hour Table
DROP TABLE IF EXISTS cost_rider_by_hour_clean;

CREATE TABLE cost_rider_by_hour_clean AS
SELECT DISTINCT
    hour,
    rider_cost_per_order
FROM cost_rider_by_hour_raw;

-- =========================================================================
-- FINAL VALIDATION CHECKS
-- =========================================================================
SELECT 'orders_clean' AS table_name, COUNT(*) AS row_count FROM orders_clean
UNION ALL SELECT 'riders_clean', COUNT(*) FROM riders_clean
UNION ALL SELECT 'stores_clean', COUNT(*) FROM stores_clean
UNION ALL SELECT 'experiment_assignment_clean', COUNT(*) FROM experiment_assignment_clean
UNION ALL SELECT 'customers_clean', COUNT(*) FROM customers_clean
UNION ALL SELECT 'cost_rider_by_hour_clean', COUNT(*) FROM cost_rider_by_hour_clean;

SELECT city, COUNT(*) AS orders
FROM orders_clean
GROUP BY city
ORDER BY orders DESC;

SELECT
    MIN(created_at_ist) AS min_ts_ist,
    MAX(created_at_ist) AS max_ts_ist
FROM orders_clean;