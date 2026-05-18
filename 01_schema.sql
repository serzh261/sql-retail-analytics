-- =====================================================================
-- Online Retail II — Schema Definition
-- Author: Sergei Sukiasyan
-- Purpose: Creates schema and staging tables for the UCI Online Retail II dataset
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS retail;

-- Drop existing table if rerunning
DROP TABLE IF EXISTS retail.transactions;

CREATE TABLE retail.transactions (
    invoice_no       VARCHAR(20),
    stock_code       VARCHAR(20),
    description      VARCHAR(255),
    quantity         INTEGER,
    invoice_date     TIMESTAMP,
    unit_price       NUMERIC(10, 2),
    customer_id      INTEGER,
    country          VARCHAR(50)
);

COMMENT ON TABLE retail.transactions IS
    'Raw transaction data from UCI Online Retail II dataset. ~1M rows from a UK-based online retailer (2009–2011).';

-- Audit columns can be added when loading into a true warehouse environment
-- e.g. load_dts, source_system_id, batch_id
