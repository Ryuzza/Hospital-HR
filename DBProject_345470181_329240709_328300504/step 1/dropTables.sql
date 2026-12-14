-- dropTables.sql  (HR system - Stage A)
-- Drops all the tables created by createTables.sql.
-- Order: child tables (that hold foreign keys) first, parent tables last,
-- so no foreign key ever blocks a DROP.
-- IF EXISTS lets the file run without errors even if some tables are missing.

-- 1. Tables that reference EMPLOYEE / SHIFT / CERTIFICATION
DROP TABLE IF EXISTS EMPLOYEE_SHIFT;
DROP TABLE IF EXISTS EMPLOYEE_CERTIFICATION;
DROP TABLE IF EXISTS CONTRACT;

-- 2. ISA subclass tables (reference EMPLOYEE)
DROP TABLE IF EXISTS FULLTIME_EMPLOYEE;
DROP TABLE IF EXISTS PARTTIME_EMPLOYEE;

-- 3. EMPLOYEE (references POSITION and DEPARTMENT)
DROP TABLE IF EXISTS EMPLOYEE;

-- 4. Parent tables with no foreign keys
DROP TABLE IF EXISTS SHIFT;
DROP TABLE IF EXISTS CERTIFICATION;
DROP TABLE IF EXISTS DEPARTMENT;
DROP TABLE IF EXISTS POSITION;
