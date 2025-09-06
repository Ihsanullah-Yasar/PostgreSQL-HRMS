# HRMS Database Design and Implementation

This document is a complete, professional-grade technical design and operational guide for the HRMS (Human Resource Management System) database. It was prepared by synthesizing the project's SQL files and represents recommended deployment, maintenance, and extension practices for a production-ready system.

## Contents

- Overview and Goals
- Key Design Decisions
- Schema Summary (tables, columns, keys, indexes)
- Entity relationships and ER overview
- Deployment / Run order
- Security, privacy and compliance
- Performance & scaling recommendations
- Data migration & seed strategy
- Operational runbook (backups, maintenance, monitoring)
- Files and mapping (source SQL files)
- Next steps and recommendations

---

## Overview and Goals

Purpose: provide a robust, extensible, auditable, and privacy-aware PostgreSQL schema for HRMS covering employees, departments, designations, attendance, payroll, leaves, documents, addresses, and managers.

Primary goals:

- Correct relational modeling, strong data integrity constraints, sensible defaults, and readable JSONB support for multilingual labels.
- Auditable created/updated timestamps and soft-delete support where appropriate.
- Indexes for common query paths and constraints to prevent invalid state.
- Modular SQL files that can be executed in order for easy deployments and migrations.

Audience: developers, DBAs, and devops engineers responsible for deploying or extending the HRMS database.

Assumptions and notes:

- The repository contains multiple SQL files that define tables, constraints, indexes, and seed data. Some seed files are small placeholders and may not match the final schema exactly — they should be adapted before production use.
- The provided `sql/create_hrms_database.sql` script creates the database and a role `hrms_user` with a placeholder password. Change the password and use secrets management for production.

---

## Key Design Decisions

1. Use of BIGSERIAL primary keys for all main entities to allow large scale growth.
2. JSONB columns for user-facing labels (for `name`, `title`) to support multilingual/localized values without extra lookup tables.
3. Logical soft-delete (`deleted_at`) on tables where historical records might need to be retained (employees, departments, designations, documents).
4. Strong foreign key relationships with appropriate ON DELETE rules (CASCADE for child records where appropriate, RESTRICT for critical references).
5. Indexed search paths for common queries (by employee, date ranges, status) and partial unique indexes for active/primary constraints.
6. CHECK constraints to ensure temporal correctness (e.g., end_date >= start_date) and enumerated columns enforced via CHECK.

---

## Schema Summary

Below is a compact but accurate description of each table, core columns, constraints, and notable indexes. For full column listings refer to the SQL files in `sql/`.

### departments

Purpose: organizational departments with hierarchy support.
Key columns:

- `id` BIGSERIAL PRIMARY KEY
- `parent_id` BIGINT NULL -> FK to departments(id) ON DELETE SET NULL
- `code` VARCHAR(20) UNIQUE NOT NULL
- `name` JSONB NOT NULL (localized)
- `timezone`, `is_active`, `budget`, `location`, audit fields
  Constraints & indexes:
- `fk_departments_parent` foreign key
- Indexes on `parent_id`, `code`, `is_active`
- `COMMENT`: 'Organizational departments with hierarchy support'

Design note: `parent_id` forms a simple adjacency list. For deep hierarchies consider implementing a closure table or materialized path column if you plan to query ancestors/descendants frequently.

---

### designations

Purpose: job titles/positions within departments.
Key columns:

- `id`, `department_id` -> FK departments(id) ON DELETE CASCADE
- `code` VARCHAR(20) UNIQUE
- `title` JSONB (localized)
- `level_rank`, `min_salary`, `max_salary`, `required_skills` JSONB
  Constraints & indexes:
- `chk_salary_range` ensures max >= min
- Indexes on `department_id`, `code`, `level_rank`, salary range

---

### employees

Purpose: master employee records.
Key columns:

- `id`, `employee_code` UNIQUE
- `first_name`, `last_name`, `middle_name` JSONB
- `email` UNIQUE, `phone`
- `department_id` -> FK departments(id) (ON DELETE RESTRICT)
- `designation_id` -> FK designations(id) (ON DELETE RESTRICT)
- `reporting_manager_id` -> FK employees(id) (ON DELETE SET NULL)
- Employment lifecycle fields: `date_of_joining`, `date_of_leaving`, `employment_status`
- `consent_given`, `data_retention_until`, `deleted_at` for privacy
  Indexes & constraints:
- Several indexes for department, designation, email, employee_code, status
- Checks ensure `date_of_birth < date_of_joining` and `date_of_leaving >= date_of_joining` when set

Design note: use `deleted_at` as soft-delete to preserve referential integrity and audit trail.

---

### department_managers

Purpose: track manager assignments per department (primary/deputy/acting).
Key columns:

- `department_id`, `employee_id`, `start_date`, `end_date`, `is_active`, `manager_type`
  Constraints & indexes:
- Unique partial index enforcing a single active `primary` manager per department
- FK to departments and employees with CASCADE
- `chk_manager_dates` ensures end_date >= start_date

---

### employee_addresses

Purpose: store multiple addresses per employee (permanent/current/emergency).
Key columns:

- `employee_id`, `address_type` ENUM-like via CHECK
- `address_line_1`, `city`, `country` etc., geo coords, `is_primary`, `is_active`
  Constraints & indexes:
- Unique partial index to enforce single active primary address per employee per type
- FK to employees ON DELETE CASCADE

---

### employee_documents

Purpose: manage employee documents, issuance and expiry.
Key columns:

- `employee_id`, `document_type`, `document_name`, `file_path`, `issue_date`, `expiry_date`, `is_verified`
- `access_level` with CHECK ('employee','hr','manager','admin')
  Constraints & indexes:
- FK to employees ON DELETE CASCADE
- Indexes on expiry date (useful for notification jobs)

Privacy note: `is_confidential` and `access_level` controls intended access; store file objects in a secure object store and only keep safe pointers in DB.

---

### attendance

Purpose: daily attendance tracking.
Key columns:

- `employee_id`, `attendance_date`, `check_in_time`, `check_out_time`, `total_hours`, `status`, `is_holiday`
- location and IP capture fields for audit
  Constraints & indexes:
- Unique index on (`employee_id`, `attendance_date`) preventing duplicate daily rows
- FK to employees ON DELETE CASCADE
- CHECK to ensure `check_out_time >= check_in_time` when both present
- Indexes for common queries on employee/month/status

Performance note: this table can grow very large. Consider monthly partitioning by `attendance_date` for retention and faster pruning.

---

### leave_types

Purpose: configuration and business rules for leave categories.
Key columns: `code`, `name` JSONB, `max_days_per_year`, `is_paid`, carry-forward rules, `approval_levels` etc.
Indexes: `code`, `is_active` and effective range.

---

### leave_applications

Purpose: employee leave requests and approvals.
Key columns: `employee_id`, `leave_type_id`, `start_date`, `end_date`, `total_days`, `status`, `approved_by`, `approved_at`.
Constraints & indexes:

- FK to employees (CASCADE) and leave_types (RESTRICT)
- CHECK ensures `end_date >= start_date`
- Indexes for date range and status queries

Business note: ensure leave balance calculations are implemented in the application layer or as stored procedures that consider carry-forward rules and service requirements.

---

### payroll

Purpose: per-employee payroll per pay period.
Note: the `payroll.sql` file in the repo contains a payroll table definition but the file content appears truncated in the repository snapshot. Validate and extend as needed before using in production.

Typical columns expected (from available fragment):

- `employee_id`, `pay_period_start`, `pay_period_end`, `basic_salary`, `allowances`, `overtime_amount`, `bonus`, `gross_salary`, `tax_deduction`, `net_salary`, `created_at` etc.

Design recommendation: keep payroll calculations in a separate, auditable process. Store computed breakdowns at pay run time so historic payslips reflect exact values even if salary/pay rules change later.

---

## Entity Relationships (ER) — high level

- departments 1<-\* designations
- departments 1<-\* employees
- designations 1<-\* employees
- employees 1<-\* employee_addresses
- employees 1<-\* employee_documents
- departments 1<-\* department_managers
- employees (manager) self-references employees via `reporting_manager_id`
- employees 1<-\* attendance
- leave_types 1<-\* leave_applications -> employees
- employees 1<-\* payroll

For a formal ER diagram, export these relationships from PostgreSQL or draw them with a diagram tool (dbdiagram.io, draw.io, or an automated reverse-engineer from pgAdmin / DBeaver).

