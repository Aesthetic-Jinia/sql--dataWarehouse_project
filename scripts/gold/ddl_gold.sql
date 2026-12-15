
/*
===============================================================================
Script Name : ddl_gold.sql
Layer       : Gold
Database    : MySQL
Description : Creates business-ready dimension and fact views for the Gold
              Layer of the Medallion Data Warehouse Architecture.

Purpose:
    - Create Customer Dimension with a generated surrogate key.
    - Create Product Dimension with current product information.
    - Create Sales Fact by connecting customer and product dimensions.
    - Prepare structured data for reporting and business intelligence.

Architecture:
    Silver Layer --> Gold Layer --> Reporting & Analytics

===============================================================================
*/


/*
===============================================================================
SECTION 1: CUSTOMER DIMENSION
View Name : gold_dim_customers

Description:
    Creates a consolidated customer dimension by combining customer
    information from CRM and ERP source tables.

Source Tables:
    1. silver_crm_cust_info  - Customer master information.
    2. silver_erp_cust_az12  - Customer birthdate and gender.
    3. silver_erp_loc_a101   - Customer country information.

Key Logic:
    - Generate a surrogate customer key using ROW_NUMBER().
    - Combine CRM and ERP customer information using LEFT JOIN.
    - Prioritize CRM gender; use ERP gender as a fallback.
===============================================================================
*/

CREATE VIEW gold_dim_customers AS

SELECT
    -- Generate a unique surrogate key for each customer
    ROW_NUMBER() OVER(ORDER BY cst_id) AS customer_key,

    -- Customer identification details from CRM
    ci.cst_id AS customer_id,
    ci.cst_key AS customer_number,

    -- Customer personal information
    ci.cst_firstname AS first_name,
    ci.cst_lastname AS last_name,

    -- Customer location from ERP
    la.cntry AS country,

    -- Customer marital status
    ci.cst_marital_status AS marital_status,

    -- Prefer CRM gender; use ERP gender if CRM value is unavailable
    CASE
        WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr
        ELSE COALESCE(ca.gen, 'n/a')
    END AS gender,

    -- Additional customer demographic information from ERP
    ca.bdate AS birthdate,

    -- Customer creation date from CRM
    ci.cst_create_date AS create_date

FROM silver_crm_cust_info ci

-- Retrieve customer birthdate and gender from ERP
LEFT JOIN silver_erp_cust_az12 ca
    ON ci.cst_key = ca.cid

-- Retrieve customer country information from ERP
LEFT JOIN silver_erp_loc_a101 la
    ON ci.cst_key = la.cid;


/*
===============================================================================
SECTION 2: PRODUCT DIMENSION
View Name : gold_dim_products

Description:
    Creates a product dimension by combining CRM product information
    with ERP product category and maintenance information.

Source Tables:
    1. silver_crm_prd_info    - Product master and historical information.
    2. silver_erp_px_cat_g1v2 - Product category and maintenance details.

Key Logic:
    - Generate a surrogate product key using ROW_NUMBER().
    - Combine product information with ERP category details.
    - Include only currently active product versions.
    - Exclude historical product records using prd_end_dt IS NULL.
===============================================================================
*/

CREATE OR REPLACE VIEW gold_dim_products AS

SELECT
    -- Generate a surrogate key for each product version
    ROW_NUMBER() OVER (
        ORDER BY pn.prd_start_dt, pn.prd_key
    ) AS product_key,

    -- Product identification details
    pn.prd_id AS product_id,
    pn.prd_key AS product_number,

    -- Product descriptive information
    pn.prd_nm AS product_name,
    pn.cat_id AS category_id,

    -- Category information from ERP
    pc.cat AS category,
    pc.subcat AS subcategory,
    pc.maintenance,

    -- Product cost and classification
    pn.prd_cost AS cost,
    pn.prd_line AS product_line,

    -- Start date of the current product version
    pn.prd_start_dt AS start_date

FROM silver_crm_prd_info pn

-- Retrieve product category and maintenance details
LEFT JOIN silver_erp_px_cat_g1v2 pc
    ON pn.cat_id = pc.id

-- Filter out historical product versions and retain active records
WHERE pn.prd_end_dt IS NULL;


/*
===============================================================================
SECTION 3: SALES FACT
View Name : gold_fact_sales

Description:
    Creates the central sales fact view by combining sales transaction
    details with customer and product dimension information.

Source Tables:
    1. silver_crm_sales_details - Sales order transaction details.
    2. gold_dim_products        - Product dimension.
    3. gold_dim_customers       - Customer dimension.

Key Logic:
    - Retrieve sales transaction details from the Silver Layer.
    - Replace source product keys with product surrogate keys.
    - Replace source customer IDs with customer surrogate keys.
    - Use LEFT JOINs to preserve sales records even when dimension
      information is unavailable.
===============================================================================
*/

CREATE OR REPLACE VIEW gold_fact_sales AS

SELECT
    -- Sales order identification
    sd.sls_ord_num AS order_number,

    -- Surrogate keys from Gold dimensions
    pr.product_key,
    cu.customer_key,

    -- Sales transaction dates
    sd.sls_order_dt AS order_date,
    sd.sls_ship_dt AS shipping_date,
    sd.sls_due_dt AS due_date,

    -- Sales measures for analytical reporting
    sd.sls_sales AS sales_amount,
    sd.sls_quantity AS quantity,
    sd.sls_price AS price

FROM silver_crm_sales_details AS sd

-- Match sales product key with the product dimension
-- Retrieve the corresponding product surrogate key
LEFT JOIN gold_dim_products AS pr
    ON sd.sls_prd_key = pr.product_number

-- Match sales customer ID with the customer dimension
-- Retrieve the corresponding customer surrogate key
LEFT JOIN gold_dim_customers AS cu
    ON sd.sls_cust_id = cu.customer_id;


/*
===============================================================================
END OF GOLD LAYER
===============================================================================

Created Views:
    1. gold_dim_customers
    2. gold_dim_products
    3. gold_fact_sales

The Gold Layer provides business-ready data for:
    - Customer Analysis
    - Product Analysis
    - Sales Performance Analysis
    - Business Intelligence and Reporting

===============================================================================
*/
