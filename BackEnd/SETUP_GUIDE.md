# EMR Backend Setup Guide

## Prerequisites Installation

### 1. Install Rust

#### Windows (PowerShell)
```powershell
# Download and run rustup installer
Invoke-WebRequest -Uri https://win.rustup.rs/x86_64 -OutFile rustup-init.exe
.\rustup-init.exe

# Follow the prompts (press 1 for default installation)
# Restart your terminal after installation

# Verify installation
rustc --version
cargo --version
```

#### Linux/macOS
```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source $HOME/.cargo/env
rustc --version
cargo --version
```

### 2. Install PostgreSQL 18

#### Windows
1. Download from: https://www.postgresql.org/download/windows/
2. Run the installer
3. During installation:
   - Set password for postgres user
   - Port: 5432 (default)
   - Locale: English, United States
4. Add PostgreSQL bin directory to PATH

#### Linux (Ubuntu/Debian)
```bash
sudo apt install postgresql-18 postgresql-contrib-18
sudo systemctl start postgresql
sudo systemctl enable postgresql
```

#### macOS (Homebrew)
```bash
brew install postgresql@18
brew services start postgresql@18
```

### 3. Install Docker (Optional)

#### Windows
Download and install Docker Desktop: https://www.docker.com/products/docker-desktop

#### Linux
```bash
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
```

#### macOS
Download and install Docker Desktop: https://www.docker.com/products/docker-desktop

## Database Setup

### Step 1: Connect to PostgreSQL

```powershell
# Windows PowerShell
psql -U postgres

# Or specify host
psql -h localhost -U postgres
```

### Step 2: Run DDL Scripts

```sql
-- Navigate to the DDL directory first
\cd C:/Projects/emr/BackEnd/DDL/Postgres

-- Run scripts in order
\i 01_create_schema.sql
\i 02_create_tables.sql
\i 03_create_indexes.sql
\i 04_create_constraints.sql
\i 05_create_views.sql
\i 06_seed_reference_data.sql
\i 07_create_stored_procedures.sql

-- Verify setup
\dn  -- List schemas
\dt emr.*  -- List tables in emr schema
SELECT * FROM emr.users;  -- Check default admin user
```

### Step 3: Create Database User (Production)

```sql
-- Create application user with limited privileges
CREATE USER emr_app WITH PASSWORD 'secure_password_here';

-- Grant necessary permissions
GRANT CONNECT ON DATABASE emr_db TO emr_app;
GRANT USAGE ON SCHEMA emr TO emr_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA emr TO emr_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA emr TO emr_app;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA emr TO emr_app;

-- For future tables
ALTER DEFAULT PRIVILEGES IN SCHEMA emr 
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO emr_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA emr 
    GRANT USAGE, SELECT ON SEQUENCES TO emr_app;
```

## Backend Setup

### Step 1: Configure Environment

```powershell
# Navigate to backend directory
cd C:\Projects\emr\BackEnd

# Copy environment template
copy .env.example .env

# Edit .env file with your settings
notepad .env
```

**Update .env with your values**:
```env
# Database URL format: postgresql://username:password@host:port/database
APP__DATABASE__URL=postgresql://emr_app:your_secure_password@localhost:5432/emr_db

# Generate a secure JWT secret (use a strong random string)
APP__JWT__SECRET=your-super-secret-jwt-key-at-least-32-characters-long

# Server configuration
APP__SERVER__HOST=0.0.0.0
APP__SERVER__PORT=8080
```

### Step 2: Build the Application

```powershell
# Check for compilation errors
cargo check

# Build in debug mode (faster compilation)
cargo build

# Build optimized release version
cargo build --release
```

### Step 3: Run Migrations (if using SQLx migrations)

```powershell
# Set database URL for SQLx CLI
$env:DATABASE_URL="postgresql://emr_app:password@localhost:5432/emr_db"

# Install SQLx CLI (one time)
cargo install sqlx-cli --no-default-features --features postgres

# Run migrations
sqlx migrate run
```

### Step 4: Run the Application

```powershell
# Development mode (with logging)
$env:RUST_LOG="emr_api=debug,tower_http=debug,sqlx=warn"
cargo run

# Production mode (optimized)
cargo run --release

# Or run the compiled binary directly
.\target\release\emr-api.exe
```

## Verification

### Test Health Endpoint

```powershell
# Using PowerShell
Invoke-WebRequest -Uri http://localhost:8080/health

# Or using curl (if installed)
curl http://localhost:8080/health
```

Expected response: `OK`

### Test Login

```powershell
# Login with default admin user
$body = @{
    username = "admin"
    password = "Admin@123"
} | ConvertTo-Json

$response = Invoke-RestMethod -Uri http://localhost:8080/api/auth/login `
    -Method POST `
    -ContentType "application/json" `
    -Body $body

# View response
$response

# Extract access token
$accessToken = $response.access_token
Write-Host "Access Token: $accessToken"
```

### Test Protected Endpoint

```powershell
# List patients (requires authentication)
$headers = @{
    Authorization = "Bearer $accessToken"
}

$patients = Invoke-RestMethod -Uri http://localhost:8080/api/patients `
    -Method GET `
    -Headers $headers

$patients
```

## Docker Setup (Alternative)

### Using Docker Compose

