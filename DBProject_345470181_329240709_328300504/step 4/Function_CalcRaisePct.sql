-- =====================================================================
-- Function_CalcRaisePct.sql  -  Hospital HR, Stage D
-- FUNCTION 1: fn_calc_raise_pct(employee_id, as_of_date)
--
-- Calculates the annual raise (in percent) an employee deserves, based on
-- data from BOTH systems of the integrated database:
--   * HR:  seniority (hire date), certifications, night shifts in the
--          last year, full-time / part-time, the current contract.
--   * Lab: for lab technicians - the number of tests they handled,
--          compared with the average of all lab technicians (read live
--          from the lab database through the foreign tables).
--
-- Rules:
--   base by seniority:  < 2 years 1.5% | < 5 years 2.5% | < 10 years 3.5% | else 4.5%
--   certifications:     never expires +0.75% | still valid +0.5% | expired -0.25%
--   night shifts:       +0.1% for every night shift in the last year (max +1%)
--   part-time:          the result * 0.8
--   lab technician:     +1% if the technician handled at least the average number of tests
--   no raise (0) if the contract was already raised in the last 12 months
--   the result is limited to the range 0% .. 8%
--
-- Errors (raised to the caller):
--   employee does not exist            -> SQLSTATE P0002 (no_data_found)
--   employee has no open contract      -> SQLSTATE P0002 (no_data_found)
--
-- Programming elements: implicit cursor (SELECT INTO STRICT, FOUND),
-- explicit cursor with a parameter (OPEN / FETCH / CLOSE), FOR loop over a
-- query, %ROWTYPE and RECORD variables, IF / ELSIF / CASE, exceptions.
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_calc_raise_pct(p_employee_id INT,
                                             p_as_of       DATE DEFAULT CURRENT_DATE)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_emp          RECORD;                 -- employee + position
    v_contract     contract%ROWTYPE;       -- the open contract
    v_cert         RECORD;                 -- one row of the explicit cursor
    v_shift        RECORD;
    v_lab          RECORD;                 -- lab workload (foreign data)
    v_years        INT;
    v_pct          NUMERIC := 0;
    v_cert_pct     NUMERIC := 0;
    v_night_shifts INT     := 0;

    -- explicit cursor with a parameter: the certifications of one employee
    cur_certs CURSOR (p_emp INT) FOR
        SELECT c.name, ec.issued_on, ec.expired_on
        FROM employee_certification ec
        JOIN certification c ON c.certification_id = ec.certification_id
        WHERE ec.employee_id = p_emp;
BEGIN
    -- 1. The employee (implicit cursor; STRICT -> exactly one row or an error)
    BEGIN
        SELECT e.employee_id, e.full_name, e.hire_date, p.title, p.pay_grade
          INTO STRICT v_emp
          FROM employee e
          JOIN position p ON p.position_id = e.position_id
         WHERE e.employee_id = p_employee_id;
    EXCEPTION
        WHEN no_data_found THEN
            RAISE EXCEPTION 'Employee % does not exist', p_employee_id
                  USING ERRCODE = 'no_data_found';
    END;

    -- 2. The open contract (implicit cursor + FOUND)
    SELECT * INTO v_contract
      FROM contract
     WHERE employee_id = p_employee_id
       AND end_date IS NULL
     ORDER BY start_date DESC
     LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee % (%) has no open contract', p_employee_id, v_emp.full_name
              USING ERRCODE = 'no_data_found';
    END IF;

    -- 3. Already raised in the last 12 months -> no raise
    IF v_contract.last_raise_on IS NOT NULL
       AND v_contract.last_raise_on > p_as_of - INTERVAL '12 months' THEN
        RETURN 0;
    END IF;

    -- 4. Base by seniority
    v_years := EXTRACT(YEAR FROM age(p_as_of, v_emp.hire_date));
    v_pct := CASE
                 WHEN v_years < 2  THEN 1.5
                 WHEN v_years < 5  THEN 2.5
                 WHEN v_years < 10 THEN 3.5
                 ELSE 4.5
             END;

    -- 5. Certifications - explicit cursor, loop over its rows
    OPEN cur_certs(p_employee_id);
    LOOP
        FETCH cur_certs INTO v_cert;
        EXIT WHEN NOT FOUND;

        IF v_cert.issued_on > p_as_of THEN
            CONTINUE;                              -- not issued yet at that date
        ELSIF v_cert.expired_on IS NULL THEN
            v_cert_pct := v_cert_pct + 0.75;       -- never expires
        ELSIF v_cert.expired_on >= p_as_of THEN
            v_cert_pct := v_cert_pct + 0.5;        -- still valid
        ELSE
            v_cert_pct := v_cert_pct - 0.25;       -- expired, needs renewal
        END IF;
    END LOOP;
    CLOSE cur_certs;
    v_pct := v_pct + v_cert_pct;

    -- 6. Night shifts in the last year - FOR loop over a query (implicit cursor)
    FOR v_shift IN
        SELECT s.shift_name
        FROM employee_shift es
        JOIN shift s ON s.shift_id = es.shift_id
        WHERE es.employee_id = p_employee_id
          AND es.work_date >  p_as_of - INTERVAL '1 year'
          AND es.work_date <= p_as_of
    LOOP
        IF v_shift.shift_name LIKE 'Night%' THEN
            v_night_shifts := v_night_shifts + 1;
        END IF;
    END LOOP;
    v_pct := v_pct + LEAST(v_night_shifts * 0.1, 1.0);

    -- 7. Part-time employees get 80%
    IF EXISTS (SELECT 1 FROM parttime_employee WHERE employee_id = p_employee_id) THEN
        v_pct := v_pct * 0.8;
    END IF;

    -- 8. Lab technicians: workload from the lab system (foreign tables).
    --    The number of tests the technician handled is compared with the
    --    average of all lab technicians. Both queries are sent to the lab
    --    server as one remote query each (postgres_fdw push-down).
    SELECT lt.technician_id INTO v_lab
      FROM employee_lab_technician lt
     WHERE lt.employee_id = p_employee_id;

    IF FOUND THEN
        SELECT (SELECT COUNT(*)
                  FROM lab.lab_order o
                  JOIN lab.contains c ON c.order_id = o.order_id
                 WHERE o.technician_id = v_lab.technician_id)           AS my_tests,
               (SELECT COUNT(*) FROM lab.contains)::NUMERIC
             / NULLIF((SELECT COUNT(*) FROM lab.lab_technician), 0)    AS avg_tests
          INTO v_lab;

        IF v_lab.my_tests >= v_lab.avg_tests THEN
            v_pct := v_pct + 1.0;
        END IF;
    END IF;

    -- 9. Limit to 0% .. 8%
    RETURN ROUND(GREATEST(0, LEAST(v_pct, 8.0)), 2);
END;
$$;
