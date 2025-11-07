-- ============================================================================
-- EMR Database Indexes Creation Script
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates performance indexes for the EMR database
-- ============================================================================

USE emr_db;

-- ============================================================================
-- USER MANAGEMENT & SECURITY INDEXES
-- ============================================================================

-- Users table indexes
CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_last_name ON users(last_name);
CREATE INDEX idx_users_first_name ON users(first_name);
CREATE INDEX idx_users_specialty ON users(specialty);
CREATE INDEX idx_users_npi_number ON users(npi_number);
CREATE INDEX idx_users_is_active ON users(is_active);
CREATE INDEX idx_users_is_deleted ON users(is_deleted);
CREATE INDEX idx_users_created_at ON users(created_at);

-- User roles indexes
CREATE INDEX idx_user_roles_user_id ON user_roles(user_id);
CREATE INDEX idx_user_roles_role_id ON user_roles(role_id);

-- Role permissions indexes
CREATE INDEX idx_role_permissions_role_id ON role_permissions(role_id);
CREATE INDEX idx_role_permissions_permission_id ON role_permissions(permission_id);

-- Permissions indexes
CREATE INDEX idx_permissions_resource ON permissions(resource);
CREATE INDEX idx_permissions_action ON permissions(action);
CREATE INDEX idx_permissions_resource_action ON permissions(resource, action);

-- Roles indexes
CREATE INDEX idx_roles_name ON roles(name);
CREATE INDEX idx_roles_is_active ON roles(is_active);

-- ============================================================================
-- PATIENT MANAGEMENT INDEXES
-- ============================================================================

-- Patients table indexes
CREATE INDEX idx_patients_mrn ON patients(mrn);
CREATE INDEX idx_patients_last_name ON patients(last_name);
CREATE INDEX idx_patients_first_name ON patients(first_name);
CREATE INDEX idx_patients_dob ON patients(date_of_birth);
CREATE INDEX idx_patients_email ON patients(email);
CREATE INDEX idx_patients_phone_mobile ON patients(phone_mobile);
CREATE INDEX idx_patients_primary_physician ON patients(primary_care_physician_id);
CREATE INDEX idx_patients_is_active ON patients(is_active);
CREATE INDEX idx_patients_is_deleted ON patients(is_deleted);
CREATE INDEX idx_patients_created_at ON patients(created_at);
-- Composite index for common search pattern (last name + first name)
CREATE INDEX idx_patients_name_composite ON patients(last_name, first_name);
-- Composite index for search by name and DOB
CREATE INDEX idx_patients_name_dob ON patients(last_name, first_name, date_of_birth);

-- Patient medical history indexes
CREATE INDEX idx_patient_medical_history_patient_id ON patient_medical_history(patient_id);
CREATE INDEX idx_patient_medical_history_icd_code ON patient_medical_history(icd_code);
CREATE INDEX idx_patient_medical_history_is_active ON patient_medical_history(is_active);
CREATE INDEX idx_patient_medical_history_diagnosed_date ON patient_medical_history(diagnosed_date);
CREATE INDEX idx_patient_medical_history_condition ON patient_medical_history(condition_name);

-- Patient allergies indexes
CREATE INDEX idx_patient_allergies_patient_id ON patient_allergies(patient_id);
CREATE INDEX idx_patient_allergies_allergen_type ON patient_allergies(allergen_type);
CREATE INDEX idx_patient_allergies_severity ON patient_allergies(severity);
CREATE INDEX idx_patient_allergies_is_active ON patient_allergies(is_active);
-- Composite index for active allergies by patient
CREATE INDEX idx_patient_allergies_patient_active ON patient_allergies(patient_id, is_active);

-- Patient vital signs indexes
CREATE INDEX idx_patient_vital_signs_patient_id ON patient_vital_signs(patient_id);
CREATE INDEX idx_patient_vital_signs_encounter_id ON patient_vital_signs(encounter_id);
CREATE INDEX idx_patient_vital_signs_recorded_at ON patient_vital_signs(recorded_at);
CREATE INDEX idx_patient_vital_signs_recorded_by ON patient_vital_signs(recorded_by);
-- Composite index for patient vitals over time
CREATE INDEX idx_patient_vital_signs_patient_date ON patient_vital_signs(patient_id, recorded_at DESC);

-- ============================================================================
-- APPOINTMENT & ENCOUNTER INDEXES
-- ============================================================================

