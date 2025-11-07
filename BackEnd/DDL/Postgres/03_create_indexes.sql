-- ============================================================================
-- EMR Database Indexes Creation Script (PostgreSQL)
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates performance indexes for the EMR database
-- Target: PostgreSQL 18+
-- ============================================================================

\c emr_db
SET search_path TO emr, public;

-- ============================================================================
-- USER MANAGEMENT & SECURITY INDEXES
-- ============================================================================

-- Users table indexes
CREATE INDEX idx_users_username ON emr.users(username);
CREATE INDEX idx_users_email ON emr.users(email);
CREATE INDEX idx_users_last_name ON emr.users(last_name);
CREATE INDEX idx_users_first_name ON emr.users(first_name);
CREATE INDEX idx_users_specialty ON emr.users(specialty);
CREATE INDEX idx_users_npi_number ON emr.users(npi_number);
CREATE INDEX idx_users_is_active ON emr.users(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_users_is_deleted ON emr.users(is_deleted) WHERE is_deleted = FALSE;
CREATE INDEX idx_users_created_at ON emr.users(created_at);

-- User roles indexes
CREATE INDEX idx_user_roles_user_id ON emr.user_roles(user_id);
CREATE INDEX idx_user_roles_role_id ON emr.user_roles(role_id);

-- Role permissions indexes
CREATE INDEX idx_role_permissions_role_id ON emr.role_permissions(role_id);
CREATE INDEX idx_role_permissions_permission_id ON emr.role_permissions(permission_id);

-- Permissions indexes
CREATE INDEX idx_permissions_resource ON emr.permissions(resource);
CREATE INDEX idx_permissions_action ON emr.permissions(action);
CREATE INDEX idx_permissions_resource_action ON emr.permissions(resource, action);

-- Roles indexes
CREATE INDEX idx_roles_name ON emr.roles(name);
CREATE INDEX idx_roles_is_active ON emr.roles(is_active) WHERE is_active = TRUE;

-- ============================================================================
-- PATIENT MANAGEMENT INDEXES
-- ============================================================================

-- Patients table indexes
CREATE INDEX idx_patients_mrn ON emr.patients(mrn);
CREATE INDEX idx_patients_last_name ON emr.patients(last_name);
CREATE INDEX idx_patients_first_name ON emr.patients(first_name);
CREATE INDEX idx_patients_dob ON emr.patients(date_of_birth);
CREATE INDEX idx_patients_email ON emr.patients(email);
CREATE INDEX idx_patients_phone_mobile ON emr.patients(phone_mobile);
CREATE INDEX idx_patients_primary_physician ON emr.patients(primary_care_physician_id);
CREATE INDEX idx_patients_is_active ON emr.patients(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_patients_is_deleted ON emr.patients(is_deleted) WHERE is_deleted = FALSE;
CREATE INDEX idx_patients_created_at ON emr.patients(created_at);

-- Composite indexes for common search patterns
CREATE INDEX idx_patients_name_composite ON emr.patients(last_name, first_name);
CREATE INDEX idx_patients_name_dob ON emr.patients(last_name, first_name, date_of_birth);

-- Full-text search index for patient names
CREATE INDEX idx_patients_name_fts ON emr.patients 
    USING gin(to_tsvector('english', first_name || ' ' || last_name));

-- Patient medical history indexes
CREATE INDEX idx_patient_medical_history_patient_id ON emr.patient_medical_history(patient_id);
CREATE INDEX idx_patient_medical_history_icd_code ON emr.patient_medical_history(icd_code);
CREATE INDEX idx_patient_medical_history_is_active ON emr.patient_medical_history(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_patient_medical_history_diagnosed_date ON emr.patient_medical_history(diagnosed_date);
CREATE INDEX idx_patient_medical_history_condition ON emr.patient_medical_history(condition_name);

-- Patient allergies indexes
CREATE INDEX idx_patient_allergies_patient_id ON emr.patient_allergies(patient_id);
CREATE INDEX idx_patient_allergies_allergen_type ON emr.patient_allergies(allergen_type);
CREATE INDEX idx_patient_allergies_severity ON emr.patient_allergies(severity);
CREATE INDEX idx_patient_allergies_is_active ON emr.patient_allergies(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_patient_allergies_patient_active ON emr.patient_allergies(patient_id, is_active);

-- Patient vital signs indexes
CREATE INDEX idx_patient_vital_signs_patient_id ON emr.patient_vital_signs(patient_id);
CREATE INDEX idx_patient_vital_signs_encounter_id ON emr.patient_vital_signs(encounter_id);
CREATE INDEX idx_patient_vital_signs_recorded_at ON emr.patient_vital_signs(recorded_at);
CREATE INDEX idx_patient_vital_signs_recorded_by ON emr.patient_vital_signs(recorded_by);
CREATE INDEX idx_patient_vital_signs_patient_date ON emr.patient_vital_signs(patient_id, recorded_at DESC);

-- ============================================================================
-- APPOINTMENT & ENCOUNTER INDEXES
-- ============================================================================

-- Appointments table indexes
CREATE INDEX idx_appointments_patient_id ON emr.appointments(patient_id);
CREATE INDEX idx_appointments_provider_id ON emr.appointments(provider_id);
CREATE INDEX idx_appointments_date ON emr.appointments(appointment_date);
CREATE INDEX idx_appointments_status ON emr.appointments(status);
CREATE INDEX idx_appointments_created_at ON emr.appointments(created_at);

-- Composite indexes for provider's schedule
CREATE INDEX idx_appointments_provider_date ON emr.appointments(provider_id, appointment_date, appointment_time);
CREATE INDEX idx_appointments_patient_date ON emr.appointments(patient_id, appointment_date DESC);
CREATE INDEX idx_appointments_date_time ON emr.appointments(appointment_date, appointment_time);

-- Partial index for active appointments
CREATE INDEX idx_appointments_active ON emr.appointments(appointment_date, appointment_time) 
    WHERE status NOT IN ('Cancelled', 'No-show');

-- Encounters table indexes
CREATE INDEX idx_encounters_patient_id ON emr.encounters(patient_id);
CREATE INDEX idx_encounters_provider_id ON emr.encounters(provider_id);
CREATE INDEX idx_encounters_appointment_id ON emr.encounters(appointment_id);
CREATE INDEX idx_encounters_encounter_date ON emr.encounters(encounter_date);
CREATE INDEX idx_encounters_status ON emr.encounters(status);
CREATE INDEX idx_encounters_created_at ON emr.encounters(created_at);

-- Composite indexes for patient encounter history
CREATE INDEX idx_encounters_patient_date ON emr.encounters(patient_id, encounter_date DESC);
CREATE INDEX idx_encounters_provider_date ON emr.encounters(provider_id, encounter_date DESC);

-- Partial index for unsigned encounters
CREATE INDEX idx_encounters_unsigned ON emr.encounters(provider_id, encounter_date) 
    WHERE status IN ('Draft', 'In-progress', 'Completed');

-- ============================================================================
-- CLINICAL DOCUMENTATION INDEXES
-- ============================================================================

-- Diagnoses table indexes
CREATE INDEX idx_diagnoses_encounter_id ON emr.diagnoses(encounter_id);
CREATE INDEX idx_diagnoses_patient_id ON emr.diagnoses(patient_id);
CREATE INDEX idx_diagnoses_icd_code_id ON emr.diagnoses(icd_code_id);
CREATE INDEX idx_diagnoses_icd_code ON emr.diagnoses(icd_code);
CREATE INDEX idx_diagnoses_status ON emr.diagnoses(status);
CREATE INDEX idx_diagnoses_diagnosis_type ON emr.diagnoses(diagnosis_type);
CREATE INDEX idx_diagnoses_created_at ON emr.diagnoses(created_at);
CREATE INDEX idx_diagnoses_patient_status ON emr.diagnoses(patient_id, status);

-- Partial index for active diagnoses
CREATE INDEX idx_diagnoses_active ON emr.diagnoses(patient_id, icd_code) WHERE status = 'Active';

-- Procedures table indexes
CREATE INDEX idx_procedures_encounter_id ON emr.procedures(encounter_id);
CREATE INDEX idx_procedures_patient_id ON emr.procedures(patient_id);
CREATE INDEX idx_procedures_cpt_code_id ON emr.procedures(cpt_code_id);
CREATE INDEX idx_procedures_cpt_code ON emr.procedures(cpt_code);
CREATE INDEX idx_procedures_performed_by ON emr.procedures(performed_by);
CREATE INDEX idx_procedures_performed_date ON emr.procedures(performed_date);
CREATE INDEX idx_procedures_status ON emr.procedures(status);
CREATE INDEX idx_procedures_patient_date ON emr.procedures(patient_id, performed_date DESC);

-- Clinical notes indexes
CREATE INDEX idx_clinical_notes_encounter_id ON emr.clinical_notes(encounter_id);
CREATE INDEX idx_clinical_notes_patient_id ON emr.clinical_notes(patient_id);
CREATE INDEX idx_clinical_notes_author_id ON emr.clinical_notes(author_id);
CREATE INDEX idx_clinical_notes_note_type ON emr.clinical_notes(note_type);
CREATE INDEX idx_clinical_notes_note_date ON emr.clinical_notes(note_date);
CREATE INDEX idx_clinical_notes_parent_note_id ON emr.clinical_notes(parent_note_id);
CREATE INDEX idx_clinical_notes_patient_date ON emr.clinical_notes(patient_id, note_date DESC);

-- Full-text search for clinical notes content
CREATE INDEX idx_clinical_notes_content_fts ON emr.clinical_notes 
    USING gin(to_tsvector('english', content));

-- Full-text search for encounter SOAP notes
CREATE INDEX idx_encounters_subjective_fts ON emr.encounters 
    USING gin(to_tsvector('english', coalesce(subjective_notes, '')));
CREATE INDEX idx_encounters_objective_fts ON emr.encounters 
    USING gin(to_tsvector('english', coalesce(objective_notes, '')));
CREATE INDEX idx_encounters_assessment_fts ON emr.encounters 
    USING gin(to_tsvector('english', coalesce(assessment_notes, '')));
CREATE INDEX idx_encounters_plan_fts ON emr.encounters 
    USING gin(to_tsvector('english', coalesce(plan_notes, '')));

-- ============================================================================
-- MEDICATION MANAGEMENT INDEXES
-- ============================================================================

-- Medications table indexes
CREATE INDEX idx_medications_ndc_code ON emr.medications(ndc_code);
CREATE INDEX idx_medications_generic_name ON emr.medications(generic_name);
CREATE INDEX idx_medications_brand_name ON emr.medications(brand_name);
CREATE INDEX idx_medications_drug_class ON emr.medications(drug_class);
CREATE INDEX idx_medications_is_active ON emr.medications(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_medications_controlled_schedule ON emr.medications(controlled_substance_schedule);

-- Full-text search for medications
CREATE INDEX idx_medications_name_fts ON emr.medications 
    USING gin(to_tsvector('english', generic_name || ' ' || coalesce(brand_name, '')));

-- Prescriptions table indexes
CREATE INDEX idx_prescriptions_patient_id ON emr.prescriptions(patient_id);
CREATE INDEX idx_prescriptions_encounter_id ON emr.prescriptions(encounter_id);
CREATE INDEX idx_prescriptions_medication_id ON emr.prescriptions(medication_id);
CREATE INDEX idx_prescriptions_prescribed_by ON emr.prescriptions(prescribed_by);
CREATE INDEX idx_prescriptions_prescribed_date ON emr.prescriptions(prescribed_date);
CREATE INDEX idx_prescriptions_status ON emr.prescriptions(status);
CREATE INDEX idx_prescriptions_is_deleted ON emr.prescriptions(is_deleted) WHERE is_deleted = FALSE;
CREATE INDEX idx_prescriptions_start_date ON emr.prescriptions(start_date);
CREATE INDEX idx_prescriptions_end_date ON emr.prescriptions(end_date);
CREATE INDEX idx_prescriptions_is_controlled ON emr.prescriptions(is_controlled_substance) WHERE is_controlled_substance = TRUE;

-- Composite indexes for active patient prescriptions
CREATE INDEX idx_prescriptions_patient_active ON emr.prescriptions(patient_id, status);
CREATE INDEX idx_prescriptions_patient_date ON emr.prescriptions(patient_id, prescribed_date DESC);

-- Partial index for active prescriptions
CREATE INDEX idx_prescriptions_active ON emr.prescriptions(patient_id, medication_id) 
    WHERE status = 'Active' AND is_deleted = FALSE;

-- Partial index for expiring prescriptions
CREATE INDEX idx_prescriptions_expiring ON emr.prescriptions(end_date) 
    WHERE status = 'Active' AND end_date IS NOT NULL;

-- Medication administrations indexes
CREATE INDEX idx_medication_admin_prescription_id ON emr.medication_administrations(prescription_id);
CREATE INDEX idx_medication_admin_patient_id ON emr.medication_administrations(patient_id);
CREATE INDEX idx_medication_admin_administered_by ON emr.medication_administrations(administered_by);
CREATE INDEX idx_medication_admin_administered_at ON emr.medication_administrations(administered_at);
CREATE INDEX idx_medication_admin_status ON emr.medication_administrations(status);
CREATE INDEX idx_medication_admin_patient_date ON emr.medication_administrations(patient_id, administered_at DESC);

-- ============================================================================
-- REFERENCE DATA INDEXES
-- ============================================================================

-- ICD codes indexes
CREATE INDEX idx_icd_codes_code ON emr.icd_codes(code);
CREATE INDEX idx_icd_codes_category ON emr.icd_codes(category);
CREATE INDEX idx_icd_codes_is_active ON emr.icd_codes(is_active) WHERE is_active = TRUE;

-- Full-text search for ICD code descriptions
CREATE INDEX idx_icd_codes_description_fts ON emr.icd_codes 
    USING gin(to_tsvector('english', description));

-- Trigram index for fuzzy search
CREATE INDEX idx_icd_codes_description_trgm ON emr.icd_codes 
    USING gin(description gin_trgm_ops);

-- CPT codes indexes
CREATE INDEX idx_cpt_codes_code ON emr.cpt_codes(code);
CREATE INDEX idx_cpt_codes_category ON emr.cpt_codes(category);
CREATE INDEX idx_cpt_codes_is_active ON emr.cpt_codes(is_active) WHERE is_active = TRUE;

-- Full-text search for CPT code descriptions
CREATE INDEX idx_cpt_codes_description_fts ON emr.cpt_codes 
    USING gin(to_tsvector('english', description));

-- Trigram index for fuzzy search
CREATE INDEX idx_cpt_codes_description_trgm ON emr.cpt_codes 
    USING gin(description gin_trgm_ops);

-- Drug interactions indexes
CREATE INDEX idx_drug_interactions_med1 ON emr.drug_interactions(medication_id_1);
CREATE INDEX idx_drug_interactions_med2 ON emr.drug_interactions(medication_id_2);
CREATE INDEX idx_drug_interactions_severity ON emr.drug_interactions(interaction_severity);
CREATE INDEX idx_drug_interactions_both_meds ON emr.drug_interactions(medication_id_1, medication_id_2);

-- Partial index for severe interactions
CREATE INDEX idx_drug_interactions_severe ON emr.drug_interactions(medication_id_1, medication_id_2) 
    WHERE interaction_severity IN ('Severe', 'Contraindicated');

-- ============================================================================
-- AUDIT LOG INDEXES (Critical for performance and HIPAA compliance)
-- ============================================================================

CREATE INDEX idx_audit_user_id ON emr.audit_log(user_id);
CREATE INDEX idx_audit_patient_id ON emr.audit_log(patient_id);
CREATE INDEX idx_audit_resource ON emr.audit_log(resource_type, resource_id);
CREATE INDEX idx_audit_action ON emr.audit_log(action);
CREATE INDEX idx_audit_created_at ON emr.audit_log(created_at);
CREATE INDEX idx_audit_status ON emr.audit_log(status);

-- Composite indexes for common audit queries
CREATE INDEX idx_audit_user_created ON emr.audit_log(user_id, created_at DESC);
CREATE INDEX idx_audit_patient_created ON emr.audit_log(patient_id, created_at DESC);
CREATE INDEX idx_audit_resource_created ON emr.audit_log(resource_type, resource_id, created_at DESC);
CREATE INDEX idx_audit_action_created ON emr.audit_log(action, created_at DESC);

-- Partial index for failed/unauthorized access
CREATE INDEX idx_audit_failures ON emr.audit_log(user_id, created_at) 
    WHERE status IN ('failure', 'unauthorized');

-- JSONB index for changes column
CREATE INDEX idx_audit_changes_json ON emr.audit_log USING gin(changes_json);

-- ============================================================================
-- BRIN Indexes for Time-Series Data (PostgreSQL specific optimization)
-- ============================================================================

-- BRIN indexes are efficient for large tables with natural ordering
-- They use much less space than B-tree indexes

-- BRIN index for audit log timestamp (if table grows very large)
CREATE INDEX idx_audit_created_at_brin ON emr.audit_log USING brin(created_at);

-- BRIN index for appointment dates
CREATE INDEX idx_appointments_date_brin ON emr.appointments USING brin(appointment_date);

-- BRIN index for encounter dates
CREATE INDEX idx_encounters_date_brin ON emr.encounters USING brin(encounter_date);

-- BRIN index for vital signs recording
CREATE INDEX idx_vital_signs_recorded_brin ON emr.patient_vital_signs USING brin(recorded_at);

-- ============================================================================
-- Statistics and Maintenance
-- ============================================================================

-- Analyze all tables to update statistics for query planner
ANALYZE emr.roles;
ANALYZE emr.permissions;
ANALYZE emr.users;
ANALYZE emr.user_roles;
ANALYZE emr.role_permissions;
ANALYZE emr.patients;
ANALYZE emr.patient_medical_history;
ANALYZE emr.patient_allergies;
ANALYZE emr.patient_vital_signs;
ANALYZE emr.appointments;
ANALYZE emr.encounters;
ANALYZE emr.diagnoses;
ANALYZE emr.procedures;
ANALYZE emr.clinical_notes;
ANALYZE emr.medications;
ANALYZE emr.prescriptions;
ANALYZE emr.medication_administrations;
ANALYZE emr.icd_codes;
ANALYZE emr.cpt_codes;
ANALYZE emr.drug_interactions;
ANALYZE emr.audit_log;

-- ============================================================================
-- End of Indexes Creation Script
-- ============================================================================
