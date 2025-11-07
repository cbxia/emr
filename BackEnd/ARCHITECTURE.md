# EMR Backend Architecture

## Overview

The EMR backend is built using a **layered architecture** pattern with Rust and Axum, designed for security, performance, and maintainability. The system follows HIPAA compliance requirements with comprehensive audit logging and role-based access control.

## Architecture Layers

```
┌─────────────────────────────────────────┐
│          HTTP Request (Client)          │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│        Middleware Layer                 │
│  ┌────────────────────────────────────┐ │
│  │ Request ID → Rate Limit → Auth    │ │
│  │      → Audit → CORS → Tracing     │ │
│  └────────────────────────────────────┘ │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│         Handler Layer (Routes)          │
│  - Extract request parameters           │
│  - Call service methods                 │
│  - Return HTTP responses                │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│         Service Layer (Business)        │
│  - Validate business rules              │
│  - Orchestrate repository calls         │
│  - Apply domain logic                   │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│       Repository Layer (Data Access)    │
│  - Execute SQL queries (SQLx)           │
│  - Map database rows to models          │
│  - Handle database errors               │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│         PostgreSQL Database             │
│  - Tables, views, stored procedures     │
│  - Indexes for performance              │
│  - Constraints for integrity            │
└─────────────────────────────────────────┘
```

## Layer Details

### 1. Middleware Layer

**Location**: `src/middleware/`

Middleware functions execute in order for each request:

1. **Request ID** (`request_id.rs`)
   - Generates UUID for request tracing
   - Adds X-Request-ID header to response
   - Enables correlation across logs

2. **Rate Limiting** (`rate_limit.rs`)
   - Token bucket algorithm
   - Per-IP rate limiting
   - Configurable thresholds (100 req/min default)
   - Returns 429 Too Many Requests when exceeded

3. **Authentication** (`auth.rs`)
   - Validates JWT tokens
   - Extracts user claims (ID, username, email, roles)
   - Inserts `UserContext` into request extensions
   - Returns 401 Unauthorized if invalid

4. **Audit Logging** (`audit.rs`)
   - Logs all PHI access to `audit_log` table
   - Records: user, action, resource, IP address, timestamp
   - Async/non-blocking (fire and forget)
   - HIPAA compliance requirement

5. **CORS** (tower-http)
   - Cross-Origin Resource Sharing
   - Configurable allowed origins

6. **Tracing** (tower-http)
   - HTTP request/response logging
   - Performance metrics

### 2. Handler Layer

**Location**: `src/handlers/`

Handlers are HTTP endpoint functions that:
- Extract request data (Path, Query, Json, State)
- Extract `UserContext` for authenticated requests
- Call service layer methods
- Map results to HTTP responses (Json, StatusCode)
- Handle errors with proper status codes

**Example**:
```rust
pub async fn get_patient(
    State(patient_service): State<PatientService>,
    user_context: UserContext,
    Path(id): Path<i64>,
) -> Result<Json<Patient>> {
    let patient = patient_service.get_patient(id).await?;
    Ok(Json(patient))
}
```

### 3. Service Layer

**Location**: `src/services/`

Services contain business logic and orchestrate repository calls:

**AuthService** (`auth_service.rs`):
- Login/logout
- JWT token generation and verification
- Password change
- Account lockout after failed attempts
- Token refresh

**PatientService** (`patient_service.rs`):
- Create patient with validation
- Retrieve patient by ID
- List patients with pagination
- Update patient (partial updates)
- Soft delete patient

**Key Responsibilities**:
- Validate business rules (e.g., MRN uniqueness)
- Check permissions
- Coordinate multiple repository calls
- Return domain models

### 4. Repository Layer

**Location**: `src/repositories/`

Repositories handle database access with SQLx:

**PatientRepository** (`patient_repo.rs`):
- CRUD operations for patients
- Compile-time verified SQL queries
- Type-safe database mapping

**UserRepository** (`user_repo.rs`):
- User authentication queries
- Role and permission retrieval
- Login attempt tracking

**Key Features**:
- `sqlx::query_as!` macro for compile-time query verification
- `FromRow` trait for automatic struct mapping
- Error handling with `Result<T, sqlx::Error>`

### 5. Models/DTOs

**Location**: `src/models/`

Data structures representing domain entities and data transfer objects:

**Patient** (`patient.rs`):
- Core patient entity matching database schema
- Request DTOs (Create, Update)
- Pagination models
- Enum types (Gender, BloodType) with SQL mapping

**User** (`user.rs`):
- User entity
- Auth DTOs (LoginRequest, LoginResponse, Claims)
- UserContext for request processing

**Traits**:
- `Serialize/Deserialize` (serde)
- `ToSchema` (utoipa for OpenAPI)
- `FromRow` (sqlx)
- `Validate` (validator)

### 6. Configuration

**Location**: `src/config/`

Environment-based configuration with the `config` crate:

- TOML files (`config/default.toml`)
- Environment variables (prefix `APP__`)
- Hierarchical override: env vars > env-specific TOML > default TOML

**Settings**:
- Server (host, port, workers)
- Database (URL, connection pool)
- JWT (secret, token expiry)
- Logging (level)

### 7. Utilities

**Location**: `src/utils/`

**Error Handling** (`errors.rs`):
- `AppError` enum for all error types
- `IntoResponse` implementation for Axum
- Consistent JSON error responses

**Validation** (`validation.rs`):
- MRN format validation
- NPI number validation
- Email validation
- Struct validation with `validator` crate

**Encryption** (`encryption.rs`):
- Argon2 password hashing
- Password verification
- OWASP-compliant security

## Database Schema

**PostgreSQL 18+** with DDL scripts in `DDL/Postgres/`:

