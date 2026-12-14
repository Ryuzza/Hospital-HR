-- =====================================================================
-- Procedure_ApplyAnnualRaises.sql  -  Hospital HR, Stage D
-- PROCEDURE 2: pr_apply_annual_raises(department_id, as_of_date,
--                  INOUT raised, INOUT skipped, INOUT total_cost)
--
-- Gives the annual raise to every employee with an open contract, in one
-- department or (department_id = NULL) in the whole hospital.
-- For every employee:
--   1. the raise in percent is calculated by fn_calc_raise_pct (function 1);
--      0% -> skipped (e.g. already raised in the last 12 months);
--   2. the yearly cost of the raise ((new - old salary) * 12) is checked
--      against the department's budget - not enough budget -> skipped;
--   3. the contract salary is updated (the trigger trg_contract_salary_guard
--      checks the change and writes it to SALARY_AUDIT), and the cost is
--      taken from the department's budget.
-- Every employee is handled in its own sub-block: an error (from the
-- function or from the trigger) undoes only this employee and is reported.
--
-- Programming elements: explicit cursor with a parameter, %ROWTYPE and
-- RECORD variables, LOOP / CONTINUE, IF, DML (UPDATE contract,
-- UPDATE department), GET DIAGNOSTICS, exceptions (no_data_found,
-- check_violation, OTHERS), calling a function.
-- =====================================================================

CREATE OR REPLACE PROCEDURE pr_apply_annual_raises(
        p_department_id INT  DEFAULT NULL,
        p_as_of         DATE DEFAULT CURRENT_DATE,
        INOUT p_raised     INT     DEFAULT 0,
        INOUT p_skipped    INT     DEFAULT 0,
        INOUT p_total_cost NUMERIC DEFAULT 0)
LANGUAGE plpgsql
AS $$
DECLARE
    v_dept        department%ROWTYPE;
    v_emp         RECORD;
    v_pct         NUMERIC;
    v_new_salary  NUMERIC(10,2);
    v_yearly_cost NUMERIC(12,2);
    v_budget      department.budget%TYPE;
    v_rows        INT;
    v_no_raise    INT := 0;
    v_no_budget   INT := 0;
    v_errors      INT := 0;

    -- explicit cursor with a parameter: employees with an open contract
    cur_emp CURSOR (p_dept INT) FOR
        SELECT e.employee_id, e.full_name, e.department_id,
               c.contract_id, c.salary
        FROM employee e
        JOIN contract c ON c.employee_id = e.employee_id
                       AND c.end_date IS NULL
        WHERE p_dept IS NULL OR e.department_id = p_dept
        ORDER BY e.department_id, e.employee_id;
BEGIN
    -- 1. Check the department (implicit cursor + FOUND)
    IF p_department_id IS NOT NULL THEN
        SELECT * INTO v_dept FROM department WHERE department_id = p_department_id;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Department % does not exist', p_department_id
                  USING ERRCODE = 'foreign_key_violation';
        END IF;
        RAISE NOTICE 'Annual raises for department % (%), as of %',
                     v_dept.department_id, v_dept.name, p_as_of;
    ELSE
        RAISE NOTICE 'Annual raises for the whole hospital, as of %', p_as_of;
    END IF;

    -- 2. The employees, one by one
    OPEN cur_emp(p_department_id);
    LOOP
        FETCH cur_emp INTO v_emp;
        EXIT WHEN NOT FOUND;

        BEGIN  -- sub-block: an error undoes only this employee
            v_pct := fn_calc_raise_pct(v_emp.employee_id, p_as_of);

            IF v_pct = 0 THEN
                v_no_raise := v_no_raise + 1;
                p_skipped  := p_skipped + 1;
                CONTINUE;
            END IF;

            v_new_salary  := ROUND(v_emp.salary * (1 + v_pct / 100), 2);
            v_yearly_cost := (v_new_salary - v_emp.salary) * 12;

            SELECT budget INTO v_budget
              FROM department
             WHERE department_id = v_emp.department_id;

            IF v_budget < v_yearly_cost THEN
                v_no_budget := v_no_budget + 1;
                p_skipped   := p_skipped + 1;
                RAISE NOTICE 'Employee % (%): raise of % costs % a year, department budget is only % - skipped',
                             v_emp.employee_id, v_emp.full_name, v_pct || '%', v_yearly_cost, v_budget;
                CONTINUE;
            END IF;

            -- the trigger trg_contract_salary_guard checks this change and audits it
            UPDATE contract
               SET salary        = v_new_salary,
                   last_raise_on = p_as_of
             WHERE contract_id = v_emp.contract_id;

            UPDATE department
               SET budget = budget - v_yearly_cost
             WHERE department_id = v_emp.department_id;
            GET DIAGNOSTICS v_rows = ROW_COUNT;

            IF v_rows = 1 THEN
                p_raised     := p_raised + 1;
                p_total_cost := p_total_cost + v_yearly_cost;
            END IF;

        EXCEPTION
            WHEN no_data_found THEN
                v_errors  := v_errors + 1;
                p_skipped := p_skipped + 1;
                RAISE NOTICE 'Employee % skipped: %', v_emp.employee_id, SQLERRM;
            WHEN check_violation THEN
                v_errors  := v_errors + 1;
                p_skipped := p_skipped + 1;
                RAISE NOTICE 'Employee % rejected by the contract rules: %', v_emp.employee_id, SQLERRM;
            WHEN OTHERS THEN
                v_errors  := v_errors + 1;
                p_skipped := p_skipped + 1;
                RAISE NOTICE 'Employee % failed: % [%]', v_emp.employee_id, SQLERRM, SQLSTATE;
        END;
    END LOOP;
    CLOSE cur_emp;

    RAISE NOTICE 'Raised: %, total yearly cost: %', p_raised, p_total_cost;
    RAISE NOTICE 'Skipped: % (no raise due: %, not enough budget: %, errors: %)',
                 p_skipped, v_no_raise, v_no_budget, v_errors;
END;
$$;
