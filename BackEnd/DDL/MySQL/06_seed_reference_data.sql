-- ============================================================================
-- EMR Database Seed Data Script
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Seeds reference data and initial configuration
-- ============================================================================

USE emr_db;

-- ============================================================================
-- ROLES & PERMISSIONS SEED DATA
-- ============================================================================

-- Insert default roles
INSERT INTO roles (name, description, is_active) VALUES
('System Administrator', 'Full system access and configuration privileges', TRUE),
('Physician', 'Licensed physician with full clinical privileges', TRUE),
('Nurse Practitioner', 'Advanced practice nurse with prescribing authority', TRUE),
('Registered Nurse', 'Registered nurse with clinical documentation access', TRUE),
('Medical Assistant', 'Assists physicians with patient care and documentation', TRUE),
('Front Desk', 'Patient registration and appointment scheduling', TRUE),
('Billing Specialist', 'Access to billing and insurance information', TRUE),
('Pharmacist', 'Access to medication and prescription information', TRUE),
('Lab Technician', 'Laboratory results access and documentation', TRUE),
('Read-Only Auditor', 'Read-only access for audit and compliance purposes', TRUE)
ON DUPLICATE KEY UPDATE description = VALUES(description);

-- Insert granular permissions
INSERT INTO permissions (name, resource, action, description) VALUES
-- Patient permissions
('patient.create', 'patient', 'create', 'Create new patient records'),
('patient.read', 'patient', 'read', 'View patient information'),
('patient.update', 'patient', 'update', 'Update patient information'),
('patient.delete', 'patient', 'delete', 'Delete patient records'),

-- Encounter permissions
('encounter.create', 'encounter', 'create', 'Create clinical encounters'),
('encounter.read', 'encounter', 'read', 'View encounter documentation'),
('encounter.update', 'encounter', 'update', 'Update encounter documentation'),
('encounter.sign', 'encounter', 'sign', 'Sign and finalize encounters'),
('encounter.delete', 'encounter', 'delete', 'Delete encounter records'),

-- Prescription permissions
('prescription.create', 'prescription', 'create', 'Create new prescriptions'),
('prescription.read', 'prescription', 'read', 'View prescriptions'),
('prescription.update', 'prescription', 'update', 'Update prescriptions'),
('prescription.delete', 'prescription', 'delete', 'Delete prescriptions'),
('prescription.refill', 'prescription', 'refill', 'Approve prescription refills'),

-- Appointment permissions
('appointment.create', 'appointment', 'create', 'Schedule appointments'),
('appointment.read', 'appointment', 'read', 'View appointments'),
('appointment.update', 'appointment', 'update', 'Update appointments'),
('appointment.delete', 'appointment', 'delete', 'Cancel appointments'),

-- User management permissions
('user.create', 'user', 'create', 'Create user accounts'),
('user.read', 'user', 'read', 'View user information'),
('user.update', 'user', 'update', 'Update user accounts'),
('user.delete', 'user', 'delete', 'Delete user accounts'),
('user.assign_roles', 'user', 'assign_roles', 'Assign roles to users'),

-- Report permissions
('report.patient_statistics', 'report', 'read', 'View patient statistics reports'),
('report.clinical', 'report', 'read', 'View clinical reports'),
('report.audit', 'report', 'read', 'View audit reports'),
('report.billing', 'report', 'read', 'View billing reports'),

-- System permissions
('system.configure', 'system', 'configure', 'Configure system settings'),
('system.audit', 'system', 'audit', 'Access audit logs')
ON DUPLICATE KEY UPDATE description = VALUES(description);

-- Map permissions to roles (System Administrator - all permissions)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permissions p
WHERE r.name = 'System Administrator'
ON DUPLICATE KEY UPDATE role_id = VALUES(role_id);

-- Map permissions to roles (Physician)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permissions p
WHERE r.name = 'Physician'
  AND p.name IN (
    'patient.create', 'patient.read', 'patient.update',
    'encounter.create', 'encounter.read', 'encounter.update', 'encounter.sign',
    'prescription.create', 'prescription.read', 'prescription.update', 'prescription.refill',
    'appointment.create', 'appointment.read', 'appointment.update', 'appointment.delete',
    'report.patient_statistics', 'report.clinical'
  )
