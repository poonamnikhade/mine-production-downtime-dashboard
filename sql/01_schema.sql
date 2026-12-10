-- ============================================================================
-- File: sql/01_schema.sql
-- Project: Mine Production & Equipment Downtime Analytics Dashboard
-- Purpose: Create the MySQL database, core tables, and analytical indexes.
-- Note: Designed for synthetic academic sample data only.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS mine_analytics_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE mine_analytics_db;

-- Drop existing tables if re-running from scratch
DROP TABLE IF EXISTS equipment_downtime;
DROP TABLE IF EXISTS production_records;

-- ----------------------------------------------------------------------------
-- 1. Production Records Table (3,285 rows: 365 days x 3 sections x 3 shifts)
-- ----------------------------------------------------------------------------
CREATE TABLE production_records (
    record_id        INT            NOT NULL,
    record_date      DATE           NOT NULL,
    month_num        TINYINT        NOT NULL,
    month_name       VARCHAR(10)    NOT NULL,
    section          VARCHAR(30)    NOT NULL,
    shift            VARCHAR(10)    NOT NULL,
    equipment_id     VARCHAR(15)    NOT NULL,
    planned_tonnage  DECIMAL(10, 2) NOT NULL,
    actual_tonnage   DECIMAL(10, 2) NOT NULL,
    operating_hours  DECIMAL(5, 2)  NOT NULL,
    PRIMARY KEY (record_id),
    CONSTRAINT chk_prod_month CHECK (month_num BETWEEN 1 AND 12),
    CONSTRAINT chk_prod_tonnage CHECK (planned_tonnage >= 0 AND actual_tonnage >= 0),
    CONSTRAINT chk_prod_hours CHECK (operating_hours BETWEEN 0 AND 8.00)
);

-- Indexes to speed up grouping and Power BI / Excel slicing
CREATE INDEX idx_prod_month_section_shift
    ON production_records (month_num, section, shift);

CREATE INDEX idx_prod_equipment
    ON production_records (equipment_id);

-- ----------------------------------------------------------------------------
-- 2. Equipment Downtime Table (956 synthetic downtime events)
-- ----------------------------------------------------------------------------
CREATE TABLE equipment_downtime (
    downtime_id       INT            NOT NULL,
    event_date        DATE           NOT NULL,
    month_num         TINYINT        NOT NULL,
    month_name        VARCHAR(10)    NOT NULL,
    section           VARCHAR(30)    NOT NULL,
    shift             VARCHAR(10)    NOT NULL,
    equipment_id      VARCHAR(15)    NOT NULL,
    equipment_type    VARCHAR(30)    NOT NULL,
    downtime_category VARCHAR(30)    NOT NULL,
    downtime_reason   VARCHAR(60)    NOT NULL,
    downtime_hours    DECIMAL(6, 2)  NOT NULL,
    is_unplanned      TINYINT(1)     NOT NULL,
    PRIMARY KEY (downtime_id),
    CONSTRAINT chk_dt_month CHECK (month_num BETWEEN 1 AND 12),
    CONSTRAINT chk_dt_hours CHECK (downtime_hours >= 0),
    CONSTRAINT chk_dt_unplanned CHECK (is_unplanned IN (0, 1))
);

CREATE INDEX idx_dt_month_section_shift
    ON equipment_downtime (month_num, section, shift);

CREATE INDEX idx_dt_category
    ON equipment_downtime (downtime_category);

CREATE INDEX idx_dt_equipment
    ON equipment_downtime (equipment_id);

