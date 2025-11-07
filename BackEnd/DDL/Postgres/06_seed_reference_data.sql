-- ============================================================================
-- EMR Database Reference Data Seeding Script (PostgreSQL)
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Seeds initial reference data and lookup tables
-- Target: PostgreSQL 18+
-- ============================================================================

\c emr_db
SET search_path TO emr, public;

-- ============================================================================
-- ROLES AND PERMISSIONS
-- ============================================================================

-- Insert default roles
INSERT INTO emr.roles (name, description, is_system_role) VALUES
('System Administrator', 'Full system access with all administrative privileges', TRUE),
('Physician', 'Licensed medical doctor with full clinical access', TRUE),
('Nurse', 'Registered nurse with clinical documentation and medication administration', TRUE),
('Nurse Practitioner', 'Advanced practice nurse with prescribing authority', TRUE),
('Physician Assistant', 'Advanced practice clinician with prescribing authority', TRUE),
('Medical Assistant', 'Clinical support staff with limited documentation access', TRUE),
('Receptionist', 'Front desk staff with scheduling and registration access', TRUE),
('Billing Specialist', 'Access to billing, coding, and financial records', TRUE),
('Lab Technician', 'Laboratory results entry and viewing', TRUE),
('Pharmacist', 'Medication management and prescription review', TRUE)
ON CONFLICT (name) DO NOTHING;

-- Insert permissions
INSERT INTO emr.permissions (name, resource, action, description) VALUES
-- User Management
('user.create', 'users', 'create', 'Create new user accounts'),
('user.read', 'users', 'read', 'View user information'),
('user.update', 'users', 'update', 'Update user information'),
('user.delete', 'users', 'delete', 'Delete user accounts'),
('user.manage_roles', 'users', 'manage', 'Assign roles to users'),

-- Patient Management
('patient.create', 'patients', 'create', 'Register new patients'),
('patient.read', 'patients', 'read', 'View patient information'),
('patient.update', 'patients', 'update', 'Update patient records'),
('patient.delete', 'patients', 'delete', 'Delete patient records'),
('patient.view_phi', 'patients', 'read', 'View protected health information'),

-- Appointment Management
('appointment.create', 'appointments', 'create', 'Schedule appointments'),
('appointment.read', 'appointments', 'read', 'View appointments'),
('appointment.update', 'appointments', 'update', 'Modify appointments'),
('appointment.delete', 'appointments', 'delete', 'Cancel appointments'),

-- Encounter Management
('encounter.create', 'encounters', 'create', 'Create clinical encounters'),
('encounter.read', 'encounters', 'read', 'View encounter documentation'),
('encounter.update', 'encounters', 'update', 'Update encounter records'),
('encounter.sign', 'encounters', 'sign', 'Sign and finalize encounters'),

-- Prescription Management
('prescription.create', 'prescriptions', 'create', 'Write prescriptions'),
('prescription.read', 'prescriptions', 'read', 'View prescriptions'),
('prescription.update', 'prescriptions', 'update', 'Modify prescriptions'),
('prescription.delete', 'prescriptions', 'delete', 'Delete prescriptions'),
('prescription.refill', 'prescriptions', 'refill', 'Authorize prescription refills'),

-- Clinical Documentation
('diagnosis.create', 'diagnoses', 'create', 'Document diagnoses'),
('diagnosis.read', 'diagnoses', 'read', 'View diagnoses'),
('procedure.create', 'procedures', 'create', 'Document procedures'),
('procedure.read', 'procedures', 'read', 'View procedures'),
('vital_signs.create', 'vital_signs', 'create', 'Record vital signs'),
('vital_signs.read', 'vital_signs', 'read', 'View vital signs'),

-- Administration
('audit.read', 'audit_log', 'read', 'View audit logs'),
('system.configure', 'system', 'configure', 'Configure system settings'),
('reports.generate', 'reports', 'generate', 'Generate reports'),
('reports.view', 'reports', 'read', 'View reports')
ON CONFLICT (name) DO NOTHING;

-- Assign permissions to System Administrator role
INSERT INTO emr.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM emr.roles r
CROSS JOIN emr.permissions p
WHERE r.name = 'System Administrator'
ON CONFLICT DO NOTHING;

