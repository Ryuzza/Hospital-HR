"""Database access for the Hospital HR GUI.

One connection is opened per web request with the login details the user
entered on the login screen. The details are kept only in this process'
memory (never in a cookie and never on disk).
"""
import re
import secrets

import psycopg
from psycopg import errors, sql

# token -> connection parameters (host, port, dbname, user, password)
_LOGINS = {}


def save_login(params):
    token = secrets.token_urlsafe(24)
    _LOGINS[token] = params
    return token


def get_login(token):
    return _LOGINS.get(token) if token else None


def forget_login(token):
    _LOGINS.pop(token, None)


class Db:
    """A short-lived connection. Every NOTICE the server sends (RAISE NOTICE
    in the Stage D programs) is collected in self.notices."""

    def __init__(self, params):
        self.notices = []
        self.conn = psycopg.connect(**params, connect_timeout=5,
                                    application_name="hospital_hr_gui")
        self.conn.add_notice_handler(self._on_notice)

    def _on_notice(self, diag):
        if diag.severity_nonlocalized in ("NOTICE", "INFO", "WARNING"):
            self.notices.append(diag.message_primary)

    # -- queries -------------------------------------------------------
    def query(self, query, args=None):
        """Run a query, return (column names, rows)."""
        with self.conn.cursor() as cur:
            cur.execute(query, args)
            if cur.description is None:
                return [], []
            return [d.name for d in cur.description], cur.fetchall()

    def rows(self, query, args=None):
        return self.query(query, args)[1]

    def one(self, query, args=None):
        rows = self.rows(query, args)
        return rows[0] if rows else None

    def value(self, query, args=None):
        row = self.one(query, args)
        return row[0] if row else None

    def execute(self, query, args=None):
        """Run a DML statement, return the number of rows it changed."""
        with self.conn.cursor() as cur:
            cur.execute(query, args)
            return cur.rowcount

    def commit(self):
        self.conn.commit()

    def rollback(self):
        self.conn.rollback()

    def close(self):
        try:
            self.conn.close()
        except Exception:
            pass

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.close()


def ident(name):
    """A table name such as 'employee' or 'lab.patient' as an SQL identifier."""
    return sql.Identifier(*name.split("."))


# ---------------------------------------------------------------------
# Friendly error messages
# ---------------------------------------------------------------------
# The CHECK constraints of Stages A-D, in words.
CHECK_RULES = {
    "chk_employee_email": "The e-mail address is not valid (it must look like name@domain.suffix).",
    "chk_employee_hire_date": "The hire date cannot be before 01/01/2000.",
    "chk_shift_time_format": "Shift times must be written as HH:MM.",
    "chk_department_type": "The department type must be Administrative, Clinical or Laboratory.",
    "chk_contract_last_raise": "The date of the last raise cannot be before the start of the contract.",
    "contract_check": "The end date of a contract cannot be before its start date.",
    "contract_salary_check": "The salary must be greater than 0.",
    "department_budget_check": "The budget cannot be negative.",
    "employee_certification_check": "The expiry date must be after the issue date.",
    "fulltime_employee_annual_leave_days_check": "Annual leave days cannot be negative.",
    "parttime_employee_hourly_rate_check": "The hourly rate must be greater than 0.",
    "parttime_employee_max_weekly_hours_check": "Weekly hours must be between 1 and 40.",
    "position_pay_grade_check": "The pay grade must be greater than 0.",
}

def friendly_error(db, exc, titles):
    """Turn a database error into a sentence for the user.

    titles: table name -> screen title, used to name the referencing table.
    Errors raised by our triggers (RAISE EXCEPTION) already carry a clear
    message, so their text is shown as it is.
    """
    diag = getattr(exc, "diag", None)
    primary = (diag.message_primary if diag and diag.message_primary else str(exc)).strip()
    detail = (diag.message_detail or "") if diag else ""

    if isinstance(exc, errors.ForeignKeyViolation):
        m = re.search(r'referenced from table "(\w+)"', detail)
        if m:
            return ("This record cannot be deleted or have its key changed: it is still used in "
                    f"“{titles.get(m.group(1), m.group(1))}”. Delete or change those records first.")
        m = re.search(r'is not present in table "(\w+)"', detail)
        if m:
            return f"The selected value does not exist in “{titles.get(m.group(1), m.group(1))}”."
    if isinstance(exc, errors.UniqueViolation):
        m = re.search(r"Key \((.+?)\)=\((.+?)\)", detail)
        if m:
            return f"A record with {m.group(1).replace('_', ' ')} = {m.group(2)} already exists."
        return "A record with the same key already exists."
    if isinstance(exc, errors.NotNullViolation) and diag and diag.column_name:
        return f"The field “{diag.column_name.replace('_', ' ')}” is required."
    if isinstance(exc, errors.CheckViolation) and diag and diag.constraint_name in CHECK_RULES:
        return CHECK_RULES[diag.constraint_name]
    if isinstance(exc, errors.CheckViolation) and diag and diag.constraint_name:
        # another CHECK constraint: show its rule
        try:
            db.rollback()
            rule = db.value("SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE conname = %s",
                            (diag.constraint_name,))
        except Exception:
            rule = None
        if rule:
            return f"The value breaks the rule {rule.replace('CHECK ', '')}."
    if isinstance(exc, psycopg.OperationalError):
        return f"Cannot reach the database: {primary}"
    return primary
