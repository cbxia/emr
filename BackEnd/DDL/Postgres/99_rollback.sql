-- ============================================================================
-- EMR Database Rollback Script (PostgreSQL)
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Rollback/cleanup script for complete database removal
-- Target: PostgreSQL 18+
-- 
-- WARNING: This script will permanently delete ALL data in the EMR database!
--          This action is IRREVERSIBLE. Use with extreme caution!
--          Only execute this script in development/testing environments.
-- ============================================================================

-- Confirm database connection
\c emr_db

-- ============================================================================
-- WARNING MESSAGES
-- ============================================================================

DO $$
BEGIN
    RAISE NOTICE '========================================================================';
    RAISE NOTICE 'EMR DATABASE ROLLBACK SCRIPT';
    RAISE NOTICE '========================================================================';
    RAISE NOTICE 'WARNING: This script will PERMANENTLY DELETE all data in the EMR system!';
    RAISE NOTICE 'This includes:';
    RAISE NOTICE '  - All patient records and clinical data';
    RAISE NOTICE '  - All appointments, encounters, and diagnoses';
    RAISE NOTICE '  - All prescriptions and medication records';
    RAISE NOTICE '  - All user accounts and audit logs';
    RAISE NOTICE '  - All reference data and lookup tables';
    RAISE NOTICE '';
    RAISE NOTICE 'THIS ACTION CANNOT BE UNDONE!';
    RAISE NOTICE '========================================================================';
    RAISE NOTICE 'Waiting 5 seconds before proceeding...';
    PERFORM pg_sleep(5);
END $$;

-- ============================================================================
-- STEP 1: DROP FUNCTIONS AND PROCEDURES
-- ============================================================================

\echo 'Dropping stored procedures and functions...'

-- Drop reporting functions
DROP FUNCTION IF EXISTS emr.sp_get_diagnosis_trends(DATE, DATE, INTEGER) CASCADE;
DROP FUNCTION IF EXISTS emr.sp_get_provider_appointment_stats(BIGINT, DATE, DATE) CASCADE;

-- Drop encounter functions
DROP FUNCTION IF EXISTS emr.sp_get_patient_clinical_summary(BIGINT) CASCADE;

-- Drop appointment functions
DROP FUNCTION IF EXISTS emr.sp_schedule_appointment(BIGINT, BIGINT, DATE, TIME, INTEGER, VARCHAR, TEXT, BIGINT) CASCADE;
DROP FUNCTION IF EXISTS emr.sp_check_provider_availability(BIGINT, DATE, TIME, INTEGER) CASCADE;

