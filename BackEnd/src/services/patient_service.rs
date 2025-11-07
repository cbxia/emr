use crate::models::{Patient, CreatePatientRequest, UpdatePatientRequest, PaginatedResponse};
use crate::repositories::PatientRepository;
use crate::utils::{AppError, Result, validation};

#[derive(Clone)]
pub struct PatientService {
    patient_repo: PatientRepository,
}

impl PatientService {
    pub fn new(patient_repo: PatientRepository) -> Self {
        Self { patient_repo }
    }

    pub async fn create_patient(&self, req: CreatePatientRequest) -> Result<Patient> {
        // Validate MRN format
        validation::validate_mrn(&req.mrn)?;

        // Validate struct
        validation::validate_struct(&req)?;

        // Check for duplicate MRN
        if let Some(_) = self.patient_repo.find_by_mrn(&req.mrn).await? {
            return Err(AppError::Conflict(format!(
                "Patient with MRN {} already exists",
                req.mrn
            )));
        }

        // Validate date of birth
        if req.date_of_birth >= chrono::Utc::now().date_naive() {
            return Err(AppError::Validation(
                "Date of birth cannot be in the future".to_string(),
            ));
        }

        // Create patient
        self.patient_repo.create(&req).await
    }

    pub async fn get_patient(&self, id: i64) -> Result<Patient> {
        self.patient_repo
            .find_by_id(id)
            .await?
            .ok_or_else(|| AppError::NotFound(format!("Patient with ID {} not found", id)))
    }

    pub async fn list_patients(&self, page: i64, limit: i64) -> Result<PaginatedResponse<Patient>> {
        let offset = (page - 1) * limit;
        let patients = self.patient_repo.find_all(limit, offset).await?;
        let total = self.patient_repo.count().await?;

        Ok(PaginatedResponse::new(patients, page, limit, total))
    }

    pub async fn update_patient(&self, id: i64, req: UpdatePatientRequest) -> Result<Patient> {
        // Validate struct
        validation::validate_struct(&req)?;

        // Check if patient exists
        let _ = self.get_patient(id).await?;

        // Update patient
        self.patient_repo.update(id, &req).await
    }

    pub async fn delete_patient(&self, id: i64, deleted_by: i64) -> Result<()> {
        // Check if patient exists
        let _ = self.get_patient(id).await?;

        // Soft delete
        self.patient_repo.soft_delete(id, deleted_by).await
    }
}