---

## Deployment / Execution Order

Execute SQL files in this approximate order to satisfy FK dependencies and to create the DB first:

1. `sql/create_hrms_database.sql` — create database and `hrms_user` role (run as superuser)
2. Create schema/extensions (the create script attempts to create `uuid-ossp` and a schema)
3. `sql/departments.sql`
4. `sql/designations.sql`
5. `sql/employees.sql`
6. `sql/department_managers.sql`
7. `sql/employee_addresses.sql`
8. `sql/employee_documents.sql`
9. `sql/attendance.sql`
10. `sql/leave_types.sql`
11. `sql/leave_applications.sql`
12. `sql/payroll.sql` (verify completeness)
13. Seed files: `sql/seed/departments_seed.sql`, `sql/seed/employees_seed.sql` (adapt them to the final schema)

Run example (PowerShell / psql):

```powershell
# run as postgres superuser to create DB and role
psql -U postgres -f "d:\PostgreSQL-HRMS\sql\create_hrms_database.sql"

# run schema files against the hrms database
psql -U hrms_user -d hrms -f "d:\PostgreSQL-HRMS\sql\departments.sql"
psql -U hrms_user -d hrms -f "d:\PostgreSQL-HRMS\sql\designations.sql"
psql -U hrms_user -d hrms -f "d:\PostgreSQL-HRMS\sql\employees.sql"
# ... continue in the order above
```

Notes:

- Some SQL files include `COMMENT ON TABLE` statements used in the schema summary above.
- If you use a CI/CD pipeline, run SQL via a migration manager (Flyway, Liquibase) to track schema versions instead of running raw SQL files in ad-hoc order.

---

## Security, Privacy and Compliance

- Replace any placeholder passwords (`ChangeMe123!`) immediately and use secrets (Vault, Azure Key Vault, AWS Secrets Manager).
- Restrict `hrms_user` privileges: keep only necessary rights (CONNECT, CREATE SCHEMA when required) and avoid superuser rights.
- Store confidential documents in an encrypted object store (S3 with SSE, Azure Blob Storage encryption). Keep only access metadata and secure pointers in `employee_documents`.
- Use `consent_given`, `data_retention_until`, and `deleted_at` fields for GDPR compliance. Implement background jobs to handle retention expiry.
- Audit: capture `created_by`, `updated_by`, and timestamps. Consider enabling pgaudit for SQL-level auditing.

---

## Performance & Scaling Recommendations

1. Indexes: the schema already includes indexes on common query paths — employee/month (attendance), email, status, date ranges.
2. Partitioning: large append-only tables like `attendance` and `payroll` should be range-partitioned by date (monthly or quarterly) to speed queries and vacuum operations.
3. Archival: implement a retention policy and move archived rows to an archive schema/table or separate archive database.
4. VACUUM/ANALYZE: schedule regular vacuum and analyze jobs. Monitor bloat with pg_stat_all_tables.
5. Connection pooling: use PgBouncer to preserve DB resources under load.
6. Read replicas: offload heavy reporting queries to read replicas.

---

## Data Migration & Seed Strategy

