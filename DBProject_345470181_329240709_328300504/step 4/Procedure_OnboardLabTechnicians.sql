-- =====================================================================
-- Procedure_OnboardLabTechnicians.sql  -  Hospital HR, Stage D
-- PROCEDURE 1: pr_onboard_lab_technicians(effective_date,
--                  INOUT fulltime, INOUT parttime, INOUT skipped, INOUT failed)
--
-- In Stage C the 500 lab technicians became HR employees, but HR did not
-- know their employment type or salary (a known limitation of Stage C).
-- This procedure completes their employment details, based on their
-- workload in the lab system (read live through the foreign tables):
--
--   workload ratio = tests the technician handled / average of the specialty
--   ratio >= 1.00  -> FULL-TIME: annual leave 18 days + 1 per year of
--                     seniority (max 28); the most common pension plan;
--                     salary = average current salary of the same pay grade
--   ratio <  1.00  -> PART-TIME: weekly hours by ratio (>= 0.97: 32 h,
--                     >= 0.93: 24 h, else 16 h); hourly rate = average of the
--                     part-time employees of the same pay grade;
--                     salary = rate * weekly hours * 4.33 weeks
--   inactive in the lab -> skipped
--
-- For every technician it inserts a FULLTIME_EMPLOYEE or PARTTIME_EMPLOYEE
-- row and a first CONTRACT (from the hire date, open-ended), and marks the
-- link row as onboarded. At the end the Laboratory department's budget is
-- increased by the yearly cost of the new contracts (+10% reserve).
--
-- Every technician is handled in its own sub-block: an error (e.g. the
-- technician already has an employment type) undoes only that technician
-- and is reported; the others continue.
--
-- Programming elements: explicit cursor (OPEN / FETCH / CLOSE), implicit
-- cursors (SELECT INTO STRICT, FOUND, GET DIAGNOSTICS ROW_COUNT), RECORD
-- variables, LOOP, IF / ELSIF / CASE, DML (INSERT x3, UPDATE x2),
-- exceptions (unique_violation, too_many_rows, OTHERS).
-- =====================================================================

CREATE OR REPLACE PROCEDURE pr_onboard_lab_technicians(
        p_effective DATE DEFAULT CURRENT_DATE,
        INOUT p_fulltime INT DEFAULT 0,
        INOUT p_parttime INT DEFAULT 0,
        INOUT p_skipped  INT DEFAULT 0,
        INOUT p_failed   INT DEFAULT 0)
LANGUAGE plpgsql
AS $$
DECLARE
    v_lab_dept     department.department_id%TYPE;
    v_pension      fulltime_employee.pension_plan%TYPE;
    v_tech         RECORD;
    v_ratio        NUMERIC;
    v_years        INT;
    v_hours        INT;
    v_rate         NUMERIC(6,2);
    v_salary       NUMERIC(10,2);
    v_contract_id  contract.contract_id%TYPE;
    v_yearly_cost  NUMERIC := 0;
    v_rows         INT;

    -- explicit cursor: technicians that were not onboarded yet, with their
    -- lab workload. The average is computed over ALL the technicians of the
    -- specialty (inner query), before the filter.
    cur_tech CURSOR FOR
        SELECT lt.employee_id, lt.technician_id, e.full_name, e.hire_date,
               p.pay_grade, w.specialty, w.tests_in_orders, w.avg_tests, t.active
        FROM employee_lab_technician lt
        JOIN employee e  ON e.employee_id = lt.employee_id
        JOIN position p  ON p.position_id = e.position_id
        JOIN (SELECT s.employee_id, s.specialty, s.tests_in_orders,
                     AVG(s.tests_in_orders) OVER (PARTITION BY s.specialty) AS avg_tests
              FROM v_hr_lab_staff s) w ON w.employee_id = lt.employee_id
        JOIN lab.lab_technician t ON t.technician_id = lt.technician_id
        WHERE lt.onboarded_on IS NULL
        ORDER BY lt.employee_id;
