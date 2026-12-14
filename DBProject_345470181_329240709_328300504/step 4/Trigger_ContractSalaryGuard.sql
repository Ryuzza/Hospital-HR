-- =====================================================================
-- Trigger_ContractSalaryGuard.sql  -  Hospital HR, Stage D
-- TRIGGER 1 (UPDATE): trg_contract_salary_guard
--   BEFORE UPDATE OF salary, end_date ON contract, FOR EACH ROW
--
-- Rules for changing a contract:
--   salary change:
--     * a contract that already ended cannot get a new salary;
--     * the salary cannot be reduced;
--     * a raise above 20% needs a manual approval -> rejected here;
--     * a valid change sets last_raise_on (if the UPDATE did not set it)
--       and is written to SALARY_AUDIT (old, new, %, when, who).
--   end_date change:
--     * the end date of a contract that already ended cannot be changed;
--     * a contract cannot end before the employee's last recorded shift.
-- A rejected change raises an error with SQLSTATE 23514 (check_violation),
-- which the procedure pr_apply_annual_raises catches.
--
-- Programming elements: trigger function (NEW / OLD / TG_OP), RECORD,
-- IF / ELSIF, DML (INSERT into SALARY_AUDIT), exceptions.
-- =====================================================================

CREATE OR REPLACE FUNCTION trg_fn_contract_salary_guard()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_pct        NUMERIC(6,2);
    v_last_shift DATE;
BEGIN
    -- ---------------- salary ----------------
    IF NEW.salary IS DISTINCT FROM OLD.salary THEN

        IF OLD.end_date IS NOT NULL AND OLD.end_date < CURRENT_DATE THEN
            RAISE EXCEPTION 'Contract % ended on %: the salary of a closed contract cannot be changed',
                  OLD.contract_id, OLD.end_date
                  USING ERRCODE = 'check_violation';
        ELSIF NEW.salary < OLD.salary THEN
            RAISE EXCEPTION 'Contract %: the salary cannot be reduced (% -> %)',
                  OLD.contract_id, OLD.salary, NEW.salary
                  USING ERRCODE = 'check_violation';
        END IF;

        v_pct := ROUND((NEW.salary - OLD.salary) / OLD.salary * 100, 2);

        IF v_pct > 20 THEN
            RAISE EXCEPTION 'Contract %: a raise of % is above the 20%% limit and needs a manual approval',
                  OLD.contract_id, v_pct || '%'
                  USING ERRCODE = 'check_violation';
        END IF;

        -- stamp the raise date if the UPDATE did not set it
        IF NEW.last_raise_on IS NOT DISTINCT FROM OLD.last_raise_on THEN
            NEW.last_raise_on := GREATEST(CURRENT_DATE, NEW.start_date);
        END IF;

        INSERT INTO salary_audit (contract_id, employee_id, old_salary, new_salary, change_pct)
        VALUES (OLD.contract_id, OLD.employee_id, OLD.salary, NEW.salary, v_pct);
    END IF;

    -- ---------------- end date ----------------
    IF NEW.end_date IS DISTINCT FROM OLD.end_date THEN

        IF OLD.end_date IS NOT NULL AND OLD.end_date < CURRENT_DATE THEN
            RAISE EXCEPTION 'Contract % already ended on %: its end date cannot be changed',
                  OLD.contract_id, OLD.end_date
                  USING ERRCODE = 'check_violation';
        END IF;

        IF NEW.end_date IS NOT NULL THEN
            SELECT MAX(work_date) INTO v_last_shift
              FROM employee_shift
             WHERE employee_id = NEW.employee_id
               AND work_date >= NEW.start_date;

            IF v_last_shift > NEW.end_date THEN
                RAISE EXCEPTION 'Contract % cannot end on %: the employee has a shift on %',
                      OLD.contract_id, NEW.end_date, v_last_shift
                      USING ERRCODE = 'check_violation';
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_contract_salary_guard ON contract;

CREATE TRIGGER trg_contract_salary_guard
    BEFORE UPDATE OF salary, end_date ON contract
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_contract_salary_guard();
