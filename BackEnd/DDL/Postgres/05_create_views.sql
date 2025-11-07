-- ============================================================================
-- EMR Database Views Creation Script (PostgreSQL)
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates views for reporting, security, and data masking
-- Target: PostgreSQL 18+
-- ============================================================================

\c emr_db
SET search_path TO emr, public;

-- ============================================================================
-- PATIENT VIEWS
-- ============================================================================

-- Patient summary view (masks sensitive data)
CREATE OR REPLACE VIEW emr.vw_patient_summary AS
SELECT 
    p.id,
    p.mrn,
    p.first_name,
    p.last_name,
    p.middle_name,
    p.date_of_birth,
    EXTRACT(YEAR FROM AGE(p.date_of_birth)) AS age,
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
FROM emr.patients p
LEFT JOIN emr.users u ON p.primary_care_physician_id = u.id
WHERE p.is_deleted = FALSE;

COMMENT ON VIEW emr.vw_patient_summary IS 'Patient summary with masked sensitive data (SSN excluded)';

-- Patient with active allergies view
CREATE OR REPLACE VIEW emr.vw_patient_active_allergies AS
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
FROM emr.patients p
INNER JOIN emr.patient_allergies pa ON p.id = pa.patient_id
WHERE pa.is_active = TRUE
  AND p.is_deleted = FALSE;

COMMENT ON VIEW emr.vw_patient_active_allergies IS 'Active patient allergies for clinical decision support';

-- Patient current medications view
CREATE OR REPLACE VIEW emr.vw_patient_current_medications AS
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
FROM emr.patients p
INNER JOIN emr.prescriptions pr ON p.id = pr.patient_id
LEFT JOIN emr.users u ON pr.prescribed_by = u.id
WHERE pr.status = 'Active'
  AND pr.is_deleted = FALSE
  AND p.is_deleted = FALSE;

COMMENT ON VIEW emr.vw_patient_current_medications IS 'Current active medications for each patient';

-- Patient active diagnoses view
CREATE OR REPLACE VIEW emr.vw_patient_active_diagnoses AS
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
FROM emr.patients p
INNER JOIN emr.diagnoses d ON p.id = d.patient_id
LEFT JOIN emr.encounters e ON d.encounter_id = e.id
LEFT JOIN emr.users u ON e.provider_id = u.id
WHERE d.status = 'Active'
  AND p.is_deleted = FALSE;

COMMENT ON VIEW emr.vw_patient_active_diagnoses IS 'Active diagnoses for problem list';

-- ============================================================================
-- APPOINTMENT & SCHEDULE VIEWS
-- ============================================================================

-- Today's appointments view
CREATE OR REPLACE VIEW emr.vw_appointments_today AS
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
FROM emr.appointments a
INNER JOIN emr.patients p ON a.patient_id = p.id
INNER JOIN emr.users u ON a.provider_id = u.id
WHERE a.appointment_date = CURRENT_DATE
  AND a.status NOT IN ('Cancelled', 'No-show')
ORDER BY a.appointment_time;

COMMENT ON VIEW emr.vw_appointments_today IS 'Today''s scheduled appointments';

-- Provider schedule view
CREATE OR REPLACE VIEW emr.vw_provider_schedule AS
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
FROM emr.users u
INNER JOIN emr.appointments a ON u.id = a.provider_id
INNER JOIN emr.patients p ON a.patient_id = p.id
WHERE u.is_active = TRUE
  AND u.is_deleted = FALSE
ORDER BY u.id, a.appointment_date, a.appointment_time;

COMMENT ON VIEW emr.vw_provider_schedule IS 'Provider appointment schedules';

-- Upcoming appointments view (next 7 days)
CREATE OR REPLACE VIEW emr.vw_appointments_upcoming AS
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
    a.status,
    a.appointment_date - CURRENT_DATE AS days_until_appointment
FROM emr.appointments a
INNER JOIN emr.patients p ON a.patient_id = p.id
INNER JOIN emr.users u ON a.provider_id = u.id
WHERE a.appointment_date BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '7 days'
  AND a.status IN ('Scheduled', 'Confirmed')
ORDER BY a.appointment_date, a.appointment_time;

COMMENT ON VIEW emr.vw_appointments_upcoming IS 'Appointments in the next 7 days for reminder notifications';

-- ============================================================================
-- ENCOUNTER & CLINICAL VIEWS
-- ============================================================================

