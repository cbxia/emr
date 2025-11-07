-- ============================================================================
-- EMR Database Tables Creation Script
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates all core tables for the EMR system
-- ============================================================================

USE emr_db;

-- ============================================================================
-- USER MANAGEMENT & SECURITY TABLES
-- ============================================================================

-- Roles table: Defines system roles (Doctor, Nurse, Admin, etc.)
CREATE TABLE IF NOT EXISTS roles (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE COMMENT 'Role name (e.g., Doctor, Nurse, Administrator)',
    description VARCHAR(255) COMMENT 'Role description and responsibilities',
    is_active BOOLEAN DEFAULT TRUE COMMENT 'Whether this role is currently active',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT COMMENT 'User ID who created this role',
    updated_by BIGINT COMMENT 'User ID who last updated this role'
) ENGINE=InnoDB COMMENT='System roles for RBAC';

-- Permissions table: Granular permissions
CREATE TABLE IF NOT EXISTS permissions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE COMMENT 'Permission name (e.g., patient.read, prescription.create)',
    resource VARCHAR(50) NOT NULL COMMENT 'Resource type (patient, encounter, prescription, etc.)',
    action VARCHAR(50) NOT NULL COMMENT 'Action type (create, read, update, delete, approve)',
    description VARCHAR(255) COMMENT 'Permission description',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='Granular permissions for access control';

-- Users table: Healthcare providers, staff, administrators
CREATE TABLE IF NOT EXISTS users (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE COMMENT 'Unique username for login',
    email VARCHAR(100) NOT NULL UNIQUE COMMENT 'User email address',
    password_hash VARCHAR(255) NOT NULL COMMENT 'Bcrypt/Argon2 hashed password',
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    middle_name VARCHAR(50) COMMENT 'Middle name or initial',
    title VARCHAR(20) COMMENT 'Professional title (Dr., RN, PA, etc.)',
    specialty VARCHAR(100) COMMENT 'Medical specialty (Cardiology, Pediatrics, etc.)',
    license_number VARCHAR(50) COMMENT 'Professional license number',
    npi_number VARCHAR(10) COMMENT 'National Provider Identifier (10-digit)',
    phone VARCHAR(20),
    mobile VARCHAR(20),
    is_active BOOLEAN DEFAULT TRUE COMMENT 'Whether user account is active',
    is_deleted BOOLEAN DEFAULT FALSE COMMENT 'Soft delete flag',
    last_login_at DATETIME COMMENT 'Last successful login timestamp',
    failed_login_attempts INT DEFAULT 0 COMMENT 'Count of consecutive failed logins',
    account_locked_until DATETIME COMMENT 'Account lock expiration timestamp',
    password_changed_at DATETIME COMMENT 'Last password change timestamp',
    mfa_enabled BOOLEAN DEFAULT FALSE COMMENT 'Multi-factor authentication enabled',
    mfa_secret VARCHAR(255) COMMENT 'Encrypted MFA secret key',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT COMMENT 'User ID who created this user',
    updated_by BIGINT COMMENT 'User ID who last updated this user',
    CONSTRAINT chk_failed_login_attempts CHECK (failed_login_attempts >= 0)
) ENGINE=InnoDB COMMENT='System users (healthcare providers and staff)';

-- User-Role mapping (many-to-many)
CREATE TABLE IF NOT EXISTS user_roles (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    role_id BIGINT NOT NULL,
    assigned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    assigned_by BIGINT COMMENT 'User ID who assigned this role',
    UNIQUE KEY uk_user_roles_user_role (user_id, role_id)
) ENGINE=InnoDB COMMENT='Maps users to roles (many-to-many relationship)';

-- Role-Permission mapping (many-to-many)
CREATE TABLE IF NOT EXISTS role_permissions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    role_id BIGINT NOT NULL,
    permission_id BIGINT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    created_by BIGINT COMMENT 'User ID who granted this permission',
    UNIQUE KEY uk_role_permissions_role_permission (role_id, permission_id)
) ENGINE=InnoDB COMMENT='Maps roles to permissions (many-to-many relationship)';

-- ============================================================================
-- PATIENT MANAGEMENT TABLES
-- ============================================================================

