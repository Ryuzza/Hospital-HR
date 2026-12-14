-- =====================================================================
-- Function_LabStaffingReport.sql  -  Hospital HR, Stage D
-- FUNCTION 2: fn_lab_staffing_report(specialty, order_by, cursor_name)
--             RETURNS REFCURSOR
--
-- A staffing report of the laboratory for HR: one row per lab technician
-- with the HR side (employment type, weekly hours, current salary) and
-- the lab side (orders, open orders, tests and a workload index =
-- the technician's tests / the average of the specialty).
-- The function does not return the rows themselves: it opens a cursor
-- and returns it (REF CURSOR). The caller reads it with FETCH.
--
-- Parameters:
--   p_specialty  - one lab specialty, or NULL for all of them
--   p_order_by   - 'workload' (default) | 'salary' | 'name'
--   p_cursor     - the name of the returned cursor (default 'lab_staff_cur')
--
-- Errors:
--   unknown order_by   -> SQLSTATE 22023 (invalid_parameter_value)
--   unknown specialty  -> SQLSTATE P0002 (no_data_found)
--
-- Programming elements: REF CURSOR (OPEN ... FOR EXECUTE), implicit
-- cursor (PERFORM + FOUND), FOR loop over a query with a RECORD,
-- CASE / IF, exceptions.
--
-- Usage (inside one transaction, the cursor lives until COMMIT):
--   BEGIN;
--   SELECT fn_lab_staffing_report('Hematology', 'salary');
--   FETCH 10 FROM lab_staff_cur;
--   COMMIT;
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_lab_staffing_report(p_specialty VARCHAR   DEFAULT NULL,
                                                  p_order_by  VARCHAR   DEFAULT 'workload',
                                                  p_cursor    REFCURSOR DEFAULT 'lab_staff_cur')
RETURNS REFCURSOR
LANGUAGE plpgsql
AS $$
DECLARE
    v_order   TEXT;
    v_summary RECORD;
BEGIN
    -- 1. Check the sort option (CASE gives the ORDER BY clause)
    v_order := CASE lower(p_order_by)
                   WHEN 'workload' THEN 'workload_index DESC, open_orders DESC'
                   WHEN 'salary'   THEN 'current_salary DESC NULLS LAST'
                   WHEN 'name'     THEN 'full_name'
                   ELSE NULL
               END;

    IF v_order IS NULL THEN
        RAISE EXCEPTION 'Unknown sort option "%": use workload, salary or name', p_order_by
              USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- 2. Check the specialty against the lab system (implicit cursor + FOUND)
    IF p_specialty IS NOT NULL THEN
        PERFORM 1 FROM lab.lab_technician WHERE specialty = p_specialty LIMIT 1;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Specialty "%" does not exist in the lab system', p_specialty
                  USING ERRCODE = 'no_data_found';
        END IF;
    END IF;

    -- 3. A short summary as messages: technicians per employment type
    FOR v_summary IN
        SELECT CASE
                   WHEN f.employee_id  IS NOT NULL THEN 'Full-time'
                   WHEN pt.employee_id IS NOT NULL THEN 'Part-time'
                   ELSE 'Not onboarded'
               END       AS employment_type,
               COUNT(*)  AS technicians
        FROM employee_lab_technician lt
        JOIN employee e                ON e.employee_id  = lt.employee_id
        JOIN position p                ON p.position_id  = e.position_id
        LEFT JOIN fulltime_employee f  ON f.employee_id  = lt.employee_id
        LEFT JOIN parttime_employee pt ON pt.employee_id = lt.employee_id
        WHERE p_specialty IS NULL OR p.title = 'Lab Technician - ' || p_specialty
        GROUP BY 1
        ORDER BY 1
    LOOP
        RAISE NOTICE '% technicians: %', v_summary.employment_type, v_summary.technicians;
    END LOOP;

    -- 4. Open the REF CURSOR (dynamic SQL, because ORDER BY changes)
    OPEN p_cursor FOR EXECUTE format($q$
        SELECT employee_id, full_name, specialty, employment_type, weekly_hours,
               current_salary, total_orders, open_orders, tests_in_orders, workload_index
        FROM (SELECT s.employee_id,
                     s.full_name,
                     s.specialty,
                     CASE
                         WHEN f.employee_id  IS NOT NULL THEN 'Full-time'
                         WHEN pt.employee_id IS NOT NULL THEN 'Part-time'
                         ELSE 'Not onboarded'
                     END                                            AS employment_type,
                     CASE
                         WHEN f.employee_id  IS NOT NULL THEN 40
                         ELSE pt.max_weekly_hours
                     END                                            AS weekly_hours,
                     c.salary                                       AS current_salary,
                     s.total_orders,
                     s.open_orders,
                     s.tests_in_orders,
                     ROUND(s.tests_in_orders
                           / AVG(s.tests_in_orders) OVER (PARTITION BY s.specialty), 3)
                                                                    AS workload_index
              FROM v_hr_lab_staff s
              LEFT JOIN fulltime_employee f  ON f.employee_id  = s.employee_id
              LEFT JOIN parttime_employee pt ON pt.employee_id = s.employee_id
              LEFT JOIN contract c           ON c.employee_id  = s.employee_id
                                            AND c.end_date IS NULL
              WHERE $1 IS NULL OR s.specialty = $1) r
        ORDER BY %s
    $q$, v_order)
    USING p_specialty;

    RETURN p_cursor;
END;
$$;
