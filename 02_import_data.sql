-- ============================================================
-- FILE    : 02_import_data.sql
-- PURPOSE : Load the 4 CSV files into the tables created in file 01
-- ============================================================
USE quickkart_db;

-- ------------------------------------------------------------
-- OPTION A (easiest for beginners): MySQL Workbench Import Wizard
--   1. In the left panel: Schemas > quickkart_db > Tables
--   2. Right-click a table (e.g. customers) > "Table Data Import Wizard"
--   3. Choose the matching CSV from the data folder > Next
--   4. Select "Use existing table" > Next, make sure columns are matched
--      by name (row_id stays unmapped, it is auto-filled) > Next > Finish
--   5. Repeat for products, orders and order_items
-- ------------------------------------------------------------

-- ------------------------------------------------------------
-- OPTION B: LOAD DATA command (faster)
--   Step 1. Allow local files (run once, needs admin rights)
--   Step 2. In Workbench: Edit Connection > Advanced > Others, add:
--           OPT_LOCAL_INFILE=1   then reconnect
--   Step 3. Change the paths below to where YOUR data folder is.
--           Use forward slashes (/) even on Windows.
--   NOTE: the CSV files use Windows line endings, so we use '\r\n'.
--         If rows look wrong on Mac/Linux, change '\r\n' to '\n'.
-- ------------------------------------------------------------
SET GLOBAL local_infile = 1;

LOAD DATA LOCAL INFILE 'C:/quickkart_sql_project/data/customers.csv'
INTO TABLE customers
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(customer_id, customer_name, gender, email, city, state, signup_date);

LOAD DATA LOCAL INFILE 'C:/quickkart_sql_project/data/products.csv'
INTO TABLE products
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(product_id, product_name, category, brand, cost_price, selling_price);

LOAD DATA LOCAL INFILE 'C:/quickkart_sql_project/data/orders.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(order_id, customer_id, order_date, order_status, payment_method, delivery_days);

LOAD DATA LOCAL INFILE 'C:/quickkart_sql_project/data/order_items.csv'
INTO TABLE order_items
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(order_item_id, order_id, product_id, quantity, unit_price, discount_pct);

-- ------------------------------------------------------------
-- CHECK THE IMPORT: row counts should be
--   customers 2020 | products 60 | orders 4215 | order_items 7023
-- (these are higher than the real counts because the raw files contain duplicates)
-- ------------------------------------------------------------
SELECT 'customers'   AS table_name, COUNT(*) AS total_rows FROM customers
UNION ALL
SELECT 'products',    COUNT(*) FROM products
UNION ALL
SELECT 'orders',      COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items;

-- Quick look at the data
SELECT * FROM customers   LIMIT 5;
SELECT * FROM products    LIMIT 5;
SELECT * FROM orders      LIMIT 5;
SELECT * FROM order_items LIMIT 5;