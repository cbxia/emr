# EMR Database - PostgreSQL DDL Scripts

## Overview

This directory contains comprehensive PostgreSQL 18+ DDL scripts for the Electronic Medical Records (EMR) system. The scripts create a production-ready, HIPAA-compliant database with advanced PostgreSQL features.

## Prerequisites

- **PostgreSQL 18+** (required for advanced features)
- **Superuser privileges** (for creating database and extensions)
- **psql** command-line tool or PostgreSQL-compatible client
- **Minimum 100GB disk space** (for production use)
- **UTF-8 encoding** support

## Script Execution Order

Execute scripts in the following order:

1. **01_create_schema.sql** - Database, schema, extensions, custom types, triggers
2. **02_create_tables.sql** - All core tables (20+ tables)
3. **03_create_indexes.sql** - Performance indexes (100+ indexes)
4. **04_create_constraints.sql** - Foreign keys, RLS, validation constraints
5. **05_create_views.sql** - Reporting views and materialized views
6. **06_seed_reference_data.sql** - Initial reference data and lookup tables
7. **07_create_stored_procedures.sql** - Business logic functions (PL/pgSQL)

## Quick Start

### Option 1: Execute All Scripts at Once

```bash
# From the Postgres directory
psql -U postgres -f 01_create_schema.sql
psql -U postgres -d emr_db -f 02_create_tables.sql
psql -U postgres -d emr_db -f 03_create_indexes.sql
psql -U postgres -d emr_db -f 04_create_constraints.sql
psql -U postgres -d emr_db -f 05_create_views.sql
psql -U postgres -d emr_db -f 06_seed_reference_data.sql
psql -U postgres -d emr_db -f 07_create_stored_procedures.sql
```

### Option 2: Interactive Execution

```bash
# Start psql
psql -U postgres

# Execute each script
\i 01_create_schema.sql
\i 02_create_tables.sql
\i 03_create_indexes.sql
\i 04_create_constraints.sql
\i 05_create_views.sql
\i 06_seed_reference_data.sql
\i 07_create_stored_procedures.sql
```

### Option 3: One-Line Execution (Linux/Mac)

```bash
for script in 01_create_schema.sql 02_create_tables.sql 03_create_indexes.sql 04_create_constraints.sql 05_create_views.sql 06_seed_reference_data.sql 07_create_stored_procedures.sql; do
    psql -U postgres -d emr_db -f "$script"
done
```

## Database Structure

### Database Configuration
- **Database Name:** `emr_db`
- **Schema:** `emr`
- **Encoding:** UTF-8
- **Locale:** en_US.UTF-8
- **Connection Limit:** 100

### PostgreSQL Extensions
- **uuid-ossp** - UUID generation
- **pgcrypto** - Encryption functions
- **pg_trgm** - Fuzzy text search
- **btree_gist** - Exclusion constraints

### Custom ENUM Types
- `gender_type` - Male, Female, Other, Unknown
- `blood_type` - A+, A-, B+, B-, AB+, AB-, O+, O-
- `allergen_type` - Medication, Food, Environmental, Other
- `severity_type` - Mild, Moderate, Severe
- `diagnosis_type` - Primary, Secondary, Admitting, Discharge
- `diagnosis_status_type` - Active, Inactive, Resolved, Ruled Out
- `appointment_status_type` - Scheduled, Confirmed, Checked-in, Completed, Cancelled, No-show
- `encounter_type` - Office Visit, Emergency, Inpatient, Telemedicine, Follow-up
- `encounter_status_type` - Draft, In-progress, Completed, Signed, Amended
- `note_type` - Progress Note, SOAP Note, Discharge Summary, Consultation Note
- `prescription_status_type` - Active, Completed, Cancelled, On-hold
- `route_type` - Oral, IV, IM, Subcutaneous, Topical, Inhalation, Other
- `frequency_type` - Once daily, Twice daily, Three times daily, Four times daily, etc.

## Core Tables

### User Management
- **users** - System users (physicians, nurses, staff)
- **roles** - User roles (RBAC)
- **permissions** - Granular permissions
- **user_roles** - User-role assignments
- **role_permissions** - Role-permission mappings

