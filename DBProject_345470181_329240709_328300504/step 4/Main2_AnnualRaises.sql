-- =====================================================================
-- Main2_AnnualRaises.sql  -  Hospital HR, Stage D
-- MAIN PROGRAM 2: the annual salary raises
--
-- Calls:
--   FUNCTION  fn_calc_raise_pct       - a preview: the raise each of a few
--             sample employees deserves (different kinds of employees,
--             and two that cause an error, to show the error handling);
--   PROCEDURE pr_apply_annual_raises  - gives the raises to the whole
--             hospital (the trigger trg_contract_salary_guard audits every
--             change in SALARY_AUDIT).
--
-- Run after Main1_LabOnboarding.sql (so the lab technicians already have
-- contracts and get raises too). Running it again in the same year gives
-- no new raises (everyone was raised in the last 12 months).
-- =====================================================================


-- ---------------------------------------------------------------------
-- BEFORE
-- ---------------------------------------------------------------------
SELECT (SELECT COUNT(*) FROM salary_audit)                                 AS audit_rows,
       (SELECT COUNT(*) FROM contract WHERE last_raise_on IS NOT NULL)     AS raised_contracts,
       (SELECT SUM(salary) FROM contract WHERE end_date IS NULL)           AS monthly_payroll,
       (SELECT SUM(budget) FROM department)                                AS total_budget;

SELECT c.employee_id, e.full_name, c.contract_id, c.salary, c.last_raise_on
FROM contract c
JOIN employee e ON e.employee_id = c.employee_id
WHERE c.end_date IS NULL
  AND c.employee_id IN (1, 4, 14, 33, 5001, 5002)
ORDER BY c.employee_id;


-- ---------------------------------------------------------------------
-- MAIN PROGRAM
-- ---------------------------------------------------------------------
DO $$
DECLARE
    v_sample  INT[] := ARRAY[1, 4, 14, 33, 5001, 5002, 2, 999999];
    v_emp_id  INT;
    v_pct     NUMERIC;
    v_raised  INT     := 0;
    v_skipped INT     := 0;
    v_cost    NUMERIC := 0;
BEGIN
    RAISE NOTICE '=== Step 1: preview with fn_calc_raise_pct ===';
    FOREACH v_emp_id IN ARRAY v_sample LOOP
        BEGIN
            v_pct := fn_calc_raise_pct(v_emp_id);
            RAISE NOTICE 'Employee %: raise %', v_emp_id, v_pct || '%';
        EXCEPTION
            WHEN no_data_found THEN
                RAISE NOTICE 'Employee %: no raise - %', v_emp_id, SQLERRM;
        END;
    END LOOP;

    RAISE NOTICE '=== Step 2: CALL pr_apply_annual_raises (whole hospital) ===';
    CALL pr_apply_annual_raises(NULL, CURRENT_DATE, v_raised, v_skipped, v_cost);

    IF v_raised = 0 THEN
        RAISE NOTICE 'No raises were given in this run';
    ELSE
        RAISE NOTICE 'Done: % employees raised, % skipped, yearly cost %, average % per employee',
                     v_raised, v_skipped, v_cost, ROUND(v_cost / v_raised, 2);
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Main program 2 failed: % [%]', SQLERRM, SQLSTATE;
        RAISE;   -- undo everything
END;
$$;


-- ---------------------------------------------------------------------
-- AFTER
-- ---------------------------------------------------------------------
SELECT (SELECT COUNT(*) FROM salary_audit)                                 AS audit_rows,
       (SELECT COUNT(*) FROM contract WHERE last_raise_on IS NOT NULL)     AS raised_contracts,
       (SELECT SUM(salary) FROM contract WHERE end_date IS NULL)           AS monthly_payroll,
       (SELECT SUM(budget) FROM department)                                AS total_budget;

SELECT c.employee_id, e.full_name, c.contract_id, c.salary, c.last_raise_on
FROM contract c
JOIN employee e ON e.employee_id = c.employee_id
WHERE c.end_date IS NULL
  AND c.employee_id IN (1, 4, 14, 33, 5001, 5002)
ORDER BY c.employee_id;

-- the audit rows written by the trigger for the same employees
SELECT audit_id, contract_id, employee_id, old_salary, new_salary, change_pct, changed_at, changed_by
FROM salary_audit
WHERE employee_id IN (1, 4, 14, 33, 5001, 5002)
ORDER BY employee_id;
