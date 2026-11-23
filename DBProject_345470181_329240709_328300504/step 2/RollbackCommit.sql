-- =====================================================================
-- RollbackCommit.sql  -  Hospital HR, Stage B
-- Run it statement by statement and take a screenshot after every SELECT.
-- BEGIN starts a transaction: changes are not permanent until COMMIT.
-- =====================================================================


-- =====================================================================
-- Part 1: UPDATE, then ROLLBACK -> the data returns to what it was
-- =====================================================================

-- 1. State before
SELECT department_id, name, location, budget
FROM department
WHERE department_id = 1;

-- 2. Start a transaction and update
BEGIN;

UPDATE department
SET budget = budget * 2, location = 'Jerusalem'
WHERE department_id = 1;

-- 3. State after the update (inside the transaction)
SELECT department_id, name, location, budget
FROM department
WHERE department_id = 1;

-- 4. Cancel the transaction
ROLLBACK;

-- 5. State after ROLLBACK: same as step 1
SELECT department_id, name, location, budget
FROM department
WHERE department_id = 1;


-- =====================================================================
-- Part 2: UPDATE, then COMMIT -> the change stays
-- =====================================================================

-- 1. State before
SELECT department_id, name, location, budget
FROM department
WHERE department_id = 2;

-- 2. Start a transaction and update
BEGIN;

UPDATE department
SET location = 'Tel Aviv'
WHERE department_id = 2;

-- 3. State after the update (inside the transaction)
SELECT department_id, name, location, budget
FROM department
WHERE department_id = 2;

-- 4. Save the transaction
COMMIT;

-- 5. State after COMMIT: the new location stays
SELECT department_id, name, location, budget
FROM department
WHERE department_id = 2;
