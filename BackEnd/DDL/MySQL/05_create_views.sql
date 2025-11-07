-- ============================================================================
-- EMR Database Views Creation Script
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates views for reporting, security, and data masking
-- ============================================================================

USE emr_db;

-- ============================================================================
-- PATIENT VIEWS
-- ============================================================================

-- Patient summary view (masks sensitive data)
CREATE OR REPLACE VIEW vw_patient_summary AS
SELECT 
    p.id,
    p.mrn,
    p.first_name,
    p.last_name,
    p.middle_name,
    p.date_of_birth,
    TIMESTAMPDIFF(YEAR, p.date_of_birth, CURDATE()) AS age,
    p.gender,
    p.blood_type,
    p.email,
    p.phone_mobile,
    p.city,
    p.state,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS primary_physician,
    p.is_active,
    p.created_at,
    p.updated_at
FROM patients p
LEFT JOIN users u ON p.primary_care_physician_id = u.id
WHERE p.is_deleted = FALSE;

-- Patient with active allergies view
CREATE OR REPLACE VIEW vw_patient_active_allergies AS
SELECT 
    p.id AS patient_id,
    p.mrn,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    pa.allergen,
    pa.allergen_type,
    pa.reaction,
    pa.severity,
    pa.onset_date,
    pa.notes
FROM patients p
INNER JOIN patient_allergies pa ON p.patient_id = pa.patient_id
WHERE pa.is_active = TRUE
  AND p.is_deleted = FALSE;

-- Patient current medications view
CREATE OR REPLACE VIEW vw_patient_current_medications AS
SELECT 
    p.id AS patient_id,
    p.mrn,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    pr.medication_name,
    pr.dosage,
    pr.frequency,
    pr.route,
    pr.start_date,
    pr.end_date,
    pr.refills_remaining,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS prescribed_by,
    pr.prescribed_date,
    pr.status
FROM patients p
INNER JOIN prescriptions pr ON p.id = pr.patient_id
LEFT JOIN users u ON pr.prescribed_by = u.id
WHERE pr.status = 'Active'
  AND pr.is_deleted = FALSE
  AND p.is_deleted = FALSE;

-- Patient active diagnoses view
CREATE OR REPLACE VIEW vw_patient_active_diagnoses AS
SELECT 
    p.id AS patient_id,
    p.mrn,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    d.icd_code,
    d.description,
    d.diagnosis_type,
    d.onset_date,
    e.encounter_date,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS diagnosed_by
FROM patients p
INNER JOIN diagnoses d ON p.id = d.patient_id
LEFT JOIN encounters e ON d.encounter_id = e.id
LEFT JOIN users u ON e.provider_id = u.id
WHERE d.status = 'Active'
  AND p.is_deleted = FALSE;

-- ============================================================================
-- APPOINTMENT & SCHEDULE VIEWS
-- ============================================================================

-- Today's appointments view
CREATE OR REPLACE VIEW vw_appointments_today AS
SELECT 
    a.id,
    a.appointment_date,
    a.appointment_time,
    a.duration_minutes,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.mrn,
    p.phone_mobile AS patient_phone,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    a.appointment_type,
    a.reason,
    a.status
FROM appointments a
INNER JOIN patients p ON a.patient_id = p.id
INNER JOIN users u ON a.provider_id = u.id
WHERE a.appointment_date = CURDATE()
  AND a.status NOT IN ('Cancelled', 'No-show')
ORDER BY a.appointment_time;

-- Provider schedule view
CREATE OR REPLACE VIEW vw_provider_schedule AS
SELECT 
    u.id AS provider_id,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    u.specialty,
    a.appointment_date,
    a.appointment_time,
    a.duration_minutes,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.mrn,
    a.appointment_type,
    a.status
FROM users u
INNER JOIN appointments a ON u.id = a.provider_id
INNER JOIN patients p ON a.patient_id = p.id
WHERE u.is_active = TRUE
  AND u.is_deleted = FALSE
ORDER BY u.id, a.appointment_date, a.appointment_time;

-- Upcoming appointments view (next 7 days)
CREATE OR REPLACE VIEW vw_appointments_upcoming AS
SELECT 
    a.id,
    a.appointment_date,
    a.appointment_time,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.mrn,
    p.phone_mobile,
    p.email,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    a.appointment_type,
    a.reason,
    a.status