-- Appointments table indexes
CREATE INDEX idx_appointments_patient_id ON appointments(patient_id);
CREATE INDEX idx_appointments_provider_id ON appointments(provider_id);
CREATE INDEX idx_appointments_date ON appointments(appointment_date);
CREATE INDEX idx_appointments_status ON appointments(status);
CREATE INDEX idx_appointments_created_at ON appointments(created_at);
-- Composite index for provider's schedule
CREATE INDEX idx_appointments_provider_date ON appointments(provider_id, appointment_date, appointment_time);
-- Composite index for patient appointments
CREATE INDEX idx_appointments_patient_date ON appointments(patient_id, appointment_date DESC);
-- Composite index for daily schedule
CREATE INDEX idx_appointments_date_time ON appointments(appointment_date, appointment_time);

-- Encounters table indexes
CREATE INDEX idx_encounters_patient_id ON encounters(patient_id);
CREATE INDEX idx_encounters_provider_id ON encounters(provider_id);
CREATE INDEX idx_encounters_appointment_id ON encounters(appointment_id);
CREATE INDEX idx_encounters_encounter_date ON encounters(encounter_date);
CREATE INDEX idx_encounters_status ON encounters(status);
CREATE INDEX idx_encounters_created_at ON encounters(created_at);
-- Composite index for patient encounter history
CREATE INDEX idx_encounters_patient_date ON encounters(patient_id, encounter_date DESC);
-- Composite index for provider encounters
CREATE INDEX idx_encounters_provider_date ON encounters(provider_id, encounter_date DESC);

-- ============================================================================
-- CLINICAL DOCUMENTATION INDEXES
-- ============================================================================

-- Diagnoses table indexes
CREATE INDEX idx_diagnoses_encounter_id ON diagnoses(encounter_id);
CREATE INDEX idx_diagnoses_patient_id ON diagnoses(patient_id);
CREATE INDEX idx_diagnoses_icd_code_id ON diagnoses(icd_code_id);
CREATE INDEX idx_diagnoses_icd_code ON diagnoses(icd_code);
CREATE INDEX idx_diagnoses_status ON diagnoses(status);
CREATE INDEX idx_diagnoses_diagnosis_type ON diagnoses(diagnosis_type);
CREATE INDEX idx_diagnoses_created_at ON diagnoses(created_at);
-- Composite index for patient diagnoses
CREATE INDEX idx_diagnoses_patient_status ON diagnoses(patient_id, status);

-- Procedures table indexes
CREATE INDEX idx_procedures_encounter_id ON procedures(encounter_id);
CREATE INDEX idx_procedures_patient_id ON procedures(patient_id);
CREATE INDEX idx_procedures_cpt_code_id ON procedures(cpt_code_id);
CREATE INDEX idx_procedures_cpt_code ON procedures(cpt_code);
CREATE INDEX idx_procedures_performed_by ON procedures(performed_by);
CREATE INDEX idx_procedures_performed_date ON procedures(performed_date);
CREATE INDEX idx_procedures_status ON procedures(status);
-- Composite index for patient procedures
CREATE INDEX idx_procedures_patient_date ON procedures(patient_id, performed_date DESC);

-- Clinical notes indexes
CREATE INDEX idx_clinical_notes_encounter_id ON clinical_notes(encounter_id);
CREATE INDEX idx_clinical_notes_patient_id ON clinical_notes(patient_id);
CREATE INDEX idx_clinical_notes_author_id ON clinical_notes(author_id);
CREATE INDEX idx_clinical_notes_note_type ON clinical_notes(note_type);
CREATE INDEX idx_clinical_notes_note_date ON clinical_notes(note_date);
CREATE INDEX idx_clinical_notes_parent_note_id ON clinical_notes(parent_note_id);
-- Composite index for patient notes
CREATE INDEX idx_clinical_notes_patient_date ON clinical_notes(patient_id, note_date DESC);

-- ============================================================================
-- MEDICATION MANAGEMENT INDEXES
-- ============================================================================

-- Medications table indexes
CREATE INDEX idx_medications_ndc_code ON medications(ndc_code);
CREATE INDEX idx_medications_generic_name ON medications(generic_name);
CREATE INDEX idx_medications_brand_name ON medications(brand_name);
CREATE INDEX idx_medications_drug_class ON medications(drug_class);
CREATE INDEX idx_medications_is_active ON medications(is_active);
CREATE INDEX idx_medications_controlled_schedule ON medications(controlled_substance_schedule);

