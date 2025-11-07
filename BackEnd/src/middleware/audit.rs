use axum::{
    extract::{Request, State},
    middleware::Next,
    response::Response,
};
use sqlx::PgPool;
use crate::models::UserContext;
use crate::utils::Result;

/// Audit logging middleware - logs all PHI access to audit_log table
pub async fn audit_middleware(
    State(pool): State<PgPool>,
    req: Request,
    next: Next,
) -> Result<Response> {
    // Extract user context if authenticated
    let user_context = req.extensions().get::<UserContext>().cloned();

    // Extract request details
    let method = req.method().to_string();
    let path = req.uri().path().to_string();
    let ip_address = req
        .headers()
        .get("X-Forwarded-For")
        .and_then(|h| h.to_str().ok())
        .or_else(|| {
            req.headers()
                .get("X-Real-IP")
                .and_then(|h| h.to_str().ok())
        })
        .map(|s| s.to_string());

    // Process request
    let response = next.run(req).await;

    // Log audit entry (fire and forget, don't block response)
    if let Some(user_ctx) = user_context {
        let pool_clone = pool.clone();
        tokio::spawn(async move {
            let resource_type = extract_resource_type(&path);
            let resource_id = extract_resource_id(&path);
            let action = map_method_to_action(&method);

            let _ = sqlx::query!(
                r#"
                INSERT INTO audit_log (
                    user_id, action, resource_type, resource_id, 
                    ip_address, user_agent, details
                )
                VALUES ($1, $2, $3, $4, $5, $6, $7)
                "#,
                user_ctx.user_id,
                action,
                resource_type,
                resource_id,
                ip_address,
                None::<String>, // user_agent - could be extracted from headers
                serde_json::json!({
                    "method": method,
                    "path": path,
                })
            )
            .execute(&pool_clone)
            .await;
        });
    }

    Ok(response)
}

/// Extract resource type from path (e.g., "/api/patients/123" -> "patient")
fn extract_resource_type(path: &str) -> Option<String> {
    let parts: Vec<&str> = path.split('/').collect();
    if parts.len() >= 3 {
        Some(parts[2].trim_end_matches('s').to_string())
    } else {
        None
    }
}

/// Extract resource ID from path (e.g., "/api/patients/123" -> 123)
fn extract_resource_id(path: &str) -> Option<i64> {
    let parts: Vec<&str> = path.split('/').collect();
    if parts.len() >= 4 {
        parts[3].parse::<i64>().ok()
    } else {
        None
    }
}

/// Map HTTP method to audit action
fn map_method_to_action(method: &str) -> String {
    match method {
        "GET" => "READ",
        "POST" => "CREATE",
        "PUT" | "PATCH" => "UPDATE",
        "DELETE" => "DELETE",
        _ => "OTHER",
    }
    .to_string()
}
