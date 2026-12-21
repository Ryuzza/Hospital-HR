"""Hospital HR - Stage E: a graphical interface for the integrated database.

Run:  python app.py      (then the browser opens http://127.0.0.1:5000)

Screens:
  /login                  login with the PostgreSQL user of the HR database
  /                       home screen - entry to every screen of the system
  /t/<table>              list of a table (search, sort, pages)
  /t/<table>/new          insert
  /t/<table>/edit         update: enter the key, the system loads the other fields
  /t/<table>/delete       delete (with a confirmation)
  /employee/<id>          employee profile (data from all the tables + the lab)
  /queries                Stage B queries (and Stage C view queries)
  /programs               Stage D functions and procedures
"""
import datetime as dt
import decimal
import os
import secrets
import threading
import time
import webbrowser
from functools import wraps

import psycopg
from flask import (Flask, abort, flash, g, jsonify, redirect, render_template,
                   request, session, url_for)
from psycopg import sql

from db import Db, forget_login, friendly_error, get_login, ident, save_login
from icons import icon
from reports import PROGRAM_BY_ID, PROGRAMS, QUERIES, QUERY_BY_ID
from schema import BY_SLUG, GROUPS, LOOKUPS, TABLES, TITLES

app = Flask(__name__)
app.secret_key = os.environ.get("HR_GUI_SECRET") or secrets.token_hex(32)

PAGE_SIZE = 25
MAX_ROWS = 2000           # rows shown for one query result


# =====================================================================
# Display helpers
# =====================================================================
def fmt(value, column=""):
    """A value as the user should read it."""
    if value is None:
        return "—"
    if isinstance(value, bool):
        return "Yes" if value else "No"
    if isinstance(value, decimal.Decimal):
        if value == value.to_integral_value() and value.as_tuple().exponent >= 0:
            value = int(value)
        else:
            return f"{value:,.2f}"
    if isinstance(value, int):
        if "year" in column.lower() or "grade" in column.lower() or "month" in column.lower():
            return str(value)
        return f"{value:,}"
    if isinstance(value, float):
        return f"{value:,.2f}"
    if isinstance(value, dt.datetime):
        return value.strftime("%d/%m/%Y %H:%M")
    if isinstance(value, dt.date):
        return value.strftime("%d/%m/%Y")
    return str(value)


BADGES = {
    "Full-time": "blue", "Part-time": "violet", "Not set": "grey", "Not onboarded": "grey",
    "Active": "green", "Ended": "grey", "Inactive": "grey",
    "Valid": "green", "No expiry": "teal", "Expiring soon": "amber", "Expired": "red",
    "Urgent": "red", "High": "amber", "Routine": "grey",
    "completed": "green", "pending": "amber", "in_progress": "blue", "cancelled": "grey",
    "Administrative": "grey", "Clinical": "blue", "Laboratory": "violet",
}
BADGE_COLUMNS = {"Employment", "Status", "Type", "Priority", "order_status",
                 "employment_type", "hr_department_type"}


def badge(value, column):
    if column in BADGE_COLUMNS and value is not None:
        return BADGES.get(str(value), "grey")
    return None


def key_value(v):
    return v.isoformat() if isinstance(v, (dt.date, dt.datetime)) else str(v)


@app.context_processor
def inject_helpers():
    nav = [(grp, [t for t in TABLES if t.group == grp]) for grp in GROUPS]
    login = g.get("login")
    return dict(icon=icon, fmt=fmt, badge=badge, nav=nav, login=login,
                key_value=key_value, today=dt.date.today().isoformat())


# =====================================================================
# Login
# =====================================================================
def login_required(view):
    @wraps(view)
    def wrapper(*args, **kwargs):
        params = get_login(session.get("token"))
        if not params:
            return redirect(url_for("login", next=request.full_path))
        g.login = params
        return view(*args, **kwargs)
    return wrapper


def open_db():
    return Db(g.login)


