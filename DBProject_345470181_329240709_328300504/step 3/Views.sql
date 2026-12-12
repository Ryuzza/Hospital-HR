-- =====================================================================
-- Views.sql  -  Hospital HR, Stage C
-- Two views, one from the point of view of each original system, and two
-- queries on each view. Run on the HR database after Integrate.sql.
-- Both views join our own tables, the link tables and the lab's foreign
-- tables, so every row combines data from the two databases.
-- =====================================================================


-- =====================================================================
-- VIEW 1 - the HR point of view: v_hr_lab_staff
-- One row per lab technician AS AN HR EMPLOYEE: the HR record (department,
-- position, pay grade, hire date, e-mail) together with the workload the
-- lab system records for him (orders, tests, open orders).
-- HR uses it for staffing decisions in the laboratory.
-- =====================================================================
CREATE OR REPLACE VIEW v_hr_lab_staff AS
SELECT e.employee_id,
       e.full_name,
       e.email,
       e.hire_date,
       d.name                                 AS department,
       p.title                                AS position,
       p.pay_grade,
       l.technician_id,
       t.specialty,
       COALESCE(w.total_orders, 0)            AS total_orders,
       COALESCE(w.completed_orders, 0)        AS completed_orders,
       COALESCE(w.open_orders, 0)             AS open_orders,
       COALESCE(w.urgent_orders, 0)           AS urgent_orders,
       COALESCE(w.tests_in_orders, 0)         AS tests_in_orders,
       w.last_order_at
FROM employee e
JOIN department d               ON d.department_id = e.department_id
JOIN position p                 ON p.position_id   = e.position_id
JOIN employee_lab_technician l  ON l.employee_id   = e.employee_id
JOIN lab.lab_technician t       ON t.technician_id = l.technician_id
LEFT JOIN (SELECT o.technician_id,
                  COUNT(*)                                             AS total_orders,
                  COUNT(*) FILTER (WHERE o.order_status = 'completed')  AS completed_orders,
                  COUNT(*) FILTER (WHERE o.order_status <> 'completed') AS open_orders,
                  COUNT(*) FILTER (WHERE o.priority = 1)                AS urgent_orders,
                  SUM(c.tests)                                          AS tests_in_orders,
                  MAX(o.ordered_at)                                     AS last_order_at
           FROM lab.lab_order o
           LEFT JOIN (SELECT order_id, COUNT(*) AS tests
                      FROM lab.contains
                      GROUP BY order_id) c ON c.order_id = o.order_id
           GROUP BY o.technician_id) w
       ON w.technician_id = l.technician_id;


-- =====================================================================
-- VIEW 2 - the LAB point of view: v_lab_order_overview
-- One row per lab order: what the lab knows (patient, priority, status,
-- number and price of the tests) together with what only HR knows: the
-- requesting department as an HR department (id, type) and the handling
-- technician as an HR employee (employee number, position, e-mail).
-- The lab uses it to charge departments and to contact the staff.
-- =====================================================================
CREATE OR REPLACE VIEW v_lab_order_overview AS
SELECT o.order_id,
       o.ordered_at,
       o.priority,
       o.order_status,
       pt.full_name                           AS patient_name,
       o.requested_department,
       d.department_id                        AS hr_department_id,
       d.department_type                      AS hr_department_type,
       o.technician_id,
       t.full_name                            AS technician_name,
       e.employee_id                          AS technician_employee_id,
       pos.title                              AS technician_position,
       e.email                                AS technician_email,
       COALESCE(c.tests, 0)                   AS tests,
       COALESCE(c.total_price, 0)             AS total_price
FROM lab.lab_order o
JOIN lab.patient pt                   ON pt.patient_id   = o.patient_id
JOIN lab.lab_technician t             ON t.technician_id = o.technician_id
LEFT JOIN (SELECT ct.order_id,
                  COUNT(*)                AS tests,
                  SUM(lt.standard_price)  AS total_price
           FROM lab.contains ct
           JOIN lab.lab_test lt ON lt.test_id = ct.test_id
           GROUP BY ct.order_id) c    ON c.order_id      = o.order_id
