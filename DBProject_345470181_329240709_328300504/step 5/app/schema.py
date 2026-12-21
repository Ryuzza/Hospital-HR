"""The screens of every table: which fields the forms have, and how the list
of each table is shown (with JOINs, so foreign keys appear as names and not
as numbers).

Every list query returns the key columns of the row with the prefix "_k_"
(used for the Edit / Delete buttons, never displayed) and then the columns
that are shown, with readable titles.
"""


class Field:
    def __init__(self, name, label, kind="text", required=True, lookup=None,
                 insert_lookup=None, key_lookup=None, parent=None, choices=None,
                 datalist=None, auto_id=False, serial=False, default=None,
                 maxlength=None, min=None, max=None, help=None):
        self.name = name
        self.label = label
        self.kind = kind              # int | money | text | email | date | time | select
        self.required = required
        self.lookup = lookup          # options of a select: name in LOOKUPS
        self.insert_lookup = insert_lookup or lookup   # options when adding a row
        self.key_lookup = key_lookup or lookup         # options in the "find by key" form
        self.parent = parent          # (label, lookup, child lookup) for a two-step key choice
        self.choices = choices        # fixed options of a select
        self.datalist = datalist      # suggestions for a text field: name in LOOKUPS
        self.auto_id = auto_id        # new rows get MAX + 1 as a suggestion
        self.serial = serial          # filled by the database (sequence / identity)
        self.default = default        # default on the "add" form ('today' = today's date)
        self.maxlength = maxlength
        self.min = min
        self.max = max
        self.help = help


class Table:
    def __init__(self, slug, name, title, group, icon, key, fields, list_sql,
                 sort=None, desc=False, readonly=False, insert=True, update=True,
                 delete=True, note=None, profile=False, effects=None):
        self.slug = slug
        self.name = name              # SQL name of the table
        self.title = title
        self.group = group
        self.icon = icon
        self.key = key                # primary key columns
        self.fields = fields
        self.list_sql = list_sql
        self.sort = sort              # default sort: a displayed column title
        self.desc = desc
        self.readonly = readonly
        self.can_insert = insert and not readonly
        self.can_update = update and not readonly
        self.can_delete = delete and not readonly
        self.note = note
        self.profile = profile        # rows link to the employee profile screen
        self.effects = effects        # name of a check that reports trigger effects

    def field(self, name):
        return next(f for f in self.fields if f.name == name)

    @property
    def key_fields(self):
        return [self.field(k) for k in self.key]

    @property
    def editable_key(self):
        """Composite keys made of real data (a date, an employee, a shift) and
        the text key of lab_department_map can be changed on the edit screen;
        a single key number or a sub-type key cannot."""
        return len(self.key) > 1 or self.key_fields[0].kind == "text"


# ---------------------------------------------------------------------
# Options of the drop-down lists: (value, label). The label is what the
# user sees - never the number.
# ---------------------------------------------------------------------
_EMP_LABEL = "e.full_name || '  ·  ' || e.email"