ON DUPLICATE KEY UPDATE role_id = VALUES(role_id);

-- Map permissions to roles (Nurse Practitioner)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permissions p
WHERE r.name = 'Nurse Practitioner'
  AND p.name IN (
    'patient.create', 'patient.read', 'patient.update',
    'encounter.create', 'encounter.read', 'encounter.update', 'encounter.sign',
    'prescription.create', 'prescription.read', 'prescription.update', 'prescription.refill',
    'appointment.create', 'appointment.read', 'appointment.update',
    'report.patient_statistics', 'report.clinical'
  )
ON DUPLICATE KEY UPDATE role_id = VALUES(role_id);

-- Map permissions to roles (Registered Nurse)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permissions p
WHERE r.name = 'Registered Nurse'
  AND p.name IN (
    'patient.read', 'patient.update',
    'encounter.create', 'encounter.read', 'encounter.update',
    'prescription.read',
    'appointment.read',
    'report.patient_statistics'
  )
ON DUPLICATE KEY UPDATE role_id = VALUES(role_id);

-- Map permissions to roles (Medical Assistant)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permissions p
WHERE r.name = 'Medical Assistant'
  AND p.name IN (
    'patient.read', 'patient.update',
    'encounter.read',
    'appointment.create', 'appointment.read', 'appointment.update'
  )
ON DUPLICATE KEY UPDATE role_id = VALUES(role_id);

-- Map permissions to roles (Front Desk)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permissions p
WHERE r.name = 'Front Desk'
  AND p.name IN (
    'patient.create', 'patient.read', 'patient.update',
    'appointment.create', 'appointment.read', 'appointment.update', 'appointment.delete'
  )
ON DUPLICATE KEY UPDATE role_id = VALUES(role_id);

-- Map permissions to roles (Pharmacist)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permissions p
WHERE r.name = 'Pharmacist'
  AND p.name IN (
    'patient.read',
    'prescription.read', 'prescription.refill'
  )
ON DUPLICATE KEY UPDATE role_id = VALUES(role_id);

-- Map permissions to roles (Read-Only Auditor)
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
CROSS JOIN permissions p
WHERE r.name = 'Read-Only Auditor'
  AND p.name IN (
    'patient.read',
    'encounter.read',
    'prescription.read',
    'appointment.read',
    'user.read',
    'report.audit',
    'system.audit'
  )
ON DUPLICATE KEY UPDATE role_id = VALUES(role_id);

-- ============================================================================
-- SAMPLE ICD-10 CODES (Common Diagnoses)
-- ============================================================================

INSERT INTO icd_codes (code, description, category, is_active) VALUES
-- Diabetes
('E11.9', 'Type 2 diabetes mellitus without complications', 'Endocrine', TRUE),
('E10.9', 'Type 1 diabetes mellitus without complications', 'Endocrine', TRUE),
('E11.65', 'Type 2 diabetes mellitus with hyperglycemia', 'Endocrine', TRUE),

-- Hypertension
('I10', 'Essential (primary) hypertension', 'Cardiovascular', TRUE),
('I11.0', 'Hypertensive heart disease with heart failure', 'Cardiovascular', TRUE),
('I12.9', 'Hypertensive chronic kidney disease', 'Cardiovascular', TRUE),

-- Respiratory
('J44.9', 'Chronic obstructive pulmonary disease, unspecified', 'Respiratory', TRUE),
('J45.909', 'Unspecified asthma, uncomplicated', 'Respiratory', TRUE),
('J18.9', 'Pneumonia, unspecified organism', 'Respiratory', TRUE),
('J06.9', 'Acute upper respiratory infection, unspecified', 'Respiratory', TRUE),

-- Cardiovascular
('I25.10', 'Atherosclerotic heart disease without angina pectoris', 'Cardiovascular', TRUE),
('I50.9', 'Heart failure, unspecified', 'Cardiovascular', TRUE),
('I48.91', 'Unspecified atrial fibrillation', 'Cardiovascular', TRUE),

