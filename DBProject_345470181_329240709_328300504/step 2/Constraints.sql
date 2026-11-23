-- =====================================================================
-- Constraints.sql  -  Hospital HR, Stage B
-- 3 new constraints added with ALTER TABLE.
-- After each one, an INSERT that breaks it - it must fail with an error.
-- =====================================================================

-- Remove the constraints if they already exist, so the file can be run again
ALTER TABLE employee DROP CONSTRAINT IF EXISTS chk_employee_email;
ALTER TABLE employee DROP CONSTRAINT IF EXISTS chk_employee_hire_date;
ALTER TABLE shift DROP CONSTRAINT IF EXISTS chk_shift_time_format;


-- =====================================================================
-- Constraint 1: a valid e-mail format (something@something.something)
-- =====================================================================
ALTER TABLE employee
ADD CONSTRAINT chk_employee_email
CHECK (email LIKE '_%@_%._%');

-- Test: must fail (no @ in the e-mail)
INSERT INTO employee (employee_id, full_name, email, hire_date, position_id, department_id)
VALUES (5001, 'Test Employee', 'test.employee.hospital.co.il', '2024-01-01', 1, 1);


-- =====================================================================
-- Constraint 2: a hire date cannot be before the hospital's HR system started (2000)
-- =====================================================================
ALTER TABLE employee
ADD CONSTRAINT chk_employee_hire_date
CHECK (hire_date >= DATE '2000-01-01');

-- Test: must fail (hired in 1995)
INSERT INTO employee (employee_id, full_name, email, hire_date, position_id, department_id)
VALUES (5002, 'Test Employee', 'test5002@hospital.co.il', '1995-06-01', 1, 1);


-- =====================================================================
-- Constraint 3: shift times must be in the format HH:MM
-- =====================================================================
ALTER TABLE shift
ADD CONSTRAINT chk_shift_time_format
CHECK (start_time LIKE '__:__' AND end_time LIKE '__:__');

-- Test: must fail ('8am' is not HH:MM)
INSERT INTO shift (shift_id, shift_name, start_time, end_time)
VALUES (501, 'Test Shift', '8am', '16:00');


-- =====================================================================
-- Check that the constraints exist
-- =====================================================================
SELECT conname AS constraint_name, conrelid::regclass AS table_name
FROM pg_constraint
WHERE conname IN ('chk_employee_email', 'chk_employee_hire_date', 'chk_shift_time_format');
