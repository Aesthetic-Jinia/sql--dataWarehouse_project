/*
===============================================================================
Script Name   : ddl_silver.sql
Layer         : Silver (Medallion Data Warehouse Architecture)
Database      : MySQL
Description   : Defines the DDL structure for all Silver-layer CRM and ERP
                tables. Each table includes cleansed/standardized target columns
                plus a `dwh_create_date` audit column populated automatically
                with the warehouse load timestamp.

Notes         :
  - Commented `DROP TABLE` statements are kept handy for manual resets during
    development; uncomment only when intentionally recreating a table.
  - Designed to be populated by `CALL load_silver();`.
===============================================================================
*/

-- ============================================================================
-- SECTION 1: CRM SILVER TABLES
-- Customer master, product catalog/history, and sales order line details.
-- ============================================================================

-- Customer master table (deduplicated by customer ID in the Silver load)
CREATE TABLE silver_crm_cust_info (
    cst_id              INT,                                      -- Unique customer identifier
    cst_key             VARCHAR(50),                              -- Business/source customer key
    cst_firstname       VARCHAR(50),                              -- Trimmed customer first name
    cst_lastname        VARCHAR(50),                              -- Trimmed customer last name
    cst_marital_status  VARCHAR(50),                              -- Standardized marital status ('Married', 'Single', 'N/A')
    cst_gndr            VARCHAR(50),                              -- Standardized gender ('Male', 'Female', 'N/A')
    cst_create_date     DATETIME,                                 -- Customer creation date/timestamp from CRM
    dwh_create_date     DATETIME DEFAULT CURRENT_TIMESTAMP        -- Warehouse ingestion timestamp
);

-- Product master / SCD-style validity table with derived start and end dates
-- DROP TABLE silver_crm_prd_info;
CREATE TABLE silver_crm_prd_info (
    prd_id              INT,                                      -- Primary product identifier
    cat_id              VARCHAR(50),                              -- Extracted category key (underscores instead of hyphens)
    prd_key             VARCHAR(50),                              -- Cleaned product key used for joins/partitioning
    prd_nm              VARCHAR(50),                              -- Product name
    prd_cost            INT,                                      -- Product standard cost (defaults to 0 when missing)
    prd_line            VARCHAR(50),                              -- Mapped product line label ('Mountain', 'Road', etc.)
    prd_start_dt        DATE,                                     -- Start date when this product version took effect
    prd_end_dt          DATE,                                     -- End date (day before next start date; NULL if active)
    dwh_create_date     DATETIME DEFAULT CURRENT_TIMESTAMP        -- Warehouse ingestion timestamp
);

-- Sales order line-item table with normalized dates and reconciled amounts
-- DROP TABLE silver_crm_sales_details;
CREATE TABLE silver_crm_sales_details (
    sls_ord_num         VARCHAR(50),                              -- Sales order number
    sls_prd_key         VARCHAR(50),                              -- Referenced product key
    sls_cust_id         INT,                                      -- Referenced customer ID
    sls_order_dt        DATE,                                     -- Order date (parsed from YYYYMMDD; NULL if invalid/0)
    sls_ship_dt         DATE,                                     -- Ship date (parsed from YYYYMMDD; NULL if invalid/0)
    sls_due_dt          DATE,                                     -- Due date (parsed from YYYYMMDD; NULL if invalid/0)
    sls_sales           INT,                                      -- Total line sales amount (reconciled if inconsistent)
    sls_quantity        INT,                                      -- Quantity ordered
    sls_price           INT,                                      -- Unit price (derived if missing or <= 0)
    dwh_create_date     DATETIME DEFAULT CURRENT_TIMESTAMP        -- Warehouse ingestion timestamp
);

-- ============================================================================
-- SECTION 2: ERP SILVER TABLES
-- Customer location, supplemental customer attributes, and product categories.
-- ============================================================================

-- ERP customer location table with normalized customer IDs and country names
CREATE TABLE silver_erp_loc_a101 (
    cid                 VARCHAR(50),                              -- Customer ID with hyphens removed for cross-system matching
    cntry               VARCHAR(50),                              -- Standardized country name ('Germany', 'United States', 'n/a')
    dwh_create_date     DATETIME DEFAULT CURRENT_TIMESTAMP        -- Warehouse ingestion timestamp
);

-- ERP supplemental customer table (birth date and gender)
CREATE TABLE silver_erp_cust_az12 (
    cid                 VARCHAR(50),                              -- Customer ID (leading 'NAS' prefix stripped during load)
    bdate               DATE,                                     -- Customer birth date (future dates set to NULL)
    gen                 VARCHAR(50),                              -- Standardized gender ('Female', 'Male', 'n/a')
    dwh_create_date     DATETIME DEFAULT CURRENT_TIMESTAMP        -- Warehouse ingestion timestamp
);

-- ERP product category and maintenance lookup table
-- DROP TABLE silver_erp_px_cat_g1v2;
CREATE TABLE silver_erp_px_cat_g1v2 (
    id                  VARCHAR(50),                              -- Category/product group identifier (matches silver_crm_prd_info.cat_id)
    cat                 VARCHAR(50),                              -- Top-level product category
    subcat              VARCHAR(50),                              -- Product subcategory
    maintenance         VARCHAR(50),                              -- Maintenance requirement indicator
    dwh_create_date     DATETIME DEFAULT CURRENT_TIMESTAMP        -- Warehouse ingestion timestamp
);
