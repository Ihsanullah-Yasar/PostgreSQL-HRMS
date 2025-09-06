-- Employee addresses
CREATE TABLE employee_addresses (
    id BIGSERIAL PRIMARY KEY,
    employee_id BIGINT NOT NULL,
    address_type VARCHAR(20) DEFAULT 'permanent' CHECK (address_type IN ('permanent', 'current', 'emergency')),
    address_line_1 VARCHAR(255) NOT NULL,
    address_line_2 VARCHAR(255),
    city VARCHAR(100) NOT NULL,
    state_province VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100) NOT NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    is_primary BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_employee_addresses_employee ON employee_addresses(employee_id);
CREATE INDEX idx_employee_addresses_type ON employee_addresses(address_type);
CREATE INDEX idx_employee_addresses_primary ON employee_addresses(employee_id, is_primary) WHERE is_primary = true;

ALTER TABLE employee_addresses 
ADD CONSTRAINT fk_employee_addresses_employee 
FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE;

CREATE UNIQUE INDEX idx_employee_addresses_unique_primary 
ON employee_addresses(employee_id, address_type) 
WHERE is_primary = true AND is_active = true;

COMMENT ON TABLE employee_addresses IS 'Employee address information';