-- ============================================================================
-- EMR Database Stored Procedures Creation Script
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Creates stored procedures for business logic
-- ============================================================================

USE emr_db;

DELIMITER $$

-- ============================================================================
-- PATIENT MANAGEMENT PROCEDURES
-- ============================================================================

-- Procedure to create a new patient with validation
CREATE PROCEDURE sp_create_patient(
    IN p_mrn VARCHAR(20),
    IN p_first_name VARCHAR(50),
    IN p_last_name VARCHAR(50),
    IN p_middle_name VARCHAR(50),
    IN p_date_of_birth DATE,
    IN p_gender ENUM('Male', 'Female', 'Other', 'Unknown'),
    IN p_email VARCHAR(100),
    IN p_phone_mobile VARCHAR(20),
    IN p_created_by BIGINT,
    OUT p_patient_id BIGINT,
    OUT p_status VARCHAR(50),
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_count INT DEFAULT 0;
    
    -- Check if MRN already exists
    SELECT COUNT(*) INTO v_count FROM patients WHERE mrn = p_mrn AND is_deleted = FALSE;
    
    IF v_count > 0 THEN
        SET p_status = 'ERROR';
        SET p_message = 'Patient with this MRN already exists';
        SET p_patient_id = NULL;
    ELSE
        -- Insert new patient
        INSERT INTO patients (
            mrn, first_name, last_name, middle_name, date_of_birth, 
            gender, email, phone_mobile, created_by
        ) VALUES (
            p_mrn, p_first_name, p_last_name, p_middle_name, p_date_of_birth,
            p_gender, p_email, p_phone_mobile, p_created_by
        );
        
        SET p_patient_id = LAST_INSERT_ID();
        SET p_status = 'SUCCESS';
        SET p_message = 'Patient created successfully';
    END IF;
END$$

-- Procedure to get patient summary with allergies and active medications
CREATE PROCEDURE sp_get_patient_summary(
    IN p_patient_id BIGINT
)
BEGIN
    -- Patient demographics
    SELECT 
        id, mrn, first_name, last_name, middle_name, date_of_birth,
        TIMESTAMPDIFF(YEAR, date_of_birth, CURDATE()) AS age,
        gender, blood_type, email, phone_mobile, 
        primary_care_physician_id, is_active
    FROM patients
    WHERE id = p_patient_id AND is_deleted = FALSE;
    
    -- Active allergies
    SELECT 
        allergen, allergen_type, reaction, severity, notes
    FROM patient_allergies
    WHERE patient_id = p_patient_id AND is_active = TRUE
    ORDER BY severity DESC, allergen;
    
    -- Active medications
    SELECT 
        medication_name, dosage, frequency, route, 
        start_date, end_date, refills_remaining, status
    FROM prescriptions
    WHERE patient_id = p_patient_id 
      AND status = 'Active' 
      AND is_deleted = FALSE
    ORDER BY start_date DESC;
    
    -- Active diagnoses
    SELECT 
        icd_code, description, diagnosis_type, onset_date, status
    FROM diagnoses
    WHERE patient_id = p_patient_id AND status = 'Active'
    ORDER BY onset_date DESC;
END$$

-- ============================================================================
-- MEDICATION MANAGEMENT PROCEDURES
-- ============================================================================

-- Procedure to check drug interactions before prescribing
CREATE PROCEDURE sp_check_drug_interactions(
    IN p_patient_id BIGINT,
    IN p_new_medication_id BIGINT,
    OUT p_has_interactions BOOLEAN,
    OUT p_interaction_count INT
)
BEGIN
    DECLARE v_count INT DEFAULT 0;
    
    -- Check for interactions with current active medications
    SELECT COUNT(*) INTO v_count
    FROM prescriptions pr
    INNER JOIN drug_interactions di ON (
        (di.medication_id_1 = pr.medication_id AND di.medication_id_2 = p_new_medication_id)
        OR
        (di.medication_id_2 = pr.medication_id AND di.medication_id_1 = p_new_medication_id)
    )
    WHERE pr.patient_id = p_patient_id
      AND pr.status = 'Active'
      AND pr.is_deleted = FALSE
      AND di.interaction_severity IN ('Severe', 'Contraindicated');
    
    SET p_interaction_count = v_count;
    SET p_has_interactions = v_count > 0;
    
    -- Return interaction details if any exist
    IF v_count > 0 THEN
        SELECT 
            pr.medication_name AS current_medication,
            m.generic_name AS new_medication,
            di.interaction_severity,
            di.description,
            di.clinical_effects,
            di.management
        FROM prescriptions pr
        INNER JOIN drug_interactions di ON (
            (di.medication_id_1 = pr.medication_id AND di.medication_id_2 = p_new_medication_id)
            OR
            (di.medication_id_2 = pr.medication_id AND di.medication_id_1 = p_new_medication_id)
        )
        INNER JOIN medications m ON m.id = p_new_medication_id
        WHERE pr.patient_id = p_patient_id
          AND pr.status = 'Active'
          AND pr.is_deleted = FALSE
        ORDER BY di.interaction_severity DESC;
    END IF;
END$$

-- Procedure to check medication allergies
CREATE PROCEDURE sp_check_medication_allergy(
    IN p_patient_id BIGINT,
    IN p_medication_name VARCHAR(255),
    OUT p_has_allergy BOOLEAN,
    OUT p_allergy_count INT
)
BEGIN
    DECLARE v_count INT DEFAULT 0;
    
    -- Check if patient has documented allergy to this medication or drug class
    SELECT COUNT(*) INTO v_count
    FROM patient_allergies
    WHERE patient_id = p_patient_id
      AND is_active = TRUE
      AND allergen_type = 'Medication'
      AND (
          LOWER(allergen) = LOWER(p_medication_name)
          OR LOWER(p_medication_name) LIKE CONCAT('%', LOWER(allergen), '%')
      );
    
    SET p_allergy_count = v_count;
    SET p_has_allergy = v_count > 0;
    
    -- Return allergy details if any exist
    IF v_count > 0 THEN
        SELECT 
            allergen, reaction, severity, notes
        FROM patient_allergies
        WHERE patient_id = p_patient_id
          AND is_active = TRUE
          AND allergen_type = 'Medication'
          AND (
              LOWER(allergen) = LOWER(p_medication_name)
              OR LOWER(p_medication_name) LIKE CONCAT('%', LOWER(allergen), '%')
          )
        ORDER BY severity DESC;
    END IF;
END$$

-- Procedure to create prescription with safety checks
CREATE PROCEDURE sp_create_prescription(
    IN p_patient_id BIGINT,
    IN p_encounter_id BIGINT,
    IN p_medication_id BIGINT,
    IN p_medication_name VARCHAR(255),
    IN p_dosage VARCHAR(100),
    IN p_route VARCHAR(50),
    IN p_frequency VARCHAR(100),
    IN p_quantity DECIMAL(10,2),
    IN p_refills_allowed INT,
    IN p_instructions TEXT,
    IN p_prescribed_by BIGINT,
    OUT p_prescription_id BIGINT,
    OUT p_status VARCHAR(50),
    OUT p_message VARCHAR(500)
)
BEGIN
    DECLARE v_has_interaction BOOLEAN DEFAULT FALSE;
    DECLARE v_has_allergy BOOLEAN DEFAULT FALSE;
    DECLARE v_interaction_count INT DEFAULT 0;
    DECLARE v_allergy_count INT DEFAULT 0;
    
    -- Check for drug interactions
    CALL sp_check_drug_interactions(p_patient_id, p_medication_id, v_has_interaction, v_interaction_count);
    
    -- Check for allergies
    CALL sp_check_medication_allergy(p_patient_id, p_medication_name, v_has_allergy, v_allergy_count);
    
    -- If critical issues found, return error
    IF v_has_allergy THEN
        SET p_status = 'ERROR';
        SET p_message = CONCAT('ALLERGY ALERT: Patient has documented allergy to this medication (', v_allergy_count, ' allergies found)');
        SET p_prescription_id = NULL;
    ELSEIF v_has_interaction THEN
        SET p_status = 'WARNING';
        SET p_message = CONCAT('INTERACTION WARNING: Severe drug interactions detected (', v_interaction_count, ' interactions found). Review before prescribing.');
        
        -- Still create prescription but flag for review
        INSERT INTO prescriptions (
            patient_id, encounter_id, medication_id, medication_name,
            dosage, route, frequency, quantity, refills_allowed, refills_remaining,
            instructions, prescribed_by, prescribed_date, start_date,
            status, created_by
        ) VALUES (
            p_patient_id, p_encounter_id, p_medication_id, p_medication_name,
            p_dosage, p_route, p_frequency, p_quantity, p_refills_allowed, p_refills_allowed,
            CONCAT('INTERACTION WARNING: ', p_instructions), p_prescribed_by, CURDATE(), CURDATE(),
            'On-hold', p_prescribed_by
        );
        
        SET p_prescription_id = LAST_INSERT_ID();
    ELSE
        -- No issues, create prescription normally
        INSERT INTO prescriptions (
            patient_id, encounter_id, medication_id, medication_name,
            dosage, route, frequency, quantity, refills_allowed, refills_remaining,
            instructions, prescribed_by, prescribed_date, start_date,
            status, created_by
        ) VALUES (
            p_patient_id, p_encounter_id, p_medication_id, p_medication_name,
            p_dosage, p_route, p_frequency, p_quantity, p_refills_allowed, p_refills_allowed,
            p_instructions, p_prescribed_by, CURDATE(), CURDATE(),
            'Active', p_prescribed_by
        );
        
        SET p_prescription_id = LAST_INSERT_ID();
        SET p_status = 'SUCCESS';
        SET p_message = 'Prescription created successfully';
    END IF;
END$$

-- ============================================================================
-- APPOINTMENT SCHEDULING PROCEDURES
-- ============================================================================

-- Procedure to check provider availability
CREATE PROCEDURE sp_check_provider_availability(
    IN p_provider_id BIGINT,
    IN p_appointment_date DATE,
    IN p_appointment_time TIME,
    IN p_duration_minutes INT,
    OUT p_is_available BOOLEAN,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_conflict_count INT DEFAULT 0;
    DECLARE v_end_time TIME;
    
    SET v_end_time = ADDTIME(p_appointment_time, SEC_TO_TIME(p_duration_minutes * 60));
    
    -- Check for overlapping appointments
    SELECT COUNT(*) INTO v_conflict_count
    FROM appointments
    WHERE provider_id = p_provider_id
      AND appointment_date = p_appointment_date
      AND status NOT IN ('Cancelled', 'No-show')
      AND (
          -- Check if new appointment overlaps with existing
          (p_appointment_time >= appointment_time 
           AND p_appointment_time < ADDTIME(appointment_time, SEC_TO_TIME(duration_minutes * 60)))
          OR
          (v_end_time > appointment_time 
           AND v_end_time <= ADDTIME(appointment_time, SEC_TO_TIME(duration_minutes * 60)))
          OR
          (p_appointment_time <= appointment_time 
           AND v_end_time >= ADDTIME(appointment_time, SEC_TO_TIME(duration_minutes * 60)))
      );
    
    IF v_conflict_count > 0 THEN
        SET p_is_available = FALSE;
        SET p_message = 'Provider has conflicting appointment at this time';
    ELSE
        SET p_is_available = TRUE;
        SET p_message = 'Provider is available';
    END IF;
END$$

-- Procedure to schedule appointment
CREATE PROCEDURE sp_schedule_appointment(
    IN p_patient_id BIGINT,
    IN p_provider_id BIGINT,
    IN p_appointment_date DATE,
    IN p_appointment_time TIME,
    IN p_duration_minutes INT,
    IN p_appointment_type VARCHAR(50),
    IN p_reason VARCHAR(255),
    IN p_created_by BIGINT,
    OUT p_appointment_id BIGINT,
    OUT p_status VARCHAR(50),
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_is_available BOOLEAN DEFAULT FALSE;
    DECLARE v_availability_msg VARCHAR(255);
    
    -- Check provider availability
    CALL sp_check_provider_availability(
        p_provider_id, p_appointment_date, p_appointment_time, 
        p_duration_minutes, v_is_available, v_availability_msg
    );
    
    IF NOT v_is_available THEN
        SET p_status = 'ERROR';
        SET p_message = v_availability_msg;
        SET p_appointment_id = NULL;
    ELSE
        -- Create appointment
        INSERT INTO appointments (
            patient_id, provider_id, appointment_date, appointment_time,
            duration_minutes, appointment_type, reason, status, created_by
        ) VALUES (
            p_patient_id, p_provider_id, p_appointment_date, p_appointment_time,
            p_duration_minutes, p_appointment_type, p_reason, 'Scheduled', p_created_by
        );
        
        SET p_appointment_id = LAST_INSERT_ID();
        SET p_status = 'SUCCESS';
        SET p_message = 'Appointment scheduled successfully';
    END IF;
END$$

-- ============================================================================
-- REPORTING PROCEDURES
-- ============================================================================

-- Procedure to get patient visit statistics for a date range
CREATE PROCEDURE sp_get_visit_statistics(
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT 
        COUNT(DISTINCT e.id) AS total_encounters,
        COUNT(DISTINCT e.patient_id) AS unique_patients,
        COUNT(DISTINCT e.provider_id) AS providers_active,
        COUNT(DISTINCT CASE WHEN e.status = 'Completed' THEN e.id END) AS completed_encounters,
        COUNT(DISTINCT CASE WHEN e.status = 'Signed' THEN e.id END) AS signed_encounters,
        AVG(TIMESTAMPDIFF(DAY, e.encounter_date, e.signed_at)) AS avg_days_to_sign
    FROM encounters e
    WHERE e.encounter_date BETWEEN p_start_date AND p_end_date;
    
    -- Encounters by type
    SELECT 
        e.encounter_type,
        COUNT(*) AS count,
        COUNT(CASE WHEN e.status = 'Signed' THEN 1 END) AS signed_count
    FROM encounters e
    WHERE e.encounter_date BETWEEN p_start_date AND p_end_date
    GROUP BY e.encounter_type
    ORDER BY count DESC;
    
    -- Top diagnoses
    SELECT 
        d.icd_code,
        d.description,
        COUNT(*) AS frequency
    FROM diagnoses d
    INNER JOIN encounters e ON d.encounter_id = e.id
    WHERE e.encounter_date BETWEEN p_start_date AND p_end_date
    GROUP BY d.icd_code, d.description
    ORDER BY frequency DESC
    LIMIT 20;
END$$

-- Procedure to get appointment statistics
CREATE PROCEDURE sp_get_appointment_statistics(
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT 
        COUNT(*) AS total_appointments,
        COUNT(CASE WHEN status = 'Completed' THEN 1 END) AS completed,
        COUNT(CASE WHEN status = 'Cancelled' THEN 1 END) AS cancelled,
        COUNT(CASE WHEN status = 'No-show' THEN 1 END) AS no_shows,
        ROUND(COUNT(CASE WHEN status = 'No-show' THEN 1 END) * 100.0 / COUNT(*), 2) AS no_show_rate,
        ROUND(COUNT(CASE WHEN status = 'Cancelled' THEN 1 END) * 100.0 / COUNT(*), 2) AS cancellation_rate
    FROM appointments
    WHERE appointment_date BETWEEN p_start_date AND p_end_date;
    
    -- By provider
    SELECT 
        u.first_name,
        u.last_name,
        u.specialty,
        COUNT(*) AS total_appointments,
        COUNT(CASE WHEN a.status = 'Completed' THEN 1 END) AS completed,
        COUNT(CASE WHEN a.status = 'No-show' THEN 1 END) AS no_shows
    FROM appointments a
    INNER JOIN users u ON a.provider_id = u.id
    WHERE a.appointment_date BETWEEN p_start_date AND p_end_date
    GROUP BY u.id, u.first_name, u.last_name, u.specialty
    ORDER BY total_appointments DESC;
END$$

-- ============================================================================
-- AUDIT PROCEDURES
-- ============================================================================

-- Procedure to log audit trail
CREATE PROCEDURE sp_log_audit(
    IN p_user_id BIGINT,
    IN p_action VARCHAR(50),
    IN p_resource_type VARCHAR(50),
    IN p_resource_id BIGINT,
    IN p_patient_id BIGINT,
    IN p_ip_address VARCHAR(45),
    IN p_user_agent VARCHAR(255),
    IN p_changes_json JSON,
    IN p_status ENUM('success', 'failure', 'unauthorized')
)
BEGIN
    INSERT INTO audit_log (
        user_id, action, resource_type, resource_id, patient_id,
        ip_address, user_agent, changes_json, status
    ) VALUES (
        p_user_id, p_action, p_resource_type, p_resource_id, p_patient_id,
        p_ip_address, p_user_agent, p_changes_json, p_status
    );
END$$

-- Procedure to get user activity report
CREATE PROCEDURE sp_get_user_activity(
    IN p_user_id BIGINT,
    IN p_start_date DATETIME,
    IN p_end_date DATETIME
)
BEGIN
    SELECT 
        al.created_at,
        al.action,
        al.resource_type,
        al.status,
        CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
        p.mrn
    FROM audit_log al
    LEFT JOIN patients p ON al.patient_id = p.id
    WHERE al.user_id = p_user_id
      AND al.created_at BETWEEN p_start_date AND p_end_date
    ORDER BY al.created_at DESC;
    
    -- Summary
    SELECT 
        action,
        COUNT(*) AS count,
        COUNT(CASE WHEN status = 'success' THEN 1 END) AS successful,
        COUNT(CASE WHEN status = 'failure' THEN 1 END) AS failed
    FROM audit_log
    WHERE user_id = p_user_id
      AND created_at BETWEEN p_start_date AND p_end_date
    GROUP BY action
    ORDER BY count DESC;
END$$

DELIMITER ;

-- ============================================================================
-- MIGRATION TRACKING
-- ============================================================================

INSERT INTO schema_migrations (version, description, script_name, status)
VALUES ('1.0.2', 'Create stored procedures for business logic', '07_create_stored_procedures.sql', 'success')
ON DUPLICATE KEY UPDATE executed_at = CURRENT_TIMESTAMP;

-- ============================================================================
-- End of Stored Procedures Script
-- ============================================================================