LOOKUPS = {
    "employee": f"SELECT e.employee_id, {_EMP_LABEL} FROM employee e ORDER BY e.full_name, e.email",
    "employee_no_type": f"""SELECT e.employee_id, {_EMP_LABEL} FROM employee e
        WHERE NOT EXISTS (SELECT 1 FROM fulltime_employee f WHERE f.employee_id = e.employee_id)
          AND NOT EXISTS (SELECT 1 FROM parttime_employee p WHERE p.employee_id = e.employee_id)
        ORDER BY e.full_name""",
    "fulltime": f"SELECT e.employee_id, {_EMP_LABEL} FROM fulltime_employee f JOIN employee e ON e.employee_id = f.employee_id ORDER BY e.full_name",
    "parttime": f"SELECT e.employee_id, {_EMP_LABEL} FROM parttime_employee p JOIN employee e ON e.employee_id = p.employee_id ORDER BY e.full_name",
    "employee_not_linked": f"""SELECT e.employee_id, {_EMP_LABEL} FROM employee e
        WHERE NOT EXISTS (SELECT 1 FROM employee_lab_technician l WHERE l.employee_id = e.employee_id)
        ORDER BY e.full_name""",
    "employee_linked": f"SELECT e.employee_id, {_EMP_LABEL} FROM employee_lab_technician l JOIN employee e ON e.employee_id = l.employee_id ORDER BY e.full_name",
    "department": """SELECT department_id, name || CASE WHEN department_type <> 'Administrative' AND name <> department_type
                                                     THEN '  (' || department_type || ')' ELSE '' END
                     FROM department
                     ORDER BY CASE department_type WHEN 'Laboratory' THEN 0 WHEN 'Clinical' THEN 1 ELSE 2 END,
                              length(name), name""",
    "position": "SELECT position_id, title || '  (grade ' || pay_grade || ')' FROM position ORDER BY title",
    "certification": "SELECT certification_id, name || '  —  ' || issuing_body FROM certification ORDER BY name",
    "shift": "SELECT shift_id, shift_name || '  (' || start_time || '–' || end_time || ')' FROM shift ORDER BY start_time, shift_name",
    "contracts_of_employee": """SELECT contract_id,
                                       'from ' || to_char(start_date, 'DD/MM/YYYY')
                                       || COALESCE(' to ' || to_char(end_date, 'DD/MM/YYYY'), ' (open)')
                                       || '  ·  ' || to_char(salary, 'FM999,999,990.00')
                                FROM contract WHERE employee_id = %s ORDER BY start_date DESC""",
    "lab_technician": """SELECT technician_id, full_name || '  —  ' || COALESCE(specialty, 'no specialty')
                         FROM lab.lab_technician ORDER BY full_name""",
    "lab_department_name": """SELECT DISTINCT requested_department, requested_department
                              FROM lab.lab_order WHERE requested_department IS NOT NULL ORDER BY 1""",
    "mapped_lab_department": "SELECT lab_department_name, lab_department_name FROM lab_department_map ORDER BY 1",
    "pension_plan": "SELECT DISTINCT pension_plan, pension_plan FROM fulltime_employee ORDER BY 1",
    "issuing_body": "SELECT DISTINCT issuing_body, issuing_body FROM certification ORDER BY 1",
    "location": "SELECT DISTINCT location, location FROM department ORDER BY 1",
    "specialty": "SELECT DISTINCT specialty, specialty FROM lab.lab_technician WHERE specialty IS NOT NULL ORDER BY 1",
}

G_ORG = "Organization"
G_EMP = "Employees"
G_QUAL = "Certifications & shifts"
G_LINK = "Lab integration (Stage C)"
G_AUDIT = "Audit (Stage D)"
G_LAB = "Lab system – read only"

