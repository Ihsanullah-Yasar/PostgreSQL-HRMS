-- Leave types configuration
CREATE TABLE leave_types (
    id BIGSERIAL PRIMARY KEY,
    code VARCHAR(20) UNIQUE NOT NULL,
    name JSONB NOT NULL,
    description TEXT,
    max_days_per_year INTEGER,
    max_consecutive_days INTEGER,
    min_notice_days INTEGER DEFAULT 0,
    is_paid BOOLEAN DEFAULT true,
    is_carry_forward BOOLEAN DEFAULT false,
    carry_forward_limit INTEGER,
    min_service_months INTEGER DEFAULT 0,
    applicable_gender VARCHAR(20),
    requires_approval BOOLEAN DEFAULT true,
    approval_levels INTEGER DEFAULT 1,
    is_active BOOLEAN DEFAULT true,
    effective_from DATE,
    effective_to DATE,
    created_by BIGINT,
    updated_by BIGINT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_leave_types_code ON leave_types(code);
CREATE INDEX idx_leave_types_active ON leave_types(is_active);
CREATE INDEX idx_leave_types_effective ON leave_types(effective_from, effective_to);

COMMENT ON TABLE leave_types IS 'Leave type configurations and rules';