FROM appointments a
INNER JOIN patients p ON a.patient_id = p.id
INNER JOIN users u ON a.provider_id = u.id
WHERE a.appointment_date BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 7 DAY)
  AND a.status IN ('Scheduled', 'Confirmed')
ORDER BY a.appointment_date, a.appointment_time;

-- ============================================================================
-- ENCOUNTER & CLINICAL VIEWS
-- ============================================================================

-- Recent encounters view
CREATE OR REPLACE VIEW vw_recent_encounters AS
SELECT 
    e.id,
    e.encounter_date,
    e.encounter_time,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.mrn,
    TIMESTAMPDIFF(YEAR, p.date_of_birth, e.encounter_date) AS patient_age_at_encounter,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    e.encounter_type,
    e.chief_complaint,
    e.status,
    e.created_at
FROM encounters e
INNER JOIN patients p ON e.patient_id = p.id
INNER JOIN users u ON e.provider_id = u.id
WHERE e.created_at >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
ORDER BY e.encounter_date DESC, e.encounter_time DESC;

-- Patient encounter history view
CREATE OR REPLACE VIEW vw_patient_encounter_history AS
SELECT 
    e.id AS encounter_id,
    p.id AS patient_id,
    p.mrn,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    e.encounter_date,
    e.encounter_type,
    e.chief_complaint,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    e.status,
    COUNT(DISTINCT d.id) AS diagnosis_count,
    COUNT(DISTINCT pr.id) AS procedure_count
FROM encounters e
INNER JOIN patients p ON e.patient_id = p.id
INNER JOIN users u ON e.provider_id = u.id
LEFT JOIN diagnoses d ON e.id = d.encounter_id
LEFT JOIN procedures pr ON e.id = pr.encounter_id
WHERE p.is_deleted = FALSE
GROUP BY e.id, p.id, p.mrn, p.first_name, p.last_name, 
         e.encounter_date, e.encounter_type, e.chief_complaint, 
         u.title, u.first_name, u.last_name, e.status
ORDER BY e.encounter_date DESC;

-- ============================================================================
-- MEDICATION VIEWS
-- ============================================================================

-- Prescriptions requiring refill view
CREATE OR REPLACE VIEW vw_prescriptions_refill_needed AS
SELECT 
    pr.id,
    p.mrn,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.phone_mobile,
    pr.medication_name,
    pr.dosage,
    pr.frequency,
    pr.refills_remaining,
    pr.end_date,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS prescriber
FROM prescriptions pr
INNER JOIN patients p ON pr.patient_id = p.id
INNER JOIN users u ON pr.prescribed_by = u.id
WHERE pr.status = 'Active'
  AND pr.refills_remaining = 0
  AND pr.end_date >= CURDATE()
  AND pr.is_deleted = FALSE
ORDER BY pr.end_date;

-- Expiring prescriptions view (expiring in next 30 days)
CREATE OR REPLACE VIEW vw_prescriptions_expiring_soon AS
SELECT 
    pr.id,
    p.mrn,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.phone_mobile,
    pr.medication_name,
    pr.dosage,
    pr.end_date,
    DATEDIFF(pr.end_date, CURDATE()) AS days_until_expiration,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS prescriber
FROM prescriptions pr
INNER JOIN patients p ON pr.patient_id = p.id
INNER JOIN users u ON pr.prescribed_by = u.id
WHERE pr.status = 'Active'
  AND pr.end_date BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 30 DAY)
  AND pr.is_deleted = FALSE
ORDER BY pr.end_date;

-- ============================================================================
-- REPORTING VIEWS
-- ============================================================================

-- Patient visit statistics view
CREATE OR REPLACE VIEW vw_patient_visit_statistics AS
SELECT 
    p.id AS patient_id,
    p.mrn,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    TIMESTAMPDIFF(YEAR, p.date_of_birth, CURDATE()) AS current_age,
    COUNT(DISTINCT e.id) AS total_visits,
    MAX(e.encounter_date) AS last_visit_date,
    MIN(e.encounter_date) AS first_visit_date,
    COUNT(DISTINCT d.id) AS total_diagnoses,
    COUNT(DISTINCT pr.id) AS total_prescriptions