-- Recent encounters view (last 30 days)
CREATE OR REPLACE VIEW emr.vw_recent_encounters AS
SELECT 
    e.id,
    e.encounter_date,
    e.encounter_time,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.mrn,
    EXTRACT(YEAR FROM AGE(e.encounter_date, p.date_of_birth)) AS patient_age_at_encounter,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    e.encounter_type,
    e.chief_complaint,
    e.status,
    e.created_at
FROM emr.encounters e
INNER JOIN emr.patients p ON e.patient_id = p.id
INNER JOIN emr.users u ON e.provider_id = u.id
WHERE e.created_at >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY e.encounter_date DESC, e.encounter_time DESC;

COMMENT ON VIEW emr.vw_recent_encounters IS 'Encounters from the last 30 days';

-- Patient encounter history view
CREATE OR REPLACE VIEW emr.vw_patient_encounter_history AS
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
FROM emr.encounters e
INNER JOIN emr.patients p ON e.patient_id = p.id
INNER JOIN emr.users u ON e.provider_id = u.id
LEFT JOIN emr.diagnoses d ON e.id = d.encounter_id
LEFT JOIN emr.procedures pr ON e.id = pr.encounter_id
WHERE p.is_deleted = FALSE
GROUP BY e.id, p.id, p.mrn, p.first_name, p.last_name, 
         e.encounter_date, e.encounter_type, e.chief_complaint, 
         u.title, u.first_name, u.last_name, e.status
ORDER BY e.encounter_date DESC;

COMMENT ON VIEW emr.vw_patient_encounter_history IS 'Comprehensive patient encounter history with counts';

-- Unsigned encounters view (needs attention)
CREATE OR REPLACE VIEW emr.vw_unsigned_encounters AS
SELECT 
    e.id,
    e.encounter_date,
    e.encounter_time,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.mrn,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    e.encounter_type,
    e.status,
    e.created_at,
    CURRENT_DATE - e.encounter_date AS days_pending
FROM emr.encounters e
INNER JOIN emr.patients p ON e.patient_id = p.id
INNER JOIN emr.users u ON e.provider_id = u.id
WHERE e.status IN ('Draft', 'In-progress', 'Completed')
  AND e.signed_at IS NULL
ORDER BY e.encounter_date;

COMMENT ON VIEW emr.vw_unsigned_encounters IS 'Encounters pending signature for compliance tracking';

-- ============================================================================
-- MEDICATION VIEWS
-- ============================================================================

-- Prescriptions requiring refill view
CREATE OR REPLACE VIEW emr.vw_prescriptions_refill_needed AS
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
FROM emr.prescriptions pr
INNER JOIN emr.patients p ON pr.patient_id = p.id
INNER JOIN emr.users u ON pr.prescribed_by = u.id
WHERE pr.status = 'Active'
  AND pr.refills_remaining = 0
  AND pr.end_date >= CURRENT_DATE
  AND pr.is_deleted = FALSE
ORDER BY pr.end_date;

COMMENT ON VIEW emr.vw_prescriptions_refill_needed IS 'Prescriptions with no refills remaining';

-- Expiring prescriptions view (expiring in next 30 days)
CREATE OR REPLACE VIEW emr.vw_prescriptions_expiring_soon AS
SELECT 
    pr.id,
    p.mrn,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.phone_mobile,
    pr.medication_name,
    pr.dosage,
    pr.end_date,
    pr.end_date - CURRENT_DATE AS days_until_expiration,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS prescriber
FROM emr.prescriptions pr
INNER JOIN emr.patients p ON pr.patient_id = p.id
INNER JOIN emr.users u ON pr.prescribed_by = u.id
WHERE pr.status = 'Active'
  AND pr.end_date BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '30 days'
  AND pr.is_deleted = FALSE
ORDER BY pr.end_date;

COMMENT ON VIEW emr.vw_prescriptions_expiring_soon IS 'Prescriptions expiring within 30 days';

-- ============================================================================
-- REPORTING VIEWS
-- ============================================================================

-- Patient visit statistics view
CREATE OR REPLACE VIEW emr.vw_patient_visit_statistics AS
SELECT 
    p.id AS patient_id,
    p.mrn,
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    EXTRACT(YEAR FROM AGE(p.date_of_birth)) AS current_age,
    COUNT(DISTINCT e.id) AS total_visits,
    MAX(e.encounter_date) AS last_visit_date,
    MIN(e.encounter_date) AS first_visit_date,
    COUNT(DISTINCT d.id) AS total_diagnoses,
    COUNT(DISTINCT pr.id) AS total_prescriptions