TABLES = [
    # ------------------------------------------------------------------ Organization
    Table("position", "position", "Positions", G_ORG, "briefcase",
          ["position_id"],
          [Field("position_id", "Position", "int", auto_id=True, key_lookup="position"),
           Field("title", "Title", maxlength=50),
           Field("pay_grade", "Pay grade", "int", min=1, help="1 = lowest grade")],
          """SELECT p.position_id AS _k_position_id,
                    p.title AS "Title", p.pay_grade AS "Pay grade",
                    (SELECT count(*) FROM employee e WHERE e.position_id = p.position_id) AS "Employees"
             FROM position p""",
          sort="Title"),

    Table("department", "department", "Departments", G_ORG, "building",
          ["department_id"],
          [Field("department_id", "Department", "int", auto_id=True, key_lookup="department"),
           Field("name", "Name", maxlength=100),
           Field("department_type", "Type", "select",
                 choices=["Administrative", "Clinical", "Laboratory"], default="Administrative",
                 help="Added in Stage C (integration with the lab)"),
           Field("location", "Location", maxlength=100, datalist="location"),
           Field("budget", "Budget (NIS)", "money", min=0)],
          """SELECT d.department_id AS _k_department_id,
                    d.name AS "Department", d.department_type AS "Type", d.location AS "Location",
                    d.budget AS "Budget",
                    (SELECT count(*) FROM employee e WHERE e.department_id = d.department_id) AS "Employees"
             FROM department d""",
          sort="Type"),

    # ------------------------------------------------------------------ Employees
    Table("employee", "employee", "Employees", G_EMP, "users",
          ["employee_id"],
          [Field("employee_id", "Employee", "int", auto_id=True, key_lookup="employee"),
           Field("full_name", "Full name", maxlength=100),
           Field("email", "E-mail", "email", maxlength=100),
           Field("hire_date", "Hire date", "date", default="today", help="Not before 01/01/2000"),
           Field("department_id", "Department", "select", lookup="department"),
           Field("position_id", "Position", "select", lookup="position")],
          """SELECT e.employee_id AS _k_employee_id,
                    e.full_name AS "Name", e.email AS "E-mail",
                    d.name AS "Department", p.title AS "Position", e.hire_date AS "Hired",
                    CASE WHEN f.employee_id IS NOT NULL THEN 'Full-time'
                         WHEN pt.employee_id IS NOT NULL THEN 'Part-time'
                         ELSE 'Not set' END AS "Employment"
             FROM employee e
             JOIN department d ON d.department_id = e.department_id
             JOIN position p   ON p.position_id   = e.position_id
             LEFT JOIN fulltime_employee f  ON f.employee_id  = e.employee_id
             LEFT JOIN parttime_employee pt ON pt.employee_id = e.employee_id""",
          sort="Name", profile=True),

    Table("fulltime", "fulltime_employee", "Full-time employees", G_EMP, "badge",
          ["employee_id"],
          [Field("employee_id", "Employee", "select", lookup="employee",
                 insert_lookup="employee_no_type", key_lookup="fulltime",
                 help="Only employees without an employment type are offered"),
           Field("annual_leave_days", "Annual leave days", "int", min=0),
           Field("pension_plan", "Pension plan", maxlength=50, datalist="pension_plan")],
          """SELECT f.employee_id AS _k_employee_id,
                    e.full_name AS "Employee", d.name AS "Department", p.title AS "Position",
                    f.annual_leave_days AS "Annual leave days", f.pension_plan AS "Pension plan"
             FROM fulltime_employee f
             JOIN employee e   ON e.employee_id   = f.employee_id
             JOIN department d ON d.department_id = e.department_id
             JOIN position p   ON p.position_id   = e.position_id""",
          sort="Employee", profile=True),

    Table("parttime", "parttime_employee", "Part-time employees", G_EMP, "clock",
          ["employee_id"],
          [Field("employee_id", "Employee", "select", lookup="employee",
                 insert_lookup="employee_no_type", key_lookup="parttime",
                 help="Only employees without an employment type are offered"),
           Field("hourly_rate", "Hourly rate (NIS)", "money", min=0.01),
           Field("max_weekly_hours", "Max weekly hours", "int", min=1, max=40)],
          """SELECT pt.employee_id AS _k_employee_id,
                    e.full_name AS "Employee", d.name AS "Department", p.title AS "Position",
                    pt.hourly_rate AS "Hourly rate", pt.max_weekly_hours AS "Max weekly hours"
             FROM parttime_employee pt
             JOIN employee e   ON e.employee_id   = pt.employee_id
             JOIN department d ON d.department_id = e.department_id
             JOIN position p   ON p.position_id   = e.position_id""",
          sort="Employee", profile=True),

    Table("contract", "contract", "Contracts", G_EMP, "file",
          ["contract_id"],
          [Field("contract_id", "Contract", "select", serial=True, lookup="contracts_of_employee",
                 parent=("Employee", "employee")),
           Field("employee_id", "Employee", "select", lookup="employee"),
           Field("start_date", "Start date", "date", default="today"),
           Field("end_date", "End date", "date", required=False, help="Empty = open-ended contract"),
           Field("salary", "Monthly salary (NIS)", "money", min=0.01,
                 help="Changes are checked by the trigger trg_contract_salary_guard (Stage D)"),
           Field("last_raise_on", "Last raise on", "date", required=False)],
          """SELECT c.contract_id AS _k_contract_id,
                    e.full_name AS "Employee", d.name AS "Department",
                    c.start_date AS "Start", c.end_date AS "End",
                    CASE WHEN c.end_date IS NULL OR c.end_date >= CURRENT_DATE
                         THEN 'Active' ELSE 'Ended' END AS "Status",
                    c.salary AS "Monthly salary", c.last_raise_on AS "Last raise"
             FROM contract c
             JOIN employee e   ON e.employee_id   = c.employee_id
             JOIN department d ON d.department_id = e.department_id""",
          sort="Start", desc=True, effects="salary_audit"),

    # ------------------------------------------------------------------ Certifications & shifts
    Table("certification", "certification", "Certifications", G_QUAL, "award",
          ["certification_id"],
          [Field("certification_id", "Certification", "int", auto_id=True, key_lookup="certification"),
           Field("name", "Name", maxlength=100),
           Field("issuing_body", "Issuing body", maxlength=100, datalist="issuing_body")],
          """SELECT c.certification_id AS _k_certification_id,
                    c.name AS "Certification", c.issuing_body AS "Issuing body",
                    (SELECT count(*) FROM employee_certification ec
                     WHERE ec.certification_id = c.certification_id) AS "Holders"
             FROM certification c""",
          sort="Certification"),

    Table("employee_certification", "employee_certification", "Employee certifications", G_QUAL, "check",
          ["employee_id", "certification_id"],
          [Field("employee_id", "Employee", "select", lookup="employee"),
           Field("certification_id", "Certification", "select", lookup="certification"),
           Field("issued_on", "Issued on", "date", default="today"),
           Field("expired_on", "Expires on", "date", required=False, help="Empty = never expires")],
          """SELECT ec.employee_id AS _k_employee_id, ec.certification_id AS _k_certification_id,
                    e.full_name AS "Employee", c.name AS "Certification", c.issuing_body AS "Issuing body",
                    ec.issued_on AS "Issued", ec.expired_on AS "Expires",
                    CASE WHEN ec.expired_on IS NULL THEN 'No expiry'
                         WHEN ec.expired_on < CURRENT_DATE THEN 'Expired'
                         WHEN ec.expired_on <= CURRENT_DATE + 90 THEN 'Expiring soon'
                         ELSE 'Valid' END AS "Status"
             FROM employee_certification ec
             JOIN employee e      ON e.employee_id      = ec.employee_id
             JOIN certification c ON c.certification_id = ec.certification_id""",
          sort="Expires"),

    Table("shift", "shift", "Shifts", G_QUAL, "sun",
          ["shift_id"],
          [Field("shift_id", "Shift", "int", auto_id=True, key_lookup="shift"),
           Field("shift_name", "Name", maxlength=50),
           Field("start_time", "Start time", "time"),
           Field("end_time", "End time", "time", help="May be after midnight (night shifts)")],
          """SELECT s.shift_id AS _k_shift_id,
                    s.shift_name AS "Shift", s.start_time AS "Starts", s.end_time AS "Ends",
                    round(fn_shift_minutes(s.start_time, s.end_time) / 60.0, 2) AS "Hours",
                    (SELECT count(*) FROM employee_shift es WHERE es.shift_id = s.shift_id) AS "Times worked"
             FROM shift s""",
          sort="Starts"),

    Table("employee_shift", "employee_shift", "Shift schedule", G_QUAL, "calendar",
          ["work_date", "shift_id", "employee_id"],
          [Field("work_date", "Work date", "date", default="today"),
           Field("shift_id", "Shift", "select", lookup="shift"),
           Field("employee_id", "Employee", "select", lookup="employee",
                 help="Checked by the trigger trg_employee_shift_check (Stage D)")],
          """SELECT es.work_date AS _k_work_date, es.shift_id AS _k_shift_id, es.employee_id AS _k_employee_id,
                    es.work_date AS "Date", s.shift_name AS "Shift",
                    s.start_time || '–' || s.end_time AS "Hours",
                    e.full_name AS "Employee", d.name AS "Department"
             FROM employee_shift es
             JOIN shift s      ON s.shift_id      = es.shift_id
             JOIN employee e   ON e.employee_id   = es.employee_id
             JOIN department d ON d.department_id = e.department_id""",
          sort="Date", desc=True, effects="shift_check"),

    # ------------------------------------------------------------------ Integration (Stage C)
    Table("employee_lab_technician", "employee_lab_technician", "Employee ↔ lab technician", G_LINK, "link",
          ["employee_id"],
          [Field("employee_id", "Employee", "select", lookup="employee",
                 insert_lookup="employee_not_linked", key_lookup="employee_linked"),
           Field("technician_id", "Lab technician", "select", lookup="lab_technician",
                 help="The trigger checks that the lab records the same employee and name"),
           Field("linked_on", "Linked on", "date", default="today"),
           Field("onboarded_on", "Onboarded on", "date", required=False,
                 help="Filled by pr_onboard_lab_technicians (Stage D)")],
          """SELECT l.employee_id AS _k_employee_id,
                    e.full_name AS "Employee", p.title AS "HR position",
                    t.full_name AS "Lab technician", t.specialty AS "Specialty",
                    l.linked_on AS "Linked on", l.onboarded_on AS "Onboarded on"
             FROM employee_lab_technician l
             JOIN employee e           ON e.employee_id   = l.employee_id
             JOIN position p           ON p.position_id   = e.position_id
             LEFT JOIN lab.lab_technician t ON t.technician_id = l.technician_id""",
          sort="Employee", profile=True, effects="lab_link"),

    Table("lab_department_map", "lab_department_map", "Lab department ↔ HR department", G_LINK, "map",
          ["lab_department_name"],
          [Field("lab_department_name", "Department name in the lab", "text", maxlength=100,
                 datalist="lab_department_name", key_lookup="mapped_lab_department"),
           Field("department_id", "HR department", "select", lookup="department")],
          """SELECT m.lab_department_name AS _k_lab_department_name,
                    m.lab_department_name AS "Name in the lab system",
                    d.name AS "HR department", d.department_type AS "Type",
                    (SELECT count(*) FROM lab.lab_order o
                     WHERE o.requested_department = m.lab_department_name) AS "Lab orders"
             FROM lab_department_map m
             JOIN department d ON d.department_id = m.department_id""",
          sort="Name in the lab system"),

    # ------------------------------------------------------------------ Audit (Stage D)
    Table("salary_audit", "salary_audit", "Salary audit", G_AUDIT, "shield",
          ["audit_id"],
          [Field("audit_id", "Audit entry", "int", serial=True)],
          """SELECT a.audit_id AS _k_audit_id,
                    a.changed_at AS "Changed at", e.full_name AS "Employee",
                    c.start_date AS "Contract from",
                    a.old_salary AS "Old salary", a.new_salary AS "New salary",
                    a.change_pct AS "Change pct", a.changed_by AS "Changed by"
             FROM salary_audit a
             JOIN employee e ON e.employee_id = a.employee_id
             JOIN contract c ON c.contract_id = a.contract_id""",
          sort="Changed at", desc=True, insert=False, update=False,
          note="Rows are written only by the trigger trg_contract_salary_guard whenever a contract "
               "salary changes, so the screen allows viewing and deleting only."),

    # ------------------------------------------------------------------ Lab system (foreign tables)
    Table("lab_technician", "lab.lab_technician", "Lab technicians", G_LAB, "flask",
          ["technician_id"],
          [Field("technician_id", "Technician", "int")],
          """SELECT t.technician_id AS _k_technician_id,
                    t.full_name AS "Technician", t.specialty AS "Specialty",
                    CASE WHEN t.active = 1 THEN 'Active' ELSE 'Inactive' END AS "Status",
                    e.full_name AS "HR employee", p.title AS "HR position"
             FROM lab.lab_technician t
             LEFT JOIN employee_lab_technician l ON l.technician_id = t.technician_id
             LEFT JOIN employee e ON e.employee_id = l.employee_id
             LEFT JOIN position p ON p.position_id = e.position_id""",
          sort="Technician", readonly=True),

    Table("lab_order", "lab.lab_order", "Lab orders", G_LAB, "clipboard",
          ["order_id"],
          [Field("order_id", "Order", "int")],
          """SELECT v.order_id AS _k_order_id,
                    v.ordered_at AS "Ordered at",
                    CASE v.priority WHEN 1 THEN 'Urgent' WHEN 2 THEN 'High' ELSE 'Routine' END AS "Priority",
                    v.order_status AS "Status", v.patient_name AS "Patient",
                    COALESCE(d.name, '—') AS "Requested by (HR department)",
                    v.technician_name AS "Technician", v.tests AS "Tests", v.total_price AS "Price"
             FROM v_lab_order_overview v
             LEFT JOIN department d ON d.department_id = v.hr_department_id""",
          sort="Ordered at", desc=True, readonly=True),

    Table("lab_patient", "lab.patient", "Patients", G_LAB, "heart",
          ["patient_id"],
          [Field("patient_id", "Patient", "int")],
          """SELECT p.patient_id AS _k_patient_id,
                    p.full_name AS "Patient", p.birth_date AS "Born", p.phone AS "Phone",
                    p.insurance_provider AS "Insurance"
             FROM lab.patient p""",
          sort="Patient", readonly=True),

    Table("lab_test", "lab.lab_test", "Lab test catalog", G_LAB, "beaker",
          ["test_id"],
          [Field("test_id", "Test", "int")],
          """SELECT t.test_id AS _k_test_id,
                    t.test_name AS "Test", t.category AS "Category", t.specimen_type AS "Specimen",
                    t.standard_price AS "Price",
                    CASE WHEN t.active = 1 THEN 'Active' ELSE 'Inactive' END AS "Status"
             FROM lab.lab_test t""",
          sort="Test", readonly=True),

    Table("lab_contains", "lab.contains", "Tests in orders", G_LAB, "list",
          ["order_id", "test_id"],
          [Field("order_id", "Order", "int"), Field("test_id", "Test", "int")],
          """SELECT c.order_id AS _k_order_id, c.test_id AS _k_test_id,
                    o.ordered_at AS "Ordered at", p.full_name AS "Patient", t.test_name AS "Test",
                    c.test_status AS "Status", c.result_summary AS "Result"
             FROM lab.contains c
             JOIN lab.lab_order o ON o.order_id   = c.order_id
             JOIN lab.patient p   ON p.patient_id = o.patient_id
             JOIN lab.lab_test t  ON t.test_id    = c.test_id""",
          sort="Ordered at", desc=True, readonly=True),
]

LAB_NOTE = ("This table belongs to the Lab system. It is read live through postgres_fdw "
            "(integration method B) and the connection is read-only, so it can be viewed "
            "but not changed from the HR application.")
for _t in TABLES:
    if _t.readonly:
        _t.note = LAB_NOTE

BY_SLUG = {t.slug: t for t in TABLES}
TITLES = {t.name: t.title for t in TABLES}
GROUPS = []
for _t in TABLES:
    if _t.group not in GROUPS:
        GROUPS.append(_t.group)
