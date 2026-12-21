"""The queries of Stage B (and the view queries of Stage C) that can be run
from the Queries screen, and the Stage D programs of the Programs screen."""

QUERIES = [
    # ------------------------------------------------------------- Stage B: SELECT
    dict(id="Q1", stage="B", kind="select", title="Certifications expiring in the next 90 days",
         he="עובדים שיש להם הסמכה שתפוג ב-90 הימים הקרובים, עם המחלקה והתפקיד שלהם.",
         sql="""SELECT e.full_name, e.email, d.name AS department, p.title AS position
FROM employee e, department d, position p
WHERE e.department_id = d.department_id
  AND e.position_id = p.position_id
  AND e.employee_id IN (SELECT ec.employee_id
                        FROM employee_certification ec
                        WHERE ec.expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 90)
ORDER BY d.name, e.full_name;"""),
    dict(id="Q2", stage="B", kind="select", title="No night shift in the last 3 months",
         he="עובדים שלא עבדו אף משמרת לילה ב-3 החודשים האחרונים.",
         sql="""SELECT e.full_name, d.name AS department, p.title AS position, e.hire_date
FROM employee e, department d, position p
WHERE e.department_id = d.department_id
  AND e.position_id = p.position_id
  AND NOT EXISTS (SELECT *
                  FROM employee_shift es, shift s
                  WHERE es.shift_id = s.shift_id
                    AND es.employee_id = e.employee_id
                    AND s.shift_name LIKE 'Night%'
                    AND es.work_date >= CURRENT_DATE - 90)
ORDER BY d.name, e.full_name;"""),
    dict(id="Q3", stage="B", kind="select", title="Departments paying above the hospital average",
         he="מחלקות שבהן ממוצע השכר הנוכחי גבוה מממוצע השכר הנוכחי בכל בית החולים.",
         sql="""SELECT d.name AS department, d.location,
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
ORDER BY avg_current_salary DESC;"""),
    dict(id="Q4", stage="B", kind="select", title="At least 15 shifts in 2026",
         he="עובדים שעבדו לפחות 15 משמרות בשנת 2026: מספר המשמרות ובכמה חודשים שונים עבדו.",
         sql="""SELECT e.full_name, d.name AS department,
       COUNT(*) AS shifts_2026,
       COUNT(DISTINCT EXTRACT(MONTH FROM es.work_date)) AS months_worked
FROM employee e, department d, employee_shift es
WHERE e.department_id = d.department_id
  AND e.employee_id = es.employee_id
  AND EXTRACT(YEAR FROM es.work_date) = 2026
GROUP BY e.employee_id, e.full_name, d.name
HAVING COUNT(*) >= 15
ORDER BY shifts_2026 DESC, e.full_name;"""),
    dict(id="Q5", stage="B", kind="select", title="Hires per year (full-time / part-time)",
         he="גיוסים לפי שנה: כמה עובדים גויסו בכל שנה, מתוכם במשרה מלאה ובמשרה חלקית.",
         sql="""SELECT y.hire_year,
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
ORDER BY y.hire_year;"""),
    dict(id="Q6", stage="B", kind="select", title="Shift load per month of 2026",
         he="עומס משמרות לפי חודש בשנת 2026: מספר משמרות, מספר עובדים שונים ומספר משמרות לילה.",
         sql="""SELECT m.month,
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
ORDER BY m.month;"""),
    dict(id="Q7", stage="B", kind="select", title="Contracts that ended and were not renewed",
         he="עובדים שהחוזה האחרון שלהם הסתיים ועדיין לא חודש – רשימה לחידוש חוזים.",
         sql="""SELECT e.full_name, d.name AS department, p.title AS position,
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
ORDER BY days_without_contract DESC, e.full_name;"""),
    dict(id="Q8", stage="B", kind="select", title="Salary and hiring per pay grade",
         he="לכל דרגת שכר: מספר עובדים, ממוצע השכר הנוכחי, ושנות הגיוס המוקדמת והמאוחרת.",
         sql="""SELECT p.pay_grade,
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
ORDER BY p.pay_grade;"""),

    # ------------------------------------------------------------- Stage B: UPDATE / DELETE
    dict(id="U1", stage="B", kind="dml", title="5% raise for veteran full-time employees",
         he="העלאה של 5% בשכר לחוזים פתוחים של עובדי משרה מלאה שגויסו לפני 2015. כל שינוי שכר עובר דרך הטריגר של שלב ד׳.",
         sql="""UPDATE contract
SET salary = ROUND(salary * 1.05, 2)
WHERE end_date IS NULL
  AND employee_id IN (SELECT e.employee_id
                      FROM employee e, fulltime_employee f
                      WHERE e.employee_id = f.employee_id
                        AND EXTRACT(YEAR FROM e.hire_date) < 2015);"""),
    dict(id="U2", stage="B", kind="dml", title="Extend Magen David Adom certifications",
         he="הארכה בשנתיים של הסמכות שהונפקו ע\"י מגן דוד אדום ועומדות לפוג בשנה הקרובה.",
         sql="""UPDATE employee_certification
SET expired_on = expired_on + 730
WHERE expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 365
  AND certification_id IN (SELECT certification_id
                           FROM certification
                           WHERE issuing_body = 'Magen David Adom');"""),
    dict(id="U3", stage="B", kind="dml", title="10% budget increase for large departments",
         he="הגדלת התקציב ב-10% למחלקות שיש בהן יותר מ-3 עובדים.",
         sql="""UPDATE department
SET budget = ROUND(budget * 1.10, 2)
WHERE department_id IN (SELECT department_id
                        FROM employee
                        GROUP BY department_id
                        HAVING COUNT(*) > 3);"""),
    dict(id="D1", stage="B", kind="dml", title="Delete certifications that expired before 2020",
         he="מחיקת הסמכות שפג תוקפן לפני שנת 2020.",
         sql="""DELETE FROM employee_certification
WHERE expired_on IS NOT NULL
  AND EXTRACT(YEAR FROM expired_on) < 2020;"""),
    dict(id="D2", stage="B", kind="dml", title="Archive shifts older than one year",
         he="מחיקת רשומות משמרות שעברו יותר משנה.",
         sql="""DELETE FROM employee_shift
WHERE work_date < CURRENT_DATE - 365;"""),
    dict(id="D3", stage="B", kind="dml", title="Remove part-timers' short evening shifts",
         he="מחיקת משמרות \"ערב קצר\" של עובדי משרה חלקית מהחודש האחרון.",
         sql="""DELETE FROM employee_shift
WHERE work_date >= CURRENT_DATE - 30
  AND employee_id IN (SELECT employee_id FROM parttime_employee)
  AND shift_id IN (SELECT shift_id FROM shift WHERE shift_name LIKE 'Short Evening%');"""),

    # ------------------------------------------------------------- Stage C: queries on the views
    dict(id="V1-Q1", stage="C", kind="select", title="Lab staffing per position (view 1)",
         he="לכל תפקיד במעבדה: מספר עובדים, ממוצע הזמנות, והזמנות פתוחות (מהמבט v_hr_lab_staff).",
         sql="""SELECT position,
       COUNT(*)                    AS employees,
       ROUND(AVG(total_orders), 1) AS avg_orders_per_employee,
       SUM(open_orders)            AS open_orders,
       ROUND(AVG(open_orders), 1)  AS avg_open_per_employee,
       MAX(open_orders)            AS max_open_of_one_employee
FROM v_hr_lab_staff
GROUP BY position
ORDER BY avg_open_per_employee DESC;"""),
    dict(id="V2-Q1", stage="C", kind="select", title="Charging the departments (view 2)",
         he="לכל מחלקה מזמינה: הזמנות, הושלמו, אחוז דחופות ומחיר כולל (מהמבט v_lab_order_overview).",
         sql="""SELECT COALESCE(requested_department, '(no department)') AS department,
       hr_department_type,
       COUNT(*)                                           AS orders,
       COUNT(*) FILTER (WHERE order_status = 'completed') AS completed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE priority = 1) / COUNT(*), 1) AS urgent_pct,
       SUM(total_price)                                   AS total_price
FROM v_lab_order_overview
GROUP BY requested_department, hr_department_type
ORDER BY total_price DESC;"""),
]

