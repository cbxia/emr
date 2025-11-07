use axum::{
    routing::get,
    Router,
    middleware,
};
use sqlx::postgres::PgPoolOptions;
use std::net::SocketAddr;
use tower_http::{
    cors::{Any, CorsLayer},
    trace::TraceLayer,
};
use tracing_subscriber::{layer::SubscriberExt, util::SubscriberInitExt};

mod config;
mod db;
mod handlers;
mod middleware as app_middleware;
mod models;
mod repositories;
mod routes;
mod services;
mod utils;

use config::Settings;
use repositories::{PatientRepository, UserRepository};
use services::{AuthService, PatientService};
use app_middleware::{RateLimiter, rate_limit_middleware, request_id_middleware, audit_middleware};

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    // Load environment variables
    dotenvy::dotenv().ok();

    // Initialize tracing
    tracing_subscriber::registry()
        .with(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| "emr_api=debug,tower_http=debug".into()),
        )
        .with(tracing_subscriber::fmt::layer())
        .init();

    // Load configuration
    let settings = Settings::new()?;
    tracing::info!("Configuration loaded successfully");

    // Create database connection pool
    let pool = PgPoolOptions::new()
        .max_connections(settings.database.max_connections)
        .min_connections(settings.database.min_connections)
        .acquire_timeout(std::time::Duration::from_secs(settings.database.acquire_timeout))
        .connect(&settings.database.url)
        .await?;

    tracing::info!("Database connection pool created");

    // Run migrations
    sqlx::migrate!("./migrations")
        .run(&pool)
        .await?;

    tracing::info!("Database migrations completed");

    // Create repositories
    let user_repo = UserRepository::new(pool.clone());
    let patient_repo = PatientRepository::new(pool.clone());

    // Create services
    let auth_service = AuthService::new(user_repo, &settings);
    let patient_service = PatientService::new(patient_repo);

    // Create rate limiter (100 requests per minute)
    let rate_limiter = RateLimiter::new(100, 60);

    // Build application router
    let app = Router::new()
        .route("/health", get(health_check))
        .nest("/api/auth", routes::auth_routes(auth_service.clone()))
        .nest("/api", routes::patient_routes(patient_service, auth_service.clone()))
        // Global middleware layers
        .layer(middleware::from_fn(request_id_middleware))
        .layer(middleware::from_fn_with_state(pool.clone(), audit_middleware))
        .layer(middleware::from_fn_with_state(rate_limiter, rate_limit_middleware))
        .layer(TraceLayer::new_for_http())
        .layer(
            CorsLayer::new()
                .allow_origin(Any)
                .allow_methods(Any)
                .allow_headers(Any),
        );

    // Create server address
    let addr = SocketAddr::from((
        settings.server.host.parse::<std::net::IpAddr>()?,
        settings.server.port,
    ));

    tracing::info!("Starting server on {}", addr);

    // Start server
    let listener = tokio::net::TcpListener::bind(addr).await?;
    axum::serve(listener, app)
        .await?;

    Ok(())
}

/// Health check endpoint
async fn health_check() -> &'static str {
    "OK"
}