FROM emr.patients p
LEFT JOIN emr.encounters e ON p.id = e.patient_id
LEFT JOIN emr.diagnoses d ON p.id = d.patient_id
LEFT JOIN emr.prescriptions pr ON p.id = pr.patient_id
WHERE p.is_deleted = FALSE
GROUP BY p.id, p.mrn, p.first_name, p.last_name, p.date_of_birth;

COMMENT ON VIEW emr.vw_patient_visit_statistics IS 'Patient visit and utilization statistics';

-- Provider productivity view (last 30 days)
CREATE OR REPLACE VIEW emr.vw_provider_productivity AS
SELECT 
    u.id AS provider_id,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    u.specialty,
    COUNT(DISTINCT e.id) FILTER (WHERE e.encounter_date >= CURRENT_DATE - INTERVAL '30 days') AS encounters_completed,
    COUNT(DISTINCT a.id) FILTER (WHERE a.appointment_date >= CURRENT_DATE - INTERVAL '30 days') AS appointments_scheduled,
    COUNT(DISTINCT pr.id) FILTER (WHERE pr.prescribed_date >= CURRENT_DATE - INTERVAL '30 days') AS prescriptions_written,
    COUNT(DISTINCT a.id) FILTER (WHERE a.status = 'Cancelled' AND a.appointment_date >= CURRENT_DATE - INTERVAL '30 days') AS appointments_cancelled,
    COUNT(DISTINCT a.id) FILTER (WHERE a.status = 'No-show' AND a.appointment_date >= CURRENT_DATE - INTERVAL '30 days') AS appointments_no_show
FROM emr.users u
LEFT JOIN emr.encounters e ON u.id = e.provider_id
LEFT JOIN emr.appointments a ON u.id = a.provider_id
LEFT JOIN emr.prescriptions pr ON u.id = pr.prescribed_by
WHERE u.is_active = TRUE
  AND u.is_deleted = FALSE
GROUP BY u.id, u.title, u.first_name, u.last_name, u.specialty;

COMMENT ON VIEW emr.vw_provider_productivity IS 'Provider productivity metrics for last 30 days';

-- Diagnosis frequency view (last 12 months)
CREATE OR REPLACE VIEW emr.vw_diagnosis_frequency AS
SELECT 
    d.icd_code,
    d.description,
    COUNT(*) AS frequency,
    COUNT(DISTINCT d.patient_id) AS unique_patients,
    MIN(d.created_at) AS first_diagnosis_date,
    MAX(d.created_at) AS last_diagnosis_date
FROM emr.diagnoses d
WHERE d.created_at >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY d.icd_code, d.description
ORDER BY frequency DESC;

COMMENT ON VIEW emr.vw_diagnosis_frequency IS 'Most common diagnoses in the last 12 months';

-- Appointment no-show rate by provider
CREATE OR REPLACE VIEW emr.vw_provider_no_show_rates AS
SELECT 
    u.id AS provider_id,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
    u.specialty,
    COUNT(*) AS total_appointments,
    COUNT(*) FILTER (WHERE a.status = 'No-show') AS no_shows,
    COUNT(*) FILTER (WHERE a.status = 'Cancelled') AS cancellations,
    ROUND(100.0 * COUNT(*) FILTER (WHERE a.status = 'No-show') / NULLIF(COUNT(*), 0), 2) AS no_show_rate,
    ROUND(100.0 * COUNT(*) FILTER (WHERE a.status = 'Cancelled') / NULLIF(COUNT(*), 0), 2) AS cancellation_rate
FROM emr.users u
INNER JOIN emr.appointments a ON u.id = a.provider_id
WHERE a.appointment_date >= CURRENT_DATE - INTERVAL '90 days'
GROUP BY u.id, u.title, u.first_name, u.last_name, u.specialty
HAVING COUNT(*) > 0
ORDER BY no_show_rate DESC;

COMMENT ON VIEW emr.vw_provider_no_show_rates IS 'Provider appointment no-show and cancellation rates (last 90 days)';

-- ============================================================================
-- USER & SECURITY VIEWS
-- ============================================================================

-- Active users with roles view
CREATE OR REPLACE VIEW emr.vw_users_with_roles AS
SELECT 
    u.id,
    u.username,
    u.email,
    CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS full_name,
    u.specialty,
    u.npi_number,
    u.is_active,
    STRING_AGG(r.name, ', ' ORDER BY r.name) AS roles,
    u.last_login_at,
    u.created_at