-- Assign permissions to Physician role
INSERT INTO emr.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM emr.roles r
CROSS JOIN emr.permissions p
WHERE r.name = 'Physician'
  AND p.name IN (
    'patient.create', 'patient.read', 'patient.update', 'patient.view_phi',
    'appointment.create', 'appointment.read', 'appointment.update',
    'encounter.create', 'encounter.read', 'encounter.update', 'encounter.sign',
    'prescription.create', 'prescription.read', 'prescription.update', 'prescription.refill',
    'diagnosis.create', 'diagnosis.read', 'procedure.create', 'procedure.read',
    'vital_signs.read', 'vital_signs.create',
    'reports.view'
  )
ON CONFLICT DO NOTHING;

-- Assign permissions to Nurse Practitioner and PA roles
INSERT INTO emr.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM emr.roles r
CROSS JOIN emr.permissions p
WHERE r.name IN ('Nurse Practitioner', 'Physician Assistant')
  AND p.name IN (
    'patient.create', 'patient.read', 'patient.update', 'patient.view_phi',
    'appointment.create', 'appointment.read', 'appointment.update',
    'encounter.create', 'encounter.read', 'encounter.update', 'encounter.sign',
    'prescription.create', 'prescription.read', 'prescription.update', 'prescription.refill',
    'diagnosis.create', 'diagnosis.read', 'procedure.create', 'procedure.read',
    'vital_signs.read', 'vital_signs.create',
    'reports.view'
  )
ON CONFLICT DO NOTHING;

-- Assign permissions to Nurse role
INSERT INTO emr.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM emr.roles r
CROSS JOIN emr.permissions p
WHERE r.name = 'Nurse'
  AND p.name IN (
    'patient.read', 'patient.update', 'patient.view_phi',
    'appointment.read',
    'encounter.read', 'encounter.update',
    'prescription.read',
    'vital_signs.create', 'vital_signs.read',
    'procedure.read'
  )
ON CONFLICT DO NOTHING;

-- Assign permissions to Medical Assistant role
INSERT INTO emr.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM emr.roles r
CROSS JOIN emr.permissions p
WHERE r.name = 'Medical Assistant'
  AND p.name IN (
    'patient.read', 'patient.view_phi',
    'appointment.read',
    'vital_signs.create', 'vital_signs.read'
  )
ON CONFLICT DO NOTHING;

-- Assign permissions to Receptionist role
INSERT INTO emr.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM emr.roles r
CROSS JOIN emr.permissions p
WHERE r.name = 'Receptionist'
  AND p.name IN (
    'patient.create', 'patient.read', 'patient.update',
    'appointment.create', 'appointment.read', 'appointment.update', 'appointment.delete'
  )
ON CONFLICT DO NOTHING;

-- Assign permissions to Billing Specialist role
INSERT INTO emr.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM emr.roles r
CROSS JOIN emr.permissions p
WHERE r.name = 'Billing Specialist'
  AND p.name IN (
    'patient.read',
    'encounter.read',
    'diagnosis.read',
    'procedure.read',
    'reports.generate', 'reports.view'
  )
ON CONFLICT DO NOTHING;

-- Assign permissions to Pharmacist role
INSERT INTO emr.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM emr.roles r
CROSS JOIN emr.permissions p
WHERE r.name = 'Pharmacist'
  AND p.name IN (
    'patient.read', 'patient.view_phi',
    'prescription.read', 'prescription.refill'
  )
ON CONFLICT DO NOTHING;

-- ============================================================================
-- DEFAULT ADMIN USER
-- ============================================================================

-- Create default admin user (password: Admin@123 - MUST BE CHANGED ON FIRST LOGIN)
-- Password hash is bcrypt hash of "Admin@123"
INSERT INTO emr.users (
    username, 
    email, 
    password_hash,
    first_name,
    last_name,
    title,
    is_active,
    must_change_password,
    created_at,
    updated_at
) VALUES (
    'admin',
    'admin@emr-system.local',
    '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYuYkHyA1G2',
    'System',
    'Administrator',
    'Mr.',
    TRUE,
    TRUE,
    CURRENT_TIMESTAMP,
    CURRENT_TIMESTAMP
)
ON CONFLICT (username) DO NOTHING;

-- Assign System Administrator role to admin user
INSERT INTO emr.user_roles (user_id, role_id)
SELECT u.id, r.id
FROM emr.users u
CROSS JOIN emr.roles r
WHERE u.username = 'admin'
  AND r.name = 'System Administrator'
ON CONFLICT DO NOTHING;

-- ============================================================================
-- ICD-10 CODES (Sample common diagnoses)
-- ============================================================================

INSERT INTO emr.icd_codes (code, description, category, is_active) VALUES
-- Hypertension
('I10', 'Essential (primary) hypertension', 'Cardiovascular', TRUE),
('I11.0', 'Hypertensive heart disease with heart failure', 'Cardiovascular', TRUE),
('I12.9', 'Hypertensive chronic kidney disease', 'Cardiovascular', TRUE),