@app.errorhandler(psycopg.OperationalError)
def db_unreachable(exc):
    return render_template("error.html", message=f"Cannot reach the database: {exc}"), 503


@app.route("/login", methods=["GET", "POST"])
def login():
    form = dict(host=os.environ.get("HR_DB_HOST", "localhost"),
                port=os.environ.get("HR_DB_PORT", "5432"),
                dbname=os.environ.get("HR_DB_NAME", "hospital_hr"),
                user=os.environ.get("HR_DB_USER", "hr_admin"))
    error = None
    if request.method == "POST":
        form = {k: request.form.get(k, "").strip() for k in ("host", "port", "dbname", "user")}
        params = dict(form, password=request.form.get("password", ""))
        try:
            with Db(params) as db:
                if not db.value("SELECT to_regclass('public.employee') IS NOT NULL"):
                    raise ValueError("This database has no Hospital HR tables.")
        except psycopg.OperationalError as exc:
            text = str(exc)
            if "password authentication failed" in text:
                error = "Wrong user name or password."
            elif "does not exist" in text:
                error = text.split("FATAL:")[-1].strip()
            else:
                error = "Cannot connect to the database server. Check the host and port, and that the server is running."
        except ValueError as exc:
            error = str(exc)
        else:
            session.clear()
            session["token"] = save_login(params)
            flash(f"Welcome, {params['user']}! You are connected to “{params['dbname']}”.", "success")
            nxt = request.args.get("next") or ""
            return redirect(nxt if nxt.startswith("/") and not nxt.startswith("//") else url_for("home"))
    return render_template("login.html", form=form, error=error)


@app.route("/logout")
def logout():
    forget_login(session.get("token"))
    session.clear()
    flash("You have been logged out.", "info")
    return redirect(url_for("login"))


# =====================================================================
# Home
# =====================================================================
@app.route("/")
@login_required
def home():
    counts, lab_ok = {}, True
    with open_db() as db:
        kpi = db.one("""
            SELECT (SELECT count(*) FROM employee),
                   (SELECT count(*) FROM department),
                   (SELECT count(*) FROM contract WHERE end_date IS NULL OR end_date >= CURRENT_DATE),
                   (SELECT count(*) FROM employee_lab_technician),
                   (SELECT count(*) FROM employee_certification
                    WHERE expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 90),
                   (SELECT count(*) FROM salary_audit)""")
        for t in TABLES:
            try:
                counts[t.slug] = db.value(sql.SQL("SELECT count(*) FROM {}").format(ident(t.name)))
            except psycopg.Error:
                db.rollback()
                counts[t.slug] = None
                lab_ok = False
        by_type = db.rows("""
            SELECT d.department_type, count(e.employee_id)
            FROM department d LEFT JOIN employee e ON e.department_id = d.department_id
            GROUP BY d.department_type ORDER BY 2 DESC""")
        employment = db.one("""
            SELECT (SELECT count(*) FROM fulltime_employee), (SELECT count(*) FROM parttime_employee),
                   (SELECT count(*) FROM employee e
                    WHERE NOT EXISTS (SELECT 1 FROM fulltime_employee f WHERE f.employee_id = e.employee_id)
                      AND NOT EXISTS (SELECT 1 FROM parttime_employee p WHERE p.employee_id = e.employee_id))""")
        audit = db.rows("""
            SELECT a.changed_at, e.full_name, a.old_salary, a.new_salary, a.change_pct, e.employee_id
            FROM salary_audit a JOIN employee e ON e.employee_id = a.employee_id
            ORDER BY a.changed_at DESC, a.audit_id DESC LIMIT 6""")
    return render_template("home.html", kpi=kpi, counts=counts, lab_ok=lab_ok,
                           by_type=by_type, employment=employment, audit=audit)


# =====================================================================
# Generic table screens
# =====================================================================
def get_table(slug):
    t = BY_SLUG.get(slug)
    if not t:
        abort(404)
    return t


