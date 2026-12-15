# Gold Layer – Data Catalog

## 1. Overview

The Gold Layer represents the business-ready layer of the Medallion Data Warehouse Architecture. It contains structured views designed for reporting, analytics, and business intelligence.

The Gold Layer is built on top of the cleansed and standardized Silver Layer tables.

| Property | Details |
|---|---|
| Database | MySQL |
| Architecture | Medallion Data Warehouse |
| Layer | Gold |
| Object Type | Views |
| Total Objects | 3 |

### Gold Layer Objects

| Object Name | Type | Description |
|---|---|---|
| `gold_dim_customers` | Dimension | Consolidated customer information. |
| `gold_dim_products` | Dimension | Current product and category information. |
| `gold_fact_sales` | Fact | Sales transaction information. |

---

## 2. Dimension: gold_dim_customers

### Description

The `gold_dim_customers` view provides a unified customer profile by combining CRM and ERP customer information.

**Source Tables:**
- `silver_crm_cust_info`
- `silver_erp_cust_az12`
- `silver_erp_loc_a101`

**Business Purpose:** Customer segmentation, demographic analysis, geographical reporting, and customer behavior analysis.

### Column-Level Data Catalog

| Column Name | Data Type | Description |
|---|---|---|
| `customer_key` | BIGINT | Generated surrogate customer key. |
| `customer_id` | INT | Original CRM customer ID. |
| `customer_number` | VARCHAR(50) | Business customer identification number. |
| `first_name` | VARCHAR(50) | Customer's first name. |
| `last_name` | VARCHAR(50) | Customer's last name. |
| `country` | VARCHAR(50) | Customer's country of residence. |
| `marital_status` | VARCHAR(50) | Standardized marital status. |
| `gender` | VARCHAR(50) | Customer gender from CRM or ERP. |
| `birthdate` | DATE | Customer's date of birth. |
| `create_date` | DATETIME | Customer creation date in CRM. |

### Source Mapping

| Gold Column | Source |
|---|---|
| `customer_key` | `ROW_NUMBER()` |
| `customer_id` | `silver_crm_cust_info.cst_id` |
| `customer_number` | `silver_crm_cust_info.cst_key` |
| `first_name` | `silver_crm_cust_info.cst_firstname` |
| `last_name` | `silver_crm_cust_info.cst_lastname` |
| `country` | `silver_erp_loc_a101.cntry` |
| `marital_status` | `silver_crm_cust_info.cst_marital_status` |
| `gender` | CRM `cst_gndr` / ERP `gen` |
| `birthdate` | `silver_erp_cust_az12.bdate` |
| `create_date` | `silver_crm_cust_info.cst_create_date` |

### Business Rules

1. Generate a surrogate key using `ROW_NUMBER()` ordered by customer ID.
2. Combine CRM customer data with ERP demographic and location data.
3. Use LEFT JOINs to retain customers even when ERP information is unavailable.
4. Prioritize CRM gender when its value is not `'n/a'`.
5. Use ERP gender when CRM gender is `'n/a'`.
6. Default gender to `'n/a'` when ERP gender is unavailable.

---

## 3. Dimension: gold_dim_products

### Description

The `gold_dim_products` view provides product information by combining CRM product details with ERP category information.

**Source Tables:**
- `silver_crm_prd_info`
- `silver_erp_px_cat_g1v2`

**Business Purpose:** Product analysis, category-wise reporting, product performance analysis, and cost analysis.

### Column-Level Data Catalog

| Column Name | Data Type | Description |
|---|---|---|
| `product_key` | BIGINT | Generated surrogate product key. |
| `product_id` | INT | Original CRM product ID. |
| `product_number` | VARCHAR(50) | Standardized product identification number. |
| `product_name` | VARCHAR(50) | Product name. |
| `category_id` | VARCHAR(50) | Product category identifier. |
| `category` | VARCHAR(50) | Main product category. |
| `subcategory` | VARCHAR(50) | Product subcategory. |
| `maintenance` | VARCHAR(50) | Product maintenance requirement. |
| `cost` | INT | Standard product cost. |
| `product_line` | VARCHAR(50) | Product line classification. |
| `start_date` | DATE | Current product version start date. |

### Source Mapping

| Gold Column | Source |
|---|---|
| `product_key` | `ROW_NUMBER()` |
| `product_id` | `silver_crm_prd_info.prd_id` |
| `product_number` | `silver_crm_prd_info.prd_key` |
| `product_name` | `silver_crm_prd_info.prd_nm` |
| `category_id` | `silver_crm_prd_info.cat_id` |
| `category` | `silver_erp_px_cat_g1v2.cat` |
| `subcategory` | `silver_erp_px_cat_g1v2.subcat` |
| `maintenance` | `silver_erp_px_cat_g1v2.maintenance` |
| `cost` | `silver_crm_prd_info.prd_cost` |
| `product_line` | `silver_crm_prd_info.prd_line` |
| `start_date` | `silver_crm_prd_info.prd_start_dt` |

### Business Rules

1. Generate a surrogate product key using `ROW_NUMBER()`.
2. Combine CRM product information with ERP category information.
3. Join product and category records using `cat_id = id`.
4. Use LEFT JOIN to retain products even when category information is missing.
5. Include only currently active product versions.
6. Exclude historical product records using `WHERE prd_end_dt IS NULL`.