-- Prescriptions table indexes
CREATE INDEX idx_prescriptions_patient_id ON prescriptions(patient_id);
CREATE INDEX idx_prescriptions_encounter_id ON prescriptions(encounter_id);
CREATE INDEX idx_prescriptions_medication_id ON prescriptions(medication_id);
CREATE INDEX idx_prescriptions_prescribed_by ON prescriptions(prescribed_by);
CREATE INDEX idx_prescriptions_prescribed_date ON prescriptions(prescribed_date);
CREATE INDEX idx_prescriptions_status ON prescriptions(status);
CREATE INDEX idx_prescriptions_is_deleted ON prescriptions(is_deleted);
CREATE INDEX idx_prescriptions_start_date ON prescriptions(start_date);
CREATE INDEX idx_prescriptions_end_date ON prescriptions(end_date);
CREATE INDEX idx_prescriptions_is_controlled ON prescriptions(is_controlled_substance);
-- Composite index for active patient prescriptions
CREATE INDEX idx_prescriptions_patient_active ON prescriptions(patient_id, status);
-- Composite index for patient prescription history
CREATE INDEX idx_prescriptions_patient_date ON prescriptions(patient_id, prescribed_date DESC);

-- Medication administrations indexes
CREATE INDEX idx_medication_admin_prescription_id ON medication_administrations(prescription_id);
CREATE INDEX idx_medication_admin_patient_id ON medication_administrations(patient_id);
CREATE INDEX idx_medication_admin_administered_by ON medication_administrations(administered_by);
CREATE INDEX idx_medication_admin_administered_at ON medication_administrations(administered_at);
CREATE INDEX idx_medication_admin_status ON medication_administrations(status);
-- Composite index for patient medication administration history
CREATE INDEX idx_medication_admin_patient_date ON medication_administrations(patient_id, administered_at DESC);

-- ============================================================================
-- REFERENCE DATA INDEXES
-- ============================================================================

-- ICD codes indexes
CREATE INDEX idx_icd_codes_code ON icd_codes(code);
CREATE INDEX idx_icd_codes_description ON icd_codes(description(100)); -- Prefix index for TEXT
CREATE INDEX idx_icd_codes_category ON icd_codes(category);
CREATE INDEX idx_icd_codes_is_active ON icd_codes(is_active);

-- CPT codes indexes
CREATE INDEX idx_cpt_codes_code ON cpt_codes(code);
CREATE INDEX idx_cpt_codes_description ON cpt_codes(description(100)); -- Prefix index for TEXT
CREATE INDEX idx_cpt_codes_category ON cpt_codes(category);
CREATE INDEX idx_cpt_codes_is_active ON cpt_codes(is_active);

-- Drug interactions indexes
CREATE INDEX idx_drug_interactions_med1 ON drug_interactions(medication_id_1);
CREATE INDEX idx_drug_interactions_med2 ON drug_interactions(medication_id_2);
CREATE INDEX idx_drug_interactions_severity ON drug_interactions(interaction_severity);
-- Composite index for checking interactions (both directions)
CREATE INDEX idx_drug_interactions_both_meds ON drug_interactions(medication_id_1, medication_id_2);

-- ============================================================================
-- AUDIT LOG INDEXES (Critical for performance)
-- ============================================================================

-- Already defined in table creation, but adding composite indexes
CREATE INDEX idx_audit_user_created ON audit_log(user_id, created_at DESC);
CREATE INDEX idx_audit_patient_created ON audit_log(patient_id, created_at DESC);
CREATE INDEX idx_audit_resource_created ON audit_log(resource_type, resource_id, created_at DESC);
CREATE INDEX idx_audit_action_created ON audit_log(action, created_at DESC);
CREATE INDEX idx_audit_status_created ON audit_log(status, created_at DESC);

-- ============================================================================
-- FULL-TEXT SEARCH INDEXES (for searching clinical notes, etc.)
-- ============================================================================

-- Full-text index for clinical notes content
CREATE FULLTEXT INDEX ft_idx_clinical_notes_content ON clinical_notes(content);

-- Full-text index for encounter SOAP notes
CREATE FULLTEXT INDEX ft_idx_encounters_subjective ON encounters(subjective_notes);
CREATE FULLTEXT INDEX ft_idx_encounters_objective ON encounters(objective_notes);
CREATE FULLTEXT INDEX ft_idx_encounters_assessment ON encounters(assessment_notes);
CREATE FULLTEXT INDEX ft_idx_encounters_plan ON encounters(plan_notes);

-- Full-text index for patient search (name search)
CREATE FULLTEXT INDEX ft_idx_patients_name ON patients(first_name, last_name);

-- ============================================================================
-- End of Indexes Creation Script
-- ============================================================================
