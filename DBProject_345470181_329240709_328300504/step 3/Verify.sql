-- =====================================================================
-- Verify.sql  -  Hospital HR, Stage C
-- Run on the HR database after Integrate.sql.
-- 1. every table (ours, the lab's foreign tables, the link tables) has rows
-- 2. no broken links between the two databases
-- 3. the trigger rejects bad links (inside a transaction that is rolled back)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Row count of every table in the integrated database
-- ---------------------------------------------------------------------
SELECT 'HR (local)' AS side, 'department' AS table_name, COUNT(*) AS row_count FROM department
UNION ALL SELECT 'HR (local)', 'position',               COUNT(*) FROM position
UNION ALL SELECT 'HR (local)', 'employee',               COUNT(*) FROM employee
UNION ALL SELECT 'HR (local)', 'fulltime_employee',      COUNT(*) FROM fulltime_employee
UNION ALL SELECT 'HR (local)', 'parttime_employee',      COUNT(*) FROM parttime_employee
UNION ALL SELECT 'HR (local)', 'contract',               COUNT(*) FROM contract
UNION ALL SELECT 'HR (local)', 'certification',          COUNT(*) FROM certification
UNION ALL SELECT 'HR (local)', 'employee_certification', COUNT(*) FROM employee_certification
UNION ALL SELECT 'HR (local)', 'shift',                  COUNT(*) FROM shift
UNION ALL SELECT 'HR (local)', 'employee_shift',         COUNT(*) FROM employee_shift
UNION ALL SELECT 'Link',       'employee_lab_technician', COUNT(*) FROM employee_lab_technician
UNION ALL SELECT 'Link',       'lab_department_map',     COUNT(*) FROM lab_department_map
UNION ALL SELECT 'Lab (foreign)', 'lab.patient',         COUNT(*) FROM lab.patient
UNION ALL SELECT 'Lab (foreign)', 'lab.lab_technician',  COUNT(*) FROM lab.lab_technician
UNION ALL SELECT 'Lab (foreign)', 'lab.lab_order',       COUNT(*) FROM lab.lab_order
UNION ALL SELECT 'Lab (foreign)', 'lab.lab_test',        COUNT(*) FROM lab.lab_test
UNION ALL SELECT 'Lab (foreign)', 'lab.contains',        COUNT(*) FROM lab.contains;

-- The new rows HR received from the lab
SELECT department_type, COUNT(*) AS departments
FROM department
GROUP BY department_type
ORDER BY department_type;

-- ---------------------------------------------------------------------
-- 2. Broken-link checks (each one should return 0)
-- A foreign key cannot cross databases, so these are checked by query.
-- ---------------------------------------------------------------------
SELECT 'link rows whose lab technician no longer exists' AS check_name, COUNT(*) AS problems
FROM employee_lab_technician l
WHERE NOT EXISTS (SELECT 1 FROM lab.lab_technician t WHERE t.technician_id = l.technician_id)
UNION ALL
SELECT 'lab technicians with no HR employee link', COUNT(*)
FROM lab.lab_technician t
WHERE NOT EXISTS (SELECT 1 FROM employee_lab_technician l WHERE l.technician_id = t.technician_id)
UNION ALL
SELECT 'lab order departments with no HR department', COUNT(*)
FROM (SELECT DISTINCT requested_department FROM lab.lab_order
      WHERE requested_department IS NOT NULL) d
WHERE NOT EXISTS (SELECT 1 FROM lab_department_map m
                  WHERE m.lab_department_name = d.requested_department)
UNION ALL
SELECT 'links where HR name differs from lab name', COUNT(*)
FROM employee_lab_technician l
JOIN employee e ON e.employee_id = l.employee_id
JOIN lab.lab_technician t ON t.technician_id = l.technician_id
WHERE lower(e.full_name) <> lower(t.full_name);

-- ---------------------------------------------------------------------
-- 3. The trigger rejects bad links (nothing is saved: ROLLBACK)
-- ---------------------------------------------------------------------
BEGIN;
-- employee 1 is an HR (finance) employee; technician 999999 does not exist
SAVEPOINT t1;
INSERT INTO employee_lab_technician (employee_id, technician_id) VALUES (1, 999999);
ROLLBACK TO SAVEPOINT t1;
-- technician 1 exists, but the lab records him as employee 5001, not employee 2
SAVEPOINT t2;
INSERT INTO employee_lab_technician (employee_id, technician_id) VALUES (2, 1);
ROLLBACK TO SAVEPOINT t2;
-- HR may only READ the lab data (server option updatable 'false')
SAVEPOINT t3;
UPDATE lab.lab_order SET priority = 1 WHERE order_id = 1;
ROLLBACK TO SAVEPOINT t3;
ROLLBACK;
