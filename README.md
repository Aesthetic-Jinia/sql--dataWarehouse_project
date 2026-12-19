# Data Warehouse Project – Medallion Architecture

## About the Project

This project focuses on building a Data Warehouse using the **Medallion Architecture (Bronze, Silver, and Gold layers)** with MySQL.

The main objective is to collect data from CRM and ERP source systems, clean and transform it, and organize it into a structured format for business analysis and reporting.

The project also includes SQL-based Exploratory Data Analysis (EDA) to understand the data, identify trends, analyze business metrics, and generate useful insights.

## Project Architecture

The Data Warehouse follows three main layers:

### 1. Bronze Layer
- Stores raw data from CRM and ERP source systems.
- Maintains the original structure of the source data.
- Acts as the initial storage layer of the Data Warehouse.

### 2. Silver Layer
- Cleans and standardizes raw data.
- Handles missing and duplicate values.
- Performs data transformations and consistency checks.
- Prepares the data for business-level analysis.

### 3. Gold Layer
- Creates business-ready views.
- Builds customer and product dimension views.
- Creates a sales fact view using surrogate keys.
- Organizes transformed data for reporting and analysis.

## Exploratory Data Analysis (EDA)

After building the Gold Layer, I performed SQL-based Exploratory Data Analysis using the Gold Layer views.

EDA script: [`EDA/01_gold_layer_eda.sql`](EDA/01_gold_layer_eda.sql)

The analysis covers:

- **Metadata Analysis:** Checking table structures and column information using `INFORMATION_SCHEMA`.
- **Data Exploration:** Exploring country, category, gender, and other data distributions.
- **Date Analysis:** Analyzing order date ranges and customer age distributions.
- **Business KPIs:** Calculating key business metrics using SQL queries.
- **Customer Analysis:** Exploring customer distribution and identifying top and bottom customers.
- **Product Analysis:** Analyzing product categories and identifying top and bottom-performing products.
- **Sales Analysis:** Exploring sales-related metrics and business performance.

The EDA is performed on the following Gold Layer views:
- `gold_dim_customers`
- `gold_dim_products`
- `gold_fact_sales`

## Data Quality Checks

SQL scripts were created to validate data quality at different stages of the Data Warehouse.

These checks include:
- Checking NULL values.
- Identifying duplicate records.
- Validating customer and product keys.
- Checking for missing dimension records.
- Validating sales amounts and quantities.

## Technologies Used

- **Database:** MySQL
- **Query Language:** SQL
- **Database Tool:** MySQL Workbench
- **Version Control:** Git and GitHub

## Project Documentation

The `docs/` directory contains supporting project documentation, including:
- Architecture diagrams.
- Gold Layer data catalog.
- Project screenshots and other documentation.

## What I Learned

Through this project, I gained practical experience in:

- Understanding Data Warehouse architecture.
- Implementing the Medallion Architecture.
- Working with CRM and ERP datasets.
- Writing SQL queries for data transformation.
- Cleaning and standardizing raw data.
- Creating dimension and fact views.
- Understanding and implementing surrogate keys.
- Performing data quality checks.
- Conducting Exploratory Data Analysis using SQL.
- Analyzing business metrics and identifying data patterns.
- Managing and documenting a project using Git and GitHub.

## Project Status

**Completed:** Data Warehouse implementation using Bronze, Silver, and Gold layers, along with SQL-based data quality checks and Exploratory Data Analysis.

The project demonstrates an end-to-end SQL-based Data Warehousing workflow, from raw data ingestion and transformation to business-ready data and exploratory analysis.

---

**Thank you for visiting my project!**
