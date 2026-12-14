-- =====================================================================
-- AlterTable.sql  -  Hospital HR, Stage D (programming)
-- All the changes made to the database in Stage D, in one file.
-- Run ONCE on the integrated HR database (after Stage C), before the
-- programs. No existing table is dropped or re-created.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. CONTRACT.contract_id gets an automatic number (sequence).
--    The procedures create new contracts; without a sequence every
--    program would need MAX(contract_id) + 1, which is unsafe when two
--    sessions insert at the same time.
-- ---------------------------------------------------------------------
CREATE SEQUENCE IF NOT EXISTS contract_id_seq OWNED BY contract.contract_id;

SELECT setval('contract_id_seq', (SELECT MAX(contract_id) FROM contract));

ALTER TABLE contract
    ALTER COLUMN contract_id SET DEFAULT nextval('contract_id_seq');


-- ---------------------------------------------------------------------
-- 2. CONTRACT.last_raise_on - the date of the last salary raise on the
--    contract. NULL = never raised. Used so an employee gets at most one
--    annual raise in 12 months.
-- ---------------------------------------------------------------------
ALTER TABLE contract
    ADD COLUMN last_raise_on DATE;

ALTER TABLE contract
    ADD CONSTRAINT chk_contract_last_raise
    CHECK (last_raise_on IS NULL OR last_raise_on >= start_date);


-- ---------------------------------------------------------------------
-- 3. EMPLOYEE_LAB_TECHNICIAN.onboarded_on - the date on which HR
--    completed the employment details of a lab technician (full-time /
--    part-time and a first contract). NULL = not onboarded yet.
--    In Stage C the 500 technicians were linked without these details.
-- ---------------------------------------------------------------------
ALTER TABLE employee_lab_technician
    ADD COLUMN onboarded_on DATE;


-- ---------------------------------------------------------------------
-- 4. New table SALARY_AUDIT - every change of a contract salary.
--    Filled only by the trigger trg_contract_salary_guard.
-- ---------------------------------------------------------------------
CREATE TABLE salary_audit
(
    audit_id     INT GENERATED ALWAYS AS IDENTITY,
    contract_id  INT           NOT NULL,
    employee_id  INT           NOT NULL,
    old_salary   NUMERIC(10,2) NOT NULL,
    new_salary   NUMERIC(10,2) NOT NULL,
    change_pct   NUMERIC(6,2)  NOT NULL,
    changed_at   TIMESTAMP     NOT NULL DEFAULT now(),
    changed_by   VARCHAR(50)   NOT NULL DEFAULT current_user,
    PRIMARY KEY (audit_id),
    FOREIGN KEY (contract_id) REFERENCES contract(contract_id) ON DELETE CASCADE,
    FOREIGN KEY (employee_id) REFERENCES employee(employee_id) ON DELETE CASCADE
);


-- ---------------------------------------------------------------------
-- Check
-- ---------------------------------------------------------------------
SELECT table_name, column_name, data_type, column_default
FROM information_schema.columns
WHERE (table_name = 'contract' AND column_name IN ('contract_id', 'last_raise_on'))
   OR (table_name = 'employee_lab_technician' AND column_name = 'onboarded_on')
   OR  table_name = 'salary_audit'
ORDER BY table_name, ordinal_position;
