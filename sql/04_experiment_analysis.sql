USE zippto_night_owl;

-- =========================================================================
-- Purpose: A/B Test Evaluation (Control vs. Free Delivery Experiment)
-- Joins experiment_assignment_clean with orders_clean / vw_order_unit_economics
-- =========================================================================

-- 1. Sample Ratio Mismatch (SRM) Check: Are customers split ~50/50?
SELECT
    experiment_group,
    COUNT(DISTINCT customer_id) AS assigned_customers,
    ROUND(100.0 * COUNT(DISTINCT customer_id) / SUM(COUNT(DISTINCT customer_id)) OVER (), 2) AS customer_share_pct
FROM experiment_assignment_clean
GROUP BY experiment_group
ORDER BY experiment_group;

-- 2. Overall Experiment Performance (All Orders: Day + Night)
SELECT
    ea.experiment_group,
    COUNT(DISTINCT ea.customer_id) AS assigned_customers,
    COUNT(DISTINCT u.customer_id) AS active_ordering_customers,
    COUNT(u.order_id) AS total_orders,
    SUM(CASE WHEN u.status = 'DELIVERED' THEN 1 ELSE 0 END) AS delivered_orders,
    ROUND(SUM(CASE WHEN u.status = 'DELIVERED' THEN 1 ELSE 0 END) / COUNT(DISTINCT ea.customer_id), 3) AS delivered_orders_per_user,
    ROUND(AVG(CASE WHEN u.status = 'DELIVERED' THEN u.gmv END), 2) AS delivered_aov,
    ROUND(AVG(CASE WHEN u.status = 'DELIVERED' THEN u.delivery_fee END), 2) AS avg_delivery_fee,
    ROUND(SUM(CASE WHEN u.status = 'DELIVERED' THEN u.contribution_margin ELSE 0 END), 2) AS total_cm,
    ROUND(AVG(CASE WHEN u.status = 'DELIVERED' THEN u.contribution_margin END), 2) AS cm_per_delivered_order,
    ROUND(SUM(CASE WHEN u.status = 'DELIVERED' THEN u.contribution_margin ELSE 0 END) / COUNT(DISTINCT ea.customer_id), 2) AS cm_per_assigned_user
FROM experiment_assignment_clean ea
LEFT JOIN vw_order_unit_economics u
    ON ea.customer_id = u.customer_id
GROUP BY ea.experiment_group
ORDER BY ea.experiment_group;

-- 3. Night-Only vs. Day-Only Experiment Lift (Core Test Impact)
SELECT
    u.daypart,
    ea.experiment_group,
    COUNT(u.order_id) AS total_orders,
    SUM(CASE WHEN u.status = 'DELIVERED' THEN 1 ELSE 0 END) AS delivered_orders,
    ROUND(AVG(CASE WHEN u.status = 'DELIVERED' THEN u.gmv END), 2) AS avg_gmv,
    ROUND(AVG(CASE WHEN u.status = 'DELIVERED' THEN u.delivery_fee END), 2) AS avg_delivery_fee,
    ROUND(AVG(CASE WHEN u.status = 'DELIVERED' THEN u.discount END), 2) AS avg_discount,
    ROUND(100.0 * SUM(CASE WHEN u.status = 'CANCELLED' THEN 1 ELSE 0 END) / COUNT(*), 2) AS cancel_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN u.status = 'REFUNDED' THEN 1 ELSE 0 END) / COUNT(*), 2) AS refund_rate_pct,
    ROUND(AVG(CASE WHEN u.status = 'DELIVERED' THEN u.contribution_margin END), 2) AS cm_per_order,
    ROUND(SUM(CASE WHEN u.status = 'DELIVERED' THEN u.contribution_margin ELSE 0 END), 2) AS total_cm
FROM vw_order_unit_economics u
INNER JOIN experiment_assignment_clean ea
    ON u.customer_id = ea.customer_id
GROUP BY u.daypart, ea.experiment_group
ORDER BY u.daypart DESC, ea.experiment_group;

-- 4. Post-Assignment Only Check (Ensure orders occurred AFTER assigned_at_ist)
SELECT
    ea.experiment_group,
    SUM(CASE WHEN o.created_at_ist >= ea.assigned_at_ist THEN 1 ELSE 0 END) AS post_assignment_orders,
    SUM(CASE WHEN o.created_at_ist < ea.assigned_at_ist THEN 1 ELSE 0 END) AS pre_assignment_orders
FROM orders_clean o
INNER JOIN experiment_assignment_clean ea
    ON o.customer_id = ea.customer_id
GROUP BY ea.experiment_group
ORDER BY ea.experiment_group;

-- 5. City-Level Night Experiment Breakdown (Delivered Orders, 00:00-03:59)
SELECT
    u.city,
    ea.experiment_group,
    COUNT(*) AS delivered_night_orders,
    ROUND(AVG(u.gmv), 2) AS avg_gmv,
    ROUND(AVG(u.delivery_fee), 2) AS avg_delivery_fee,
    ROUND(AVG(u.contribution_margin), 2) AS cm_per_order,
    ROUND(SUM(u.contribution_margin), 2) AS total_cm
FROM vw_order_unit_economics u
INNER JOIN experiment_assignment_clean ea
    ON u.customer_id = ea.customer_id
WHERE u.is_night_order = 1
  AND u.status = 'DELIVERED'
GROUP BY u.city, ea.experiment_group
ORDER BY u.city, ea.experiment_group;