```powershell
# Navigate to backend directory
cd C:\Projects\emr\BackEnd

# Create .env file for docker-compose
$dockerEnv = @"
DB_PASSWORD=your_secure_db_password
JWT_SECRET=your-super-secret-jwt-key-at-least-32-characters-long
PGADMIN_EMAIL=admin@emr.local
PGADMIN_PASSWORD=admin
"@
$dockerEnv | Out-File -FilePath .env -Encoding UTF8

# Start all services
docker-compose up -d

# View logs
docker-compose logs -f api

# Stop services
docker-compose down

# Stop and remove volumes (clean slate)
docker-compose down -v
```

### Access Services

- **API**: http://localhost:8080
- **PostgreSQL**: localhost:5432
- **pgAdmin** (if enabled): http://localhost:5050

## Development Workflow

### Auto-Reload on Changes

```powershell
# Install cargo-watch (one time)
cargo install cargo-watch

# Run with auto-reload
cargo watch -x run
```

### Running Tests

```powershell
# Run all tests
cargo test

# Run specific test
cargo test test_mrn_validation

# Run with output
cargo test -- --nocapture

# Run in parallel (default)
cargo test

# Run sequentially
cargo test -- --test-threads=1
```

### Code Quality

```powershell
# Format code
cargo fmt

# Check formatting without making changes
cargo fmt -- --check

# Run linter
cargo clippy

# Run clippy with strict warnings
cargo clippy -- -D warnings
```

### Database Migrations

```powershell
# Create new migration
sqlx migrate add <migration_name>

# Run pending migrations
sqlx migrate run

# Revert last migration
sqlx migrate revert

# Check migration status
sqlx migrate info
```

## Troubleshooting

### Rust not found after installation
- Restart terminal/PowerShell
- Verify PATH includes `C:\Users\<YourUsername>\.cargo\bin`
- Run: `$env:Path` to check

### PostgreSQL connection refused
- Verify PostgreSQL is running: `Get-Service postgresql*`
- Check port 5432 is not in use: `netstat -an | Select-String "5432"`
- Verify pg_hba.conf allows connections
- Check firewall settings

### Compilation errors
```powershell
# Clean and rebuild
cargo clean
cargo build

# Update dependencies
cargo update

# Check for outdated dependencies
cargo install cargo-outdated
cargo outdated
```

### SQLx compile-time verification fails
```powershell
# Set database URL
$env:DATABASE_URL="postgresql://user:pass@localhost:5432/emr_db"

# Verify database schema matches queries
sqlx migrate run

# Generate query metadata offline
cargo sqlx prepare
```

### Port already in use
```powershell
# Find process using port 8080
Get-NetTCPConnection -LocalPort 8080 | Select-Object OwningProcess, State
Get-Process -Id <ProcessId>

# Kill process
Stop-Process -Id <ProcessId> -Force

# Or change port in .env
APP__SERVER__PORT=8081
```

## Performance Tuning

### PostgreSQL Configuration

Edit `postgresql.conf`:
```ini
# Connection Settings
max_connections = 100
shared_buffers = 256MB
effective_cache_size = 1GB
maintenance_work_mem = 64MB
checkpoint_completion_target = 0.9
wal_buffers = 16MB
default_statistics_target = 100
random_page_cost = 1.1
effective_io_concurrency = 200
work_mem = 4MB
min_wal_size = 1GB
max_wal_size = 4GB
```

### Application Tuning

Adjust in `.env`:
```env
# Increase connection pool for high load
APP__DATABASE__MAX_CONNECTIONS=100
APP__DATABASE__MIN_CONNECTIONS=10

# Adjust timeout
APP__DATABASE__ACQUIRE_TIMEOUT=60
```

## Security Hardening (Production)

### 1. Generate Strong JWT Secret
```powershell
# Generate 64-character random string
$bytes = New-Object byte[] 32
[System.Security.Cryptography.RNG]::Create().GetBytes($bytes)
$secret = [System.Convert]::ToBase64String($bytes)
Write-Host "JWT Secret: $secret"
```

### 2. Configure PostgreSQL for TLS
```ini
# In postgresql.conf
ssl = on
ssl_cert_file = '/path/to/server.crt'
ssl_key_file = '/path/to/server.key'
ssl_ca_file = '/path/to/root.crt'
```

### 3. Set up HTTPS with Reverse Proxy

Use nginx or traefik to terminate TLS:

**nginx example**:
```nginx
server {
    listen 443 ssl http2;
    server_name api.emr.local;

    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;

    location / {
        proxy_pass http://localhost:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

### 4. Configure CORS Properly

In `main.rs`, replace `Any` with specific origins:
```rust
.layer(
    CorsLayer::new()
        .allow_origin("https://app.emr.local".parse::<HeaderValue>().unwrap())
        .allow_methods([Method::GET, Method::POST, Method::PUT, Method::DELETE])
        .allow_headers([AUTHORIZATION, CONTENT_TYPE])
)
```

## Support

For issues:
1. Check logs: `$env:RUST_LOG="debug"` and restart
2. Review TROUBLESHOOTING section above
3. Consult documentation: README.md, ARCHITECTURE.md
4. Check PostgreSQL logs: `C:\Program Files\PostgreSQL\18\data\log\`

## Next Steps

1. ✅ Database setup complete
2. ✅ Backend running successfully
3. 🔄 Integrate with frontend
4. 🔄 Add additional clinical endpoints
5. 🔄 Set up monitoring and logging
6. 🔄 Deploy to staging environment
7. 🔄 Production deployment

---

**Congratulations!** Your EMR backend is ready for development. 🎉
