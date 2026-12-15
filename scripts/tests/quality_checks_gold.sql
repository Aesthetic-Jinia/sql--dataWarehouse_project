
/*
===============================================================================
Script Name : quality_checks_gold.sql
Layer       : Gold
Database    : MySQL
Description : Performs data quality checks on all Gold Layer views.

Purpose:
    - Validate NULL values in important columns.
    - Identify duplicate records and business keys.
    - Validate surrogate key uniqueness.
    - Check referential integrity between fact and dimension views.
    - Identify missing customer and product information.
    - Validate sales amounts and quantities.
    - Verify date consistency.

Gold Layer Objects:
    1. gold_dim_customers
    2. gold_dim_products
    3. gold_fact_sales

Note:
    All queries are read-only and do not modify the Gold Layer data.

===============================================================================
*/


/*
===============================================================================
SECTION 1: CUSTOMER DIMENSION QUALITY CHECKS
View Name : gold_dim_customers

Checks:
    1. NULL values in important columns.
    2. Duplicate customer IDs.
    3. Duplicate customer numbers.
    4. Duplicate surrogate customer keys.
    5. Invalid gender values.
===============================================================================
*/


-- ============================================================================
-- CHECK 1: Identify NULL values in important customer columns
-- Expected Result: Zero NULL values in required columns.
-- ============================================================================

SELECT
    COUNT(*) AS total_customers,

    SUM(CASE WHEN customer_key IS NULL THEN 1 ELSE 0 END)
        AS null_customer_keys,

    SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END)
        AS null_customer_ids,

    SUM(CASE WHEN customer_number IS NULL THEN 1 ELSE 0 END)
        AS null_customer_numbers,

    SUM(CASE WHEN first_name IS NULL THEN 1 ELSE 0 END)
        AS null_first_names,

    SUM(CASE WHEN last_name IS NULL THEN 1 ELSE 0 END)
        AS null_last_names

FROM gold_dim_customers;


-- ============================================================================
-- CHECK 2: Identify duplicate customer IDs
-- Expected Result: No duplicate customer IDs.
-- ============================================================================

SELECT
    customer_id,
    COUNT(*) AS duplicate_count

FROM gold_dim_customers

GROUP BY customer_id

HAVING COUNT(*) > 1;


-- ============================================================================
-- CHECK 3: Identify duplicate customer numbers
-- Expected Result: No duplicate customer numbers.
-- ============================================================================

SELECT
    customer_number,
    COUNT(*) AS duplicate_count

FROM gold_dim_customers

GROUP BY customer_number

HAVING COUNT(*) > 1;


-- ============================================================================
-- CHECK 4: Validate uniqueness of surrogate customer keys
-- Expected Result: No duplicate customer keys.
-- ============================================================================

SELECT
    customer_key,
    COUNT(*) AS duplicate_count

FROM gold_dim_customers

GROUP BY customer_key

HAVING COUNT(*) > 1;


-- ============================================================================
-- CHECK 5: Identify invalid gender values
-- Expected Result: Only Male, Female, or n/a.
-- ============================================================================

SELECT *
FROM gold_dim_customers

WHERE gender IS NULL
   OR LOWER(TRIM(gender)) NOT IN ('male', 'female', 'n/a');


/*
===============================================================================
SECTION 2: PRODUCT DIMENSION QUALITY CHECKS
View Name : gold_dim_products

Checks:
    1. NULL values in important columns.
    2. Duplicate product IDs.
    3. Duplicate product numbers.
    4. Duplicate surrogate product keys.
    5. Invalid product costs.
    6. Missing product category information.
===============================================================================
*/


-- ============================================================================
-- CHECK 6: Identify NULL values in important product columns
-- Expected Result: Zero NULL values in required columns.
-- ============================================================================

SELECT
    COUNT(*) AS total_products,

    SUM(CASE WHEN product_key IS NULL THEN 1 ELSE 0 END)
        AS null_product_keys,

    SUM(CASE WHEN product_id IS NULL THEN 1 ELSE 0 END)
        AS null_product_ids,

    SUM(CASE WHEN product_number IS NULL THEN 1 ELSE 0 END)
        AS null_product_numbers,

    SUM(CASE WHEN product_name IS NULL THEN 1 ELSE 0 END)
        AS null_product_names,

    SUM(CASE WHEN start_date IS NULL THEN 1 ELSE 0 END)
        AS null_start_dates

FROM gold_dim_products;


-- ============================================================================
-- CHECK 7: Identify duplicate product IDs
-- Expected Result: No duplicate product IDs.
-- ============================================================================

SELECT
    product_id,
    COUNT(*) AS duplicate_count

FROM gold_dim_products

GROUP BY product_id

HAVING COUNT(*) > 1;


-- ============================================================================
-- CHECK 8: Identify duplicate product numbers
-- Expected Result: No duplicate active product numbers.
-- ============================================================================

SELECT
    product_number,
    COUNT(*) AS duplicate_count

FROM gold_dim_products

GROUP BY product_number

HAVING COUNT(*) > 1;


-- ============================================================================
-- CHECK 9: Validate uniqueness of surrogate product keys
-- Expected Result: No duplicate product keys.
-- ============================================================================

SELECT
    product_key,
    COUNT(*) AS duplicate_count

FROM gold_dim_products

GROUP BY product_key

HAVING COUNT(*) > 1;