### Patient Management
- **patients** - Patient demographics and contact info
- **patient_allergies** - Allergy records
- **patient_medical_history** - Past medical history
- **patient_vital_signs** - Vital signs measurements

### Appointments & Encounters
- **appointments** - Scheduled appointments
- **encounters** - Clinical encounters/visits

### Clinical Documentation
- **diagnoses** - Diagnosis records
- **procedures** - Procedures performed
- **clinical_notes** - Clinical documentation
- **prescriptions** - Medication prescriptions
- **medication_administrations** - Medication administration records

### Reference Data
- **icd_codes** - ICD-10 diagnosis codes
- **cpt_codes** - CPT procedure codes
- **medications** - Medication formulary
- **drug_interactions** - Drug-drug interactions

### Audit & Compliance
- **audit_log** - Complete audit trail (HIPAA-compliant)
- **schema_migrations** - Database version tracking

## Key Features

### 1. HIPAA Compliance
- **Audit Logging:** All data access tracked in `audit_log`
- **Row-Level Security (RLS):** Enforced on all PHI tables
- **Encryption:** Sensitive fields stored as BYTEA (encrypted)
- **Soft Deletes:** Data retention for legal compliance
- **Access Control:** Function-based RLS policies

### 2. Performance Optimization
- **B-tree Indexes:** Standard lookups (100+ indexes)
- **GIN Indexes:** Full-text search on clinical notes, medications
- **BRIN Indexes:** Time-series data (appointments, encounters, audit logs)
- **Trigram Indexes:** Fuzzy search on names, allergens
- **Partial Indexes:** Filtered queries (active records only)

### 3. Data Integrity
- **Foreign Keys:** Complete referential integrity
- **Check Constraints:** Format validation (MRN, NPI, email, ICD codes)
- **Exclusion Constraints:** Prevent appointment overlaps
- **NOT NULL Constraints:** Required fields enforced
- **Unique Constraints:** Prevent duplicates

### 4. Automation
- **Triggers:** Automatic `updated_at` timestamp updates
- **Functions:** Business logic encapsulation
- **Views:** Simplified data access and security
- **Materialized Views:** Pre-computed dashboard statistics

## PostgreSQL-Specific Features

### Row-Level Security (RLS)
Enabled on all PHI-containing tables:
```sql
ALTER TABLE emr.patients ENABLE ROW LEVEL SECURITY;
CREATE POLICY patient_access_policy ON emr.patients
  FOR ALL USING (emr.user_has_patient_access(current_setting('app.current_user_id')::BIGINT, id));
```

### Full-Text Search (GIN Indexes)
```sql
CREATE INDEX idx_clinical_notes_note_text_gin 
  ON emr.clinical_notes USING gin(to_tsvector('english', note_text));
```

### Time-Series Optimization (BRIN Indexes)
```sql
CREATE INDEX idx_audit_log_created_brin 
  ON emr.audit_log USING brin(created_at);
```

### Fuzzy Search (Trigram Indexes)
```sql
CREATE INDEX idx_patients_name_trgm 
  ON emr.patients USING gin(first_name gin_trgm_ops, last_name gin_trgm_ops);
```

### Exclusion Constraints
```sql
ALTER TABLE emr.appointments 
  ADD CONSTRAINT prevent_appointment_overlap 
  EXCLUDE USING gist (
    provider_id WITH =,
    appointment_date WITH =,
    tstzrange(
      timezone('UTC', appointment_date + appointment_time),
      timezone('UTC', appointment_date + appointment_time + (duration_minutes || ' minutes')::INTERVAL)
    ) WITH &&
  ) WHERE (status NOT IN ('Cancelled', 'No-show'));
```

## Stored Procedures (PL/pgSQL)

### Patient Management
- `sp_create_patient()` - Create patient with validation
- `sp_soft_delete_patient()` - HIPAA-compliant soft delete
- `sp_get_patient_clinical_summary()` - Comprehensive patient summary

