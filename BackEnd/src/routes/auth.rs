use axum::{
    routing::{get, post, put, delete},
    Router,
};
use crate::handlers;
use crate::services::AuthService;

pub fn auth_routes(auth_service: AuthService) -> Router {
    Router::new()
        .route("/login", post(handlers::login))
        .route("/logout", post(handlers::logout))
        .route("/refresh", post(handlers::refresh_token))
        .route("/change-password", post(handlers::change_password))
        .with_state(auth_service)
}
