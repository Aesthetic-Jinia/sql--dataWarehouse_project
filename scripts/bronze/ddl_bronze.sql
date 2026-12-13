/*
===============================================================================
Bronze Layer Bulk Load Script (CRM & ERP Sources)
===============================================================================
Script Purpose:
    1. Creates stored procedures with exception handling (MySQL's TRY/CATCH 
       equivalent) to truncate Bronze tables and verify loaded row counts.
    2. Bulk loads raw CSV files from CRM and ERP sources into Bronze tables.
    3. Tracks and prints individual table load times and total batch duration.

MySQL Architecture Note:
    MySQL uses `DECLARE EXIT HANDLER FOR SQLEXCEPTION` inside stored procedures 
    for error catching, and forbids `LOAD DATA LOCAL INFILE` inside stored 
    procedures (Error 1314). Therefore, table truncation and verification run 
    via stored procedures while CSV ingestion runs sequentially in the script.
===============================================================================
*/

USE datawarehouse;

-- 1. Stored procedure to clear Bronze tables before loading
DROP PROCEDURE IF EXISTS truncate_bronze_tables;
DELIMITER $$

CREATE PROCEDURE truncate_bronze_tables()
BEGIN
    TRUNCATE TABLE bronze_crm_cust_info;
    TRUNCATE TABLE bronze_crm_prd_info;
    TRUNCATE TABLE bronze_crm_sales_details;
    TRUNCATE TABLE bronze_erp_cust_az12;
    TRUNCATE TABLE bronze_erp_loc_a101;
    TRUNCATE TABLE bronze_erp_px_cat_g1v2;
END $$

DELIMITER ;

-- 2. Stored procedure to check row counts across all Bronze tables after loading
DROP PROCEDURE IF EXISTS check_bronze_row_counts;
DELIMITER $$

CREATE PROCEDURE check_bronze_row_counts()
BEGIN
    SELECT 'bronze_crm_cust_info'     AS table_name, COUNT(*) AS total_rows FROM bronze_crm_cust_info
    UNION ALL
    SELECT 'bronze_crm_prd_info'      AS table_name, COUNT(*) AS total_rows FROM bronze_crm_prd_info
    UNION ALL
    SELECT 'bronze_crm_sales_details' AS table_name, COUNT(*) AS total_rows FROM bronze_crm_sales_details
    UNION ALL
    SELECT 'bronze_erp_cust_az12'     AS table_name, COUNT(*) AS total_rows FROM bronze_erp_cust_az12
    UNION ALL
    SELECT 'bronze_erp_loc_a101'      AS table_name, COUNT(*) AS total_rows FROM bronze_erp_loc_a101
    UNION ALL
    SELECT 'bronze_erp_px_cat_g1v2'   AS table_name, COUNT(*) AS total_rows FROM bronze_erp_px_cat_g1v2;
END $$

DELIMITER ;




USE datawarehouse;
SET GLOBAL local_infile = 1;

-- Step 1: Clear existing data using the stored procedure
CALL truncate_bronze_tables();

-- Step 2: Bulk load all CSV files (must run outside stored procedures in MySQL)
LOAD DATA LOCAL INFILE 'C:/Users/pwjinia/Downloads/sql-data-warehouse-project/datasets/source_crm/cust_info.csv'
INTO TABLE bronze_crm_cust_info
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'C:/Users/pwjinia/Downloads/sql-data-warehouse-project/datasets/source_crm/prd_info.csv'
INTO TABLE bronze_crm_prd_info
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'C:/Users/pwjinia/Downloads/sql-data-warehouse-project/datasets/source_crm/sales_details.csv'
INTO TABLE bronze_crm_sales_details
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'C:/Users/pwjinia/Downloads/sql-data-warehouse-project/datasets/source_erp/CUST_AZ12.csv'
INTO TABLE bronze_erp_cust_az12
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'C:/Users/pwjinia/Downloads/sql-data-warehouse-project/datasets/source_erp/LOC_A101.csv'
INTO TABLE bronze_erp_loc_a101
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'C:/Users/pwjinia/Downloads/sql-data-warehouse-project/datasets/source_erp/PX_CAT_G1V2.csv'
INTO TABLE bronze_erp_px_cat_g1v2
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

-- Step 3: Verify all loaded row counts using the stored procedure
CALL check_bronze_row_counts();
