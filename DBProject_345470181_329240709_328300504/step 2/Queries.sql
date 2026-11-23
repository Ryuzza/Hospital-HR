-- =====================================================================
-- Queries.sql  -  Hospital HR, Stage B
-- 8 SELECT queries (Q1-Q4 written in two forms), 3 DELETE, 3 UPDATE.
-- Run the SELECTs first: the DELETE and UPDATE queries change the data.
-- "Current contract" of an employee = the contract with the latest start_date.
-- =====================================================================


-- =====================================================================
-- Q1 (two forms)
-- עובדים שיש להם הסמכה שתפוג ב-90 הימים הקרובים, עם המחלקה והתפקיד שלהם.
-- Employees with at least one certification that expires in the next 90 days.
-- =====================================================================

-- Q1 - Form A: IN (the subquery is computed once)
SELECT e.full_name, e.email, d.name AS department, p.title AS position
FROM employee e, department d, position p
WHERE e.department_id = d.department_id
  AND e.position_id = p.position_id
  AND e.employee_id IN (SELECT ec.employee_id
                        FROM employee_certification ec
                        WHERE ec.expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 90)
ORDER BY d.name, e.full_name;

-- Q1 - Form B: EXISTS (correlated subquery, checked per employee)
SELECT e.full_name, e.email, d.name AS department, p.title AS position
FROM employee e, department d, position p
WHERE e.department_id = d.department_id
  AND e.position_id = p.position_id
  AND EXISTS (SELECT *
              FROM employee_certification ec
              WHERE ec.employee_id = e.employee_id
                AND ec.expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 90)
ORDER BY d.name, e.full_name;


-- =====================================================================
-- Q2 (two forms)
-- עובדים שלא עבדו אף משמרת לילה ב-3 החודשים האחרונים.
-- Employees who did not work any night shift in the last 3 months.
-- =====================================================================

-- Q2 - Form A: NOT IN
SELECT e.full_name, d.name AS department, p.title AS position, e.hire_date
FROM employee e, department d, position p
WHERE e.department_id = d.department_id
  AND e.position_id = p.position_id
  AND e.employee_id NOT IN (SELECT es.employee_id
                            FROM employee_shift es, shift s
                            WHERE es.shift_id = s.shift_id
                              AND s.shift_name LIKE 'Night%'
                              AND es.work_date >= CURRENT_DATE - 90)
ORDER BY d.name, e.full_name;

-- Q2 - Form B: NOT EXISTS
SELECT e.full_name, d.name AS department, p.title AS position, e.hire_date
FROM employee e, department d, position p
WHERE e.department_id = d.department_id
  AND e.position_id = p.position_id
  AND NOT EXISTS (SELECT *
                  FROM employee_shift es, shift s
                  WHERE es.shift_id = s.shift_id
                    AND es.employee_id = e.employee_id
                    AND s.shift_name LIKE 'Night%'
                    AND es.work_date >= CURRENT_DATE - 90)
ORDER BY d.name, e.full_name;


-- =====================================================================
-- Q3 (two forms)
-- מחלקות שבהן ממוצע השכר הנוכחי גבוה מממוצע השכר הנוכחי בכל בית החולים.
-- Departments whose average current salary is above the hospital-wide average.
-- =====================================================================

-- Q3 - Form A: the latest contract of every employee is found once (subquery in FROM)
SELECT d.name AS department, d.location,
       COUNT(*) AS employees,
       ROUND(AVG(c.salary), 2) AS avg_current_salary
FROM department d, employee e, contract c,
     (SELECT employee_id, MAX(start_date) AS last_start
      FROM contract
      GROUP BY employee_id) lc
WHERE d.department_id = e.department_id
  AND e.employee_id = c.employee_id
  AND c.employee_id = lc.employee_id
  AND c.start_date = lc.last_start
GROUP BY d.department_id, d.name, d.location
HAVING AVG(c.salary) > (SELECT AVG(c2.salary)
                        FROM contract c2,
                             (SELECT employee_id, MAX(start_date) AS last_start
                              FROM contract
                              GROUP BY employee_id) lc2
                        WHERE c2.employee_id = lc2.employee_id
                          AND c2.start_date = lc2.last_start)
ORDER BY avg_current_salary DESC;

-- Q3 - Form B: the latest contract is found by a correlated subquery for every contract row
SELECT d.name AS department, d.location,
       COUNT(*) AS employees,
       ROUND(AVG(c.salary), 2) AS avg_current_salary