-- ============================================================================
-- CHECK 10: Identify invalid product costs
-- Expected Result: No negative product costs.
-- ============================================================================

SELECT *
FROM gold_dim_products

WHERE cost < 0;


-- ============================================================================
-- CHECK 11: Identify missing product category information
-- Expected Result: Investigate products with missing categories.
-- ============================================================================

SELECT *
FROM gold_dim_products

WHERE category_id IS NULL
   OR category IS NULL;


/*
===============================================================================
SECTION 3: SALES FACT QUALITY CHECKS
View Name : gold_fact_sales

Checks:
    1. NULL values in important sales columns.
    2. Duplicate sales records.
    3. Missing customer dimension keys.
    4. Missing product dimension keys.
    5. Invalid sales amounts.
    6. Invalid sales quantities.
    7. Invalid product prices.
    8. Sales amount consistency.
    9. Sales date consistency.
===============================================================================
*/


-- ============================================================================
-- CHECK 12: Identify NULL values in important sales columns
-- Expected Result: Investigate NULL values in required columns.
-- ============================================================================

SELECT
    COUNT(*) AS total_sales_records,

    SUM(CASE WHEN order_number IS NULL THEN 1 ELSE 0 END)
        AS null_order_numbers,

    SUM(CASE WHEN product_key IS NULL THEN 1 ELSE 0 END)
        AS null_product_keys,

    SUM(CASE WHEN customer_key IS NULL THEN 1 ELSE 0 END)
        AS null_customer_keys,

    SUM(CASE WHEN order_date IS NULL THEN 1 ELSE 0 END)
        AS null_order_dates,

    SUM(CASE WHEN sales_amount IS NULL THEN 1 ELSE 0 END)
        AS null_sales_amounts,

    SUM(CASE WHEN quantity IS NULL THEN 1 ELSE 0 END)
        AS null_quantities,

    SUM(CASE WHEN price IS NULL THEN 1 ELSE 0 END)
        AS null_prices

FROM gold_fact_sales;


-- ============================================================================
-- CHECK 13: Identify duplicate sales order records
-- Note: Multiple rows per order number are valid because an order can
--       contain multiple products. This checks duplicate order-product pairs.
-- Expected Result: No duplicate order-product combinations.
-- ============================================================================

SELECT
    order_number,
    product_key,
    COUNT(*) AS duplicate_count

FROM gold_fact_sales

GROUP BY
    order_number,
    product_key

HAVING COUNT(*) > 1;


-- ============================================================================
-- CHECK 14: Identify sales records with missing customer dimension keys
-- Expected Result: No unmatched customer records.
-- ============================================================================

SELECT *
FROM gold_fact_sales

WHERE customer_key IS NULL;


-- ============================================================================
-- CHECK 15: Identify sales records with missing product dimension keys
-- Expected Result: No unmatched product records.
-- ============================================================================

SELECT *
FROM gold_fact_sales

WHERE product_key IS NULL;


-- ============================================================================
-- CHECK 16: Identify invalid sales amounts
-- Expected Result: No negative sales amounts.
-- ============================================================================

SELECT *
FROM gold_fact_sales

WHERE sales_amount < 0;


-- ============================================================================
-- CHECK 17: Identify invalid sales quantities
-- Expected Result: No zero or negative quantities.
-- ============================================================================

SELECT *
FROM gold_fact_sales

WHERE quantity <= 0;


-- ============================================================================
-- CHECK 18: Identify invalid product prices
-- Expected Result: No zero or negative prices.
-- ============================================================================

SELECT *
FROM gold_fact_sales

WHERE price <= 0;


-- ============================================================================
-- CHECK 19: Validate sales amount consistency
-- Business Rule: Sales Amount = Quantity * Price
-- Expected Result: No mismatched records.
-- Note: Investigate differences rather than automatically treating them
--       as errors if the business definition allows discounts or adjustments.
-- ============================================================================

SELECT
    order_number,
    product_key,
    sales_amount,
    quantity,
    price,
    (quantity * price) AS calculated_sales

FROM gold_fact_sales

WHERE sales_amount <> (quantity * price);


-- ============================================================================
-- CHECK 20: Validate sales date consistency
-- Business Rule:
--     Order Date should not be later than Shipping Date or Due Date.
-- Expected Result: No invalid date sequences.
-- ============================================================================

SELECT *
FROM gold_fact_sales

WHERE (shipping_date IS NOT NULL
       AND order_date > shipping_date)

   OR (due_date IS NOT NULL
       AND order_date > due_date);


/*
===============================================================================
SECTION 4: GOLD LAYER SUMMARY
Description:
    Provides an overview of the total records available in each Gold view.

Purpose:
    - Verify that all Gold views contain data.
    - Compare the record counts of dimension and fact views.
===============================================================================
*/

SELECT
    'gold_dim_customers' AS table_name,
    COUNT(*) AS total_records
FROM gold_dim_customers

UNION ALL

SELECT
    'gold_dim_products',
    COUNT(*)
FROM gold_dim_products

UNION ALL

SELECT
    'gold_fact_sales',
    COUNT(*)
FROM gold_fact_sales;


/*
===============================================================================
END OF GOLD LAYER DATA QUALITY CHECKS

Total Checks: 20

Customer Dimension : Checks 1 - 5
Product Dimension  : Checks 6 - 11
Sales Fact         : Checks 12 - 20
Summary            : Record counts of all Gold views

All checks are read-only SELECT queries.

===============================================================================
*/
