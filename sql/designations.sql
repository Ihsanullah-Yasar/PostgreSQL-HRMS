-- Designations/Job titles table
CREATE TABLE designations (
    id BIGSERIAL PRIMARY KEY,
    department_id BIGINT NOT NULL,
    code VARCHAR(20) UNIQUE NOT NULL,
    title JSONB NOT NULL,
    description TEXT,
    level_rank INTEGER DEFAULT 1,
    min_salary DECIMAL(12,2),
    max_salary DECIMAL(12,2),
    is_active BOOLEAN DEFAULT true,
    min_experience_years INTEGER DEFAULT 0,
    required_skills JSONB,
    created_by BIGINT,
    updated_by BIGINT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL
);

CREATE INDEX idx_designations_department_id ON designations(department_id);
CREATE INDEX idx_designations_code ON designations(code);
CREATE INDEX idx_designations_active ON designations(is_active);
CREATE INDEX idx_designations_level ON designations(level_rank);
CREATE INDEX idx_designations_salary_range ON designations(min_salary, max_salary);

ALTER TABLE designations 
ADD CONSTRAINT fk_designations_department 
FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE CASCADE;

ALTER TABLE designations 
ADD CONSTRAINT chk_salary_range 
CHECK (max_salary IS NULL OR min_salary IS NULL OR max_salary >= min_salary);

COMMENT ON TABLE designations IS 'Job titles and positions within departments';