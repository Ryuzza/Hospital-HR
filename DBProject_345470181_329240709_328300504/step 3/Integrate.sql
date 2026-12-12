-- =====================================================================
-- Integrate.sql  -  Hospital HR, Stage C
-- Integration method B: FOREIGN TABLES + LINK TABLES.
--
-- Our system  : Hospital HR   (database hospital_hr)  - LOCAL side
-- Received    : Hospital Lab  (database hospital)     - REMOTE side
--
-- Both databases stay separate. The lab data is NOT copied: HR reads it
-- live through postgres_fdw foreign tables (schema "lab"). The two
-- systems are connected by LINK TABLES that live in the HR database.
-- No existing table is dropped or re-created; existing tables are only
-- changed with ALTER TABLE.
--
-- Run ONCE on the HR database, after LabReadOnlyUser.sql was run on the
-- lab database. Replace REPLACE_WITH_LAB_READER_PASSWORD in a local copy
-- (do not commit the real password).
-- =====================================================================

BEGIN;

-- =====================================================================
-- Part 1: connection to the lab database (foreign server + user mapping)
-- =====================================================================
CREATE EXTENSION IF NOT EXISTS postgres_fdw;

-- host = the lab server's name on the Docker network (docker-compose.stage3.yml).
-- updatable 'false': HR may only read the lab tables, never change them.
CREATE SERVER lab_server
    FOREIGN DATA WRAPPER postgres_fdw
    OPTIONS (host 'lab_db', port '5432', dbname 'hospital', updatable 'false');

CREATE USER MAPPING FOR CURRENT_USER
    SERVER lab_server
    OPTIONS (user 'lab_reader', password 'REPLACE_WITH_LAB_READER_PASSWORD');


-- =====================================================================
-- Part 2: the lab tables as FOREIGN TABLES
-- A separate schema "lab" keeps the names apart from our own tables.
-- Only the table definitions are created here; the rows stay in the lab DB.
-- =====================================================================
CREATE SCHEMA lab;

IMPORT FOREIGN SCHEMA public
    LIMIT TO (patient, lab_technician, lab_order, lab_test, contains)
    FROM SERVER lab_server
    INTO lab;


-- =====================================================================
-- Part 3: ALTER an existing HR table
-- In the integrated ERD a department can be administrative (all 500
-- existing HR departments), clinical (sends lab orders), or the
-- laboratory itself. The type is a new attribute of DEPARTMENT.
-- Existing rows get the default 'Administrative'.
-- =====================================================================
ALTER TABLE department
    ADD COLUMN department_type VARCHAR(20) NOT NULL DEFAULT 'Administrative';

ALTER TABLE department
    ADD CONSTRAINT chk_department_type
    CHECK (department_type IN ('Administrative', 'Clinical', 'Laboratory'));


-- =====================================================================
-- Part 4: LINK TABLES (the integration relationships)
-- =====================================================================

-- 4a. EMPLOYEE (HR) 1:1 LAB_TECHNICIAN (lab) - relationship "works_as".
-- Every lab technician is a hospital employee. employee_id is the primary
-- key (an employee is at most one technician) and technician_id is UNIQUE
-- (a technician is exactly one employee).
-- PostgreSQL cannot create a FOREIGN KEY to a table in another database,
-- so the remote side is checked by the trigger below.
CREATE TABLE employee_lab_technician
(
    employee_id   INT  NOT NULL,
    technician_id INT  NOT NULL,
    linked_on     DATE NOT NULL DEFAULT CURRENT_DATE,
    PRIMARY KEY (employee_id),
    UNIQUE (technician_id),
    FOREIGN KEY (employee_id) REFERENCES employee(employee_id) ON DELETE CASCADE
);

-- 4b. DEPARTMENT (HR) 1:N LAB_ORDER (lab) - relationship "requests".
-- The lab stores the requesting department as free text
-- (lab_order.requested_department). This table translates each lab
-- department name to an HR department. Several lab names may point to
-- the same HR department, so department_id is not unique.
CREATE TABLE lab_department_map
(
    lab_department_name VARCHAR(100) NOT NULL,
    department_id       INT          NOT NULL,
    PRIMARY KEY (lab_department_name),
    FOREIGN KEY (department_id) REFERENCES department(department_id)
);

-- Trigger: replaces the missing cross-database foreign key for 4a.
-- The technician must exist in the lab, the lab must record the same
-- employee number for him, and the names in both systems must match.
CREATE OR REPLACE FUNCTION check_employee_lab_technician()
RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    lab_row RECORD;
    hr_name VARCHAR(100);
