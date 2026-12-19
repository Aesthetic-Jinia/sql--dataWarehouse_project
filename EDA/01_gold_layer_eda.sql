/* ============================================================================
   File:        EDA/01_gold_layer_eda.sql
   Database:    datawarehouse (MySQL)
   Tables:      gold_dim_customers, gold_dim_products, gold_fact_sales
   Purpose:     Exploratory Data Analysis on the star-schema gold layer.
   Index:       1.Catalog 2.Domains 3.Date/Age 4.KPIs 5.Breakdowns 6.Rankings
   ============================================================================ */

-- 1. Catalog: Explore tables and columns in the database
SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = 'datawarehouse';
SELECT * FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'datawarehouse';

-- 2. Domains: Distinct customer countries and product hierarchy
SELECT DISTINCT country FROM gold_dim_customers;
SELECT DISTINCT category, subcategory, product_name FROM gold_dim_products ORDER BY 1, 2, 3;

-- 3. Date/Age: Order date span and customer age bounds
SELECT
    MIN(order_date) AS first_order_date,
    MAX(order_date) AS last_order_date,
    TIMESTAMPDIFF(MONTH, MIN(order_date), MAX(order_date)) AS order_range_months
FROM gold_fact_sales;

SELECT
    MIN(birthdate) AS oldest_birthdate,
    TIMESTAMPDIFF(YEAR, MIN(birthdate), CURDATE()) AS oldest_age,
    MAX(birthdate) AS youngest_birthdate,
    TIMESTAMPDIFF(YEAR, MAX(birthdate), CURDATE()) AS youngest_age
FROM gold_dim_customers;

-- 4. KPIs: Core sales, volume, pricing, order, product, and customer totals
SELECT 'Total Sales' AS measure_name, SUM(sales_amount) AS measure_value FROM gold_fact_sales
UNION ALL
SELECT 'Total Quantity', SUM(quantity) FROM gold_fact_sales
UNION ALL
SELECT 'Average Price', AVG(price) FROM gold_fact_sales
UNION ALL
SELECT 'Total Nr. Orders', COUNT(DISTINCT order_number) FROM gold_fact_sales
UNION ALL
SELECT 'Total Nr. Products', COUNT(DISTINCT product_key) FROM gold_dim_products
UNION ALL
SELECT 'Total Nr. Customers', COUNT(DISTINCT customer_key) FROM gold_dim_customers;

-- 5. Breakdowns: Customers, products, costs, revenue, and units by dimension
SELECT country, COUNT(customer_key) AS total_customers FROM gold_dim_customers GROUP BY country ORDER BY total_customers DESC;
SELECT gender, COUNT(customer_key) AS total_customers FROM gold_dim_customers GROUP BY gender ORDER BY total_customers DESC;
SELECT category, COUNT(product_key) AS total_products FROM gold_dim_products GROUP BY category ORDER BY total_products DESC;
SELECT category, AVG(cost) AS avg_costs FROM gold_dim_products GROUP BY category ORDER BY avg_costs DESC;

SELECT p.category, SUM(f.sales_amount) AS total_revenue
FROM gold_fact_sales f
LEFT JOIN gold_dim_products p ON p.product_key = f.product_key
GROUP BY p.category
ORDER BY total_revenue DESC;

SELECT c.customer_key, c.first_name, c.last_name, SUM(f.sales_amount) AS total_revenue
FROM gold_fact_sales f
LEFT JOIN gold_dim_customers c ON c.customer_key = f.customer_key
GROUP BY c.customer_key, c.first_name, c.last_name
ORDER BY total_revenue DESC;

SELECT c.country, SUM(f.quantity) AS total_sold_items
FROM gold_fact_sales f
LEFT JOIN gold_dim_customers c ON c.customer_key = f.customer_key
GROUP BY c.country
ORDER BY total_sold_items DESC;

-- 6. Rankings: Top/bottom products and top/lowest-order customers
SELECT p.product_name, SUM(f.sales_amount) AS total_revenue
FROM gold_fact_sales f
LEFT JOIN gold_dim_products p ON p.product_key = f.product_key
GROUP BY p.product_name
ORDER BY total_revenue DESC
LIMIT 5;

SELECT *
FROM (
    SELECT
        p.product_name,
        SUM(f.sales_amount) AS total_revenue,
        ROW_NUMBER() OVER (ORDER BY SUM(f.sales_amount) DESC) AS rank_products
    FROM gold_fact_sales f
    LEFT JOIN gold_dim_products p ON p.product_key = f.product_key
    GROUP BY p.product_name
) AS t
WHERE rank_products <= 5;

SELECT p.product_name, COALESCE(SUM(f.sales_amount), 0) AS total_revenue
FROM gold_dim_products p
LEFT JOIN gold_fact_sales f ON p.product_key = f.product_key
GROUP BY p.product_name
ORDER BY total_revenue ASC
LIMIT 5;

SELECT c.customer_key, c.first_name, c.last_name, SUM(f.sales_amount) AS total_revenue
FROM gold_fact_sales f
LEFT JOIN gold_dim_customers c ON c.customer_key = f.customer_key
GROUP BY c.customer_key, c.first_name, c.last_name
ORDER BY total_revenue DESC
LIMIT 10;

SELECT c.customer_key, c.first_name, c.last_name, COUNT(DISTINCT f.order_number) AS total_orders
FROM gold_fact_sales f
LEFT JOIN gold_dim_customers c ON c.customer_key = f.customer_key
GROUP BY c.customer_key, c.first_name, c.last_name
ORDER BY total_orders ASC
LIMIT 3;
