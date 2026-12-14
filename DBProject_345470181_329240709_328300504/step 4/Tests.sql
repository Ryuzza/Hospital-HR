-- =====================================================================
-- Tests.sql  -  Hospital HR, Stage D
-- Proof that the triggers and the error handling of the programs work.
-- Run after Main1_LabOnboarding.sql and Main2_AnnualRaises.sql.
--
-- Every test runs in its own transaction and ends with ROLLBACK, so the
-- tests do not change the database. A statement that is expected to fail
-- runs after a SAVEPOINT and is followed by ROLLBACK TO SAVEPOINT, so the
-- transaction can go on.
-- =====================================================================


-- @@ T1 Trigger 1 - a valid raise (5%) is saved and audited
BEGIN;
SELECT contract_id, salary, last_raise_on FROM contract WHERE contract_id = 50;
UPDATE contract SET salary = ROUND(salary * 1.05, 2) WHERE contract_id = 50;
SELECT contract_id, salary, last_raise_on FROM contract WHERE contract_id = 50;
SELECT audit_id, contract_id, employee_id, old_salary, new_salary, change_pct
FROM salary_audit WHERE contract_id = 50 ORDER BY audit_id;
ROLLBACK;


-- @@ T2 Trigger 1 - rejected changes of a contract
BEGIN;
-- a raise of 30% (above the 20% limit)
SAVEPOINT s;
UPDATE contract SET salary = ROUND(salary * 1.30, 2) WHERE contract_id = 50;
ROLLBACK TO SAVEPOINT s;
-- a salary cut
UPDATE contract SET salary = salary - 1000 WHERE contract_id = 50;
ROLLBACK TO SAVEPOINT s;
-- a new salary for a contract that already ended (contract 49 ended on 2026-11-01)
UPDATE contract SET salary = salary + 100 WHERE contract_id = 49;
ROLLBACK TO SAVEPOINT s;
-- a new end date for a contract that already ended
UPDATE contract SET end_date = '2026-12-31' WHERE contract_id = 49;
ROLLBACK TO SAVEPOINT s;
ROLLBACK;


-- @@ T3 Trigger 1 - a contract cannot end before the employee's last shift
BEGIN;
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-15', 125, 5002);
SAVEPOINT s;
UPDATE contract SET end_date = '2026-12-01' WHERE employee_id = 5002 AND end_date IS NULL;
ROLLBACK TO SAVEPOINT s;
-- ending it after the last shift is fine
UPDATE contract SET end_date = '2026-12-31' WHERE employee_id = 5002 AND end_date IS NULL;
SELECT contract_id, employee_id, start_date, end_date FROM contract WHERE employee_id = 5002;
ROLLBACK;


-- @@ T4 Trigger 2 - valid shifts and rejected shifts
BEGIN;
-- valid: lab technician 5002 (full-time, contract from 2025)
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-15', 21, 5002);
SELECT es.work_date, es.employee_id, s.shift_name, s.start_time, s.end_time
FROM employee_shift es JOIN shift s ON s.shift_id = es.shift_id
WHERE es.employee_id = 5002;
SAVEPOINT s;
-- overlaps the 06:00-14:00 shift of the same day
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-15', 125, 5002);
ROLLBACK TO SAVEPOINT s;
-- before the hire date (employee 33 was hired on 2025-10-16)
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2025-01-01', 21, 33);
ROLLBACK TO SAVEPOINT s;
-- no active contract (employee 2 has no open contract)
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-15', 21, 2);
ROLLBACK TO SAVEPOINT s;
-- the same rules also on UPDATE: move the valid shift to before the hire date
UPDATE employee_shift SET work_date = '2024-01-01' WHERE employee_id = 5002 AND work_date = '2026-12-15';
ROLLBACK TO SAVEPOINT s;
ROLLBACK;


-- @@ T5 Trigger 2 - the weekly limit of a part-time employee
BEGIN;
SELECT employee_id, hourly_rate, max_weekly_hours FROM parttime_employee WHERE employee_id = 5001;
-- four 8-hour shifts in the week of Monday 2026-12-21 = 32 hours: allowed
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-21', 21, 5001);
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-22', 21, 5001);
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-23', 21, 5001);
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-24', 21, 5001);
SAVEPOINT s;
-- a fifth shift in the same week = 40 hours: rejected
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-25', 21, 5001);
ROLLBACK TO SAVEPOINT s;
-- the next week is a new week: allowed
INSERT INTO employee_shift (work_date, shift_id, employee_id) VALUES ('2026-12-28', 21, 5001);
SELECT date_trunc('week', work_date)::DATE AS week, COUNT(*) AS shifts
FROM employee_shift WHERE employee_id = 5001 GROUP BY 1 ORDER BY 1;
ROLLBACK;


-- @@ T6 Function errors
BEGIN;
SAVEPOINT s;
SELECT fn_calc_raise_pct(999999);
ROLLBACK TO SAVEPOINT s;
SELECT fn_calc_raise_pct(2);
ROLLBACK TO SAVEPOINT s;
SELECT fn_lab_staffing_report(NULL, 'age');
ROLLBACK TO SAVEPOINT s;
SELECT fn_lab_staffing_report('Astrology');
ROLLBACK TO SAVEPOINT s;
ROLLBACK;


-- @@ T7 Function 2 - the REF CURSOR used directly from SQL
BEGIN;
SELECT fn_lab_staffing_report(NULL, 'salary', 'top_paid');
FETCH 5 FROM top_paid;
COMMIT;


-- @@ T8 Procedure 2 - errors and branches
BEGIN;
SAVEPOINT s;
-- a department that does not exist
CALL pr_apply_annual_raises(999999);
ROLLBACK TO SAVEPOINT s;
-- run again: everyone was already raised in the last 12 months
CALL pr_apply_annual_raises(347);
-- not enough budget: department 347 gets a budget of 10 and its raises are "undone"
UPDATE department SET budget = 10 WHERE department_id = 347;
UPDATE contract SET last_raise_on = NULL
WHERE end_date IS NULL
  AND employee_id IN (SELECT employee_id FROM employee WHERE department_id = 347);
CALL pr_apply_annual_raises(347);
ROLLBACK;


-- @@ T9 Procedure 1 - errors and branches
BEGIN;
-- run again: nothing to do
CALL pr_onboard_lab_technicians();
-- employee 5001 is marked as "not onboarded", but already has a part-time row:
-- the unique_violation is caught, only this technician is undone and reported
UPDATE employee_lab_technician SET onboarded_on = NULL WHERE employee_id = 5001;
CALL pr_onboard_lab_technicians();
SELECT employee_id, onboarded_on FROM employee_lab_technician WHERE employee_id = 5001;
ROLLBACK;