-- Diabetes
('E11.9', 'Type 2 diabetes mellitus without complications', 'Endocrine', TRUE),
('E11.65', 'Type 2 diabetes mellitus with hyperglycemia', 'Endocrine', TRUE),
('E11.22', 'Type 2 diabetes mellitus with diabetic chronic kidney disease', 'Endocrine', TRUE),
('E10.9', 'Type 1 diabetes mellitus without complications', 'Endocrine', TRUE),

-- Respiratory
('J44.9', 'Chronic obstructive pulmonary disease, unspecified', 'Respiratory', TRUE),
('J45.909', 'Unspecified asthma, uncomplicated', 'Respiratory', TRUE),
('J06.9', 'Acute upper respiratory infection, unspecified', 'Respiratory', TRUE),
('J18.9', 'Pneumonia, unspecified organism', 'Respiratory', TRUE),

-- Cardiovascular
('I25.10', 'Atherosclerotic heart disease of native coronary artery', 'Cardiovascular', TRUE),
('I48.91', 'Unspecified atrial fibrillation', 'Cardiovascular', TRUE),
('I50.9', 'Heart failure, unspecified', 'Cardiovascular', TRUE),

-- Mental Health
('F41.1', 'Generalized anxiety disorder', 'Mental Health', TRUE),
('F32.9', 'Major depressive disorder, single episode, unspecified', 'Mental Health', TRUE),
('F33.1', 'Major depressive disorder, recurrent, moderate', 'Mental Health', TRUE),

-- Musculoskeletal
('M54.5', 'Low back pain', 'Musculoskeletal', TRUE),
('M79.3', 'Panniculitis, unspecified', 'Musculoskeletal', TRUE),
('M25.50', 'Pain in unspecified joint', 'Musculoskeletal', TRUE),

-- Infectious
('B34.9', 'Viral infection, unspecified', 'Infectious', TRUE),
('A09', 'Infectious gastroenteritis and colitis, unspecified', 'Infectious', TRUE),

-- Other Common
('R50.9', 'Fever, unspecified', 'Symptoms', TRUE),
('R51', 'Headache', 'Symptoms', TRUE),
('R10.9', 'Unspecified abdominal pain', 'Symptoms', TRUE),
('Z00.00', 'Encounter for general adult medical examination without abnormal findings', 'Preventive', TRUE),
('Z23', 'Encounter for immunization', 'Preventive', TRUE),

-- Lipid disorders
('E78.5', 'Hyperlipidemia, unspecified', 'Endocrine', TRUE),
('E78.2', 'Mixed hyperlipidemia', 'Endocrine', TRUE),

-- Obesity
('E66.9', 'Obesity, unspecified', 'Endocrine', TRUE),
('E66.01', 'Morbid (severe) obesity due to excess calories', 'Endocrine', TRUE)
ON CONFLICT (code) DO NOTHING;

-- ============================================================================
-- CPT CODES (Sample common procedures)
-- ============================================================================

INSERT INTO emr.cpt_codes (code, description, category, relative_value_units, is_active) VALUES
-- Office Visits
('99201', 'Office visit, new patient, Level 1', 'Evaluation & Management', 1.0, TRUE),
('99202', 'Office visit, new patient, Level 2', 'Evaluation & Management', 2.0, TRUE),
('99203', 'Office visit, new patient, Level 3', 'Evaluation & Management', 3.0, TRUE),
('99204', 'Office visit, new patient, Level 4', 'Evaluation & Management', 4.5, TRUE),
('99205', 'Office visit, new patient, Level 5', 'Evaluation & Management', 6.0, TRUE),
('99211', 'Office visit, established patient, Level 1', 'Evaluation & Management', 0.5, TRUE),
('99212', 'Office visit, established patient, Level 2', 'Evaluation & Management', 1.5, TRUE),
('99213', 'Office visit, established patient, Level 3', 'Evaluation & Management', 2.5, TRUE),
('99214', 'Office visit, established patient, Level 4', 'Evaluation & Management', 4.0, TRUE),
('99215', 'Office visit, established patient, Level 5', 'Evaluation & Management', 5.5, TRUE),

-- Preventive Care
('99385', 'Initial comprehensive preventive medicine, age 18-39', 'Preventive', 3.5, TRUE),
('99386', 'Initial comprehensive preventive medicine, age 40-64', 'Preventive', 3.8, TRUE),
('99395', 'Periodic comprehensive preventive medicine, age 18-39', 'Preventive', 3.0, TRUE),
('99396', 'Periodic comprehensive preventive medicine, age 40-64', 'Preventive', 3.3, TRUE),

