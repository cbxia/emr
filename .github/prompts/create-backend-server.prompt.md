---
mode: agent
description: Guidelines for developing the EMR backend API server
applyTo: 'BackEnd/**'
---

# EMR Backend Server Development (Rust + Axum)

## Reference
> 📋 **See**: [project.objective.prompt.md](./project.objective.prompt.md) for overall project context and objectives.

## Purpose
Develop a secure, scalable, and maintainable RESTful API server using Rust and Axum framework that serves as the backend for the EMR system, managing all business logic, data access, and integration points. Rust provides memory safety, zero-cost abstractions, and fearless concurrency, making it ideal for a high-performance, HIPAA-compliant healthcare system.

## Architecture Principles
1. **RESTful API Design**: Follow REST conventions for resource endpoints
2. **Layered Architecture**: Controllers → Services → Repositories/DAL
3. **Security First**: Authentication, authorization, input validation, encryption
4. **HIPAA Compliance**: Audit logging, PHI protection, access controls
5. **Error Handling**: Consistent error responses with appropriate HTTP status codes
6. **API Documentation**: OpenAPI/Swagger documentation
7. **Testing**: Unit tests, integration tests, security tests

## Technology Stack
- **Language**: Rust (stable, latest version)
- **Web Framework**: Axum (asynchronous, ergonomic web framework)
- **Database**: PostgreSQL 18+ with async driver (sqlx or tokio-postgres)
- **ORM/Query Builder**: SQLx (compile-time checked SQL queries)
- **Authentication**: JWT tokens with refresh token rotation (jsonwebtoken crate)
- **Validation**: Validator crate or custom validation with serde
- **Serialization**: Serde (JSON serialization/deserialization)
- **Async Runtime**: Tokio (async/await runtime)
- **Logging**: tracing + tracing-subscriber (structured logging)
- **Error Handling**: thiserror + anyhow for error management
- **Configuration**: config crate + dotenvy for environment variables
- **Documentation**: utoipa (OpenAPI/Swagger documentation)
- **Testing**: cargo test with tokio::test for async tests
- **Security**: argon2 for password hashing, tower middleware

## Rust/Axum Architecture

### Project Structure
```
BackEnd/
├── src/
│   ├── main.rs                 # Application entry point
│   ├── config/
│   │   ├── mod.rs              # Configuration management
│   │   └── settings.rs         # Application settings
│   ├── models/
│   │   ├── mod.rs              # Data models
│   │   ├── patient.rs          # Patient model
│   │   ├── encounter.rs        # Encounter model
│   │   └── ...                 # Other models
│   ├── routes/
│   │   ├── mod.rs              # Route registration
│   │   ├── auth.rs             # Auth routes
│   │   ├── patient.rs          # Patient routes
│   │   ├── encounter.rs        # Encounter routes
│   │   └── ...                 # Other routes
│   ├── handlers/
│   │   ├── mod.rs              # Request handlers
│   │   ├── auth.rs             # Auth handlers
│   │   ├── patient.rs          # Patient handlers
│   │   └── ...                 # Other handlers
│   ├── services/
│   │   ├── mod.rs              # Business logic layer
│   │   ├── patient_service.rs  # Patient business logic
│   │   ├── prescription_service.rs
│   │   └── ...                 # Other services
│   ├── repositories/
│   │   ├── mod.rs              # Database access layer
│   │   ├── patient_repo.rs     # Patient database operations
│   │   └── ...                 # Other repositories
│   ├── middleware/
│   │   ├── mod.rs              # Custom middleware
│   │   ├── auth.rs             # JWT authentication
│   │   ├── audit.rs            # Audit logging
│   │   ├── rate_limit.rs       # Rate limiting
│   │   └── request_id.rs       # Request ID generation
│   ├── utils/
│   │   ├── mod.rs              # Utility functions
│   │   ├── validation.rs       # Input validation
│   │   ├── encryption.rs       # Encryption helpers
│   │   └── errors.rs           # Custom error types
│   └── db/
│       ├── mod.rs              # Database connection
│       └── pool.rs             # Connection pooling
├── migrations/                  # SQLx database migrations
├── tests/
│   ├── integration/            # Integration tests
│   └── common/                 # Test utilities
├── Cargo.toml                   # Rust dependencies
├── .env.example                 # Environment template
└── README.md                    # Setup documentation
```