BEGIN
    SELECT employee_id, full_name
      INTO lab_row
      FROM lab.lab_technician
     WHERE technician_id = NEW.technician_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Lab technician % does not exist in the lab system', NEW.technician_id
              USING ERRCODE = 'foreign_key_violation';
    END IF;

    IF lab_row.employee_id IS DISTINCT FROM NEW.employee_id THEN
        RAISE EXCEPTION 'Lab technician % is recorded in the lab as employee %, not %',
              NEW.technician_id, lab_row.employee_id, NEW.employee_id
              USING ERRCODE = 'check_violation';
    END IF;

    SELECT full_name INTO hr_name FROM employee WHERE employee_id = NEW.employee_id;
    IF lower(btrim(hr_name)) IS DISTINCT FROM lower(btrim(lab_row.full_name)) THEN
        RAISE EXCEPTION 'Name mismatch: HR employee % is "%", lab technician % is "%"',
              NEW.employee_id, hr_name, NEW.technician_id, lab_row.full_name
              USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_check_employee_lab_technician
    BEFORE INSERT OR UPDATE ON employee_lab_technician
    FOR EACH ROW EXECUTE FUNCTION check_employee_lab_technician();


-- =====================================================================
-- Part 5: DATA - HR "onboards" what the lab already knows.
-- Every value below is read from the lab database through the foreign
-- tables; nothing is typed by hand except the defaults that are noted.
-- =====================================================================

-- 5a. New departments: the Laboratory, and one Clinical department for
--     every department name that appears in the lab orders.
--     location/budget are required in HR but unknown to the lab:
--     location = 'Main Hospital Building', budget = 0 (not allocated yet).
INSERT INTO department (department_id, name, location, budget, department_type)
SELECT (SELECT MAX(department_id) FROM department) + 1,
       'Laboratory', 'Main Hospital Building', 0, 'Laboratory';

INSERT INTO department (department_id, name, location, budget, department_type)
SELECT (SELECT MAX(department_id) FROM department) + ROW_NUMBER() OVER (ORDER BY d.name),
       d.name, 'Main Hospital Building', 0, 'Clinical'
FROM (SELECT DISTINCT requested_department AS name
      FROM lab.lab_order
      WHERE requested_department IS NOT NULL) d;

-- 5b. The lab department names -> HR departments.
INSERT INTO lab_department_map (lab_department_name, department_id)
SELECT d.name, d.department_id
FROM department d
WHERE d.department_type = 'Clinical';

-- 5c. New positions: one "Lab Technician" position per lab specialty.
--     pay_grade 6 = the grade of a professional (analyst-level) position in HR.
INSERT INTO position (position_id, title, pay_grade)
SELECT (SELECT MAX(position_id) FROM position) + ROW_NUMBER() OVER (ORDER BY s.specialty),
       'Lab Technician - ' || s.specialty, 6
FROM (SELECT DISTINCT specialty
      FROM lab.lab_technician
      WHERE specialty IS NOT NULL) s;

-- 5d. The lab technicians become HR employees.
--     employee_id = the employee number the lab already stores for them.
--     hire_date   = the date of their first lab order (the earliest date
--                   the lab shows them working).
--     email       = HR's pattern: first.last<employee_id>@hospital.co.il
INSERT INTO employee (employee_id, full_name, email, hire_date, position_id, department_id)
SELECT t.employee_id,
       t.full_name,
       lower(regexp_replace(btrim(t.full_name), '[^A-Za-z]+', '.', 'g'))
           || t.employee_id || '@hospital.co.il',
       COALESCE(first_order.first_day, CURRENT_DATE),
       p.position_id,
       (SELECT department_id FROM department WHERE department_type = 'Laboratory')
FROM lab.lab_technician t
JOIN position p ON p.title = 'Lab Technician - ' || t.specialty
LEFT JOIN (SELECT technician_id, MIN(ordered_at)::date AS first_day
           FROM lab.lab_order
           GROUP BY technician_id) first_order
       ON first_order.technician_id = t.technician_id
WHERE t.employee_id IS NOT NULL;

-- 5e. The link rows (each one is checked by the trigger).
INSERT INTO employee_lab_technician (employee_id, technician_id)
SELECT t.employee_id, t.technician_id
FROM lab.lab_technician t
WHERE t.employee_id IS NOT NULL;

COMMIT;


-- =====================================================================
-- Smoke check
-- =====================================================================
SELECT (SELECT COUNT(*) FROM employee)                AS hr_employees,
       (SELECT COUNT(*) FROM employee_lab_technician) AS linked_technicians,
       (SELECT COUNT(*) FROM lab_department_map)      AS mapped_lab_departments,
       (SELECT COUNT(*) FROM lab.lab_technician)      AS lab_technicians,
       (SELECT COUNT(*) FROM lab.lab_order)           AS lab_orders;