-- Laboratory
('80053', 'Comprehensive metabolic panel', 'Laboratory', 1.5, TRUE),
('85025', 'Complete blood count with differential', 'Laboratory', 1.2, TRUE),
('80061', 'Lipid panel', 'Laboratory', 1.0, TRUE),
('83036', 'Hemoglobin A1c level', 'Laboratory', 1.0, TRUE),
('84443', 'TSH (Thyroid stimulating hormone)', 'Laboratory', 1.0, TRUE),

-- Immunizations
('90471', 'Immunization administration, first injection', 'Immunizations', 0.8, TRUE),
('90472', 'Immunization administration, each additional injection', 'Immunizations', 0.5, TRUE),
('90686', 'Influenza virus vaccine', 'Immunizations', 1.0, TRUE),
('90732', 'Pneumococcal vaccine', 'Immunizations', 1.2, TRUE),

-- Procedures
('93000', 'Electrocardiogram, routine ECG', 'Diagnostic', 1.5, TRUE),
('71045', 'Chest X-ray, single view', 'Radiology', 2.0, TRUE),
('99000', 'Specimen handling', 'Laboratory', 0.5, TRUE)
ON CONFLICT (code) DO NOTHING;

-- ============================================================================
-- MEDICATIONS (Sample common drugs)
-- ============================================================================

INSERT INTO emr.medications (
    name, generic_name, brand_name, drug_class, 
    form, strength, unit, route, 
    controlled_substance, dea_schedule, is_active
) VALUES
-- Cardiovascular
('Lisinopril', 'Lisinopril', 'Prinivil, Zestril', 'ACE Inhibitor', 'Tablet', '10', 'mg', 'Oral', FALSE, NULL, TRUE),
('Amlodipine', 'Amlodipine', 'Norvasc', 'Calcium Channel Blocker', 'Tablet', '5', 'mg', 'Oral', FALSE, NULL, TRUE),
('Metoprolol', 'Metoprolol Succinate', 'Toprol XL', 'Beta Blocker', 'Tablet', '50', 'mg', 'Oral', FALSE, NULL, TRUE),
('Atorvastatin', 'Atorvastatin', 'Lipitor', 'Statin', 'Tablet', '20', 'mg', 'Oral', FALSE, NULL, TRUE),
('Aspirin', 'Aspirin', 'Ecotrin', 'Antiplatelet', 'Tablet', '81', 'mg', 'Oral', FALSE, NULL, TRUE),

-- Diabetes
('Metformin', 'Metformin HCl', 'Glucophage', 'Biguanide', 'Tablet', '500', 'mg', 'Oral', FALSE, NULL, TRUE),
('Insulin Glargine', 'Insulin Glargine', 'Lantus', 'Long-acting Insulin', 'Solution', '100', 'units/mL', 'Subcutaneous', FALSE, NULL, TRUE),

-- Respiratory
('Albuterol', 'Albuterol Sulfate', 'ProAir HFA', 'Beta-2 Agonist', 'Inhaler', '90', 'mcg', 'Inhalation', FALSE, NULL, TRUE),
('Fluticasone', 'Fluticasone Propionate', 'Flovent', 'Corticosteroid', 'Inhaler', '110', 'mcg', 'Inhalation', FALSE, NULL, TRUE),

-- Antibiotics
('Amoxicillin', 'Amoxicillin', 'Amoxil', 'Penicillin Antibiotic', 'Capsule', '500', 'mg', 'Oral', FALSE, NULL, TRUE),
('Azithromycin', 'Azithromycin', 'Zithromax', 'Macrolide Antibiotic', 'Tablet', '250', 'mg', 'Oral', FALSE, NULL, TRUE),

-- Pain & Inflammation
('Ibuprofen', 'Ibuprofen', 'Advil, Motrin', 'NSAID', 'Tablet', '600', 'mg', 'Oral', FALSE, NULL, TRUE),
('Acetaminophen', 'Acetaminophen', 'Tylenol', 'Analgesic', 'Tablet', '500', 'mg', 'Oral', FALSE, NULL, TRUE),