QUERY_BY_ID = {q["id"]: q for q in QUERIES}

PROGRAMS = [
    dict(id="raise_pct", kind="function", name="fn_calc_raise_pct",
         title="Raise percentage of an employee",
         he="פונקציה 1: מחשבת את אחוז ההעלאה השנתית לפי ותק, הסמכות ועומס במעבדה. "
            "המסך מציג גם את השכר הנוכחי ואת השכר אחרי ההעלאה.",
         signature="fn_calc_raise_pct(p_employee_id INT, p_as_of DATE) RETURNS NUMERIC"),
    dict(id="staffing", kind="function", name="fn_lab_staffing_report",
         title="Lab staffing report (REF CURSOR)",
         he="פונקציה 2: פותחת Cursor עם שורה לכל טכנאי מעבדה (צד HR + צד המעבדה) ומחזירה אותו. "
            "המסך קורא את ה-Cursor עם FETCH ומציג את השורות.",
         signature="fn_lab_staffing_report(p_specialty, p_order_by, p_cursor) RETURNS REFCURSOR"),
    dict(id="onboard", kind="procedure", name="pr_onboard_lab_technicians",
         title="Onboard lab technicians",
         he="פרוצדורה 1: משלימה לטכנאים שעדיין לא נקלטו סוג משרה וחוזה ראשון, לפי העומס שלהם במעבדה.",
         signature="pr_onboard_lab_technicians(p_effective DATE, INOUT fulltime, parttime, skipped, failed)"),
    dict(id="raises", kind="procedure", name="pr_apply_annual_raises",
         title="Apply annual raises",
         he="פרוצדורה 2: נותנת העלאה שנתית לכל העובדים עם חוזה פתוח, במחלקה אחת או בכל בית החולים. "
            "כל שינוי שכר עובר בטריגר trg_contract_salary_guard ונרשם ב-salary_audit.",
         signature="pr_apply_annual_raises(p_department_id INT, p_as_of DATE, INOUT raised, skipped, total_cost)"),
]

PROGRAM_BY_ID = {p["id"]: p for p in PROGRAMS}
