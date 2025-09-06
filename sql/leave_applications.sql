-- Leave applications
CREATE TABLE leave_applications (
    id BIGSERIAL PRIMARY KEY,
    employee_id BIGINT NOT NULL,
    leave_type_id BIGINT NOT NULL,
    application_date DATE DEFAULT CURRENT_DATE,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    total_days INTEGER NOT NULL,
    reason TEXT,
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'cancelled')),
    applied_by BIGINT,
    approved_by BIGINT,
    approved_at TIMESTAMP,
    rejection_reason TEXT,
    is_emergency BOOLEAN DEFAULT false,
    contact_during_leave VARCHAR(255),
    handover_notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_leave_applications_employee ON leave_applications(employee_id);
CREATE INDEX idx_leave_applications_leave_type ON leave_applications(leave_type_id);
CREATE INDEX idx_leave_applications_dates ON leave_applications(start_date, end_date);
CREATE INDEX idx_leave_applications_status ON leave_applications(status);
CREATE INDEX idx_leave_applications_employee_year ON leave_applications(employee_id, DATE_TRUNC('year', start_date));

ALTER TABLE leave_applications 
ADD CONSTRAINT fk_leave_applications_employee 
FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE;

ALTER TABLE leave_applications 
ADD CONSTRAINT fk_leave_applications_leave_type 
FOREIGN KEY (leave_type_id) REFERENCES leave_types(id) ON DELETE RESTRICT;

ALTER TABLE leave_applications 
ADD CONSTRAINT chk_leave_dates 
CHECK (end_date >= start_date);

COMMENT ON TABLE leave_applications IS 'Employee leave applications';