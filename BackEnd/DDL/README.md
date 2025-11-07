# EMR Database DDL Scripts

## Overview
This directory contains comprehensive Data Definition Language (DDL) scripts for the Electronic Medical Records (EMR) database system. These scripts create a production-ready, HIPAA-compliant database schema designed for healthcare facilities.

## 📋 Script Execution Order

Execute the scripts in the following order:

1. **01_create_schema.sql** - Creates the database and schema versioning
2. **02_create_tables.sql** - Creates all database tables
3. **03_create_indexes.sql** - Creates performance indexes
4. **04_create_constraints.sql** - Adds foreign keys and constraints
5. **05_create_views.sql** - Creates reporting and security views
6. **06_seed_reference_data.sql** - Seeds initial data (roles, permissions, sample ICD/CPT codes)
7. **07_create_stored_procedures.sql** - Creates business logic procedures
8. **99_rollback.sql** - Rollback scripts (use only when needed)

## 🚀 Quick Start

### Prerequisites
- MySQL 8.0+ or MariaDB 10.5+
- Database administrator credentials
- Sufficient disk space (minimum 10GB recommended)

### Installation Steps

```bash
# 1. Connect to MySQL
mysql -u root -p

# 2. Execute scripts in order
source 01_create_schema.sql
source 02_create_tables.sql
source 03_create_indexes.sql
source 04_create_constraints.sql
source 05_create_views.sql
source 06_seed_reference_data.sql
source 07_create_stored_procedures.sql
```

Or execute all at once:
```bash
# From the DDL directory
for file in 01_*.sql 02_*.sql 03_*.sql 04_*.sql 05_*.sql 06_*.sql 07_*.sql; do
    mysql -u root -p emr_db < "$file"
done
```

## 📊 Database Schema

### Core Tables

#### User Management & Security
- `users` - Healthcare providers, staff, administrators
- `roles` - System roles (Doctor, Nurse, Admin, etc.)
- `permissions` - Granular access permissions
- `user_roles` - User-role mappings
- `role_permissions` - Role-permission mappings
- `audit_log` - Comprehensive activity tracking (HIPAA compliance)

#### Patient Management
- `patients` - Patient demographics and contact information
- `patient_medical_history` - Past medical conditions
- `patient_allergies` - Drug and environmental allergies
- `patient_vital_signs` - Vital signs measurements

#### Clinical Documentation
- `appointments` - Appointment scheduling
- `encounters` - Clinical visit documentation (SOAP notes)
- `diagnoses` - ICD-10 coded diagnoses
- `procedures` - CPT coded procedures
- `clinical_notes` - Additional clinical notes

#### Medication Management
- `medications` - Medication formulary
- `prescriptions` - Patient prescriptions
- `medication_administrations` - Medication administration records

#### Reference Data
- `icd_codes` - ICD-10 diagnosis codes
- `cpt_codes` - CPT procedure codes
- `drug_interactions` - Drug interaction warnings

### Database Design Principles

1. **Normalization**: 3NF (Third Normal Form)
2. **Referential Integrity**: Foreign keys with CASCADE/RESTRICT
3. **Audit Trails**: created_at, updated_at, created_by, updated_by
4. **Soft Deletes**: is_deleted flags for critical data
5. **Security**: Encrypted sensitive data (SSN, PHI)
6. **Performance**: Strategic indexing on foreign keys and search columns

## 🔐 Security Features

### Data Protection
- Encrypted sensitive columns (SSN, financial data)
- Row-level security for PHI
- Audit logging for all PHI access
- Role-based access control (RBAC)

### Default Credentials
**⚠️ IMPORTANT**: Change these immediately after installation!

- **Username**: `admin`
- **Password**: `Admin@123`
- **Role**: System Administrator

```sql
-- Change admin password after first login
UPDATE users 
SET password_hash = 'your_hashed_password_here',
    password_changed_at = NOW()
WHERE username = 'admin';
```

## 📈 Views and Reporting

The schema includes comprehensive views for reporting:

### Patient Views
- `vw_patient_summary` - Patient demographics with masked sensitive data
- `vw_patient_active_allergies` - Active patient allergies
- `vw_patient_current_medications` - Current active medications
- `vw_patient_active_diagnoses` - Active diagnoses

### Appointment & Schedule Views
- `vw_appointments_today` - Today's appointments
- `vw_provider_schedule` - Provider schedules
- `vw_appointments_upcoming` - Next 7 days appointments

### Clinical Views
- `vw_recent_encounters` - Last 30 days encounters
- `vw_patient_encounter_history` - Patient encounter history

### Reporting Views
- `vw_patient_visit_statistics` - Visit statistics by patient
- `vw_provider_productivity` - Provider productivity metrics
- `vw_diagnosis_frequency` - Top diagnoses

### Audit Views
- `vw_users_with_roles` - Active users with their roles
- `vw_audit_recent_activity` - Last 7 days activity
- `vw_phi_access_audit` - PHI access tracking

