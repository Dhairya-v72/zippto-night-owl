
USE zippto_night_owl;

-- ============================================================
-- 05_city_level_dashboard_export.sql
-- Purpose: City-wise Control vs Free Delivery Experiment Analysis
-- Analysis Unit: Assigned Customer (Intent-to-Treat)
-- City Source: customers_clean
-- Timestamp Source: orders_clean.created_at_ist
-- Unit Economics Source: vw_order_unit_economics
-- Experiment Cutoff: 23 Nov 2026 (exclusive)
-- ============================================================

SET @experiment_end_exclusive = '2026-11-23 00:00:00';


-- ============================================================
-- 1. CUSTOMER ASSIGNMENT AND CITY
-- ============================================================

WITH assigned_customers AS (

    SELECT
        ea.customer_id,
        ea.experiment_group,
        ea.assigned_at_ist,
        c.city

    FROM experiment_assignment_clean ea

    INNER JOIN customers_clean c
        ON ea.customer_id = c.customer_id

),


-- ============================================================
-- 2. CUSTOMER-LEVEL EXPERIMENT METRICS
-- ============================================================

customer_metrics AS (

    SELECT
        ac.customer_id,
        ac.experiment_group,
        ac.city,

        -- Unique customers with delivered orders
        MAX(CASE
            WHEN oc.status = 'DELIVERED'
            THEN 1 ELSE 0
        END) AS delivered_ordering_customers,

        -- Unique customers with night delivered orders
        MAX(CASE
            WHEN oc.status = 'DELIVERED'
             AND oc.is_night_order = 1
            THEN 1 ELSE 0
        END) AS night_ordering_customers,

        -- Total delivered orders
        COUNT(DISTINCT CASE
            WHEN oc.status = 'DELIVERED'
            THEN oc.order_id
        END) AS delivered_orders,

        -- Night delivered orders
        COUNT(DISTINCT CASE
            WHEN oc.status = 'DELIVERED'
             AND oc.is_night_order = 1
            THEN oc.order_id
        END) AS night_delivered_orders,

        -- Day delivered orders
        COUNT(DISTINCT CASE
            WHEN oc.status = 'DELIVERED'
             AND oc.is_night_order = 0
            THEN oc.order_id
        END) AS day_delivered_orders,

        -- Total contribution margin
        SUM(CASE
            WHEN oc.status = 'DELIVERED'
            THEN COALESCE(v.contribution_margin, 0)
            ELSE 0
        END) AS total_contribution_margin,

        -- Night contribution margin
        SUM(CASE
            WHEN oc.status = 'DELIVERED'
             AND oc.is_night_order = 1
            THEN COALESCE(v.contribution_margin, 0)
            ELSE 0
        END) AS night_contribution_margin,

        -- Day contribution margin
        SUM(CASE
            WHEN oc.status = 'DELIVERED'
             AND oc.is_night_order = 0
            THEN COALESCE(v.contribution_margin, 0)
            ELSE 0
        END) AS day_contribution_margin

    FROM assigned_customers ac

    LEFT JOIN orders_clean oc
        ON ac.customer_id = oc.customer_id
       AND oc.created_at_ist >= ac.assigned_at_ist
       AND oc.created_at_ist < @experiment_end_exclusive

    LEFT JOIN vw_order_unit_economics v
        ON oc.order_id = v.order_id

    GROUP BY
        ac.customer_id,
        ac.experiment_group,
        ac.city

),


-- ============================================================
-- 3. CITY-WISE EXPERIMENT AGGREGATION
-- ============================================================

city_metrics AS (

    SELECT
        city,
        experiment_group,

        COUNT(DISTINCT customer_id) AS assigned_customers,

        SUM(delivered_ordering_customers)
            AS delivered_ordering_customers,

        SUM(night_ordering_customers)
            AS night_ordering_customers,

        SUM(delivered_orders)
            AS delivered_orders,

        SUM(night_delivered_orders)
            AS night_delivered_orders,

        SUM(day_delivered_orders)
            AS day_delivered_orders,

        SUM(total_contribution_margin)
            AS total_contribution_margin,

        SUM(night_contribution_margin)
            AS night_contribution_margin,

        SUM(day_contribution_margin)
            AS day_contribution_margin

    FROM customer_metrics

    GROUP BY
        city,
        experiment_group

)


-- ============================================================
-- 4. FINAL CITY-WISE DASHBOARD EXPORT
-- ============================================================

SELECT
    city,
    experiment_group,

    assigned_customers,

    delivered_ordering_customers,
    night_ordering_customers,

    delivered_orders,
    night_delivered_orders,
    day_delivered_orders,

    -- Overall customer conversion
    ROUND(
        100.0 * delivered_ordering_customers /
        NULLIF(assigned_customers, 0),
        2
    ) AS customer_conversion_pct,

    -- Night customer conversion
    ROUND(
        100.0 * night_ordering_customers /
        NULLIF(assigned_customers, 0),
        2
    ) AS night_customer_conversion_pct,

    -- Orders per assigned customer
    ROUND(
        delivered_orders /
        NULLIF(assigned_customers, 0),
        4
    ) AS delivered_orders_per_customer,

    ROUND(
        night_delivered_orders /
        NULLIF(assigned_customers, 0),
        4
    ) AS night_orders_per_customer,

    -- Contribution margin
    ROUND(total_contribution_margin, 2)
        AS total_contribution_margin,

    ROUND(night_contribution_margin, 2)
        AS night_contribution_margin,

    ROUND(day_contribution_margin, 2)
        AS day_contribution_margin,

    -- Contribution margin per assigned customer
    ROUND(
        total_contribution_margin /
        NULLIF(assigned_customers, 0),
        2
    ) AS total_cm_per_customer,

    ROUND(
        night_contribution_margin /
        NULLIF(assigned_customers, 0),
        2
    ) AS night_cm_per_customer,

    ROUND(
        day_contribution_margin /
        NULLIF(assigned_customers, 0),
        2
    ) AS day_cm_per_customer,

    -- Contribution margin per delivered order
    ROUND(
        total_contribution_margin /
        NULLIF(delivered_orders, 0),
        2
    ) AS total_cm_per_order,

    ROUND(
        night_contribution_margin /
        NULLIF(night_delivered_orders, 0),
        2
    ) AS night_cm_per_order,

    ROUND(
        day_contribution_margin /
        NULLIF(day_delivered_orders, 0),
        2
    ) AS day_cm_per_order

FROM city_metrics

ORDER BY
    city,
    experiment_group;


USE zippto_night_owl;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows
FROM vw_order_unit_economics;