### Medication Safety
- `sp_check_drug_interactions()` - Drug-drug interaction checking
- `sp_check_medication_allergy()` - Allergy verification
- `sp_create_prescription()` - Prescription with safety checks

### Appointment Management
- `sp_check_provider_availability()` - Check scheduling conflicts
- `sp_schedule_appointment()` - Schedule with validation

### Reporting
- `sp_get_provider_appointment_stats()` - Provider productivity
- `sp_get_diagnosis_trends()` - Diagnosis trend analysis

### Utilities
- `fn_calculate_age_at_date()` - Age calculation
- `refresh_materialized_views()` - Refresh dashboard stats

## Views

### Patient Views
- `vw_patient_summary` - Masked patient summary
- `vw_patient_active_allergies` - Active allergies
- `vw_patient_current_medications` - Current prescriptions
- `vw_patient_active_diagnoses` - Active diagnoses

### Appointment Views
- `vw_appointments_today` - Today's schedule
- `vw_appointments_upcoming` - Next 7 days
- `vw_provider_schedule` - Provider calendars

### Clinical Views
- `vw_recent_encounters` - Last 30 days
- `vw_unsigned_encounters` - Pending signatures

### Reporting Views
- `vw_provider_productivity` - Provider metrics
- `vw_diagnosis_frequency` - Common diagnoses
- `vw_patient_visit_statistics` - Utilization stats

### Security Views
- `vw_phi_access_audit` - PHI access tracking
- `vw_failed_login_attempts` - Security monitoring

## Default Credentials

⚠️ **IMPORTANT:** Change these credentials immediately after first login!

- **Username:** `admin`
- **Password:** `Admin@123`
- **Role:** System Administrator

Password is bcrypt-hashed. User is flagged with `must_change_password = TRUE`.

## Connection Strings

### psql
```bash
psql -h localhost -p 5432 -U postgres -d emr_db
```

### Node.js (pg)
```javascript
const { Pool } = require('pg');
const pool = new Pool({
  host: 'localhost',
  port: 5432,
  database: 'emr_db',
  user: 'emr_app_user',
  password: 'your_password',
  searchPath: ['emr', 'public']
});
```

### Python (psycopg2)
```python
import psycopg2
conn = psycopg2.connect(
    host="localhost",
    port=5432,
    database="emr_db",
    user="emr_app_user",
    password="your_password",
    options="-c search_path=emr,public"
)
```

### .NET (Npgsql)
```csharp
var connString = "Host=localhost;Port=5432;Database=emr_db;Username=emr_app_user;Password=your_password;SearchPath=emr,public";
using var conn = new NpgsqlConnection(connString);
```

## Backup & Restore

### Full Database Backup
```bash
pg_dump -U postgres -d emr_db -F c -f emr_db_backup_$(date +%Y%m%d).dump
```

### Schema-Only Backup
```bash
pg_dump -U postgres -d emr_db -s -f emr_db_schema_$(date +%Y%m%d).sql
```

### Data-Only Backup
```bash
pg_dump -U postgres -d emr_db -a -f emr_db_data_$(date +%Y%m%d).sql
```

### Restore from Backup
```bash
pg_restore -U postgres -d emr_db -c emr_db_backup_20251106.dump
```

### Continuous Archiving (WAL)
```bash
# In postgresql.conf
wal_level = replica
archive_mode = on
archive_command = 'cp %p /path/to/archive/%f'
```

## Maintenance

### Refresh Materialized Views
```sql
SELECT emr.refresh_materialized_views();
```

### Update Table Statistics
```sql
ANALYZE emr.patients;
ANALYZE emr.encounters;
ANALYZE emr.prescriptions;
-- Or analyze all tables in schema
ANALYZE emr.*;
```

### Vacuum Tables
```sql
VACUUM ANALYZE emr.patients;
VACUUM ANALYZE emr.audit_log;
```

### Reindex Tables
```sql
REINDEX TABLE emr.patients;
REINDEX SCHEMA emr;
```

### Check Table Sizes
```sql
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
FROM pg_tables
WHERE schemaname = 'emr'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;
```

