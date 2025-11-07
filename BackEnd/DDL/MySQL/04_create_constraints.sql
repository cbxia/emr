-- ============================================================================
-- EMR Database Foreign Key Constraints Creation Script
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates foreign key constraints for referential integrity
-- ============================================================================

USE emr_db;

-- ============================================================================
-- USER MANAGEMENT & SECURITY CONSTRAINTS
-- ============================================================================

-- User roles foreign keys
ALTER TABLE user_roles
    ADD CONSTRAINT fk_user_roles_user
        FOREIGN KEY (user_id) 
        REFERENCES users(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_user_roles_role
        FOREIGN KEY (role_id)
        REFERENCES roles(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_user_roles_assigned_by
        FOREIGN KEY (assigned_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Role permissions foreign keys
ALTER TABLE role_permissions
    ADD CONSTRAINT fk_role_permissions_role
        FOREIGN KEY (role_id)
        REFERENCES roles(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_role_permissions_permission
        FOREIGN KEY (permission_id)
        REFERENCES permissions(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_role_permissions_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Users table self-referencing foreign keys
ALTER TABLE users
    ADD CONSTRAINT fk_users_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_users_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Roles table foreign keys
ALTER TABLE roles
    ADD CONSTRAINT fk_roles_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_roles_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- ============================================================================
-- PATIENT MANAGEMENT CONSTRAINTS
-- ============================================================================

-- Patients table foreign keys
ALTER TABLE patients
    ADD CONSTRAINT fk_patients_primary_physician
        FOREIGN KEY (primary_care_physician_id)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patients_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patients_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Patient medical history foreign keys
ALTER TABLE patient_medical_history
    ADD CONSTRAINT fk_patient_medical_history_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_medical_history_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_medical_history_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Patient allergies foreign keys
ALTER TABLE patient_allergies
    ADD CONSTRAINT fk_patient_allergies_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_allergies_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_allergies_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Patient vital signs foreign keys
ALTER TABLE patient_vital_signs
    ADD CONSTRAINT fk_patient_vital_signs_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_vital_signs_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES encounters(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_vital_signs_recorded_by
        FOREIGN KEY (recorded_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE;

-- ============================================================================
-- APPOINTMENT & ENCOUNTER CONSTRAINTS
-- ============================================================================

-- Appointments foreign keys
ALTER TABLE appointments
    ADD CONSTRAINT fk_appointments_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_appointments_provider
        FOREIGN KEY (provider_id)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_appointments_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_appointments_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_appointments_cancelled_by
        FOREIGN KEY (cancelled_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Encounters foreign keys
ALTER TABLE encounters
    ADD CONSTRAINT fk_encounters_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_provider
        FOREIGN KEY (provider_id)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES appointments(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_signed_by
        FOREIGN KEY (signed_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- ============================================================================
-- CLINICAL DOCUMENTATION CONSTRAINTS
-- ============================================================================

-- Diagnoses foreign keys
ALTER TABLE diagnoses
    ADD CONSTRAINT fk_diagnoses_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES encounters(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_diagnoses_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_diagnoses_icd_code
        FOREIGN KEY (icd_code_id)
        REFERENCES icd_codes(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_diagnoses_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_diagnoses_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Procedures foreign keys
ALTER TABLE procedures
    ADD CONSTRAINT fk_procedures_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES encounters(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_cpt_code
        FOREIGN KEY (cpt_code_id)
        REFERENCES cpt_codes(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_performed_by
        FOREIGN KEY (performed_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Clinical notes foreign keys
ALTER TABLE clinical_notes
    ADD CONSTRAINT fk_clinical_notes_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES encounters(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_clinical_notes_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_clinical_notes_author
        FOREIGN KEY (author_id)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_clinical_notes_cosigned_by
        FOREIGN KEY (cosigned_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_clinical_notes_parent_note
        FOREIGN KEY (parent_note_id)
        REFERENCES clinical_notes(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- ============================================================================
-- MEDICATION MANAGEMENT CONSTRAINTS
-- ============================================================================

-- Prescriptions foreign keys
ALTER TABLE prescriptions
    ADD CONSTRAINT fk_prescriptions_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES encounters(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_medication
        FOREIGN KEY (medication_id)
        REFERENCES medications(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_prescribed_by
        FOREIGN KEY (prescribed_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_created_by
        FOREIGN KEY (created_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Medication administrations foreign keys
ALTER TABLE medication_administrations
    ADD CONSTRAINT fk_medication_admin_prescription
        FOREIGN KEY (prescription_id)
        REFERENCES prescriptions(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_medication_admin_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_medication_admin_administered_by
        FOREIGN KEY (administered_by)
        REFERENCES users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE;

-- ============================================================================
-- REFERENCE DATA CONSTRAINTS
-- ============================================================================

-- Drug interactions foreign keys
ALTER TABLE drug_interactions
    ADD CONSTRAINT fk_drug_interactions_medication_1
        FOREIGN KEY (medication_id_1)
        REFERENCES medications(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_drug_interactions_medication_2
        FOREIGN KEY (medication_id_2)
        REFERENCES medications(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE;

-- ============================================================================
-- AUDIT LOG CONSTRAINTS
-- ============================================================================

-- Audit log foreign keys (SET NULL to preserve audit trail even if user deleted)
ALTER TABLE audit_log
    ADD CONSTRAINT fk_audit_log_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_audit_log_patient
        FOREIGN KEY (patient_id)
        REFERENCES patients(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- ============================================================================
-- Additional Check Constraints
-- ============================================================================

-- Ensure appointment end time is after start time (using duration)
ALTER TABLE appointments
    ADD CONSTRAINT chk_appointments_valid_time
        CHECK (appointment_time IS NOT NULL AND duration_minutes > 0);

-- Ensure prescription end date is after start date (if both specified)
ALTER TABLE prescriptions
    ADD CONSTRAINT chk_prescriptions_date_range
        CHECK (end_date IS NULL OR end_date >= start_date);

-- Ensure refills remaining doesn't exceed refills allowed
ALTER TABLE prescriptions
    ADD CONSTRAINT chk_prescriptions_refills
        CHECK (refills_remaining <= refills_allowed);

-- Ensure vital signs blood pressure is valid (systolic > diastolic)
ALTER TABLE patient_vital_signs
    ADD CONSTRAINT chk_vital_signs_blood_pressure
        CHECK (
            blood_pressure_systolic IS NULL 
            OR blood_pressure_diastolic IS NULL 
            OR blood_pressure_systolic > blood_pressure_diastolic
        );

-- Ensure medical history resolved date is after diagnosed date
ALTER TABLE patient_medical_history
    ADD CONSTRAINT chk_medical_history_dates
        CHECK (resolved_date IS NULL OR diagnosed_date IS NULL OR resolved_date >= diagnosed_date);

-- Ensure encounter is signed by someone if status is 'Signed'
-- Note: This would require a trigger in practice, but we document the business rule here
-- ALTER TABLE encounters
--     ADD CONSTRAINT chk_encounters_signed
--         CHECK (status != 'Signed' OR signed_by IS NOT NULL);

-- ============================================================================
-- End of Constraints Creation Script
-- ============================================================================