-- Musculoskeletal
('M25.551', 'Pain in right hip', 'Musculoskeletal', TRUE),
('M25.552', 'Pain in left hip', 'Musculoskeletal', TRUE),
('M54.5', 'Low back pain', 'Musculoskeletal', TRUE),
('M79.3', 'Panniculitis, unspecified', 'Musculoskeletal', TRUE),

-- Mental Health
('F32.9', 'Major depressive disorder, single episode, unspecified', 'Mental Health', TRUE),
('F41.9', 'Anxiety disorder, unspecified', 'Mental Health', TRUE),
('F43.10', 'Post-traumatic stress disorder, unspecified', 'Mental Health', TRUE),

-- Infectious
('B34.9', 'Viral infection, unspecified', 'Infectious', TRUE),
('A09', 'Infectious gastroenteritis and colitis, unspecified', 'Infectious', TRUE),

-- General
('R50.9', 'Fever, unspecified', 'Symptoms', TRUE),
('R51.9', 'Headache, unspecified', 'Symptoms', TRUE),
('R07.9', 'Chest pain, unspecified', 'Symptoms', TRUE),
('R10.9', 'Unspecified abdominal pain', 'Symptoms', TRUE),
('Z00.00', 'Encounter for general adult medical examination without abnormal findings', 'Preventive', TRUE),
('Z23', 'Encounter for immunization', 'Preventive', TRUE)
ON DUPLICATE KEY UPDATE description = VALUES(description);

-- ============================================================================
-- SAMPLE CPT CODES (Common Procedures)
-- ============================================================================

INSERT INTO cpt_codes (code, description, category, is_active) VALUES
-- Office Visits
('99213', 'Office visit, established patient, low to moderate complexity', 'Evaluation & Management', TRUE),
('99214', 'Office visit, established patient, moderate to high complexity', 'Evaluation & Management', TRUE),
('99215', 'Office visit, established patient, high complexity', 'Evaluation & Management', TRUE),
('99203', 'Office visit, new patient, low to moderate complexity', 'Evaluation & Management', TRUE),
('99204', 'Office visit, new patient, moderate to high complexity', 'Evaluation & Management', TRUE),
('99205', 'Office visit, new patient, high complexity', 'Evaluation & Management', TRUE),

-- Preventive Medicine
('99385', 'Initial comprehensive preventive medicine, 18-39 years', 'Preventive', TRUE),
('99386', 'Initial comprehensive preventive medicine, 40-64 years', 'Preventive', TRUE),
('99395', 'Periodic comprehensive preventive medicine, 18-39 years', 'Preventive', TRUE),
('99396', 'Periodic comprehensive preventive medicine, 40-64 years', 'Preventive', TRUE),

-- Diagnostic Procedures
('93000', 'Electrocardiogram, complete', 'Diagnostic', TRUE),
('71045', 'Chest X-ray, single view', 'Diagnostic', TRUE),
('71046', 'Chest X-ray, 2 views', 'Diagnostic', TRUE),
('80053', 'Comprehensive metabolic panel', 'Laboratory', TRUE),
('85025', 'Complete blood count with differential', 'Laboratory', TRUE),
('80061', 'Lipid panel', 'Laboratory', TRUE),

-- Immunizations
('90471', 'Immunization administration, first injection', 'Immunization', TRUE),
('90472', 'Immunization administration, additional injection', 'Immunization', TRUE),
('90686', 'Influenza virus vaccine', 'Immunization', TRUE),
('90670', 'Pneumococcal conjugate vaccine', 'Immunization', TRUE),

-- Minor Procedures
('12001', 'Simple repair of superficial wounds', 'Minor Surgery', TRUE),
('11042', 'Debridement, skin, partial thickness', 'Minor Surgery', TRUE),
('69210', 'Removal of impacted ear wax', 'Minor Surgery', TRUE)
ON DUPLICATE KEY UPDATE description = VALUES(description);

-- ============================================================================
-- SAMPLE MEDICATIONS (Common Drugs)
-- ============================================================================