## Rollback / Cleanup

⚠️ **DANGER:** This will permanently delete ALL data!

To completely remove the EMR database:

```bash
psql -U postgres -f 99_rollback.sql
```

This script will:
1. Drop all functions and procedures
2. Drop all views and materialized views
3. Disable row-level security
4. Drop all constraints and indexes
5. Drop all tables
6. Drop custom types
7. Drop extensions
8. Drop schema
9. Drop database

## Troubleshooting

### Permission Denied Errors
```sql
-- Grant schema usage
GRANT USAGE ON SCHEMA emr TO emr_app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA emr TO emr_app_user;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA emr TO emr_app_user;
```

### Extension Errors
```bash
# Install PostgreSQL contrib package
# Ubuntu/Debian
sudo apt-get install postgresql-contrib-18

# RHEL/CentOS
sudo yum install postgresql18-contrib

# Then create extensions as superuser
psql -U postgres -d emr_db -c "CREATE EXTENSION IF NOT EXISTS uuid-ossp;"
```

### Constraint Violations
```sql
-- Check for orphaned records
SELECT p.id, p.mrn FROM emr.patients p
LEFT JOIN emr.users u ON p.primary_care_physician_id = u.id
WHERE p.primary_care_physician_id IS NOT NULL AND u.id IS NULL;
```

### Performance Issues
```sql
-- Find missing indexes
SELECT schemaname, tablename, attname, n_distinct, correlation
FROM pg_stats
WHERE schemaname = 'emr' AND n_distinct > 100 AND correlation < 0.1;

-- Check slow queries
SELECT query, calls, total_time, mean_time
FROM pg_stat_statements
WHERE query LIKE '%emr.%'
ORDER BY mean_time DESC
LIMIT 20;
```

## Production Deployment Checklist

- [ ] Change default admin password
- [ ] Create application-specific database user
- [ ] Configure SSL/TLS connections
- [ ] Set up automated backups (daily)
- [ ] Configure WAL archiving
- [ ] Enable connection pooling (PgBouncer)
- [ ] Set up replication (primary-replica)
- [ ] Configure monitoring (pg_stat_statements)
- [ ] Tune PostgreSQL parameters (shared_buffers, work_mem)
- [ ] Set up log rotation
- [ ] Configure firewall rules
- [ ] Enable audit logging to external system
- [ ] Test backup restoration procedure
- [ ] Document disaster recovery plan
- [ ] Configure automatic vacuum
- [ ] Set up alerting (disk space, connections, errors)

## Performance Tuning Recommendations

### postgresql.conf
```ini
# Memory
shared_buffers = 4GB
effective_cache_size = 12GB
maintenance_work_mem = 1GB
work_mem = 64MB

# Checkpoints
checkpoint_completion_target = 0.9
wal_buffers = 16MB
max_wal_size = 4GB
min_wal_size = 1GB

# Query Planner
random_page_cost = 1.1  # For SSD
effective_io_concurrency = 200

# Connection Pooling
max_connections = 200
```

## Security Recommendations

1. **Use SSL/TLS:** Always encrypt connections in production
2. **Principle of Least Privilege:** Grant minimal required permissions
3. **Regular Audits:** Review `audit_log` table regularly
4. **Password Policy:** Enforce strong passwords (implemented in app layer)
5. **IP Whitelisting:** Restrict database access by IP
6. **Encryption at Rest:** Use PostgreSQL TDE or filesystem encryption
7. **Regular Updates:** Keep PostgreSQL patched and updated

## Support & Documentation

- **PostgreSQL Documentation:** https://www.postgresql.org/docs/18/
- **HIPAA Guidelines:** https://www.hhs.gov/hipaa/
- **ICD-10 Codes:** https://www.who.int/classifications/icd/
- **CPT Codes:** https://www.ama-assn.org/practice-management/cpt

## License

This database schema is part of the EMR system project. Internal use only.

---

**Version:** 1.0.0  
**Last Updated:** 2025-11-06  
**PostgreSQL Version:** 18+  
**Maintained By:** EMR Development Team
