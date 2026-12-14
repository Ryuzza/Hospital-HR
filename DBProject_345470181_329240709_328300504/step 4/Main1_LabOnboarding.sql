-- =====================================================================
-- Main1_LabOnboarding.sql  -  Hospital HR, Stage D
-- MAIN PROGRAM 1: onboarding the lab technicians + staffing report
--
-- Calls:
--   PROCEDURE pr_onboard_lab_technicians  - completes the employment
--             details (full-time / part-time + first contract) of the lab
--             technicians that were linked in Stage C;
--   FUNCTION  fn_lab_staffing_report      - returns a REF CURSOR with the
--             staffing report of one specialty; the program reads it with
--             FETCH in a loop and prints the first 10 rows.
--
-- The file has three parts: the state BEFORE, the main program (DO block),
-- and the state AFTER - so the change in the database can be seen.
-- =====================================================================


-- ---------------------------------------------------------------------
-- BEFORE
-- ---------------------------------------------------------------------
SELECT COUNT(*)                                          AS technicians,
       COUNT(*) FILTER (WHERE lt.onboarded_on IS NULL)    AS not_onboarded,
       COUNT(f.employee_id)                               AS fulltime,
       COUNT(pt.employee_id)                              AS parttime,
       (SELECT COUNT(*) FROM contract c
         WHERE c.employee_id IN (SELECT employee_id FROM employee_lab_technician)) AS contracts,
       (SELECT budget FROM department WHERE department_type = 'Laboratory')      AS lab_budget
FROM employee_lab_technician lt
LEFT JOIN fulltime_employee f  ON f.employee_id  = lt.employee_id
LEFT JOIN parttime_employee pt ON pt.employee_id = lt.employee_id;


-- ---------------------------------------------------------------------
-- MAIN PROGRAM
-- ---------------------------------------------------------------------
DO $$
DECLARE
    v_fulltime INT := 0;
    v_parttime INT := 0;
    v_skipped  INT := 0;
    v_failed   INT := 0;
    v_cur      REFCURSOR;
    v_row      RECORD;
    v_count    INT := 0;
BEGIN
    RAISE NOTICE '=== Step 1: CALL pr_onboard_lab_technicians ===';
    CALL pr_onboard_lab_technicians(CURRENT_DATE, v_fulltime, v_parttime, v_skipped, v_failed);

    IF v_fulltime + v_parttime = 0 THEN
        RAISE NOTICE 'No technician was onboarded in this run';
    ELSE
        RAISE NOTICE 'Result: % full-time + % part-time = % technicians onboarded',
                     v_fulltime, v_parttime, v_fulltime + v_parttime;
    END IF;

    RAISE NOTICE '=== Step 2: fn_lab_staffing_report(''Hematology'', ''workload'') ===';
    v_cur := fn_lab_staffing_report('Hematology', 'workload');

    LOOP
        FETCH v_cur INTO v_row;
        EXIT WHEN NOT FOUND OR v_count >= 10;
        v_count := v_count + 1;
        RAISE NOTICE '%. % (emp %) | % % h | salary % | orders % (open %) | tests % | index %',
                     v_count, v_row.full_name, v_row.employee_id,
                     v_row.employment_type, v_row.weekly_hours, v_row.current_salary,
                     v_row.total_orders, v_row.open_orders,
                     v_row.tests_in_orders, v_row.workload_index;
    END LOOP;
    CLOSE v_cur;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Main program 1 failed: % [%]', SQLERRM, SQLSTATE;
        RAISE;   -- undo everything
END;
$$;


-- ---------------------------------------------------------------------
-- AFTER
-- ---------------------------------------------------------------------
SELECT COUNT(*)                                          AS technicians,
       COUNT(*) FILTER (WHERE lt.onboarded_on IS NULL)    AS not_onboarded,
       COUNT(f.employee_id)                               AS fulltime,
       COUNT(pt.employee_id)                              AS parttime,
       (SELECT COUNT(*) FROM contract c
         WHERE c.employee_id IN (SELECT employee_id FROM employee_lab_technician)) AS contracts,
       (SELECT budget FROM department WHERE department_type = 'Laboratory')      AS lab_budget
FROM employee_lab_technician lt
LEFT JOIN fulltime_employee f  ON f.employee_id  = lt.employee_id
LEFT JOIN parttime_employee pt ON pt.employee_id = lt.employee_id;

-- a few of the new rows
SELECT lt.employee_id, e.full_name, lt.onboarded_on,
       CASE WHEN f.employee_id IS NOT NULL THEN 'Full-time' ELSE 'Part-time' END AS type,
       f.annual_leave_days, f.pension_plan, pt.hourly_rate, pt.max_weekly_hours,
       c.contract_id, c.start_date, c.salary
FROM employee_lab_technician lt
JOIN employee e                ON e.employee_id  = lt.employee_id
JOIN contract c                ON c.employee_id  = lt.employee_id
LEFT JOIN fulltime_employee f  ON f.employee_id  = lt.employee_id
LEFT JOIN parttime_employee pt ON pt.employee_id = lt.employee_id
ORDER BY lt.employee_id
LIMIT 6;