BEGIN
    -- 1. Nothing to do?
    IF NOT EXISTS (SELECT 1 FROM employee_lab_technician WHERE onboarded_on IS NULL) THEN
        RAISE NOTICE 'All lab technicians are already onboarded - nothing to do';
        RETURN;
    END IF;

    -- 2. The Laboratory department (implicit cursor; must be exactly one)
    BEGIN
        SELECT department_id INTO STRICT v_lab_dept
          FROM department
         WHERE department_type = 'Laboratory';
    EXCEPTION
        WHEN no_data_found THEN
            RAISE EXCEPTION 'There is no Laboratory department - run Stage C first';
        WHEN too_many_rows THEN
            RAISE EXCEPTION 'More than one Laboratory department - fix the data first';
    END;

    -- 3. The most common pension plan of the full-time employees
    SELECT pension_plan INTO v_pension
      FROM fulltime_employee
     GROUP BY pension_plan
     ORDER BY COUNT(*) DESC, pension_plan
     LIMIT 1;
    v_pension := COALESCE(v_pension, 'Migdal');

    -- 4. The technicians, one by one
    OPEN cur_tech;
    LOOP
        FETCH cur_tech INTO v_tech;
        EXIT WHEN NOT FOUND;

        IF v_tech.active <> 1 THEN
            p_skipped := p_skipped + 1;
            RAISE NOTICE 'Technician % (employee %) is inactive in the lab - skipped',
                         v_tech.technician_id, v_tech.employee_id;
            CONTINUE;
        END IF;

        BEGIN  -- sub-block: an error undoes only this technician
            v_ratio := v_tech.tests_in_orders / NULLIF(v_tech.avg_tests, 0);
            v_years := EXTRACT(YEAR FROM age(p_effective, v_tech.hire_date));

            IF v_ratio >= 1.0 THEN
                -- FULL-TIME
                INSERT INTO fulltime_employee (annual_leave_days, pension_plan, employee_id)
                VALUES (LEAST(18 + v_years, 28), v_pension, v_tech.employee_id);

                SELECT ROUND(AVG(c.salary), 2) INTO v_salary
                  FROM contract c
                  JOIN employee e ON e.employee_id = c.employee_id
                  JOIN position p ON p.position_id = e.position_id
                 WHERE c.end_date IS NULL
                   AND p.pay_grade = v_tech.pay_grade
                   AND EXISTS (SELECT 1 FROM fulltime_employee f
                               WHERE f.employee_id = e.employee_id);
                v_salary := COALESCE(v_salary, 12000);
                p_fulltime := p_fulltime + 1;
            ELSE
                -- PART-TIME
                v_hours := CASE
                               WHEN v_ratio >= 0.97 THEN 32
                               WHEN v_ratio >= 0.93 THEN 24
                               ELSE 16
                           END;

                SELECT ROUND(AVG(pt.hourly_rate), 2) INTO v_rate
                  FROM parttime_employee pt
                  JOIN employee e ON e.employee_id = pt.employee_id
                  JOIN position p ON p.position_id = e.position_id
                 WHERE p.pay_grade = v_tech.pay_grade;
                v_rate := COALESCE(v_rate, 60);

                INSERT INTO parttime_employee (hourly_rate, max_weekly_hours, employee_id)
                VALUES (v_rate, v_hours, v_tech.employee_id);

                v_salary := ROUND(v_rate * v_hours * 4.33, 2);
                p_parttime := p_parttime + 1;
            END IF;

            -- first contract: from the hire date, open-ended (id from the sequence)
            INSERT INTO contract (start_date, salary, end_date, employee_id)
            VALUES (v_tech.hire_date, v_salary, NULL, v_tech.employee_id)
            RETURNING contract_id INTO v_contract_id;

            UPDATE employee_lab_technician
               SET onboarded_on = p_effective
             WHERE employee_id = v_tech.employee_id;

            v_yearly_cost := v_yearly_cost + v_salary * 12;

        EXCEPTION
            WHEN unique_violation THEN
                p_failed := p_failed + 1;
                RAISE NOTICE 'Employee % (%) already has an employment type or contract - not changed',
                             v_tech.employee_id, v_tech.full_name;
            WHEN OTHERS THEN
                p_failed := p_failed + 1;
                RAISE NOTICE 'Employee % (%) failed: % [%]',
                             v_tech.employee_id, v_tech.full_name, SQLERRM, SQLSTATE;
        END;
    END LOOP;
    CLOSE cur_tech;

    -- 5. Budget for the new contracts (+10% reserve)
    UPDATE department
       SET budget = budget + ROUND(v_yearly_cost * 1.10, 2)
     WHERE department_id = v_lab_dept;
    GET DIAGNOSTICS v_rows = ROW_COUNT;

    RAISE NOTICE 'Onboarded: % full-time, % part-time; skipped %, failed %',
                 p_fulltime, p_parttime, p_skipped, p_failed;
    RAISE NOTICE 'Laboratory budget raised by % (% department row updated)',
                 ROUND(v_yearly_cost * 1.10, 2), v_rows;
END;
$$;
