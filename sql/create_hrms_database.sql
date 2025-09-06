-- create_hrms_database.sql
-- Creates a role and the HRMS database with recommended settings.
-- Run this as a PostgreSQL superuser (example with psql):
-- psql -U postgres -f "d:\PostgreSQL-HRMS\sql\create_hrms_database.sql"

-- NOTES:
-- 1) Change the password below before running in production.
-- 2) psql meta-commands (\c) only work when run with psql.

-- Create a dedicated role for the HRMS database if it doesn't exist
DO
$$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'hrms_user') THEN
        CREATE ROLE hrms_user WITH LOGIN PASSWORD 'ChangeMe123!';
    END IF;
END
$$;

-- Create the database owned by the hrms role
-- Using template0 to ensure a clean template and UTF8 encoding
CREATE DATABASE hrms
    OWNER hrms_user
    ENCODING 'UTF8'
    LC_COLLATE = 'en_US.utf8'
    LC_CTYPE = 'en_US.utf8'
    TEMPLATE template0;

-- Give the role CONNECT privileges explicitly (owner already has them)
GRANT CONNECT ON DATABASE hrms TO hrms_user;

-- Recommended: connect to the new database and create expected extensions/schemas
-- (these lines are psql meta-commands; run inside psql or adapt to a client)
\connect hrms

-- Example schema setup (optional). Remove or modify if your SQL files create these.
CREATE SCHEMA IF NOT EXISTS hrms AUTHORIZATION hrms_user;

-- Example: enable uuid-ossp extension if needed
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- End of file
