-- =====================================================================
-- Trigger_EmployeeShiftCheck.sql  -  Hospital HR, Stage D
-- TRIGGER 2 (INSERT and UPDATE): trg_employee_shift_check
--   BEFORE INSERT OR UPDATE ON employee_shift, FOR EACH ROW
--
-- Rules for putting an employee on a shift:
--   1. not before the employee's hire date;
--   2. the employee must have a contract that is active on the work date;
--   3. no two shifts of the same employee may overlap on the same day;
--   4. a PART-TIME employee may not work more hours in that week
--      (Monday-Sunday) than the max_weekly_hours of the contract terms.
-- Uses the helper function fn_shift_minutes (Helper_ShiftMinutes.sql).
-- On UPDATE the row's old version is not counted.
--
-- Programming elements: trigger function (NEW / OLD / TG_OP), implicit
-- cursor (SELECT INTO STRICT), %ROWTYPE and RECORD, FOR loop over a query,
-- IF, exceptions (no_data_found -> own error message).
-- =====================================================================

CREATE OR REPLACE FUNCTION trg_fn_employee_shift_check()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_emp          RECORD;
    v_shift        shift%ROWTYPE;
    v_other        RECORD;
    v_new_start    INT;
    v_new_len      INT;
    v_other_start  INT;
    v_other_len    INT;
    v_week_minutes INT := 0;
BEGIN
    -- the employee (with the part-time limit, NULL for others) and the shift
    BEGIN
        SELECT e.employee_id, e.full_name, e.hire_date, pt.max_weekly_hours
          INTO STRICT v_emp
          FROM employee e
          LEFT JOIN parttime_employee pt ON pt.employee_id = e.employee_id
         WHERE e.employee_id = NEW.employee_id;

        SELECT * INTO STRICT v_shift FROM shift WHERE shift_id = NEW.shift_id;
    EXCEPTION
        WHEN no_data_found THEN
            RAISE EXCEPTION 'Employee % or shift % does not exist', NEW.employee_id, NEW.shift_id
                  USING ERRCODE = 'foreign_key_violation';
    END;

    -- rule 1: not before the hire date
    IF NEW.work_date < v_emp.hire_date THEN
        RAISE EXCEPTION 'Employee % (%) was hired on % - cannot work on %',
              v_emp.employee_id, v_emp.full_name, v_emp.hire_date, NEW.work_date
              USING ERRCODE = 'check_violation';
    END IF;

    -- rule 2: an active contract on the work date
    IF NOT EXISTS (SELECT 1 FROM contract c
                   WHERE c.employee_id = NEW.employee_id
                     AND c.start_date <= NEW.work_date
                     AND (c.end_date IS NULL OR c.end_date >= NEW.work_date)) THEN
        RAISE EXCEPTION 'Employee % (%) has no active contract on %',
              v_emp.employee_id, v_emp.full_name, NEW.work_date
              USING ERRCODE = 'check_violation';
    END IF;

    v_new_start := split_part(v_shift.start_time, ':', 1)::INT * 60
                 + split_part(v_shift.start_time, ':', 2)::INT;
    v_new_len   := fn_shift_minutes(v_shift.start_time, v_shift.end_time);

    -- rules 3 + 4: the employee's other shifts in the same week
    FOR v_other IN
        SELECT es.work_date, s.shift_id, s.shift_name, s.start_time, s.end_time
        FROM employee_shift es
        JOIN shift s ON s.shift_id = es.shift_id
        WHERE es.employee_id = NEW.employee_id
          AND date_trunc('week', es.work_date) = date_trunc('week', NEW.work_date)
          AND NOT (TG_OP = 'UPDATE'
                   AND es.employee_id = OLD.employee_id
                   AND es.work_date   = OLD.work_date
                   AND es.shift_id    = OLD.shift_id)
    LOOP
        v_other_len    := fn_shift_minutes(v_other.start_time, v_other.end_time);
        v_week_minutes := v_week_minutes + v_other_len;

        IF v_other.work_date = NEW.work_date THEN
            v_other_start := split_part(v_other.start_time, ':', 1)::INT * 60
                           + split_part(v_other.start_time, ':', 2)::INT;
            -- two intervals overlap if each one starts before the other ends
            IF v_new_start < v_other_start + v_other_len
               AND v_other_start < v_new_start + v_new_len THEN
                RAISE EXCEPTION 'Shift "%" (%-%) overlaps shift "%" (%-%) of employee % on %',
                      v_shift.shift_name, v_shift.start_time, v_shift.end_time,
                      v_other.shift_name, v_other.start_time, v_other.end_time,
                      NEW.employee_id, NEW.work_date
                      USING ERRCODE = 'check_violation';
            END IF;
        END IF;
    END LOOP;

    IF v_emp.max_weekly_hours IS NOT NULL
       AND v_week_minutes + v_new_len > v_emp.max_weekly_hours * 60 THEN
        RAISE EXCEPTION 'Part-time employee % (%) would work % hours in the week of % - the limit is % hours',
              v_emp.employee_id, v_emp.full_name,
              ROUND((v_week_minutes + v_new_len) / 60.0, 1),
              date_trunc('week', NEW.work_date)::DATE, v_emp.max_weekly_hours
              USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_employee_shift_check ON employee_shift;

CREATE TRIGGER trg_employee_shift_check
    BEFORE INSERT OR UPDATE ON employee_shift
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_employee_shift_check();
