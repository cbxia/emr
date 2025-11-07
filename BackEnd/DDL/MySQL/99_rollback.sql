-- ============================================================================
-- EMR Database Rollback Script
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Rollback scripts to undo database changes
-- WARNING: Use with extreme caution - this will delete data!
-- ============================================================================

USE emr_db;

-- ============================================================================
-- INSTRUCTIONS FOR USE
-- ============================================================================
-- This script provides rollback functionality for each migration script.
-- Uncomment ONLY the section you need to rollback.
-- Always backup your database before running any rollback operations!
-- ============================================================================

-- ============================================================================
-- ROLLBACK 07: Drop Stored Procedures
-- ============================================================================
/*
DROP PROCEDURE IF EXISTS sp_create_patient;
DROP PROCEDURE IF EXISTS sp_get_patient_summary;
DROP PROCEDURE IF EXISTS sp_check_drug_interactions;
DROP PROCEDURE IF EXISTS sp_check_medication_allergy;
DROP PROCEDURE IF EXISTS sp_create_prescription;
DROP PROCEDURE IF EXISTS sp_check_provider_availability;
DROP PROCEDURE IF EXISTS sp_schedule_appointment;
DROP PROCEDURE IF EXISTS sp_get_visit_statistics;
DROP PROCEDURE IF EXISTS sp_get_appointment_statistics;
DROP PROCEDURE IF EXISTS sp_log_audit;
DROP PROCEDURE IF EXISTS sp_get_user_activity;

DELETE FROM schema_migrations WHERE version = '1.0.2';
*/

-- ============================================================================
-- ROLLBACK 06: Remove Seed Data
-- ============================================================================
/*
-- Remove default admin user roles
DELETE FROM user_roles WHERE user_id = (SELECT id FROM users WHERE username = 'admin');

-- Remove default admin user
DELETE FROM users WHERE username = 'admin';

-- Remove sample drug interactions
DELETE FROM drug_interactions;

-- Remove sample medications
DELETE FROM medications;

-- Remove sample CPT codes
DELETE FROM cpt_codes;

-- Remove sample ICD codes
DELETE FROM icd_codes;

-- Remove role permissions mappings
DELETE FROM role_permissions;

-- Remove permissions
DELETE FROM permissions;

-- Remove roles
DELETE FROM roles;

DELETE FROM schema_migrations WHERE version = '1.0.1';
*/

-- ============================================================================
-- ROLLBACK 05: Drop Views
-- ============================================================================
/*
DROP VIEW IF EXISTS vw_phi_access_audit;
DROP VIEW IF EXISTS vw_audit_recent_activity;
DROP VIEW IF EXISTS vw_users_with_roles;
DROP VIEW IF EXISTS vw_diagnosis_frequency;
DROP VIEW IF EXISTS vw_provider_productivity;
DROP VIEW IF EXISTS vw_patient_visit_statistics;
DROP VIEW IF EXISTS vw_prescriptions_expiring_soon;
DROP VIEW IF EXISTS vw_prescriptions_refill_needed;
DROP VIEW IF EXISTS vw_patient_encounter_history;
DROP VIEW IF EXISTS vw_recent_encounters;
DROP VIEW IF EXISTS vw_appointments_upcoming;
DROP VIEW IF EXISTS vw_provider_schedule;
DROP VIEW IF EXISTS vw_appointments_today;
DROP VIEW IF EXISTS vw_patient_active_diagnoses;
DROP VIEW IF EXISTS vw_patient_current_medications;
DROP VIEW IF EXISTS vw_patient_active_allergies;
DROP VIEW IF EXISTS vw_patient_summary;
*/

