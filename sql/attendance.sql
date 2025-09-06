-- Daily attendance records
CREATE TABLE attendance (
    id BIGSERIAL PRIMARY KEY,
    employee_id BIGINT NOT NULL,
    attendance_date DATE NOT NULL,
    check_in_time TIMESTAMP,
    check_out_time TIMESTAMP,
    break_start_time TIMESTAMP,
    break_end_time TIMESTAMP,
    total_hours DECIMAL(4,2),
    break_hours DECIMAL(4,2),
    overtime_hours DECIMAL(4,2),
    status VARCHAR(20) DEFAULT 'present' CHECK (status IN ('present', 'absent', 'late', 'half_day', 'holiday', 'leave')),
    is_holiday BOOLEAN DEFAULT false,
    check_in_location VARCHAR(255),
    check_out_location VARCHAR(255),
    check_in_ip VARCHAR(45),
    check_out_ip VARCHAR(45),
    notes TEXT,
    approved_by BIGINT,
    approved_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_attendance_employee_date ON attendance(employee_id, attendance_date);
CREATE INDEX idx_attendance_date ON attendance(attendance_date);
CREATE INDEX idx_attendance_status ON attendance(status);
CREATE INDEX idx_attendance_employee_month ON attendance(employee_id, DATE_TRUNC('month', attendance_date));

CREATE UNIQUE INDEX idx_attendance_unique_employee_date 
ON attendance(employee_id, attendance_date);

ALTER TABLE attendance 
ADD CONSTRAINT fk_attendance_employee 
FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE;

ALTER TABLE attendance 
ADD CONSTRAINT chk_attendance_times 
CHECK (check_out_time IS NULL OR check_in_time IS NULL OR check_out_time >= check_in_time);

COMMENT ON TABLE attendance IS 'Daily employee attendance tracking';