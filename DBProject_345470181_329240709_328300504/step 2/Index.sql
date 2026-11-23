-- =====================================================================
-- Index.sql  -  Hospital HR, Stage B
-- For every index: run the query with EXPLAIN ANALYZE before,
-- create the index, then run the same query again.
-- Compare "Execution Time" and the scan type (Seq Scan vs Index Scan).
-- =====================================================================

-- Remove the indexes if they already exist, so the "before" runs are real
DROP INDEX IF EXISTS idx_contract_employee;
DROP INDEX IF EXISTS idx_employee_shift_employee;
DROP INDEX IF EXISTS idx_emp_cert_expired;


-- =====================================================================
-- Index 1: contract(employee_id)
-- PostgreSQL creates an index for primary keys automatically, but NOT for foreign keys.
-- Every "current contract" query looks up the contracts of one employee.
-- =====================================================================

-- Before (a): the contracts of one employee
EXPLAIN ANALYZE
SELECT c.contract_id, c.start_date, c.end_date, c.salary
FROM contract c
WHERE c.employee_id = 500
ORDER BY c.start_date;

-- Before (b): Q7 - its correlated subquery looks up contracts by employee_id for every row
EXPLAIN ANALYZE
SELECT e.full_name, c.end_date, c.salary
FROM employee e, contract c
WHERE e.employee_id = c.employee_id
  AND c.start_date = (SELECT MAX(c2.start_date)
                      FROM contract c2
                      WHERE c2.employee_id = e.employee_id)
  AND c.end_date < CURRENT_DATE;

CREATE INDEX idx_contract_employee ON contract(employee_id);

-- After (a)
EXPLAIN ANALYZE
SELECT c.contract_id, c.start_date, c.end_date, c.salary
FROM contract c
WHERE c.employee_id = 500
ORDER BY c.start_date;

-- After (b)
EXPLAIN ANALYZE
SELECT e.full_name, c.end_date, c.salary
FROM employee e, contract c
WHERE e.employee_id = c.employee_id
  AND c.start_date = (SELECT MAX(c2.start_date)
                      FROM contract c2
                      WHERE c2.employee_id = e.employee_id)
  AND c.end_date < CURRENT_DATE;


-- =====================================================================
-- Index 2: employee_shift(employee_id)
-- The primary key (work_date, shift_id, employee_id) starts with work_date,
-- so it cannot help a search by employee_id (like a phone book sorted by
-- last name cannot help a search by first name).
-- =====================================================================

-- Before: the shift schedule of one employee
EXPLAIN ANALYZE
SELECT es.work_date, s.shift_name, s.start_time, s.end_time
FROM employee_shift es, shift s
WHERE es.shift_id = s.shift_id
  AND es.employee_id = 500
ORDER BY es.work_date;

CREATE INDEX idx_employee_shift_employee ON employee_shift(employee_id);

-- After
EXPLAIN ANALYZE
SELECT es.work_date, s.shift_name, s.start_time, s.end_time
FROM employee_shift es, shift s
WHERE es.shift_id = s.shift_id
  AND es.employee_id = 500
ORDER BY es.work_date;


-- =====================================================================
-- Index 3: employee_certification(expired_on)
-- HR checks often which certifications expire soon (a small date range).
-- =====================================================================

-- Before: certifications that expire in the next 30 days
EXPLAIN ANALYZE
SELECT e.full_name, c.name AS certification, ec.expired_on
FROM employee_certification ec, employee e, certification c
WHERE ec.employee_id = e.employee_id
  AND ec.certification_id = c.certification_id
  AND ec.expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 30
ORDER BY ec.expired_on;

CREATE INDEX idx_emp_cert_expired ON employee_certification(expired_on);

-- After
EXPLAIN ANALYZE
SELECT e.full_name, c.name AS certification, ec.expired_on
FROM employee_certification ec, employee e, certification c
WHERE ec.employee_id = e.employee_id
  AND ec.certification_id = c.certification_id
  AND ec.expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 30
ORDER BY ec.expired_on;