---

## 4. Fact: gold_fact_sales

### Description

The `gold_fact_sales` view represents sales transactions by combining Silver sales details with the Gold customer and product dimensions.

**Source Tables:**
- `silver_crm_sales_details`
- `gold_dim_products`
- `gold_dim_customers`

**Business Purpose:** Sales performance analysis, revenue reporting, customer purchase analysis, and product-wise sales analysis.

### Column-Level Data Catalog

| Column Name | Data Type | Description |
|---|---|---|
| `order_number` | VARCHAR(50) | Sales order identification number. |
| `product_key` | BIGINT | Product dimension surrogate key. |
| `customer_key` | BIGINT | Customer dimension surrogate key. |
| `order_date` | DATE | Date when the order was placed. |
| `shipping_date` | DATE | Date when the product was shipped. |
| `due_date` | DATE | Expected order due date. |
| `sales_amount` | INT | Total sales amount for the order line. |
| `quantity` | INT | Number of product units ordered. |
| `price` | INT | Unit selling price of the product. |

### Source Mapping

| Gold Column | Source |
|---|---|
| `order_number` | `silver_crm_sales_details.sls_ord_num` |
| `product_key` | `gold_dim_products.product_key` |
| `customer_key` | `gold_dim_customers.customer_key` |
| `order_date` | `silver_crm_sales_details.sls_order_dt` |
| `shipping_date` | `silver_crm_sales_details.sls_ship_dt` |
| `due_date` | `silver_crm_sales_details.sls_due_dt` |
| `sales_amount` | `silver_crm_sales_details.sls_sales` |
| `quantity` | `silver_crm_sales_details.sls_quantity` |
| `price` | `silver_crm_sales_details.sls_price` |

### Business Rules

1. Retrieve sales transaction information from the Silver CRM sales table.
2. Match sales product keys with product numbers in `gold_dim_products`.
3. Match sales customer IDs with customer IDs in `gold_dim_customers`.
4. Retrieve dimension surrogate keys for analytical relationships.
5. Use LEFT JOINs to preserve sales records even when dimension matches are unavailable.
6. Use cleansed sales amount, quantity, and price from the Silver Layer.

---

## 5. Data Model and Relationships

The Gold Layer follows a dimensional modeling approach consisting of two dimension views and one fact view.

### Star Schema

```text
          gold_dim_customers
                  |
                  | customer_key
                  |
                  v
             gold_fact_sales
                  ^
                  | product_key
                  |
           gold_dim_products
```

### Relationship Details

| Fact Column | Dimension Column | Relationship |
|---|---|---|
| `customer_key` | `gold_dim_customers.customer_key` | Many-to-One |
| `product_key` | `gold_dim_products.product_key` | Many-to-One |

**Note:** The fact view uses LEFT JOINs. Therefore, dimension keys can be NULL if matching dimension records are unavailable.

---

## 6. Data Lineage

Data lineage describes how information flows from the Silver Layer into the Gold Layer.

### Customer Dimension

```text
silver_crm_cust_info
          |
          | LEFT JOIN
          |
silver_erp_cust_az12
          |
          | LEFT JOIN
          |
silver_erp_loc_a101
          |
          v
gold_dim_customers
```

### Product Dimension

```text
silver_crm_prd_info
          |
          | LEFT JOIN
          |
silver_erp_px_cat_g1v2
          |
          v
gold_dim_products
```

### Sales Fact

```text
silver_crm_sales_details
          |
          | LEFT JOIN
          |
gold_dim_products
          |
          | LEFT JOIN
          |
gold_dim_customers
          |
          v
gold_fact_sales
```

---

## 7. Gold Layer Analytical Use Cases

| Analytical Area | Gold Object |
|---|---|
| Customer demographics | `gold_dim_customers` |
| Customer distribution by country | `gold_dim_customers` |
| Gender-wise customer analysis | `gold_dim_customers` |
| Product category analysis | `gold_dim_products` |
| Product cost analysis | `gold_dim_products` |
| Total sales analysis | `gold_fact_sales` |
| Product-wise sales performance | `gold_fact_sales` |
| Customer-wise sales performance | `gold_fact_sales` |
| Sales trends over time | `gold_fact_sales` |

---

## 8. Technical Notes

1. Gold objects are implemented as MySQL views rather than physical tables.
2. Surrogate keys are dynamically generated using `ROW_NUMBER()`.
3. Surrogate key values may change when underlying records change.
4. The product dimension contains only currently active product versions.
5. Historical product versions remain available in the Silver Layer.
6. The fact view uses dimension surrogate keys to support analytical relationships.
7. Missing dimension matches may result in NULL foreign keys.
8. Data cleansing and standardization are performed in the Silver Layer.

---

## 9. Summary

The Gold Layer provides a business-friendly representation of CRM and ERP data through three analytical views:

| Gold Object | Purpose |
|---|---|
| `gold_dim_customers` | Provides unified customer information. |
| `gold_dim_products` | Provides current product and category information. |
| `gold_fact_sales` | Provides sales transaction information. |

Together, these views form the analytical foundation of the data warehouse and support reporting, dashboard development, and business intelligence operations.
