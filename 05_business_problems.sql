-- ============================================================
-- FILE    : 05_business_problems.sql
-- PURPOSE : 14 business problems, each with a simple query
-- NOTE    : "Delivered" orders are used for revenue / profit.
--           Read the insights in README.md after running each query.
-- ============================================================
USE quickkart_db;

-- ------------------------------------------------------------
-- PROBLEM 1 : How is revenue moving month by month?
-- Why it matters: the manager needs to know the busy and slow months
-- to plan stock, staff and marketing budget.
-- Skills: GROUP BY, SUM, COUNT DISTINCT
-- ------------------------------------------------------------
SELECT order_month,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(revenue), 0)   AS revenue,
       ROUND(SUM(profit), 0)    AS profit
FROM vw_sales
WHERE order_status = 'Delivered'
GROUP BY order_month
ORDER BY order_month;

-- ------------------------------------------------------------
-- PROBLEM 2 : By what % did revenue grow or fall compared with the previous month?
-- Skills: CTE, LAG window function
-- ------------------------------------------------------------
WITH monthly AS (
    SELECT order_month, SUM(revenue) AS revenue
    FROM vw_sales
    WHERE order_status = 'Delivered'
    GROUP BY order_month
),
with_previous AS (
    SELECT order_month,
           revenue,
           LAG(revenue) OVER (ORDER BY order_month) AS prev_revenue
    FROM monthly
)
SELECT order_month,
       ROUND(revenue, 0)      AS revenue,
       ROUND(prev_revenue, 0) AS prev_month_revenue,
       ROUND((revenue - prev_revenue) * 100.0 / prev_revenue, 1) AS growth_pct
FROM with_previous
ORDER BY order_month;

-- ------------------------------------------------------------
-- PROBLEM 3 : Which categories earn the most money and which earn the most profit?
-- Why it matters: high revenue does not always mean high profit.
-- Skills: GROUP BY, SUM, subquery
-- ------------------------------------------------------------
SELECT category,
       SUM(quantity)                                    AS units_sold,
       ROUND(SUM(revenue), 0)                           AS revenue,
       ROUND(SUM(profit), 0)                            AS profit,
       ROUND(SUM(profit) * 100.0 / SUM(revenue), 1)     AS margin_pct,
       ROUND(SUM(revenue) * 100.0 /
            (SELECT SUM(revenue) FROM vw_sales WHERE order_status = 'Delivered'), 1) AS revenue_share_pct
FROM vw_sales
WHERE order_status = 'Delivered'
GROUP BY category
ORDER BY revenue DESC;

-- ------------------------------------------------------------
-- PROBLEM 4 : Which 10 products bring the most revenue?
-- Skills: GROUP BY, ORDER BY, LIMIT
-- ------------------------------------------------------------
SELECT product_name,
       category,
       SUM(quantity)          AS units_sold,
       ROUND(SUM(revenue), 0) AS revenue,
       ROUND(SUM(profit), 0)  AS profit
FROM vw_sales
WHERE order_status = 'Delivered'
GROUP BY product_name, category
ORDER BY revenue DESC
LIMIT 10;

-- ------------------------------------------------------------
-- PROBLEM 5 : Which products are listed but never sold? (dead stock)
-- Why it matters: money is blocked in products nobody buys.
-- Skills: LEFT JOIN, IS NULL
-- ------------------------------------------------------------
SELECT p.product_id,
       p.product_name,
       p.category,
       p.selling_price
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
WHERE oi.product_id IS NULL;

-- ------------------------------------------------------------
-- PROBLEM 6 : Which cities give the most revenue?
-- Skills: GROUP BY, COUNT DISTINCT, LIMIT
-- ------------------------------------------------------------
SELECT city,
       COUNT(DISTINCT customer_id) AS buyers,
       COUNT(DISTINCT order_id)    AS orders,
       ROUND(SUM(revenue), 0)      AS revenue,
       ROUND(SUM(revenue) / COUNT(DISTINCT order_id), 0) AS avg_order_value
FROM vw_sales
WHERE order_status = 'Delivered'
GROUP BY city
ORDER BY revenue DESC
LIMIT 10;

-- ------------------------------------------------------------
-- PROBLEM 7A : Who are our top 10 customers?
-- Skills: GROUP BY, ORDER BY, LIMIT
-- ------------------------------------------------------------
SELECT customer_id,
       customer_name,
       city,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(revenue), 0)   AS total_spend
FROM vw_sales
WHERE order_status = 'Delivered'
GROUP BY customer_id, customer_name, city
ORDER BY total_spend DESC
LIMIT 10;

-- PROBLEM 7B : How much revenue comes from our best customers? (80/20 rule check)
-- We split buying customers into 10 equal groups (decile 1 = top 10% spenders)
-- Skills: CTE, NTILE window function, subquery
WITH customer_spend AS (
    SELECT customer_id, SUM(revenue) AS total_spend
    FROM vw_sales
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),
ranked AS (
    SELECT customer_id,
           total_spend,
           NTILE(10) OVER (ORDER BY total_spend DESC) AS decile
    FROM customer_spend
)
SELECT decile,
       COUNT(*)                 AS customers,
       ROUND(SUM(total_spend), 0) AS revenue,
       ROUND(SUM(total_spend) * 100.0 / (SELECT SUM(total_spend) FROM customer_spend), 1) AS revenue_share_pct
FROM ranked
GROUP BY decile
ORDER BY decile;

