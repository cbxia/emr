---
mode: agent
description: Guidelines for creating database DDL scripts for the EMR system
applyTo: 'BackEnd/DDL/**'
---

# EMR Database Scripts Development

## Reference
> 📋 **See**: [project.objective.prompt.md](./project.objective.prompt.md) for overall project context and objectives.

## Purpose
Create comprehensive, production-ready DDL (Data Definition Language) scripts for the EMR database schema that support all functional requirements while ensuring data integrity, security, and performance.

## Target DBMS
The target DBMS is PostgreSQL 18+

## Database Design Principles
1. **Normalization**: Follow 3NF (Third Normal Form) to minimize redundancy
2. **Referential Integrity**: Use foreign keys with appropriate CASCADE/RESTRICT rules
3. **Data Types**: Choose appropriate data types for medical data (dates, decimals, text fields)
4. **Indexing Strategy**: Index foreign keys, frequently queried columns, and composite keys
5. **Audit Trails**: Include created_at, updated_at, created_by, updated_by columns
6. **Soft Deletes**: Use is_deleted flags instead of hard deletes for critical data
7. **Security**: Separate sensitive data (PHI) with additional access controls

## Core Tables Required

### Patient Management
- `patients`: Demographics, contact info, emergency contacts
- `patient_medical_history`: Past conditions, surgeries, family history
- `patient_allergies`: Drug and environmental allergies
- `patient_vital_signs`: Blood pressure, temperature, weight, height tracking

### Clinical Documentation
- `appointments`: Scheduling with providers
- `encounters`: Clinical visits and documentation
- `diagnoses`: ICD-10 codes linked to encounters
- `procedures`: CPT codes and procedure documentation
- `clinical_notes`: SOAP notes, progress notes

### Medication Management
- `medications`: Drug formulary/catalog
- `prescriptions`: Patient prescriptions with sig, quantity, refills
- `medication_administrations`: Actual medication given (inpatient)

### User & Security
- `users`: Healthcare providers, staff, administrators
- `roles`: Role definitions
- `user_roles`: Many-to-many relationship
- `permissions`: Granular access control
- `audit_log`: Comprehensive activity tracking

### Reference Data
- `icd_codes`: Diagnosis codes
- `cpt_codes`: Procedure codes
- `drug_interactions`: Medication interaction warnings

## Naming Conventions
- Tables: lowercase, plural, snake_case (e.g., `patient_allergies`)
- Columns: lowercase, snake_case (e.g., `first_name`, `date_of_birth`)
- Primary keys: `id` (BIGINT AUTO_INCREMENT)
- Foreign keys: `{table_name}_id` (e.g., `patient_id`)
- Indexes: `idx_{table}_{column(s)}` (e.g., `idx_patients_last_name`)
- Unique constraints: `uk_{table}_{column(s)}` (e.g., `uk_patients_mrn`)

## Data Types Best Practices
- **Dates**: Use `DATE` for dates, `DATETIME` for timestamps
- **Currency/Decimals**: Use `DECIMAL(10,2)` for monetary values
- **Patient Identifiers**: Consider UUID or secure random generation
- **Text Fields**: `VARCHAR` for limited text, `TEXT` for clinical notes
- **Status Fields**: Use `ENUM` or `VARCHAR` with CHECK constraints

## Security Requirements
- Encrypt sensitive columns (SSN, financial data)
- Implement row-level security for PHI
- Create views that mask sensitive data for reporting
- Use stored procedures for sensitive operations

## Script Organization
1. `01_create_schema.sql`: Database and schema creation
2. `02_create_tables.sql`: All table definitions
3. `03_create_indexes.sql`: Performance indexes
4. `04_create_constraints.sql`: Foreign keys and constraints
5. `05_create_views.sql`: Reporting and security views
6. `06_seed_reference_data.sql`: ICD codes, roles, permissions
7. `07_create_stored_procedures.sql`: Business logic procedures
8. `99_rollback.sql`: Rollback scripts for each migration

## Code Generation Guidelines
- Include comprehensive comments explaining table purposes
- Add CHECK constraints for data validation
- Create appropriate indexes for foreign keys and search fields
- Include sample data comments showing expected values
- Ensure scripts are idempotent (can run multiple times safely)
- Add version control/migration tracking