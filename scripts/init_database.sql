/*
===============================================================================
Create Database & Medallion Architecture Setup
===============================================================================
Script Purpose:
    Creates the 'DataWarehouse' database and selects it for use.

MySQL Architecture Note:
    Unlike SQL Server or PostgreSQL, MySQL treats schemas and databases as 
    synonymous (no separate schema layer inside a database). To implement the 
    Medallion Architecture (Bronze, Silver, Gold), tables and views will use 
    layer prefixes instead of separate schemas:
      - bronze_<table_name> : Raw ingested data
      - silver_<table_name> : Cleaned and standardized data
      - gold_<table_name>   : Business-ready aggregated views/tables
===============================================================================
*/

-- Create and select the 'DataWarehouse' database
CREATE DATABASE IF NOT EXISTS DataWarehouse;
USE DataWarehouse;
