# QuickKart E-Commerce Sales Analysis (MySQL)

**Role target:** Data Analyst | **Tool:** MySQL (Workbench) | **Period analysed:** Jan - Dec 2025

> **About the data:** QuickKart is a fictional Indian online marketplace. The four CSV files are
> synthetic data created for this project, with realistic data quality problems added on purpose
> (duplicates, inconsistent spellings, missing values, impossible values and orphan records).
> The goal is to show a complete analysis workflow, from raw data to management recommendations.
> The same steps apply to real company data.

---

## 1. Business situation

QuickKart sells Electronics, Fashion, Home & Kitchen, Beauty, Sports and Books across 15 Indian
cities. The management team asked the analyst:

1. How is the business doing (revenue, profit, orders, customers)?
2. Where are we making money and where are we losing it?
3. Which customers, products, cities and payment methods need attention?
4. What should we change to earn more profit next year?

## 2. Project flow

| Step | File | What happens |
|------|------|--------------|
| 1 | `01_create_database.sql` | Create database `quickkart_db` and 4 tables |
| 2 | `02_import_data.sql` | Import the 4 CSV files into the tables |
| 3 | `03_data_cleaning.sql` | Find and fix data problems, then build one analysis view |
| 4 | `04_kpis.sql` | 10 KPIs for managers |
| 5 | `05_business_problems.sql` | 14 business problems with easy queries |
| 6 | `README.md` | Insights and recommendations (this file) |

## 3. Data (4 CSV files in the `data/` folder)

```
customers (1) ----< orders (1) ----< order_items >---- (1) products
 customer_id          order_id          order_item_id       product_id
                      customer_id       order_id
                                        product_id
```

| File | Raw rows | What it holds |
|------|---------:|---------------|
| `customers.csv` | 2,020 | customer_id, name, gender, email, city, state, signup_date |
| `products.csv` | 60 | product_id, name, category, brand, cost_price, selling_price |
| `orders.csv` | 4,215 | order_id, customer_id, order_date, order_status, payment_method, delivery_days |
| `order_items.csv` | 7,023 | order_item_id, order_id, product_id, quantity, unit_price, discount_pct |

**Formulas used**
- Revenue = quantity x unit_price x (1 - discount / 100) (only `Delivered` orders count)
- Cost = quantity x cost_price
- Profit = revenue - cost

## 4. How to run

1. Open MySQL Workbench and run `01_create_database.sql`.
2. Import the CSVs (wizard or `LOAD DATA`, both explained inside `02_import_data.sql`).
3. Run `03_data_cleaning.sql`, then `04_kpis.sql`, then `05_business_problems.sql`.
4. Run the queries **one at a time** (select the query, press Ctrl+Enter) and take a screenshot of each result for your portfolio.

Needs MySQL 8.0 or newer (window functions and CTEs).

## 5. Data cleaning log

| # | Problem found | Count | Fix |
|---|---------------|------:|-----|
| 1 | Duplicate rows | 20 customers, 15 orders, 20 order items | `ROW_NUMBER()` to find them, self-join `DELETE` to remove |
| 2 | City spelled many ways (mumbai, MUMBAI, `Mumbai `, Bangalore) | 59 labels | `TRIM`, `UPPER/LOWER`, mapped to **15** cities |
| 3 | Gender written as M, F, male, female... | 6 labels | `CASE WHEN` to **Male / Female** |
| 4 | Payment method spelled many ways (upi, Cash On Delivery, cod...) | 13 labels | `CASE WHEN` to **5** methods |
| 5 | Order status and category had capital/small letter mix | 14 labels each | Standardised to **4** statuses and **6** categories |
| 6 | Blank emails stored as empty text | 118 customers | Converted to `NULL` |
| 7 | Delivery days = 0 (cancelled / in transit) or -1 (wrong entry) | about 440 rows | Set to `NULL` so averages stay correct |
| 8 | Quantity 0 or negative | 10 rows | Deleted |
| 9 | Discount of 150% (impossible) | 6 rows | Deleted |
| 10 | Order items with no matching order (orphans) | 6 rows | Deleted |
| 11 | Sanity checks: orders before signup, cost above price | 0 found | Verified |

Row counts after cleaning: customers 2,000 | products 60 | orders 4,200 | order items 6,981.

## 6. KPIs

| KPI | Value |
|-----|-------|
| Total revenue (delivered orders) | **Rs 1.06 crore** (Rs 10,599,176) |
| Total profit | **Rs 34.2 lakh** (Rs 3,416,399) |
| Profit margin | **32.2%** |
| Total orders / delivered orders | 4,200 / 3,399 |
| Average order value | **Rs 3,121** |
| Units sold | 6,933 (about 2 per order) |
| Registered customers / customers who bought | 2,000 / 1,081 (**54%**) |
| Cancellation rate / return rate | 8.4% / 8.9% |
| Average delivery time | 3.35 days |
| Repeat customer rate | **63.6%** |
| Revenue per buying customer | Rs 9,814 |
| Revenue lost to cancelled + returned orders | **Rs 25.9 lakh** (Rs 11.2 lakh cancelled + Rs 14.7 lakh returned) = about 24% of delivered revenue |

## 7. Business problems and insights