def lookup(db, name, parent=None):
    cache = g.setdefault("lookups", {})
    if (name, parent) not in cache:
        query = LOOKUPS[name]
        cache[(name, parent)] = db.rows(query, (parent,)) if parent is not None else db.rows(query)
    return cache[(name, parent)]


def read_key(t, src, prefix="k_"):
    key = {}
    for k in t.key:
        v = (src.get(prefix + k) or "").strip()
        if not v:
            return None
        key[k] = v
    return key


def where_key(t, key, prefix=""):
    cond = sql.SQL(" AND ").join(sql.SQL("{} = %s").format(sql.Identifier(prefix + k)) for k in t.key)
    return cond, [key[k] for k in t.key]


def key_args(t, key):
    return {f"k_{k}": key_value(key[k]) for k in t.key}


def flash_notices(db):
    for n in db.notices[:20]:
        flash(n, "notice")
    if len(db.notices) > 20:
        flash(f"... and {len(db.notices) - 20} more messages from the database.", "notice")


def trigger_effects(db, t):
    """Messages that show what the Stage C / Stage D triggers did."""
    out = []
    if t.effects == "salary_audit":
        for old, new, pct in db.rows("""SELECT old_salary, new_salary, change_pct FROM salary_audit
                                        WHERE changed_at = now() ORDER BY audit_id"""):
            out.append(f"Trigger trg_contract_salary_guard approved the salary change "
                       f"{fmt(old)} → {fmt(new)} ({pct:+.2f}%) and wrote it to the salary audit.")
    elif t.effects == "shift_check":
        out.append("Trigger trg_employee_shift_check approved the shift: the employee was already hired, "
                   "has an active contract, has no overlapping shift and is within the weekly-hours limit.")
    elif t.effects == "lab_link":
        out.append("Trigger trg_check_employee_lab_technician confirmed the technician in the lab system "
                   "(same employee number and the same name).")
    return out


def field_options(db, t, mode, record=None):
    """The options of every drop-down on the form."""
    opts = {}
    for f in t.fields:
        if f.parent:                       # contract: employee first, then the contract
            continue
        if f.kind == "select" and f.lookup:
            name = f.insert_lookup if mode == "new" else f.lookup
            opts[f.name] = lookup(db, name)
            # on "new", keep a preselected value that the filtered list does not have
            if mode == "new" and record and record.get(f.name) and name != f.lookup:
                if not any(str(v) == str(record[f.name]) for v, _ in opts[f.name]):
                    opts[f.name] = lookup(db, f.lookup)
        if f.datalist:
            opts[f.name + "__list"] = lookup(db, f.datalist)
    return opts


def key_options(db, t, key=None):
    opts = {}
    for f in t.key_fields:
        if f.parent:
            parent_label, parent_lookup = f.parent
            opts[f.name + "__parent"] = lookup(db, parent_lookup)
            parent_id = None
            if key:
                parent_id = db.value(sql.SQL("SELECT employee_id FROM {} WHERE {} = %s")
                                     .format(ident(t.name), sql.Identifier(f.name)), (key[f.name],))
            opts[f.name + "__parent_value"] = parent_id
            opts[f.name] = lookup(db, f.lookup, parent_id) if parent_id else []
        elif f.key_lookup:
            opts[f.name] = lookup(db, f.key_lookup)
    return opts