FROM emr.users u
LEFT JOIN emr.user_roles ur ON u.id = ur.user_id
LEFT JOIN emr.roles r ON ur.role_id = r.id
WHERE u.is_deleted = FALSE
GROUP BY u.id, u.username, u.email, u.title, u.first_name, u.last_name, 
         u.specialty, u.npi_number, u.is_active, u.last_login_at, u.created_at;

COMMENT ON VIEW emr.vw_users_with_roles IS 'Active users with their assigned roles';

-- Recent audit activity view (last 7 days)
CREATE OR REPLACE VIEW emr.vw_audit_recent_activity AS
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
FROM emr.audit_log al
LEFT JOIN emr.users u ON al.user_id = u.id
LEFT JOIN emr.patients p ON al.patient_id = p.id
WHERE al.created_at >= CURRENT_TIMESTAMP - INTERVAL '7 days'
ORDER BY al.created_at DESC;

COMMENT ON VIEW emr.vw_audit_recent_activity IS 'Audit activity from the last 7 days';

-- PHI access audit view (patient data access tracking)
CREATE OR REPLACE VIEW emr.vw_phi_access_audit AS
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
FROM emr.audit_log al
INNER JOIN emr.users u ON al.user_id = u.id
INNER JOIN emr.patients p ON al.patient_id = p.id
WHERE al.patient_id IS NOT NULL
ORDER BY al.created_at DESC;

COMMENT ON VIEW emr.vw_phi_access_audit IS 'PHI access tracking for HIPAA compliance';

-- Failed login attempts view
CREATE OR REPLACE VIEW emr.vw_failed_login_attempts AS
SELECT 
    al.created_at,
    CONCAT(u.first_name, ' ', u.last_name) AS user_name,
    u.username,
    u.email,
    al.ip_address,
    al.error_message,
    u.failed_login_attempts AS current_failed_count,
    u.account_locked_until
FROM emr.audit_log al
INNER JOIN emr.users u ON al.user_id = u.id
WHERE al.action = 'LOGIN'
  AND al.status = 'failure'
  AND al.created_at >= CURRENT_TIMESTAMP - INTERVAL '24 hours'
ORDER BY al.created_at DESC;

COMMENT ON VIEW emr.vw_failed_login_attempts IS 'Failed login attempts in the last 24 hours for security monitoring';

-- ============================================================================
-- MATERIALIZED VIEWS (for performance on large datasets)
-- ============================================================================

-- Materialized view for dashboard statistics (refresh daily)
CREATE MATERIALIZED VIEW emr.mv_dashboard_statistics AS
SELECT 
    CURRENT_DATE AS report_date,
    COUNT(DISTINCT p.id) FILTER (WHERE p.created_at >= CURRENT_DATE - INTERVAL '30 days') AS new_patients_30d,
    COUNT(DISTINCT e.id) FILTER (WHERE e.encounter_date >= CURRENT_DATE - INTERVAL '30 days') AS encounters_30d,
    COUNT(DISTINCT a.id) FILTER (WHERE a.appointment_date >= CURRENT_DATE - INTERVAL '30 days') AS appointments_30d,
    COUNT(DISTINCT pr.id) FILTER (WHERE pr.prescribed_date >= CURRENT_DATE - INTERVAL '30 days') AS prescriptions_30d,
    COUNT(DISTINCT e.id) FILTER (WHERE e.status IN ('Draft', 'In-progress', 'Completed') AND e.signed_at IS NULL) AS unsigned_encounters,
    COUNT(DISTINCT a.id) FILTER (WHERE a.appointment_date = CURRENT_DATE AND a.status NOT IN ('Cancelled', 'No-show')) AS appointments_today
FROM emr.patients p
CROSS JOIN emr.encounters e
CROSS JOIN emr.appointments a
CROSS JOIN emr.prescriptions pr;

CREATE UNIQUE INDEX ON emr.mv_dashboard_statistics (report_date);

COMMENT ON MATERIALIZED VIEW emr.mv_dashboard_statistics IS 'Dashboard statistics - refresh daily';

-- Function to refresh materialized views
CREATE OR REPLACE FUNCTION emr.refresh_materialized_views()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY emr.mv_dashboard_statistics;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.refresh_materialized_views() IS 'Refresh all materialized views';

-- ============================================================================
-- End of Views Creation Script
-- ============================================================================
