# EMR Backend API

HIPAA-compliant Electronic Medical Records backend built with Rust and Axum.

## Features

- 🔒 **Secure Authentication**: JWT-based authentication with Argon2 password hashing
- 🏥 **Patient Management**: Complete CRUD operations for patient records
- 📊 **Audit Logging**: Comprehensive audit trail for all PHI access
- ⚡ **Rate Limiting**: Token bucket algorithm to prevent abuse
- 🔍 **Request Tracing**: UUID-based request tracking for debugging
- 📝 **Type-Safe Database**: SQLx with compile-time query verification
- 🚀 **High Performance**: Async Rust with Tokio runtime
- 📖 **API Documentation**: OpenAPI/Swagger documentation

## Tech Stack

- **Language**: Rust 1.75+
- **Web Framework**: Axum 0.7
- **Database**: PostgreSQL 18+ with SQLx 0.7
- **Authentication**: JWT with jsonwebtoken 9.2
- **Password Hashing**: Argon2 0.5 (OWASP recommended)
- **Async Runtime**: Tokio 1.35
- **Logging**: tracing + tracing-subscriber
- **Caching**: moka 0.12

## Prerequisites

- Rust 1.75 or later
- PostgreSQL 18 or later
- Docker (optional, for containerized deployment)

## Quick Start

### 1. Database Setup

First, set up the PostgreSQL database using the DDL scripts:

```powershell
# Navigate to DDL directory
cd DDL/Postgres

# Connect to PostgreSQL
psql -U postgres

# Run the DDL scripts in order
\i 01_create_schema.sql
\i 02_create_tables.sql
\i 03_create_indexes.sql
\i 04_create_constraints.sql
\i 05_create_views.sql
\i 06_seed_reference_data.sql
\i 07_create_stored_procedures.sql
```

See `DDL/Postgres/README.md` for detailed database setup instructions.

### 2. Environment Configuration

Copy the example environment file and update with your settings:

```powershell
cp .env.example .env
```

Edit `.env` and configure:
- Database connection URL
- JWT secret key (use a strong random string in production)
- Server host and port
- Token expiry times

### 3. Build and Run

```powershell
# Build the project
cargo build --release

# Run the server
cargo run --release
```

The API will be available at `http://localhost:8080`

## Development

### Running in Development Mode

```powershell
# Run with auto-reload (requires cargo-watch)
cargo install cargo-watch
cargo watch -x run

# Run tests
cargo test

# Check code without building
cargo check

# Format code
cargo fmt

# Run linter
cargo clippy
```

### Database Migrations

This project uses SQLx migrations. The DDL scripts serve as the initial migration.

```powershell
# Create a new migration
sqlx migrate add <migration_name>

# Run migrations
sqlx migrate run

# Revert last migration
sqlx migrate revert
```

### Compile-Time Query Verification

SQLx verifies queries at compile time. Set up the database URL:

```powershell
$env:DATABASE_URL="postgresql://emr_user:password@localhost:5432/emr_db"
```

## API Endpoints

### Authentication

- `POST /api/auth/login` - User login
- `POST /api/auth/logout` - User logout
- `POST /api/auth/refresh` - Refresh access token
- `POST /api/auth/change-password` - Change password

### Patients

- `GET /api/patients` - List patients (paginated)
- `POST /api/patients` - Create patient
- `GET /api/patients/:id` - Get patient by ID
- `PUT /api/patients/:id` - Update patient
- `DELETE /api/patients/:id` - Soft delete patient

### Health Check

- `GET /health` - Health check endpoint

## Authentication

The API uses JWT (JSON Web Tokens) for authentication. Include the token in the Authorization header:

```
Authorization: Bearer <your_access_token>
```

### Login Example

```powershell
curl -X POST http://localhost:8080/api/auth/login `
  -H "Content-Type: application/json" `
  -d '{"username":"admin","password":"Admin@123"}'
```

Response:
```json
{
  "access_token": "eyJ0eXAiOiJKV1QiLCJhbGc...",
  "refresh_token": "eyJ0eXAiOiJKV1QiLCJhbGc...",
  "expires_in": 86400,
  "user": {
    "id": 1,
    "username": "admin",
    "email": "admin@emr.local",
    "first_name": "System",
    "last_name": "Administrator",
    "roles": ["Administrator"]
  }
}
```

## Security Features