### Axum Router Example
```rust
use axum::{
    Router,
    routing::{get, post, put, delete},
    middleware,
};

pub fn create_routes(state: AppState) -> Router {
    Router::new()
        .route("/api/v1/patients", get(handlers::patient::list_patients))
        .route("/api/v1/patients", post(handlers::patient::create_patient))
        .route("/api/v1/patients/:id", get(handlers::patient::get_patient))
        .route("/api/v1/patients/:id", put(handlers::patient::update_patient))
        .route("/api/v1/patients/:id", delete(handlers::patient::delete_patient))
        .layer(middleware::from_fn_with_state(
            state.clone(),
            middleware::auth::authenticate
        ))
        .layer(middleware::from_fn(middleware::audit::audit_log))
        .layer(middleware::from_fn(middleware::request_id::generate_request_id))
        .with_state(state)
}
```

### Handler Pattern
```rust
use axum::{
    extract::{State, Path, Json},
    http::StatusCode,
    response::IntoResponse,
};

pub async fn create_patient(
    State(state): State<AppState>,
    Json(payload): Json<CreatePatientRequest>,
) -> Result<impl IntoResponse, AppError> {
    // Validate input
    payload.validate()?;
    
    // Call service layer
    let patient = state.patient_service
        .create_patient(payload)
        .await?;
    
    Ok((StatusCode::CREATED, Json(patient)))
}
```

### Database Connection with SQLx
```rust
use sqlx::{PgPool, postgres::PgPoolOptions};

pub async fn create_pool(database_url: &str) -> Result<PgPool, sqlx::Error> {
    PgPoolOptions::new()
        .max_connections(20)
        .connect(database_url)
        .await
}

// Compile-time verified queries
pub async fn get_patient_by_id(pool: &PgPool, id: i64) -> Result<Patient, sqlx::Error> {
    sqlx::query_as!(
        Patient,
        r#"
        SELECT id, mrn, first_name, last_name, date_of_birth, gender as "gender: Gender"
        FROM emr.patients
        WHERE id = $1 AND is_deleted = false
        "#,
        id
    )
    .fetch_one(pool)
    .await
}
```

### Endpoint Organization
```
/api/v1/
  /auth/                 # Authentication & authorization
    POST /login
    POST /logout
    POST /refresh
    POST /change-password
  
  /patients/             # Patient management
    GET    /patients
    POST   /patients
    GET    /patients/:id
    PUT    /patients/:id
    DELETE /patients/:id
    GET    /patients/:id/medical-history
    GET    /patients/:id/allergies
    POST   /patients/:id/allergies
  
  /encounters/           # Clinical visits
    GET    /encounters
    POST   /encounters
    GET    /encounters/:id
    PUT    /encounters/:id
    POST   /encounters/:id/diagnoses
    POST   /encounters/:id/procedures
  
  /prescriptions/        # Medication management
    GET    /prescriptions
    POST   /prescriptions
    GET    /prescriptions/:id
    PUT    /prescriptions/:id
    POST   /prescriptions/:id/refill
  
  /appointments/         # Scheduling
    GET    /appointments
    POST   /appointments
    PUT    /appointments/:id
    DELETE /appointments/:id
  
  /users/                # User management
    GET    /users
    POST   /users
    PUT    /users/:id
    GET    /users/:id/roles
  
  /reports/              # Analytics & reporting
    GET    /reports/patient-statistics
    GET    /reports/appointment-summary
    GET    /reports/audit-trail
```

## Core Middleware
1. **Authentication**: Verify JWT tokens, extract user context
2. **Authorization**: Role-based access control (RBAC)
3. **Request Validation**: Schema validation for all inputs
4. **Audit Logging**: Log all PHI access with user, timestamp, action
5. **Rate Limiting**: Prevent abuse and DoS attacks
6. **CORS**: Configure appropriate cross-origin policies
7. **Error Handler**: Centralized error handling and logging
8. **Request ID**: Generate correlation IDs for request tracing

