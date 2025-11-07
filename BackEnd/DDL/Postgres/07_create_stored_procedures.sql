-- ============================================================================
-- EMR Database Stored Procedures (PL/pgSQL Functions) (PostgreSQL)
-- Version: 1.0.0
-- Date: 2025-11-06
-- Description: Business logic functions and stored procedures
-- Target: PostgreSQL 18+
-- ============================================================================

\c emr_db
SET search_path TO emr, public;

-- ============================================================================
-- PATIENT MANAGEMENT FUNCTIONS
-- ============================================================================

-- Create a new patient with validation
CREATE OR REPLACE FUNCTION emr.sp_create_patient(
    p_mrn VARCHAR(20),
    p_first_name VARCHAR(100),
    p_last_name VARCHAR(100),
    p_middle_name VARCHAR(100),
    p_date_of_birth DATE,
    p_gender emr.gender_type,
    p_blood_type emr.blood_type,
    p_ssn_encrypted BYTEA,
    p_email VARCHAR(255),
    p_phone_mobile VARCHAR(20),
    p_phone_home VARCHAR(20),
    p_address_line1 VARCHAR(255),
    p_address_line2 VARCHAR(255),
    p_city VARCHAR(100),
    p_state VARCHAR(2),
    p_zip_code VARCHAR(10),
    p_emergency_contact_name VARCHAR(200),
    p_emergency_contact_phone VARCHAR(20),
    p_emergency_contact_relationship VARCHAR(100),
    p_primary_care_physician_id BIGINT,
    p_created_by BIGINT
)
RETURNS TABLE(
    patient_id BIGINT,
    mrn VARCHAR(20),
    success BOOLEAN,
    message TEXT
) AS $$
DECLARE
    v_patient_id BIGINT;
    v_mrn VARCHAR(20);
BEGIN
    -- Validate MRN format (alphanumeric, 8-20 chars)
    IF p_mrn !~ '^[A-Z0-9]{8,20}$' THEN
        RETURN QUERY SELECT NULL::BIGINT, p_mrn, FALSE, 'Invalid MRN format. Must be 8-20 alphanumeric characters.'::TEXT;
        RETURN;
    END IF;
    
    -- Check for duplicate MRN
    IF EXISTS (SELECT 1 FROM emr.patients WHERE mrn = p_mrn AND is_deleted = FALSE) THEN
        RETURN QUERY SELECT NULL::BIGINT, p_mrn, FALSE, 'Patient with this MRN already exists.'::TEXT;
        RETURN;
    END IF;
    
    -- Validate email format
    IF p_email IS NOT NULL AND p_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}$' THEN
        RETURN QUERY SELECT NULL::BIGINT, p_mrn, FALSE, 'Invalid email format.'::TEXT;
        RETURN;
    END IF;
    
    -- Validate date of birth (must be in the past, reasonable age)
    IF p_date_of_birth >= CURRENT_DATE THEN
        RETURN QUERY SELECT NULL::BIGINT, p_mrn, FALSE, 'Date of birth must be in the past.'::TEXT;
        RETURN;
    END IF;
    
    IF p_date_of_birth < CURRENT_DATE - INTERVAL '150 years' THEN
        RETURN QUERY SELECT NULL::BIGINT, p_mrn, FALSE, 'Date of birth is too far in the past.'::TEXT;
        RETURN;
    END IF;
    
    -- Validate primary care physician exists
    IF p_primary_care_physician_id IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM emr.users WHERE id = p_primary_care_physician_id AND is_active = TRUE AND is_deleted = FALSE) THEN
            RETURN QUERY SELECT NULL::BIGINT, p_mrn, FALSE, 'Primary care physician not found or inactive.'::TEXT;
            RETURN;
        END IF;
    END IF;
    
    -- Insert patient
    INSERT INTO emr.patients (
        mrn, first_name, last_name, middle_name,
        date_of_birth, gender, blood_type, ssn_encrypted,
        email, phone_mobile, phone_home,
        address_line1, address_line2, city, state, zip_code,
        emergency_contact_name, emergency_contact_phone, emergency_contact_relationship,
        primary_care_physician_id, is_active, created_at, updated_at
    ) VALUES (
        p_mrn, p_first_name, p_last_name, p_middle_name,
        p_date_of_birth, p_gender, p_blood_type, p_ssn_encrypted,
        p_email, p_phone_mobile, p_phone_home,
        p_address_line1, p_address_line2, p_city, p_state, p_zip_code,
        p_emergency_contact_name, p_emergency_contact_phone, p_emergency_contact_relationship,
        p_primary_care_physician_id, TRUE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
    ) RETURNING id, mrn INTO v_patient_id, v_mrn;
    
    RETURN QUERY SELECT v_patient_id, v_mrn, TRUE, 'Patient created successfully.'::TEXT;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_create_patient IS 'Creates a new patient with validation';

