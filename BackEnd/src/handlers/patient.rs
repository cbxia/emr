use axum::{
    extract::{Path, Query, State},
    http::StatusCode,
    Json,
};
use serde::Deserialize;
use crate::models::{CreatePatientRequest, UpdatePatientRequest, Patient, PaginationParams, PaginatedResponse, UserContext};
use crate::services::PatientService;
use crate::utils::Result;

/// Create patient handler
pub async fn create_patient(
    State(patient_service): State<PatientService>,
    user_context: UserContext,
    Json(req): Json<CreatePatientRequest>,
) -> Result<(StatusCode, Json<Patient>)> {
    let patient = patient_service.create_patient(req).await?;
    Ok((StatusCode::CREATED, Json(patient)))
}

/// Get patient by ID handler
pub async fn get_patient(
    State(patient_service): State<PatientService>,
    user_context: UserContext,
    Path(id): Path<i64>,
) -> Result<Json<Patient>> {
    let patient = patient_service.get_patient(id).await?;
    Ok(Json(patient))
}

/// List patients handler with pagination
pub async fn list_patients(
    State(patient_service): State<PatientService>,
    user_context: UserContext,
    Query(params): Query<PaginationParams>,
) -> Result<Json<PaginatedResponse<Patient>>> {
    let page = params.page.unwrap_or(1);
    let limit = params.limit.unwrap_or(20).min(100); // Max 100 per page

    let result = patient_service.list_patients(page, limit).await?;
    Ok(Json(result))
}

/// Update patient handler
pub async fn update_patient(
    State(patient_service): State<PatientService>,
    user_context: UserContext,
    Path(id): Path<i64>,
    Json(req): Json<UpdatePatientRequest>,
) -> Result<Json<Patient>> {
    let patient = patient_service.update_patient(id, req).await?;
    Ok(Json(patient))
}

/// Delete patient handler (soft delete)
pub async fn delete_patient(
    State(patient_service): State<PatientService>,
    user_context: UserContext,
    Path(id): Path<i64>,
) -> Result<StatusCode> {
    patient_service.delete_patient(id, user_context.user_id).await?;
    Ok(StatusCode::NO_CONTENT)
}