FROM patients p
LEFT JOIN encounters e ON p.id = e.patient_id
LEFT JOIN diagnoses d ON p.id = d.patient_id
LEFT JOIN prescriptions pr ON p.id = pr.patient_id
WHERE p.is_deleted = FALSE
GROUP BY p.id, p.mrn, p.first_name, p.last_name, p.date_of_birth;

-- Provider productivity view (last 30 days)
CREATE OR REPLACE VIEW vw_provider_productivity AS
SELECT 
    u.id AS provider_id,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    u.specialty,
    COUNT(DISTINCT e.id) AS encounters_completed,
    COUNT(DISTINCT a.id) AS appointments_scheduled,
    COUNT(DISTINCT pr.id) AS prescriptions_written,
    COUNT(DISTINCT CASE WHEN a.status = 'Cancelled' THEN a.id END) AS appointments_cancelled,
    COUNT(DISTINCT CASE WHEN a.status = 'No-show' THEN a.id END) AS appointments_no_show
FROM users u
LEFT JOIN encounters e ON u.id = e.provider_id 
    AND e.encounter_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
LEFT JOIN appointments a ON u.id = a.provider_id 
    AND a.appointment_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
LEFT JOIN prescriptions pr ON u.id = pr.prescribed_by 
    AND pr.prescribed_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
WHERE u.is_active = TRUE
  AND u.is_deleted = FALSE
GROUP BY u.id, u.title, u.first_name, u.last_name, u.specialty;

-- Diagnosis frequency view (top diagnoses)
CREATE OR REPLACE VIEW vw_diagnosis_frequency AS
SELECT 
    d.icd_code,
    d.description,
    COUNT(*) AS frequency,
    COUNT(DISTINCT d.patient_id) AS unique_patients,
    MIN(d.created_at) AS first_diagnosis_date,
    MAX(d.created_at) AS last_diagnosis_date
FROM diagnoses d
WHERE d.created_at >= DATE_SUB(CURDATE(), INTERVAL 12 MONTH)
GROUP BY d.icd_code, d.description
ORDER BY frequency DESC;

-- ============================================================================
-- USER & SECURITY VIEWS
-- ============================================================================

-- Active users with roles view
CREATE OR REPLACE VIEW vw_users_with_roles AS
SELECT 
    u.id,
    u.username,
    u.email,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS full_name,
    u.specialty,
    u.npi_number,
    u.is_active,
    GROUP_CONCAT(r.name ORDER BY r.name SEPARATOR ', ') AS roles,
    u.last_login_at,
    u.created_at
FROM users u
LEFT JOIN user_roles ur ON u.id = ur.user_id
LEFT JOIN roles r ON ur.role_id = r.id
WHERE u.is_deleted = FALSE
GROUP BY u.id, u.username, u.email, u.title, u.first_name, u.last_name, 
         u.specialty, u.npi_number, u.is_active, u.last_login_at, u.created_at;

-- Recent audit activity view (last 7 days)
CREATE OR REPLACE VIEW vw_audit_recent_activity AS
SELECT 
    al.id,
    al.created_at,
    CONCAT(u.first_name, ' ', u.last_name) AS user_name,
    u.email AS user_email,
    al.action,
    al.resource_type,
    al.resource_id,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.mrn,
    al.status,
    al.ip_address
FROM audit_log al
LEFT JOIN users u ON al.user_id = u.id
LEFT JOIN patients p ON al.patient_id = p.id
WHERE al.created_at >= DATE_SUB(NOW(), INTERVAL 7 DAY)
ORDER BY al.created_at DESC;

-- PHI access audit view (patient data access tracking)
CREATE OR REPLACE VIEW vw_phi_access_audit AS
SELECT 
    al.created_at AS access_time,
    CONCAT(u.first_name, ' ', u.last_name) AS accessed_by,
    u.specialty AS user_specialty,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.mrn,
    al.action,
    al.resource_type,
    al.ip_address,
    al.status
FROM audit_log al
INNER JOIN users u ON al.user_id = u.id
INNER JOIN patients p ON al.patient_id = p.id
WHERE al.patient_id IS NOT NULL
ORDER BY al.created_at DESC;

-- ============================================================================
-- End of Views Creation Script
-- ============================================================================
