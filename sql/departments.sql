-- Departments table with hierarchy support
CREATE TABLE departments (
    id BIGSERIAL PRIMARY KEY,
    parent_id BIGINT NULL,
    code VARCHAR(20) UNIQUE NOT NULL,
    name JSONB NOT NULL,
    description TEXT,
    timezone VARCHAR(50) DEFAULT 'UTC',
    is_active BOOLEAN DEFAULT true,
    budget DECIMAL(15,2),
    location VARCHAR(255),
    created_by BIGINT,
    updated_by BIGINT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL
);

CREATE INDEX idx_departments_parent_id ON departments(parent_id);
CREATE INDEX idx_departments_code ON departments(code);
CREATE INDEX idx_departments_active ON departments(is_active);
CREATE INDEX idx_departments_hierarchy ON departments(parent_id, is_active) WHERE deleted_at IS NULL;

ALTER TABLE departments 
ADD CONSTRAINT fk_departments_parent 
FOREIGN KEY (parent_id) REFERENCES departments(id) ON DELETE SET NULL;

COMMENT ON TABLE departments IS 'Organizational departments with hierarchy support';