INSERT INTO medications (generic_name, brand_name, drug_class, dosage_forms, strengths, route, controlled_substance_schedule, is_active, warnings) VALUES
-- Cardiovascular
('Lisinopril', 'Prinivil, Zestril', 'ACE Inhibitor', 'Tablet', '5mg, 10mg, 20mg, 40mg', 'Oral', NULL, TRUE, 'Monitor blood pressure and kidney function. May cause cough.'),
('Metoprolol', 'Lopressor, Toprol-XL', 'Beta Blocker', 'Tablet', '25mg, 50mg, 100mg, 200mg', 'Oral', NULL, TRUE, 'Do not stop abruptly. Monitor heart rate and blood pressure.'),
('Amlodipine', 'Norvasc', 'Calcium Channel Blocker', 'Tablet', '2.5mg, 5mg, 10mg', 'Oral', NULL, TRUE, 'May cause peripheral edema and dizziness.'),
('Atorvastatin', 'Lipitor', 'Statin', 'Tablet', '10mg, 20mg, 40mg, 80mg', 'Oral', NULL, TRUE, 'Monitor liver enzymes. May cause muscle pain.'),

-- Diabetes
('Metformin', 'Glucophage', 'Biguanide', 'Tablet, Extended-release tablet', '500mg, 850mg, 1000mg', 'Oral', NULL, TRUE, 'Take with food. May cause GI upset. Monitor kidney function.'),
('Insulin Glargine', 'Lantus', 'Long-acting insulin', 'Solution for injection', '100 units/mL', 'Subcutaneous', NULL, TRUE, 'Monitor blood glucose. Risk of hypoglycemia. Refrigerate.'),

-- Antibiotics
('Amoxicillin', 'Amoxil', 'Penicillin antibiotic', 'Capsule, Tablet, Suspension', '250mg, 500mg, 875mg', 'Oral', NULL, TRUE, 'Complete full course. Check for penicillin allergy.'),
('Azithromycin', 'Zithromax', 'Macrolide antibiotic', 'Tablet, Suspension', '250mg, 500mg', 'Oral', NULL, TRUE, 'May prolong QT interval. Take on empty stomach.'),
('Ciprofloxacin', 'Cipro', 'Fluoroquinolone antibiotic', 'Tablet', '250mg, 500mg, 750mg', 'Oral', NULL, TRUE, 'Avoid calcium, iron supplements within 2 hours. Tendon rupture risk.'),

-- Pain Management
('Ibuprofen', 'Motrin, Advil', 'NSAID', 'Tablet, Capsule, Suspension', '200mg, 400mg, 600mg, 800mg', 'Oral', NULL, TRUE, 'Take with food. GI bleeding risk. Avoid in kidney disease.'),
('Acetaminophen', 'Tylenol', 'Analgesic/Antipyretic', 'Tablet, Capsule', '325mg, 500mg, 650mg', 'Oral', NULL, TRUE, 'Do not exceed 4000mg per day. Hepatotoxic in overdose.'),
('Hydrocodone/Acetaminophen', 'Norco, Vicodin', 'Opioid analgesic', 'Tablet', '5/325mg, 7.5/325mg, 10/325mg', 'Oral', 'II', TRUE, 'Risk of addiction. Respiratory depression. Constipation common.'),

-- Mental Health
('Sertraline', 'Zoloft', 'SSRI Antidepressant', 'Tablet', '25mg, 50mg, 100mg', 'Oral', NULL, TRUE, 'May take 4-6 weeks for effect. Do not stop abruptly.'),
('Escitalopram', 'Lexapro', 'SSRI Antidepressant', 'Tablet', '5mg, 10mg, 20mg', 'Oral', NULL, TRUE, 'Monitor for suicidal ideation especially in young adults.'),
('Alprazolam', 'Xanax', 'Benzodiazepine', 'Tablet', '0.25mg, 0.5mg, 1mg, 2mg', 'Oral', 'IV', TRUE, 'Risk of dependence. Do not stop abruptly. Avoid alcohol.'),