## Rust-Specific Security Best Practices

### Type Safety
- Leverage Rust's type system for compile-time guarantees
- Use newtype pattern for domain-specific types (PatientId, MRN, NPI)
- Avoid `unwrap()` and `expect()` in production code
- Use `Result<T, E>` for all fallible operations

### Memory Safety
- Rust's ownership system prevents memory leaks and data races
- No null pointer dereferences (use `Option<T>`)
- Automatic memory management without garbage collection
- Thread-safe by default with Send/Sync traits

### Authentication & Authorization
```rust
// JWT middleware with state
pub async fn authenticate<B>(
    State(state): State<AppState>,
    mut req: Request<B>,
    next: Next<B>,
) -> Result<Response, AuthError> {
    let token = extract_bearer_token(&req)?;
    let claims = state.jwt_service.verify_token(&token)?;
    
    // Store user context in request extensions
    req.extensions_mut().insert(UserContext::from(claims));
    
    Ok(next.run(req).await)
}
```

### Password Hashing
```rust
use argon2::{
    password_hash::{rand_core::OsRng, PasswordHash, PasswordHasher, PasswordVerifier, SaltString},
    Argon2,
};

pub fn hash_password(password: &str) -> Result<String, argon2::password_hash::Error> {
    let salt = SaltString::generate(&mut OsRng);
    let argon2 = Argon2::default();
    Ok(argon2.hash_password(password.as_bytes(), &salt)?.to_string())
}

pub fn verify_password(password: &str, hash: &str) -> Result<bool, argon2::password_hash::Error> {
    let parsed_hash = PasswordHash::new(hash)?;
    Ok(Argon2::default().verify_password(password.as_bytes(), &parsed_hash).is_ok())
}
```

### Authentication & Authorization
- Implement OAuth 2.0 or JWT-based authentication
- Enforce strong password policies
- Multi-factor authentication (MFA) support
- Role-based access control with granular permissions
- Session timeout and token expiration
- Secure password storage (bcrypt/Argon2)

### Data Protection
- Encrypt PHI in transit (TLS 1.3+) and at rest
- Sanitize all inputs to prevent SQL injection, XSS
- Parameterized queries (never string concatenation)
- Implement Content Security Policy headers
- Mask sensitive data in logs and error messages

### Audit & Compliance
- Log all access to PHI (who, what, when, from where)
- Maintain immutable audit trails
- Implement data retention policies
- Support audit report generation
- Track failed login attempts and security events

## Data Validation
- Validate all inputs against schemas
- Enforce business rules (e.g., appointment date cannot be in past)
- Check for drug interactions before prescribing
- Verify patient allergies before medication
- Validate ICD/CPT codes against reference tables

## Error Handling with Rust

### Custom Error Types
```rust
use axum::{
    http::StatusCode,
    response::{IntoResponse, Response},
    Json,
};
use serde::Serialize;
use thiserror::Error;

#[derive(Error, Debug)]
pub enum AppError {
    #[error("Database error: {0}")]
    Database(#[from] sqlx::Error),
    
    #[error("Validation error: {0}")]
    Validation(String),
    
    #[error("Authentication failed")]
    Unauthorized,
    
    #[error("Resource not found")]
    NotFound,
    
    #[error("Internal server error")]
    Internal(#[from] anyhow::Error),
}

#[derive(Serialize)]
struct ErrorResponse {
    error: ErrorDetail,
}

#[derive(Serialize)]
struct ErrorDetail {
    code: String,
    message: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    details: Option<Vec<ValidationError>>,
    timestamp: String,
    request_id: String,
}

impl IntoResponse for AppError {
    fn into_response(self) -> Response {
        let (status, code, message) = match self {
            AppError::Database(_) => (StatusCode::INTERNAL_SERVER_ERROR, "DATABASE_ERROR", self.to_string()),
            AppError::Validation(msg) => (StatusCode::BAD_REQUEST, "VALIDATION_ERROR", msg),
            AppError::Unauthorized => (StatusCode::UNAUTHORIZED, "UNAUTHORIZED", self.to_string()),
            AppError::NotFound => (StatusCode::NOT_FOUND, "NOT_FOUND", self.to_string()),
            AppError::Internal(_) => (StatusCode::INTERNAL_SERVER_ERROR, "INTERNAL_ERROR", self.to_string()),
        };

        let body = Json(ErrorResponse {
            error: ErrorDetail {
                code: code.to_string(),
                message,
                details: None,
                timestamp: chrono::Utc::now().to_rfc3339(),
                request_id: "...".to_string(), // Extract from request extensions
            },
        });

        (status, body).into_response()
    }
}
```