-- Patients table: Core patient demographics
CREATE TABLE IF NOT EXISTS patients (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    mrn VARCHAR(20) NOT NULL UNIQUE COMMENT 'Medical Record Number (unique identifier)',
    ssn_encrypted VARBINARY(255) COMMENT 'Encrypted Social Security Number',
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    middle_name VARCHAR(50),
    date_of_birth DATE NOT NULL,
    gender ENUM('Male', 'Female', 'Other', 'Unknown') NOT NULL,
    blood_type ENUM('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'Unknown'),
    marital_status ENUM('Single', 'Married', 'Divorced', 'Widowed', 'Other'),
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
    primary_care_physician_id BIGINT COMMENT 'Reference to users table',
    is_active BOOLEAN DEFAULT TRUE COMMENT 'Whether patient record is active',
    is_deleted BOOLEAN DEFAULT FALSE COMMENT 'Soft delete flag',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL COMMENT 'User ID who created this patient record',
    updated_by BIGINT COMMENT 'User ID who last updated this record',
    CONSTRAINT chk_dob_past CHECK (date_of_birth <= CURDATE())
) ENGINE=InnoDB COMMENT='Patient demographics and contact information';

-- Patient Medical History
CREATE TABLE IF NOT EXISTS patient_medical_history (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    condition_name VARCHAR(255) NOT NULL COMMENT 'Name of medical condition',
    icd_code VARCHAR(10) COMMENT 'ICD-10 diagnosis code',
    diagnosed_date DATE COMMENT 'Date condition was diagnosed',
    resolved_date DATE COMMENT 'Date condition was resolved (NULL if ongoing)',
    severity ENUM('Mild', 'Moderate', 'Severe') COMMENT 'Condition severity',
    notes TEXT COMMENT 'Additional notes about the condition',
    is_active BOOLEAN DEFAULT TRUE COMMENT 'Whether condition is currently active',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
) ENGINE=InnoDB COMMENT='Patient past medical history';

-- Patient Allergies
CREATE TABLE IF NOT EXISTS patient_allergies (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    allergen VARCHAR(255) NOT NULL COMMENT 'Allergen name (medication, food, environmental)',
    allergen_type ENUM('Medication', 'Food', 'Environmental', 'Other') NOT NULL,
    reaction VARCHAR(255) NOT NULL COMMENT 'Type of allergic reaction',
    severity ENUM('Mild', 'Moderate', 'Severe', 'Life-threatening') NOT NULL,
    notes TEXT COMMENT 'Additional details about the allergy',
    onset_date DATE COMMENT 'When allergy was first identified',
    is_active BOOLEAN DEFAULT TRUE COMMENT 'Whether allergy is currently active',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
) ENGINE=InnoDB COMMENT='Patient allergies and adverse reactions';

-- Patient Vital Signs
CREATE TABLE IF NOT EXISTS patient_vital_signs (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    encounter_id BIGINT COMMENT 'Associated encounter (optional)',
    recorded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    temperature_f DECIMAL(4,1) COMMENT 'Body temperature in Fahrenheit',
    temperature_c DECIMAL(4,1) COMMENT 'Body temperature in Celsius',
    heart_rate INT COMMENT 'Heart rate in beats per minute',
    respiratory_rate INT COMMENT 'Respiratory rate in breaths per minute',
    blood_pressure_systolic INT COMMENT 'Systolic blood pressure in mmHg',
    blood_pressure_diastolic INT COMMENT 'Diastolic blood pressure in mmHg',
    oxygen_saturation DECIMAL(5,2) COMMENT 'O2 saturation percentage',
    weight_lbs DECIMAL(6,2) COMMENT 'Weight in pounds',
    weight_kg DECIMAL(6,2) COMMENT 'Weight in kilograms',
    height_inches DECIMAL(5,2) COMMENT 'Height in inches',
    height_cm DECIMAL(5,2) COMMENT 'Height in centimeters',
    bmi DECIMAL(5,2) COMMENT 'Body Mass Index (calculated)',
    pain_level INT COMMENT 'Pain level (0-10 scale)',
    notes TEXT COMMENT 'Additional notes about vital signs',
    recorded_by BIGINT NOT NULL COMMENT 'User ID who recorded vitals',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_temperature_f CHECK (temperature_f BETWEEN 85.0 AND 115.0),
    CONSTRAINT chk_heart_rate CHECK (heart_rate BETWEEN 0 AND 300),
    CONSTRAINT chk_bp_systolic CHECK (blood_pressure_systolic BETWEEN 0 AND 300),
    CONSTRAINT chk_bp_diastolic CHECK (blood_pressure_diastolic BETWEEN 0 AND 200),
    CONSTRAINT chk_oxygen_saturation CHECK (oxygen_saturation BETWEEN 0 AND 100),
    CONSTRAINT chk_pain_level CHECK (pain_level BETWEEN 0 AND 10)
) ENGINE=InnoDB COMMENT='Patient vital signs measurements';

-- ============================================================================
-- APPOINTMENT & ENCOUNTER TABLES
-- ============================================================================

-- Appointments table: Scheduling
CREATE TABLE IF NOT EXISTS appointments (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    provider_id BIGINT NOT NULL COMMENT 'Healthcare provider (from users table)',
    appointment_date DATE NOT NULL,
    appointment_time TIME NOT NULL,
    duration_minutes INT NOT NULL DEFAULT 30 COMMENT 'Appointment duration in minutes',
    appointment_type VARCHAR(50) COMMENT 'Type of appointment (Consultation, Follow-up, etc.)',
    reason VARCHAR(255) COMMENT 'Reason for visit',
    status ENUM('Scheduled', 'Confirmed', 'Checked-in', 'In-progress', 'Completed', 'Cancelled', 'No-show') NOT NULL DEFAULT 'Scheduled',
    notes TEXT COMMENT 'Appointment notes',
    cancelled_at DATETIME COMMENT 'Cancellation timestamp',
    cancelled_by BIGINT COMMENT 'User ID who cancelled',
    cancellation_reason VARCHAR(255) COMMENT 'Reason for cancellation',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT,
    CONSTRAINT chk_duration CHECK (duration_minutes > 0)
) ENGINE=InnoDB COMMENT='Patient appointment scheduling';

-- Encounters table: Clinical visits and documentation
CREATE TABLE IF NOT EXISTS encounters (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    provider_id BIGINT NOT NULL COMMENT 'Attending provider',
    appointment_id BIGINT COMMENT 'Associated appointment (if any)',
    encounter_date DATE NOT NULL,
    encounter_time TIME NOT NULL,
    encounter_type VARCHAR(50) NOT NULL COMMENT 'Office visit, ER, Inpatient, Telehealth, etc.',
    chief_complaint VARCHAR(500) COMMENT 'Patient\'s primary complaint',
    subjective_notes TEXT COMMENT 'SOAP - Subjective: Patient\'s description',
    objective_notes TEXT COMMENT 'SOAP - Objective: Clinical findings',
    assessment_notes TEXT COMMENT 'SOAP - Assessment: Diagnosis and evaluation',
    plan_notes TEXT COMMENT 'SOAP - Plan: Treatment plan and next steps',
    status ENUM('Draft', 'In-progress', 'Completed', 'Signed', 'Amended') NOT NULL DEFAULT 'Draft',
    signed_at DATETIME COMMENT 'When encounter was signed/finalized',
    signed_by BIGINT COMMENT 'Provider who signed the encounter',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
) ENGINE=InnoDB COMMENT='Clinical encounters and visit documentation';

-- ============================================================================
-- CLINICAL DOCUMENTATION TABLES
-- ============================================================================

-- Diagnoses table: ICD-10 coded diagnoses
CREATE TABLE IF NOT EXISTS diagnoses (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    patient_id BIGINT NOT NULL,
    icd_code_id BIGINT COMMENT 'Reference to icd_codes table',
    icd_code VARCHAR(10) NOT NULL COMMENT 'ICD-10 code (e.g., E11.9)',
    description VARCHAR(500) NOT NULL COMMENT 'Diagnosis description',
    diagnosis_type ENUM('Primary', 'Secondary', 'Admitting', 'Discharge') NOT NULL DEFAULT 'Primary',
    onset_date DATE COMMENT 'When condition started',
    status ENUM('Active', 'Resolved', 'Ruled-out', 'Chronic') NOT NULL DEFAULT 'Active',
    notes TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
) ENGINE=InnoDB COMMENT='Patient diagnoses linked to encounters';

-- Procedures table: CPT coded procedures
CREATE TABLE IF NOT EXISTS procedures (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    patient_id BIGINT NOT NULL,
    cpt_code_id BIGINT COMMENT 'Reference to cpt_codes table',
    cpt_code VARCHAR(10) NOT NULL COMMENT 'CPT procedure code',
    description VARCHAR(500) NOT NULL COMMENT 'Procedure description',
    performed_date DATE NOT NULL,
    performed_time TIME,
    performed_by BIGINT NOT NULL COMMENT 'Provider who performed procedure',
    location VARCHAR(100) COMMENT 'Body location or facility location',
    notes TEXT COMMENT 'Procedure notes and findings',
    status ENUM('Scheduled', 'In-progress', 'Completed', 'Cancelled') NOT NULL DEFAULT 'Completed',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT
) ENGINE=InnoDB COMMENT='Procedures performed on patients';

-- Clinical Notes (for additional documentation)
CREATE TABLE IF NOT EXISTS clinical_notes (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    encounter_id BIGINT,
    patient_id BIGINT NOT NULL,
    note_type VARCHAR(50) NOT NULL COMMENT 'Progress Note, Consultation, Discharge Summary, etc.',
    note_date DATE NOT NULL,
    note_time TIME NOT NULL,
    subject VARCHAR(255),
    content TEXT NOT NULL COMMENT 'Note content',
    author_id BIGINT NOT NULL COMMENT 'Provider who authored the note',
    cosigned_by BIGINT COMMENT 'Supervising provider cosignature',
    cosigned_at DATETIME,
    is_addendum BOOLEAN DEFAULT FALSE,
    parent_note_id BIGINT COMMENT 'If this is an addendum, reference to original note',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='Additional clinical notes and documentation';

-- ============================================================================
-- MEDICATION MANAGEMENT TABLES
-- ============================================================================

-- Medications catalog/formulary
CREATE TABLE IF NOT EXISTS medications (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    ndc_code VARCHAR(11) COMMENT 'National Drug Code',
    generic_name VARCHAR(255) NOT NULL COMMENT 'Generic medication name',
    brand_name VARCHAR(255) COMMENT 'Brand/trade name',
    drug_class VARCHAR(100) COMMENT 'Drug classification',
    dosage_forms VARCHAR(255) COMMENT 'Available forms (tablet, capsule, liquid, etc.)',
    strengths VARCHAR(255) COMMENT 'Available strengths',
    route VARCHAR(50) COMMENT 'Administration route (oral, IV, topical, etc.)',
    controlled_substance_schedule VARCHAR(5) COMMENT 'DEA schedule (I, II, III, IV, V)',
    is_active BOOLEAN DEFAULT TRUE COMMENT 'Whether medication is available',
    warnings TEXT COMMENT 'Important warnings and precautions',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='Medication formulary/catalog';

-- Prescriptions
CREATE TABLE IF NOT EXISTS prescriptions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    encounter_id BIGINT COMMENT 'Associated encounter',
    medication_id BIGINT NOT NULL,
    prescribed_by BIGINT NOT NULL COMMENT 'Prescribing provider',
    prescribed_date DATE NOT NULL,
    medication_name VARCHAR(255) NOT NULL COMMENT 'Medication name at time of prescription',
    dosage VARCHAR(100) NOT NULL COMMENT 'Dosage (e.g., 500mg)',
    route VARCHAR(50) NOT NULL COMMENT 'Route (oral, IV, etc.)',
    frequency VARCHAR(100) NOT NULL COMMENT 'Frequency (e.g., twice daily, every 6 hours)',
    duration_days INT COMMENT 'Treatment duration in days',
    quantity DECIMAL(10,2) NOT NULL COMMENT 'Quantity prescribed',
    refills_allowed INT DEFAULT 0 COMMENT 'Number of refills authorized',
    refills_remaining INT DEFAULT 0 COMMENT 'Refills still available',
    instructions TEXT COMMENT 'Special instructions (Sig)',
    indication VARCHAR(255) COMMENT 'Reason for prescription',
    start_date DATE NOT NULL,
    end_date DATE COMMENT 'Expected end date',
    status ENUM('Active', 'Completed', 'Cancelled', 'On-hold', 'Expired') NOT NULL DEFAULT 'Active',
    pharmacy_name VARCHAR(100),
    pharmacy_phone VARCHAR(20),
    is_controlled_substance BOOLEAN DEFAULT FALSE,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    created_by BIGINT NOT NULL,
    updated_by BIGINT,
    CONSTRAINT chk_quantity CHECK (quantity > 0),
    CONSTRAINT chk_refills_allowed CHECK (refills_allowed >= 0),
    CONSTRAINT chk_refills_remaining CHECK (refills_remaining >= 0)
) ENGINE=InnoDB COMMENT='Patient prescriptions';

-- Medication Administrations (for inpatient/administered meds)
CREATE TABLE IF NOT EXISTS medication_administrations (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    prescription_id BIGINT NOT NULL,
    patient_id BIGINT NOT NULL,
    medication_name VARCHAR(255) NOT NULL,
    dosage VARCHAR(100) NOT NULL,
    route VARCHAR(50) NOT NULL,
    administered_at DATETIME NOT NULL,
    administered_by BIGINT NOT NULL COMMENT 'User who administered medication',
    administration_notes TEXT,
    patient_response TEXT COMMENT 'Patient\'s response to medication',
    status ENUM('Administered', 'Refused', 'Held', 'Missed') NOT NULL DEFAULT 'Administered',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='Record of medication administrations';

-- ============================================================================
-- REFERENCE DATA TABLES
-- ============================================================================

-- ICD Codes (subset or full reference)
CREATE TABLE IF NOT EXISTS icd_codes (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(10) NOT NULL UNIQUE COMMENT 'ICD-10 code',
    description VARCHAR(500) NOT NULL COMMENT 'Code description',
    category VARCHAR(100) COMMENT 'Code category',
    is_active BOOLEAN DEFAULT TRUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='ICD-10 diagnosis codes reference';

-- CPT Codes (subset or full reference)
CREATE TABLE IF NOT EXISTS cpt_codes (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(10) NOT NULL UNIQUE COMMENT 'CPT procedure code',
    description VARCHAR(500) NOT NULL COMMENT 'Procedure description',
    category VARCHAR(100) COMMENT 'Procedure category',
    is_active BOOLEAN DEFAULT TRUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='CPT procedure codes reference';

-- Drug Interactions
CREATE TABLE IF NOT EXISTS drug_interactions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    medication_id_1 BIGINT NOT NULL COMMENT 'First medication',
    medication_id_2 BIGINT NOT NULL COMMENT 'Interacting medication',
    interaction_severity ENUM('Mild', 'Moderate', 'Severe', 'Contraindicated') NOT NULL,
    description TEXT NOT NULL COMMENT 'Description of interaction',
    clinical_effects TEXT COMMENT 'Expected clinical effects',
    management TEXT COMMENT 'How to manage the interaction',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uk_drug_interactions (medication_id_1, medication_id_2)
) ENGINE=InnoDB COMMENT='Drug-drug interaction warnings';

-- ============================================================================
-- AUDIT LOG TABLE
-- ============================================================================

-- Comprehensive audit trail for HIPAA compliance
CREATE TABLE IF NOT EXISTS audit_log (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT COMMENT 'User who performed the action',
    action VARCHAR(50) NOT NULL COMMENT 'Action type (CREATE, READ, UPDATE, DELETE, LOGIN, etc.)',
    resource_type VARCHAR(50) NOT NULL COMMENT 'Resource affected (patient, encounter, prescription, etc.)',
    resource_id BIGINT COMMENT 'ID of the affected resource',
    patient_id BIGINT COMMENT 'Patient ID (for PHI access tracking)',
    ip_address VARCHAR(45) COMMENT 'IP address of the request',
    user_agent VARCHAR(255) COMMENT 'Browser/client user agent',
    request_method VARCHAR(10) COMMENT 'HTTP method (GET, POST, PUT, DELETE)',
    request_url VARCHAR(500) COMMENT 'Requested URL/endpoint',
    changes_json JSON COMMENT 'JSON object of changes made (old vs new values)',
    status ENUM('success', 'failure', 'unauthorized') NOT NULL DEFAULT 'success',
    error_message TEXT COMMENT 'Error message if action failed',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_audit_user_id (user_id),
    INDEX idx_audit_patient_id (patient_id),
    INDEX idx_audit_resource (resource_type, resource_id),
    INDEX idx_audit_created_at (created_at),
    INDEX idx_audit_action (action)
) ENGINE=InnoDB COMMENT='Comprehensive audit trail for all system activities';

-- ============================================================================
-- End of Tables Creation Script
-- ============================================================================
