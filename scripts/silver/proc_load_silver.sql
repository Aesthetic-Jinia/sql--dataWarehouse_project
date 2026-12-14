/*
===============================================================================
Script Name   : load_silver.sql
Layer         : Silver (Medallion Data Warehouse Architecture)
Database      : MySQL
Procedure     : load_silver()
Description   : Performs a full-refresh ETL load from Bronze tables into Silver
                tables for both CRM and ERP sources. Applies data cleansing,
                standardization, deduplication, date validation, and derived
                fields while logging step/total durations and handling errors.

Usage         : CALL load_silver();
===============================================================================
*/

DELIMITER $$

DROP PROCEDURE IF EXISTS load_silver$$

CREATE PROCEDURE load_silver()
BEGIN
    -- Timing variables (microsecond precision via DATETIME(6)) for step & batch metrics
    DECLARE v_batch_start DATETIME(6);
    DECLARE v_batch_end   DATETIME(6);
    DECLARE v_step_start  DATETIME(6);
    DECLARE v_step_end    DATETIME(6);

    -- Error diagnostic variables populated when SQLEXCEPTION is triggered
    DECLARE v_err_code    VARCHAR(10);
    DECLARE v_err_msg     TEXT;

    -- Catch any runtime SQL exception, print diagnostic details + elapsed time, and exit cleanly
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_err_code = RETURNED_SQLSTATE,
            v_err_msg  = MESSAGE_TEXT;

        SET v_batch_end = NOW(6);

        SELECT '========================================' AS message;
        SELECT 'ERROR OCCURRED DURING SILVER LOAD' AS message;
        SELECT CONCAT('SQLSTATE: ', v_err_code, ' | Message: ', v_err_msg) AS message;
        SELECT CONCAT(
            'Total Duration Before Failure: ',
            ROUND(TIMESTAMPDIFF(MICROSECOND, v_batch_start, v_batch_end) / 1000000, 3),
            ' sec'
        ) AS message;
        SELECT '========================================' AS message;
    END;

    -- Capture overall Silver layer start timestamp
    SET v_batch_start = NOW(6);

    SELECT '========================================' AS message;
    SELECT 'Loading Silver Layer' AS message;
    SELECT '========================================' AS message;

    -- =========================================================================
    -- SECTION 1: CRM TABLES
    -- Loads and cleans customer, product, and sales detail tables from Bronze.
    -- =========================================================================
    SELECT '----------------------------------------' AS message;
    SELECT 'Loading CRM Tables' AS message;
    SELECT '----------------------------------------' AS message;

    -- -------------------------------------------------------------------------
    -- 1.1 silver_crm_cust_info
    -- Deduplicates customers by cst_id (keeping the latest cst_create_date),
    -- trims whitespace, and standardizes marital status and gender codes.
    -- -------------------------------------------------------------------------
    SET v_step_start = NOW(6);
    SELECT '>> Truncating & Loading Table: silver_crm_cust_info' AS message;

    TRUNCATE TABLE silver_crm_cust_info;

    INSERT INTO silver_crm_cust_info (
        cst_id,
        cst_key,
        cst_firstname,
        cst_lastname,
        cst_marital_status,
        cst_gndr,
        cst_create_date
    )
    SELECT
        cst_id,
        cst_key,
        TRIM(cst_firstname) AS cst_firstname,
        TRIM(cst_lastname) AS cst_lastname,
        -- Normalize marital status codes ('M' -> Married, 'S' -> Single, fallback -> 'N/A')
        CASE
            WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
            WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
            ELSE 'N/A'
        END AS cst_marital_status,
        -- Normalize gender codes ('M' -> Male, 'F' -> Female, fallback -> 'N/A')
        CASE
            WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
            WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
            ELSE 'N/A'
        END AS cst_gndr,
        cst_create_date
    FROM (
        -- Assign rank 1 to the most recent record per customer ID and drop invalid ID 0
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY cst_id
                ORDER BY cst_create_date DESC
            ) AS rank_wrt_date
        FROM bronze_crm_cust_info
        WHERE cst_id != 0
    ) t
    WHERE rank_wrt_date = 1;

    SET v_step_end = NOW(6);
    SELECT CONCAT(
        '>> Load Duration (silver_crm_cust_info): ',
        ROUND(TIMESTAMPDIFF(MICROSECOND, v_step_start, v_step_end) / 1000000, 3),
        ' sec'
    ) AS message;

    -- -------------------------------------------------------------------------
    -- 1.2 silver_crm_prd_info
    -- Extracts category ID and product key from prd_key, defaults missing cost
    -- to 0, maps product line codes, and derives prd_end_dt from the next start date.
    -- -------------------------------------------------------------------------
    SET v_step_start = NOW(6);
    SELECT '>> Truncating & Loading Table: silver_crm_prd_info' AS message;

    TRUNCATE TABLE silver_crm_prd_info;

    INSERT INTO silver_crm_prd_info (
        prd_id,
        cat_id,
        prd_key,
        prd_nm,
        prd_cost,
        prd_line,
        prd_start_dt,
        prd_end_dt
    )
    SELECT
        prd_id,
        -- Extract first 5 chars as category ID and replace hyphens with underscores
        REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
        -- Extract remaining product key starting at character 7
        SUBSTRING(prd_key, 7, CHAR_LENGTH(prd_key)) AS prd_key,
        prd_nm,
        COALESCE(prd_cost, 0) AS prd_cost,
        -- Map shorthand product line codes to readable labels
        CASE UPPER(TRIM(prd_line))
            WHEN 'M' THEN 'Mountain'
            WHEN 'R' THEN 'Road'
            WHEN 'S' THEN 'other Sales'
            WHEN 'T' THEN 'Touring'
            ELSE 'N/A'
        END AS prd_line,
        CAST(prd_start_dt AS DATE) AS prd_start_dt,
        -- End date is one day prior to the next start date for the same prd_key (NULL if current)
        CAST(
            LEAD(prd_start_dt) OVER (
                PARTITION BY prd_key
                ORDER BY prd_start_dt
            ) - INTERVAL 1 DAY AS DATE
        ) AS prd_end_dt
    FROM bronze_crm_prd_info;

    SET v_step_end = NOW(6);
    SELECT CONCAT(
        '>> Load Duration (silver_crm_prd_info): ',
        ROUND(TIMESTAMPDIFF(MICROSECOND, v_step_start, v_step_end) / 1000000, 3),
        ' sec'
    ) AS message;

    -- -------------------------------------------------------------------------
    -- 1.3 silver_crm_sales_details
    -- Converts 8-digit integer dates (YYYYMMDD) to DATE (or NULL when invalid/0)
    -- and reconciles/recalculates sales and price when missing, non-positive, or inconsistent.
    -- -------------------------------------------------------------------------
    SET v_step_start = NOW(6);
    SELECT '>> Truncating & Loading Table: silver_crm_sales_details' AS message;

    TRUNCATE TABLE silver_crm_sales_details;

    INSERT INTO silver_crm_sales_details (
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        sls_order_dt,
        sls_ship_dt,
        sls_due_dt,
        sls_sales,
        sls_quantity,
        sls_price
    )
    SELECT
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        -- Parse valid 8-digit YYYYMMDD order date; otherwise set NULL
        CASE
            WHEN sls_order_dt = 0 OR CHAR_LENGTH(CAST(sls_order_dt AS CHAR)) != 8 THEN NULL
            ELSE CAST(CAST(sls_order_dt AS CHAR) AS DATE)
        END AS sls_order_dt,
        -- Parse valid 8-digit YYYYMMDD ship date; otherwise set NULL
        CASE
            WHEN sls_ship_dt = 0 OR CHAR_LENGTH(CAST(sls_ship_dt AS CHAR)) != 8 THEN NULL
            ELSE CAST(CAST(sls_ship_dt AS CHAR) AS DATE)
        END AS sls_ship_dt,
        -- Parse valid 8-digit YYYYMMDD due date; otherwise set NULL
        CASE
            WHEN sls_due_dt = 0 OR CHAR_LENGTH(CAST(sls_due_dt AS CHAR)) != 8 THEN NULL
            ELSE CAST(CAST(sls_due_dt AS CHAR) AS DATE)
        END AS sls_due_dt,
        -- Recalculate sales when NULL, <= 0, or mismatched with quantity * |price|
        CASE
            WHEN sls_sales IS NULL
              OR sls_sales <= 0
              OR sls_sales != sls_quantity * ABS(sls_price)
            THEN sls_quantity * ABS(sls_price)
            ELSE sls_sales
        END AS sls_sales,
        sls_quantity,
        -- Derive unit price from sales / quantity when price is NULL or <= 0 (guarding divide-by-zero)
        CASE
            WHEN sls_price IS NULL OR sls_price <= 0
            THEN sls_sales / NULLIF(sls_quantity, 0)
            ELSE sls_price
        END AS sls_price
    FROM bronze_crm_sales_details;

    SET v_step_end = NOW(6);
    SELECT CONCAT(
        '>> Load Duration (silver_crm_sales_details): ',
        ROUND(TIMESTAMPDIFF(MICROSECOND, v_step_start, v_step_end) / 1000000, 3),
        ' sec'
    ) AS message;

    -- =========================================================================
    -- SECTION 2: ERP TABLES
    -- Cleans and standardizes ERP customer, location, and product category tables.
    -- =========================================================================
    SELECT '----------------------------------------' AS message;
    SELECT 'Loading ERP Tables' AS message;
    SELECT '----------------------------------------' AS message;

    -- -------------------------------------------------------------------------
    -- 2.1 silver_erp_cust_az12
    -- Strips optional 'NAS' prefix from cid, nulls out future birth dates,
    -- and standardizes gender labels.
    -- -------------------------------------------------------------------------
    SET v_step_start = NOW(6);
    SELECT '>> Truncating & Loading Table: silver_erp_cust_az12' AS message;

    TRUNCATE TABLE silver_erp_cust_az12;

    INSERT INTO silver_erp_cust_az12 (cid, bdate, gen)
    SELECT
        -- Remove leading 'NAS' prefix so customer IDs align across sources
        CASE
            WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, CHAR_LENGTH(cid))
            ELSE cid
        END AS cid,
        -- Reject birth dates in the future
        CASE
            WHEN bdate > CURDATE() THEN NULL
            ELSE bdate
        END AS bdate,
        -- Standardize gender values; default unrecognized values to 'n/a'
        CASE
            WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
            WHEN UPPER(TRIM(gen)) IN ('M', 'MALE') THEN 'Male'
            ELSE 'n/a'
        END AS gen
    FROM bronze_erp_cust_az12;

    SET v_step_end = NOW(6);
    SELECT CONCAT(
        '>> Load Duration (silver_erp_cust_az12): ',
        ROUND(TIMESTAMPDIFF(MICROSECOND, v_step_start, v_step_end) / 1000000, 3),
        ' sec'
    ) AS message;

    -- -------------------------------------------------------------------------
    -- 2.2 silver_erp_loc_a101
    -- Removes hyphens from cid and normalizes country codes/blank values.
    -- -------------------------------------------------------------------------
    SET v_step_start = NOW(6);
    SELECT '>> Truncating & Loading Table: silver_erp_loc_a101' AS message;

    TRUNCATE TABLE silver_erp_loc_a101;

    INSERT INTO silver_erp_loc_a101 (cid, cntry)
    SELECT
        REPLACE(cid, '-', '') AS cid,
        -- Standardize country abbreviations and handle empty/NULL values
        CASE
            WHEN TRIM(cntry) = 'DE' THEN 'Germany'
            WHEN TRIM(cntry) IN ('US', 'USA') THEN 'United States'
            WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
            ELSE TRIM(cntry)
        END AS cntry
    FROM bronze_erp_loc_a101;

    SET v_step_end = NOW(6);
    SELECT CONCAT(
        '>> Load Duration (silver_erp_loc_a101): ',
        ROUND(TIMESTAMPDIFF(MICROSECOND, v_step_start, v_step_end) / 1000000, 3),
        ' sec'
    ) AS message;

    -- -------------------------------------------------------------------------
    -- 2.3 silver_erp_px_cat_g1v2
    -- Loads product category, subcategory, and maintenance attributes into Silver.
    -- -------------------------------------------------------------------------
    SET v_step_start = NOW(6);
    SELECT '>> Truncating & Loading Table: silver_erp_px_cat_g1v2' AS message;

    TRUNCATE TABLE silver_erp_px_cat_g1v2;

    INSERT INTO silver_erp_px_cat_g1v2 (id, cat, subcat, maintenance)
    SELECT
        id,
        cat,
        subcat,
        maintenance
    FROM bronze_erp_px_cat_g1v2;

    SET v_step_end = NOW(6);
    SELECT CONCAT(
        '>> Load Duration (silver_erp_px_cat_g1v2): ',
        ROUND(TIMESTAMPDIFF(MICROSECOND, v_step_start, v_step_end) / 1000000, 3),
        ' sec'
    ) AS message;

    -- =========================================================================
    -- TOTAL DURATION & COMPLETION LOG
    -- =========================================================================
    SET v_batch_end = NOW(6);

    SELECT '========================================' AS message;
    SELECT 'Silver Layer Load Completed Successfully' AS message;
    SELECT CONCAT(
        'Total Silver Load Duration: ',
        ROUND(TIMESTAMPDIFF(MICROSECOND, v_batch_start, v_batch_end) / 1000000, 3),
        ' sec'
    ) AS message;
    SELECT '========================================' AS message;
END$$

DELIMITER ;
CALL load_silver();