**Problem 1 and 2 - Monthly trend and growth**
- October and November together brought **Rs 25.3 lakh, 24% of the whole year's revenue**, with about 460 orders a month against about 245 in a normal month.
- But profit did not grow with revenue. Margin fell to **25.7% in Oct-Nov** against **about 34%** in other months, so the festive sale was paid for with discounts.
- December revenue dropped 52% from November (post-festive slump, and orders after 24 Dec were still in transit).

**Problem 3 - Category performance**
- **Fashion** is the star: 32% of revenue, 46% margin, and **46% of total profit**.
- **Electronics** gives 23% of revenue but only **12% of profit** (16% margin).
- **Beauty** has the best margin (50%) but only 5% of revenue, so it is under-sold.

**Problem 4 and 14 - Top products**
- **Silk Saree** alone brings Rs 15.9 lakh = **15% of company revenue**. This is a dependency risk.
- Best product in each category: Silk Saree (Fashion), Air Fryer (Home & Kitchen), Bluetooth Speaker (Electronics), Fitness Tracker Band (Sports), UPSC Prep Guide (Books), Perfume 100ml (Beauty).

**Problem 5 - Dead stock**
- **6 of 60 products (10%) never sold a single unit**: Mechanical Keyboard, LED Monitor 24 inch, LED Desk Lamp, Electric Kettle, Skipping Rope, SQL Made Simple.

**Problem 6 - Cities**
- Delhi, Bengaluru and Mumbai give **45% of revenue**. Delhi leads with Rs 18.2 lakh.
- Average order value is lowest in Indore (Rs 2,703) and highest in Bhopal (Rs 3,483).

**Problem 7 - Customer concentration**
- The top 10% of buyers (108 customers) bring **39% of revenue**; the top 30% bring **71%**.
- The bottom 50% of buyers bring only 13%.

**Problem 8 - Repeat vs one-time**
- **36% of buyers purchased once and never returned**; only 29% are loyal (4+ orders).

**Problem 9 - Customers who never ordered**
- **835 customers (41.8% of the registered base) never placed an order.** 334 of them signed up in 2025.

**Problem 10 - Payment methods**
- UPI is the most used (41%). **COD has an 18.1% cancellation rate, three times UPI (6.1%)**, and COD is 16% of orders but about 36% of all cancellations.

**Problem 11 - Returns**
- **Fashion return rate is 17.9%**, more than double Books, Beauty, Sports and Home (6-8%). Fashion causes **52% of all returned revenue** (Rs 7.7 lakh).

**Problem 12 - Discounts**
- Margin falls step by step as discount grows: 38% (no discount), 33% (1-10%), 26% (11-20%), 18% (21-30%), and **0.4% above 30%**.
- Items sold above 30% off earned almost no profit (Rs 513 on Rs 1.33 lakh revenue).
- **143 items were sold at a loss**, 45 of them in Electronics.

**Problem 13 - Delivery speed**
- Only tier-2 cities are slower than the 3.35-day average (Chandigarh 5.7, Nagpur 5.4, Lucknow 5.4, Surat, Indore 5.2 days).
- These same cities also have higher cancellations (Ahmedabad 15.3%, Surat 10.8%, Indore 10.7%) against about 8% company-wide. Slow delivery and cancellation go together.

## 8. Recommendations for management

1. **Cap festive discounts at 20%** (never above 30% on Electronics and others). Deeper discounts add orders but remove nearly all profit.
2. **Push Fashion and Beauty** in marketing, since they carry the highest margins. Treat Electronics as a traffic driver, not a profit driver.
3. **Reduce Fashion returns** with size guides, better product photos and a return-reason survey (17.9% against 6-8% elsewhere).
4. **Cut COD cancellations** by offering a small prepaid discount for UPI and by confirming COD orders by call or message before dispatch.
5. **Win back the 835 never-ordered customers** with a first-order coupon, starting with the 334 who signed up this year.
6. **Turn one-time buyers into repeat buyers** (36% never return) using a follow-up offer within 30 days of the first order.
7. **Protect the top 10% customers** (39% of revenue) with early access to sales and loyalty points.
8. **Fix tier-2 city delivery** (Chandigarh, Nagpur, Lucknow, Surat, Indore, Ahmedabad) by adding a local warehouse or a better courier partner.
9. **Review the 6 products that never sold**: discount, bundle or delist them to free working capital.
10. **Reduce dependence on Silk Saree** (15% of revenue) by promoting the other top Fashion products.

## 9. SQL skills shown

| Skill | Where used |
|-------|------------|
| `CREATE DATABASE / TABLE`, `LOAD DATA`, `ALTER`, indexes, `UNIQUE` | Files 01, 02, 03 |
| `UPDATE`, `DELETE`, `TRIM`, `UPPER`, `LOWER`, `CONCAT`, `CASE WHEN` | Data cleaning |
| `INNER JOIN`, `LEFT JOIN`, self-join | Cleaning, Problem 5, view |
| `WHERE`, `GROUP BY`, `HAVING`, `ORDER BY`, `LIMIT` | Almost every problem |
| `SUM`, `AVG`, `COUNT`, `COUNT(DISTINCT)`, `MIN/MAX` | KPIs and problems |
| Subqueries (`IN`, `NOT IN`, in `SELECT`, in `HAVING`) | Problems 3, 7, 9, 10, 13 |
| CTEs (`WITH`) | Problems 2, 7, 8, 14, KPI 8 |
| Window functions: `ROW_NUMBER`, `LAG`, `NTILE`, `RANK` | Cleaning, Problems 2, 7, 14 |
| Views | `vw_sales` |