## Rust Performance Optimizations

### Async/Await with Tokio
- Use async/await for all I/O operations (database, HTTP requests)
- Tokio runtime provides work-stealing scheduler for efficient task execution
- Connection pooling with SQLx automatically manages connections

### Database Access
```rust
// Connection pooling configured in main.rs
let pool = PgPoolOptions::new()
    .max_connections(20)
    .min_connections(5)
    .acquire_timeout(Duration::from_secs(30))
    .idle_timeout(Duration::from_secs(600))
    .max_lifetime(Duration::from_secs(1800))
    .connect(&config.database_url)
    .await?;
```

### Caching Strategy
```rust
use moka::future::Cache;

pub struct AppState {
    db_pool: PgPool,
    icd_cache: Cache<String, IcdCode>,
    medication_cache: Cache<i64, Medication>,
    // ...
}

// Cache reference data with TTL
let icd_cache = Cache::builder()
    .max_capacity(10_000)
    .time_to_live(Duration::from_secs(3600))
    .build();
```

### Pagination
```rust
#[derive(Deserialize)]
pub struct PaginationParams {
    #[serde(default = "default_page")]
    page: i64,
    #[serde(default = "default_limit")]
    limit: i64,
}

fn default_page() -> i64 { 1 }
fn default_limit() -> i64 { 20 }

pub async fn list_patients(
    Query(params): Query<PaginationParams>,
    State(state): State<AppState>,
) -> Result<Json<PaginatedResponse<Patient>>, AppError> {
    let offset = (params.page - 1) * params.limit;
    let patients = state.patient_repo
        .find_all(params.limit, offset)
        .await?;
    
    Ok(Json(PaginatedResponse {
        data: patients,
        page: params.page,
        limit: params.limit,
        total: state.patient_repo.count().await?,
    }))
}
```

### Zero-Copy Serialization
- Serde efficiently serializes/deserializes without intermediate allocations
- Use `&str` and `&[u8]` where possible to avoid copying
- Leverage Rust's move semantics for ownership transfer

## Rust Testing with Tokio

### Unit Tests
```rust
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_mrn_validation() {
        assert!(validate_mrn("MRN12345678").is_ok());
        assert!(validate_mrn("ABC").is_err());
    }

    #[tokio::test]
    async fn test_password_hashing() {
        let password = "SecureP@ssw0rd123";
        let hash = hash_password(password).unwrap();
        assert!(verify_password(password, &hash).unwrap());
    }
}
```

### Integration Tests
```rust
// tests/integration/patient_api_test.rs
use axum::{
    body::Body,
    http::{Request, StatusCode},
};
use tower::ServiceExt; // for `oneshot` and `ready`

#[tokio::test]
async fn test_create_patient() {
    let app = create_test_app().await;
    
    let response = app
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/v1/patients")
                .header("content-type", "application/json")
                .header("authorization", "Bearer test-token")
                .body(Body::from(
                    serde_json::to_vec(&create_patient_payload()).unwrap(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();

    assert_eq!(response.status(), StatusCode::CREATED);
}
```

