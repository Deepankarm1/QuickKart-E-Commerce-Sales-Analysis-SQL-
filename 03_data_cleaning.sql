-- ============================================================
-- FILE    : 03_data_cleaning.sql
-- PURPOSE : Find and fix data quality problems before any analysis
-- RULE    : first CHECK the problem, then FIX it, then CHECK again
-- ============================================================
USE quickkart_db;

-- MySQL Workbench blocks UPDATE/DELETE without a key, so switch that off for this session
SET SQL_SAFE_UPDATES = 0;

-- ------------------------------------------------------------
-- STEP 0 : Row counts BEFORE cleaning (we compare at the end)
-- ------------------------------------------------------------
SELECT 'customers'   AS table_name, COUNT(*) AS rows_before FROM customers
UNION ALL SELECT 'products',    COUNT(*) FROM products
UNION ALL SELECT 'orders',      COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items;

-- ------------------------------------------------------------
-- STEP 1 : DUPLICATE ROWS
-- ------------------------------------------------------------
-- 1a. Which ids appear more than once?
SELECT customer_id, COUNT(*) AS times_present
FROM customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

SELECT order_id, COUNT(*) AS times_present
FROM orders
GROUP BY order_id
HAVING COUNT(*) > 1;

SELECT order_item_id, COUNT(*) AS times_present
FROM order_items
GROUP BY order_item_id
HAVING COUNT(*) > 1;

-- 1b. See which copies will be removed using a CTE + window function.
--     rn = 1 is the original row, rn = 2,3... are duplicates
WITH numbered AS (
    SELECT row_id, customer_id,
           ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY row_id) AS rn
    FROM customers
)
SELECT * FROM numbered WHERE rn > 1;

-- 1c. Add an index so the delete runs fast
CREATE INDEX idx_cust_id  ON customers(customer_id);
CREATE INDEX idx_order_id ON orders(order_id);
CREATE INDEX idx_item_id  ON order_items(order_item_id);

-- 1d. Delete the extra copies. We keep the row with the smallest row_id.
--     (c1 is the extra copy, c2 is the original with a smaller row_id)
DELETE c1
FROM customers c1
JOIN customers c2
  ON c1.customer_id = c2.customer_id
 AND c1.row_id > c2.row_id;

DELETE o1
FROM orders o1
JOIN orders o2
  ON o1.order_id = o2.order_id
 AND o1.row_id > o2.row_id;

DELETE i1
FROM order_items i1
JOIN order_items i2
  ON i1.order_item_id = i2.order_item_id
 AND i1.row_id > i2.row_id;

-- 1e. Check again: all three queries below must return 0 rows
SELECT customer_id   FROM customers   GROUP BY customer_id   HAVING COUNT(*) > 1;
SELECT order_id      FROM orders      GROUP BY order_id      HAVING COUNT(*) > 1;
SELECT order_item_id FROM order_items GROUP BY order_item_id HAVING COUNT(*) > 1;

-- ------------------------------------------------------------
-- STEP 2 : EXTRA SPACES AND INCONSISTENT TEXT
-- ------------------------------------------------------------
-- 2a. Check: how messy is the city column?
SELECT DISTINCT city FROM customers ORDER BY city;

-- 2b. Remove spaces at the start/end of text columns
UPDATE customers SET customer_name = TRIM(customer_name),
                     email         = TRIM(email),
                     city          = TRIM(city);

UPDATE products SET product_name = TRIM(product_name),
                    category     = TRIM(category);

UPDATE orders SET order_status   = TRIM(order_status),
                  payment_method = TRIM(payment_method);

-- 2c. Make city names look the same: first letter capital, rest small
--     Example: 'MUMBAI' and 'mumbai' both become 'Mumbai'
UPDATE customers
SET city = CONCAT(UPPER(LEFT(city, 1)), LOWER(SUBSTRING(city, 2)));

-- 2d. 'Bangalore' and 'Bengaluru' are the same city, keep one name
UPDATE customers SET city = 'Bengaluru' WHERE city = 'Bangalore';

-- 2e. Gender has M, F, male, female, Male, Female. Keep only Male / Female
UPDATE customers
SET gender = CASE
                WHEN UPPER(gender) IN ('M', 'MALE')   THEN 'Male'
                WHEN UPPER(gender) IN ('F', 'FEMALE') THEN 'Female'
                ELSE 'Unknown'
             END;

-- 2f. Product category: fix capital/small letter differences
UPDATE products
SET category = CASE
                  WHEN LOWER(category) = 'electronics'    THEN 'Electronics'
                  WHEN LOWER(category) = 'fashion'        THEN 'Fashion'
                  WHEN LOWER(category) = 'home & kitchen' THEN 'Home & Kitchen'
                  WHEN LOWER(category) = 'beauty'         THEN 'Beauty'
                  WHEN LOWER(category) = 'sports'         THEN 'Sports'
                  WHEN LOWER(category) = 'books'          THEN 'Books'
                  ELSE category
               END;

-- 2g. Payment method has many spellings (upi, UPI, Cash On Delivery, cod ...)
UPDATE orders
SET payment_method = CASE
                        WHEN LOWER(payment_method) = 'upi'                       THEN 'UPI'
                        WHEN LOWER(payment_method) = 'credit card'               THEN 'Credit Card'
                        WHEN LOWER(payment_method) = 'debit card'                THEN 'Debit Card'
                        WHEN LOWER(payment_method) IN ('cod', 'cash on delivery') THEN 'COD'
                        WHEN LOWER(payment_method) = 'net banking'               THEN 'Net Banking'
                        ELSE payment_method
                     END;

