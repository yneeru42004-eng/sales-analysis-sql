-- E-commerce Sales Analysis: SQL queries (SQLite)
-- Tables: customers, products, orders, order_items  (see schema.sql)
-- Net revenue of an order line = quantity * unit_price * (1 - discount_pct / 100)
-- Only 'Completed' orders are counted as sales.

-- 1. Business overview (completed orders only)
SELECT COUNT(DISTINCT o.order_id)                       AS total_orders,
       COUNT(DISTINCT o.customer_id)                    AS active_customers,
       SUM(oi.quantity)                                 AS units_sold,
       ROUND(SUM(oi.quantity * oi.unit_price), 2)                           AS gross_revenue,
       ROUND(SUM(oi.quantity * oi.unit_price * oi.discount_pct / 100.0), 2)                            AS discount_given,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2)                             AS net_revenue,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Completed';

-- 2. Monthly revenue, growth and running total (CTE + window functions)
WITH monthly AS (
    SELECT strftime('%Y-%m', o.order_date) AS month,
           SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0))                      AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Completed'
    GROUP BY month
)
SELECT month,
       ROUND(revenue, 2) AS net_revenue,
       ROUND((revenue - LAG(revenue) OVER (ORDER BY month)) * 100.0
             / LAG(revenue) OVER (ORDER BY month), 1) AS growth_pct,
       ROUND(SUM(revenue) OVER (ORDER BY month), 2)    AS cumulative_revenue
FROM monthly
ORDER BY month;

-- 3. Revenue by category (JOIN with products)
SELECT p.category,
       SUM(oi.quantity)            AS units_sold,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2)        AS net_revenue,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)) * 100.0 / SUM(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0))) OVER (), 1) AS pct_of_total
FROM orders o
JOIN order_items oi ON oi.order_id   = o.order_id
JOIN products p     ON p.product_id  = oi.product_id
WHERE o.status = 'Completed'
GROUP BY p.category
ORDER BY net_revenue DESC;

-- 4. Top 5 products by revenue
SELECT p.product_name, p.category,
       SUM(oi.quantity)     AS units_sold,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2) AS net_revenue
FROM orders o
JOIN order_items oi ON oi.order_id  = o.order_id
JOIN products p     ON p.product_id = oi.product_id
WHERE o.status = 'Completed'
GROUP BY p.product_id
ORDER BY net_revenue DESC
LIMIT 5;

-- 5. Regional performance (JOIN with customers)
SELECT c.region,
       COUNT(DISTINCT o.order_id)    AS orders,
       COUNT(DISTINCT o.customer_id) AS customers,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2)          AS net_revenue,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)) * 100.0 / SUM(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0))) OVER (), 1) AS pct_of_total
FROM orders o
JOIN order_items oi ON oi.order_id    = o.order_id
JOIN customers c    ON c.customer_id  = o.customer_id
WHERE o.status = 'Completed'
GROUP BY c.region
ORDER BY net_revenue DESC;

-- 6. Discount analysis by discount band
SELECT CASE WHEN oi.discount_pct = 0  THEN 'No discount'
            WHEN oi.discount_pct <= 10 THEN '5-10% off'
            ELSE '15-20% off' END       AS discount_band,
       COUNT(*)                         AS order_lines,
       SUM(oi.quantity)                 AS units_sold,
       ROUND(SUM(oi.quantity * oi.unit_price), 2)           AS gross_revenue,
       ROUND(SUM(oi.quantity * oi.unit_price * oi.discount_pct / 100.0), 2)            AS discount_given,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2)             AS net_revenue,
       ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)) * 100.0 / SUM(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0))) OVER (), 1) AS pct_of_net_revenue
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Completed'
GROUP BY discount_band
ORDER BY MIN(oi.discount_pct);

-- 7. Discount rate by month
SELECT strftime('%Y-%m', o.order_date) AS month,
       ROUND(SUM(oi.quantity * oi.unit_price), 2)          AS gross_revenue,
       ROUND(SUM(oi.quantity * oi.unit_price * oi.discount_pct / 100.0), 2)           AS discount_given,
       ROUND(SUM(oi.quantity * oi.unit_price * oi.discount_pct / 100.0) * 100.0 / SUM(oi.quantity * oi.unit_price), 1) AS discount_rate_pct
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Completed'
GROUP BY month
ORDER BY month;

-- 8. Top 3 customers in each region (RANK window function)
WITH customer_revenue AS (
    SELECT c.customer_id, c.customer_name, c.region,
           ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2) AS net_revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id   = o.order_id
    JOIN customers c    ON c.customer_id = o.customer_id
    WHERE o.status = 'Completed'
    GROUP BY c.customer_id
),
ranked AS (
    SELECT *,
           RANK() OVER (PARTITION BY region ORDER BY net_revenue DESC) AS rank_in_region
    FROM customer_revenue
)
SELECT region, rank_in_region, customer_id, customer_name, net_revenue
FROM ranked
WHERE rank_in_region <= 3
ORDER BY region, rank_in_region;

-- 9. Customers inactive for 90+ days (retention insight)
WITH params AS (
    SELECT '2025-12-31' AS as_of_date          -- last day covered by the data
),
last_order AS (
    SELECT customer_id,
           MAX(order_date) AS last_order_date,
           COUNT(*)        AS completed_orders
    FROM orders
    WHERE status = 'Completed'
    GROUP BY customer_id
),
spend AS (
    SELECT o.customer_id,
           ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0)), 2) AS lifetime_spend
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status = 'Completed'
    GROUP BY o.customer_id
)
SELECT c.customer_id, c.customer_name, c.region,
       lo.last_order_date,
       CAST(julianday(p.as_of_date) - julianday(lo.last_order_date) AS INTEGER) AS days_inactive,
       lo.completed_orders,
       s.lifetime_spend
FROM customers c
JOIN last_order lo ON lo.customer_id = c.customer_id
JOIN spend s       ON s.customer_id  = c.customer_id
CROSS JOIN params p
WHERE julianday(p.as_of_date) - julianday(lo.last_order_date) >= 90
ORDER BY s.lifetime_spend DESC;