- Seeds in `sql/seed` appear to be small examples. They may not match the final column names (e.g. `employees_seed.sql` inserts columns that don't exist in the final employees table). Adapt seeds to the final schema.
- Use a migration tool (Flyway) and create versioned migration files that transform data safely.
- When migrating existing HR data, write ETL scripts that:
  - Validate source data types and ranges
  - Map email/phone formats
  - De-duplicate employees by a stable identifier
  - Preserve historical fields (e.g., payroll history)

---

## Operational Runbook (backups, restores, monitoring)

Backups:

- Use point-in-time recovery (PITR) with base backups + WAL archiving.
- Test restores regularly to a staging environment.

Monitoring:

- Monitor slow queries with pg_stat_statements.
- Check table growth (especially `attendance` and `payroll`).
- Configure alerting for long-running transactions and replication lag.

Restore example (high level):

- Restore base backup
- Replay WAL files to desired recovery target
- Validate schema and application connectivity

---

## Files and Mapping

- `sql/create_hrms_database.sql` — creates `hrms` database and `hrms_user` role; creates `hrms` schema and `uuid-ossp` extension (psql meta-commands included)
- `sql/departments.sql` — departments table and indexes
- `sql/designations.sql` — designations table and indexes
- `sql/employees.sql` — employees master table with indexes, constraints
- `sql/department_managers.sql` — department manager assignment table
- `sql/employee_addresses.sql` — addresses table and constraints
- `sql/employee_documents.sql` — documents table and expiry/verification indexes
- `sql/attendance.sql` — attendance table with unique constraint per day and indexes
- `sql/leave_types.sql` — leave configuration table
- `sql/leave_applications.sql` — leave application workflow table
- `sql/payroll.sql` — payroll table (verify and complete the file content; current repository copy appears truncated)
- `sql/seed/departments_seed.sql` — small example seed
- `sql/seed/employees_seed.sql` — small example seed (likely needs adaptation)

---

## Sample Queries and Utilities

A few practical queries to verify the schema after deployment.

- Find active employees in a department:

```sql
SELECT e.id, e.employee_code, e.first_name, e.last_name
FROM employees e
JOIN departments d ON e.department_id = d.id
WHERE d.code = 'ENG' AND e.employment_status = 'active';
```

- Attendance summary for an employee for a month:

```sql
SELECT DATE_TRUNC('month', attendance_date) as month, SUM(total_hours) as hours
FROM attendance
WHERE employee_id = 123
GROUP BY month;
```

- Find documents expiring in next 30 days:

```sql
SELECT * FROM employee_documents WHERE expiry_date BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '30 days';
```

---

## Next Steps & Recommendations

1. Fix and complete `sql/payroll.sql` — ensure the full payroll schema and indexes are present and add audit fields and unique constraints per pay period.
2. Adapt seed files to the final schema or replace them with versioned migration seeds.
3. Introduce a migration tool (Flyway) and convert these SQL files into versioned migrations.
4. Add integration tests that run the schema creation against a throwaway database (CI job) and run a small set of smoke queries.
5. Add a README in the root describing deployment steps and CI/CD hooks.
6. Consider implementing stored procedures for computed payroll/leave balance calculations if business logic is complex.

---

## Appendix: Quick run (PowerShell)

```powershell
# as postgres (superuser)
psql -U postgres -f "d:\PostgreSQL-HRMS\sql\create_hrms_database.sql"

# as hrms_user against hrms database
psql -U hrms_user -d hrms -f "d:\PostgreSQL-HRMS\sql\departments.sql"
psql -U hrms_user -d hrms -f "d:\PostgreSQL-HRMS\sql\designations.sql"
psql -U hrms_user -d hrms -f "d:\PostgreSQL-HRMS\sql\employees.sql"
# continue with the rest of the files in order
```

---

## Visuals, Icons and Interactive Aids

To make the database design approachable, the repository includes several vector visuals and small animated SVGs that explain relationships and key entities.

### ER Diagram (SVG)

A compact, printable ER diagram highlighting main entities and relationships. Open `docs/images/er-diagram.svg` in a browser or image viewer.

![ER diagram](docs/images/er-diagram.svg)

_Usage_: Use for quick onboarding, inclusion in presentations, or to export to a larger diagramming tool for expansion.

### Animated Relationship Overview

A simple SVG with subtle pulse animations showing the primary FK flows (departments -> designations -> employees). This helps new readers understand the primary cardinality flow.

![Relationship animation](docs/images/relations-anim.svg)

_How to use_: Hover in a modern browser to see animation; copy to an internal Confluence page or docs site for interactive onboarding.

### Entity Icons

Small SVG icons for common entities that you can reuse in UI mockups or docs.

- `icon-department.svg` — department icon
- `icon-employee.svg` — employee icon

Examples:

![Department icon](docs/images/icon-department.svg) ![Employee icon](docs/images/icon-employee.svg)

_Tips_: SVGs are small, retina-ready, and editable — change colors or sizes in an editor (Inkscape, Illustrator) or inline in HTML.

---

If you'd like, I can also:

- Produce PNG/SVG exports at multiple sizes and a sprite-sheet for UI use.
- Generate a higher-fidelity ER diagram (with all columns) using an automated reverse-engineer and export an SVG or PNG.
- Add inline HTML animations or a small interactive D3 demo embedded in the docs site.

Tell me which of these you'd like and I'll implement it.
