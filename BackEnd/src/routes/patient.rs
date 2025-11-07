use axum::{
    routing::{get, post, put, delete},
    Router,
    middleware,
};
use crate::handlers;
use crate::services::{AuthService, PatientService};
use crate::middleware::auth_middleware;

pub fn patient_routes(
    patient_service: PatientService,
    auth_service: AuthService,
) -> Router {
    Router::new()
        .route("/patients", post(handlers::create_patient))
        .route("/patients", get(handlers::list_patients))
        .route("/patients/:id", get(handlers::get_patient))
        .route("/patients/:id", put(handlers::update_patient))
        .route("/patients/:id", delete(handlers::delete_patient))
        .layer(middleware::from_fn_with_state(
            auth_service.clone(),
            auth_middleware,
        ))
        .with_state(patient_service)
}