-- ============================================================================
-- ROLLBACK 04: Drop Foreign Key Constraints
-- ============================================================================
/*
-- Audit log constraints
ALTER TABLE audit_log DROP FOREIGN KEY IF EXISTS fk_audit_log_user;
ALTER TABLE audit_log DROP FOREIGN KEY IF EXISTS fk_audit_log_patient;

-- Drug interactions constraints
ALTER TABLE drug_interactions DROP FOREIGN KEY IF EXISTS fk_drug_interactions_medication_1;
ALTER TABLE drug_interactions DROP FOREIGN KEY IF EXISTS fk_drug_interactions_medication_2;

-- Medication administrations constraints
ALTER TABLE medication_administrations DROP FOREIGN KEY IF EXISTS fk_medication_admin_prescription;
ALTER TABLE medication_administrations DROP FOREIGN KEY IF EXISTS fk_medication_admin_patient;
ALTER TABLE medication_administrations DROP FOREIGN KEY IF EXISTS fk_medication_admin_administered_by;

-- Prescriptions constraints
ALTER TABLE prescriptions DROP FOREIGN KEY IF EXISTS fk_prescriptions_patient;
ALTER TABLE prescriptions DROP FOREIGN KEY IF EXISTS fk_prescriptions_encounter;
ALTER TABLE prescriptions DROP FOREIGN KEY IF EXISTS fk_prescriptions_medication;
ALTER TABLE prescriptions DROP FOREIGN KEY IF EXISTS fk_prescriptions_prescribed_by;
ALTER TABLE prescriptions DROP FOREIGN KEY IF EXISTS fk_prescriptions_created_by;
ALTER TABLE prescriptions DROP FOREIGN KEY IF EXISTS fk_prescriptions_updated_by;

-- Clinical notes constraints
ALTER TABLE clinical_notes DROP FOREIGN KEY IF EXISTS fk_clinical_notes_encounter;
ALTER TABLE clinical_notes DROP FOREIGN KEY IF EXISTS fk_clinical_notes_patient;
ALTER TABLE clinical_notes DROP FOREIGN KEY IF EXISTS fk_clinical_notes_author;
ALTER TABLE clinical_notes DROP FOREIGN KEY IF EXISTS fk_clinical_notes_cosigned_by;
ALTER TABLE clinical_notes DROP FOREIGN KEY IF EXISTS fk_clinical_notes_parent_note;

-- Procedures constraints
ALTER TABLE procedures DROP FOREIGN KEY IF EXISTS fk_procedures_encounter;
ALTER TABLE procedures DROP FOREIGN KEY IF EXISTS fk_procedures_patient;
ALTER TABLE procedures DROP FOREIGN KEY IF EXISTS fk_procedures_cpt_code;
ALTER TABLE procedures DROP FOREIGN KEY IF EXISTS fk_procedures_performed_by;
ALTER TABLE procedures DROP FOREIGN KEY IF EXISTS fk_procedures_created_by;
ALTER TABLE procedures DROP FOREIGN KEY IF EXISTS fk_procedures_updated_by;

-- Diagnoses constraints
ALTER TABLE diagnoses DROP FOREIGN KEY IF EXISTS fk_diagnoses_encounter;
ALTER TABLE diagnoses DROP FOREIGN KEY IF EXISTS fk_diagnoses_patient;
ALTER TABLE diagnoses DROP FOREIGN KEY IF EXISTS fk_diagnoses_icd_code;
ALTER TABLE diagnoses DROP FOREIGN KEY IF EXISTS fk_diagnoses_created_by;
ALTER TABLE diagnoses DROP FOREIGN KEY IF EXISTS fk_diagnoses_updated_by;

-- Encounters constraints
ALTER TABLE encounters DROP FOREIGN KEY IF EXISTS fk_encounters_patient;
ALTER TABLE encounters DROP FOREIGN KEY IF EXISTS fk_encounters_provider;
ALTER TABLE encounters DROP FOREIGN KEY IF EXISTS fk_encounters_appointment;
ALTER TABLE encounters DROP FOREIGN KEY IF EXISTS fk_encounters_signed_by;
ALTER TABLE encounters DROP FOREIGN KEY IF EXISTS fk_encounters_created_by;
ALTER TABLE encounters DROP FOREIGN KEY IF EXISTS fk_encounters_updated_by;

-- Appointments constraints
ALTER TABLE appointments DROP FOREIGN KEY IF EXISTS fk_appointments_patient;
ALTER TABLE appointments DROP FOREIGN KEY IF EXISTS fk_appointments_provider;
ALTER TABLE appointments DROP FOREIGN KEY IF EXISTS fk_appointments_created_by;
ALTER TABLE appointments DROP FOREIGN KEY IF EXISTS fk_appointments_updated_by;
ALTER TABLE appointments DROP FOREIGN KEY IF EXISTS fk_appointments_cancelled_by;

-- Patient vital signs constraints
ALTER TABLE patient_vital_signs DROP FOREIGN KEY IF EXISTS fk_patient_vital_signs_patient;
ALTER TABLE patient_vital_signs DROP FOREIGN KEY IF EXISTS fk_patient_vital_signs_encounter;
ALTER TABLE patient_vital_signs DROP FOREIGN KEY IF EXISTS fk_patient_vital_signs_recorded_by;

-- Patient allergies constraints
ALTER TABLE patient_allergies DROP FOREIGN KEY IF EXISTS fk_patient_allergies_patient;
ALTER TABLE patient_allergies DROP FOREIGN KEY IF EXISTS fk_patient_allergies_created_by;
ALTER TABLE patient_allergies DROP FOREIGN KEY IF EXISTS fk_patient_allergies_updated_by;

-- Patient medical history constraints
ALTER TABLE patient_medical_history DROP FOREIGN KEY IF EXISTS fk_patient_medical_history_patient;
ALTER TABLE patient_medical_history DROP FOREIGN KEY IF EXISTS fk_patient_medical_history_created_by;
ALTER TABLE patient_medical_history DROP FOREIGN KEY IF EXISTS fk_patient_medical_history_updated_by;

-- Patients constraints
ALTER TABLE patients DROP FOREIGN KEY IF EXISTS fk_patients_primary_physician;
ALTER TABLE patients DROP FOREIGN KEY IF EXISTS fk_patients_created_by;
ALTER TABLE patients DROP FOREIGN KEY IF EXISTS fk_patients_updated_by;

-- Roles constraints
ALTER TABLE roles DROP FOREIGN KEY IF EXISTS fk_roles_created_by;
ALTER TABLE roles DROP FOREIGN KEY IF EXISTS fk_roles_updated_by;

-- Users constraints
ALTER TABLE users DROP FOREIGN KEY IF EXISTS fk_users_created_by;
ALTER TABLE users DROP FOREIGN KEY IF EXISTS fk_users_updated_by;

-- Role permissions constraints
ALTER TABLE role_permissions DROP FOREIGN KEY IF EXISTS fk_role_permissions_role;
ALTER TABLE role_permissions DROP FOREIGN KEY IF EXISTS fk_role_permissions_permission;
ALTER TABLE role_permissions DROP FOREIGN KEY IF EXISTS fk_role_permissions_created_by;

-- User roles constraints
ALTER TABLE user_roles DROP FOREIGN KEY IF EXISTS fk_user_roles_user;
ALTER TABLE user_roles DROP FOREIGN KEY IF EXISTS fk_user_roles_role;
ALTER TABLE user_roles DROP FOREIGN KEY IF EXISTS fk_user_roles_assigned_by;

-- Drop check constraints
ALTER TABLE prescriptions DROP CHECK IF EXISTS chk_prescriptions_date_range;
ALTER TABLE prescriptions DROP CHECK IF EXISTS chk_prescriptions_refills;
ALTER TABLE patient_vital_signs DROP CHECK IF EXISTS chk_vital_signs_blood_pressure;
ALTER TABLE patient_medical_history DROP CHECK IF EXISTS chk_medical_history_dates;
ALTER TABLE appointments DROP CHECK IF EXISTS chk_appointments_valid_time;
*/