### Test Utilities
```rust
pub async fn create_test_app() -> Router {
    let config = Config::from_env_test();
    let pool = create_test_db_pool(&config.database_url).await;
    create_routes(AppState::new(pool))
}

pub async fn create_test_db_pool(url: &str) -> PgPool {
    let pool = PgPoolOptions::new()
        .max_connections(5)
        .connect(url)
        .await
        .expect("Failed to create test pool");
    
    // Run migrations
    sqlx::migrate!("./migrations")
        .run(&pool)
        .await
        .expect("Failed to run migrations");
    
    pool
}
```

## Rust Code Quality Standards

### Formatting & Linting
- Use `rustfmt` for consistent code formatting (run `cargo fmt`)
- Use `clippy` for additional lints and best practices (run `cargo clippy`)
- Follow Rust API Guidelines: https://rust-lang.github.io/api-guidelines/
- Enable warnings in Cargo.toml:
```toml
[lints.rust]
unsafe_code = "forbid"
[lints.clippy]
enum_glob_use = "deny"
unwrap_used = "deny"
```

### Documentation
```rust
/// Creates a new patient record with validation
///
/// # Arguments
/// * `payload` - The patient data to create
///
/// # Returns
/// * `Ok(Patient)` - Successfully created patient
/// * `Err(AppError)` - Validation or database error
///
/// # Errors
/// Returns `AppError::Validation` if:
/// - MRN format is invalid
/// - Required fields are missing
/// - Date of birth is in the future
///
/// # Example
/// ```
/// let patient = create_patient(CreatePatientRequest {
///     mrn: "MRN12345678".to_string(),
///     first_name: "John".to_string(),
///     // ...
/// }).await?;
/// ```
pub async fn create_patient(
    payload: CreatePatientRequest,
) -> Result<Patient, AppError> {
    // Implementation
}
```

### Naming Conventions
- Use `snake_case` for variables, functions, and modules
- Use `PascalCase` for types, traits, and enum variants
- Use `SCREAMING_SNAKE_CASE` for constants
- Prefix boolean functions with `is_`, `has_`, `can_`, etc.

### Design Patterns
- **Newtype Pattern**: Wrap primitives for type safety
```rust
pub struct PatientId(i64);
pub struct Mrn(String);
```
- **Builder Pattern**: For complex object construction
- **Repository Pattern**: Abstract database access
- **Service Layer**: Business logic separation

## Rust Environment Configuration

### Configuration Management
```rust
// config/settings.rs
use serde::Deserialize;
use config::{Config, ConfigError, Environment, File};

#[derive(Debug, Deserialize, Clone)]
pub struct Settings {
    pub server: ServerSettings,
    pub database: DatabaseSettings,
    pub jwt: JwtSettings,
    pub logging: LoggingSettings,
}

#[derive(Debug, Deserialize, Clone)]
pub struct ServerSettings {
    pub host: String,
    pub port: u16,
    pub workers: usize,
}

#[derive(Debug, Deserialize, Clone)]
pub struct DatabaseSettings {
    pub url: String,
    pub max_connections: u32,
}

#[derive(Debug, Deserialize, Clone)]
pub struct JwtSettings {
    pub secret: String,
    pub expiration_hours: i64,
}

impl Settings {
    pub fn new() -> Result<Self, ConfigError> {
        let env = std::env::var("RUN_MODE").unwrap_or_else(|_| "development".to_string());
        
        let settings = Config::builder()
            .add_source(File::with_name("config/default"))
            .add_source(File::with_name(&format!("config/{}", env)).required(false))
            .add_source(Environment::with_prefix("APP").separator("__"))
            .build()?;
        
        settings.try_deserialize()
    }
}
```

### Environment Variables (.env)
```bash
# Server Configuration
APP__SERVER__HOST=0.0.0.0
APP__SERVER__PORT=8080
APP__SERVER__WORKERS=4

# Database Configuration
APP__DATABASE__URL=postgresql://user:password@localhost:5432/emr_db
APP__DATABASE__MAX_CONNECTIONS=20

# JWT Configuration
APP__JWT__SECRET=your-secret-key-here
APP__JWT__EXPIRATION_HOURS=24