1. **Schema Creation** - Namespace organization
2. **Tables** - 20+ tables for patients, users, encounters, prescriptions, etc.
3. **Indexes** - 100+ indexes for query optimization
4. **Constraints** - Foreign keys, check constraints, unique constraints
5. **Views** - Reporting and summary views
6. **Reference Data** - Roles, permissions, ICD/CPT codes, medications
7. **Stored Procedures** - PL/pgSQL functions for complex operations

## Security Architecture

### Authentication Flow

```
1. Client → POST /api/auth/login {username, password}
2. Handler → AuthService.login()
3. AuthService → UserRepository.find_by_username()
4. Verify password with Argon2
5. Check account lockout status
6. Fetch user roles
7. Generate JWT access token (24h)
8. Generate JWT refresh token (30d)
9. Return tokens + user info
10. Client stores tokens
11. Client → GET /api/patients (with Bearer token)
12. Middleware extracts and verifies JWT
13. Inserts UserContext into request
14. Handler accesses UserContext
```

### Authorization

**Role-Based Access Control (RBAC)**:
- Roles stored in database
- Permissions associated with roles
- JWT contains user roles
- Middleware can enforce role requirements
- Service layer checks permissions

### HIPAA Compliance

1. **Audit Logging**:
   - All PHI access logged to `audit_log` table
   - Includes: user_id, action, resource_type, resource_id, IP, timestamp
   - Retention: configurable (default 7 years)

2. **Access Control**:
   - Authentication required for all clinical endpoints
   - Role-based authorization
   - Account lockout after failed attempts

3. **Data Encryption**:
   - Passwords: Argon2 hashing
   - Transit: HTTPS/TLS (configured at reverse proxy)
   - At rest: PostgreSQL encryption (configured separately)

4. **Data Integrity**:
   - Database constraints
   - Transaction management
   - Soft deletes (audit trail)

## Performance Optimizations

### Database

- **Connection Pooling**: SQLx pool with min/max connections
- **Indexes**: 100+ indexes on frequently queried columns
- **Prepared Statements**: SQLx uses prepared statements
- **Materialized Views**: For complex reporting queries

### Caching

- **Rate Limiter**: Moka cache for token buckets
- **Future**: Add application-level caching for reference data

### Async Processing

- **Tokio Runtime**: Non-blocking I/O for high concurrency
- **Audit Logging**: Fire-and-forget async to avoid blocking requests
- **Connection Pool**: Async database connections

## Error Handling Strategy

### Error Types

```rust
pub enum AppError {
    Database(sqlx::Error),
    Validation(String),
    Unauthorized(String),
    NotFound(String),
    Forbidden(String),
    Conflict(String),
    Internal(String),
    Config(config::ConfigError),
}
```

### Error Flow

1. Error occurs in repository/service
2. Propagated with `?` operator
3. Converted to `AppError`
4. `IntoResponse` trait creates HTTP response
5. JSON error + appropriate status code sent to client

### Error Response Format

```json
{
  "error": "Validation",
  "message": "MRN must be 8-20 characters long",
  "timestamp": "2024-01-15T10:30:00Z"
}
```

## Deployment Architecture

### Containerization

**Docker Multi-Stage Build**:
1. **Builder**: Rust 1.75-slim → compile binary
2. **Runtime**: Debian bookworm-slim → run binary

Benefits:
- Small image size (~100MB)
- No build tools in production image
- Cached dependency layer

### Docker Compose

Services:
- **postgres**: PostgreSQL 18 database
- **api**: EMR backend API
- **pgadmin**: Database management UI (optional)

### Production Deployment

**Recommended Stack**:
- Load Balancer (nginx/traefik) → HTTPS termination
- Multiple API containers (horizontal scaling)
- PostgreSQL cluster (primary + replicas)
- Redis/Memcached for caching (future)
- Prometheus + Grafana for monitoring (future)

## Testing Strategy

### Unit Tests

- Validation functions (`utils/validation.rs`)
- Encryption functions (`utils/encryption.rs`)
- Business logic methods

### Integration Tests

- Repository layer with test database
- Service layer with mocked repositories
- Handler layer with test server

### Load Testing

- `wrk` or `k6` for performance benchmarks
- Target: 1000+ req/sec with <50ms latency

## Monitoring & Observability

### Logging

- Structured logging with `tracing`
- Log levels: error, warn, info, debug, trace
- JSON format for production
- Request ID correlation

### Health Checks

- `/health` endpoint
- Database connectivity check (future)
- Kubernetes liveness/readiness probes

### Metrics (Future)

- Prometheus metrics export
- Request duration histograms
- Error rate counters
- Database connection pool metrics

## Development Workflow

1. **Code Changes**: Edit source files
2. **Compile Check**: `cargo check` (fast syntax check)
3. **Build**: `cargo build` (full compilation)
4. **Test**: `cargo test` (run tests)
5. **Lint**: `cargo clippy` (code quality)
6. **Format**: `cargo fmt` (code style)
7. **Run**: `cargo run` (start server)

## Future Enhancements

1. **OpenAPI Documentation**: Swagger UI integration
2. **WebSockets**: Real-time updates for clinical dashboards
3. **Multi-Tenancy**: Support multiple healthcare facilities
4. **HL7/FHIR**: Standards-based interoperability
5. **Advanced Search**: Full-text search with Elasticsearch
6. **Caching Layer**: Redis for performance
7. **Metrics**: Prometheus integration
8. **GraphQL**: Alternative API interface

## References

- [Axum Documentation](https://docs.rs/axum/)
- [SQLx Documentation](https://docs.rs/sqlx/)
- [Tokio Documentation](https://tokio.rs/)
- [HIPAA Security Rule](https://www.hhs.gov/hipaa/for-professionals/security/)
