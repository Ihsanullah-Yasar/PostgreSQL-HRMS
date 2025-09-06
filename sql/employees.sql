-- Employees master table
CREATE TABLE employees (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT UNIQUE,
    employee_code VARCHAR(20) UNIQUE NOT NULL,
    first_name JSONB NOT NULL,
    last_name JSONB NOT NULL,
    middle_name JSONB,
    email VARCHAR(255) UNIQUE,
    phone VARCHAR(20),
    alternate_phone VARCHAR(20),
    gender VARCHAR(20) CHECK (gender IN ('male', 'female', 'other', 'prefer_not_to_say')),
    marital_status VARCHAR(20) CHECK (marital_status IN ('single', 'married', 'divorced', 'widowed', 'separated')),
    date_of_birth DATE,
    nationality VARCHAR(100),
    department_id BIGINT NOT NULL,
    designation_id BIGINT NOT NULL,
    employee_type VARCHAR(20) DEFAULT 'full_time' CHECK (employee_type IN ('full_time', 'part_time', 'contract', 'intern', 'consultant')),
    employment_status VARCHAR(20) DEFAULT 'active' CHECK (employment_status IN ('active', 'inactive', 'terminated', 'resigned', 'retired')),
    date_of_joining DATE NOT NULL,
    date_of_leaving DATE,
    probation_end_date DATE,
    timezone VARCHAR(50) DEFAULT 'UTC',
    work_location VARCHAR(255),
    reporting_manager_id BIGINT,
    current_salary DECIMAL(12,2),
    currency VARCHAR(3) DEFAULT 'USD',
    consent_given BOOLEAN DEFAULT false,
    data_retention_until TIMESTAMP,
    emergency_contact_name VARCHAR(255),
    emergency_contact_phone VARCHAR(20),
    emergency_contact_relationship VARCHAR(50),
    created_by BIGINT,
    updated_by BIGINT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL
);

CREATE INDEX idx_employees_department_id ON employees(department_id);
CREATE INDEX idx_employees_designation_id ON employees(designation_id);
CREATE INDEX idx_employees_employee_code ON employees(employee_code);
CREATE INDEX idx_employees_email ON employees(email);
CREATE INDEX idx_employees_status ON employees(employment_status);
CREATE INDEX idx_employees_joining_date ON employees(date_of_joining);
CREATE INDEX idx_employees_manager ON employees(reporting_manager_id);
CREATE INDEX idx_employees_active ON employees(employment_status, deleted_at);
CREATE INDEX idx_employees_dept_status ON employees(department_id, employment_status);

ALTER TABLE employees 
ADD CONSTRAINT fk_employees_department 
FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE RESTRICT;

ALTER TABLE employees 
ADD CONSTRAINT fk_employees_designation 
FOREIGN KEY (designation_id) REFERENCES designations(id) ON DELETE RESTRICT;

ALTER TABLE employees 
ADD CONSTRAINT fk_employees_manager 
FOREIGN KEY (reporting_manager_id) REFERENCES employees(id) ON DELETE SET NULL;

ALTER TABLE employees 
ADD CONSTRAINT chk_leaving_date 
CHECK (date_of_leaving IS NULL OR date_of_leaving >= date_of_joining);

ALTER TABLE employees 
ADD CONSTRAINT chk_birth_joining 
CHECK (date_of_birth < date_of_joining);

COMMENT ON TABLE employees IS 'Employee master data with GDPR compliance';