# Logging
APP__LOGGING__LEVEL=info
RUST_LOG=emr_api=debug,tower_http=debug,sqlx=warn
```

### Secrets Management
- Never commit secrets to version control
- Use environment-specific `.env` files (`.env.development`, `.env.production`)
- Add `.env*` to `.gitignore` (except `.env.example`)
- In production, use:
  - Azure Key Vault
  - AWS Secrets Manager
  - HashiCorp Vault
  - Kubernetes Secrets

## Cargo.toml Dependencies

```toml
[package]
name = "emr-api"
version = "1.0.0"
edition = "2021"
rust-version = "1.75"

[dependencies]
# Web framework
axum = { version = "0.7", features = ["macros"] }
tokio = { version = "1.35", features = ["full"] }
tower = { version = "0.4", features = ["util"] }
tower-http = { version = "0.5", features = ["fs", "trace", "cors", "request-id"] }

# Database
sqlx = { version = "0.7", features = ["runtime-tokio-rustls", "postgres", "uuid", "chrono", "migrate"] }

# Serialization
serde = { version = "1.0", features = ["derive"] }
serde_json = "1.0"

# Authentication & Security
jsonwebtoken = "9.2"
argon2 = "0.5"
uuid = { version = "1.6", features = ["v4", "serde"] }

# Error handling
thiserror = "1.0"
anyhow = "1.0"

# Validation
validator = { version = "0.18", features = ["derive"] }

# Configuration
config = "0.14"
dotenvy = "0.15"

# Logging
tracing = "0.1"
tracing-subscriber = { version = "0.3", features = ["env-filter", "json"] }

# Date/Time
chrono = { version = "0.4", features = ["serde"] }

# Caching
moka = { version = "0.12", features = ["future"] }

# OpenAPI Documentation
utoipa = { version = "4.2", features = ["axum_extras", "chrono", "uuid"] }
utoipa-swagger-ui = { version = "6.0", features = ["axum"] }

[dev-dependencies]
# Testing
tokio-test = "0.4"
tower = { version = "0.4", features = ["util"] }
http-body-util = "0.1"

[lints.rust]
unsafe_code = "forbid"

[lints.clippy]
enum_glob_use = "deny"
unwrap_used = "warn"
```

## Deployment

### Building for Production
```bash
# Build optimized release binary
cargo build --release

# The binary will be in target/release/emr-api
# Size: ~10-20MB (optimized with strip and LTO)
```

### Dockerfile
```dockerfile
# Build stage
FROM rust:1.75-slim as builder

WORKDIR /app
COPY Cargo.toml Cargo.lock ./
COPY src ./src
COPY migrations ./migrations

RUN cargo build --release

# Runtime stage
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y \
    ca-certificates \
    libssl3 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=builder /app/target/release/emr-api /usr/local/bin/emr-api
COPY config ./config
COPY migrations ./migrations

ENV RUST_LOG=info
ENV APP__SERVER__HOST=0.0.0.0
ENV APP__SERVER__PORT=8080

EXPOSE 8080

CMD ["emr-api"]
```

### Docker Compose
```yaml
version: '3.8'

services:
  api:
    build: .
    ports:
      - "8080:8080"
    environment:
      - APP__DATABASE__URL=postgresql://postgres:password@db:5432/emr_db
      - APP__JWT__SECRET=${JWT_SECRET}
    depends_on:
      - db
    restart: unless-stopped

  db:
    image: postgres:18-alpine
    environment:
      - POSTGRES_DB=emr_db
      - POSTGRES_USER=postgres
      - POSTGRES_PASSWORD=password
    volumes:
      - postgres_data:/var/lib/postgresql/data
    ports:
      - "5432:5432"

volumes:
  postgres_data:
```

### Systemd Service (Linux)
```ini
[Unit]
Description=EMR API Server
After=network.target postgresql.service

[Service]
Type=simple
User=emr
Group=emr
WorkingDirectory=/opt/emr-api
Environment="RUST_LOG=info"
EnvironmentFile=/opt/emr-api/.env
ExecStart=/opt/emr-api/emr-api
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
```

## Documentation Requirements

### OpenAPI/Swagger with utoipa
```rust
use utoipa::{OpenApi, ToSchema};
use utoipa_swagger_ui::SwaggerUi;