-- Drop medication safety functions
DROP FUNCTION IF EXISTS emr.sp_create_prescription(BIGINT, BIGINT, VARCHAR, VARCHAR, VARCHAR, emr.route_type, DATE, DATE, INTEGER, INTEGER, TEXT, BIGINT, BIGINT) CASCADE;
DROP FUNCTION IF EXISTS emr.sp_check_medication_allergy(BIGINT, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS emr.sp_check_drug_interactions(BIGINT, BIGINT) CASCADE;

-- Drop patient management functions
DROP FUNCTION IF EXISTS emr.sp_create_patient(VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, emr.gender_type, emr.blood_type, BYTEA, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, BIGINT, BIGINT) CASCADE;

-- Drop utility functions
DROP FUNCTION IF EXISTS emr.sp_soft_delete_patient(BIGINT, BIGINT, TEXT) CASCADE;
DROP FUNCTION IF EXISTS emr.fn_calculate_age_at_date(DATE, DATE) CASCADE;
DROP FUNCTION IF EXISTS emr.user_has_patient_access(BIGINT, BIGINT) CASCADE;
DROP FUNCTION IF EXISTS emr.refresh_materialized_views() CASCADE;

-- Drop trigger functions
DROP FUNCTION IF EXISTS emr.update_updated_at_column() CASCADE;

-- ============================================================================
-- STEP 2: DROP MATERIALIZED VIEWS
-- ============================================================================

\echo 'Dropping materialized views...'

DROP MATERIALIZED VIEW IF EXISTS emr.mv_dashboard_statistics CASCADE;

-- ============================================================================
-- STEP 3: DROP VIEWS
-- ============================================================================

\echo 'Dropping views...'

-- Security and audit views
DROP VIEW IF EXISTS emr.vw_failed_login_attempts CASCADE;
DROP VIEW IF EXISTS emr.vw_phi_access_audit CASCADE;
DROP VIEW IF EXISTS emr.vw_audit_recent_activity CASCADE;
DROP VIEW IF EXISTS emr.vw_users_with_roles CASCADE;

-- Reporting views
DROP VIEW IF EXISTS emr.vw_provider_no_show_rates CASCADE;
DROP VIEW IF EXISTS emr.vw_diagnosis_frequency CASCADE;
DROP VIEW IF EXISTS emr.vw_provider_productivity CASCADE;
DROP VIEW IF EXISTS emr.vw_patient_visit_statistics CASCADE;

-- Medication views
DROP VIEW IF EXISTS emr.vw_prescriptions_expiring_soon CASCADE;
DROP VIEW IF EXISTS emr.vw_prescriptions_refill_needed CASCADE;

-- Encounter and clinical views
DROP VIEW IF EXISTS emr.vw_unsigned_encounters CASCADE;
DROP VIEW IF EXISTS emr.vw_patient_encounter_history CASCADE;
DROP VIEW IF EXISTS emr.vw_recent_encounters CASCADE;

-- Appointment views
DROP VIEW IF EXISTS emr.vw_appointments_upcoming CASCADE;
DROP VIEW IF EXISTS emr.vw_provider_schedule CASCADE;
DROP VIEW IF EXISTS emr.vw_appointments_today CASCADE;

-- Patient views
DROP VIEW IF EXISTS emr.vw_patient_active_diagnoses CASCADE;
DROP VIEW IF EXISTS emr.vw_patient_current_medications CASCADE;
DROP VIEW IF EXISTS emr.vw_patient_active_allergies CASCADE;
DROP VIEW IF EXISTS emr.vw_patient_summary CASCADE;

-- ============================================================================
-- STEP 4: DISABLE ROW LEVEL SECURITY
-- ============================================================================

\echo 'Disabling row level security...'

ALTER TABLE IF EXISTS emr.patients DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS emr.patient_allergies DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS emr.patient_medical_history DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS emr.patient_vital_signs DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS emr.encounters DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS emr.diagnoses DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS emr.procedures DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS emr.clinical_notes DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS emr.prescriptions DISABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS emr.medication_administrations DISABLE ROW LEVEL SECURITY;

-- ============================================================================
-- STEP 5: DROP POLICIES
-- ============================================================================

\echo 'Dropping row level security policies...'

DROP POLICY IF EXISTS patient_access_policy ON emr.patients CASCADE;
DROP POLICY IF EXISTS patient_allergies_access_policy ON emr.patient_allergies CASCADE;
DROP POLICY IF EXISTS patient_medical_history_access_policy ON emr.patient_medical_history CASCADE;
DROP POLICY IF EXISTS patient_vital_signs_access_policy ON emr.patient_vital_signs CASCADE;
DROP POLICY IF EXISTS encounters_access_policy ON emr.encounters CASCADE;
DROP POLICY IF EXISTS diagnoses_access_policy ON emr.diagnoses CASCADE;
DROP POLICY IF EXISTS procedures_access_policy ON emr.procedures CASCADE;
DROP POLICY IF EXISTS clinical_notes_access_policy ON emr.clinical_notes CASCADE;
DROP POLICY IF EXISTS prescriptions_access_policy ON emr.prescriptions CASCADE;
DROP POLICY IF EXISTS medication_administrations_access_policy ON emr.medication_administrations CASCADE;

-- ============================================================================
-- STEP 6: DROP CONSTRAINTS
-- ============================================================================

\echo 'Dropping constraints...'

-- Drop exclusion constraints
ALTER TABLE IF EXISTS emr.appointments DROP CONSTRAINT IF EXISTS prevent_appointment_overlap CASCADE;

-- Drop foreign key constraints (in reverse dependency order)
ALTER TABLE IF EXISTS emr.medication_administrations DROP CONSTRAINT IF EXISTS fk_medication_administrations_prescription CASCADE;
ALTER TABLE IF EXISTS emr.medication_administrations DROP CONSTRAINT IF EXISTS fk_medication_administrations_medication CASCADE;
ALTER TABLE IF EXISTS emr.medication_administrations DROP CONSTRAINT IF EXISTS fk_medication_administrations_patient CASCADE;
ALTER TABLE IF EXISTS emr.medication_administrations DROP CONSTRAINT IF EXISTS fk_medication_administrations_administered_by CASCADE;

ALTER TABLE IF EXISTS emr.drug_interactions DROP CONSTRAINT IF EXISTS fk_drug_interactions_medication1 CASCADE;
ALTER TABLE IF EXISTS emr.drug_interactions DROP CONSTRAINT IF EXISTS fk_drug_interactions_medication2 CASCADE;

ALTER TABLE IF EXISTS emr.prescriptions DROP CONSTRAINT IF EXISTS fk_prescriptions_patient CASCADE;
ALTER TABLE IF EXISTS emr.prescriptions DROP CONSTRAINT IF EXISTS fk_prescriptions_medication CASCADE;
ALTER TABLE IF EXISTS emr.prescriptions DROP CONSTRAINT IF EXISTS fk_prescriptions_prescribed_by CASCADE;
ALTER TABLE IF EXISTS emr.prescriptions DROP CONSTRAINT IF EXISTS fk_prescriptions_encounter CASCADE;

ALTER TABLE IF EXISTS emr.clinical_notes DROP CONSTRAINT IF EXISTS fk_clinical_notes_encounter CASCADE;
ALTER TABLE IF EXISTS emr.clinical_notes DROP CONSTRAINT IF EXISTS fk_clinical_notes_author CASCADE;

ALTER TABLE IF EXISTS emr.procedures DROP CONSTRAINT IF EXISTS fk_procedures_patient CASCADE;
ALTER TABLE IF EXISTS emr.procedures DROP CONSTRAINT IF EXISTS fk_procedures_encounter CASCADE;
ALTER TABLE IF EXISTS emr.procedures DROP CONSTRAINT IF EXISTS fk_procedures_performed_by CASCADE;
ALTER TABLE IF EXISTS emr.procedures DROP CONSTRAINT IF EXISTS fk_procedures_cpt_code CASCADE;

ALTER TABLE IF EXISTS emr.diagnoses DROP CONSTRAINT IF EXISTS fk_diagnoses_patient CASCADE;
ALTER TABLE IF EXISTS emr.diagnoses DROP CONSTRAINT IF EXISTS fk_diagnoses_encounter CASCADE;
ALTER TABLE IF EXISTS emr.diagnoses DROP CONSTRAINT IF EXISTS fk_diagnoses_diagnosed_by CASCADE;

ALTER TABLE IF EXISTS emr.encounters DROP CONSTRAINT IF EXISTS fk_encounters_patient CASCADE;
ALTER TABLE IF EXISTS emr.encounters DROP CONSTRAINT IF EXISTS fk_encounters_provider CASCADE;
ALTER TABLE IF EXISTS emr.encounters DROP CONSTRAINT IF EXISTS fk_encounters_signed_by CASCADE;
ALTER TABLE IF EXISTS emr.encounters DROP CONSTRAINT IF EXISTS fk_encounters_appointment CASCADE;

ALTER TABLE IF EXISTS emr.appointments DROP CONSTRAINT IF EXISTS fk_appointments_patient CASCADE;
ALTER TABLE IF EXISTS emr.appointments DROP CONSTRAINT IF EXISTS fk_appointments_provider CASCADE;

ALTER TABLE IF EXISTS emr.patient_vital_signs DROP CONSTRAINT IF EXISTS fk_patient_vital_signs_patient CASCADE;
ALTER TABLE IF EXISTS emr.patient_vital_signs DROP CONSTRAINT IF EXISTS fk_patient_vital_signs_recorded_by CASCADE;

ALTER TABLE IF EXISTS emr.patient_medical_history DROP CONSTRAINT IF EXISTS fk_patient_medical_history_patient CASCADE;

ALTER TABLE IF EXISTS emr.patient_allergies DROP CONSTRAINT IF EXISTS fk_patient_allergies_patient CASCADE;

ALTER TABLE IF EXISTS emr.patients DROP CONSTRAINT IF EXISTS fk_patients_primary_care_physician CASCADE;

ALTER TABLE IF EXISTS emr.audit_log DROP CONSTRAINT IF EXISTS fk_audit_log_user CASCADE;
ALTER TABLE IF EXISTS emr.audit_log DROP CONSTRAINT IF EXISTS fk_audit_log_patient CASCADE;

ALTER TABLE IF EXISTS emr.user_roles DROP CONSTRAINT IF EXISTS fk_user_roles_user CASCADE;
ALTER TABLE IF EXISTS emr.user_roles DROP CONSTRAINT IF EXISTS fk_user_roles_role CASCADE;

ALTER TABLE IF EXISTS emr.role_permissions DROP CONSTRAINT IF EXISTS fk_role_permissions_role CASCADE;
ALTER TABLE IF EXISTS emr.role_permissions DROP CONSTRAINT IF EXISTS fk_role_permissions_permission CASCADE;

-- ============================================================================
-- STEP 7: DROP INDEXES
-- ============================================================================

\echo 'Dropping indexes...'

-- This will be comprehensive - dropping all custom indexes
-- Note: Indexes on primary keys and unique constraints will be dropped with the tables

DROP INDEX IF EXISTS emr.idx_audit_log_action_resource CASCADE;
DROP INDEX IF EXISTS emr.idx_audit_log_resource CASCADE;
DROP INDEX IF EXISTS emr.idx_audit_log_status CASCADE;
DROP INDEX IF EXISTS emr.idx_audit_log_created_brin CASCADE;
DROP INDEX IF EXISTS emr.idx_audit_log_patient_created CASCADE;
DROP INDEX IF EXISTS emr.idx_audit_log_user_created CASCADE;
DROP INDEX IF EXISTS emr.idx_medication_administrations_administered_brin CASCADE;
DROP INDEX IF EXISTS emr.idx_medication_administrations_administered_by CASCADE;
DROP INDEX IF EXISTS emr.idx_medication_administrations_medication CASCADE;
DROP INDEX IF EXISTS emr.idx_medication_administrations_prescription CASCADE;
DROP INDEX IF EXISTS emr.idx_medication_administrations_patient_administered CASCADE;
DROP INDEX IF EXISTS emr.idx_drug_interactions_severity CASCADE;
DROP INDEX IF EXISTS emr.idx_drug_interactions_medication1 CASCADE;
DROP INDEX IF EXISTS emr.idx_drug_interactions_medication2 CASCADE;
DROP INDEX IF EXISTS emr.idx_prescriptions_end_date CASCADE;
DROP INDEX IF EXISTS emr.idx_prescriptions_status CASCADE;
DROP INDEX IF EXISTS emr.idx_prescriptions_refills CASCADE;
DROP INDEX IF EXISTS emr.idx_prescriptions_encounter CASCADE;
DROP INDEX IF EXISTS emr.idx_prescriptions_prescribed_by CASCADE;
DROP INDEX IF EXISTS emr.idx_prescriptions_medication_name_gin CASCADE;
DROP INDEX IF EXISTS emr.idx_prescriptions_medication CASCADE;
DROP INDEX IF EXISTS emr.idx_prescriptions_patient_status CASCADE;
DROP INDEX IF EXISTS emr.idx_medications_name_trgm CASCADE;
DROP INDEX IF EXISTS emr.idx_medications_generic_name_trgm CASCADE;
DROP INDEX IF EXISTS emr.idx_medications_drug_class CASCADE;
DROP INDEX IF EXISTS emr.idx_medications_controlled CASCADE;
DROP INDEX IF EXISTS emr.idx_cpt_codes_category CASCADE;
DROP INDEX IF EXISTS emr.idx_cpt_codes_description_gin CASCADE;
DROP INDEX IF EXISTS emr.idx_icd_codes_category CASCADE;
DROP INDEX IF EXISTS emr.idx_icd_codes_description_gin CASCADE;
DROP INDEX IF EXISTS emr.idx_clinical_notes_note_text_gin CASCADE;
DROP INDEX IF EXISTS emr.idx_clinical_notes_note_type CASCADE;
DROP INDEX IF EXISTS emr.idx_clinical_notes_encounter_author CASCADE;
DROP INDEX IF EXISTS emr.idx_procedures_performed_date_brin CASCADE;
DROP INDEX IF EXISTS emr.idx_procedures_cpt_code CASCADE;
DROP INDEX IF EXISTS emr.idx_procedures_performed_by CASCADE;
DROP INDEX IF EXISTS emr.idx_procedures_encounter CASCADE;
DROP INDEX IF EXISTS emr.idx_procedures_patient_performed CASCADE;
DROP INDEX IF EXISTS emr.idx_diagnoses_status CASCADE;
DROP INDEX IF EXISTS emr.idx_diagnoses_icd_code CASCADE;
DROP INDEX IF EXISTS emr.idx_diagnoses_diagnosed_by CASCADE;
DROP INDEX IF EXISTS emr.idx_diagnoses_encounter CASCADE;
DROP INDEX IF EXISTS emr.idx_diagnoses_patient_icd CASCADE;
DROP INDEX IF EXISTS emr.idx_encounters_signed_at CASCADE;
DROP INDEX IF EXISTS emr.idx_encounters_signed_by CASCADE;
DROP INDEX IF EXISTS emr.idx_encounters_status CASCADE;
DROP INDEX IF EXISTS emr.idx_encounters_encounter_type CASCADE;
DROP INDEX IF EXISTS emr.idx_encounters_appointment CASCADE;
DROP INDEX IF EXISTS emr.idx_encounters_provider CASCADE;
DROP INDEX IF EXISTS emr.idx_encounters_patient_date_brin CASCADE;
DROP INDEX IF EXISTS emr.idx_appointments_cancellation_reason CASCADE;
DROP INDEX IF EXISTS emr.idx_appointments_status CASCADE;
DROP INDEX IF EXISTS emr.idx_appointments_appointment_type CASCADE;
DROP INDEX IF EXISTS emr.idx_appointments_provider_date_time CASCADE;
DROP INDEX IF EXISTS emr.idx_appointments_patient_date_time CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_vital_signs_recorded_brin CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_vital_signs_recorded_by CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_vital_signs_patient_recorded CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_medical_history_diagnosis_date CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_medical_history_condition CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_medical_history_patient CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_allergies_allergen_trgm CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_allergies_severity CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_allergies_allergen_type CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_allergies_active CASCADE;
DROP INDEX IF EXISTS emr.idx_patient_allergies_patient CASCADE;
DROP INDEX IF EXISTS emr.idx_patients_npi_number CASCADE;
DROP INDEX IF EXISTS emr.idx_patients_phone CASCADE;
DROP INDEX IF EXISTS emr.idx_patients_email CASCADE;
DROP INDEX IF EXISTS emr.idx_patients_zip_code CASCADE;
DROP INDEX IF EXISTS emr.idx_patients_state CASCADE;
DROP INDEX IF EXISTS emr.idx_patients_date_of_birth CASCADE;
DROP INDEX IF EXISTS emr.idx_patients_primary_care_physician CASCADE;
DROP INDEX IF EXISTS emr.idx_patients_name CASCADE;
DROP INDEX IF EXISTS emr.idx_patients_active CASCADE;
DROP INDEX IF EXISTS emr.idx_users_npi_number CASCADE;
DROP INDEX IF EXISTS emr.idx_users_specialty CASCADE;
DROP INDEX IF EXISTS emr.idx_users_active CASCADE;
DROP INDEX IF EXISTS emr.idx_permissions_resource_action CASCADE;

-- ============================================================================
-- STEP 8: DROP TRIGGERS
-- ============================================================================

\echo 'Dropping triggers...'

DROP TRIGGER IF EXISTS update_medication_administrations_updated_at ON emr.medication_administrations CASCADE;
DROP TRIGGER IF EXISTS update_prescriptions_updated_at ON emr.prescriptions CASCADE;
DROP TRIGGER IF EXISTS update_medications_updated_at ON emr.medications CASCADE;
DROP TRIGGER IF EXISTS update_procedures_updated_at ON emr.procedures CASCADE;
DROP TRIGGER IF EXISTS update_diagnoses_updated_at ON emr.diagnoses CASCADE;
DROP TRIGGER IF EXISTS update_encounters_updated_at ON emr.encounters CASCADE;
DROP TRIGGER IF EXISTS update_appointments_updated_at ON emr.appointments CASCADE;
DROP TRIGGER IF EXISTS update_patient_vital_signs_updated_at ON emr.patient_vital_signs CASCADE;
DROP TRIGGER IF EXISTS update_patient_allergies_updated_at ON emr.patient_allergies CASCADE;
DROP TRIGGER IF EXISTS update_patients_updated_at ON emr.patients CASCADE;
DROP TRIGGER IF EXISTS update_users_updated_at ON emr.users CASCADE;

-- ============================================================================
-- STEP 9: DROP TABLES (in reverse dependency order)
-- ============================================================================

\echo 'Dropping tables...'

DROP TABLE IF EXISTS emr.schema_migrations CASCADE;
DROP TABLE IF EXISTS emr.audit_log CASCADE;
DROP TABLE IF EXISTS emr.medication_administrations CASCADE;
DROP TABLE IF EXISTS emr.drug_interactions CASCADE;
DROP TABLE IF EXISTS emr.prescriptions CASCADE;
DROP TABLE IF EXISTS emr.medications CASCADE;
DROP TABLE IF EXISTS emr.clinical_notes CASCADE;
DROP TABLE IF EXISTS emr.procedures CASCADE;
DROP TABLE IF EXISTS emr.cpt_codes CASCADE;
DROP TABLE IF EXISTS emr.diagnoses CASCADE;
DROP TABLE IF EXISTS emr.icd_codes CASCADE;
DROP TABLE IF EXISTS emr.encounters CASCADE;
DROP TABLE IF EXISTS emr.appointments CASCADE;
DROP TABLE IF EXISTS emr.patient_vital_signs CASCADE;
DROP TABLE IF EXISTS emr.patient_medical_history CASCADE;
DROP TABLE IF EXISTS emr.patient_allergies CASCADE;
DROP TABLE IF EXISTS emr.patients CASCADE;
DROP TABLE IF EXISTS emr.user_roles CASCADE;
DROP TABLE IF EXISTS emr.role_permissions CASCADE;
DROP TABLE IF EXISTS emr.permissions CASCADE;
DROP TABLE IF EXISTS emr.roles CASCADE;
DROP TABLE IF EXISTS emr.users CASCADE;

-- ============================================================================
-- STEP 10: DROP CUSTOM TYPES
-- ============================================================================

\echo 'Dropping custom types...'

DROP TYPE IF EXISTS emr.route_type CASCADE;
DROP TYPE IF EXISTS emr.frequency_type CASCADE;
DROP TYPE IF EXISTS emr.severity_type CASCADE;
DROP TYPE IF EXISTS emr.prescription_status_type CASCADE;
DROP TYPE IF EXISTS emr.medication_administration_status_type CASCADE;
DROP TYPE IF EXISTS emr.note_type CASCADE;
DROP TYPE IF EXISTS emr.encounter_status_type CASCADE;
DROP TYPE IF EXISTS emr.encounter_type CASCADE;
DROP TYPE IF EXISTS emr.appointment_status_type CASCADE;
DROP TYPE IF EXISTS emr.diagnosis_status_type CASCADE;
DROP TYPE IF EXISTS emr.diagnosis_type CASCADE;
DROP TYPE IF EXISTS emr.allergen_type CASCADE;
DROP TYPE IF EXISTS emr.blood_type CASCADE;
DROP TYPE IF EXISTS emr.gender_type CASCADE;

-- ============================================================================
-- STEP 11: DROP EXTENSIONS
-- ============================================================================

\echo 'Dropping extensions...'

DROP EXTENSION IF EXISTS btree_gist CASCADE;
DROP EXTENSION IF EXISTS pg_trgm CASCADE;
DROP EXTENSION IF EXISTS pgcrypto CASCADE;
DROP EXTENSION IF EXISTS "uuid-ossp" CASCADE;

-- ============================================================================
-- STEP 12: DROP SCHEMA
-- ============================================================================

\echo 'Dropping schema...'

DROP SCHEMA IF EXISTS emr CASCADE;

-- ============================================================================
-- STEP 13: DROP DATABASE (requires connection to a different database)
-- ============================================================================

\echo 'To drop the database, connect to a different database (e.g., postgres) and run:'
\echo '  DROP DATABASE IF EXISTS emr_db;'

\c postgres

\echo 'Dropping database...'

DROP DATABASE IF EXISTS emr_db;

-- ============================================================================
-- COMPLETION MESSAGE
-- ============================================================================

DO $$
BEGIN
    RAISE NOTICE '========================================================================';
    RAISE NOTICE 'EMR DATABASE ROLLBACK COMPLETED';
    RAISE NOTICE '========================================================================';
    RAISE NOTICE 'All EMR database objects have been permanently removed.';
    RAISE NOTICE 'This includes:';
    RAISE NOTICE '  ✓ Database emr_db';
    RAISE NOTICE '  ✓ Schema emr';
    RAISE NOTICE '  ✓ All tables and data';
    RAISE NOTICE '  ✓ All functions and procedures';
    RAISE NOTICE '  ✓ All views and materialized views';
    RAISE NOTICE '  ✓ All indexes and constraints';
    RAISE NOTICE '  ✓ All custom types';
    RAISE NOTICE '  ✓ All extensions';
    RAISE NOTICE '';
    RAISE NOTICE 'To recreate the database, run the DDL scripts in order:';
    RAISE NOTICE '  1. 01_create_schema.sql';
    RAISE NOTICE '  2. 02_create_tables.sql';
    RAISE NOTICE '  3. 03_create_indexes.sql';
    RAISE NOTICE '  4. 04_create_constraints.sql';
    RAISE NOTICE '  5. 05_create_views.sql';
    RAISE NOTICE '  6. 06_seed_reference_data.sql';
    RAISE NOTICE '  7. 07_create_stored_procedures.sql';
    RAISE NOTICE '========================================================================';
END $$;

-- ============================================================================
-- End of Rollback Script
-- ============================================================================
