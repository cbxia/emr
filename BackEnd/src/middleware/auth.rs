use axum::{
    extract::Request,
    middleware::Next,
    response::Response,
};
use axum::extract::State;
use crate::models::UserContext;
use crate::services::AuthService;
use crate::utils::AppError;

/// Authentication middleware that validates JWT tokens
pub async fn auth_middleware(
    State(auth_service): State<AuthService>,
    mut req: Request,
    next: Next,
) -> Result<Response, AppError> {
    // Extract authorization header
    let auth_header = req
        .headers()
        .get("Authorization")
        .and_then(|h| h.to_str().ok())
        .ok_or_else(|| AppError::Unauthorized("Missing authorization header".to_string()))?;

    // Extract token from "Bearer <token>"
    let token = auth_header
        .strip_prefix("Bearer ")
        .ok_or_else(|| AppError::Unauthorized("Invalid authorization format".to_string()))?;

    // Verify token and extract claims
    let claims = auth_service.verify_token(token)?;

    // Create user context
    let user_context = UserContext {
        user_id: claims.sub,
        username: claims.username,
        email: claims.email,
        roles: claims.roles,
    };

    // Insert user context into request extensions
    req.extensions_mut().insert(user_context);

    // Continue to next middleware/handler
    Ok(next.run(req).await)
}

/// Require specific role middleware
pub async fn require_role(
    required_role: String,
) -> impl Fn(Request, Next) -> futures::future::BoxFuture<'static, Result<Response, AppError>> {
    move |req: Request, next: Next| {
        let required_role = required_role.clone();
        Box::pin(async move {
            // Extract user context from extensions
            let user_context = req
                .extensions()
                .get::<UserContext>()
                .ok_or_else(|| AppError::Unauthorized("User context not found".to_string()))?;

            // Check if user has required role
            if !user_context.roles.contains(&required_role) {
                return Err(AppError::Forbidden(format!(
                    "Required role: {}",
                    required_role
                )));
            }

            Ok(next.run(req).await)
        })
    }
}