FROM department d, employee e, contract c
WHERE d.department_id = e.department_id
  AND e.employee_id = c.employee_id
  AND c.start_date = (SELECT MAX(c3.start_date)
                      FROM contract c3
                      WHERE c3.employee_id = c.employee_id)
GROUP BY d.department_id, d.name, d.location
HAVING AVG(c.salary) > (SELECT AVG(c2.salary)
                        FROM contract c2
                        WHERE c2.start_date = (SELECT MAX(c4.start_date)
                                               FROM contract c4
                                               WHERE c4.employee_id = c2.employee_id))
ORDER BY avg_current_salary DESC;


-- =====================================================================
-- Q4 (two forms)
-- עובדים שעבדו לפחות 15 משמרות בשנת 2026: מספר המשמרות ובכמה חודשים שונים עבדו.
-- Employees with at least 15 shifts in 2026: number of shifts and of different months.
-- =====================================================================

-- Q4 - Form A: one JOIN + GROUP BY
SELECT e.full_name, d.name AS department,
       COUNT(*) AS shifts_2026,
       COUNT(DISTINCT EXTRACT(MONTH FROM es.work_date)) AS months_worked
FROM employee e, department d, employee_shift es
WHERE e.department_id = d.department_id
  AND e.employee_id = es.employee_id
  AND EXTRACT(YEAR FROM es.work_date) = 2026
GROUP BY e.employee_id, e.full_name, d.name
HAVING COUNT(*) >= 15
ORDER BY shifts_2026 DESC, e.full_name;

-- Q4 - Form B: correlated subqueries in SELECT and in WHERE (run once per employee)
SELECT e.full_name, d.name AS department,
       (SELECT COUNT(*)
        FROM employee_shift es
        WHERE es.employee_id = e.employee_id
          AND EXTRACT(YEAR FROM es.work_date) = 2026) AS shifts_2026,
       (SELECT COUNT(DISTINCT EXTRACT(MONTH FROM es.work_date))
        FROM employee_shift es
        WHERE es.employee_id = e.employee_id
          AND EXTRACT(YEAR FROM es.work_date) = 2026) AS months_worked
FROM employee e, department d
WHERE e.department_id = d.department_id
  AND (SELECT COUNT(*)
       FROM employee_shift es
       WHERE es.employee_id = e.employee_id
         AND EXTRACT(YEAR FROM es.work_date) = 2026) >= 15
ORDER BY shifts_2026 DESC, e.full_name;


-- =====================================================================
-- Q5
-- גיוסים לפי שנה: כמה עובדים גויסו בכל שנה, מתוכם במשרה מלאה ובמשרה חלקית.
-- Hires per year, split into full-time and part-time.
-- =====================================================================
SELECT y.hire_year,
       COUNT(*) AS total_hired,
       (SELECT COUNT(*)
        FROM employee e2, fulltime_employee f
        WHERE e2.employee_id = f.employee_id
          AND EXTRACT(YEAR FROM e2.hire_date) = y.hire_year) AS fulltime,
       (SELECT COUNT(*)
        FROM employee e3, parttime_employee pt
        WHERE e3.employee_id = pt.employee_id
          AND EXTRACT(YEAR FROM e3.hire_date) = y.hire_year) AS parttime
FROM (SELECT EXTRACT(YEAR FROM hire_date) AS hire_year
      FROM employee) y
GROUP BY y.hire_year
ORDER BY y.hire_year;


-- =====================================================================
-- Q6
-- עומס משמרות לפי חודש בשנת 2026: מספר משמרות, מספר עובדים שונים ומספר משמרות לילה.
-- Shift load per month of 2026: shifts, different employees, night shifts.
-- =====================================================================
SELECT m.month,
       COUNT(*) AS shifts,
       COUNT(DISTINCT m.employee_id) AS employees,
       (SELECT COUNT(*)
        FROM employee_shift es2, shift s2
        WHERE es2.shift_id = s2.shift_id
          AND s2.shift_name LIKE 'Night%'
          AND EXTRACT(YEAR FROM es2.work_date) = 2026
          AND EXTRACT(MONTH FROM es2.work_date) = m.month) AS night_shifts
FROM (SELECT EXTRACT(MONTH FROM work_date) AS month, employee_id
      FROM employee_shift
      WHERE EXTRACT(YEAR FROM work_date) = 2026) m
GROUP BY m.month
ORDER BY m.month;


