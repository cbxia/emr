use axum::{
    extract::{Request, State},
    middleware::Next,
    response::Response,
    http::StatusCode,
};
use std::sync::Arc;
use moka::future::Cache;
use std::time::Duration;
use crate::utils::AppError;

/// Rate limiter using token bucket algorithm
#[derive(Clone)]
pub struct RateLimiter {
    cache: Cache<String, TokenBucket>,
    max_requests: u32,
    window_secs: u64,
}

impl RateLimiter {
    pub fn new(max_requests: u32, window_secs: u64) -> Self {
        Self {
            cache: Cache::builder()
                .time_to_live(Duration::from_secs(window_secs * 2))
                .max_capacity(10_000)
                .build(),
            max_requests,
            window_secs,
        }
    }

    pub async fn check_rate_limit(&self, key: &str) -> Result<(), AppError> {
        let bucket = self
            .cache
            .get_or_insert_with(key.to_string(), || {
                TokenBucket::new(self.max_requests, self.window_secs)
            })
            .await;

        if bucket.try_consume() {
            Ok(())
        } else {
            Err(AppError::Unauthorized(
                "Rate limit exceeded. Please try again later.".to_string(),
            ))
        }
    }
}

/// Token bucket for rate limiting
#[derive(Clone)]
struct TokenBucket {
    tokens: Arc<tokio::sync::Mutex<f64>>,
    max_tokens: u32,
    refill_rate: f64,
    last_refill: Arc<tokio::sync::Mutex<std::time::Instant>>,
}

impl TokenBucket {
    fn new(max_tokens: u32, window_secs: u64) -> Self {
        Self {
            tokens: Arc::new(tokio::sync::Mutex::new(max_tokens as f64)),
            max_tokens,
            refill_rate: max_tokens as f64 / window_secs as f64,
            last_refill: Arc::new(tokio::sync::Mutex::new(std::time::Instant::now())),
        }
    }

    fn try_consume(&self) -> bool {
        let tokens = self.tokens.clone();
        let last_refill = self.last_refill.clone();
        let max_tokens = self.max_tokens;
        let refill_rate = self.refill_rate;

        tokio::task::block_in_place(|| {
            tokio::runtime::Handle::current().block_on(async {
                let mut tokens = tokens.lock().await;
                let mut last_refill = last_refill.lock().await;

                // Refill tokens based on time elapsed
                let now = std::time::Instant::now();
                let elapsed = now.duration_since(*last_refill).as_secs_f64();
                *tokens = (*tokens + elapsed * refill_rate).min(max_tokens as f64);
                *last_refill = now;

                // Try to consume a token
                if *tokens >= 1.0 {
                    *tokens -= 1.0;
                    true
                } else {
                    false
                }
            })
        })
    }
}

/// Rate limiting middleware
pub async fn rate_limit_middleware(
    State(rate_limiter): State<RateLimiter>,
    req: Request,
    next: Next,
) -> Result<Response, AppError> {
    // Extract IP address or user ID for rate limiting
    let key = req
        .headers()
        .get("X-Forwarded-For")
        .and_then(|h| h.to_str().ok())
        .or_else(|| req.headers().get("X-Real-IP").and_then(|h| h.to_str().ok()))
        .unwrap_or("unknown")
        .to_string();

    // Check rate limit
    rate_limiter.check_rate_limit(&key).await?;

    // Continue to next middleware/handler
    Ok(next.run(req).await)
}
