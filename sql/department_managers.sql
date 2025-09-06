-- Department managers
CREATE TABLE department_managers (
    id BIGSERIAL PRIMARY KEY,
    department_id BIGINT NOT NULL,
    employee_id BIGINT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE,
    is_active BOOLEAN DEFAULT true,
    manager_type VARCHAR(20) DEFAULT 'primary' CHECK (manager_type IN ('primary', 'deputy', 'acting')),
    created_by BIGINT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_dept_managers_department ON department_managers(department_id, is_active);
CREATE INDEX idx_dept_managers_employee ON department_managers(employee_id, is_active);
CREATE INDEX idx_dept_managers_dates ON department_managers(start_date, end_date);

CREATE UNIQUE INDEX idx_dept_managers_unique_primary 
ON department_managers(department_id) 
WHERE is_active = true AND manager_type = 'primary';

ALTER TABLE department_managers 
ADD CONSTRAINT fk_dept_managers_department 
FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE CASCADE;

ALTER TABLE department_managers 
ADD CONSTRAINT fk_dept_managers_employee 
FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE;

ALTER TABLE department_managers 
ADD CONSTRAINT chk_manager_dates 
CHECK (end_date IS NULL OR end_date >= start_date);

COMMENT ON TABLE department_managers IS 'Department management assignments';