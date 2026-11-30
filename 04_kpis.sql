-- ============================================================
-- FILE    : 04_kpis.sql
-- PURPOSE : The 10 KPIs a manager looks at first
-- NOTE    : "Revenue" counts only DELIVERED orders, because cancelled
--           and returned orders did not bring money to the company.
-- ============================================================
USE quickkart_db;

-- KPI 1 : Total revenue, total profit and profit margin %
SELECT ROUND(SUM(revenue), 0)                          AS total_revenue,
       ROUND(SUM(profit), 0)                           AS total_profit,
       ROUND(SUM(profit) * 100.0 / SUM(revenue), 2)    AS profit_margin_pct
FROM vw_sales
WHERE order_status = 'Delivered';

-- KPI 2 : Total orders placed and how many were delivered
SELECT COUNT(*) AS total_orders,
       SUM(CASE WHEN order_status = 'Delivered' THEN 1 ELSE 0 END) AS delivered_orders
FROM orders;

-- KPI 3 : Average Order Value (AOV) = revenue / number of delivered orders
SELECT ROUND(SUM(revenue) / COUNT(DISTINCT order_id), 0) AS avg_order_value
FROM vw_sales
WHERE order_status = 'Delivered';

-- KPI 4 : Units sold and average items per order
SELECT SUM(quantity)                              AS units_sold,
       ROUND(SUM(quantity) / COUNT(DISTINCT order_id), 2) AS units_per_order
FROM vw_sales
WHERE order_status = 'Delivered';

-- KPI 5 : Customers - registered vs actually bought something
SELECT (SELECT COUNT(*) FROM customers) AS registered_customers,
       (SELECT COUNT(DISTINCT customer_id)
        FROM orders WHERE order_status = 'Delivered') AS buying_customers,
       ROUND((SELECT COUNT(DISTINCT customer_id)
              FROM orders WHERE order_status = 'Delivered') * 100.0
             / (SELECT COUNT(*) FROM customers), 1) AS buying_customers_pct;

-- KPI 6 : Order cancellation rate % and return rate %
SELECT ROUND(SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS cancellation_rate_pct,
       ROUND(SUM(CASE WHEN order_status = 'Returned'  THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS return_rate_pct
FROM orders
WHERE order_status IN ('Delivered', 'Cancelled', 'Returned');

-- KPI 7 : Average delivery time in days
SELECT ROUND(AVG(delivery_days), 2) AS avg_delivery_days
FROM orders;

-- KPI 8 : Repeat customer rate (customers with 2 or more delivered orders)
WITH orders_per_customer AS (
    SELECT customer_id, COUNT(*) AS total_orders
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)
SELECT COUNT(*) AS buying_customers,
       SUM(CASE WHEN total_orders >= 2 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(SUM(CASE WHEN total_orders >= 2 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS repeat_rate_pct
FROM orders_per_customer;

-- KPI 9 : Average revenue per buying customer
SELECT ROUND(SUM(revenue) / COUNT(DISTINCT customer_id), 0) AS revenue_per_customer
FROM vw_sales
WHERE order_status = 'Delivered';

-- KPI 10 : Money lost because of cancelled and returned orders
SELECT order_status,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(revenue), 0)   AS revenue_lost
FROM vw_sales
WHERE order_status IN ('Cancelled', 'Returned')
GROUP BY order_status;