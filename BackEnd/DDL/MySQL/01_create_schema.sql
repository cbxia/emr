-- ============================================================================
-- EMR Database Schema Creation Script
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates the EMR database and schema structure
-- ============================================================================

-- Drop database if exists (CAUTION: Use only in development)
-- DROP DATABASE IF EXISTS emr_db;

-- Create database with UTF-8 character set for international support
CREATE DATABASE IF NOT EXISTS emr_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

-- Use the database
USE emr_db;

-- ============================================================================
-- Schema Version Tracking
-- ============================================================================
CREATE TABLE IF NOT EXISTS schema_migrations (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    version VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255) NOT NULL,
    script_name VARCHAR(100) NOT NULL,
    executed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    execution_time_ms INT,
    status ENUM('success', 'failed', 'rolled_back') NOT NULL DEFAULT 'success',
    INDEX idx_schema_migrations_version (version),
    INDEX idx_schema_migrations_executed_at (executed_at)
) ENGINE=InnoDB COMMENT='Tracks database schema migration history';

-- Insert initial migration record
INSERT INTO schema_migrations (version, description, script_name, execution_time_ms, status)
VALUES ('1.0.0', 'Initial schema creation', '01_create_schema.sql', 0, 'success')
ON DUPLICATE KEY UPDATE executed_at = CURRENT_TIMESTAMP;

-- ============================================================================
-- Database Configuration Settings
-- ============================================================================
-- Set timezone to UTC for consistency
SET time_zone = '+00:00';

-- Ensure strict SQL mode for data integrity
SET sql_mode = 'STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- ============================================================================
-- End of Schema Creation Script
-- ============================================================================