LEFT JOIN employee_lab_technician l   ON l.technician_id = o.technician_id
LEFT JOIN employee e                  ON e.employee_id   = l.employee_id
LEFT JOIN position pos                ON pos.position_id = e.position_id
LEFT JOIN lab_department_map m        ON m.lab_department_name = o.requested_department
LEFT JOIN department d                ON d.department_id = m.department_id;


-- =====================================================================
-- Sample data from each view (10 rows)
-- =====================================================================
SELECT * FROM v_hr_lab_staff       ORDER BY employee_id LIMIT 10;
SELECT * FROM v_lab_order_overview ORDER BY order_id    LIMIT 10;


-- =====================================================================
-- Queries on VIEW 1 (HR)
-- =====================================================================

-- V1-Q1: Lab staffing per position.
-- For every lab technician position: how many employees hold it, their
-- average and total workload, and how many orders are still open.
-- HR sees which specialty is the most loaded and needs new hires first.
SELECT position,
       COUNT(*)                         AS employees,
       ROUND(AVG(total_orders), 1)      AS avg_orders_per_employee,
       SUM(open_orders)                 AS open_orders,
       ROUND(AVG(open_orders), 1)       AS avg_open_per_employee,
       MAX(open_orders)                 AS max_open_of_one_employee
FROM v_hr_lab_staff
GROUP BY position
ORDER BY avg_open_per_employee DESC;

-- V1-Q2: The most loaded technicians of every position.
-- For each position, the employees with the most open orders (top 2,
-- ties included), compared with the average of their position - the
-- first candidates for help or overtime approval. The HR e-mail and the
-- hire date are shown so the manager can contact them.
SELECT position, employee_id, full_name, email, hire_date,
       open_orders, position_avg_open
FROM (SELECT s.*,
             ROUND(AVG(s.open_orders) OVER (PARTITION BY s.position), 1) AS position_avg_open,
             RANK() OVER (PARTITION BY s.position ORDER BY s.open_orders DESC) AS load_rank
      FROM v_hr_lab_staff s) ranked
WHERE load_rank <= 2
ORDER BY position, open_orders DESC, full_name;


-- =====================================================================
-- Queries on VIEW 2 (Lab)
-- =====================================================================

-- V2-Q1: Charging the departments.
-- For every requesting department (as an HR department): number of
-- orders, how many of them are completed, the share of urgent orders and
-- the total price of the tests, for all the orders in the lab system.
-- Orders with no department are shown separately - they cannot be
-- charged to any HR department.
SELECT COALESCE(requested_department, '(no department)')      AS department,
       hr_department_id,
       hr_department_type,
       COUNT(*)                                                AS orders,
       COUNT(*) FILTER (WHERE order_status = 'completed')      AS completed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE priority = 1) / COUNT(*), 1) AS urgent_pct,
       SUM(total_price)                                        AS total_price
FROM v_lab_order_overview
GROUP BY requested_department, hr_department_id, hr_department_type
ORDER BY total_price DESC;

-- V2-Q2: Follow-up list of old open orders.
-- Orders that are still not completed more than 90 days after they were
-- ordered, grouped by the responsible technician, with the technician's
-- HR position and e-mail so the lab manager can contact them. Top 10.
SELECT technician_employee_id,
       technician_name,
       technician_position,
       technician_email,
       COUNT(*)                       AS old_open_orders,
       MIN(ordered_at)::date          AS oldest_open_order,
       SUM(total_price)               AS open_value
FROM v_lab_order_overview
WHERE order_status <> 'completed'
  AND ordered_at < CURRENT_DATE - 90
GROUP BY technician_employee_id, technician_name, technician_position, technician_email
ORDER BY old_open_orders DESC, open_value DESC
LIMIT 10;