-- 2h. Order status: Delivered / delivered / DELIVERED -> Delivered
UPDATE orders
SET order_status = CONCAT(UPPER(LEFT(order_status, 1)), LOWER(SUBSTRING(order_status, 2)));

-- 2i. Check again: every list should now be short and clean
SELECT DISTINCT city           FROM customers ORDER BY city;
SELECT DISTINCT gender         FROM customers;
SELECT DISTINCT category       FROM products;
SELECT DISTINCT payment_method FROM orders;
SELECT DISTINCT order_status   FROM orders;

-- ------------------------------------------------------------
-- STEP 3 : MISSING / FAKE VALUES
-- ------------------------------------------------------------
-- 3a. Blank emails are stored as '' (empty text). Real missing value should be NULL
SELECT COUNT(*) AS blank_emails FROM customers WHERE email = '';

UPDATE customers SET email = NULL WHERE email = '';

-- 3b. delivery_days = 0 (cancelled / not yet delivered) or -1 (wrong entry)
--     is not a real delivery time, so we set it to NULL. Averages then ignore it.
SELECT order_status, COUNT(*) AS orders_with_bad_days
FROM orders
WHERE delivery_days <= 0
GROUP BY order_status;

UPDATE orders SET delivery_days = NULL WHERE delivery_days <= 0;

-- ------------------------------------------------------------
-- STEP 4 : IMPOSSIBLE VALUES
-- ------------------------------------------------------------
-- 4a. Quantity must be at least 1, discount cannot be more than 100%
SELECT COUNT(*) AS bad_quantity FROM order_items WHERE quantity <= 0;
SELECT COUNT(*) AS bad_discount FROM order_items WHERE discount_pct > 100 OR discount_pct < 0;

-- 4b. These are data entry errors, so we delete those rows
DELETE FROM order_items WHERE quantity <= 0;
DELETE FROM order_items WHERE discount_pct > 100 OR discount_pct < 0;

-- 4c. Cost price should be less than selling price. This must return 0 rows
SELECT * FROM products WHERE cost_price >= selling_price;

-- ------------------------------------------------------------
-- STEP 5 : ORPHAN ROWS (rows that point to something that does not exist)
-- ------------------------------------------------------------
-- 5a. Items whose order_id is not present in orders
SELECT COUNT(*) AS orphan_items
FROM order_items
WHERE order_id NOT IN (SELECT order_id FROM orders);

DELETE FROM order_items
WHERE order_id NOT IN (SELECT order_id FROM orders);

-- 5b. Orders whose customer is not present in customers (should be 0)
SELECT COUNT(*) AS orphan_orders
FROM orders
WHERE customer_id NOT IN (SELECT customer_id FROM customers);

-- 5c. Items whose product is not present in products (should be 0)
SELECT COUNT(*) AS orphan_products
FROM order_items
WHERE product_id NOT IN (SELECT product_id FROM products);

-- ------------------------------------------------------------
-- STEP 6 : DATE CHECK - nobody can order before they sign up (should be 0)
-- ------------------------------------------------------------
SELECT COUNT(*) AS orders_before_signup
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_date < c.signup_date;

-- ------------------------------------------------------------
-- STEP 7 : LOCK THE CLEAN DATA with unique keys
--          (from now on the database itself blocks new duplicates)
-- ------------------------------------------------------------
ALTER TABLE customers   ADD CONSTRAINT uq_customer_id   UNIQUE (customer_id);
ALTER TABLE products    ADD CONSTRAINT uq_product_id    UNIQUE (product_id);
ALTER TABLE orders      ADD CONSTRAINT uq_order_id      UNIQUE (order_id);
ALTER TABLE order_items ADD CONSTRAINT uq_order_item_id UNIQUE (order_item_id);

-- ------------------------------------------------------------
-- STEP 8 : Row counts AFTER cleaning
-- ------------------------------------------------------------
SELECT 'customers'   AS table_name, COUNT(*) AS rows_after FROM customers
UNION ALL SELECT 'products',    COUNT(*) FROM products
UNION ALL SELECT 'orders',      COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items;

-- ------------------------------------------------------------
-- STEP 9 : ONE CLEAN VIEW FOR ANALYSIS
-- We join all 4 tables once and calculate revenue, cost and profit.
-- Later queries just read from this view, so they stay short and easy.
--   revenue = quantity x unit_price x (1 - discount/100)
--   cost    = quantity x cost_price
--   profit  = revenue - cost
-- ------------------------------------------------------------
DROP VIEW IF EXISTS vw_sales;

CREATE VIEW vw_sales AS
SELECT
    oi.order_item_id,
    o.order_id,
    o.order_date,
    DATE_FORMAT(o.order_date, '%Y-%m') AS order_month,
    o.order_status,
    o.payment_method,
    o.delivery_days,
    c.customer_id,
    c.customer_name,
    c.gender,
    c.city,
    p.product_id,
    p.product_name,
    p.category,
    p.brand,
    oi.quantity,
    oi.unit_price,
    oi.discount_pct,
    ROUND(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0), 2)                           AS revenue,
    ROUND(oi.quantity * p.cost_price, 2)                                                            AS cost,
    ROUND(oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0) - oi.quantity * p.cost_price, 2) AS profit
FROM order_items oi
JOIN orders    o ON oi.order_id    = o.order_id
JOIN customers c ON o.customer_id  = c.customer_id
JOIN products  p ON oi.product_id  = p.product_id;

SELECT * FROM vw_sales;