### Password Security
- Argon2 hashing algorithm (OWASP recommended)
- Account lockout after 5 failed login attempts (30 minutes)
- Password complexity requirements enforced at application level

### Token Security
- Short-lived access tokens (24 hours default)
- Long-lived refresh tokens (30 days default)
- Tokens include user roles for authorization

### HIPAA Compliance
- Comprehensive audit logging of all PHI access
- Request tracing with unique IDs
- Role-based access control (RBAC)
- Secure password storage
- IP address logging

### Rate Limiting
- Token bucket algorithm
- 100 requests per minute per IP (configurable)
- Prevents brute force attacks

## Configuration

Configuration is managed through environment variables and TOML files:

1. **Environment Variables** (highest priority)
   - Prefix: `APP__`
   - Example: `APP__SERVER__PORT=8080`

2. **Config Files** (default values)
   - `config/default.toml` - Default configuration
   - `config/production.toml` - Production overrides (optional)

See `.env.example` for all available configuration options.

## Docker Deployment

### Build Image

```powershell
docker build -t emr-api:latest .
```

### Run Container

```powershell
docker run -d `
  --name emr-api `
  -p 8080:8080 `
  -e APP__DATABASE__URL="postgresql://user:pass@host:5432/emr_db" `
  -e APP__JWT__SECRET="your-secret-key" `
  emr-api:latest
```

### Docker Compose

```powershell
docker-compose up -d
```

See `docker-compose.yml` for the complete setup including PostgreSQL.

## Project Structure

```
BackEnd/
├── src/
│   ├── config/          # Configuration management
│   ├── db/              # Database connection pooling
│   ├── handlers/        # HTTP request handlers
│   ├── middleware/      # Axum middleware (auth, audit, rate limit)
│   ├── models/          # Data models and DTOs
│   ├── repositories/    # Database access layer
│   ├── routes/          # Route definitions
│   ├── services/        # Business logic layer
│   ├── utils/           # Utilities (errors, validation, encryption)
│   └── main.rs          # Application entry point
├── config/              # Configuration files
├── migrations/          # SQLx database migrations
├── DDL/                 # Database DDL scripts
├── Cargo.toml           # Rust dependencies
├── .env.example         # Environment variables template
└── README.md
```

## Error Handling

The API returns consistent JSON error responses:

```json
{
  "error": "Error type",
  "message": "Detailed error message",
  "timestamp": "2024-01-15T10:30:00Z"
}
```

HTTP Status Codes:
- `200` - Success
- `201` - Created
- `204` - No Content
- `400` - Bad Request (validation errors)
- `401` - Unauthorized (authentication required)
- `403` - Forbidden (insufficient permissions)
- `404` - Not Found
- `409` - Conflict (duplicate resource)
- `429` - Too Many Requests (rate limited)
- `500` - Internal Server Error

## Testing

### Unit Tests

```powershell
# Run all tests
cargo test

# Run specific test
cargo test test_mrn_validation

# Run tests with output
cargo test -- --nocapture
```

### Integration Tests

```powershell
# Run integration tests
cargo test --test '*'
```

### Load Testing

Use tools like `wrk` or `k6` for load testing:

```powershell
# Install wrk
# Then run:
wrk -t4 -c100 -d30s http://localhost:8080/health
```

## Monitoring

### Logging

Logs are output in structured format (JSON in production). Configure log level:

```powershell
$env:RUST_LOG="emr_api=debug,tower_http=info,sqlx=warn"
```

### Health Checks

```powershell
curl http://localhost:8080/health
```

### Metrics

Consider adding Prometheus metrics for production monitoring.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Code Style

- Follow Rust idioms and conventions
- Run `cargo fmt` before committing
- Ensure `cargo clippy` passes with no warnings
- Add tests for new features
- Update documentation

## License

This project is proprietary software for healthcare use.

## Support

For issues or questions:
- Open an issue on GitHub
- Contact: dev@emr.local

## Roadmap

- [ ] OpenAPI/Swagger UI integration
- [ ] Additional clinical endpoints (encounters, prescriptions, labs)
- [ ] WebSocket support for real-time updates
- [ ] Multi-tenant support
- [ ] HL7/FHIR integration
- [ ] Advanced search with full-text indexing
- [ ] Automated backups and disaster recovery
- [ ] Prometheus metrics exporter
