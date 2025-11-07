use axum::{
    extract::State,
    http::StatusCode,
    Json,
};
use serde_json::{json, Value};
use crate::models::{LoginRequest, LoginResponse, RefreshTokenRequest, ChangePasswordRequest, UserContext};
use crate::services::AuthService;
use crate::utils::{AppError, Result};

/// Login handler
pub async fn login(
    State(auth_service): State<AuthService>,
    Json(req): Json<LoginRequest>,
) -> Result<Json<LoginResponse>> {
    let response = auth_service.login(req).await?;
    Ok(Json(response))
}

/// Logout handler (client-side token invalidation)
pub async fn logout() -> Result<Json<Value>> {
    Ok(Json(json!({
        "message": "Logged out successfully. Please remove tokens from client."
    })))
}

/// Refresh token handler
pub async fn refresh_token(
    State(auth_service): State<AuthService>,
    Json(req): Json<RefreshTokenRequest>,
) -> Result<Json<LoginResponse>> {
    let response = auth_service.refresh(&req.refresh_token).await?;
    Ok(Json(response))
}

/// Change password handler
pub async fn change_password(
    State(auth_service): State<AuthService>,
    user_context: UserContext,
    Json(req): Json<ChangePasswordRequest>,
) -> Result<Json<Value>> {
    auth_service
        .change_password(user_context.user_id, &req.current_password, &req.new_password)
        .await?;

    Ok(Json(json!({
        "message": "Password changed successfully"
    })))
}