-- ------------------------------------------------------------
-- PROBLEM 8 : How many customers buy only once and how many come back?
-- Skills: CTE, CASE WHEN, subquery
-- ------------------------------------------------------------
WITH orders_per_customer AS (
    SELECT customer_id, COUNT(*) AS total_orders
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),
labelled AS (
    SELECT customer_id,
           total_orders,
           CASE WHEN total_orders = 1             
					THEN '1. One-time buyer'
                WHEN total_orders BETWEEN 2 AND 3 
					THEN '2. Occasional (2-3 orders)'
                ELSE                                   '3. Loyal (4+ orders)'
           END AS customer_type
    FROM orders_per_customer
)
SELECT customer_type,
       COUNT(*) AS customers,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM labelled), 1) AS pct_of_buyers
FROM labelled
GROUP BY customer_type
ORDER BY customer_type;

-- ------------------------------------------------------------
-- PROBLEM 9 : How many registered customers never placed any order?
-- Why it matters: these people can be won back with a first-order coupon.
-- Skills: subquery with NOT IN, COUNT, GROUP BY
-- ------------------------------------------------------------
SELECT COUNT(*) AS never_ordered_customers,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM customers), 1) AS pct_of_all_customers
FROM customers
WHERE customer_id NOT IN (SELECT customer_id FROM orders);

-- Which signup year do they come from?
SELECT DATE_FORMAT(signup_date, '%Y') AS signup_year,
       COUNT(*) AS never_ordered_customers
FROM customers
WHERE customer_id NOT IN (SELECT customer_id FROM orders)
GROUP BY signup_year
ORDER BY signup_year;

-- ------------------------------------------------------------
-- PROBLEM 10 : Which payment method is most used and which has the most cancellations?
-- Skills: GROUP BY, CASE WHEN inside SUM, subquery
-- ------------------------------------------------------------
SELECT payment_method,
       COUNT(*) AS orders,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders), 1) AS order_share_pct,
       SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
       ROUND(SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cancellation_rate_pct
FROM orders
WHERE order_status IN ('Delivered', 'Cancelled', 'Returned')
GROUP BY payment_method
ORDER BY cancellation_rate_pct DESC;

-- ------------------------------------------------------------
-- PROBLEM 11 : Which categories get returned the most?
-- (item level: every item of a returned order counts as returned)
-- Skills: GROUP BY, CASE WHEN inside SUM
-- ------------------------------------------------------------
SELECT category,
       COUNT(*) AS items_sold,
       SUM(CASE WHEN order_status = 'Returned' THEN 1 ELSE 0 END) AS items_returned,
       ROUND(SUM(CASE WHEN order_status = 'Returned' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS return_rate_pct,
       ROUND(SUM(CASE WHEN order_status = 'Returned' THEN revenue ELSE 0 END), 0) AS revenue_returned
FROM vw_sales
WHERE order_status IN ('Delivered', 'Returned')
GROUP BY category
ORDER BY return_rate_pct DESC;

-- ------------------------------------------------------------
-- PROBLEM 12A : Do bigger discounts really create more profit?
-- Skills: CASE WHEN to make groups, GROUP BY, SUM
-- ------------------------------------------------------------
SELECT CASE WHEN discount_pct = 0  THEN '1. No discount'
            WHEN discount_pct <= 10 THEN '2. 1-10%'
            WHEN discount_pct <= 20 THEN '3. 11-20%'
            WHEN discount_pct <= 30 THEN '4. 21-30%'
            ELSE                         '5. Above 30%'
       END AS discount_band,
       SUM(quantity)                                AS units_sold,
       ROUND(SUM(revenue), 0)                       AS revenue,
       ROUND(SUM(profit), 0)                        AS profit,
       ROUND(SUM(profit) * 100.0 / SUM(revenue), 1) AS margin_pct
FROM vw_sales
WHERE order_status = 'Delivered'
GROUP BY discount_band
ORDER BY discount_band;

-- PROBLEM 12B : Where are we selling at a LOSS? (profit below zero)
SELECT category,
       COUNT(*)              AS loss_making_items,
       ROUND(SUM(profit), 0) AS total_loss
FROM vw_sales
WHERE order_status = 'Delivered'
  AND profit < 0
GROUP BY category
ORDER BY total_loss;

-- ------------------------------------------------------------
-- PROBLEM 13 : Which cities have slower delivery than the company average?
-- Skills: JOIN, AVG, HAVING with a subquery
-- ------------------------------------------------------------
SELECT c.city,
       COUNT(*) AS orders,
       ROUND(AVG(o.delivery_days), 1) AS avg_delivery_days,
       ROUND(SUM(CASE WHEN o.order_status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cancellation_rate_pct
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY c.city
HAVING AVG(o.delivery_days) > (SELECT AVG(delivery_days) FROM orders)
ORDER BY avg_delivery_days DESC;

-- ------------------------------------------------------------
-- PROBLEM 14 : What are the top 2 products inside each category?
-- Skills: CTE, RANK window function with PARTITION BY
-- ------------------------------------------------------------
WITH product_sales AS (
    SELECT category, product_name, SUM(revenue) AS revenue
    FROM vw_sales
    WHERE order_status = 'Delivered'
    GROUP BY category, product_name
),
ranked AS (
    SELECT category,
           product_name,
           revenue,
           RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rank_in_category
    FROM product_sales
)
SELECT category,
       product_name,
       ROUND(revenue, 0) AS revenue,
       rank_in_category
FROM ranked
WHERE rank_in_category <= 2
ORDER BY category, rank_in_category;