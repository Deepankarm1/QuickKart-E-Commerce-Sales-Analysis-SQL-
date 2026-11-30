-- ============================================================
-- PROJECT   : QuickKart E-Commerce Sales Analysis (MySQL)
-- FILE      : 01_create_database.sql
-- PURPOSE   : Create the database and the 4 raw tables
-- ============================================================

-- Step 1: create the database and select it
CREATE DATABASE IF NOT EXISTS quickkart_db;
USE quickkart_db;

-- Step 2: drop old tables if you are re-running the project
-- (order_items first, because it depends on the other tables)
DROP VIEW  IF EXISTS vw_sales;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

-- Step 3: create the tables
-- NOTE: row_id is an auto number added by us. We keep the raw tables free of
-- constraints so the messy data can load, and row_id helps us remove duplicates later.

CREATE TABLE customers (
    row_id        INT AUTO_INCREMENT PRIMARY KEY,
    customer_id   INT,
    customer_name VARCHAR(100),
    gender        VARCHAR(10),
    email         VARCHAR(100),
    city          VARCHAR(50),
    state         VARCHAR(50),
    signup_date   DATE
);

CREATE TABLE products (
    row_id        INT AUTO_INCREMENT PRIMARY KEY,
    product_id    INT,
    product_name  VARCHAR(100),
    category      VARCHAR(50),
    brand         VARCHAR(50),
    cost_price    DECIMAL(10,2),
    selling_price DECIMAL(10,2)
);

CREATE TABLE orders (
    row_id         INT AUTO_INCREMENT PRIMARY KEY,
    order_id       INT,
    customer_id    INT,
    order_date     DATE,
    order_status   VARCHAR(20),
    payment_method VARCHAR(30),
    delivery_days  INT
);

CREATE TABLE order_items (
    row_id        INT AUTO_INCREMENT PRIMARY KEY,
    order_item_id INT,
    order_id      INT,
    product_id    INT,
    quantity      INT,
    unit_price    DECIMAL(10,2),
    discount_pct  INT
);

-- Step 4: check that the 4 tables exist
SHOW TABLES;

