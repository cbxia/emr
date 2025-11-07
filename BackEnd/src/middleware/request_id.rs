use axum::{
    extract::Request,
    middleware::Next,
    response::Response,
};
use uuid::Uuid;

/// Request ID header name
pub const X_REQUEST_ID: &str = "X-Request-ID";

/// Request ID middleware - generates unique ID for each request
pub async fn request_id_middleware(mut req: Request, next: Next) -> Response {
    // Generate or use existing request ID
    let request_id = req
        .headers()
        .get(X_REQUEST_ID)
        .and_then(|h| h.to_str().ok())
        .map(|s| s.to_string())
        .unwrap_or_else(|| Uuid::new_v4().to_string());

    // Insert request ID into extensions for access in handlers
    req.extensions_mut().insert(request_id.clone());

    // Process request
    let mut response = next.run(req).await;

    // Add request ID to response headers
    response.headers_mut().insert(
        X_REQUEST_ID,
        request_id.parse().unwrap_or_else(|_| {
            panic!("Failed to parse request ID")
        }),
    );

    response
}