@app.route("/t/<slug>")
@login_required
def table_list(slug):
    t = get_table(slug)
    q = request.args.get("q", "").strip()
    sort = request.args.get("sort") or t.sort
    desc = request.args.get("dir", "desc" if (sort == t.sort and t.desc) else "asc") == "desc"
    try:
        page = max(1, int(request.args.get("page", 1)))
    except ValueError:
        page = 1
    base = sql.SQL(t.list_sql)
    error = None
    with open_db() as db:
        cols, _ = db.query(sql.SQL("SELECT * FROM ({}) t LIMIT 0").format(base))
        show = [c for c in cols if not c.startswith("_k_")]
        if sort not in show:
            sort = show[0]
        where, args = sql.SQL(""), []
        if q:
            where = sql.SQL("WHERE ") + sql.SQL(" OR ").join(
                sql.SQL("{}::text ILIKE %s").format(sql.Identifier(c)) for c in show)
            args = [f"%{q}%"] * len(show)
        try:
            total = db.value(sql.SQL("SELECT count(*) FROM ({}) t {}").format(base, where), args)
            pages = max(1, -(-total // PAGE_SIZE))
            page = min(page, pages)
            order = sql.SQL("ORDER BY {} {} NULLS LAST").format(sql.Identifier(sort),
                                                               sql.SQL("DESC" if desc else "ASC"))
            cols, rows = db.query(sql.SQL("SELECT * FROM ({}) t {} {} LIMIT %s OFFSET %s")
                                  .format(base, where, order), args + [PAGE_SIZE, (page - 1) * PAGE_SIZE])
        except psycopg.Error as exc:
            db.rollback()
            error = friendly_error(db, exc, TITLES)
            total, pages, rows = 0, 1, []
    key_idx = [cols.index("_k_" + k) for k in t.key] if rows else []
    show_idx = [i for i, c in enumerate(cols) if not c.startswith("_k_")]
    items = [dict(key={k: key_value(r[i]) for k, i in zip(t.key, key_idx)},
                  values=[r[i] for i in show_idx]) for r in rows]
    return render_template("list.html", t=t, show=show, items=items, q=q, sort=sort, desc=desc,
                           page=page, pages=pages, total=total, error=error, page_size=PAGE_SIZE)


def missing_required(t, values, mode):
    for f in t.fields:
        if f.serial or not f.required:
            continue
        if mode == "edit" and f.name in t.key and not t.editable_key:
            continue
        if values.get(f.name) in (None, ""):
            return f.label
    return None


def form_values(t, form, mode):
    vals = {}
    for f in t.fields:
        if f.serial:
            continue
        if mode == "edit" and f.name in t.key and not t.editable_key:
            continue
        raw = (form.get(f.name) or "").strip()
        vals[f.name] = raw if raw != "" else None
    return vals


@app.route("/t/<slug>/new", methods=["GET", "POST"])
@login_required
def table_new(slug):
    t = get_table(slug)
    if not t.can_insert:
        abort(403)
    error = None
    with open_db() as db:
        if request.method == "POST":
            values = form_values(t, request.form, "new")
            missing = missing_required(t, values, "new")
            if missing:
                error = f"Please fill in “{missing}”."
            else:
                cols = list(values)
                query = sql.SQL("INSERT INTO {} ({}) VALUES ({}) RETURNING {}").format(
                    ident(t.name), sql.SQL(", ").join(map(sql.Identifier, cols)),
                    sql.SQL(", ").join(sql.Placeholder() * len(cols)),
                    sql.SQL(", ").join(map(sql.Identifier, t.key)))
                try:
                    with db.conn.cursor() as cur:
                        cur.execute(query, [values[c] for c in cols])
                        new_key = dict(zip(t.key, cur.fetchone()))
                    effects = trigger_effects(db, t)
                    db.commit()
                except psycopg.Error as exc:
                    db.rollback()
                    error = friendly_error(db, exc, TITLES)
                else:
                    flash(f"The new record was added to “{t.title}”.", "success")
                    for e in effects:
                        flash(e, "effect")
                    flash_notices(db)
                    return redirect(url_for("table_edit", slug=t.slug, **key_args(t, new_key)))
            record = values
        else:
            record = {}
            for f in t.fields:
                if f.auto_id:
                    record[f.name] = db.value(sql.SQL("SELECT COALESCE(MAX({}), 0) + 1 FROM {}")
                                              .format(sql.Identifier(f.name), ident(t.name)))
                elif f.default == "today":
                    record[f.name] = dt.date.today().isoformat()
                elif f.default is not None:
                    record[f.name] = f.default
                if request.args.get(f.name):            # prefilled from another screen
                    record[f.name] = request.args[f.name]
        opts = field_options(db, t, "new", record)
    return render_template("form.html", t=t, mode="new", record=record, opts=opts, error=error)


@app.route("/t/<slug>/edit", methods=["GET", "POST"])
@login_required
def table_edit(slug):
    t = get_table(slug)
    if not t.can_update:
        abort(403)
    error, record = None, None
    key = read_key(t, request.args)
    with open_db() as db:
        if request.method == "POST":
            old_key = read_key(t, request.form, prefix="old_")
            values = form_values(t, request.form, "edit")
            missing = missing_required(t, values, "edit")
            if not old_key:
                error = "The record to update is missing - load it again by its key."
            elif missing:
                error = f"Please fill in “{missing}”."
            else:
                cond, args = where_key(t, old_key)
                query = sql.SQL("UPDATE {} SET {} WHERE {}").format(
                    ident(t.name),
                    sql.SQL(", ").join(sql.SQL("{} = %s").format(sql.Identifier(c)) for c in values),
                    cond)
                try:
                    changed = db.execute(query, list(values.values()) + args)
                    effects = trigger_effects(db, t)
                    db.commit()
                except psycopg.Error as exc:
                    db.rollback()
                    error = friendly_error(db, exc, TITLES)
                else:
                    if not changed:
                        flash("No record was updated - it may have been deleted meanwhile.", "error")
                        return redirect(url_for("table_edit", slug=t.slug))
                    flash(f"The changes to “{t.title}” were saved.", "success")
                    for e in effects:
                        flash(e, "effect")
                    flash_notices(db)
                    new_key = {k: values.get(k, old_key[k]) for k in t.key}
                    return redirect(url_for("table_edit", slug=t.slug, **key_args(t, new_key)))
            key = old_key
            record = dict(old_key or {}, **values)
        elif key:
            cond, args = where_key(t, key)
            names = [f.name for f in t.fields]
            try:
                row = db.one(sql.SQL("SELECT {} FROM {} WHERE {}").format(
                    sql.SQL(", ").join(map(sql.Identifier, names)), ident(t.name), cond), args)
            except psycopg.Error as exc:
                db.rollback()
                row, error = None, friendly_error(db, exc, TITLES)
            if row:
                record = {n: (key_value(v) if isinstance(v, (dt.date, dt.datetime)) else v)
                          for n, v in zip(names, row)}
            elif not error:
                error = "No record was found with this key."
        kopts = key_options(db, t, key if record else None)
        opts = field_options(db, t, "edit", record) if record is not None else {}
    return render_template("form.html", t=t, mode="edit", key=key, record=record, opts=opts,
                           kopts=kopts, error=error)


@app.route("/t/<slug>/delete", methods=["GET", "POST"])
@login_required
def table_delete(slug):
    t = get_table(slug)
    if not t.can_delete:
        abort(403)
    error, shown = None, None
    key = read_key(t, request.form if request.method == "POST" else request.args)
    with open_db() as db:
        if request.method == "POST" and key:
            cond, args = where_key(t, key)
            try:
                n = db.execute(sql.SQL("DELETE FROM {} WHERE {}").format(ident(t.name), cond), args)
                db.commit()
            except psycopg.Error as exc:
                db.rollback()
                error = friendly_error(db, exc, TITLES)
            else:
                if n:
                    flash(f"The record was deleted from “{t.title}”.", "success")
                else:
                    flash("Nothing was deleted - the record does not exist any more.", "error")
                flash_notices(db)
                return redirect(url_for("table_list", slug=t.slug))
        if key:
            cond, args = where_key(t, key, prefix="_k_")
            cols, rows = db.query(sql.SQL("SELECT * FROM ({}) t WHERE {}").format(sql.SQL(t.list_sql), cond), args)
            if rows:
                shown = [(c, v) for c, v in zip(cols, rows[0]) if not c.startswith("_k_")]
            elif not error:
                error = "No record was found with this key."
        kopts = key_options(db, t, key if shown else None)
    return render_template("delete.html", t=t, key=key, shown=shown, kopts=kopts, error=error)


@app.route("/api/options/<name>")
@login_required
def api_options(name):
    if name != "contracts_of_employee":
        abort(404)
    parent = request.args.get("parent") or None
    with open_db() as db:
        rows = lookup(db, name, parent) if parent else []
    return jsonify([[str(v), label] for v, label in rows])


# =====================================================================
# Employee profile
# =====================================================================
@app.route("/employee/<int:employee_id>")
@login_required
def employee_profile(employee_id):
    lab, raise_pct = None, None
    with open_db() as db:
        emp = db.one("""
            SELECT e.employee_id, e.full_name, e.email, e.hire_date, d.name, d.department_type,
                   p.title, p.pay_grade, f.annual_leave_days, f.pension_plan,
                   pt.hourly_rate, pt.max_weekly_hours,
                   CASE WHEN f.employee_id IS NOT NULL THEN 'Full-time'
                        WHEN pt.employee_id IS NOT NULL THEN 'Part-time' ELSE 'Not set' END
            FROM employee e
            JOIN department d ON d.department_id = e.department_id
            JOIN position p   ON p.position_id   = e.position_id
            LEFT JOIN fulltime_employee f  ON f.employee_id  = e.employee_id
            LEFT JOIN parttime_employee pt ON pt.employee_id = e.employee_id
            WHERE e.employee_id = %s""", (employee_id,))
        if not emp:
            abort(404)
        contracts = db.rows("""
            SELECT contract_id, start_date, end_date, salary, last_raise_on,
                   CASE WHEN end_date IS NULL OR end_date >= CURRENT_DATE THEN 'Active' ELSE 'Ended' END
            FROM contract WHERE employee_id = %s ORDER BY start_date DESC""", (employee_id,))
        certs = db.rows("""
            SELECT c.name, c.issuing_body, ec.issued_on, ec.expired_on,
                   CASE WHEN ec.expired_on IS NULL THEN 'No expiry'
                        WHEN ec.expired_on < CURRENT_DATE THEN 'Expired'
                        WHEN ec.expired_on <= CURRENT_DATE + 90 THEN 'Expiring soon'
                        ELSE 'Valid' END,
                   ec.certification_id
            FROM employee_certification ec JOIN certification c ON c.certification_id = ec.certification_id
            WHERE ec.employee_id = %s ORDER BY ec.issued_on DESC""", (employee_id,))
        shifts_total = db.value("SELECT count(*) FROM employee_shift WHERE employee_id = %s", (employee_id,))
        shifts = db.rows("""
            SELECT es.work_date, s.shift_name, s.start_time || '–' || s.end_time, es.shift_id
            FROM employee_shift es JOIN shift s ON s.shift_id = es.shift_id
            WHERE es.employee_id = %s ORDER BY es.work_date DESC LIMIT 10""", (employee_id,))
        audit = db.rows("""
            SELECT changed_at, old_salary, new_salary, change_pct, changed_by
            FROM salary_audit WHERE employee_id = %s ORDER BY changed_at DESC LIMIT 8""", (employee_id,))
        link = db.one("SELECT linked_on, onboarded_on FROM employee_lab_technician WHERE employee_id = %s",
                      (employee_id,))
        if link:
            try:
                lab = db.one("""
                    SELECT specialty, total_orders, completed_orders, open_orders, urgent_orders,
                           tests_in_orders, last_order_at
                    FROM v_hr_lab_staff WHERE employee_id = %s""", (employee_id,))
            except psycopg.Error:
                db.rollback()
        try:
            raise_pct = db.value("SELECT fn_calc_raise_pct(%s)", (employee_id,))
        except psycopg.Error:
            db.rollback()
    return render_template("profile.html", e=emp, contracts=contracts, certs=certs, shifts=shifts,
                           shifts_total=shifts_total, audit=audit, link=link, lab=lab,
                           raise_pct=raise_pct)


# =====================================================================
# Queries (Stage B, Stage C)
# =====================================================================
@app.route("/queries")
@login_required
def queries():
    return render_template("queries.html", queries=QUERIES)


@app.route("/queries/<qid>", methods=["GET", "POST"])
@login_required
def run_query(qid):
    q = QUERY_BY_ID.get(qid) or abort(404)
    result, error = None, None
    run = q["kind"] == "select" or request.method == "POST"
    if run:
        mode = request.form.get("mode", "test")
        with open_db() as db:
            try:
                db.execute("SET statement_timeout = '120s'")
                audit_before = db.value("SELECT count(*) FROM salary_audit")
                started = time.perf_counter()
                with db.conn.cursor() as cur:
                    cur.execute(q["sql"])
                    cols = [d.name for d in cur.description] if cur.description else []
                    rows = cur.fetchall() if cur.description else []
                    rowcount = cur.rowcount
                ms = (time.perf_counter() - started) * 1000
                audit_new = db.value("SELECT count(*) FROM salary_audit") - audit_before
                if q["kind"] == "dml" and mode == "commit":
                    db.commit()
                else:
                    db.rollback()
                result = dict(cols=cols, rows=rows[:MAX_ROWS], total=len(rows), ms=ms,
                              rowcount=rowcount, mode=mode, audit_new=audit_new, notices=db.notices)
            except psycopg.Error as exc:
                db.rollback()
                error = friendly_error(db, exc, TITLES)
    return render_template("query_result.html", q=q, result=result, error=error)


# =====================================================================
# Programs (Stage D)
# =====================================================================
def programs_page(result=None, active=None, error=None, form=None):
    with open_db() as db:
        employees = lookup(db, "employee")
        departments = lookup(db, "department")
        lab_dept = db.value("SELECT department_id FROM department WHERE department_type = 'Laboratory' LIMIT 1")
        try:
            specialties = lookup(db, "specialty")
        except psycopg.Error:
            db.rollback()
            specialties = []
    return render_template("programs.html", programs=PROGRAMS, employees=employees,
                           departments=departments, specialties=specialties, lab_dept=lab_dept,
                           result=result, active=active, error=error, form=form or {})


@app.route("/programs")
@login_required
def programs():
    return programs_page()


@app.route("/programs/<pid>", methods=["POST"])
@login_required
def run_program(pid):
    p = PROGRAM_BY_ID.get(pid) or abort(404)
    f = request.form
    mode = f.get("mode", "test")
    result, error = dict(program=p, mode=mode), None
    try:
        with open_db() as db:
            started = time.perf_counter()
            if pid == "raise_pct":
                emp, as_of = f.get("employee_id"), f.get("as_of") or dt.date.today().isoformat()
                pct = db.value("SELECT fn_calc_raise_pct(%s::int, %s::date)", (emp, as_of))
                info = db.one("""
                    SELECT e.full_name, d.name, p.title, c.salary
                    FROM employee e
                    JOIN department d ON d.department_id = e.department_id
                    JOIN position p   ON p.position_id   = e.position_id
                    LEFT JOIN contract c ON c.employee_id = e.employee_id AND c.end_date IS NULL
                    WHERE e.employee_id = %s
                    ORDER BY c.start_date DESC NULLS LAST LIMIT 1""", (emp,))
                salary = info[3]
                result.update(pct=pct, name=info[0], department=info[1], position=info[2],
                              salary=salary, as_of=as_of, employee_id=emp,
                              new_salary=(salary * (1 + pct / 100)).quantize(decimal.Decimal("0.01"))
                              if salary is not None and pct is not None else None)
                db.rollback()
            elif pid == "staffing":
                spec, order = f.get("specialty") or None, f.get("order_by") or "workload"
                db.execute("SELECT fn_lab_staffing_report(%s, %s, 'gui_staff_cur')", (spec, order))
                cols, rows = db.query("FETCH ALL FROM gui_staff_cur")
                db.execute("CLOSE gui_staff_cur")
                db.commit()
                keep = [i for i, c in enumerate(cols) if c != "employee_id"]     # names, not numbers
                result.update(cols=[cols[i] for i in keep], rows=[[r[i] for i in keep] for r in rows],
                              specialty=spec or "All specialties", order_by=order)
            elif pid == "onboard":
                eff = f.get("effective") or dt.date.today().isoformat()
                before = db.one("""SELECT (SELECT count(*) FROM fulltime_employee), (SELECT count(*) FROM parttime_employee),
                                          (SELECT count(*) FROM contract),
                                          (SELECT budget FROM department WHERE department_type = 'Laboratory' LIMIT 1)""")
                cols, rows = db.query("CALL pr_onboard_lab_technicians(%s::date, 0, 0, 0, 0)", (eff,))
                after = db.one("""SELECT (SELECT count(*) FROM fulltime_employee), (SELECT count(*) FROM parttime_employee),
                                         (SELECT count(*) FROM contract),
                                         (SELECT budget FROM department WHERE department_type = 'Laboratory' LIMIT 1)""")
                result.update(outputs=list(zip(cols, rows[0])), effective=eff,
                              changes=[("New full-time employees", after[0] - before[0]),
                                       ("New part-time employees", after[1] - before[1]),
                                       ("New contracts", after[2] - before[2]),
                                       ("Laboratory budget", f"{fmt(before[3])} → {fmt(after[3])}")])
            elif pid == "raises":
                dept, as_of = f.get("department_id") or None, f.get("as_of") or dt.date.today().isoformat()
                cols, rows = db.query("CALL pr_apply_annual_raises(%s::int, %s::date, 0, 0, 0)",
                                      (dept, as_of))
                audit_cols, audit_rows = db.query("""
                    SELECT e.full_name AS employee, d.name AS department, a.old_salary, a.new_salary,
                           a.change_pct AS "change_%%"
                    FROM salary_audit a
                    JOIN employee e   ON e.employee_id   = a.employee_id
                    JOIN department d ON d.department_id = e.department_id
                    WHERE a.changed_at = now()
                    ORDER BY a.change_pct DESC, e.full_name LIMIT 200""", ())
                new_audit = db.value("SELECT count(*) FROM salary_audit WHERE changed_at = now()")
                dname = db.value("SELECT name FROM department WHERE department_id = %s", (dept,)) if dept else None
                result.update(outputs=list(zip(cols, rows[0])), as_of=as_of,
                              department=dname or "Whole hospital",
                              cols=audit_cols, rows=audit_rows, new_audit=new_audit)
            result["ms"] = (time.perf_counter() - started) * 1000
            result["notices"] = list(db.notices)
            if p["kind"] == "procedure":
                if mode == "commit":
                    db.commit()
                else:
                    db.rollback()
    except psycopg.Error as exc:
        with open_db() as db2:
            error = friendly_error(db2, exc, TITLES)
        result = None
    return programs_page(result=result, active=pid, error=error, form=f)


@app.errorhandler(404)
def not_found(_):
    return render_template("error.html", message="The page or record was not found."), 404


@app.errorhandler(403)
def forbidden(_):
    return render_template("error.html", message="This action is not allowed on this table."), 403


if __name__ == "__main__":
    port = int(os.environ.get("HR_GUI_PORT", "5000"))
    url = f"http://127.0.0.1:{port}/"
    print(f"Hospital HR is running at {url}  (press Ctrl+C to stop)")
    if not os.environ.get("HR_GUI_NO_BROWSER"):
        threading.Timer(1.2, webbrowser.open, (url,)).start()
    app.run(host="127.0.0.1", port=port, debug=False)
