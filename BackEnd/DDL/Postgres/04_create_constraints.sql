-- ============================================================================
-- EMR Database Foreign Key Constraints Creation Script (PostgreSQL)
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates foreign key constraints for referential integrity
-- Target: PostgreSQL 18+
-- ============================================================================

\c emr_db
SET search_path TO emr, public;

-- ============================================================================
-- USER MANAGEMENT & SECURITY CONSTRAINTS
-- ============================================================================

-- User roles foreign keys
ALTER TABLE emr.user_roles
    ADD CONSTRAINT fk_user_roles_user
        FOREIGN KEY (user_id) 
        REFERENCES emr.users(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_user_roles_role
        FOREIGN KEY (role_id)
        REFERENCES emr.roles(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_user_roles_assigned_by
        FOREIGN KEY (assigned_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Role permissions foreign keys
ALTER TABLE emr.role_permissions
    ADD CONSTRAINT fk_role_permissions_role
        FOREIGN KEY (role_id)
        REFERENCES emr.roles(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_role_permissions_permission
        FOREIGN KEY (permission_id)
        REFERENCES emr.permissions(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_role_permissions_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Users table self-referencing foreign keys
ALTER TABLE emr.users
    ADD CONSTRAINT fk_users_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_users_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Roles table foreign keys
ALTER TABLE emr.roles
    ADD CONSTRAINT fk_roles_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_roles_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- ============================================================================
-- PATIENT MANAGEMENT CONSTRAINTS
-- ============================================================================

-- Patients table foreign keys
ALTER TABLE emr.patients
    ADD CONSTRAINT fk_patients_primary_physician
        FOREIGN KEY (primary_care_physician_id)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patients_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patients_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Patient medical history foreign keys
ALTER TABLE emr.patient_medical_history
    ADD CONSTRAINT fk_patient_medical_history_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_medical_history_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_medical_history_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Patient allergies foreign keys
ALTER TABLE emr.patient_allergies
    ADD CONSTRAINT fk_patient_allergies_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_allergies_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_allergies_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Patient vital signs foreign keys
ALTER TABLE emr.patient_vital_signs
    ADD CONSTRAINT fk_patient_vital_signs_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_vital_signs_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES emr.encounters(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_patient_vital_signs_recorded_by
        FOREIGN KEY (recorded_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE;

-- ============================================================================
-- APPOINTMENT & ENCOUNTER CONSTRAINTS
-- ============================================================================

-- Appointments foreign keys
ALTER TABLE emr.appointments
    ADD CONSTRAINT fk_appointments_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_appointments_provider
        FOREIGN KEY (provider_id)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_appointments_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_appointments_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_appointments_cancelled_by
        FOREIGN KEY (cancelled_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Encounters foreign keys
ALTER TABLE emr.encounters
    ADD CONSTRAINT fk_encounters_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_provider
        FOREIGN KEY (provider_id)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_appointment
        FOREIGN KEY (appointment_id)
        REFERENCES emr.appointments(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_signed_by
        FOREIGN KEY (signed_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_encounters_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- ============================================================================
-- CLINICAL DOCUMENTATION CONSTRAINTS
-- ============================================================================

-- Diagnoses foreign keys
ALTER TABLE emr.diagnoses
    ADD CONSTRAINT fk_diagnoses_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES emr.encounters(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_diagnoses_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_diagnoses_icd_code
        FOREIGN KEY (icd_code_id)
        REFERENCES emr.icd_codes(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_diagnoses_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_diagnoses_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Procedures foreign keys
ALTER TABLE emr.procedures
    ADD CONSTRAINT fk_procedures_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES emr.encounters(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_cpt_code
        FOREIGN KEY (cpt_code_id)
        REFERENCES emr.cpt_codes(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_performed_by
        FOREIGN KEY (performed_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_procedures_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Clinical notes foreign keys
ALTER TABLE emr.clinical_notes
    ADD CONSTRAINT fk_clinical_notes_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES emr.encounters(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_clinical_notes_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_clinical_notes_author
        FOREIGN KEY (author_id)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_clinical_notes_cosigned_by
        FOREIGN KEY (cosigned_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_clinical_notes_parent_note
        FOREIGN KEY (parent_note_id)
        REFERENCES emr.clinical_notes(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- ============================================================================
-- MEDICATION MANAGEMENT CONSTRAINTS
-- ============================================================================

-- Prescriptions foreign keys
ALTER TABLE emr.prescriptions
    ADD CONSTRAINT fk_prescriptions_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_encounter
        FOREIGN KEY (encounter_id)
        REFERENCES emr.encounters(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_medication
        FOREIGN KEY (medication_id)
        REFERENCES emr.medications(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_prescribed_by
        FOREIGN KEY (prescribed_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_created_by
        FOREIGN KEY (created_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_prescriptions_updated_by
        FOREIGN KEY (updated_by)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- Medication administrations foreign keys
ALTER TABLE emr.medication_administrations
    ADD CONSTRAINT fk_medication_admin_prescription
        FOREIGN KEY (prescription_id)
        REFERENCES emr.prescriptions(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_medication_admin_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_medication_admin_administered_by
        FOREIGN KEY (administered_by)
        REFERENCES emr.users(id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE;

-- ============================================================================
-- REFERENCE DATA CONSTRAINTS
-- ============================================================================

-- Drug interactions foreign keys
ALTER TABLE emr.drug_interactions
    ADD CONSTRAINT fk_drug_interactions_medication_1
        FOREIGN KEY (medication_id_1)
        REFERENCES emr.medications(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_drug_interactions_medication_2
        FOREIGN KEY (medication_id_2)
        REFERENCES emr.medications(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT chk_drug_interactions_different_meds
        CHECK (medication_id_1 != medication_id_2);

COMMENT ON CONSTRAINT chk_drug_interactions_different_meds ON emr.drug_interactions 
    IS 'Ensures a medication cannot interact with itself';

-- ============================================================================
-- AUDIT LOG CONSTRAINTS
-- ============================================================================

-- Audit log foreign keys (SET NULL to preserve audit trail even if user deleted)
ALTER TABLE emr.audit_log
    ADD CONSTRAINT fk_audit_log_user
        FOREIGN KEY (user_id)
        REFERENCES emr.users(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_audit_log_patient
        FOREIGN KEY (patient_id)
        REFERENCES emr.patients(id)
        ON DELETE SET NULL
        ON UPDATE CASCADE;

-- ============================================================================
-- ROW LEVEL SECURITY POLICIES
-- ============================================================================

-- Enable row-level security on sensitive tables
ALTER TABLE emr.patients ENABLE ROW LEVEL SECURITY;
ALTER TABLE emr.patient_medical_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE emr.patient_allergies ENABLE ROW LEVEL SECURITY;
ALTER TABLE emr.patient_vital_signs ENABLE ROW LEVEL SECURITY;
ALTER TABLE emr.encounters ENABLE ROW LEVEL SECURITY;
ALTER TABLE emr.diagnoses ENABLE ROW LEVEL SECURITY;
ALTER TABLE emr.procedures ENABLE ROW LEVEL SECURITY;
ALTER TABLE emr.clinical_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE emr.prescriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE emr.medication_administrations ENABLE ROW LEVEL SECURITY;

-- Create a function to check if user has access to patient data
CREATE OR REPLACE FUNCTION emr.user_has_patient_access(patient_id BIGINT)
RETURNS BOOLEAN AS $$
BEGIN
    -- System administrators have access to all patients
    -- Other users can only access their assigned patients
    -- This is a placeholder - implement actual logic based on your requirements
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION emr.user_has_patient_access(BIGINT) 
    IS 'Checks if current user has access to patient data. Implement actual authorization logic.';

-- Example RLS policy for patients table (customize based on your needs)
CREATE POLICY patient_access_policy ON emr.patients
    FOR ALL
    TO PUBLIC
    USING (emr.user_has_patient_access(id));

-- You would create similar policies for other sensitive tables

-- ============================================================================
-- Additional Business Logic Constraints
-- ============================================================================

-- Ensure appointment time slots don't overlap for same provider (using exclusion constraint)
-- Note: Requires btree_gist extension
CREATE EXTENSION IF NOT EXISTS btree_gist;

ALTER TABLE emr.appointments 
    ADD CONSTRAINT exclude_appointment_overlap
    EXCLUDE USING gist (
        provider_id WITH =,
        appointment_date WITH =,
        tstzrange(
            (appointment_date + appointment_time)::timestamptz,
            (appointment_date + appointment_time + (duration_minutes || ' minutes')::interval)::timestamptz
        ) WITH &&
    )
    WHERE (status NOT IN ('Cancelled', 'No-show'));

COMMENT ON CONSTRAINT exclude_appointment_overlap ON emr.appointments 
    IS 'Prevents overlapping appointments for the same provider on the same day';

-- ============================================================================
-- Data Validation Constraints (Beyond CHECK constraints in table definitions)
-- ============================================================================

-- Ensure MRN follows a specific pattern (example: alphanumeric, 8-20 characters)
ALTER TABLE emr.patients
    ADD CONSTRAINT chk_patients_mrn_format
    CHECK (mrn ~ '^[A-Z0-9]{8,20}$');

COMMENT ON CONSTRAINT chk_patients_mrn_format ON emr.patients 
    IS 'MRN must be 8-20 alphanumeric characters';

-- Ensure NPI is exactly 10 digits
ALTER TABLE emr.users
    ADD CONSTRAINT chk_users_npi_format
    CHECK (npi_number IS NULL OR npi_number ~ '^\d{10}$');

COMMENT ON CONSTRAINT chk_users_npi_format ON emr.users 
    IS 'NPI must be exactly 10 digits';

-- Ensure phone numbers follow a basic pattern
ALTER TABLE emr.patients
    ADD CONSTRAINT chk_patients_phone_format
    CHECK (
        (phone_home IS NULL OR phone_home ~ '^\+?[0-9\s\-\(\)]+$') AND
        (phone_mobile IS NULL OR phone_mobile ~ '^\+?[0-9\s\-\(\)]+$') AND
        (phone_work IS NULL OR phone_work ~ '^\+?[0-9\s\-\(\)]+$')
    );

-- Ensure email format is valid
ALTER TABLE emr.patients
    ADD CONSTRAINT chk_patients_email_format
    CHECK (email IS NULL OR email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}$');

ALTER TABLE emr.users
    ADD CONSTRAINT chk_users_email_format
    CHECK (email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}$');

-- Ensure ICD-10 code format (basic validation)
ALTER TABLE emr.diagnoses
    ADD CONSTRAINT chk_diagnoses_icd_format
    CHECK (icd_code ~ '^[A-Z][0-9]{2}(\.[0-9A-Z]{1,4})?$');

COMMENT ON CONSTRAINT chk_diagnoses_icd_format ON emr.diagnoses 
    IS 'ICD-10 code must follow standard format (e.g., E11.9, Z00.00)';

-- Ensure encounter is signed when status is 'Signed'
ALTER TABLE emr.encounters
    ADD CONSTRAINT chk_encounters_signed_validation
    CHECK (
        (status != 'Signed') OR 
        (status = 'Signed' AND signed_by IS NOT NULL AND signed_at IS NOT NULL)
    );

COMMENT ON CONSTRAINT chk_encounters_signed_validation ON emr.encounters 
    IS 'Signed encounters must have signed_by and signed_at populated';

-- Ensure cancelled appointments have cancellation details
ALTER TABLE emr.appointments
    ADD CONSTRAINT chk_appointments_cancellation
    CHECK (
        (status != 'Cancelled') OR 
        (status = 'Cancelled' AND cancelled_by IS NOT NULL AND cancelled_at IS NOT NULL)
    );

-- ============================================================================
-- Performance and Data Integrity
-- ============================================================================

-- Vacuum and analyze to update statistics
VACUUM ANALYZE emr.roles;
VACUUM ANALYZE emr.permissions;
VACUUM ANALYZE emr.users;
VACUUM ANALYZE emr.user_roles;
VACUUM ANALYZE emr.role_permissions;
VACUUM ANALYZE emr.patients;
VACUUM ANALYZE emr.patient_medical_history;
VACUUM ANALYZE emr.patient_allergies;
VACUUM ANALYZE emr.patient_vital_signs;
VACUUM ANALYZE emr.appointments;
VACUUM ANALYZE emr.encounters;
VACUUM ANALYZE emr.diagnoses;
VACUUM ANALYZE emr.procedures;
VACUUM ANALYZE emr.clinical_notes;
VACUUM ANALYZE emr.medications;
VACUUM ANALYZE emr.prescriptions;
VACUUM ANALYZE emr.medication_administrations;
VACUUM ANALYZE emr.icd_codes;
VACUUM ANALYZE emr.cpt_codes;
VACUUM ANALYZE emr.drug_interactions;
VACUUM ANALYZE emr.audit_log;

-- ============================================================================
-- End of Constraints Creation Script
-- ============================================================================