-- ============================================================================
-- MEDICATION SAFETY FUNCTIONS
-- ============================================================================

-- Check for drug-drug interactions
CREATE OR REPLACE FUNCTION emr.sp_check_drug_interactions(
    p_patient_id BIGINT,
    p_new_medication_id BIGINT
)
RETURNS TABLE(
    severity emr.severity_type,
    interaction_type VARCHAR(50),
    medication1_name VARCHAR(255),
    medication2_name VARCHAR(255),
    description TEXT,
    clinical_effects TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        di.severity,
        di.interaction_type,
        m1.name AS medication1_name,
        m2.name AS medication2_name,
        di.description,
        di.clinical_effects
    FROM emr.prescriptions pr
    INNER JOIN emr.medications m1 ON pr.medication_id = m1.id
    INNER JOIN emr.drug_interactions di ON (
        (di.medication1_id = m1.id AND di.medication2_id = p_new_medication_id) OR
        (di.medication2_id = m1.id AND di.medication1_id = p_new_medication_id)
    )
    INNER JOIN emr.medications m2 ON m2.id = p_new_medication_id
    WHERE pr.patient_id = p_patient_id
      AND pr.status = 'Active'
      AND pr.is_deleted = FALSE
    ORDER BY 
        CASE di.severity
            WHEN 'Severe' THEN 1
            WHEN 'Moderate' THEN 2
            WHEN 'Mild' THEN 3
        END;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_check_drug_interactions IS 'Checks for interactions between new medication and patient''s current medications';

-- Check for medication allergies
CREATE OR REPLACE FUNCTION emr.sp_check_medication_allergy(
    p_patient_id BIGINT,
    p_medication_name VARCHAR(255)
)
RETURNS TABLE(
    has_allergy BOOLEAN,
    allergen VARCHAR(255),
    reaction TEXT,
    severity emr.severity_type,
    onset_date DATE
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        TRUE AS has_allergy,
        pa.allergen,
        pa.reaction,
        pa.severity,
        pa.onset_date
    FROM emr.patient_allergies pa
    WHERE pa.patient_id = p_patient_id
      AND pa.is_active = TRUE
      AND pa.allergen_type IN ('Medication', 'Drug Class')
      AND (
          LOWER(pa.allergen) = LOWER(p_medication_name) OR
          LOWER(p_medication_name) LIKE '%' || LOWER(pa.allergen) || '%'
      );
    
    IF NOT FOUND THEN
        RETURN QUERY SELECT FALSE, NULL::VARCHAR, NULL::TEXT, NULL::emr.severity_type, NULL::DATE;
    END IF;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_check_medication_allergy IS 'Checks if patient has allergies to specified medication';

-- Create prescription with safety checks
CREATE OR REPLACE FUNCTION emr.sp_create_prescription(
    p_patient_id BIGINT,
    p_medication_id BIGINT,
    p_medication_name VARCHAR(255),
    p_dosage VARCHAR(100),
    p_frequency VARCHAR(100),
    p_route emr.route_type,
    p_start_date DATE,
    p_end_date DATE,
    p_quantity INTEGER,
    p_refills_allowed INTEGER,
    p_instructions TEXT,
    p_prescribed_by BIGINT,
    p_encounter_id BIGINT
)
RETURNS TABLE(
    prescription_id BIGINT,
    success BOOLEAN,
    message TEXT,
    warnings TEXT[]
) AS $$
DECLARE
    v_prescription_id BIGINT;
    v_has_allergy BOOLEAN;
    v_allergen VARCHAR(255);
    v_allergy_severity emr.severity_type;
    v_interaction_count INTEGER;
    v_warnings TEXT[] := ARRAY[]::TEXT[];
BEGIN
    -- Validate dates
    IF p_end_date IS NOT NULL AND p_end_date < p_start_date THEN
        RETURN QUERY SELECT NULL::BIGINT, FALSE, 'End date cannot be before start date.'::TEXT, ARRAY[]::TEXT[];
        RETURN;
    END IF;
    
    -- Check for allergies
    SELECT has_allergy, allergen, severity 
    INTO v_has_allergy, v_allergen, v_allergy_severity
    FROM emr.sp_check_medication_allergy(p_patient_id, p_medication_name)
    LIMIT 1;
    
    IF v_has_allergy AND v_allergy_severity = 'Severe' THEN
        RETURN QUERY SELECT NULL::BIGINT, FALSE, 
            'SEVERE ALLERGY ALERT: Patient has severe allergy to ' || v_allergen || '. Prescription blocked.'::TEXT,
            ARRAY[]::TEXT[];
        RETURN;
    ELSIF v_has_allergy THEN
        v_warnings := array_append(v_warnings, 'ALLERGY WARNING: Patient has ' || v_allergy_severity || ' allergy to ' || v_allergen);
    END IF;
    
    -- Check for drug interactions
    SELECT COUNT(*) INTO v_interaction_count
    FROM emr.sp_check_drug_interactions(p_patient_id, p_medication_id)
    WHERE severity IN ('Severe', 'Moderate');
    
    IF v_interaction_count > 0 THEN
        v_warnings := array_append(v_warnings, 
            'INTERACTION ALERT: ' || v_interaction_count || ' drug interaction(s) detected. Review before dispensing.');
    END IF;
    
    -- Create prescription
    INSERT INTO emr.prescriptions (
        patient_id, medication_id, medication_name, dosage, frequency, route,
        start_date, end_date, quantity, refills_allowed, refills_remaining,
        instructions, prescribed_by, prescribed_date, status, encounter_id,
        created_at, updated_at
    ) VALUES (
        p_patient_id, p_medication_id, p_medication_name, p_dosage, p_frequency, p_route,
        p_start_date, p_end_date, p_quantity, p_refills_allowed, p_refills_allowed,
        p_instructions, p_prescribed_by, CURRENT_DATE, 'Active', p_encounter_id,
        CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
    ) RETURNING id INTO v_prescription_id;
    
    RETURN QUERY SELECT 
        v_prescription_id, 
        TRUE, 
        'Prescription created successfully.'::TEXT,
        v_warnings;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_create_prescription IS 'Creates prescription with allergy and interaction checks';

-- ============================================================================
-- APPOINTMENT SCHEDULING FUNCTIONS
-- ============================================================================

-- Check provider availability
CREATE OR REPLACE FUNCTION emr.sp_check_provider_availability(
    p_provider_id BIGINT,
    p_appointment_date DATE,
    p_appointment_time TIME,
    p_duration_minutes INTEGER
)
RETURNS TABLE(
    is_available BOOLEAN,
    conflict_count INTEGER,
    message TEXT
) AS $$
DECLARE
    v_conflict_count INTEGER;
    v_end_time TIME;
BEGIN
    v_end_time := p_appointment_time + (p_duration_minutes || ' minutes')::INTERVAL;
    
    -- Check for overlapping appointments
    SELECT COUNT(*) INTO v_conflict_count
    FROM emr.appointments
    WHERE provider_id = p_provider_id
      AND appointment_date = p_appointment_date
      AND status NOT IN ('Cancelled', 'No-show')
      AND (
          -- New appointment starts during existing appointment
          (p_appointment_time >= appointment_time 
           AND p_appointment_time < appointment_time + (duration_minutes || ' minutes')::INTERVAL)
          OR
          -- New appointment ends during existing appointment
          (v_end_time > appointment_time 
           AND v_end_time <= appointment_time + (duration_minutes || ' minutes')::INTERVAL)
          OR
          -- New appointment completely encompasses existing appointment
          (p_appointment_time <= appointment_time 
           AND v_end_time >= appointment_time + (duration_minutes || ' minutes')::INTERVAL)
      );
    
    IF v_conflict_count > 0 THEN
        RETURN QUERY SELECT FALSE, v_conflict_count, 
            'Provider has ' || v_conflict_count || ' conflicting appointment(s) at this time.'::TEXT;
    ELSE
        RETURN QUERY SELECT TRUE, 0, 'Provider is available.'::TEXT;
    END IF;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_check_provider_availability IS 'Checks if provider is available for appointment';

-- Schedule appointment with validation
CREATE OR REPLACE FUNCTION emr.sp_schedule_appointment(
    p_patient_id BIGINT,
    p_provider_id BIGINT,
    p_appointment_date DATE,
    p_appointment_time TIME,
    p_duration_minutes INTEGER,
    p_appointment_type VARCHAR(100),
    p_reason TEXT,
    p_scheduled_by BIGINT
)
RETURNS TABLE(
    appointment_id BIGINT,
    success BOOLEAN,
    message TEXT
) AS $$
DECLARE
    v_appointment_id BIGINT;
    v_is_available BOOLEAN;
    v_conflict_message TEXT;
BEGIN
    -- Validate appointment is in the future
    IF p_appointment_date < CURRENT_DATE OR 
       (p_appointment_date = CURRENT_DATE AND p_appointment_time < CURRENT_TIME) THEN
        RETURN QUERY SELECT NULL::BIGINT, FALSE, 'Appointment must be scheduled in the future.'::TEXT;
        RETURN;
    END IF;
    
    -- Validate patient exists and is active
    IF NOT EXISTS (SELECT 1 FROM emr.patients WHERE id = p_patient_id AND is_active = TRUE AND is_deleted = FALSE) THEN
        RETURN QUERY SELECT NULL::BIGINT, FALSE, 'Patient not found or inactive.'::TEXT;
        RETURN;
    END IF;
    
    -- Validate provider exists and is active
    IF NOT EXISTS (SELECT 1 FROM emr.users WHERE id = p_provider_id AND is_active = TRUE AND is_deleted = FALSE) THEN
        RETURN QUERY SELECT NULL::BIGINT, FALSE, 'Provider not found or inactive.'::TEXT;
        RETURN;
    END IF;
    
    -- Check provider availability
    SELECT is_available, message INTO v_is_available, v_conflict_message
    FROM emr.sp_check_provider_availability(p_provider_id, p_appointment_date, p_appointment_time, p_duration_minutes);
    
    IF NOT v_is_available THEN
        RETURN QUERY SELECT NULL::BIGINT, FALSE, v_conflict_message;
        RETURN;
    END IF;
    
    -- Create appointment
    INSERT INTO emr.appointments (
        patient_id, provider_id, appointment_date, appointment_time,
        duration_minutes, appointment_type, reason, status,
        created_at, updated_at
    ) VALUES (
        p_patient_id, p_provider_id, p_appointment_date, p_appointment_time,
        p_duration_minutes, p_appointment_type, p_reason, 'Scheduled',
        CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
    ) RETURNING id INTO v_appointment_id;
    
    RETURN QUERY SELECT v_appointment_id, TRUE, 'Appointment scheduled successfully.'::TEXT;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_schedule_appointment IS 'Schedules appointment with availability validation';

-- ============================================================================
-- ENCOUNTER MANAGEMENT FUNCTIONS
-- ============================================================================

-- Get patient clinical summary
CREATE OR REPLACE FUNCTION emr.sp_get_patient_clinical_summary(
    p_patient_id BIGINT
)
RETURNS TABLE(
    patient_name TEXT,
    mrn VARCHAR(20),
    age INTEGER,
    gender emr.gender_type,
    blood_type emr.blood_type,
    active_diagnoses_count BIGINT,
    active_medications_count BIGINT,
    active_allergies_count BIGINT,
    last_encounter_date DATE,
    primary_physician TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
        p.mrn,
        EXTRACT(YEAR FROM AGE(p.date_of_birth))::INTEGER AS age,
        p.gender,
        p.blood_type,
        (SELECT COUNT(*) FROM emr.diagnoses d WHERE d.patient_id = p.id AND d.status = 'Active') AS active_diagnoses_count,
        (SELECT COUNT(*) FROM emr.prescriptions pr WHERE pr.patient_id = p.id AND pr.status = 'Active' AND pr.is_deleted = FALSE) AS active_medications_count,
        (SELECT COUNT(*) FROM emr.patient_allergies pa WHERE pa.patient_id = p.id AND pa.is_active = TRUE) AS active_allergies_count,
        (SELECT MAX(e.encounter_date) FROM emr.encounters e WHERE e.patient_id = p.id) AS last_encounter_date,
        CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS primary_physician
    FROM emr.patients p
    LEFT JOIN emr.users u ON p.primary_care_physician_id = u.id
    WHERE p.id = p_patient_id
      AND p.is_deleted = FALSE;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_get_patient_clinical_summary IS 'Returns comprehensive clinical summary for a patient';

-- ============================================================================
-- REPORTING FUNCTIONS
-- ============================================================================

-- Get appointment statistics by provider
CREATE OR REPLACE FUNCTION emr.sp_get_provider_appointment_stats(
    p_provider_id BIGINT,
    p_start_date DATE,
    p_end_date DATE
)
RETURNS TABLE(
    provider_name TEXT,
    total_appointments BIGINT,
    completed_appointments BIGINT,
    cancelled_appointments BIGINT,
    no_show_appointments BIGINT,
    completion_rate NUMERIC,
    no_show_rate NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        CONCAT(u.title, ' ', u.first_name, ' ', u.last_name) AS provider_name,
        COUNT(*) AS total_appointments,
        COUNT(*) FILTER (WHERE a.status = 'Completed') AS completed_appointments,
        COUNT(*) FILTER (WHERE a.status = 'Cancelled') AS cancelled_appointments,
        COUNT(*) FILTER (WHERE a.status = 'No-show') AS no_show_appointments,
        ROUND(100.0 * COUNT(*) FILTER (WHERE a.status = 'Completed') / NULLIF(COUNT(*), 0), 2) AS completion_rate,
        ROUND(100.0 * COUNT(*) FILTER (WHERE a.status = 'No-show') / NULLIF(COUNT(*), 0), 2) AS no_show_rate
    FROM emr.users u
    INNER JOIN emr.appointments a ON u.id = a.provider_id
    WHERE u.id = p_provider_id
      AND a.appointment_date BETWEEN p_start_date AND p_end_date
    GROUP BY u.id, u.title, u.first_name, u.last_name;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_get_provider_appointment_stats IS 'Returns appointment statistics for a provider within date range';

-- Get diagnosis trend report
CREATE OR REPLACE FUNCTION emr.sp_get_diagnosis_trends(
    p_start_date DATE,
    p_end_date DATE,
    p_limit INTEGER DEFAULT 20
)
RETURNS TABLE(
    icd_code VARCHAR(20),
    description TEXT,
    occurrence_count BIGINT,
    unique_patients BIGINT,
    trend_direction TEXT
) AS $$
BEGIN
    RETURN QUERY
    WITH current_period AS (
        SELECT 
            d.icd_code,
            d.description,
            COUNT(*) AS count,
            COUNT(DISTINCT d.patient_id) AS unique_patients
        FROM emr.diagnoses d
        WHERE d.created_at BETWEEN p_start_date AND p_end_date
        GROUP BY d.icd_code, d.description
    ),
    previous_period AS (
        SELECT 
            d.icd_code,
            COUNT(*) AS count
        FROM emr.diagnoses d
        WHERE d.created_at BETWEEN 
            p_start_date - (p_end_date - p_start_date) AND 
            p_start_date - INTERVAL '1 day'
        GROUP BY d.icd_code
    )
    SELECT 
        cp.icd_code,
        cp.description,
        cp.count AS occurrence_count,
        cp.unique_patients,
        CASE 
            WHEN pp.count IS NULL THEN 'New'
            WHEN cp.count > pp.count THEN 'Increasing'
            WHEN cp.count < pp.count THEN 'Decreasing'
            ELSE 'Stable'
        END AS trend_direction
    FROM current_period cp
    LEFT JOIN previous_period pp ON cp.icd_code = pp.icd_code
    ORDER BY cp.count DESC
    LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_get_diagnosis_trends IS 'Returns diagnosis trends comparing current period to previous period';

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

-- Soft delete patient (HIPAA-compliant data retention)
CREATE OR REPLACE FUNCTION emr.sp_soft_delete_patient(
    p_patient_id BIGINT,
    p_deleted_by BIGINT,
    p_deletion_reason TEXT
)
RETURNS TABLE(
    success BOOLEAN,
    message TEXT
) AS $$
BEGIN
    -- Validate patient exists
    IF NOT EXISTS (SELECT 1 FROM emr.patients WHERE id = p_patient_id) THEN
        RETURN QUERY SELECT FALSE, 'Patient not found.'::TEXT;
        RETURN;
    END IF;
    
    -- Soft delete patient
    UPDATE emr.patients
    SET is_deleted = TRUE,
        deleted_at = CURRENT_TIMESTAMP,
        deleted_by = p_deleted_by,
        is_active = FALSE
    WHERE id = p_patient_id;
    
    -- Cancel all future appointments
    UPDATE emr.appointments
    SET status = 'Cancelled',
        cancellation_reason = 'Patient record deleted',
        updated_at = CURRENT_TIMESTAMP
    WHERE patient_id = p_patient_id
      AND appointment_date >= CURRENT_DATE
      AND status NOT IN ('Cancelled', 'Completed', 'No-show');
    
    RETURN QUERY SELECT TRUE, 'Patient record soft-deleted successfully. All future appointments cancelled.'::TEXT;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION emr.sp_soft_delete_patient IS 'Soft deletes patient record and cancels future appointments';

-- Calculate patient age at specific date
CREATE OR REPLACE FUNCTION emr.fn_calculate_age_at_date(
    p_date_of_birth DATE,
    p_reference_date DATE DEFAULT CURRENT_DATE
)
RETURNS INTEGER AS $$
BEGIN
    RETURN EXTRACT(YEAR FROM AGE(p_reference_date, p_date_of_birth))::INTEGER;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

COMMENT ON FUNCTION emr.fn_calculate_age_at_date IS 'Calculates patient age at a specific date';

-- ============================================================================
-- End of Stored Procedures Script
-- ============================================================================
