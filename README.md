# sql--dataWarehouse_project
Building a modern data warehouse with SQL Server, including ETL processes, data modeling, and analytics.


# Data Warehouse Project – Medallion Architecture

## About the Project

This project is about building a Data Warehouse using the Medallion Architecture (Bronze, Silver, and Gold layers).

The main goal is to collect data from CRM and ERP source systems, clean and transform it, and prepare it for analysis and reporting.

I used SQL and MySQL to build the different layers of the Data Warehouse.

## Architecture

The project follows three main layers:

### 1. Bronze Layer
- Stores raw data from CRM and ERP source systems.
- Maintains the original structure of the source data.
- Acts as the initial storage layer.

### 2. Silver Layer
- Cleans and standardizes the raw data.
- Handles missing and duplicate values.
- Performs data transformations and prepares data for analysis.

### 3. Gold Layer
- Creates business-ready views.
- Builds customer and product dimensions.
- Creates a sales fact view using surrogate keys.
- Prepares data for reporting and analysis.

## Technologies Used

- MySQL
- SQL
- MySQL Workbench
- Git and GitHub

## Project Structure

Data-Warehouse-Project/
│
├── datasets/
│   └── Source CRM and ERP datasets
│
├── docs/
│   └── gold_layer_data_catalog.md
│
├── scripts/
│   ├── bronze/
│   │   └── Bronze layer SQL scripts
│   │
│   ├── silver/
│   │   └── Silver layer SQL scripts
│   │
│   └── gold/
│       ├── ddl_gold.sql
│       └── quality_checks_gold.sql
│
├── tests/
│   └── Data quality testing scripts
│
└── README.md

## Data Quality Checks

I also created SQL scripts to check data quality at different stages of the Data Warehouse.

These checks include:
- Checking NULL values.
- Identifying duplicate records.
- Validating customer and product keys.
- Checking missing dimension records.
- Validating sales amounts and quantities.

## What I Learned

Through this project, I gained practical experience in:

- Understanding Data Warehouse architecture.
- Working with CRM and ERP datasets.
- Writing SQL queries for data transformation.
- Cleaning and standardizing data.
- Creating dimension and fact views.
- Using surrogate keys.
- Performing data quality checks.
- Organizing a SQL project using Git and GitHub.

## Project Status

This project is a practical implementation of the Medallion Architecture using MySQL. I am continuing to improve it by adding data quality checks and documentation.

---

**Thank you for visiting my project!**