-- Mental Health
('Sertraline', 'Sertraline HCl', 'Zoloft', 'SSRI', 'Tablet', '50', 'mg', 'Oral', FALSE, NULL, TRUE),
('Escitalopram', 'Escitalopram', 'Lexapro', 'SSRI', 'Tablet', '10', 'mg', 'Oral', FALSE, NULL, TRUE),
('Alprazolam', 'Alprazolam', 'Xanax', 'Benzodiazepine', 'Tablet', '0.5', 'mg', 'Oral', TRUE, 'Schedule IV', TRUE),

-- Gastrointestinal
('Omeprazole', 'Omeprazole', 'Prilosec', 'Proton Pump Inhibitor', 'Capsule', '20', 'mg', 'Oral', FALSE, NULL, TRUE),

-- Thyroid
('Levothyroxine', 'Levothyroxine Sodium', 'Synthroid', 'Thyroid Hormone', 'Tablet', '100', 'mcg', 'Oral', FALSE, NULL, TRUE),

-- Controlled Substances
('Hydrocodone/APAP', 'Hydrocodone/Acetaminophen', 'Norco', 'Opioid Analgesic', 'Tablet', '5-325', 'mg', 'Oral', TRUE, 'Schedule II', TRUE),
('Oxycodone', 'Oxycodone HCl', 'OxyContin', 'Opioid Analgesic', 'Tablet', '10', 'mg', 'Oral', TRUE, 'Schedule II', TRUE)
ON CONFLICT (name, strength, unit) DO NOTHING;

-- ============================================================================
-- DRUG INTERACTIONS (Sample critical interactions)
-- ============================================================================

INSERT INTO emr.drug_interactions (
    medication1_id, medication2_id, severity, 
    interaction_type, description, clinical_effects
)
SELECT 
    m1.id, m2.id, 'Severe',
    'Contraindicated',
    'Concurrent use may increase bleeding risk',
    'Increased risk of gastrointestinal bleeding and hemorrhage'
FROM emr.medications m1
CROSS JOIN emr.medications m2
WHERE m1.name = 'Aspirin' AND m2.name = 'Ibuprofen'
ON CONFLICT DO NOTHING;

INSERT INTO emr.drug_interactions (
    medication1_id, medication2_id, severity, 
    interaction_type, description, clinical_effects
)
SELECT 
    m1.id, m2.id, 'Moderate',
    'Drug-Drug',
    'May increase metformin levels',
    'Monitor for signs of lactic acidosis; may need dose adjustment'
FROM emr.medications m1
CROSS JOIN emr.medications m2
WHERE m1.name = 'Metformin' AND m2.name = 'Lisinopril'
ON CONFLICT DO NOTHING;

INSERT INTO emr.drug_interactions (
    medication1_id, medication2_id, severity, 
    interaction_type, description, clinical_effects
)
SELECT 
    m1.id, m2.id, 'Severe',
    'CNS Depression',
    'Concurrent use significantly increases CNS depression',
    'Increased sedation, respiratory depression, risk of overdose'
FROM emr.medications m1
CROSS JOIN emr.medications m2
WHERE m1.name = 'Alprazolam' AND m2.name LIKE 'Hydrocodone%'
ON CONFLICT DO NOTHING;

INSERT INTO emr.drug_interactions (
    medication1_id, medication2_id, severity, 
    interaction_type, description, clinical_effects
)
SELECT 
    m1.id, m2.id, 'Moderate',
    'Drug-Drug',
    'Statins may increase myopathy risk',
    'Monitor for muscle pain, weakness, or dark urine'
FROM emr.medications m1
CROSS JOIN emr.medications m2
WHERE m1.name = 'Atorvastatin' AND m2.name = 'Amlodipine'
ON CONFLICT DO NOTHING;

-- ============================================================================
-- SCHEMA MIGRATIONS RECORD
-- ============================================================================

INSERT INTO emr.schema_migrations (version, description, applied_by) VALUES
('1.0.0', 'Initial database schema creation', 'system'),
('1.0.1', 'Created all tables', 'system'),
('1.0.2', 'Created indexes', 'system'),
('1.0.3', 'Created constraints', 'system'),
('1.0.4', 'Created views', 'system'),
('1.0.5', 'Seeded reference data', 'system')
ON CONFLICT DO NOTHING;

-- ============================================================================
-- ANALYZE TABLES
-- ============================================================================

ANALYZE emr.roles;
ANALYZE emr.permissions;
ANALYZE emr.role_permissions;
ANALYZE emr.users;
ANALYZE emr.user_roles;
ANALYZE emr.icd_codes;
ANALYZE emr.cpt_codes;
ANALYZE emr.medications;
ANALYZE emr.drug_interactions;

-- ============================================================================
-- End of Reference Data Seeding Script
-- ============================================================================