-- Respiratory
('Albuterol', 'ProAir, Ventolin', 'Short-acting bronchodilator', 'Inhaler', '90mcg/actuation', 'Inhalation', NULL, TRUE, 'Rescue inhaler for acute symptoms. May cause tachycardia.'),
('Fluticasone', 'Flovent', 'Inhaled corticosteroid', 'Inhaler', '44mcg, 110mcg, 220mcg', 'Inhalation', NULL, TRUE, 'Rinse mouth after use. For maintenance, not acute relief.'),

-- Gastrointestinal
('Omeprazole', 'Prilosec', 'Proton Pump Inhibitor', 'Capsule', '20mg, 40mg', 'Oral', NULL, TRUE, 'Take before meals. Long-term use may affect magnesium, B12 absorption.'),
('Ondansetron', 'Zofran', 'Antiemetic', 'Tablet, Dissolving tablet', '4mg, 8mg', 'Oral', NULL, TRUE, 'For nausea and vomiting. May prolong QT interval.')
ON DUPLICATE KEY UPDATE generic_name = VALUES(generic_name);

-- ============================================================================
-- SAMPLE DRUG INTERACTIONS (Common dangerous interactions)
-- ============================================================================

INSERT INTO drug_interactions (medication_id_1, medication_id_2, interaction_severity, description, clinical_effects, management)
SELECT 
    m1.id,
    m2.id,
    'Severe',
    'Warfarin and NSAIDs increase bleeding risk',
    'Increased risk of gastrointestinal bleeding and other hemorrhagic events',
    'Avoid combination if possible. If necessary, monitor INR closely and watch for signs of bleeding.'
FROM medications m1
CROSS JOIN medications m2
WHERE m1.generic_name = 'Warfarin' AND m2.drug_class = 'NSAID'
ON DUPLICATE KEY UPDATE description = VALUES(description);

INSERT INTO drug_interactions (medication_id_1, medication_id_2, interaction_severity, description, clinical_effects, management)
SELECT 
    m1.id,
    m2.id,
    'Moderate',
    'Metformin and contrast dye may cause lactic acidosis',
    'Risk of lactic acidosis, especially in patients with renal impairment',
    'Discontinue metformin before contrast procedures. Resume after 48 hours if renal function normal.'
FROM medications m1
CROSS JOIN medications m2
WHERE m1.generic_name = 'Metformin' AND m2.generic_name LIKE '%contrast%'
ON DUPLICATE KEY UPDATE description = VALUES(description);

-- ============================================================================
-- DEFAULT SYSTEM ADMINISTRATOR USER
-- ============================================================================
-- Password: Admin@123 (hashed with bcrypt)
-- NOTE: This is for initial setup only. Change password immediately after first login.

INSERT INTO users (
    username, 
    email, 
    password_hash, 
    first_name, 
    last_name, 
    title,
    is_active,
    created_by
) VALUES (
    'admin',
    'admin@emr-system.local',
    '$2a$10$rZ7EYnYvJGjW8VGPv9Wz4uXKx3QYqZ5YvG8VJ9Wz4uXKx3QYqZ5Yv', -- Admin@123
    'System',
    'Administrator',
    '',
    TRUE,
    1
) ON DUPLICATE KEY UPDATE email = VALUES(email);

-- Assign System Administrator role to default admin user
INSERT INTO user_roles (user_id, role_id, assigned_by)
SELECT 
    u.id,
    r.id,
    u.id
FROM users u
CROSS JOIN roles r
WHERE u.username = 'admin' 
  AND r.name = 'System Administrator'
ON DUPLICATE KEY UPDATE user_id = VALUES(user_id);

-- ============================================================================
-- MIGRATION TRACKING
-- ============================================================================

INSERT INTO schema_migrations (version, description, script_name, status)
VALUES ('1.0.1', 'Seed reference data and initial configuration', '06_seed_reference_data.sql', 'success')
ON DUPLICATE KEY UPDATE executed_at = CURRENT_TIMESTAMP;

-- ============================================================================
-- End of Seed Data Script
-- ============================================================================