-- ============================================================================
-- ROLLBACK 03: Drop Indexes
-- ============================================================================
/*
-- Full-text indexes
DROP INDEX ft_idx_patients_name ON patients;
DROP INDEX ft_idx_encounters_plan ON encounters;
DROP INDEX ft_idx_encounters_assessment ON encounters;
DROP INDEX ft_idx_encounters_objective ON encounters;
DROP INDEX ft_idx_encounters_subjective ON encounters;
DROP INDEX ft_idx_clinical_notes_content ON clinical_notes;

-- Audit log indexes
DROP INDEX idx_audit_status_created ON audit_log;
DROP INDEX idx_audit_action_created ON audit_log;
DROP INDEX idx_audit_resource_created ON audit_log;
DROP INDEX idx_audit_patient_created ON audit_log;
DROP INDEX idx_audit_user_created ON audit_log;

-- Drug interactions indexes
DROP INDEX idx_drug_interactions_both_meds ON drug_interactions;
DROP INDEX idx_drug_interactions_severity ON drug_interactions;
DROP INDEX idx_drug_interactions_med2 ON drug_interactions;
DROP INDEX idx_drug_interactions_med1 ON drug_interactions;

-- Reference data indexes
DROP INDEX idx_cpt_codes_is_active ON cpt_codes;
DROP INDEX idx_cpt_codes_category ON cpt_codes;
DROP INDEX idx_cpt_codes_description ON cpt_codes;
DROP INDEX idx_cpt_codes_code ON cpt_codes;
DROP INDEX idx_icd_codes_is_active ON icd_codes;
DROP INDEX idx_icd_codes_category ON icd_codes;
DROP INDEX idx_icd_codes_description ON icd_codes;
DROP INDEX idx_icd_codes_code ON icd_codes;

-- Medication administration indexes
DROP INDEX idx_medication_admin_patient_date ON medication_administrations;
DROP INDEX idx_medication_admin_status ON medication_administrations;
DROP INDEX idx_medication_admin_administered_at ON medication_administrations;
DROP INDEX idx_medication_admin_administered_by ON medication_administrations;
DROP INDEX idx_medication_admin_patient_id ON medication_administrations;
DROP INDEX idx_medication_admin_prescription_id ON medication_administrations;

-- Prescription indexes
DROP INDEX idx_prescriptions_patient_date ON prescriptions;
DROP INDEX idx_prescriptions_patient_active ON prescriptions;
DROP INDEX idx_prescriptions_is_controlled ON prescriptions;
DROP INDEX idx_prescriptions_end_date ON prescriptions;
DROP INDEX idx_prescriptions_start_date ON prescriptions;
DROP INDEX idx_prescriptions_is_deleted ON prescriptions;
DROP INDEX idx_prescriptions_status ON prescriptions;
DROP INDEX idx_prescriptions_prescribed_date ON prescriptions;
DROP INDEX idx_prescriptions_prescribed_by ON prescriptions;
DROP INDEX idx_prescriptions_medication_id ON prescriptions;
DROP INDEX idx_prescriptions_encounter_id ON prescriptions;
DROP INDEX idx_prescriptions_patient_id ON prescriptions;

-- Medication indexes
DROP INDEX idx_medications_controlled_schedule ON medications;
DROP INDEX idx_medications_is_active ON medications;
DROP INDEX idx_medications_drug_class ON medications;
DROP INDEX idx_medications_brand_name ON medications;
DROP INDEX idx_medications_generic_name ON medications;
DROP INDEX idx_medications_ndc_code ON medications;

-- Clinical notes indexes
DROP INDEX idx_clinical_notes_patient_date ON clinical_notes;
DROP INDEX idx_clinical_notes_parent_note_id ON clinical_notes;
DROP INDEX idx_clinical_notes_note_date ON clinical_notes;
DROP INDEX idx_clinical_notes_note_type ON clinical_notes;
DROP INDEX idx_clinical_notes_author_id ON clinical_notes;
DROP INDEX idx_clinical_notes_patient_id ON clinical_notes;
DROP INDEX idx_clinical_notes_encounter_id ON clinical_notes;

-- Procedure indexes
DROP INDEX idx_procedures_patient_date ON procedures;
DROP INDEX idx_procedures_status ON procedures;
DROP INDEX idx_procedures_performed_date ON procedures;
DROP INDEX idx_procedures_performed_by ON procedures;
DROP INDEX idx_procedures_cpt_code ON procedures;
DROP INDEX idx_procedures_cpt_code_id ON procedures;
DROP INDEX idx_procedures_patient_id ON procedures;
DROP INDEX idx_procedures_encounter_id ON procedures;

-- Diagnoses indexes
DROP INDEX idx_diagnoses_patient_status ON diagnoses;
DROP INDEX idx_diagnoses_created_at ON diagnoses;
DROP INDEX idx_diagnoses_diagnosis_type ON diagnoses;
DROP INDEX idx_diagnoses_status ON diagnoses;
DROP INDEX idx_diagnoses_icd_code ON diagnoses;
DROP INDEX idx_diagnoses_icd_code_id ON diagnoses;
DROP INDEX idx_diagnoses_patient_id ON diagnoses;
DROP INDEX idx_diagnoses_encounter_id ON diagnoses;

-- Encounter indexes
DROP INDEX idx_encounters_provider_date ON encounters;
DROP INDEX idx_encounters_patient_date ON encounters;
DROP INDEX idx_encounters_created_at ON encounters;
DROP INDEX idx_encounters_status ON encounters;
DROP INDEX idx_encounters_encounter_date ON encounters;
DROP INDEX idx_encounters_appointment_id ON encounters;
DROP INDEX idx_encounters_provider_id ON encounters;
DROP INDEX idx_encounters_patient_id ON encounters;

-- Appointment indexes
DROP INDEX idx_appointments_date_time ON appointments;
DROP INDEX idx_appointments_patient_date ON appointments;
DROP INDEX idx_appointments_provider_date ON appointments;
DROP INDEX idx_appointments_created_at ON appointments;
DROP INDEX idx_appointments_status ON appointments;
DROP INDEX idx_appointments_date ON appointments;
DROP INDEX idx_appointments_provider_id ON appointments;
DROP INDEX idx_appointments_patient_id ON appointments;

-- Patient vital signs indexes
DROP INDEX idx_patient_vital_signs_patient_date ON patient_vital_signs;
DROP INDEX idx_patient_vital_signs_recorded_by ON patient_vital_signs;
DROP INDEX idx_patient_vital_signs_recorded_at ON patient_vital_signs;
DROP INDEX idx_patient_vital_signs_encounter_id ON patient_vital_signs;
DROP INDEX idx_patient_vital_signs_patient_id ON patient_vital_signs;

-- Patient allergies indexes
DROP INDEX idx_patient_allergies_patient_active ON patient_allergies;
DROP INDEX idx_patient_allergies_is_active ON patient_allergies;
DROP INDEX idx_patient_allergies_severity ON patient_allergies;
DROP INDEX idx_patient_allergies_allergen_type ON patient_allergies;
DROP INDEX idx_patient_allergies_patient_id ON patient_allergies;

-- Patient medical history indexes
DROP INDEX idx_patient_medical_history_condition ON patient_medical_history;
DROP INDEX idx_patient_medical_history_diagnosed_date ON patient_medical_history;
DROP INDEX idx_patient_medical_history_is_active ON patient_medical_history;
DROP INDEX idx_patient_medical_history_icd_code ON patient_medical_history;
DROP INDEX idx_patient_medical_history_patient_id ON patient_medical_history;

-- Patient indexes
DROP INDEX idx_patients_name_dob ON patients;
DROP INDEX idx_patients_name_composite ON patients;
DROP INDEX idx_patients_created_at ON patients;
DROP INDEX idx_patients_is_deleted ON patients;
DROP INDEX idx_patients_is_active ON patients;
DROP INDEX idx_patients_primary_physician ON patients;
DROP INDEX idx_patients_phone_mobile ON patients;
DROP INDEX idx_patients_email ON patients;
DROP INDEX idx_patients_dob ON patients;
DROP INDEX idx_patients_first_name ON patients;
DROP INDEX idx_patients_last_name ON patients;
DROP INDEX idx_patients_mrn ON patients;

-- User and role indexes
DROP INDEX idx_roles_is_active ON roles;
DROP INDEX idx_roles_name ON roles;
DROP INDEX idx_permissions_resource_action ON permissions;
DROP INDEX idx_permissions_action ON permissions;
DROP INDEX idx_permissions_resource ON permissions;
DROP INDEX idx_role_permissions_permission_id ON role_permissions;
DROP INDEX idx_role_permissions_role_id ON role_permissions;
DROP INDEX idx_user_roles_role_id ON user_roles;
DROP INDEX idx_user_roles_user_id ON user_roles;
DROP INDEX idx_users_created_at ON users;
DROP INDEX idx_users_is_deleted ON users;
DROP INDEX idx_users_is_active ON users;
DROP INDEX idx_users_npi_number ON users;
DROP INDEX idx_users_specialty ON users;
DROP INDEX idx_users_first_name ON users;
DROP INDEX idx_users_last_name ON users;
DROP INDEX idx_users_email ON users;
DROP INDEX idx_users_username ON users;
*/

