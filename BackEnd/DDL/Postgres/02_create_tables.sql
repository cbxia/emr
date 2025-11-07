-- ============================================================================
-- EMR Database Tables Creation Script (PostgreSQL)
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates all core tables for the EMR system
-- Target: PostgreSQL 18+
-- ============================================================================

\c emr_db
SET search_path TO emr, public;

-- ============================================================================
-- USER MANAGEMENT & SECURITY TABLES
-- ============================================================================

-- Roles table: Defines system roles (Doctor, Nurse, Admin, etc.)
CREATE TABLE IF NOT EXISTS emr.roles (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT,
    updated_by BIGINT
);

COMMENT ON TABLE emr.roles IS 'System roles for RBAC';
COMMENT ON COLUMN emr.roles.name IS 'Role name (e.g., Doctor, Nurse, Administrator)';
COMMENT ON COLUMN emr.roles.description IS 'Role description and responsibilities';

-- Permissions table: Granular permissions
CREATE TABLE IF NOT EXISTS emr.permissions (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    resource VARCHAR(50) NOT NULL,
    action VARCHAR(50) NOT NULL,
    description VARCHAR(255),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE emr.permissions IS 'Granular permissions for access control';
COMMENT ON COLUMN emr.permissions.name IS 'Permission name (e.g., patient.read, prescription.create)';
COMMENT ON COLUMN emr.permissions.resource IS 'Resource type (patient, encounter, prescription, etc.)';
COMMENT ON COLUMN emr.permissions.action IS 'Action type (create, read, update, delete, approve)';

-- Users table: Healthcare providers, staff, administrators
CREATE TABLE IF NOT EXISTS emr.users (
    id BIGSERIAL PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    middle_name VARCHAR(50),
    title VARCHAR(20),
    specialty VARCHAR(100),
    license_number VARCHAR(50),
    npi_number VARCHAR(10),
    phone VARCHAR(20),
    mobile VARCHAR(20),
    is_active BOOLEAN DEFAULT TRUE,
    is_deleted BOOLEAN DEFAULT FALSE,
    last_login_at TIMESTAMPTZ,
    failed_login_attempts INTEGER DEFAULT 0 CHECK (failed_login_attempts >= 0),
    account_locked_until TIMESTAMPTZ,
    password_changed_at TIMESTAMPTZ,
    mfa_enabled BOOLEAN DEFAULT FALSE,
    mfa_secret VARCHAR(255),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT,
    updated_by BIGINT
);

COMMENT ON TABLE emr.users IS 'System users (healthcare providers and staff)';
COMMENT ON COLUMN emr.users.username IS 'Unique username for login';
COMMENT ON COLUMN emr.users.password_hash IS 'Bcrypt/Argon2 hashed password';
COMMENT ON COLUMN emr.users.npi_number IS 'National Provider Identifier (10-digit)';
COMMENT ON COLUMN emr.users.mfa_enabled IS 'Multi-factor authentication enabled';

-- User-Role mapping (many-to-many)
CREATE TABLE IF NOT EXISTS emr.user_roles (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    role_id BIGINT NOT NULL,
    assigned_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    assigned_by BIGINT,
    UNIQUE(user_id, role_id)
);

COMMENT ON TABLE emr.user_roles IS 'Maps users to roles (many-to-many relationship)';

-- Role-Permission mapping (many-to-many)
CREATE TABLE IF NOT EXISTS emr.role_permissions (
    id BIGSERIAL PRIMARY KEY,
    role_id BIGINT NOT NULL,
    permission_id BIGINT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT,
    UNIQUE(role_id, permission_id)
);

COMMENT ON TABLE emr.role_permissions IS 'Maps roles to permissions (many-to-many relationship)';

-- ============================================================================
-- PATIENT MANAGEMENT TABLES
-- ============================================================================

-- Patients table: Core patient demographics
CREATE TABLE IF NOT EXISTS emr.patients (
    id BIGSERIAL PRIMARY KEY,
    mrn VARCHAR(20) NOT NULL UNIQUE,
    ssn_encrypted BYTEA,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    middle_name VARCHAR(50),
    date_of_birth DATE NOT NULL CHECK (date_of_birth <= CURRENT_DATE),
    gender emr.gender_type NOT NULL,
    blood_type emr.blood_type,
    marital_status emr.marital_status_type,
    primary_language VARCHAR(50) DEFAULT 'English',
    email VARCHAR(100),
    phone_home VARCHAR(20),
    phone_mobile VARCHAR(20),
    phone_work VARCHAR(20),
    address_line1 VARCHAR(100),
    address_line2 VARCHAR(100),
    city VARCHAR(50),
    state VARCHAR(50),
    postal_code VARCHAR(20),
    country VARCHAR(50) DEFAULT 'USA',
    emergency_contact_name VARCHAR(100),
    emergency_contact_relationship VARCHAR(50),
    emergency_contact_phone VARCHAR(20),
    insurance_provider VARCHAR(100),
    insurance_policy_number VARCHAR(50),
    insurance_group_number VARCHAR(50),
    primary_care_physician_id BIGINT,
    is_active BOOLEAN DEFAULT TRUE,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
);

COMMENT ON TABLE emr.patients IS 'Patient demographics and contact information';
COMMENT ON COLUMN emr.patients.mrn IS 'Medical Record Number (unique identifier)';
COMMENT ON COLUMN emr.patients.ssn_encrypted IS 'Encrypted Social Security Number';

-- Patient Medical History
CREATE TABLE IF NOT EXISTS emr.patient_medical_history (
    id BIGSERIAL PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    condition_name VARCHAR(255) NOT NULL,
    icd_code VARCHAR(10),
    diagnosed_date DATE,
    resolved_date DATE,
    severity emr.condition_severity,
    notes TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT,
    CONSTRAINT chk_medical_history_dates CHECK (resolved_date IS NULL OR diagnosed_date IS NULL OR resolved_date >= diagnosed_date)
);

COMMENT ON TABLE emr.patient_medical_history IS 'Patient past medical history';
COMMENT ON COLUMN emr.patient_medical_history.condition_name IS 'Name of medical condition';

-- Patient Allergies
CREATE TABLE IF NOT EXISTS emr.patient_allergies (
    id BIGSERIAL PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    allergen VARCHAR(255) NOT NULL,
    allergen_type emr.allergen_type NOT NULL,
    reaction VARCHAR(255) NOT NULL,
    severity emr.allergy_severity NOT NULL,
    notes TEXT,
    onset_date DATE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
);

COMMENT ON TABLE emr.patient_allergies IS 'Patient allergies and adverse reactions';
COMMENT ON COLUMN emr.patient_allergies.allergen IS 'Allergen name (medication, food, environmental)';

-- Patient Vital Signs
CREATE TABLE IF NOT EXISTS emr.patient_vital_signs (
    id BIGSERIAL PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    encounter_id BIGINT,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    temperature_f NUMERIC(4,1) CHECK (temperature_f IS NULL OR (temperature_f BETWEEN 85.0 AND 115.0)),
    temperature_c NUMERIC(4,1),
    heart_rate INTEGER CHECK (heart_rate IS NULL OR (heart_rate BETWEEN 0 AND 300)),
    respiratory_rate INTEGER,
    blood_pressure_systolic INTEGER CHECK (blood_pressure_systolic IS NULL OR (blood_pressure_systolic BETWEEN 0 AND 300)),
    blood_pressure_diastolic INTEGER CHECK (blood_pressure_diastolic IS NULL OR (blood_pressure_diastolic BETWEEN 0 AND 200)),
    oxygen_saturation NUMERIC(5,2) CHECK (oxygen_saturation IS NULL OR (oxygen_saturation BETWEEN 0 AND 100)),
    weight_lbs NUMERIC(6,2),
    weight_kg NUMERIC(6,2),
    height_inches NUMERIC(5,2),
    height_cm NUMERIC(5,2),
    bmi NUMERIC(5,2),
    pain_level INTEGER CHECK (pain_level IS NULL OR (pain_level BETWEEN 0 AND 10)),
    notes TEXT,
    recorded_by BIGINT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_vital_signs_blood_pressure CHECK (
        blood_pressure_systolic IS NULL 
        OR blood_pressure_diastolic IS NULL 
        OR blood_pressure_systolic > blood_pressure_diastolic
    )
);

COMMENT ON TABLE emr.patient_vital_signs IS 'Patient vital signs measurements';
COMMENT ON COLUMN emr.patient_vital_signs.temperature_f IS 'Body temperature in Fahrenheit';
COMMENT ON COLUMN emr.patient_vital_signs.heart_rate IS 'Heart rate in beats per minute';

-- ============================================================================
-- APPOINTMENT & ENCOUNTER TABLES
-- ============================================================================

-- Appointments table: Scheduling
CREATE TABLE IF NOT EXISTS emr.appointments (
    id BIGSERIAL PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    provider_id BIGINT NOT NULL,
    appointment_date DATE NOT NULL,
    appointment_time TIME NOT NULL,
    duration_minutes INTEGER NOT NULL DEFAULT 30 CHECK (duration_minutes > 0),
    appointment_type VARCHAR(50),
    reason VARCHAR(255),
    status emr.appointment_status NOT NULL DEFAULT 'Scheduled',
    notes TEXT,
    cancelled_at TIMESTAMPTZ,
    cancelled_by BIGINT,
    cancellation_reason VARCHAR(255),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
);

COMMENT ON TABLE emr.appointments IS 'Patient appointment scheduling';
COMMENT ON COLUMN emr.appointments.duration_minutes IS 'Appointment duration in minutes';

-- Encounters table: Clinical visits and documentation
CREATE TABLE IF NOT EXISTS emr.encounters (
    id BIGSERIAL PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    provider_id BIGINT NOT NULL,
    appointment_id BIGINT,
    encounter_date DATE NOT NULL,
    encounter_time TIME NOT NULL,
    encounter_type VARCHAR(50) NOT NULL,
    chief_complaint VARCHAR(500),
    subjective_notes TEXT,
    objective_notes TEXT,
    assessment_notes TEXT,
    plan_notes TEXT,
    status emr.encounter_status NOT NULL DEFAULT 'Draft',
    signed_at TIMESTAMPTZ,
    signed_by BIGINT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
);

COMMENT ON TABLE emr.encounters IS 'Clinical encounters and visit documentation';
COMMENT ON COLUMN emr.encounters.chief_complaint IS 'Patient''s primary complaint';
COMMENT ON COLUMN emr.encounters.subjective_notes IS 'SOAP - Subjective: Patient''s description';
COMMENT ON COLUMN emr.encounters.objective_notes IS 'SOAP - Objective: Clinical findings';
COMMENT ON COLUMN emr.encounters.assessment_notes IS 'SOAP - Assessment: Diagnosis and evaluation';
COMMENT ON COLUMN emr.encounters.plan_notes IS 'SOAP - Plan: Treatment plan and next steps';

-- ============================================================================
-- CLINICAL DOCUMENTATION TABLES
-- ============================================================================

-- Diagnoses table: ICD-10 coded diagnoses
CREATE TABLE IF NOT EXISTS emr.diagnoses (
    id BIGSERIAL PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    patient_id BIGINT NOT NULL,
    icd_code_id BIGINT,
    icd_code VARCHAR(10) NOT NULL,
    description VARCHAR(500) NOT NULL,
    diagnosis_type emr.diagnosis_type NOT NULL DEFAULT 'Primary',
    onset_date DATE,
    status emr.diagnosis_status NOT NULL DEFAULT 'Active',
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
);

COMMENT ON TABLE emr.diagnoses IS 'Patient diagnoses linked to encounters';
COMMENT ON COLUMN emr.diagnoses.icd_code IS 'ICD-10 code (e.g., E11.9)';

-- Procedures table: CPT coded procedures
CREATE TABLE IF NOT EXISTS emr.procedures (
    id BIGSERIAL PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    patient_id BIGINT NOT NULL,
    cpt_code_id BIGINT,
    cpt_code VARCHAR(10) NOT NULL,
    description VARCHAR(500) NOT NULL,
    performed_date DATE NOT NULL,
    performed_time TIME,
    performed_by BIGINT NOT NULL,
    location VARCHAR(100),
    notes TEXT,
    status emr.procedure_status NOT NULL DEFAULT 'Completed',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
);

COMMENT ON TABLE emr.procedures IS 'Procedures performed on patients';
COMMENT ON COLUMN emr.procedures.cpt_code IS 'CPT procedure code';

-- Clinical Notes (for additional documentation)
CREATE TABLE IF NOT EXISTS emr.clinical_notes (
    id BIGSERIAL PRIMARY KEY,
    encounter_id BIGINT,
    patient_id BIGINT NOT NULL,
    note_type VARCHAR(50) NOT NULL,
    note_date DATE NOT NULL,
    note_time TIME NOT NULL,
    subject VARCHAR(255),
    content TEXT NOT NULL,
    author_id BIGINT NOT NULL,
    cosigned_by BIGINT,
    cosigned_at TIMESTAMPTZ,
    is_addendum BOOLEAN DEFAULT FALSE,
    parent_note_id BIGINT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE emr.clinical_notes IS 'Additional clinical notes and documentation';
COMMENT ON COLUMN emr.clinical_notes.note_type IS 'Progress Note, Consultation, Discharge Summary, etc.';

-- ============================================================================
-- MEDICATION MANAGEMENT TABLES
-- ============================================================================

-- Medications catalog/formulary
CREATE TABLE IF NOT EXISTS emr.medications (
    id BIGSERIAL PRIMARY KEY,
    ndc_code VARCHAR(11),
    generic_name VARCHAR(255) NOT NULL,
    brand_name VARCHAR(255),
    drug_class VARCHAR(100),
    dosage_forms VARCHAR(255),
    strengths VARCHAR(255),
    route VARCHAR(50),
    controlled_substance_schedule VARCHAR(5),
    is_active BOOLEAN DEFAULT TRUE,
    warnings TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE emr.medications IS 'Medication formulary/catalog';
COMMENT ON COLUMN emr.medications.ndc_code IS 'National Drug Code';
COMMENT ON COLUMN emr.medications.controlled_substance_schedule IS 'DEA schedule (I, II, III, IV, V)';

-- Prescriptions
CREATE TABLE IF NOT EXISTS emr.prescriptions (
    id BIGSERIAL PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    encounter_id BIGINT,
    medication_id BIGINT NOT NULL,
    prescribed_by BIGINT NOT NULL,
    prescribed_date DATE NOT NULL,
    medication_name VARCHAR(255) NOT NULL,
    dosage VARCHAR(100) NOT NULL,
    route VARCHAR(50) NOT NULL,
    frequency VARCHAR(100) NOT NULL,
    duration_days INTEGER,
    quantity NUMERIC(10,2) NOT NULL CHECK (quantity > 0),
    refills_allowed INTEGER DEFAULT 0 CHECK (refills_allowed >= 0),
    refills_remaining INTEGER DEFAULT 0 CHECK (refills_remaining >= 0),
    instructions TEXT,
    indication VARCHAR(255),
    start_date DATE NOT NULL,
    end_date DATE,
    status emr.prescription_status NOT NULL DEFAULT 'Active',
    pharmacy_name VARCHAR(100),
    pharmacy_phone VARCHAR(20),
    is_controlled_substance BOOLEAN DEFAULT FALSE,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT,
    CONSTRAINT chk_prescriptions_date_range CHECK (end_date IS NULL OR end_date >= start_date),
    CONSTRAINT chk_prescriptions_refills CHECK (refills_remaining <= refills_allowed)
);

COMMENT ON TABLE emr.prescriptions IS 'Patient prescriptions';
COMMENT ON COLUMN emr.prescriptions.instructions IS 'Special instructions (Sig)';

-- Medication Administrations (for inpatient/administered meds)
CREATE TABLE IF NOT EXISTS emr.medication_administrations (
    id BIGSERIAL PRIMARY KEY,
    prescription_id BIGINT NOT NULL,
    patient_id BIGINT NOT NULL,
    medication_name VARCHAR(255) NOT NULL,
    dosage VARCHAR(100) NOT NULL,
    route VARCHAR(50) NOT NULL,
    administered_at TIMESTAMPTZ NOT NULL,
    administered_by BIGINT NOT NULL,
    administration_notes TEXT,
    patient_response TEXT,
    status emr.medication_admin_status NOT NULL DEFAULT 'Administered',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE emr.medication_administrations IS 'Record of medication administrations';

-- ============================================================================
-- REFERENCE DATA TABLES
-- ============================================================================

-- ICD Codes (subset or full reference)
CREATE TABLE IF NOT EXISTS emr.icd_codes (
    id BIGSERIAL PRIMARY KEY,
    code VARCHAR(10) NOT NULL UNIQUE,
    description VARCHAR(500) NOT NULL,
    category VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE emr.icd_codes IS 'ICD-10 diagnosis codes reference';
COMMENT ON COLUMN emr.icd_codes.code IS 'ICD-10 code';

-- CPT Codes (subset or full reference)
CREATE TABLE IF NOT EXISTS emr.cpt_codes (
    id BIGSERIAL PRIMARY KEY,
    code VARCHAR(10) NOT NULL UNIQUE,
    description VARCHAR(500) NOT NULL,
    category VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE emr.cpt_codes IS 'CPT procedure codes reference';
COMMENT ON COLUMN emr.cpt_codes.code IS 'CPT procedure code';

-- Drug Interactions
CREATE TABLE IF NOT EXISTS emr.drug_interactions (
    id BIGSERIAL PRIMARY KEY,
    medication_id_1 BIGINT NOT NULL,
    medication_id_2 BIGINT NOT NULL,
    interaction_severity emr.interaction_severity NOT NULL,
    description TEXT NOT NULL,
    clinical_effects TEXT,
    management TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(medication_id_1, medication_id_2)
);

COMMENT ON TABLE emr.drug_interactions IS 'Drug-drug interaction warnings';
COMMENT ON COLUMN emr.drug_interactions.description IS 'Description of interaction';

-- ============================================================================
-- AUDIT LOG TABLE
-- ============================================================================

-- Comprehensive audit trail for HIPAA compliance
CREATE TABLE IF NOT EXISTS emr.audit_log (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT,
    action VARCHAR(50) NOT NULL,
    resource_type VARCHAR(50) NOT NULL,
    resource_id BIGINT,
    patient_id BIGINT,
    ip_address INET,
    user_agent VARCHAR(255),
    request_method VARCHAR(10),
    request_url VARCHAR(500),
    changes_json JSONB,
    status emr.audit_status NOT NULL DEFAULT 'success',
    error_message TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE emr.audit_log IS 'Comprehensive audit trail for all system activities';
COMMENT ON COLUMN emr.audit_log.action IS 'Action type (CREATE, READ, UPDATE, DELETE, LOGIN, etc.)';
COMMENT ON COLUMN emr.audit_log.changes_json IS 'JSON object of changes made (old vs new values)';

-- ============================================================================
-- Create Triggers for automatic updated_at timestamp updates
-- ============================================================================

CREATE TRIGGER update_roles_updated_at BEFORE UPDATE ON emr.roles
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_permissions_updated_at BEFORE UPDATE ON emr.permissions
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON emr.users
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_patients_updated_at BEFORE UPDATE ON emr.patients
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_patient_medical_history_updated_at BEFORE UPDATE ON emr.patient_medical_history
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_patient_allergies_updated_at BEFORE UPDATE ON emr.patient_allergies
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_appointments_updated_at BEFORE UPDATE ON emr.appointments
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_encounters_updated_at BEFORE UPDATE ON emr.encounters
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_diagnoses_updated_at BEFORE UPDATE ON emr.diagnoses
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_procedures_updated_at BEFORE UPDATE ON emr.procedures
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_clinical_notes_updated_at BEFORE UPDATE ON emr.clinical_notes
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_medications_updated_at BEFORE UPDATE ON emr.medications
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_prescriptions_updated_at BEFORE UPDATE ON emr.prescriptions
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_icd_codes_updated_at BEFORE UPDATE ON emr.icd_codes
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_cpt_codes_updated_at BEFORE UPDATE ON emr.cpt_codes
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

CREATE TRIGGER update_drug_interactions_updated_at BEFORE UPDATE ON emr.drug_interactions
    FOR EACH ROW EXECUTE FUNCTION emr.update_updated_at_column();

-- ============================================================================
-- End of Tables Creation Script
-- ============================================================================