-- =====================================================================
-- Q7
-- עובדים שהחוזה האחרון שלהם הסתיים ועדיין לא חודש - רשימה לחידוש חוזים.
-- Employees whose latest contract has ended and was not renewed.
-- =====================================================================
SELECT e.full_name, d.name AS department, p.title AS position,
       c.end_date AS contract_ended,
       EXTRACT(DAY FROM c.end_date) AS end_day,
       EXTRACT(MONTH FROM c.end_date) AS end_month,
       CURRENT_DATE - c.end_date AS days_without_contract,
       c.salary AS last_salary
FROM employee e, department d, position p, contract c
WHERE e.department_id = d.department_id
  AND e.position_id = p.position_id
  AND e.employee_id = c.employee_id
  AND c.start_date = (SELECT MAX(c2.start_date)
                      FROM contract c2
                      WHERE c2.employee_id = e.employee_id)
  AND c.end_date < CURRENT_DATE
ORDER BY days_without_contract DESC, e.full_name;


-- =====================================================================
-- Q8
-- לכל דרגת שכר: מספר עובדים, ממוצע השכר הנוכחי, ושנות הגיוס המוקדמת והמאוחרת.
-- For every pay grade: employees, average current salary, earliest and latest hire year.
-- =====================================================================
SELECT p.pay_grade,
       COUNT(*) AS employees,
       ROUND(AVG(c.salary), 2) AS avg_current_salary,
       MIN(EXTRACT(YEAR FROM e.hire_date)) AS first_hire_year,
       MAX(EXTRACT(YEAR FROM e.hire_date)) AS last_hire_year
FROM position p, employee e, contract c
WHERE p.position_id = e.position_id
  AND e.employee_id = c.employee_id
  AND c.start_date = (SELECT MAX(c2.start_date)
                      FROM contract c2
                      WHERE c2.employee_id = e.employee_id)
GROUP BY p.pay_grade
ORDER BY p.pay_grade;


-- =====================================================================
-- DELETE queries
-- =====================================================================

-- D1: מחיקת הסמכות שפג תוקפן לפני שנת 2020 (רשומות ישנות שאינן רלוונטיות).
-- Delete certifications that expired before 2020.
DELETE FROM employee_certification
WHERE expired_on IS NOT NULL
  AND EXTRACT(YEAR FROM expired_on) < 2020;

-- D2: מחיקת רשומות משמרות שעברו יותר משנה (ארכוב לוח המשמרות).
-- Delete shift records older than one year.
DELETE FROM employee_shift
WHERE work_date < CURRENT_DATE - 365;

-- D3: מחיקת משמרות "ערב קצר" של עובדי משרה חלקית מהחודש האחרון
--     (שינוי מדיניות: משמרות אלה לא ניתנות יותר לעובדי משרה חלקית).
-- Delete last month's "Short Evening" shifts of part-time employees.
DELETE FROM employee_shift
WHERE work_date >= CURRENT_DATE - 30
  AND employee_id IN (SELECT employee_id FROM parttime_employee)
  AND shift_id IN (SELECT shift_id FROM shift WHERE shift_name LIKE 'Short Evening%');


-- =====================================================================
-- UPDATE queries
-- =====================================================================

-- U1: העלאה של 5% בשכר לחוזים פתוחים (ללא תאריך סיום) של עובדי משרה מלאה שגויסו לפני 2015.
-- 5% raise on open-ended contracts of full-time employees hired before 2015.
UPDATE contract
SET salary = ROUND(salary * 1.05, 2)
WHERE end_date IS NULL
  AND employee_id IN (SELECT e.employee_id
                      FROM employee e, fulltime_employee f
                      WHERE e.employee_id = f.employee_id
                        AND EXTRACT(YEAR FROM e.hire_date) < 2015);

-- U2: הארכה בשנתיים של הסמכות שהונפקו ע"י מגן דוד אדום ועומדות לפוג בשנה הקרובה.
-- Extend by 2 years the Magen David Adom certifications that expire in the next year.
UPDATE employee_certification
SET expired_on = expired_on + 730
WHERE expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 365
  AND certification_id IN (SELECT certification_id
                           FROM certification
                           WHERE issuing_body = 'Magen David Adom');

-- U3: הגדלת התקציב ב-10% למחלקות שיש בהן יותר מ-3 עובדים.
-- 10% budget increase for departments with more than 3 employees.
UPDATE department
SET budget = ROUND(budget * 1.10, 2)
WHERE department_id IN (SELECT department_id
                        FROM employee
                        GROUP BY department_id
                        HAVING COUNT(*) > 3);