-- ============================================================================
-- ROLLBACK 02: Drop All Tables
-- WARNING: This will delete ALL data!
-- ============================================================================
/*
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS audit_log;
DROP TABLE IF EXISTS drug_interactions;
DROP TABLE IF EXISTS cpt_codes;
DROP TABLE IF EXISTS icd_codes;
DROP TABLE IF EXISTS medication_administrations;
DROP TABLE IF EXISTS prescriptions;
DROP TABLE IF EXISTS medications;
DROP TABLE IF EXISTS clinical_notes;
DROP TABLE IF EXISTS procedures;
DROP TABLE IF EXISTS diagnoses;
DROP TABLE IF EXISTS encounters;
DROP TABLE IF EXISTS appointments;
DROP TABLE IF EXISTS patient_vital_signs;
DROP TABLE IF EXISTS patient_allergies;
DROP TABLE IF EXISTS patient_medical_history;
DROP TABLE IF EXISTS patients;
DROP TABLE IF EXISTS role_permissions;
DROP TABLE IF EXISTS user_roles;
DROP TABLE IF EXISTS permissions;
DROP TABLE IF EXISTS roles;
DROP TABLE IF EXISTS users;

SET FOREIGN_KEY_CHECKS = 1;
*/

-- ============================================================================
-- ROLLBACK 01: Drop Database Schema
-- WARNING: This will delete the ENTIRE database!
-- ============================================================================
/*
DROP TABLE IF EXISTS schema_migrations;
DROP DATABASE IF EXISTS emr_db;
*/

-- ============================================================================
-- COMPLETE ROLLBACK: Reset Everything
-- WARNING: This will completely destroy the database and all data!
-- Uncomment ONLY if you want to start completely fresh
-- ============================================================================
/*
DROP DATABASE IF EXISTS emr_db;
*/

-- ============================================================================
-- End of Rollback Script
-- ============================================================================
