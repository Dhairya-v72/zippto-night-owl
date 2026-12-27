USE zippto_night_owl;

-- =========================================================================
-- Purpose: Unit Economics & Contribution Margin (CM) Analysis
-- Formula (per delivered order):
--   Net Revenue = gmv - discount + delivery_fee
--   CM (direct, using rider cost) = (gmv - discount + delivery_fee) - rider_cost
--   OR Platform CM (if using a take_rate / margin on GMV, e.g. 22%):
--     Adjust `platform_margin_pct` below to match your Python notebook.
-- =========================================================================

-- 1. Build a reusable View for order-level unit economics
DROP VIEW IF EXISTS vw_order_unit_economics;

CREATE VIEW vw_order_unit_economics AS
SELECT
    o.order_id,
    o.customer_id,
    o.store_id,
    o.rider_id,
    o.city,
    o.order_date,
    o.order_hour,
    o.is_night_order,
    CASE WHEN o.is_night_order = 1 THEN 'Night (00:00-03:59)' ELSE 'Day (04:00-23:59)' END AS daypart,
    o.status,
    COALESCE(o.promo_code, 'NO_PROMO') AS promo_code,
    o.gmv,
    o.discount,
    o.delivery_fee,
    c.rider_cost_per_order,
    -- Revenue collected on delivered orders
    CASE WHEN o.status = 'DELIVERED' THEN o.gmv - o.discount + o.delivery_fee ELSE 0 END AS net_revenue,
    -- Gross Contribution (adjust 0.22 if your Python model uses a different margin/take-rate)
    CASE
        WHEN o.status = 'DELIVERED' THEN
            (o.gmv * 0.22) + o.delivery_fee - o.discount - COALESCE(c.rider_cost_per_order, 0)
        ELSE 0
    END AS contribution_margin
FROM orders_clean o
LEFT JOIN cost_rider_by_hour_clean c
    ON o.order_hour = c.hour;

-- 2. Contribution Margin Summary: Night vs. Day (Delivered Orders)
SELECT
    daypart,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(gmv), 2) AS avg_gmv,
    ROUND(AVG(delivery_fee), 2) AS avg_delivery_fee,
    ROUND(AVG(discount), 2) AS avg_discount,
    ROUND(AVG(rider_cost_per_order), 2) AS avg_rider_cost,
    ROUND(SUM(contribution_margin), 2) AS total_cm,
    ROUND(AVG(contribution_margin), 2) AS cm_per_order,
    ROUND(100.0 * SUM(contribution_margin) / NULLIF(SUM(gmv), 0), 2) AS cm_pct_of_gmv
FROM vw_order_unit_economics
WHERE status = 'DELIVERED'
GROUP BY daypart
ORDER BY daypart DESC;

-- 3. Contribution Margin by City & Daypart
SELECT
    city,
    daypart,
    COUNT(*) AS delivered_orders,
    ROUND(SUM(gmv), 2) AS total_gmv,
    ROUND(SUM(contribution_margin), 2) AS total_cm,
    ROUND(AVG(contribution_margin), 2) AS cm_per_order,
    ROUND(100.0 * SUM(contribution_margin) / NULLIF(SUM(gmv), 0), 2) AS cm_pct_of_gmv
FROM vw_order_unit_economics
WHERE status = 'DELIVERED'
GROUP BY city, daypart
ORDER BY city, daypart DESC;

-- 4. Contribution Margin by Promo Code & Daypart
SELECT
    daypart,
    promo_code,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(gmv), 2) AS avg_gmv,
    ROUND(AVG(discount), 2) AS avg_discount,
    ROUND(AVG(rider_cost_per_order), 2) AS avg_rider_cost,
    ROUND(AVG(contribution_margin), 2) AS cm_per_order
FROM vw_order_unit_economics
WHERE status = 'DELIVERED'
GROUP BY daypart, promo_code
ORDER BY daypart DESC, delivered_orders DESC;

-- 5. Hourly Contribution Margin Curve (Find profitable vs. loss-making hours)
SELECT
    order_hour,
    daypart,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(gmv), 2) AS avg_gmv,
    ROUND(AVG(rider_cost_per_order), 2) AS avg_rider_cost,
    ROUND(AVG(contribution_margin), 2) AS cm_per_order,
    ROUND(SUM(contribution_margin), 2) AS total_cm
FROM vw_order_unit_economics
WHERE status = 'DELIVERED'
GROUP BY order_hour, daypart
ORDER BY order_hour;