#[derive(OpenApi)]
#[openapi(
    paths(
        handlers::patient::create_patient,
        handlers::patient::get_patient,
        handlers::patient::list_patients,
    ),
    components(
        schemas(Patient, CreatePatientRequest, PaginatedResponse<Patient>)
    ),
    tags(
        (name = "patients", description = "Patient management endpoints")
    ),
    info(
        title = "EMR API",
        version = "1.0.0",
        description = "Electronic Medical Records System API",
        license(name = "MIT")
    )
)]
struct ApiDoc;

// In main.rs, mount Swagger UI
let app = Router::new()
    .merge(SwaggerUi::new("/swagger-ui").url("/api-docs/openapi.json", ApiDoc::openapi()))
    .merge(create_routes(state));
```

### Inline API Documentation
```rust
/// Create a new patient
///
/// Creates a new patient record with validation and HIPAA compliance.
#[utoipa::path(
    post,
    path = "/api/v1/patients",
    request_body = CreatePatientRequest,
    responses(
        (status = 201, description = "Patient created successfully", body = Patient),
        (status = 400, description = "Validation error", body = ErrorResponse),
        (status = 401, description = "Unauthorized"),
    ),
    tag = "patients",
    security(("bearer_auth" = []))
)]
pub async fn create_patient(
    State(state): State<AppState>,
    Json(payload): Json<CreatePatientRequest>,
) -> Result<impl IntoResponse, AppError> {
    // Implementation
}
```

### README.md Structure
```markdown
# EMR API - Rust Backend

## Prerequisites
- Rust 1.75+ (install via rustup)
- PostgreSQL 18+
- Docker (optional)

## Quick Start
1. Clone repository
2. Copy `.env.example` to `.env` and configure
3. Run database migrations: `sqlx migrate run`
4. Start server: `cargo run`
5. Access Swagger UI: http://localhost:8080/swagger-ui

## Development
- Run tests: `cargo test`
- Format code: `cargo fmt`
- Lint code: `cargo clippy`
- Generate docs: `cargo doc --open`

## API Documentation
Visit `/swagger-ui` for interactive API documentation.
```

### Architecture Documentation
Create a comprehensive ARCHITECTURE.md documenting:
- System architecture diagram
- Request flow (middleware → handler → service → repository)
- Database connection pooling
- Authentication/authorization flow
- Error handling strategy
- Logging and observability

### Cargo Documentation
```bash
# Generate and open project documentation
cargo doc --no-deps --open

# This will generate HTML docs from your /// comments
# Available at target/doc/emr_api/index.html
```

## Rust-Specific Best Practices Summary

1. **Leverage Type System**: Use newtypes, enums, and the type system for correctness
2. **Avoid Panics**: Never use `unwrap()` or `expect()` in production; always handle `Result`
3. **Memory Safety**: Trust Rust's borrow checker; no manual memory management needed
4. **Zero-Cost Abstractions**: Don't fear abstractions; they compile to efficient code
5. **Async/Await**: Use async for all I/O; Tokio handles concurrency efficiently
6. **Error Handling**: Use `thiserror` for error types, `anyhow` for application errors
7. **Testing**: Write comprehensive tests; Rust makes testing easy and fast
8. **Documentation**: Document public APIs with `///`; cargo doc generates beautiful docs
9. **Performance**: Profile before optimizing; Rust is already fast by default
10. **Security**: Rust prevents entire classes of bugs (null pointers, buffer overflows, data races)

## Additional Resources

- **Axum Documentation**: https://docs.rs/axum/latest/axum/
- **SQLx Guide**: https://docs.rs/sqlx/latest/sqlx/
- **Tokio Tutorial**: https://tokio.rs/tokio/tutorial
- **Rust API Guidelines**: https://rust-lang.github.io/api-guidelines/
- **The Rust Book**: https://doc.rust-lang.org/book/
- **Async Book**: https://rust-lang.github.io/async-book/