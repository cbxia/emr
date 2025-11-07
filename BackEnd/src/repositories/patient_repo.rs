use sqlx::PgPool;
use crate::models::{Patient, CreatePatientRequest, UpdatePatientRequest};
use crate::utils::Result;

#[derive(Clone)]
pub struct PatientRepository {
    pool: PgPool,
}

impl PatientRepository {
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    pub async fn create(&self, req: &CreatePatientRequest) -> Result<Patient> {
        let patient = sqlx::query_as!(
            Patient,
            r#"
            INSERT INTO emr.patients (
                mrn, first_name, last_name, middle_name, date_of_birth, gender,
                blood_type, email, phone_mobile, phone_home, address_line1, address_line2,
                city, state, zip_code, emergency_contact_name, emergency_contact_phone,
                emergency_contact_relationship, primary_care_physician_id, is_active,
                created_at, updated_at
            ) VALUES (
                $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, 
                true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
            )
            RETURNING id, mrn, first_name, last_name, middle_name, date_of_birth,
                      gender as "gender: _", blood_type as "blood_type: _",
                      email, phone_mobile, phone_home, address_line1, address_line2,
                      city, state, zip_code, emergency_contact_name, emergency_contact_phone,
                      emergency_contact_relationship, primary_care_physician_id, is_active,
                      created_at, updated_at
            "#,
            req.mrn,
            req.first_name,
            req.last_name,
            req.middle_name,
            req.date_of_birth,
            req.gender as _,
            req.blood_type as _,
            req.email,
            req.phone_mobile,
            req.phone_home,
            req.address_line1,
            req.address_line2,
            req.city,
            req.state,
            req.zip_code,
            req.emergency_contact_name,
            req.emergency_contact_phone,
            req.emergency_contact_relationship,
            req.primary_care_physician_id,
        )
        .fetch_one(&self.pool)
        .await?;

        Ok(patient)
    }

    pub async fn find_by_id(&self, id: i64) -> Result<Option<Patient>> {
        let patient = sqlx::query_as!(
            Patient,
            r#"
            SELECT id, mrn, first_name, last_name, middle_name, date_of_birth,
                   gender as "gender: _", blood_type as "blood_type: _",
                   email, phone_mobile, phone_home, address_line1, address_line2,
                   city, state, zip_code, emergency_contact_name, emergency_contact_phone,
                   emergency_contact_relationship, primary_care_physician_id, is_active,
                   created_at, updated_at
            FROM emr.patients
            WHERE id = $1 AND is_deleted = false
            "#,
            id
        )
        .fetch_optional(&self.pool)
        .await?;

        Ok(patient)
    }

    pub async fn find_by_mrn(&self, mrn: &str) -> Result<Option<Patient>> {
        let patient = sqlx::query_as!(
            Patient,
            r#"
            SELECT id, mrn, first_name, last_name, middle_name, date_of_birth,
                   gender as "gender: _", blood_type as "blood_type: _",
                   email, phone_mobile, phone_home, address_line1, address_line2,
                   city, state, zip_code, emergency_contact_name, emergency_contact_phone,
                   emergency_contact_relationship, primary_care_physician_id, is_active,
                   created_at, updated_at
            FROM emr.patients
            WHERE mrn = $1 AND is_deleted = false
            "#,
            mrn
        )
        .fetch_optional(&self.pool)
        .await?;

        Ok(patient)
    }

    pub async fn find_all(&self, limit: i64, offset: i64) -> Result<Vec<Patient>> {
        let patients = sqlx::query_as!(
            Patient,
            r#"
            SELECT id, mrn, first_name, last_name, middle_name, date_of_birth,
                   gender as "gender: _", blood_type as "blood_type: _",
                   email, phone_mobile, phone_home, address_line1, address_line2,
                   city, state, zip_code, emergency_contact_name, emergency_contact_phone,
                   emergency_contact_relationship, primary_care_physician_id, is_active,
                   created_at, updated_at
            FROM emr.patients
            WHERE is_deleted = false
            ORDER BY created_at DESC
            LIMIT $1 OFFSET $2
            "#,
            limit,
            offset
        )
        .fetch_all(&self.pool)
        .await?;

        Ok(patients)
    }

    pub async fn count(&self) -> Result<i64> {
        let count = sqlx::query_scalar!(
            "SELECT COUNT(*) FROM emr.patients WHERE is_deleted = false"
        )
        .fetch_one(&self.pool)
        .await?;

        Ok(count.unwrap_or(0))
    }

    pub async fn update(&self, id: i64, req: &UpdatePatientRequest) -> Result<Patient> {
        let patient = sqlx::query_as!(
            Patient,
            r#"
            UPDATE emr.patients
            SET first_name = COALESCE($2, first_name),
                last_name = COALESCE($3, last_name),
                middle_name = COALESCE($4, middle_name),
                gender = COALESCE($5, gender),
                blood_type = COALESCE($6, blood_type),
                email = COALESCE($7, email),
                phone_mobile = COALESCE($8, phone_mobile),
                phone_home = COALESCE($9, phone_home),
                address_line1 = COALESCE($10, address_line1),
                address_line2 = COALESCE($11, address_line2),
                city = COALESCE($12, city),
                state = COALESCE($13, state),
                zip_code = COALESCE($14, zip_code),
                emergency_contact_name = COALESCE($15, emergency_contact_name),
                emergency_contact_phone = COALESCE($16, emergency_contact_phone),
                emergency_contact_relationship = COALESCE($17, emergency_contact_relationship),
                primary_care_physician_id = COALESCE($18, primary_care_physician_id),
                updated_at = CURRENT_TIMESTAMP
            WHERE id = $1 AND is_deleted = false
            RETURNING id, mrn, first_name, last_name, middle_name, date_of_birth,
                      gender as "gender: _", blood_type as "blood_type: _",
                      email, phone_mobile, phone_home, address_line1, address_line2,
                      city, state, zip_code, emergency_contact_name, emergency_contact_phone,
                      emergency_contact_relationship, primary_care_physician_id, is_active,
                      created_at, updated_at
            "#,
            id,
            req.first_name,
            req.last_name,
            req.middle_name,
            req.gender as _,
            req.blood_type as _,
            req.email,
            req.phone_mobile,
            req.phone_home,
            req.address_line1,
            req.address_line2,
            req.city,
            req.state,
            req.zip_code,
            req.emergency_contact_name,
            req.emergency_contact_phone,
            req.emergency_contact_relationship,
            req.primary_care_physician_id,
        )
        .fetch_one(&self.pool)
        .await?;

        Ok(patient)
    }

    pub async fn soft_delete(&self, id: i64, deleted_by: i64) -> Result<()> {
        sqlx::query!(
            r#"
            UPDATE emr.patients
            SET is_deleted = true,
                deleted_at = CURRENT_TIMESTAMP,
                deleted_by = $2,
                is_active = false
            WHERE id = $1
            "#,
            id,
            deleted_by
        )
        .execute(&self.pool)
        .await?;

        Ok(())
    }
}
