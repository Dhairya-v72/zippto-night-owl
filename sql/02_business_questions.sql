USE zippto_night_owl;

-- =========================================================================
-- Purpose: Core Business KPIs & Exploratory Analysis (uses _clean tables)
-- Note: Night window is 00:00-03:59 (is_night_order = 1)
-- =========================================================================

-- 1. Overall Platform Summary (Order Status & Financials)
SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN status = 'DELIVERED' THEN 1 ELSE 0 END) AS delivered_orders,
    SUM(CASE WHEN status = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled_orders,
    SUM(CASE WHEN status = 'REFUNDED' THEN 1 ELSE 0 END) AS refunded_orders,
    ROUND(100.0 * SUM(CASE WHEN status = 'DELIVERED' THEN 1 ELSE 0 END) / COUNT(*), 2) AS delivery_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN status = 'CANCELLED' THEN 1 ELSE 0 END) / COUNT(*), 2) AS cancel_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN status = 'REFUNDED' THEN 1 ELSE 0 END) / COUNT(*), 2) AS refund_rate_pct,
    ROUND(SUM(gmv), 2) AS total_gmv,
    ROUND(SUM(discount), 2) AS total_discount,
    ROUND(SUM(delivery_fee), 2) AS total_delivery_fee,
    ROUND(SUM(CASE WHEN status = 'DELIVERED' THEN gmv - discount + delivery_fee ELSE 0 END), 2) AS delivered_net_revenue,
    ROUND(AVG(CASE WHEN status = 'DELIVERED' THEN gmv END), 2) AS delivered_aov
FROM orders_clean;

-- 2. Night (00:00-03:59) vs. Day (04:00-23:59) Comparison
SELECT
    CASE WHEN is_night_order = 1 THEN 'Night (00:00-03:59)' ELSE 'Day (04:00-23:59)' END AS daypart,
    COUNT(*) AS total_orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS order_share_pct,
    ROUND(SUM(CASE WHEN status = 'DELIVERED' THEN gmv ELSE 0 END), 2) AS delivered_gmv,
    ROUND(AVG(CASE WHEN status = 'DELIVERED' THEN gmv END), 2) AS delivered_aov,
    ROUND(100.0 * SUM(CASE WHEN status = 'CANCELLED' THEN 1 ELSE 0 END) / COUNT(*), 2) AS cancel_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN status = 'REFUNDED' THEN 1 ELSE 0 END) / COUNT(*), 2) AS refund_rate_pct,
    ROUND(AVG(CASE WHEN status = 'DELIVERED' THEN delivered_minutes END), 2) AS avg_delivery_mins,
    ROUND(100.0 * SUM(CASE WHEN status = 'DELIVERED' AND delivered_minutes <= promised_minutes THEN 1 ELSE 0 END)
          / NULLIF(SUM(CASE WHEN status = 'DELIVERED' THEN 1 ELSE 0 END), 0), 2) AS on_time_sla_pct
FROM orders_clean
GROUP BY is_night_order
ORDER BY is_night_order DESC;

-- 3. City-Level Performance (Overall & Night Share)
SELECT
    city,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN is_night_order = 1 THEN 1 ELSE 0 END) AS night_orders,
    ROUND(100.0 * SUM(CASE WHEN is_night_order = 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS night_share_pct,
    ROUND(SUM(CASE WHEN status = 'DELIVERED' THEN gmv ELSE 0 END), 2) AS delivered_gmv,
    ROUND(AVG(CASE WHEN status = 'DELIVERED' THEN gmv END), 2) AS delivered_aov,
    ROUND(100.0 * SUM(CASE WHEN status = 'CANCELLED' THEN 1 ELSE 0 END) / COUNT(*), 2) AS cancel_rate_pct,
    ROUND(AVG(CASE WHEN status = 'DELIVERED' THEN delivered_minutes END), 2) AS avg_delivery_mins
FROM orders_clean
GROUP BY city
ORDER BY total_orders DESC;

-- 4. Hourly Demand & Rider Cost Profile (0 to 23)
SELECT
    o.order_hour,
    CASE WHEN o.order_hour BETWEEN 0 AND 3 THEN 'Night' ELSE 'Day' END AS daypart,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN o.status = 'DELIVERED' THEN 1 ELSE 0 END) AS delivered_orders,
    ROUND(AVG(CASE WHEN o.status = 'DELIVERED' THEN o.delivered_minutes END), 2) AS avg_delivery_mins,
    ROUND(100.0 * SUM(CASE WHEN o.status = 'DELIVERED' AND o.delivered_minutes > o.promised_minutes THEN 1 ELSE 0 END)
          / NULLIF(SUM(CASE WHEN o.status = 'DELIVERED' THEN 1 ELSE 0 END), 0), 2) AS late_rate_pct,
    c.rider_cost_per_order
FROM orders_clean o
LEFT JOIN cost_rider_by_hour_clean c
    ON o.order_hour = c.hour
GROUP BY o.order_hour, c.rider_cost_per_order
ORDER BY o.order_hour;

-- 5. Promo Code Usage & Discount Impact (Delivered Orders)
SELECT
    COALESCE(promo_code, 'NO_PROMO') AS promo_code,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(gmv), 2) AS avg_gmv,
    ROUND(AVG(discount), 2) AS avg_discount,
    ROUND(AVG(delivery_fee), 2) AS avg_delivery_fee,
    ROUND(100.0 * SUM(discount) / NULLIF(SUM(gmv), 0), 2) AS discount_pct_of_gmv
FROM orders_clean
WHERE status = 'DELIVERED'
GROUP BY COALESCE(promo_code, 'NO_PROMO')
ORDER BY delivered_orders DESC;

-- 6. Night-Enabled Stores Coverage by City
SELECT
    city,
    COUNT(*) AS total_stores,
    SUM(night_enabled) AS night_enabled_stores,
    ROUND(100.0 * SUM(night_enabled) / COUNT(*), 2) AS night_enabled_pct
FROM stores_clean
GROUP BY city
ORDER BY total_stores DESC;