## 🔧 Stored Procedures

### Patient Management
- `sp_create_patient()` - Create new patient with validation
- `sp_get_patient_summary()` - Get comprehensive patient summary

### Medication Management
- `sp_check_drug_interactions()` - Check for drug interactions
- `sp_check_medication_allergy()` - Verify patient allergies
- `sp_create_prescription()` - Create prescription with safety checks

### Appointment Scheduling
- `sp_check_provider_availability()` - Check provider schedule
- `sp_schedule_appointment()` - Schedule appointment with conflict checking

### Reporting
- `sp_get_visit_statistics()` - Get visit statistics for date range
- `sp_get_appointment_statistics()` - Get appointment metrics

### Audit
- `sp_log_audit()` - Log audit trail entry
- `sp_get_user_activity()` - Get user activity report

## 🔄 Schema Versioning

Schema changes are tracked in the `schema_migrations` table:

```sql
SELECT * FROM schema_migrations ORDER BY executed_at DESC;
```

## 🛠️ Maintenance

### Backup
```bash
# Full backup
mysqldump -u root -p emr_db > emr_backup_$(date +%Y%m%d).sql

# Backup with compression
mysqldump -u root -p emr_db | gzip > emr_backup_$(date +%Y%m%d).sql.gz
```

### Restore
```bash
# Restore from backup
mysql -u root -p emr_db < emr_backup_20251106.sql

# Restore from compressed backup
gunzip < emr_backup_20251106.sql.gz | mysql -u root -p emr_db
```

### Database Optimization
```sql
-- Analyze tables for query optimization
ANALYZE TABLE patients, encounters, prescriptions, appointments;

-- Optimize tables
OPTIMIZE TABLE patients, encounters, prescriptions, appointments;

-- Check table integrity
CHECK TABLE patients, encounters, prescriptions, appointments;
```

## 📝 Data Seeding

The `06_seed_reference_data.sql` script includes:

### Roles (10 default roles)
- System Administrator
- Physician
- Nurse Practitioner
- Registered Nurse
- Medical Assistant
- Front Desk
- Billing Specialist
- Pharmacist
- Lab Technician
- Read-Only Auditor

### Permissions (25+ granular permissions)
- Patient CRUD operations
- Encounter management
- Prescription management
- Appointment management
- User management
- Reporting access

### Reference Data
- **30+ ICD-10 codes** (common diagnoses)
- **25+ CPT codes** (common procedures)
- **20+ medications** (common drugs)
- **Sample drug interactions**

## ⚠️ Rollback Procedures

The `99_rollback.sql` script provides rollback functionality for each migration. 

**⚠️ WARNING**: Rollbacks will delete data! Always backup first!

```sql
-- Example: Rollback stored procedures
-- Edit 99_rollback.sql and uncomment the relevant section
source 99_rollback.sql
```

## 🏥 HIPAA Compliance Features

1. **Audit Logging**: All PHI access is logged with user, timestamp, IP address
2. **Access Control**: Role-based permissions for granular access
3. **Data Encryption**: Sensitive fields encrypted at rest
4. **Soft Deletes**: Preserves data for audit trails
5. **Session Management**: Track user sessions and failed login attempts
6. **Data Masking**: Views mask sensitive data for reporting

## 📚 Additional Resources

- ICD-10 codes: https://www.cms.gov/medicare/coding-billing/icd-10-codes
- CPT codes: https://www.ama-assn.org/practice-management/cpt
- HIPAA compliance: https://www.hhs.gov/hipaa
- HL7 FHIR standards: https://www.hl7.org/fhir/

## 🐛 Troubleshooting

### Common Issues

**Issue**: Foreign key constraint errors during creation
```sql
-- Solution: Check execution order, ensure parent tables exist first
SHOW ENGINE INNODB STATUS;
```

**Issue**: Index creation fails
```sql
-- Solution: Check for duplicate indexes
SHOW INDEX FROM table_name;
```

**Issue**: Stored procedure errors
```sql
-- Solution: Check delimiter and syntax
SHOW PROCEDURE STATUS WHERE Db = 'emr_db';
```

### Performance Tuning

```sql
-- Check slow queries
SHOW VARIABLES LIKE 'slow_query_log%';
SET GLOBAL slow_query_log = 'ON';

-- Monitor query performance
SHOW PROCESSLIST;

-- Check index usage
EXPLAIN SELECT * FROM patients WHERE last_name = 'Smith';
```

## 📞 Support

For issues or questions:
1. Review error logs: `/var/log/mysql/error.log`
2. Check schema migrations: `SELECT * FROM schema_migrations;`
3. Validate data integrity: Run CHECK TABLE commands
4. Review audit logs for security incidents

## 📄 License

Copyright © 2025 EMR System. All rights reserved.

---

**Last Updated**: November 6, 2025  
**Schema Version**: 1.0.0  
**Database Engine**: MySQL 8.0+ / MariaDB 10.5+
