-- ============================================================================
-- EMR Database Schema Creation Script (PostgreSQL)
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates the EMR database and schema structure
-- Target: PostgreSQL 18+
-- ============================================================================

-- Drop database if exists (CAUTION: Use only in development)
-- DROP DATABASE IF EXISTS emr_db;

-- Create database with UTF-8 encoding for international support
CREATE DATABASE emr_db
    WITH 
    ENCODING = 'UTF8'
    LC_COLLATE = 'en_US.UTF-8'
    LC_CTYPE = 'en_US.UTF-8'
    TEMPLATE = template0;

-- Connect to the database
\c emr_db

-- Create schema for EMR application
CREATE SCHEMA IF NOT EXISTS emr;

-- Set search path to include emr schema
SET search_path TO emr, public;

-- ============================================================================
-- Enable Required Extensions
-- ============================================================================

-- UUID generation for secure identifiers
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Encryption functions for sensitive data
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Full-text search
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- ============================================================================
-- Schema Version Tracking
-- ============================================================================

CREATE TABLE IF NOT EXISTS emr.schema_migrations (
    id BIGSERIAL PRIMARY KEY,
    version VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255) NOT NULL,
    script_name VARCHAR(100) NOT NULL,
    executed_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    execution_time_ms INTEGER,
    status VARCHAR(20) NOT NULL DEFAULT 'success' CHECK (status IN ('success', 'failed', 'rolled_back'))
);

CREATE INDEX idx_schema_migrations_version ON emr.schema_migrations(version);
CREATE INDEX idx_schema_migrations_executed_at ON emr.schema_migrations(executed_at);

COMMENT ON TABLE emr.schema_migrations IS 'Tracks database schema migration history';

-- Insert initial migration record
INSERT INTO emr.schema_migrations (version, description, script_name, execution_time_ms, status)
VALUES ('1.0.0', 'Initial schema creation', '01_create_schema.sql', 0, 'success')
ON CONFLICT (version) DO UPDATE SET executed_at = CURRENT_TIMESTAMP;

-- ============================================================================
-- Database Configuration Settings
-- ============================================================================

-- Set timezone to UTC for consistency
SET TIME ZONE 'UTC';

-- Enable row-level security by default (will be configured per table)
-- ALTER DATABASE emr_db SET row_security = on;

-- ============================================================================
-- Custom Types and Domains
-- ============================================================================

-- Gender type
CREATE TYPE emr.gender_type AS ENUM ('Male', 'Female', 'Other', 'Unknown');

-- Blood type
CREATE TYPE emr.blood_type AS ENUM ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'Unknown');

-- Marital status
CREATE TYPE emr.marital_status_type AS ENUM ('Single', 'Married', 'Divorced', 'Widowed', 'Other');

-- Allergy severity
CREATE TYPE emr.allergy_severity AS ENUM ('Mild', 'Moderate', 'Severe', 'Life-threatening');

-- Allergen type
CREATE TYPE emr.allergen_type AS ENUM ('Medication', 'Food', 'Environmental', 'Other');

-- Appointment status
CREATE TYPE emr.appointment_status AS ENUM ('Scheduled', 'Confirmed', 'Checked-in', 'In-progress', 'Completed', 'Cancelled', 'No-show');

-- Encounter status
CREATE TYPE emr.encounter_status AS ENUM ('Draft', 'In-progress', 'Completed', 'Signed', 'Amended');

-- Diagnosis type
CREATE TYPE emr.diagnosis_type AS ENUM ('Primary', 'Secondary', 'Admitting', 'Discharge');

-- Diagnosis status
CREATE TYPE emr.diagnosis_status AS ENUM ('Active', 'Resolved', 'Ruled-out', 'Chronic');

-- Procedure status
CREATE TYPE emr.procedure_status AS ENUM ('Scheduled', 'In-progress', 'Completed', 'Cancelled');

-- Prescription status
CREATE TYPE emr.prescription_status AS ENUM ('Active', 'Completed', 'Cancelled', 'On-hold', 'Expired');

-- Medication administration status
CREATE TYPE emr.medication_admin_status AS ENUM ('Administered', 'Refused', 'Held', 'Missed');

-- Medical history severity
CREATE TYPE emr.condition_severity AS ENUM ('Mild', 'Moderate', 'Severe');

-- Drug interaction severity
CREATE TYPE emr.interaction_severity AS ENUM ('Mild', 'Moderate', 'Severe', 'Contraindicated');

-- Audit status
CREATE TYPE emr.audit_status AS ENUM ('success', 'failure', 'unauthorized');

-- ============================================================================
-- Utility Functions
-- ============================================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION emr.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.update_updated_at_column() IS 'Automatically updates the updated_at timestamp on row modification';

-- ============================================================================
-- End of Schema Creation Script
-- ============================================================================
