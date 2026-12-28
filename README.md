# Hospital HR – Database Project

| | |
|-|-|
| **Course** | Database Systems |
| **System** | Hospital management system |
| **Selected unit** | Human Resources (HR) |
| **Submitted by** | David Uzan – 345470181<br>Ariel Yazdi – 329240709<br>Daniel Frank – 328300504 |

## Table of contents

| Stage | Sections |
|-|-|
| [**A – Design, build, data and backup**](#stage-a--design-build-data-population-and-backup) | [Introduction](#a1-introduction) · [ERD and DSD](#a2-erd-and-dsd) · [Design decisions](#a3-design-decisions) · [Data dictionary](#a4-data-dictionary) · [Why 3NF](#a5-normalization--why-the-schema-is-in-3nf) · [SQL scripts](#a6-sql-scripts) · [Data population](#a7-data-population--3-methods) · [Backup](#a8-backup-and-restore) · [Running](#a9-running-the-project) · [Notes](#a10-notes-and-known-limitations) |
| [**B – Queries and constraints**](#stage-b--queries-and-constraints) | [Queries in two forms](#b1-select-queries-written-in-two-forms) · [More queries](#b2-additional-select-queries) · [DELETE](#b3-delete-queries) · [UPDATE](#b4-update-queries) · [Rollback and commit](#b5-rollback-and-commit) · [Constraints](#b6-constraints) · [Indexes](#b7-indexes) · [Backup 2](#b8-backup-2) |
| [**C – Integration and views**](#stage-c--integration-method-b-foreign-tables-and-views) | [Received system](#c1-the-system-we-received) · [Its DSD](#c2-dsd-of-the-received-system) · [Reverse engineering](#c3-reverse-engineering--from-the-dsd-to-the-erd) · [Two ERDs](#c4-the-two-erds) · [Integrated ERD](#c5-integrated-erd-and-design-decisions) · [Integrate.sql](#c6-integratesql--building-the-integrated-database) · [Integrated DSD](#c7-integrated-dsd) · [Checks](#c8-checking-the-data) · [Stage B queries](#c9-stage-b-queries-on-the-integrated-database) · [Views](#c10-views) · [Backup 3](#c11-backup-3) · [Running](#c12-running-stage-c) · [Limitations](#c13-known-limitations) |
| [**D – Programming (PL/pgSQL)**](#stage-d--programming-plpgsql) | [AlterTable](#d1-changes-to-the-database--altertablesql) · [Overview](#d2-the-programs-and-the-programming-elements) · [Function 1](#d3-function-1--fn_calc_raise_pct) · [Function 2](#d4-function-2--fn_lab_staffing_report-ref-cursor) · [Procedure 1](#d5-procedure-1--pr_onboard_lab_technicians) · [Procedure 2](#d6-procedure-2--pr_apply_annual_raises) · [Trigger 1](#d7-trigger-1--trg_contract_salary_guard-update) · [Trigger 2](#d8-trigger-2--trg_employee_shift_check-insert--update) · [Helper](#d9-helper-function--fn_shift_minutes) · [Main 1](#d10-main-program-1--main1_labonboardingsql) · [Main 2](#d11-main-program-2--main2_annualraisessql) · [Backup 4](#d12-backup-4) · [Running](#d13-running-stage-d) · [Notes](#d14-notes) |
| [**E – Graphical user interface**](#stage-e--graphical-user-interface) | [Tools](#e1-tools-and-way-of-work) · [Running](#e2-running-the-application) · [Login and home](#e3-login-and-home-screen) · [Tables](#e4-table-screens--names-instead-of-numbers) · [Insert](#e5-insert) · [Update](#e6-update--fill-in-the-key-the-system-loads-the-rest) · [Delete](#e7-delete) · [Triggers](#e8-triggers-and-constraints-in-the-screens) · [Integration](#e9-integration-tables-and-the-lab-system) · [Profile](#e10-employee-profile) · [Queries](#e11-queries-screen-stage-b-stage-c) · [Programs](#e12-procedures-and-functions-screen-stage-d) · [Tests](#e13-tests) |

## Quick links

| What | Where |
|-|-|
| **ERD** | [HR ERD](DBProject_345470181_329240709_328300504/step%201/ERD.png) ([ERDPlus file](DBProject_345470181_329240709_328300504/step%201/project%20basnat%20HR%20ERD.erdplus)) · [Lab ERD](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_ERD.png) · [Integrated ERD](DBProject_345470181_329240709_328300504/step%203/diagrams/Integrated_ERD.png) |
| **DSD** | [HR DSD](DBProject_345470181_329240709_328300504/step%201/images/DSD.png) ([ERDPlus file](DBProject_345470181_329240709_328300504/step%201/project%20basnat%20HR-Relational%20Schema.erdplus)) · [Lab DSD](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_DSD.png) · [Integrated DSD](DBProject_345470181_329240709_328300504/step%203/diagrams/Integrated_DSD.png) |
| **SQL scripts** | A: [`createTables.sql`](DBProject_345470181_329240709_328300504/step%201/createTables.sql), [`dropTables.sql`](DBProject_345470181_329240709_328300504/step%201/dropTables.sql), [`insertTables.sql`](DBProject_345470181_329240709_328300504/step%201/insertTables.sql), [`selectAll.sql`](DBProject_345470181_329240709_328300504/step%201/selectAll.sql) · B: [`Queries.sql`](DBProject_345470181_329240709_328300504/step%202/Queries.sql), [`Constraints.sql`](DBProject_345470181_329240709_328300504/step%202/Constraints.sql), [`Index.sql`](DBProject_345470181_329240709_328300504/step%202/Index.sql), [`RollbackCommit.sql`](DBProject_345470181_329240709_328300504/step%202/RollbackCommit.sql) · C: [`Integrate.sql`](DBProject_345470181_329240709_328300504/step%203/Integrate.sql), [`Views.sql`](DBProject_345470181_329240709_328300504/step%203/Views.sql), [`Verify.sql`](DBProject_345470181_329240709_328300504/step%203/Verify.sql) · D: [all programs](DBProject_345470181_329240709_328300504/step%204) |
| **Data generation** | [Python script](DBProject_345470181_329240709_328300504/step%201/Programing/generate_data.py) · [Mockaroo files](DBProject_345470181_329240709_328300504/step%201/mockarooFiles) · [manual inserts](DBProject_345470181_329240709_328300504/step%201/ManualInsert/insert_manual.sql) |
| **Backups** | A: [backup 1](DBProject_345470181_329240709_328300504/step%201/backup/backup_2026-11-16.sql) · B: [backup 2](DBProject_345470181_329240709_328300504/step%202/backup/backup2_2026-11-23.sql) · C: [backup 3](DBProject_345470181_329240709_328300504/step%203/backup3.sql) · D: [backup 4](DBProject_345470181_329240709_328300504/step%204/backup4.sql) |
| **Application** | [Flask application (Python)](DBProject_345470181_329240709_328300504/step%205/app) · [how to run it](DBProject_345470181_329240709_328300504/step%205/HowToRun.md) |

---

# Stage A – Design, build, data population and backup

## A1. Introduction

The system manages the human-resources data of a hospital:

* **Departments** – location and budget.
* **Positions** – job titles and their pay grade.
* **Employees** – personal details, hire date, position and department. Every employee is either **full-time** or **part-time**, each with its own details.
* **Employment contracts** – an employee can have several contracts over time (start date, end date, salary).
* **Certifications** – which employee earned which certification, with issue and expiry dates.
* **Shifts** – shift types, and the schedule of who worked which shift on which date.

The system supports assigning employees to positions and departments, tracking contracts and salaries, finding certifications that are about to expire, and planning the shift schedule.

## A2. ERD and DSD

### ERD

![ERD](DBProject_345470181_329240709_328300504/step%201/images/ERDPLUS.png)

Source file: [ERD (.erdplus)](DBProject_345470181_329240709_328300504/step%201/project%20basnat%20HR%20ERD.erdplus)

### DSD (relational schema)

![DSD](DBProject_345470181_329240709_328300504/step%201/images/DSD.png)

Source file: [DSD (.erdplus)](DBProject_345470181_329240709_328300504/step%201/project%20basnat%20HR-Relational%20Schema.erdplus)

## A3. Design decisions

| Decision | Reason |
|-|-|
| **ISA hierarchy** `EMPLOYEE` → `FULLTIME_EMPLOYEE` / `PARTTIME_EMPLOYEE`, **disjoint** | An employee is either full-time or part-time, never both. Each type has attributes the other does not have (annual leave and pension vs. hourly rate and weekly hours). |
| ISA translated in the **E/R style** (one table per entity) | The subclass tables hold only their own attributes, with `employee_id` as both primary key and foreign key. Common attributes are stored once, in `EMPLOYEE`. `ON DELETE CASCADE` removes the subclass row when the employee is deleted. |
| **Weak entities** `EMPLOYEE_CERTIFICATION` and `EMPLOYEE_SHIFT` | They cannot be identified on their own. Their key is made of the keys of their owners (plus `work_date` for shifts). They implement the M:N relationships Employee–Certification and Employee–Shift. |
| `CONTRACT` is a separate entity, **1:N** with `EMPLOYEE` | An employee signs a new contract when the previous one ends, so the history is kept. |
| `end_date` (contract) and `expired_on` (certification) may be **NULL** | An open-ended contract has no end date. Some certifications never expire. |
| `DEPARTMENT.name` and `EMPLOYEE.email` are **UNIQUE** | No two departments share a name. Every employee has their own work e-mail. |
| Shift times stored as `VARCHAR(5)` in `HH:MM` format | ERDPlus has no TIME type in its list, so the time is kept as text. |
| **CHECK constraints** added by hand after the ERDPlus export | `pay_grade > 0`, `budget >= 0`, `salary > 0`, `hourly_rate > 0`, `0 < max_weekly_hours <= 40`, `annual_leave_days >= 0`, `end_date >= start_date`, `expired_on > issued_on`. |

## A4. Data dictionary

**POSITION** – a job position. One position is held by many employees.

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| position_id | INT | PK | Position identifier |
| title | VARCHAR(50) | NOT NULL | Job title |
| pay_grade | INT | NOT NULL, > 0 | Pay grade of the position |

**DEPARTMENT** – an organizational unit. One department has many employees.

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| department_id | INT | PK | Department identifier |
| name | VARCHAR(100) | NOT NULL, UNIQUE | Department name |
| location | VARCHAR(100) | NOT NULL | Location of the department |
| budget | NUMERIC(12,2) | NOT NULL, >= 0 | Department budget |

**EMPLOYEE** – a person employed by the hospital. Superclass of the ISA hierarchy.

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| employee_id | INT | PK | Employee identifier |
| full_name | VARCHAR(100) | NOT NULL | Full name |
| email | VARCHAR(100) | NOT NULL, UNIQUE | Work e-mail |
| hire_date | DATE | NOT NULL | Date the employee was hired |
| position_id | INT | FK → POSITION, NOT NULL | Position held |
| department_id | INT | FK → DEPARTMENT, NOT NULL | Department the employee works in |

**FULLTIME_EMPLOYEE** – details of full-time employees only (ISA of EMPLOYEE).

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| employee_id | INT | PK, FK → EMPLOYEE (ON DELETE CASCADE) | The employee |
| annual_leave_days | INT | NOT NULL, >= 0 | Annual leave entitlement |
| pension_plan | VARCHAR(50) | NOT NULL | Pension fund |

**PARTTIME_EMPLOYEE** – details of part-time employees only (ISA of EMPLOYEE).

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| employee_id | INT | PK, FK → EMPLOYEE (ON DELETE CASCADE) | The employee |
| hourly_rate | NUMERIC(6,2) | NOT NULL, > 0 | Pay per hour |
| max_weekly_hours | INT | NOT NULL, 1–40 | Maximum hours per week |

**CONTRACT** – an employment contract. Each contract belongs to exactly one employee.

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| contract_id | INT | PK | Contract identifier |
| start_date | DATE | NOT NULL | Contract start |
| salary | NUMERIC(10,2) | NOT NULL, > 0 | Monthly salary |
| end_date | DATE | NULL allowed, >= start_date | Contract end; NULL = open-ended |
| employee_id | INT | FK → EMPLOYEE, NOT NULL | The employee who signed it |

**CERTIFICATION** – a professional certification. M:N with `EMPLOYEE` through `EMPLOYEE_CERTIFICATION`.

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| certification_id | INT | PK | Certification identifier |
| name | VARCHAR(100) | NOT NULL | Certification name |
| issuing_body | VARCHAR(100) | NOT NULL | Organization that issues it |

**EMPLOYEE_CERTIFICATION** (weak entity) – an employee earned a certification.

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| certification_id | INT | PK, FK → CERTIFICATION | The certification |
| employee_id | INT | PK, FK → EMPLOYEE | The employee |
| issued_on | DATE | NOT NULL | Date awarded |
| expired_on | DATE | NULL allowed, > issued_on | Expiry date; NULL = never expires |

**SHIFT** – a type of work shift. M:N with `EMPLOYEE` through `EMPLOYEE_SHIFT`.

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| shift_id | INT | PK | Shift identifier |
| shift_name | VARCHAR(50) | NOT NULL | e.g. Morning, Night |
| start_time | VARCHAR(5) | NOT NULL | Start time, `HH:MM` |
| end_time | VARCHAR(5) | NOT NULL | End time, `HH:MM` |

**EMPLOYEE_SHIFT** (weak entity) – which employee worked which shift on which date.

| Column | Type | Constraints | Meaning |
|-|-|-|-|
| work_date | DATE | PK | Date of the shift |
| shift_id | INT | PK, FK → SHIFT | The shift |
| employee_id | INT | PK, FK → EMPLOYEE | The employee |

## A5. Normalization – why the schema is in 3NF

**Definition.** A table is in 3NF if for every non-trivial functional dependency `X → A`, either `X` is a superkey, or `A` is part of some candidate key. In simple words: every non-key column depends on the key, on the whole key, and on nothing but the key.

**Step 1 – 1NF.** Every column holds one atomic value. A list of certifications or shifts is not stored inside `EMPLOYEE`; each one is a separate row in `EMPLOYEE_CERTIFICATION` or `EMPLOYEE_SHIFT`.

**Step 2 – 2NF (no partial dependency).** This can only fail in a table with a composite key, and we have two:

* `EMPLOYEE_CERTIFICATION`, key `(certification_id, employee_id)`: the dates depend on **both** parts. The same employee has different dates for different certifications, and the same certification was issued to different employees on different dates.
* `EMPLOYEE_SHIFT`, key `(work_date, shift_id, employee_id)`: there are no columns outside the key.

**Step 3 – 3NF (no transitive dependency).** No non-key column determines another column. For every table we listed the functional dependencies (FDs) and checked the left side:

| Table | Functional dependencies | Why it is in 3NF |
|-|-|-|
| POSITION | position_id → title, pay_grade | The only left side is the primary key |
| DEPARTMENT | department_id → name, location, budget<br>name → department_id, location, budget | Both left sides are candidate keys (`name` is UNIQUE) |
| EMPLOYEE | employee_id → full_name, email, hire_date, position_id, department_id<br>email → employee_id and all the other columns | Both left sides are candidate keys (`email` is UNIQUE) |
| FULLTIME_EMPLOYEE | employee_id → annual_leave_days, pension_plan | The only left side is the primary key |
| PARTTIME_EMPLOYEE | employee_id → hourly_rate, max_weekly_hours | The only left side is the primary key |
| CONTRACT | contract_id → start_date, salary, end_date, employee_id | The only left side is the primary key |
| CERTIFICATION | certification_id → name, issuing_body | The only left side is the primary key |
| EMPLOYEE_CERTIFICATION | (certification_id, employee_id) → issued_on, expired_on | The left side is the whole key |
| SHIFT | shift_id → shift_name, start_time, end_time | The only left side is the primary key |
| EMPLOYEE_SHIFT | none | All the columns are part of the key |

**Conclusion:** the left side of every FD is a superkey. That is the condition of **BCNF**, which is stricter than 3NF, so every table is also in **3NF**.

**Example of what we avoided.** If `EMPLOYEE` also stored the department's location, we would have `employee_id → department_id → location`. This is a transitive dependency: the location would be repeated for every employee of the department, and moving a department would require updating many rows. That is why `EMPLOYEE` holds only `department_id`, and the location is stored once, in `DEPARTMENT`.

**Assumptions.** The FDs describe the rules of the hospital, not only the sample data:

* `title` does not determine `pay_grade`: the same title may exist at different pay grades.
* The `name` of a certification does not determine its `issuing_body`: several bodies may issue the same certification.
* `shift_name` does not determine the hours of the shift.

## A6. SQL scripts

| Script | Purpose |
|-|-|
| [`createTables.sql`](DBProject_345470181_329240709_328300504/step%201/createTables.sql) | Creates the 10 tables with all keys and constraints (ERDPlus export + CHECKs and ON DELETE CASCADE added by hand) |
| [`dropTables.sql`](DBProject_345470181_329240709_328300504/step%201/dropTables.sql) | Drops all the tables, child tables first, so a foreign key never blocks a drop |
| [`insertTables.sql`](DBProject_345470181_329240709_328300504/step%201/insertTables.sql) | All the data, in the correct order |
| [`selectAll.sql`](DBProject_345470181_329240709_328300504/step%201/selectAll.sql) | `SELECT *` from every table |

Example – the `EMPLOYEE` table after loading the data:

![SELECT from EMPLOYEE](DBProject_345470181_329240709_328300504/step%201/images/select_queries.png)

## A7. Data population – 3 methods

| Method | Tables (rows) | Files |
|-|-|-|
| 1. Manual INSERT | POSITION (500), SHIFT (500), CERTIFICATION (500) | [`insert_manual.sql`](DBProject_345470181_329240709_328300504/step%201/ManualInsert/insert_manual.sql) |
| 2. Mockaroo | DEPARTMENT (500), EMPLOYEE (1,000) | [`mockaroo_department.sql`](DBProject_345470181_329240709_328300504/step%201/mockarooFiles/mockaroo_department.sql), [`mockaroo_employee.sql`](DBProject_345470181_329240709_328300504/step%201/mockarooFiles/mockaroo_employee.sql) |
| 3. Python script | FULLTIME_EMPLOYEE (500), PARTTIME_EMPLOYEE (500), CONTRACT (**20,000**), EMPLOYEE_CERTIFICATION (2,000), EMPLOYEE_SHIFT (**20,000**) | [`generate_data.py`](DBProject_345470181_329240709_328300504/step%201/Programing/generate_data.py) → [`insert_programing.sql`](DBProject_345470181_329240709_328300504/step%201/Programing/insert_programing.sql) |

**Insert order** (because of the foreign keys): manual inserts → `DEPARTMENT` → `EMPLOYEE` → Python output. All of it is combined in [`insertTables.sql`](DBProject_345470181_329240709_328300504/step%201/insertTables.sql).

### Method 1 – Manual INSERT commands

Explicit `INSERT INTO ... VALUES (...)` commands: [`insert_manual.sql`](DBProject_345470181_329240709_328300504/step%201/ManualInsert/insert_manual.sql).

![Manual inserts](DBProject_345470181_329240709_328300504/step%201/images/method1_manual.png)

### Method 2 – Mockaroo

[Mockaroo](https://www.mockaroo.com) is a website that generates random test data. For each table we defined the fields and their types, chose the number of rows and the format **SQL**, and downloaded a file of `INSERT` commands. The setup steps are in [`MOCKAROO_SETUP.md`](DBProject_345470181_329240709_328300504/step%201/mockarooFiles/MOCKAROO_SETUP.md).

**DEPARTMENT – 500 rows** → [`mockaroo_department.sql`](DBProject_345470181_329240709_328300504/step%201/mockarooFiles/mockaroo_department.sql)

| Field | Mockaroo type | Values in the file |
|-|-|-|
| department_id | Row Number | 1–500 |
| name | Formula: `'Department ' + department_id` | unique names |
| location | City | random cities |
| budget | Number | about 50,000–5,000,000, 2 decimals |

![Mockaroo schema of DEPARTMENT](DBProject_345470181_329240709_328300504/step%201/images/method2_mockaroo_department.png)

The first rows of the file:

```sql
insert into DEPARTMENT (department_id, name, location, budget) values (1, 'Department 1', 'Piraí do Sul', 1832792.48);
insert into DEPARTMENT (department_id, name, location, budget) values (2, 'Department 2', 'Lewograran', 3576994.1);
```

**EMPLOYEE – 1,000 rows** → [`mockaroo_employee.sql`](DBProject_345470181_329240709_328300504/step%201/mockarooFiles/mockaroo_employee.sql)

| Field | Mockaroo type | Values in the file |
|-|-|-|
| employee_id | Row Number | 1–1,000 |
| full_name | Full Name | random names |
| email | Formula: the name in lower case with dots, plus the employee number | unique, `first.last<id>@hospital.co.il` |
| hire_date | Datetime | 2005–2025, `yyyy-mm-dd` |
| position_id | Number | 1–500 |
| department_id | Number | 1–500 |

![Mockaroo schema of EMPLOYEE](DBProject_345470181_329240709_328300504/step%201/images/method2_mockaroo_employee.png)

The first rows of the file:

```sql
insert into EMPLOYEE (employee_id, full_name, email, hire_date, position_id, department_id) values (1, 'Reinhold Jayne', 'reinhold.jayne1@hospital.co.il', '2020-06-29', 26, 347);
insert into EMPLOYEE (employee_id, full_name, email, hire_date, position_id, department_id) values (2, 'Darby Camocke', 'darby.camocke2@hospital.co.il', '2023-09-17', 488, 108);
```

### Method 3 – Python script

Code: [`generate_data.py`](DBProject_345470181_329240709_328300504/step%201/Programing/generate_data.py). Output: [`insert_programing.sql`](DBProject_345470181_329240709_328300504/step%201/Programing/insert_programing.sql).

The script reads each employee's `hire_date` from the Mockaroo file and generates:

* **FULLTIME / PARTTIME:** the 1,000 employees are split randomly, 500 each, so every employee is in exactly one subclass.
* **CONTRACT (20,000):** consecutive contracts that do not overlap and start on the hire date. Employees with longer tenure get more contracts, some last contracts are open-ended (NULL), and the salary rises over time.
* **EMPLOYEE_CERTIFICATION (2,000):** two different certifications per employee, issued after the hire date; 20% never expire.
* **EMPLOYEE_SHIFT (20,000):** 20 different work dates per employee in the last year, never before the hire date.

A fixed random seed makes the output identical on every run. Run it with `python generate_data.py`.

![Running the Python script](DBProject_345470181_329240709_328300504/step%201/images/method3_python.png)

### Row counts after loading

![Row counts](DBProject_345470181_329240709_328300504/step%201/images/row_counts.png)

## A8. Backup and restore

| Backup file | Made with |
|-|-|
| [`backup_2026-11-16.sql`](DBProject_345470181_329240709_328300504/step%201/backup/backup_2026-11-16.sql) | `pg_dump`, plain SQL |
| [`backup_2026-11-24.dump`](DBProject_345470181_329240709_328300504/step%201/backup/backup_2026-11-24.dump) | `pg_dump`, custom format |
| [`backup_2026-11-16_pgadmin`](DBProject_345470181_329240709_328300504/step%201/backup/backup_2026-11-16_pgadmin) | pgAdmin: right-click the database → **Backup…** → format *Custom* |

**Backup from the command line:**

```powershell
docker exec -t PostgreSQL_DB pg_dump -U postgres -d hospital_hr -F c -f /tmp/backup_2026-11-24.dump
docker cp PostgreSQL_DB:/tmp/backup_2026-11-24.dump "DBProject_345470181_329240709_328300504\step 1\backup\backup_2026-11-24.dump"
```

![Backup in the terminal](DBProject_345470181_329240709_328300504/step%201/images/backup_terminal.png)

**Restore into a new, empty database** – all 1,000 employees are there:

```powershell
docker exec -t PostgreSQL_DB psql -U postgres -c "CREATE DATABASE hospital_hr_restore;"
docker exec -t PostgreSQL_DB pg_restore -U postgres -d hospital_hr_restore /tmp/backup_2026-11-24.dump
docker exec -t PostgreSQL_DB psql -U postgres -d hospital_hr_restore -c "SELECT COUNT(*) FROM employee;"
```

![Restore in the terminal](DBProject_345470181_329240709_328300504/step%201/images/restore_terminal.png)

**Restore on another computer** – the plain SQL backup was also restored on a different computer, into a new PostgreSQL container, and the row counts matched the original (e.g. CONTRACT = 20,000):

```powershell
docker run --name restore_test -e POSTGRES_PASSWORD=test -d postgres:16
docker exec restore_test createdb -U postgres hr_restore
docker cp .\backup_2026-11-16.sql restore_test:/tmp/backup.sql
docker exec restore_test psql -U postgres -d hr_restore -f /tmp/backup.sql
```

## A9. Running the project

The database runs in Docker ([`docker-compose.yml`](docker-compose.yml)). On the first start PostgreSQL runs the scripts in [`init-db/`](init-db) in name order: `01-schema.sql` (same as `createTables.sql`) and `02-seed-data.sql` (same as `insertTables.sql`).

```powershell
docker compose up -d        # start (loads the data on the first run)
docker compose down -v      # stop and delete the data, so init-db runs again next time
```

The database credentials are kept in `.env`, which is not committed to Git.

**Folders:** [`step 1/`](DBProject_345470181_329240709_328300504/step%201) (Stage A) · [`step 2/`](DBProject_345470181_329240709_328300504/step%202) (Stage B) · [`step 3/`](DBProject_345470181_329240709_328300504/step%203) (Stage C) · [`step 4/`](DBProject_345470181_329240709_328300504/step%204) (Stage D) · [`step 5/`](DBProject_345470181_329240709_328300504/step%205) (Stage E)

## A10. Notes and known limitations

* The stage folders have English names, as the instructor asked. The instructor also said that the Google AI Studio screens are not needed for this stage.
* SQL constraints do not enforce the disjoint ISA (an employee is in only one subclass); the data generation guarantees it.
* The order of the shift start and end times is not checked, because night shifts end after midnight (e.g. 22:00–06:00).

---

# Stage B – Queries and constraints

Scripts: [`Queries.sql`](DBProject_345470181_329240709_328300504/step%202/Queries.sql) · [`Constraints.sql`](DBProject_345470181_329240709_328300504/step%202/Constraints.sql) · [`Index.sql`](DBProject_345470181_329240709_328300504/step%202/Index.sql) · [`RollbackCommit.sql`](DBProject_345470181_329240709_328300504/step%202/RollbackCommit.sql) · Backup: [`backup2_2026-11-23.sql`](DBProject_345470181_329240709_328300504/step%202/backup/backup2_2026-11-23.sql) · The tables: [ERD and DSD](#a2-erd-and-dsd)

> **Run times:** the "Query complete" time in pgAdmin includes about 70 ms of pgAdmin's own overhead, so it is not accurate for very short queries. The real time inside the database is measured with `EXPLAIN ANALYZE` (the "Execution Time" line), as we did for the indexes.

## B1. SELECT queries written in two forms

### Q1

Employees with a certification that expires in the next 90 days, with their e-mail, department and position. HR can contact them and renew the certification in time.

**Form A – IN**

```sql
SELECT e.full_name, e.email, d.name AS department, p.title AS position
FROM employee e, department d, position p
WHERE e.department_id = d.department_id
  AND e.position_id = p.position_id
  AND e.employee_id IN (SELECT ec.employee_id
                        FROM employee_certification ec
                        WHERE ec.expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 90)
ORDER BY d.name, e.full_name;
```

![q1_a](DBProject_345470181_329240709_328300504/step%202/images/q1_a.png)

**Form B – EXISTS**

```sql
SELECT e.full_name, e.email, d.name AS department, p.title AS position
FROM employee e, department d, position p
WHERE e.department_id = d.department_id
  AND e.position_id = p.position_id
  AND EXISTS (SELECT *
              FROM employee_certification ec
              WHERE ec.employee_id = e.employee_id
                AND ec.expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 90)
ORDER BY d.name, e.full_name;
```

![q1_b](DBProject_345470181_329240709_328300504/step%202/images/q1_b.png)

| | Form A | Form B |
|---|---|---|
| Rows | 35 | 35 |
| Time (pgAdmin) | 0.084 s | 0.077 s |

**What is the difference, and which is more efficient:**

- **Form A (IN):** the subquery does not depend on the outer query, so it is computed once and returns the list of employees with an expiring certification. Every employee is checked against the list.
- **Form B (EXISTS):** the subquery is correlated – it uses `e.employee_id` of the outer query. Logically it is checked for each employee, and it stops at the first matching row [1].
- **In practice:** PostgreSQL turned both forms into the same plan (Hash Semi Join), so the times are almost equal. A few milliseconds are measurement noise.
- **Which is better:** when the result of the subquery is small (here, 35 rows), IN is simple and efficient. When the inner table is large and the joining column has an index, EXISTS is usually better, because it stops at the first match.

**Sources for the explanations in Q1–Q4:**

1. PostgreSQL documentation – [Subquery Expressions](https://www.postgresql.org/docs/current/functions-subquery.html): how `IN`, `NOT IN` and `EXISTS` work, when `EXISTS` stops, and what `NOT IN` does with NULL.
2. PostgreSQL documentation – [Using EXPLAIN](https://www.postgresql.org/docs/current/using-explain.html): how to read the plans (Seq Scan, Hash Join, SubPlan, `loops`).
3. PostgreSQL wiki – [Don't Do This](https://wiki.postgresql.org/wiki/Don%27t_Do_This): why `NOT IN` with a subquery should be avoided.

### Q2

Employees who did not work any night shift in the last 3 months, with their department, position and hire date. The scheduler can assign them to night shifts and share the load fairly.

**Form A – NOT IN**

```sql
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
```

![q2_a](DBProject_345470181_329240709_328300504/step%202/images/q2_a.png)

**Form B – NOT EXISTS**

```sql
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
```

![q2_b](DBProject_345470181_329240709_328300504/step%202/images/q2_b.png)

| | Form A | Form B |
|---|---|---|
| Rows | 638 | 638 |
| Time (pgAdmin) | 0.106 s | 0.094 s |

**What is the difference, and which is more efficient:**

- **Form A (NOT IN):** PostgreSQL computes the subquery once and keeps the result in a hash table (hashed SubPlan). Every employee is checked against it.
- **Form B (NOT EXISTS):** PostgreSQL does an Anti Join – it returns only the employees that have no matching night shift.
- **In practice:** the times are very close, because both plans scan the data once.
- **Which is better:** NOT EXISTS. It is safe when the subquery returns a NULL; in that case NOT IN returns no rows at all [1][3], a mistake that is hard to notice. NOT EXISTS also lets the planner choose an efficient join for large tables.

### Q3

Departments where the average current salary (by the last contract of each employee) is above the average of the whole hospital, with the location and number of employees. Management can identify the expensive departments.

**Form A – subquery in FROM + GROUP BY**

```sql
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
```

![q3_a](DBProject_345470181_329240709_328300504/step%202/images/q3_a.png)

**Form B – correlated subquery**

```sql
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
```

![q3_b](DBProject_345470181_329240709_328300504/step%202/images/q3_b.png)

| | Form A | Form B |
|---|---|---|
| Rows | 209 | 209 |
| Time (pgAdmin) | 0.088 s | 19.475 s |

**What is the difference, and which is more efficient:**

- **Form A:** the last contract of every employee is computed **once**, in the FROM subquery with `GROUP BY employee_id` – one scan of the 20,000 contracts. The result (1,000 rows) is joined to the contracts with a Hash Join.
- **Form B:** the last contract is found by a correlated subquery in WHERE. It runs again **for each of the 20,000 contracts**, and every run scans the whole table – about 20,000 × 20,000 checks. The plan shows it: `SubPlan` with `loops=20000` [2].
- **Which is better:** Form A, by a huge margin. A correlated subquery on a large table without an index is very expensive.

### Q4

Employees who worked at least 15 shifts in 2026: how many shifts, and in how many different months. The query splits the date into year and month. It identifies employees with a high workload.

**Form A – JOIN + GROUP BY**

```sql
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
```

![q4_a](DBProject_345470181_329240709_328300504/step%202/images/q4_a.png)

**Form B – correlated subqueries in SELECT and WHERE**

```sql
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
```

![q4_b](DBProject_345470181_329240709_328300504/step%202/images/q4_b.png)

| | Form A | Form B |
|---|---|---|
| Rows | 974 | 974 |
| Time (pgAdmin) | 0.125 s | 1.504 s |

**What is the difference, and which is more efficient:**

- **Form A:** the shift table (20,000 rows) is scanned **once**. The rows are joined to the employees, and GROUP BY counts the shifts and the months.
- **Form B:** three correlated subqueries – two in SELECT and one in WHERE. Each one runs **separately for each employee** and scans the whole shift table, which means thousands of scans.
- **Which is better:** Form A, about 12 times faster. When several aggregates come from the same table, compute them together with JOIN and GROUP BY.

## B2. Additional SELECT queries

### Q5

Hires per year: how many employees were hired, and how many of them are full-time and part-time. The query extracts the year from the hire date.

```sql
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
```

![q5](DBProject_345470181_329240709_328300504/step%202/images/q5.png)

### Q6

Shift load per month of 2026: number of shifts, number of different employees, and number of night shifts.

```sql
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
```

![q6](DBProject_345470181_329240709_328300504/step%202/images/q6.png)

### Q7

Employees whose last contract ended and was not renewed: the end date (split into day and month), days without a contract, and the last salary. This is a work list for contract renewal.

```sql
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
```

![q7](DBProject_345470181_329240709_328300504/step%202/images/q7.png)

### Q8

For every pay grade: number of employees, average current salary, and the first and last hire year. It checks that the actual salaries match the grades.

```sql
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
```

![q8](DBProject_345470181_329240709_328300504/step%202/images/q8.png)

## B3. DELETE queries

For every query: the rows before, the run, and the same check after (0 rows).

### D1

Deletes certifications that expired before 2020 – old records that are no longer relevant. Result: `DELETE 323`

```sql
DELETE FROM employee_certification
WHERE expired_on IS NOT NULL
  AND EXTRACT(YEAR FROM expired_on) < 2020;
```

| Before | Run | After |
|---|---|---|
| ![d1_before](DBProject_345470181_329240709_328300504/step%202/images/d1_before.png) | ![d1_run](DBProject_345470181_329240709_328300504/step%202/images/d1_run.png) | ![d1_after](DBProject_345470181_329240709_328300504/step%202/images/d1_after.png) |

### D2

Deletes shift records older than one year (archiving the schedule). Result: `DELETE 423`

```sql
DELETE FROM employee_shift
WHERE work_date < CURRENT_DATE - 365;
```

| Before | Run | After |
|---|---|---|
| ![d2_before](DBProject_345470181_329240709_328300504/step%202/images/d2_before.png) | ![d2_run](DBProject_345470181_329240709_328300504/step%202/images/d2_run.png) | ![d2_after](DBProject_345470181_329240709_328300504/step%202/images/d2_after.png) |

### D3

Deletes "Short Evening" shifts of part-time employees from the last month, after a policy change: these shifts are no longer given to part-time employees. Result: `DELETE 74`

```sql
DELETE FROM employee_shift
WHERE work_date >= CURRENT_DATE - 30
  AND employee_id IN (SELECT employee_id FROM parttime_employee)
  AND shift_id IN (SELECT shift_id FROM shift WHERE shift_name LIKE 'Short Evening%');
```

| Before | Run | After |
|---|---|---|
| ![d3_before](DBProject_345470181_329240709_328300504/step%202/images/d3_before.png) | ![d3_run](DBProject_345470181_329240709_328300504/step%202/images/d3_run.png) | ![d3_after](DBProject_345470181_329240709_328300504/step%202/images/d3_after.png) |

## B4. UPDATE queries

For every query: the rows before, the run, and the same rows after with the new value.

### U1

A 5% seniority raise for the open contracts of full-time employees hired before 2015. Result: `UPDATE 120`

```sql
UPDATE contract
SET salary = ROUND(salary * 1.05, 2)
WHERE end_date IS NULL
  AND employee_id IN (SELECT e.employee_id
                      FROM employee e, fulltime_employee f
                      WHERE e.employee_id = f.employee_id
                        AND EXTRACT(YEAR FROM e.hire_date) < 2015);
```

| Before | Run | After |
|---|---|---|
| ![u1_before](DBProject_345470181_329240709_328300504/step%202/images/u1_before.png) | ![u1_run](DBProject_345470181_329240709_328300504/step%202/images/u1_run.png) | ![u1_after](DBProject_345470181_329240709_328300504/step%202/images/u1_after.png) |

### U2

Extends by two years the certifications issued by Magen David Adom that expire in the next year (group renewal). Result: `UPDATE 12`

```sql
UPDATE employee_certification
SET expired_on = expired_on + 730
WHERE expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 365
  AND certification_id IN (SELECT certification_id
                           FROM certification
                           WHERE issuing_body = 'Magen David Adom');
```

| Before | Run | After |
|---|---|---|
| ![u2_before](DBProject_345470181_329240709_328300504/step%202/images/u2_before.png) | ![u2_run](DBProject_345470181_329240709_328300504/step%202/images/u2_run.png) | ![u2_after](DBProject_345470181_329240709_328300504/step%202/images/u2_after.png) |

### U3

Increases by 10% the budget of departments with more than 3 employees. Result: `UPDATE 61`

```sql
UPDATE department
SET budget = ROUND(budget * 1.10, 2)
WHERE department_id IN (SELECT department_id
                        FROM employee
                        GROUP BY department_id
                        HAVING COUNT(*) > 3);
```

| Before | Run | After |
|---|---|---|
| ![u3_before](DBProject_345470181_329240709_328300504/step%202/images/u3_before.png) | ![u3_run](DBProject_345470181_329240709_328300504/step%202/images/u3_run.png) | ![u3_after](DBProject_345470181_329240709_328300504/step%202/images/u3_after.png) |

## B5. Rollback and commit

Script: [`RollbackCommit.sql`](DBProject_345470181_329240709_328300504/step%202/RollbackCommit.sql). `BEGIN` opens a transaction: its changes are not permanent until `COMMIT`, and `ROLLBACK` cancels them.

**Rollback** – we updated the budget and location of department 1 and cancelled the change. After the ROLLBACK the department is exactly as it was.

| 1. Before | 2. After UPDATE | 3. After ROLLBACK |
|---|---|---|
| ![rollback_1_before](DBProject_345470181_329240709_328300504/step%202/images/rollback_1_before.png) | ![rollback_2_after_update](DBProject_345470181_329240709_328300504/step%202/images/rollback_2_after_update.png) | ![rollback_3_after_rollback](DBProject_345470181_329240709_328300504/step%202/images/rollback_3_after_rollback.png) |

**Commit** – we updated the location of department 2 and saved the change. After the COMMIT the new location stays.

| 1. Before | 2. After UPDATE | 3. After COMMIT |
|---|---|---|
| ![commit_1_before](DBProject_345470181_329240709_328300504/step%202/images/commit_1_before.png) | ![commit_2_after_update](DBProject_345470181_329240709_328300504/step%202/images/commit_2_after_update.png) | ![commit_3_after_commit](DBProject_345470181_329240709_328300504/step%202/images/commit_3_after_commit.png) |

## B6. Constraints

Script: [`Constraints.sql`](DBProject_345470181_329240709_328300504/step%202/Constraints.sql). Three constraints were added with `ALTER TABLE`. After each one we tried to insert a row that breaks it, and got an error.

### Constraint 1 – e-mail format

The e-mail is used to contact the employee. The constraint rejects an address without `@` or without a suffix.

```sql
ALTER TABLE employee ADD CONSTRAINT chk_employee_email CHECK (email LIKE '_%@_%._%');
INSERT INTO employee (employee_id, full_name, email, hire_date, position_id, department_id)
VALUES (5001, 'Test Employee', 'test.employee.hospital.co.il', '2024-01-01', 1, 1);
-- ERROR: new row for relation "employee" violates check constraint "chk_employee_email"
```

![constraint1](DBProject_345470181_329240709_328300504/step%202/images/constraint1.png)

### Constraint 2 – hire date

The HR system has been active since 2000, so an earlier hire date must be a typing error.

```sql
ALTER TABLE employee ADD CONSTRAINT chk_employee_hire_date CHECK (hire_date >= DATE '2000-01-01');
INSERT INTO employee (employee_id, full_name, email, hire_date, position_id, department_id)
VALUES (5002, 'Test Employee', 'test5002@hospital.co.il', '1995-06-01', 1, 1);
-- ERROR: new row for relation "employee" violates check constraint "chk_employee_hire_date"
```

![constraint2](DBProject_345470181_329240709_328300504/step%202/images/constraint2.png)

### Constraint 3 – shift time format

Shift hours are stored as text, so the database does not check them by itself. The constraint guarantees one format, `HH:MM`, so sorting and comparing hours works correctly.

```sql
ALTER TABLE shift ADD CONSTRAINT chk_shift_time_format CHECK (start_time LIKE '__:__' AND end_time LIKE '__:__');
INSERT INTO shift (shift_id, shift_name, start_time, end_time)
VALUES (501, 'Test Shift', '8am', '16:00');
-- ERROR: new row for relation "shift" violates check constraint "chk_shift_time_format"
```

![constraint3](DBProject_345470181_329240709_328300504/step%202/images/constraint3.png)

## B7. Indexes

Script: [`Index.sql`](DBProject_345470181_329240709_328300504/step%202/Index.sql). For each index we ran the same query with `EXPLAIN ANALYZE` before and after creating it.

| Index | Query | Scan before | Scan after | Time before | Time after |
|---|---|---|---|---|---|
| `idx_contract_employee` ON `contract(employee_id)` | the contracts of one employee | Seq Scan (19,979 rows removed by filter) | Index Scan | 1.175 ms | 0.099 ms |
| `idx_contract_employee` | Q7 (correlated subquery on contracts) | Seq Scan in SubPlan, 1,486 loops | Index Scan in SubPlan | about 1,000 ms (pgAdmin: 1.010 s) | 9.222 ms |
| `idx_employee_shift_employee` ON `employee_shift(employee_id)` | the shifts of one employee | Seq Scan (19,980 rows removed) | Index Scan | 1.957 ms | 0.216 ms |
| `idx_emp_cert_expired` ON `employee_certification(expired_on)` | certifications expiring in 30 days | Seq Scan (1,988 rows removed) | Bitmap Index Scan | 0.671 ms | 0.336 ms |

### Index 1 – `contract(employee_id)`

**Why:** PostgreSQL creates an index automatically for a primary key, but not for a foreign key. Almost every query on contracts looks for the contracts of one employee, for example to find the last one (Q3, Q7, Q8).

**Result:** without the index PostgreSQL reads all 20,000 contracts to find the 21 contracts of one employee. With it, it goes straight to those rows – 12 times faster. The biggest effect is on Q7: the correlated subquery ran 1,486 times and scanned the whole table each time. Now every run is a short tree search, and the time dropped from about a second to 9 ms – about 100 times faster.

| Before | After |
|---|---|
| ![index1_before](DBProject_345470181_329240709_328300504/step%202/images/index1_before.png) | ![index1_after](DBProject_345470181_329240709_328300504/step%202/images/index1_after.png) |
| ![index1b_before](DBProject_345470181_329240709_328300504/step%202/images/index1b_before.png) | ![index1b_after](DBProject_345470181_329240709_328300504/step%202/images/index1b_after.png) |

### Index 2 – `employee_shift(employee_id)`

**Why:** the primary key is `(work_date, shift_id, employee_id)` and starts with `work_date`, so it does not help to search by employee – like a phone book sorted by last name when you only know the first name ([Multicolumn Indexes](https://www.postgresql.org/docs/current/indexes-multicolumn.html)). Showing the schedule of one employee is a common action.

**Result:** the Seq Scan of 20,000 rows became an Index Scan that goes straight to the 20 shifts of the employee – about 9 times faster.

| Before | After |
|---|---|
| ![index2_before](DBProject_345470181_329240709_328300504/step%202/images/index2_before.png) | ![index2_after](DBProject_345470181_329240709_328300504/step%202/images/index2_after.png) |

### Index 3 – `employee_certification(expired_on)`

**Why:** HR regularly checks which certifications expire soon (a small date range), for example in Q1.

**Result:** PostgreSQL used the index (Bitmap Index Scan), and the time was cut in half. The gain is smaller because the table has only about 2,000 rows, so a full scan is also fast. It will grow with the table.

| Before | After |
|---|---|
| ![index3_before](DBProject_345470181_329240709_328300504/step%202/images/index3_before.png) | ![index3_after](DBProject_345470181_329240709_328300504/step%202/images/index3_after.png) |

**The price of indexes:** every index takes disk space and slightly slows INSERT, UPDATE and DELETE, because the index must be updated too. So we indexed only columns that are searched often, and did not index `work_date` – the primary key of `employee_shift` already starts with it.

## B8. Backup 2

**Backup file: [`backup2_2026-11-23.sql`](DBProject_345470181_329240709_328300504/step%202/backup/backup2_2026-11-23.sql)** – made with `pg_dump` after all the changes of Stage B (deletes, updates, constraints and indexes). The check shows that it includes the three new constraints and the three indexes.

![backup2](DBProject_345470181_329240709_328300504/step%202/images/backup2.png)

---

# Stage C – Integration (method B: foreign tables) and views

The two databases stay separate. Our HR database reads the lab tables directly from the lab database with `postgres_fdw`, and the connection between the systems is kept in **link tables** on our side. No existing table was dropped or created again.

Scripts: [`Integrate.sql`](DBProject_345470181_329240709_328300504/step%203/Integrate.sql) · [`Views.sql`](DBProject_345470181_329240709_328300504/step%203/Views.sql) · [`LabReadOnlyUser.sql`](DBProject_345470181_329240709_328300504/step%203/LabReadOnlyUser.sql) · [`Verify.sql`](DBProject_345470181_329240709_328300504/step%203/Verify.sql) · Backup: [`backup3.sql`](DBProject_345470181_329240709_328300504/step%203/backup3.sql) · [diagrams](DBProject_345470181_329240709_328300504/step%203/diagrams) · [full outputs](DBProject_345470181_329240709_328300504/step%203/outputs)

## C1. The system we received

We received **Hospital Lab Management** (repository `DBProject07875`) as [`backup2.dump`](DBProject_345470181_329240709_328300504/step%203/lab_source/backup2.dump): a PostgreSQL 17 custom-format backup of the database `hospital`, with its data, constraints and indexes.

| Table | Rows | Meaning |
|-|-|-|
| `patient` | 2,000 | Patients of the lab |
| `lab_technician` | 500 | Lab technicians (5 specialties) |
| `lab_order` | 20,000 | An order of tests: patient, technician in charge, priority, status, requesting department |
| `lab_test` | 500 | The catalog of tests and their prices |
| `contains` | 40,000 | Which tests are in each order, with the status and result of each test |

We read the structure from the backup itself: `pg_restore --schema-only backup2.dump` returns all the `CREATE TABLE` commands, keys, `CHECK` constraints (`priority` between 1 and 3, `active` is 0 or 1, `standard_price >= 0`) and indexes.

## C2. DSD of the received system

![Lab DSD](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_DSD.png)

ERDPlus file: [`Lab_DSD.erdplus`](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_DSD.erdplus)

## C3. Reverse engineering – from the DSD to the ERD

In Stage A we turned an ERD into a relational schema. Here we go the other way: for each table we ask which conversion rule created it.

**The algorithm.** Input: the tables with their columns, keys and constraints. Output: an ERD.

1. **Classify every table by its primary key:**
   1. The PK contains no foreign key → **strong entity**.
   2. The whole PK is a foreign key to one other table → **sub-entity (ISA)** of that table, or a 1:1 extension of it.
   3. The PK is a foreign key plus a column of its own → **weak entity**. The extra column is the partial key.
   4. The PK is made **only** of foreign keys to two or more tables → not an entity but an **M:N relationship**. The other columns are attributes of the relationship.
2. **Attributes:** every column that is not a foreign key is an attribute. The PK is the key attribute, a column that allows `NULL` is optional, and `UNIQUE` is a candidate key.
3. **1:N relationships:** every foreign key outside the PK is a 1:N relationship. The table that holds it is the N side.
   - A `NOT NULL` foreign key means exactly one partner, `(1,1)`; a nullable one means `(0,1)`.
   - A foreign key that is also `UNIQUE` means a **1:1** relationship.
   - The schema does not tell the minimum on the N side (0 or 1). We decide it by the data and the meaning.
4. **Names:** every relationship gets a verb (`places`, `handles`, `contains`).
5. **Hidden relationships:** columns that look like a key of something else but have no foreign key. They stay regular attributes, and are the first candidates for the integration.
6. **Check against the data:** `NOT EXISTS` queries that look for rows without a partner confirm or correct the minimum we chose.

**Running it on the lab system:**

| Table | PK | Rule | Result in the ERD |
|-|-|-|-|
| `patient` | `patient_id` | 1.1 | entity `patient`; `phone`, `insurance_provider` are optional |
| `lab_technician` | `technician_id` | 1.1 | entity `lab_technician`; `employee_id`, `specialty` are optional |
| `lab_test` | `test_id` | 1.1 | entity `lab_test`; `standard_price` is optional |
| `lab_order` | `order_id` | 1.1 | entity `lab_order`, plus two FKs outside the PK (step 3) |
| `contains` | `(order_id, test_id)` | 1.4 | **M:N relationship** between `lab_order` and `lab_test`, with the attributes `test_status`, `result_summary` |

- `lab_order.patient_id` is a `NOT NULL` FK → relationship `places`: patient `(1,1)` – orders `(0,N)`.
- `lab_order.technician_id` is a `NOT NULL` FK → relationship `handles`: technician `(1,1)` – orders `(0,N)`.
- `contains`: an order contains `(1,N)` tests, because an empty order has no meaning. A test appears in `(0,N)` orders, because a new test in the catalog was not ordered yet.
- **Step 6:** there is no patient or technician without an order, no order without tests, and no test that was never ordered. This fits the cardinalities we chose.
- **Step 5:** `lab_technician.employee_id` is an employee number without a foreign key – a reference to a personnel system, which is ours. `lab_order.requested_department` is a department name as free text. These two columns are the basis of the integration.

![Lab ERD](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_ERD.png)

ERDPlus file: [`Lab_ERD.erdplus`](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_ERD.erdplus)

## C4. The two ERDs

| Our ERD – HR (Stage A) | The ERD we received – Lab |
|-|-|
| ![HR ERD](DBProject_345470181_329240709_328300504/step%201/images/ERDPLUS.png) | ![Lab ERD](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_ERD.png) |

## C5. Integrated ERD and design decisions

![Integrated ERD](DBProject_345470181_329240709_328300504/step%203/diagrams/Integrated_ERD.png)

ERDPlus file: [`Integrated_ERD.erdplus`](DBProject_345470181_329240709_328300504/step%203/diagrams/Integrated_ERD.erdplus). It is built on our Stage A ERD. We added the lab entities, two new relationships (in red) and the attribute `department_type`.

| Decision | Reason |
|-|-|
| **Method B: two separate databases + `postgres_fdw`.** HR is the local side, the lab is the remote side. | The lab stays the owner of its data. Nothing is copied, so there are no two versions of the same data, and every query sees the current state of the lab. |
| **Read only:** the foreign server is `updatable 'false'`, and we connect as `lab_reader`, who has only `SELECT`. | HR needs to read the lab data, not change it. There is protection on both sides. |
| The lab tables are imported into a separate schema, **`lab`**. | No name conflicts, and it is always clear which system a table comes from. |
| **New relationship `works_as`:** `employee` `(1,1)` – `lab_technician` `(0,1)`. | Every technician is a hospital employee. An employee is at most one technician, and most are not technicians. |
| `works_as` is the link table **`employee_lab_technician`**: `employee_id` is PK and FK, `technician_id` is `UNIQUE`, and `linked_on` is an attribute of the relationship. | PostgreSQL does not allow a `FOREIGN KEY` to a table in another database. Our side is enforced by a regular FK, and the remote side by a **trigger**: the technician must exist in the lab, with the same employee number and the same name. |
| **The 500 technicians were added as HR employees**, with the `employee_id` the lab already had (5001–5500). | These numbers did not exist in our system. Matching the technicians to existing employees 1–1000 was rejected: the names do not fit, so it would be arbitrary. |
| **New relationship `requests`:** `department` `(0,1)` – `lab_order` `(0,N)`. | Every order comes from a department. It is optional for the order, because the department is `NULL` in 1,787 orders. |
| `requests` is the link table **`lab_department_map`**: the department name as the lab writes it → our `department_id`. | Normally the FK would be in `lab_order`, but that table is in a database we do not change. The table translates the free text to a real department, and several names can point to the same one. |
| **7 new departments:** `Laboratory`, and a clinical department for each name in the orders (Cardiology, Emergency, Internal Medicine, Orthopedics, Pediatrics, Surgery). | HR had only 500 administrative departments. The list was read from the lab data, not typed by hand. |
| **New attribute `department.department_type`** (`Administrative` / `Clinical` / `Laboratory`), added with `ALTER TABLE`. | It separates administrative departments, clinical departments that send orders, and the lab itself. The 500 existing departments got the default, `Administrative`. |
| **5 new positions** `Lab Technician - <specialty>`, pay grade 6. | One position for each lab specialty. Grade 6 is a professional grade in our position table. |
| Values that HR requires and the lab does not have: `hire_date` = the first order of the technician; `email` in our format; new departments have `location = 'Main Hospital Building'` and `budget = 0`. | The first order is the earliest date the lab shows the person working. Budget 0 means "not assigned yet". |
| **No full-time / part-time rows and no contracts** were created for the technicians. | The lab does not know the employment type or salary, and we did not invent data. HR completes it in Stage D. |
| `patient`, `lab_test`, `contains` stay only in the lab; `contract`, `certification`, `shift` stay only in HR. | They have no equivalent on the other side. |

## C6. Integrate.sql – building the integrated database

[`Integrate.sql`](DBProject_345470181_329240709_328300504/step%203/Integrate.sql) runs **once** on the HR database, in one transaction, so nothing is saved if there is an error. Before it, [`LabReadOnlyUser.sql`](DBProject_345470181_329240709_328300504/step%203/LabReadOnlyUser.sql) runs on the lab database and creates the user `lab_reader`.

| Part | Commands | What it does |
|-|-|-|
| 1 | `CREATE EXTENSION postgres_fdw`<br>`CREATE SERVER lab_server ...`<br>`CREATE USER MAPPING ...` | The connection to the lab database: where it is, and with which user. The password is not in Git (the file has `REPLACE_WITH_LAB_READER_PASSWORD`). |
| 2 | `CREATE SCHEMA lab`<br>`IMPORT FOREIGN SCHEMA public LIMIT TO (...)` | Creates 5 foreign tables. Only the **definitions** are created; the rows stay in the lab database. |
| 3 | `ALTER TABLE department ADD COLUMN department_type ...` and its `CHECK` | Changes an existing table without creating it again. |
| 4 | `CREATE TABLE employee_lab_technician`<br>`CREATE TABLE lab_department_map`<br>`CREATE FUNCTION` + `CREATE TRIGGER` | The two link tables, and the trigger that replaces the foreign key between the databases. |
| 5 | `INSERT ... SELECT ... FROM lab.*` | The data: 7 departments, 6 mapping rows, 5 positions, 500 employees and 500 links, **all read from the lab through the foreign tables**. The trigger checks every link. |

![Integrate.sql run](DBProject_345470181_329240709_328300504/step%203/images/01_Integrate_Run.png)

## C7. Integrated DSD

![Integrated DSD](DBProject_345470181_329240709_328300504/step%203/diagrams/Integrated_DSD.png)

ERDPlus file: [`Integrated_DSD.erdplus`](DBProject_345470181_329240709_328300504/step%203/diagrams/Integrated_DSD.erdplus). Blue – existing HR tables. Red – the two link tables and the column added with `ALTER TABLE`. Green – the foreign tables of the lab. The dashed arrows are references between the two databases, checked by the trigger and by `Verify.sql`. ERDPlus has no dashed line, so there `technician_id` appears as a regular foreign key.

## C8. Checking the data

[`Verify.sql`](DBProject_345470181_329240709_328300504/step%203/Verify.sql) checks the data, the links between the databases, the trigger and the read-only protection.

**All 17 tables have data** – 10 HR tables, 2 link tables and 5 lab tables:

![Row counts](DBProject_345470181_329240709_328300504/step%203/images/02_Verify_RowCounts.png)

**The new departments, and 0 broken links:**

![Broken links](DBProject_345470181_329240709_328300504/step%203/images/03_Verify_DepartmentTypes_BrokenLinks.png)

**The trigger rejects a wrong link, and the lab data cannot be changed** (all inside a transaction that ends with `ROLLBACK`):

![Trigger and read-only](DBProject_345470181_329240709_328300504/step%203/images/04_Verify_Trigger_ReadOnly.png)

## C9. Stage B queries on the integrated database

We ran all the Stage B `SELECT` queries (Q1–Q8, both forms) on the integrated database, and on a clean copy of the HR database from before the integration. **They all run without errors.** Full output: [`03_StageB_Queries_on_integrated_DB.txt`](DBProject_345470181_329240709_328300504/step%203/outputs/03_StageB_Queries_on_integrated_DB.txt).

![Stage B regression](DBProject_345470181_329240709_328300504/step%203/images/11_StageB_Regression.png)

The changes are expected and come from the 500 new employees:
- **Q2:** from 709 to 1,209 rows. The technicians have no shifts in HR, so all of them appear. Both forms still return the same result.
- **Q5:** still 21 rows. In 2025 `total_hired` rose from 44 to 544, and the full-time and part-time columns did not change.
- **Q1, Q3, Q4, Q6, Q7, Q8** did not change, because the technicians have no contracts, certifications or shifts.

The DELETE and UPDATE queries were not run again, because they change data. They use only HR tables whose structure did not change, apart from the new column in `department`, which they do not use.

## C10. Views

Both views join HR tables, a link table and lab tables, so every row combines the two databases. Code: [`Views.sql`](DBProject_345470181_329240709_328300504/step%203/Views.sql).

### What is COALESCE?

`COALESCE(a, b, ...)` returns the **first value that is not NULL**. We use it to show a default value instead of NULL ([PostgreSQL documentation](https://www.postgresql.org/docs/current/functions-conditional.html#FUNCTIONS-COALESCE-NVL-IFNULL)).

| Expression | Result |
|-|-|
| `COALESCE(5, 0)` | 5 |
| `COALESCE(NULL, 0)` | 0 |
| `COALESCE(NULL, NULL, 'none')` | 'none' |

**Why the views need it:** they use `LEFT JOIN`, so that a technician without orders still appears. For such a technician the joined columns are NULL. `COALESCE(w.total_orders, 0)` turns that NULL into 0, which is the correct number of orders. In the same way, `COALESCE(requested_department, '(no department)')` in V2-Q1 gives a readable name to the orders that have no department.

### View 1 – `v_hr_lab_staff` (the HR point of view)

One row for each lab technician **as an HR employee**: our record (department, position, pay grade, hire date, e-mail) with the workload in the lab (orders, completed, open and urgent orders, tests, and the date of the last order). HR uses it for staffing decisions.

```sql
CREATE OR REPLACE VIEW v_hr_lab_staff AS
SELECT e.employee_id, e.full_name, e.email, e.hire_date,
       d.name AS department, p.title AS position, p.pay_grade,
       l.technician_id, t.specialty,
       COALESCE(w.total_orders, 0)     AS total_orders,
       COALESCE(w.completed_orders, 0) AS completed_orders,
       COALESCE(w.open_orders, 0)      AS open_orders,
       COALESCE(w.urgent_orders, 0)    AS urgent_orders,
       COALESCE(w.tests_in_orders, 0)  AS tests_in_orders,
       w.last_order_at
FROM employee e
JOIN department d              ON d.department_id = e.department_id
JOIN position p                ON p.position_id   = e.position_id
JOIN employee_lab_technician l ON l.employee_id   = e.employee_id
JOIN lab.lab_technician t      ON t.technician_id = l.technician_id
LEFT JOIN (SELECT o.technician_id,
                  COUNT(*)                                             AS total_orders,
                  COUNT(*) FILTER (WHERE o.order_status = 'completed')  AS completed_orders,
                  COUNT(*) FILTER (WHERE o.order_status <> 'completed') AS open_orders,
                  COUNT(*) FILTER (WHERE o.priority = 1)                AS urgent_orders,
                  SUM(c.tests)                                          AS tests_in_orders,
                  MAX(o.ordered_at)                                     AS last_order_at
           FROM lab.lab_order o
           LEFT JOIN (SELECT order_id, COUNT(*) AS tests
                      FROM lab.contains GROUP BY order_id) c ON c.order_id = o.order_id
           GROUP BY o.technician_id) w ON w.technician_id = l.technician_id;
```

`SELECT * FROM v_hr_lab_staff ORDER BY employee_id LIMIT 10;`

![View 1](DBProject_345470181_329240709_328300504/step%203/images/05_View1_SelectAll.png)

#### V1-Q1 – Lab staffing per position

For every lab position: number of employees, average orders per employee, and open orders (total, average, and maximum of one employee). HR sees which specialty is the most loaded.

```sql
SELECT position,
       COUNT(*)                    AS employees,
       ROUND(AVG(total_orders), 1) AS avg_orders_per_employee,
       SUM(open_orders)            AS open_orders,
       ROUND(AVG(open_orders), 1)  AS avg_open_per_employee,
       MAX(open_orders)            AS max_open_of_one_employee
FROM v_hr_lab_staff
GROUP BY position
ORDER BY avg_open_per_employee DESC;
```

![V1-Q1](DBProject_345470181_329240709_328300504/step%203/images/07_V1_Q1.png)

**Result:** the load is almost equal (26.5–26.8 open orders per employee). Clinical Chemistry has the most employees (110) and the most open orders (2,937). Microbiology is the most loaded per employee (26.8).

#### V1-Q2 – The most loaded technicians of every position

The employees with the most open orders in every position (the first two ranks, including ties), next to the average of their position. They are the first candidates for help or overtime. The query uses the window functions `RANK()` and `AVG()`.

```sql
SELECT position, employee_id, full_name, email, hire_date,
       open_orders, position_avg_open
FROM (SELECT s.*,
             ROUND(AVG(s.open_orders) OVER (PARTITION BY s.position), 1) AS position_avg_open,
             RANK() OVER (PARTITION BY s.position ORDER BY s.open_orders DESC) AS load_rank
      FROM v_hr_lab_staff s) ranked
WHERE load_rank <= 2
ORDER BY position, open_orders DESC, full_name;
```

![V1-Q2](DBProject_345470181_329240709_328300504/step%203/images/08_V1_Q2.png)

**Result:** 24 employees. The most loaded are Sample Technician E (Clinical Chemistry) and Lior Cohen (Microbiology), with 31 open orders each, compared to an average of 26.7–26.8.

### View 2 – `v_lab_order_overview` (the Lab point of view)

One row for each lab order: what the lab knows (patient, priority, status, tests and price) with what only HR knows – the requesting department as an HR department, and the technician as an HR employee (number, position, e-mail). The lab uses it to charge departments and to contact the staff.

```sql
CREATE OR REPLACE VIEW v_lab_order_overview AS
SELECT o.order_id, o.ordered_at, o.priority, o.order_status,
       pt.full_name           AS patient_name,
       o.requested_department,
       d.department_id        AS hr_department_id,
       d.department_type      AS hr_department_type,
       o.technician_id,
       t.full_name            AS technician_name,
       e.employee_id          AS technician_employee_id,
       pos.title              AS technician_position,
       e.email                AS technician_email,
       COALESCE(c.tests, 0)       AS tests,
       COALESCE(c.total_price, 0) AS total_price
FROM lab.lab_order o
JOIN lab.patient pt         ON pt.patient_id   = o.patient_id
JOIN lab.lab_technician t   ON t.technician_id = o.technician_id
LEFT JOIN (SELECT ct.order_id, COUNT(*) AS tests, SUM(lt.standard_price) AS total_price
           FROM lab.contains ct
           JOIN lab.lab_test lt ON lt.test_id = ct.test_id
           GROUP BY ct.order_id) c  ON c.order_id = o.order_id
LEFT JOIN employee_lab_technician l ON l.technician_id = o.technician_id
LEFT JOIN employee e                ON e.employee_id   = l.employee_id
LEFT JOIN position pos              ON pos.position_id = e.position_id
LEFT JOIN lab_department_map m      ON m.lab_department_name = o.requested_department
LEFT JOIN department d              ON d.department_id = m.department_id;
```

The `LEFT JOIN`s to the HR side keep orders without a department, and technicians that are not linked yet.

`SELECT * FROM v_lab_order_overview ORDER BY order_id LIMIT 10;`

![View 2](DBProject_345470181_329240709_328300504/step%203/images/06_View2_SelectAll.png)

#### V2-Q1 – Charging the departments

For every requesting department: orders, completed orders, percentage of urgent orders, and the total price of the tests, for internal charging. Orders without a department are shown separately.

```sql
SELECT COALESCE(requested_department, '(no department)') AS department,
       hr_department_id, hr_department_type,
       COUNT(*)                                           AS orders,
       COUNT(*) FILTER (WHERE order_status = 'completed') AS completed,
       ROUND(100.0 * COUNT(*) FILTER (WHERE priority = 1) / COUNT(*), 1) AS urgent_pct,
       SUM(total_price)                                   AS total_price
FROM v_lab_order_overview
GROUP BY requested_department, hr_department_id, hr_department_type
ORDER BY total_price DESC;
```

![V2-Q1](DBProject_345470181_329240709_328300504/step%203/images/09_V2_Q1.png)

**Result:** four large departments (Surgery, Pediatrics, Internal Medicine, Emergency), each with about 4,470 orders and a total price of about 881,000. 1,787 orders (total 351,439) have no department, so nobody can be charged for them – a finding worth reporting to the lab.

#### V2-Q2 – Follow-up list of old open orders

Orders that are still not completed more than 90 days after they were ordered, grouped by technician, with the position and e-mail from HR. The 10 technicians with the most such orders.

```sql
SELECT technician_employee_id, technician_name, technician_position, technician_email,
       COUNT(*)              AS old_open_orders,
       MIN(ordered_at)::date AS oldest_open_order,
       SUM(total_price)      AS open_value
FROM v_lab_order_overview
WHERE order_status <> 'completed'
  AND ordered_at < CURRENT_DATE - 90
GROUP BY technician_employee_id, technician_name, technician_position, technician_email
ORDER BY old_open_orders DESC, open_value DESC
LIMIT 10;
```

![V2-Q2](DBProject_345470181_329240709_328300504/step%203/images/10_V2_Q2.png)

**Result:** each of the 10 technicians has 29–31 old open orders, some from January 2025. The highest open value is of Uri Cohen (9,540) and Sample Technician H (9,133).

## C11. Backup 3

**Backup file: [`backup3.sql`](DBProject_345470181_329240709_328300504/step%203/backup3.sql)** – a `pg_dump` of the HR database after the integration and the views. It includes the HR tables, the link tables, the trigger, the views and the **definitions** of the foreign tables (the lab rows stay in the lab database).

- The `lab_reader` password was replaced with `REPLACE_WITH_LAB_READER_PASSWORD`, so the real one is not in Git.
- **Tested:** restored into an empty database without errors: 1,500 employees, 500 links, 500 rows in view 1 and 20,000 in view 2.
- To restore the whole integrated system you also need the lab database: [`backup2.dump`](DBProject_345470181_329240709_328300504/step%203/lab_source/backup2.dump).

## C12. Running Stage C

All the commands run from the `step 3` folder. [`docker-compose.stage3.yml`](DBProject_345470181_329240709_328300504/step%203/docker-compose.stage3.yml) starts two PostgreSQL servers on one Docker network: `stage3_hr_db` (port 5432, database `hospital_hr`) and `stage3_lab_db` (port 5433, database `hospital`). The passwords come from the environment variables `HR_DB_PASSWORD` and `LAB_DB_PASSWORD`, or from a local `.env` file that is not in Git. If port 5432 is taken, set `HR_DB_PORT`.

```bash
docker compose -f docker-compose.stage3.yml up -d
```

**1. Restore the lab database:**

```bash
docker cp lab_source/backup2.dump stage3_lab_db:/tmp/backup2.dump
docker exec stage3_lab_db pg_restore --no-owner --no-privileges -U lab_admin -d hospital /tmp/backup2.dump
```

**2. Create the read-only user:** copy `LabReadOnlyUser.sql` to `LabReadOnlyUser.local.sql`, replace `REPLACE_WITH_LAB_READER_PASSWORD` with a new password, and run:

```bash
docker cp LabReadOnlyUser.local.sql stage3_lab_db:/tmp/
docker exec stage3_lab_db psql -U lab_admin -d hospital -f /tmp/LabReadOnlyUser.local.sql
```

**3a. HR database from the beginning:** restore the Stage B backup and run the integration (with the same password in `Integrate.local.sql`):

```bash
docker cp "../step 2/backup/backup2_2026-11-23.sql" stage3_hr_db:/tmp/backup2.sql
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/backup2.sql
docker cp Integrate.local.sql stage3_hr_db:/tmp/
docker exec stage3_hr_db psql -v ON_ERROR_STOP=1 -U hr_admin -d hospital_hr -f /tmp/Integrate.local.sql
```

**3b. Or – HR database from `backup3.sql`:**

```bash
docker cp backup3.sql stage3_hr_db:/tmp/
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/backup3.sql
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -c "ALTER USER MAPPING FOR CURRENT_USER SERVER lab_server OPTIONS (SET password 'YOUR_LAB_READER_PASSWORD')"
```

**4. Checks and views:**

```bash
docker cp Verify.sql stage3_hr_db:/tmp/
docker cp Views.sql stage3_hr_db:/tmp/
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/Verify.sql
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/Views.sql
```

In pgAdmin, connect to `localhost:5432`, database `hospital_hr`. The name `lab_db` in `CREATE SERVER` is the name of the server **inside** the Docker network; if the lab database runs elsewhere, change `host` and `port`.

## C13. Known limitations

- The views and the integration queries work only while the lab database is available.
- There is no real `FOREIGN KEY` between the databases. The trigger checks every new link, but if the lab deletes a technician later, our link stays. `Verify.sql` finds such broken links and should be run from time to time.
- At the end of Stage C the technicians have no employment type or contract, and the new departments have budget 0. Stage D completes the technicians and the budget of the lab.
- Almost all the lab data is from 2025 (19,990 of 20,000 orders), so the view queries cover the whole period and not one year.

---

# Stage D – Programming (PL/pgSQL)

The programs are stored in the database and work on the **integrated database of Stage C**. They solve two tasks of the HR department:

1. **Onboarding the lab technicians** – in Stage C they became employees without an employment type or a contract. Here HR completes this, by their workload in the lab system.
2. **Annual raises** – calculating the raise of every employee from the data of both systems, and updating contracts and budgets, with an audit of every salary change.

All the files are in [`step 4/`](DBProject_345470181_329240709_328300504/step%204). The code of each program is folded – click it to open.

> **Proof of running:** all the files ran in `psql` on the integrated database (two PostgreSQL 18 servers). The screenshots show the output, and the full text is in [`step 4/outputs/`](DBProject_345470181_329240709_328300504/step%204/outputs). Every test in [`Tests.sql`](DBProject_345470181_329240709_328300504/step%204/Tests.sql) runs in its own transaction that ends with `ROLLBACK`, so the tests do not change the database.

## D1. Changes to the database – AlterTable.sql

| Change | Why |
|-|-|
| Sequence `contract_id_seq` as the default of `contract.contract_id` | The procedures create contracts. `MAX(contract_id) + 1` is not safe when two runs work at the same time. |
| Column `contract.last_raise_on` + `chk_contract_last_raise` | The date of the last raise, so an employee gets at most one annual raise in 12 months. It cannot be before the start of the contract. |
| Column `employee_lab_technician.onboarded_on` | When HR completed the employment type and contract. `NULL` = not onboarded yet. |
| New table `salary_audit` | A log of every salary change: contract, employee, old and new salary, percentage, when and by whom. The trigger `trg_contract_salary_guard` writes to it. |

<details>
<summary><b>Code – AlterTable.sql</b> (click to open)</summary>

```sql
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
```

</details>

![AlterTable](DBProject_345470181_329240709_328300504/step%204/images/00_AlterTable.png)

> `salary_audit` is a history log, so it is not in 3NF: `employee_id` depends on `contract_id`, and `change_pct` on the two salaries. Each row keeps the facts exactly as they were at the time of the change, and rows are not updated later.

Creating all the programs, without errors:

![Create programs](DBProject_345470181_329240709_328300504/step%204/images/01_CreatePrograms.png)

## D2. The programs and the programming elements

| Program | Type | File |
|-|-|-|
| `fn_calc_raise_pct` | Function | [`Function_CalcRaisePct.sql`](DBProject_345470181_329240709_328300504/step%204/Function_CalcRaisePct.sql) |
| `fn_lab_staffing_report` | Function that returns a `REFCURSOR` | [`Function_LabStaffingReport.sql`](DBProject_345470181_329240709_328300504/step%204/Function_LabStaffingReport.sql) |
| `pr_onboard_lab_technicians` | Procedure | [`Procedure_OnboardLabTechnicians.sql`](DBProject_345470181_329240709_328300504/step%204/Procedure_OnboardLabTechnicians.sql) |
| `pr_apply_annual_raises` | Procedure | [`Procedure_ApplyAnnualRaises.sql`](DBProject_345470181_329240709_328300504/step%204/Procedure_ApplyAnnualRaises.sql) |
| `trg_contract_salary_guard` | Trigger, `BEFORE UPDATE` | [`Trigger_ContractSalaryGuard.sql`](DBProject_345470181_329240709_328300504/step%204/Trigger_ContractSalaryGuard.sql) |
| `trg_employee_shift_check` | Trigger, `BEFORE INSERT OR UPDATE` | [`Trigger_EmployeeShiftCheck.sql`](DBProject_345470181_329240709_328300504/step%204/Trigger_EmployeeShiftCheck.sql) |
| `fn_shift_minutes` | Helper function | [`Helper_ShiftMinutes.sql`](DBProject_345470181_329240709_328300504/step%204/Helper_ShiftMinutes.sql) |
| Main program 1 | `DO` block: procedure 1 + function 2 | [`Main1_LabOnboarding.sql`](DBProject_345470181_329240709_328300504/step%204/Main1_LabOnboarding.sql) |
| Main program 2 | `DO` block: function 1 + procedure 2 | [`Main2_AnnualRaises.sql`](DBProject_345470181_329240709_328300504/step%204/Main2_AnnualRaises.sql) |

| Element | Function 1 | Function 2 | Procedure 1 | Procedure 2 | Trigger 1 | Trigger 2 | Main 1 | Main 2 |
|-|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| Explicit cursor (`OPEN`/`FETCH`/`CLOSE`) | ✔ | | ✔ | ✔ | | | ✔ | |
| Implicit cursor (`SELECT INTO`, `FOR ... IN query`, `FOUND`) | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | | |
| Returns / reads a `REFCURSOR` | | ✔ | | | | | ✔ | |
| DML (`INSERT` / `UPDATE`) | | | ✔ | ✔ | ✔ | | | |
| Branches (`IF` / `CASE`) | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| Loops (`LOOP`, `FOR`, `FOREACH`) | ✔ | ✔ | ✔ | ✔ | | ✔ | ✔ | ✔ |
| Exceptions | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| Records (`RECORD`, `%ROWTYPE`, `%TYPE`) | ✔ | ✔ | ✔ | ✔ | | ✔ | ✔ | |
| Reads the foreign tables of the lab | ✔ | ✔ | ✔ | ✔ (through function 1) | | | | |

**How they work together:** main program 1 onboards the technicians and creates their contracts. Main program 2 gives raises to the whole hospital, including them. Every salary `UPDATE` goes through trigger 1, which checks it and writes it to `salary_audit`. After the onboarding the technicians have an active contract, so trigger 2 allows assigning them to shifts.

## D3. Function 1 – fn_calc_raise_pct

Gets an employee number and a date, and returns the annual raise percentage:

- **Seniority:** less than 2 years 1.5%, less than 5 years 2.5%, less than 10 years 3.5%, otherwise 4.5%.
- **Certifications** (explicit cursor with a parameter): never expires +0.75%, valid +0.5%, expired −0.25%.
- **Night shifts** in the last year (`FOR` loop on a query): +0.1% each, up to +1%.
- **Part-time employee:** the result is multiplied by 0.8.
- **Lab technician:** +1% if the technician handled at least the average number of tests. This is read from the lab through the foreign tables.
- **0%** if the contract already got a raise in the last 12 months. The result is limited to 0%–8%.

**Exceptions:** an employee who does not exist or has no open contract raises `no_data_found` (`P0002`).

<details>
<summary><b>Code – Function_CalcRaisePct.sql</b> (click to open)</summary>

```sql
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
```

</details>

**Proof:** main program 2 calls it for eight employees, including two that raise an exception – see [D11](#d11-main-program-2--main2_annualraisessql). Test T6 shows the errors when they reach the caller:

![T6](DBProject_345470181_329240709_328300504/step%204/images/09_Test_T6.png)

## D4. Function 2 – fn_lab_staffing_report (REF CURSOR)

A staffing report of the lab. For every technician it shows the HR data (employment type, weekly hours, salary) and the lab data (orders, open orders, tests, and a **workload index** = the tests of the technician divided by the average of the specialty). The function does not return the rows: it opens a cursor and returns it (`REFCURSOR`), and the caller reads it with `FETCH`.

Parameters: specialty (or `NULL` for all), sort order (`workload` / `salary` / `name`) and the name of the cursor. The order is chosen with `CASE`, so the cursor is opened with `OPEN ... FOR EXECUTE` (dynamic SQL).

**Exceptions:** an unknown sort order (`22023`), and a specialty that does not exist in the lab (`P0002`) – both appear in T6 above.

<details>
<summary><b>Code – Function_LabStaffingReport.sql</b> (click to open)</summary>

```sql
-- =====================================================================
-- Function_LabStaffingReport.sql  -  Hospital HR, Stage D
-- FUNCTION 2: fn_lab_staffing_report(specialty, order_by, cursor_name)
--             RETURNS REFCURSOR
--
-- A staffing report of the laboratory for HR: one row per lab technician
-- with the HR side (employment type, weekly hours, current salary) and
-- the lab side (orders, open orders, tests and a workload index =
-- the technician's tests / the average of the specialty).
-- The function does not return the rows themselves: it opens a cursor
-- and returns it (REF CURSOR). The caller reads it with FETCH.
--
-- Parameters:
--   p_specialty  - one lab specialty, or NULL for all of them
--   p_order_by   - 'workload' (default) | 'salary' | 'name'
--   p_cursor     - the name of the returned cursor (default 'lab_staff_cur')
--
-- Errors:
--   unknown order_by   -> SQLSTATE 22023 (invalid_parameter_value)
--   unknown specialty  -> SQLSTATE P0002 (no_data_found)
--
-- Programming elements: REF CURSOR (OPEN ... FOR EXECUTE), implicit
-- cursor (PERFORM + FOUND), FOR loop over a query with a RECORD,
-- CASE / IF, exceptions.
--
-- Usage (inside one transaction, the cursor lives until COMMIT):
--   BEGIN;
--   SELECT fn_lab_staffing_report('Hematology', 'salary');
--   FETCH 10 FROM lab_staff_cur;
--   COMMIT;
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_lab_staffing_report(p_specialty VARCHAR   DEFAULT NULL,
                                                  p_order_by  VARCHAR   DEFAULT 'workload',
                                                  p_cursor    REFCURSOR DEFAULT 'lab_staff_cur')
RETURNS REFCURSOR
LANGUAGE plpgsql
AS $$
DECLARE
    v_order   TEXT;
    v_summary RECORD;
BEGIN
    -- 1. Check the sort option (CASE gives the ORDER BY clause)
    v_order := CASE lower(p_order_by)
                   WHEN 'workload' THEN 'workload_index DESC, open_orders DESC'
                   WHEN 'salary'   THEN 'current_salary DESC NULLS LAST'
                   WHEN 'name'     THEN 'full_name'
                   ELSE NULL
               END;

    IF v_order IS NULL THEN
        RAISE EXCEPTION 'Unknown sort option "%": use workload, salary or name', p_order_by
              USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- 2. Check the specialty against the lab system (implicit cursor + FOUND)
    IF p_specialty IS NOT NULL THEN
        PERFORM 1 FROM lab.lab_technician WHERE specialty = p_specialty LIMIT 1;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Specialty "%" does not exist in the lab system', p_specialty
                  USING ERRCODE = 'no_data_found';
        END IF;
    END IF;

    -- 3. A short summary as messages: technicians per employment type
    FOR v_summary IN
        SELECT CASE
                   WHEN f.employee_id  IS NOT NULL THEN 'Full-time'
                   WHEN pt.employee_id IS NOT NULL THEN 'Part-time'
                   ELSE 'Not onboarded'
               END       AS employment_type,
               COUNT(*)  AS technicians
        FROM employee_lab_technician lt
        JOIN employee e                ON e.employee_id  = lt.employee_id
        JOIN position p                ON p.position_id  = e.position_id
        LEFT JOIN fulltime_employee f  ON f.employee_id  = lt.employee_id
        LEFT JOIN parttime_employee pt ON pt.employee_id = lt.employee_id
        WHERE p_specialty IS NULL OR p.title = 'Lab Technician - ' || p_specialty
        GROUP BY 1
        ORDER BY 1
    LOOP
        RAISE NOTICE '% technicians: %', v_summary.employment_type, v_summary.technicians;
    END LOOP;

    -- 4. Open the REF CURSOR (dynamic SQL, because ORDER BY changes)
    OPEN p_cursor FOR EXECUTE format($q$
        SELECT employee_id, full_name, specialty, employment_type, weekly_hours,
               current_salary, total_orders, open_orders, tests_in_orders, workload_index
        FROM (SELECT s.employee_id,
                     s.full_name,
                     s.specialty,
                     CASE
                         WHEN f.employee_id  IS NOT NULL THEN 'Full-time'
                         WHEN pt.employee_id IS NOT NULL THEN 'Part-time'
                         ELSE 'Not onboarded'
                     END                                            AS employment_type,
                     CASE
                         WHEN f.employee_id  IS NOT NULL THEN 40
                         ELSE pt.max_weekly_hours
                     END                                            AS weekly_hours,
                     c.salary                                       AS current_salary,
                     s.total_orders,
                     s.open_orders,
                     s.tests_in_orders,
                     ROUND(s.tests_in_orders
                           / AVG(s.tests_in_orders) OVER (PARTITION BY s.specialty), 3)
                                                                    AS workload_index
              FROM v_hr_lab_staff s
              LEFT JOIN fulltime_employee f  ON f.employee_id  = s.employee_id
              LEFT JOIN parttime_employee pt ON pt.employee_id = s.employee_id
              LEFT JOIN contract c           ON c.employee_id  = s.employee_id
                                            AND c.end_date IS NULL
              WHERE $1 IS NULL OR s.specialty = $1) r
        ORDER BY %s
    $q$, v_order)
    USING p_specialty;

    RETURN p_cursor;
END;
$$;
```

</details>

**Proof:** main program 1 reads the cursor in a loop – see [D10](#d10-main-program-1--main1_labonboardingsql). Test T7 uses the `REFCURSOR` directly from SQL and fetches the 5 technicians with the highest salary:

![T7](DBProject_345470181_329240709_328300504/step%204/images/10_Test_T7.png)

## D5. Procedure 1 – pr_onboard_lab_technicians

Completes the employment details of the technicians that were not onboarded yet. An explicit cursor goes over them with their **load ratio** from the lab (the tests of the technician divided by the average of the specialty).

- **Ratio ≥ 1 → full-time:** 18 leave days + years of seniority (up to 28), the most common pension fund, and the average salary of full-time employees in the same pay grade.
- **Ratio < 1 → part-time:** weekly hours by the ratio (≥0.97: 32, ≥0.93: 24, otherwise 16), and the average hourly rate of the same pay grade. Monthly salary = rate × hours × 4.33.
- **A first contract**, open-ended, from the hire date. The technician is marked as onboarded.
- A technician who is not active in the lab is skipped.
- At the end the budget of the lab grows by the yearly cost of the new contracts + a 10% reserve.

Every technician is handled in a sub-block with `EXCEPTION`, so an error cancels only that technician. The `INOUT` parameters return how many became full-time and part-time, and how many were skipped or failed.

<details>
<summary><b>Code – Procedure_OnboardLabTechnicians.sql</b> (click to open)</summary>

```sql
-- =====================================================================
-- Procedure_OnboardLabTechnicians.sql  -  Hospital HR, Stage D
-- PROCEDURE 1: pr_onboard_lab_technicians(effective_date,
--                  INOUT fulltime, INOUT parttime, INOUT skipped, INOUT failed)
--
-- In Stage C the 500 lab technicians became HR employees, but HR did not
-- know their employment type or salary (a known limitation of Stage C).
-- This procedure completes their employment details, based on their
-- workload in the lab system (read live through the foreign tables):
--
--   workload ratio = tests the technician handled / average of the specialty
--   ratio >= 1.00  -> FULL-TIME: annual leave 18 days + 1 per year of
--                     seniority (max 28); the most common pension plan;
--                     salary = average current salary of the same pay grade
--   ratio <  1.00  -> PART-TIME: weekly hours by ratio (>= 0.97: 32 h,
--                     >= 0.93: 24 h, else 16 h); hourly rate = average of the
--                     part-time employees of the same pay grade;
--                     salary = rate * weekly hours * 4.33 weeks
--   inactive in the lab -> skipped
--
-- For every technician it inserts a FULLTIME_EMPLOYEE or PARTTIME_EMPLOYEE
-- row and a first CONTRACT (from the hire date, open-ended), and marks the
-- link row as onboarded. At the end the Laboratory department's budget is
-- increased by the yearly cost of the new contracts (+10% reserve).
--
-- Every technician is handled in its own sub-block: an error (e.g. the
-- technician already has an employment type) undoes only that technician
-- and is reported; the others continue.
--
-- Programming elements: explicit cursor (OPEN / FETCH / CLOSE), implicit
-- cursors (SELECT INTO STRICT, FOUND, GET DIAGNOSTICS ROW_COUNT), RECORD
-- variables, LOOP, IF / ELSIF / CASE, DML (INSERT x3, UPDATE x2),
-- exceptions (unique_violation, too_many_rows, OTHERS).
-- =====================================================================

CREATE OR REPLACE PROCEDURE pr_onboard_lab_technicians(
        p_effective DATE DEFAULT CURRENT_DATE,
        INOUT p_fulltime INT DEFAULT 0,
        INOUT p_parttime INT DEFAULT 0,
        INOUT p_skipped  INT DEFAULT 0,
        INOUT p_failed   INT DEFAULT 0)
LANGUAGE plpgsql
AS $$
DECLARE
    v_lab_dept     department.department_id%TYPE;
    v_pension      fulltime_employee.pension_plan%TYPE;
    v_tech         RECORD;
    v_ratio        NUMERIC;
    v_years        INT;
    v_hours        INT;
    v_rate         NUMERIC(6,2);
    v_salary       NUMERIC(10,2);
    v_contract_id  contract.contract_id%TYPE;
    v_yearly_cost  NUMERIC := 0;
    v_rows         INT;

    -- explicit cursor: technicians that were not onboarded yet, with their
    -- lab workload. The average is computed over ALL the technicians of the
    -- specialty (inner query), before the filter.
    cur_tech CURSOR FOR
        SELECT lt.employee_id, lt.technician_id, e.full_name, e.hire_date,
               p.pay_grade, w.specialty, w.tests_in_orders, w.avg_tests, t.active
        FROM employee_lab_technician lt
        JOIN employee e  ON e.employee_id = lt.employee_id
        JOIN position p  ON p.position_id = e.position_id
        JOIN (SELECT s.employee_id, s.specialty, s.tests_in_orders,
                     AVG(s.tests_in_orders) OVER (PARTITION BY s.specialty) AS avg_tests
              FROM v_hr_lab_staff s) w ON w.employee_id = lt.employee_id
        JOIN lab.lab_technician t ON t.technician_id = lt.technician_id
        WHERE lt.onboarded_on IS NULL
        ORDER BY lt.employee_id;
BEGIN
    -- 1. Nothing to do?
    IF NOT EXISTS (SELECT 1 FROM employee_lab_technician WHERE onboarded_on IS NULL) THEN
        RAISE NOTICE 'All lab technicians are already onboarded - nothing to do';
        RETURN;
    END IF;

    -- 2. The Laboratory department (implicit cursor; must be exactly one)
    BEGIN
        SELECT department_id INTO STRICT v_lab_dept
          FROM department
         WHERE department_type = 'Laboratory';
    EXCEPTION
        WHEN no_data_found THEN
            RAISE EXCEPTION 'There is no Laboratory department - run Stage C first';
        WHEN too_many_rows THEN
            RAISE EXCEPTION 'More than one Laboratory department - fix the data first';
    END;

    -- 3. The most common pension plan of the full-time employees
    SELECT pension_plan INTO v_pension
      FROM fulltime_employee
     GROUP BY pension_plan
     ORDER BY COUNT(*) DESC, pension_plan
     LIMIT 1;
    v_pension := COALESCE(v_pension, 'Migdal');

    -- 4. The technicians, one by one
    OPEN cur_tech;
    LOOP
        FETCH cur_tech INTO v_tech;
        EXIT WHEN NOT FOUND;

        IF v_tech.active <> 1 THEN
            p_skipped := p_skipped + 1;
            RAISE NOTICE 'Technician % (employee %) is inactive in the lab - skipped',
                         v_tech.technician_id, v_tech.employee_id;
            CONTINUE;
        END IF;

        BEGIN  -- sub-block: an error undoes only this technician
            v_ratio := v_tech.tests_in_orders / NULLIF(v_tech.avg_tests, 0);
            v_years := EXTRACT(YEAR FROM age(p_effective, v_tech.hire_date));

            IF v_ratio >= 1.0 THEN
                -- FULL-TIME
                INSERT INTO fulltime_employee (annual_leave_days, pension_plan, employee_id)
                VALUES (LEAST(18 + v_years, 28), v_pension, v_tech.employee_id);

                SELECT ROUND(AVG(c.salary), 2) INTO v_salary
                  FROM contract c
                  JOIN employee e ON e.employee_id = c.employee_id
                  JOIN position p ON p.position_id = e.position_id
                 WHERE c.end_date IS NULL
                   AND p.pay_grade = v_tech.pay_grade
                   AND EXISTS (SELECT 1 FROM fulltime_employee f
                               WHERE f.employee_id = e.employee_id);
                v_salary := COALESCE(v_salary, 12000);
                p_fulltime := p_fulltime + 1;
            ELSE
                -- PART-TIME
                v_hours := CASE
                               WHEN v_ratio >= 0.97 THEN 32
                               WHEN v_ratio >= 0.93 THEN 24
                               ELSE 16
                           END;

                SELECT ROUND(AVG(pt.hourly_rate), 2) INTO v_rate
                  FROM parttime_employee pt
                  JOIN employee e ON e.employee_id = pt.employee_id
                  JOIN position p ON p.position_id = e.position_id
                 WHERE p.pay_grade = v_tech.pay_grade;
                v_rate := COALESCE(v_rate, 60);

                INSERT INTO parttime_employee (hourly_rate, max_weekly_hours, employee_id)
                VALUES (v_rate, v_hours, v_tech.employee_id);

                v_salary := ROUND(v_rate * v_hours * 4.33, 2);
                p_parttime := p_parttime + 1;
            END IF;

            -- first contract: from the hire date, open-ended (id from the sequence)
            INSERT INTO contract (start_date, salary, end_date, employee_id)
            VALUES (v_tech.hire_date, v_salary, NULL, v_tech.employee_id)
            RETURNING contract_id INTO v_contract_id;

            UPDATE employee_lab_technician
               SET onboarded_on = p_effective
             WHERE employee_id = v_tech.employee_id;

            v_yearly_cost := v_yearly_cost + v_salary * 12;

        EXCEPTION
            WHEN unique_violation THEN
                p_failed := p_failed + 1;
                RAISE NOTICE 'Employee % (%) already has an employment type or contract - not changed',
                             v_tech.employee_id, v_tech.full_name;
            WHEN OTHERS THEN
                p_failed := p_failed + 1;
                RAISE NOTICE 'Employee % (%) failed: % [%]',
                             v_tech.employee_id, v_tech.full_name, SQLERRM, SQLSTATE;
        END;
    END LOOP;
    CLOSE cur_tech;

    -- 5. Budget for the new contracts (+10% reserve)
    UPDATE department
       SET budget = budget + ROUND(v_yearly_cost * 1.10, 2)
     WHERE department_id = v_lab_dept;
    GET DIAGNOSTICS v_rows = ROW_COUNT;

    RAISE NOTICE 'Onboarded: % full-time, % part-time; skipped %, failed %',
                 p_fulltime, p_parttime, p_skipped, p_failed;
    RAISE NOTICE 'Laboratory budget raised by % (% department row updated)',
                 ROUND(v_yearly_cost * 1.10, 2), v_rows;
END;
$$;
```

</details>

**Proof:** main program 1 onboarded 251 full-time and 249 part-time technicians – see [D10](#d10-main-program-1--main1_labonboardingsql). In test T9 a second run has nothing to do. Then employee 5001 is marked by hand as "not onboarded" although the part-time row exists: the `unique_violation` is caught and only this employee fails:

![T9](DBProject_345470181_329240709_328300504/step%204/images/12_Test_T9.png)

## D6. Procedure 2 – pr_apply_annual_raises

Gives the annual raise to all the employees with an open contract, in one department or in the whole hospital (`NULL`). An explicit cursor goes over the employees. For each one:

1. The percentage comes from `fn_calc_raise_pct`. If it is 0%, the employee is skipped (`CONTINUE`).
2. The yearly cost of the raise is compared to the department budget. If there is not enough budget, the employee is skipped.
3. The salary is updated (the trigger checks it and writes the audit), and the cost is taken from the department budget.

Every employee is handled in a sub-block with `EXCEPTION`, so an error cancels only that employee. The `INOUT` parameters return how many got a raise, how many were skipped, and the total yearly cost.

<details>
<summary><b>Code – Procedure_ApplyAnnualRaises.sql</b> (click to open)</summary>

```sql
-- =====================================================================
-- Procedure_ApplyAnnualRaises.sql  -  Hospital HR, Stage D
-- PROCEDURE 2: pr_apply_annual_raises(department_id, as_of_date,
--                  INOUT raised, INOUT skipped, INOUT total_cost)
--
-- Gives the annual raise to every employee with an open contract, in one
-- department or (department_id = NULL) in the whole hospital.
-- For every employee:
--   1. the raise in percent is calculated by fn_calc_raise_pct (function 1);
--      0% -> skipped (e.g. already raised in the last 12 months);
--   2. the yearly cost of the raise ((new - old salary) * 12) is checked
--      against the department's budget - not enough budget -> skipped;
--   3. the contract salary is updated (the trigger trg_contract_salary_guard
--      checks the change and writes it to SALARY_AUDIT), and the cost is
--      taken from the department's budget.
-- Every employee is handled in its own sub-block: an error (from the
-- function or from the trigger) undoes only this employee and is reported.
--
-- Programming elements: explicit cursor with a parameter, %ROWTYPE and
-- RECORD variables, LOOP / CONTINUE, IF, DML (UPDATE contract,
-- UPDATE department), GET DIAGNOSTICS, exceptions (no_data_found,
-- check_violation, OTHERS), calling a function.
-- =====================================================================

CREATE OR REPLACE PROCEDURE pr_apply_annual_raises(
        p_department_id INT  DEFAULT NULL,
        p_as_of         DATE DEFAULT CURRENT_DATE,
        INOUT p_raised     INT     DEFAULT 0,
        INOUT p_skipped    INT     DEFAULT 0,
        INOUT p_total_cost NUMERIC DEFAULT 0)
LANGUAGE plpgsql
AS $$
DECLARE
    v_dept        department%ROWTYPE;
    v_emp         RECORD;
    v_pct         NUMERIC;
    v_new_salary  NUMERIC(10,2);
    v_yearly_cost NUMERIC(12,2);
    v_budget      department.budget%TYPE;
    v_rows        INT;
    v_no_raise    INT := 0;
    v_no_budget   INT := 0;
    v_errors      INT := 0;

    -- explicit cursor with a parameter: employees with an open contract
    cur_emp CURSOR (p_dept INT) FOR
        SELECT e.employee_id, e.full_name, e.department_id,
               c.contract_id, c.salary
        FROM employee e
        JOIN contract c ON c.employee_id = e.employee_id
                       AND c.end_date IS NULL
        WHERE p_dept IS NULL OR e.department_id = p_dept
        ORDER BY e.department_id, e.employee_id;
BEGIN
    -- 1. Check the department (implicit cursor + FOUND)
    IF p_department_id IS NOT NULL THEN
        SELECT * INTO v_dept FROM department WHERE department_id = p_department_id;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Department % does not exist', p_department_id
                  USING ERRCODE = 'foreign_key_violation';
        END IF;
        RAISE NOTICE 'Annual raises for department % (%), as of %',
                     v_dept.department_id, v_dept.name, p_as_of;
    ELSE
        RAISE NOTICE 'Annual raises for the whole hospital, as of %', p_as_of;
    END IF;

    -- 2. The employees, one by one
    OPEN cur_emp(p_department_id);
    LOOP
        FETCH cur_emp INTO v_emp;
        EXIT WHEN NOT FOUND;

        BEGIN  -- sub-block: an error undoes only this employee
            v_pct := fn_calc_raise_pct(v_emp.employee_id, p_as_of);

            IF v_pct = 0 THEN
                v_no_raise := v_no_raise + 1;
                p_skipped  := p_skipped + 1;
                CONTINUE;
            END IF;

            v_new_salary  := ROUND(v_emp.salary * (1 + v_pct / 100), 2);
            v_yearly_cost := (v_new_salary - v_emp.salary) * 12;

            SELECT budget INTO v_budget
              FROM department
             WHERE department_id = v_emp.department_id;

            IF v_budget < v_yearly_cost THEN
                v_no_budget := v_no_budget + 1;
                p_skipped   := p_skipped + 1;
                RAISE NOTICE 'Employee % (%): raise of % costs % a year, department budget is only % - skipped',
                             v_emp.employee_id, v_emp.full_name, v_pct || '%', v_yearly_cost, v_budget;
                CONTINUE;
            END IF;

            -- the trigger trg_contract_salary_guard checks this change and audits it
            UPDATE contract
               SET salary        = v_new_salary,
                   last_raise_on = p_as_of
             WHERE contract_id = v_emp.contract_id;

            UPDATE department
               SET budget = budget - v_yearly_cost
             WHERE department_id = v_emp.department_id;
            GET DIAGNOSTICS v_rows = ROW_COUNT;

            IF v_rows = 1 THEN
                p_raised     := p_raised + 1;
                p_total_cost := p_total_cost + v_yearly_cost;
            END IF;

        EXCEPTION
            WHEN no_data_found THEN
                v_errors  := v_errors + 1;
                p_skipped := p_skipped + 1;
                RAISE NOTICE 'Employee % skipped: %', v_emp.employee_id, SQLERRM;
            WHEN check_violation THEN
                v_errors  := v_errors + 1;
                p_skipped := p_skipped + 1;
                RAISE NOTICE 'Employee % rejected by the contract rules: %', v_emp.employee_id, SQLERRM;
            WHEN OTHERS THEN
                v_errors  := v_errors + 1;
                p_skipped := p_skipped + 1;
                RAISE NOTICE 'Employee % failed: % [%]', v_emp.employee_id, SQLERRM, SQLSTATE;
        END;
    END LOOP;
    CLOSE cur_emp;

    RAISE NOTICE 'Raised: %, total yearly cost: %', p_raised, p_total_cost;
    RAISE NOTICE 'Skipped: % (no raise due: %, not enough budget: %, errors: %)',
                 p_skipped, v_no_raise, v_no_budget, v_errors;
END;
$$;
```

</details>

**Proof:** main program 2 gave a raise to 1,014 employees, with a yearly cost of 5,354,104.20 – see [D11](#d11-main-program-2--main2_annualraisessql). Test T8 shows the other branches: a department that does not exist, a second run (all 3 employees of department 347 already got a raise), and a budget of 10 (all 3 raises are rejected):

![T8](DBProject_345470181_329240709_328300504/step%204/images/11_Test_T8.png)

## D7. Trigger 1 – trg_contract_salary_guard (UPDATE)

`BEFORE UPDATE OF salary, end_date ON contract`, for each row:

- **Salary change:** not allowed on a contract that already ended, the salary cannot be reduced, and a raise above 20% is rejected because it needs a manual approval. A valid change sets `last_raise_on` and is written to `salary_audit`.
- **End date change:** not allowed on a contract that already ended, and a contract cannot end before the last shift of the employee.

An error is raised as `check_violation` (`23514`), and procedure 2 catches it.

<details>
<summary><b>Code – Trigger_ContractSalaryGuard.sql</b> (click to open)</summary>

```sql
-- =====================================================================
-- Trigger_ContractSalaryGuard.sql  -  Hospital HR, Stage D
-- TRIGGER 1 (UPDATE): trg_contract_salary_guard
--   BEFORE UPDATE OF salary, end_date ON contract, FOR EACH ROW
--
-- Rules for changing a contract:
--   salary change:
--     * a contract that already ended cannot get a new salary;
--     * the salary cannot be reduced;
--     * a raise above 20% needs a manual approval -> rejected here;
--     * a valid change sets last_raise_on (if the UPDATE did not set it)
--       and is written to SALARY_AUDIT (old, new, %, when, who).
--   end_date change:
--     * the end date of a contract that already ended cannot be changed;
--     * a contract cannot end before the employee's last recorded shift.
-- A rejected change raises an error with SQLSTATE 23514 (check_violation),
-- which the procedure pr_apply_annual_raises catches.
--
-- Programming elements: trigger function (NEW / OLD / TG_OP), RECORD,
-- IF / ELSIF, DML (INSERT into SALARY_AUDIT), exceptions.
-- =====================================================================

CREATE OR REPLACE FUNCTION trg_fn_contract_salary_guard()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_pct        NUMERIC(6,2);
    v_last_shift DATE;
BEGIN
    -- ---------------- salary ----------------
    IF NEW.salary IS DISTINCT FROM OLD.salary THEN

        IF OLD.end_date IS NOT NULL AND OLD.end_date < CURRENT_DATE THEN
            RAISE EXCEPTION 'Contract % ended on %: the salary of a closed contract cannot be changed',
                  OLD.contract_id, OLD.end_date
                  USING ERRCODE = 'check_violation';
        ELSIF NEW.salary < OLD.salary THEN
            RAISE EXCEPTION 'Contract %: the salary cannot be reduced (% -> %)',
                  OLD.contract_id, OLD.salary, NEW.salary
                  USING ERRCODE = 'check_violation';
        END IF;

        v_pct := ROUND((NEW.salary - OLD.salary) / OLD.salary * 100, 2);

        IF v_pct > 20 THEN
            RAISE EXCEPTION 'Contract %: a raise of % is above the 20%% limit and needs a manual approval',
                  OLD.contract_id, v_pct || '%'
                  USING ERRCODE = 'check_violation';
        END IF;

        -- stamp the raise date if the UPDATE did not set it
        IF NEW.last_raise_on IS NOT DISTINCT FROM OLD.last_raise_on THEN
            NEW.last_raise_on := GREATEST(CURRENT_DATE, NEW.start_date);
        END IF;

        INSERT INTO salary_audit (contract_id, employee_id, old_salary, new_salary, change_pct)
        VALUES (OLD.contract_id, OLD.employee_id, OLD.salary, NEW.salary, v_pct);
    END IF;

    -- ---------------- end date ----------------
    IF NEW.end_date IS DISTINCT FROM OLD.end_date THEN

        IF OLD.end_date IS NOT NULL AND OLD.end_date < CURRENT_DATE THEN
            RAISE EXCEPTION 'Contract % already ended on %: its end date cannot be changed',
                  OLD.contract_id, OLD.end_date
                  USING ERRCODE = 'check_violation';
        END IF;

        IF NEW.end_date IS NOT NULL THEN
            SELECT MAX(work_date) INTO v_last_shift
              FROM employee_shift
             WHERE employee_id = NEW.employee_id
               AND work_date >= NEW.start_date;

            IF v_last_shift > NEW.end_date THEN
                RAISE EXCEPTION 'Contract % cannot end on %: the employee has a shift on %',
                      OLD.contract_id, NEW.end_date, v_last_shift
                      USING ERRCODE = 'check_violation';
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_contract_salary_guard ON contract;

CREATE TRIGGER trg_contract_salary_guard
    BEFORE UPDATE OF salary, end_date ON contract
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_contract_salary_guard();
```

</details>

**Proof:** T1 – a valid 5% raise: the salary is updated and a row is added to `salary_audit`:

![T1](DBProject_345470181_329240709_328300504/step%204/images/04_Test_T1.png)

T2 – four rejected changes: a 30% raise, a salary cut, and a new salary and a new end date for a contract that ended:

![T2](DBProject_345470181_329240709_328300504/step%204/images/05_Test_T2.png)

T3 – a contract cannot end before the last shift; an end date after the shift is accepted:

![T3](DBProject_345470181_329240709_328300504/step%204/images/06_Test_T3.png)

## D8. Trigger 2 – trg_employee_shift_check (INSERT / UPDATE)

`BEFORE INSERT OR UPDATE ON employee_shift`, for each row. It checks that:

1. The shift is not before the hire date.
2. The employee has an active contract on that date.
3. Two shifts of the employee on the same day do not overlap, including shifts that cross midnight.
4. A **part-time employee** does not exceed `max_weekly_hours` in the week (Monday–Sunday).

On `UPDATE`, the old version of the row is not counted (`TG_OP`, `OLD`).

<details>
<summary><b>Code – Trigger_EmployeeShiftCheck.sql</b> (click to open)</summary>

```sql
-- =====================================================================
-- Trigger_EmployeeShiftCheck.sql  -  Hospital HR, Stage D
-- TRIGGER 2 (INSERT and UPDATE): trg_employee_shift_check
--   BEFORE INSERT OR UPDATE ON employee_shift, FOR EACH ROW
--
-- Rules for putting an employee on a shift:
--   1. not before the employee's hire date;
--   2. the employee must have a contract that is active on the work date;
--   3. no two shifts of the same employee may overlap on the same day;
--   4. a PART-TIME employee may not work more hours in that week
--      (Monday-Sunday) than the max_weekly_hours of the contract terms.
-- Uses the helper function fn_shift_minutes (Helper_ShiftMinutes.sql).
-- On UPDATE the row's old version is not counted.
--
-- Programming elements: trigger function (NEW / OLD / TG_OP), implicit
-- cursor (SELECT INTO STRICT), %ROWTYPE and RECORD, FOR loop over a query,
-- IF, exceptions (no_data_found -> own error message).
-- =====================================================================

CREATE OR REPLACE FUNCTION trg_fn_employee_shift_check()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_emp          RECORD;
    v_shift        shift%ROWTYPE;
    v_other        RECORD;
    v_new_start    INT;
    v_new_len      INT;
    v_other_start  INT;
    v_other_len    INT;
    v_week_minutes INT := 0;
BEGIN
    -- the employee (with the part-time limit, NULL for others) and the shift
    BEGIN
        SELECT e.employee_id, e.full_name, e.hire_date, pt.max_weekly_hours
          INTO STRICT v_emp
          FROM employee e
          LEFT JOIN parttime_employee pt ON pt.employee_id = e.employee_id
         WHERE e.employee_id = NEW.employee_id;

        SELECT * INTO STRICT v_shift FROM shift WHERE shift_id = NEW.shift_id;
    EXCEPTION
        WHEN no_data_found THEN
            RAISE EXCEPTION 'Employee % or shift % does not exist', NEW.employee_id, NEW.shift_id
                  USING ERRCODE = 'foreign_key_violation';
    END;

    -- rule 1: not before the hire date
    IF NEW.work_date < v_emp.hire_date THEN
        RAISE EXCEPTION 'Employee % (%) was hired on % - cannot work on %',
              v_emp.employee_id, v_emp.full_name, v_emp.hire_date, NEW.work_date
              USING ERRCODE = 'check_violation';
    END IF;

    -- rule 2: an active contract on the work date
    IF NOT EXISTS (SELECT 1 FROM contract c
                   WHERE c.employee_id = NEW.employee_id
                     AND c.start_date <= NEW.work_date
                     AND (c.end_date IS NULL OR c.end_date >= NEW.work_date)) THEN
        RAISE EXCEPTION 'Employee % (%) has no active contract on %',
              v_emp.employee_id, v_emp.full_name, NEW.work_date
              USING ERRCODE = 'check_violation';
    END IF;

    v_new_start := split_part(v_shift.start_time, ':', 1)::INT * 60
                 + split_part(v_shift.start_time, ':', 2)::INT;
    v_new_len   := fn_shift_minutes(v_shift.start_time, v_shift.end_time);

    -- rules 3 + 4: the employee's other shifts in the same week
    FOR v_other IN
        SELECT es.work_date, s.shift_id, s.shift_name, s.start_time, s.end_time
        FROM employee_shift es
        JOIN shift s ON s.shift_id = es.shift_id
        WHERE es.employee_id = NEW.employee_id
          AND date_trunc('week', es.work_date) = date_trunc('week', NEW.work_date)
          AND NOT (TG_OP = 'UPDATE'
                   AND es.employee_id = OLD.employee_id
                   AND es.work_date   = OLD.work_date
                   AND es.shift_id    = OLD.shift_id)
    LOOP
        v_other_len    := fn_shift_minutes(v_other.start_time, v_other.end_time);
        v_week_minutes := v_week_minutes + v_other_len;

        IF v_other.work_date = NEW.work_date THEN
            v_other_start := split_part(v_other.start_time, ':', 1)::INT * 60
                           + split_part(v_other.start_time, ':', 2)::INT;
            -- two intervals overlap if each one starts before the other ends
            IF v_new_start < v_other_start + v_other_len
               AND v_other_start < v_new_start + v_new_len THEN
                RAISE EXCEPTION 'Shift "%" (%-%) overlaps shift "%" (%-%) of employee % on %',
                      v_shift.shift_name, v_shift.start_time, v_shift.end_time,
                      v_other.shift_name, v_other.start_time, v_other.end_time,
                      NEW.employee_id, NEW.work_date
                      USING ERRCODE = 'check_violation';
            END IF;
        END IF;
    END LOOP;

    IF v_emp.max_weekly_hours IS NOT NULL
       AND v_week_minutes + v_new_len > v_emp.max_weekly_hours * 60 THEN
        RAISE EXCEPTION 'Part-time employee % (%) would work % hours in the week of % - the limit is % hours',
              v_emp.employee_id, v_emp.full_name,
              ROUND((v_week_minutes + v_new_len) / 60.0, 1),
              date_trunc('week', NEW.work_date)::DATE, v_emp.max_weekly_hours
              USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_employee_shift_check ON employee_shift;

CREATE TRIGGER trg_employee_shift_check
    BEFORE INSERT OR UPDATE ON employee_shift
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_employee_shift_check();
```

</details>

**Proof:** T4 – a valid shift for technician 5002, and three rejected ones: overlap, before the hire date, and no active contract. The same rules are checked on `UPDATE`:

![T4](DBProject_345470181_329240709_328300504/step%204/images/07_Test_T4.png)

T5 – technician 5001 is part-time (32 hours): four 8-hour shifts in one week pass, the fifth (40 hours) is rejected, and a shift in the next week passes:

![T5](DBProject_345470181_329240709_328300504/step%204/images/08_Test_T5.png)

## D9. Helper function – fn_shift_minutes

Returns the length of a shift in minutes. The hours are stored as `HH:MM` text; a shift that ends before it starts crosses midnight (22:30–06:30 = 480 minutes). Invalid text raises an error. Trigger 2 uses it. The proof is in the "Create programs" screenshot in [D1](#d1-changes-to-the-database--altertablesql).

<details>
<summary><b>Code – Helper_ShiftMinutes.sql</b> (click to open)</summary>

```sql
-- =====================================================================
-- Helper_ShiftMinutes.sql  -  Hospital HR, Stage D
-- Helper function (used by the trigger trg_employee_shift_check).
--
-- fn_shift_minutes(start_time, end_time) -> the length of a shift in
-- minutes. Shift times are stored as text 'HH:MM'. A shift whose end is
-- before its start crosses midnight (e.g. 22:00-06:00 = 480 minutes).
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_shift_minutes(p_start VARCHAR, p_end VARCHAR)
RETURNS INT
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_start INT;
    v_end   INT;
BEGIN
    -- 'HH:MM' -> minutes from midnight
    v_start := split_part(p_start, ':', 1)::INT * 60 + split_part(p_start, ':', 2)::INT;
    v_end   := split_part(p_end,   ':', 1)::INT * 60 + split_part(p_end,   ':', 2)::INT;

    IF v_end > v_start THEN
        RETURN v_end - v_start;              -- same day
    ELSE
        RETURN v_end + 24 * 60 - v_start;    -- crosses midnight
    END IF;

EXCEPTION
    WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'Invalid shift time "%"-"%": expected HH:MM', p_start, p_end
              USING ERRCODE = 'invalid_parameter_value';
END;
$$;

-- Check
SELECT fn_shift_minutes('08:00', '16:00') AS day_shift,
       fn_shift_minutes('22:30', '06:30') AS night_shift;
```

</details>

## D10. Main program 1 – Main1_LabOnboarding.sql

A `DO` block that calls the procedure `pr_onboard_lab_technicians` and prints the result. Then it calls `fn_lab_staffing_report('Hematology', 'workload')`, reads the returned `REFCURSOR` in a `FETCH` loop, and prints the 10 most loaded technicians. Any error is printed and raised again, so the whole program is cancelled.

<details>
<summary><b>Code – Main1_LabOnboarding.sql</b> (click to open)</summary>

```sql
-- =====================================================================
-- Main1_LabOnboarding.sql  -  Hospital HR, Stage D
-- MAIN PROGRAM 1: onboarding the lab technicians + staffing report
--
-- Calls:
--   PROCEDURE pr_onboard_lab_technicians  - completes the employment
--             details (full-time / part-time + first contract) of the lab
--             technicians that were linked in Stage C;
--   FUNCTION  fn_lab_staffing_report      - returns a REF CURSOR with the
--             staffing report of one specialty; the program reads it with
--             FETCH in a loop and prints the first 10 rows.
--
-- The file has three parts: the state BEFORE, the main program (DO block),
-- and the state AFTER - so the change in the database can be seen.
-- =====================================================================


-- ---------------------------------------------------------------------
-- BEFORE
-- ---------------------------------------------------------------------
SELECT COUNT(*)                                          AS technicians,
       COUNT(*) FILTER (WHERE lt.onboarded_on IS NULL)    AS not_onboarded,
       COUNT(f.employee_id)                               AS fulltime,
       COUNT(pt.employee_id)                              AS parttime,
       (SELECT COUNT(*) FROM contract c
         WHERE c.employee_id IN (SELECT employee_id FROM employee_lab_technician)) AS contracts,
       (SELECT budget FROM department WHERE department_type = 'Laboratory')      AS lab_budget
FROM employee_lab_technician lt
LEFT JOIN fulltime_employee f  ON f.employee_id  = lt.employee_id
LEFT JOIN parttime_employee pt ON pt.employee_id = lt.employee_id;


-- ---------------------------------------------------------------------
-- MAIN PROGRAM
-- ---------------------------------------------------------------------
DO $$
DECLARE
    v_fulltime INT := 0;
    v_parttime INT := 0;
    v_skipped  INT := 0;
    v_failed   INT := 0;
    v_cur      REFCURSOR;
    v_row      RECORD;
    v_count    INT := 0;
BEGIN
    RAISE NOTICE '=== Step 1: CALL pr_onboard_lab_technicians ===';
    CALL pr_onboard_lab_technicians(CURRENT_DATE, v_fulltime, v_parttime, v_skipped, v_failed);

    IF v_fulltime + v_parttime = 0 THEN
        RAISE NOTICE 'No technician was onboarded in this run';
    ELSE
        RAISE NOTICE 'Result: % full-time + % part-time = % technicians onboarded',
                     v_fulltime, v_parttime, v_fulltime + v_parttime;
    END IF;

    RAISE NOTICE '=== Step 2: fn_lab_staffing_report(''Hematology'', ''workload'') ===';
    v_cur := fn_lab_staffing_report('Hematology', 'workload');

    LOOP
        FETCH v_cur INTO v_row;
        EXIT WHEN NOT FOUND OR v_count >= 10;
        v_count := v_count + 1;
        RAISE NOTICE '%. % (emp %) | % % h | salary % | orders % (open %) | tests % | index %',
                     v_count, v_row.full_name, v_row.employee_id,
                     v_row.employment_type, v_row.weekly_hours, v_row.current_salary,
                     v_row.total_orders, v_row.open_orders,
                     v_row.tests_in_orders, v_row.workload_index;
    END LOOP;
    CLOSE v_cur;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Main program 1 failed: % [%]', SQLERRM, SQLSTATE;
        RAISE;   -- undo everything
END;
$$;


-- ---------------------------------------------------------------------
-- AFTER
-- ---------------------------------------------------------------------
SELECT COUNT(*)                                          AS technicians,
       COUNT(*) FILTER (WHERE lt.onboarded_on IS NULL)    AS not_onboarded,
       COUNT(f.employee_id)                               AS fulltime,
       COUNT(pt.employee_id)                              AS parttime,
       (SELECT COUNT(*) FROM contract c
         WHERE c.employee_id IN (SELECT employee_id FROM employee_lab_technician)) AS contracts,
       (SELECT budget FROM department WHERE department_type = 'Laboratory')      AS lab_budget
FROM employee_lab_technician lt
LEFT JOIN fulltime_employee f  ON f.employee_id  = lt.employee_id
LEFT JOIN parttime_employee pt ON pt.employee_id = lt.employee_id;

-- a few of the new rows
SELECT lt.employee_id, e.full_name, lt.onboarded_on,
       CASE WHEN f.employee_id IS NOT NULL THEN 'Full-time' ELSE 'Part-time' END AS type,
       f.annual_leave_days, f.pension_plan, pt.hourly_rate, pt.max_weekly_hours,
       c.contract_id, c.start_date, c.salary
FROM employee_lab_technician lt
JOIN employee e                ON e.employee_id  = lt.employee_id
JOIN contract c                ON c.employee_id  = lt.employee_id
LEFT JOIN fulltime_employee f  ON f.employee_id  = lt.employee_id
LEFT JOIN parttime_employee pt ON pt.employee_id = lt.employee_id
ORDER BY lt.employee_id
LIMIT 6;
```

</details>

**Proof:**

| | Before | After |
|-|-|-|
| Technicians not onboarded | 500 | 0 |
| Full-time / part-time technicians | 0 / 0 | 251 / 249 |
| Contracts of technicians | 0 | 500 |
| Lab budget | 0 | 80,663,060.94 |

![Main 1](DBProject_345470181_329240709_328300504/step%204/images/02_Main1_LabOnboarding.png)

## D11. Main program 2 – Main2_AnnualRaises.sql

A `DO` block that calls `fn_calc_raise_pct` in a `FOREACH` loop for 8 sample employees (a preview). Every call is in a block with `EXCEPTION`, so an employee without a contract (2) and one who does not exist (999999) are reported without stopping the program. Then it calls `pr_apply_annual_raises` for the whole hospital and prints a summary.

<details>
<summary><b>Code – Main2_AnnualRaises.sql</b> (click to open)</summary>

```sql
-- =====================================================================
-- Main2_AnnualRaises.sql  -  Hospital HR, Stage D
-- MAIN PROGRAM 2: the annual salary raises
--
-- Calls:
--   FUNCTION  fn_calc_raise_pct       - a preview: the raise each of a few
--             sample employees deserves (different kinds of employees,
--             and two that cause an error, to show the error handling);
--   PROCEDURE pr_apply_annual_raises  - gives the raises to the whole
--             hospital (the trigger trg_contract_salary_guard audits every
--             change in SALARY_AUDIT).
--
-- Run after Main1_LabOnboarding.sql (so the lab technicians already have
-- contracts and get raises too). Running it again in the same year gives
-- no new raises (everyone was raised in the last 12 months).
-- =====================================================================


-- ---------------------------------------------------------------------
-- BEFORE
-- ---------------------------------------------------------------------
SELECT (SELECT COUNT(*) FROM salary_audit)                                 AS audit_rows,
       (SELECT COUNT(*) FROM contract WHERE last_raise_on IS NOT NULL)     AS raised_contracts,
       (SELECT SUM(salary) FROM contract WHERE end_date IS NULL)           AS monthly_payroll,
       (SELECT SUM(budget) FROM department)                                AS total_budget;

SELECT c.employee_id, e.full_name, c.contract_id, c.salary, c.last_raise_on
FROM contract c
JOIN employee e ON e.employee_id = c.employee_id
WHERE c.end_date IS NULL
  AND c.employee_id IN (1, 4, 14, 33, 5001, 5002)
ORDER BY c.employee_id;


-- ---------------------------------------------------------------------
-- MAIN PROGRAM
-- ---------------------------------------------------------------------
DO $$
DECLARE
    v_sample  INT[] := ARRAY[1, 4, 14, 33, 5001, 5002, 2, 999999];
    v_emp_id  INT;
    v_pct     NUMERIC;
    v_raised  INT     := 0;
    v_skipped INT     := 0;
    v_cost    NUMERIC := 0;
BEGIN
    RAISE NOTICE '=== Step 1: preview with fn_calc_raise_pct ===';
    FOREACH v_emp_id IN ARRAY v_sample LOOP
        BEGIN
            v_pct := fn_calc_raise_pct(v_emp_id);
            RAISE NOTICE 'Employee %: raise %', v_emp_id, v_pct || '%';
        EXCEPTION
            WHEN no_data_found THEN
                RAISE NOTICE 'Employee %: no raise - %', v_emp_id, SQLERRM;
        END;
    END LOOP;

    RAISE NOTICE '=== Step 2: CALL pr_apply_annual_raises (whole hospital) ===';
    CALL pr_apply_annual_raises(NULL, CURRENT_DATE, v_raised, v_skipped, v_cost);

    IF v_raised = 0 THEN
        RAISE NOTICE 'No raises were given in this run';
    ELSE
        RAISE NOTICE 'Done: % employees raised, % skipped, yearly cost %, average % per employee',
                     v_raised, v_skipped, v_cost, ROUND(v_cost / v_raised, 2);
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Main program 2 failed: % [%]', SQLERRM, SQLSTATE;
        RAISE;   -- undo everything
END;
$$;


-- ---------------------------------------------------------------------
-- AFTER
-- ---------------------------------------------------------------------
SELECT (SELECT COUNT(*) FROM salary_audit)                                 AS audit_rows,
       (SELECT COUNT(*) FROM contract WHERE last_raise_on IS NOT NULL)     AS raised_contracts,
       (SELECT SUM(salary) FROM contract WHERE end_date IS NULL)           AS monthly_payroll,
       (SELECT SUM(budget) FROM department)                                AS total_budget;

SELECT c.employee_id, e.full_name, c.contract_id, c.salary, c.last_raise_on
FROM contract c
JOIN employee e ON e.employee_id = c.employee_id
WHERE c.end_date IS NULL
  AND c.employee_id IN (1, 4, 14, 33, 5001, 5002)
ORDER BY c.employee_id;

-- the audit rows written by the trigger for the same employees
SELECT audit_id, contract_id, employee_id, old_salary, new_salary, change_pct, changed_at, changed_by
FROM salary_audit
WHERE employee_id IN (1, 4, 14, 33, 5001, 5002)
ORDER BY employee_id;
```

</details>

**Proof:**

| | Before | After |
|-|-|-|
| Rows in `salary_audit` | 0 | 1,014 |
| Monthly salaries, total | 14,094,543.13 | 14,540,718.48 |
| Department budgets, total | 1,350,766,231.41 | 1,345,412,127.21 |

The budgets dropped exactly by the yearly cost of the raises (5,354,104.20), and the percentages in the audit are the same as in the preview:

![Main 2](DBProject_345470181_329240709_328300504/step%204/images/03_Main2_AnnualRaises.png)

## D12. Backup 4

**Backup file: [`backup4.sql`](DBProject_345470181_329240709_328300504/step%204/backup4.sql)** – a `pg_dump` of the HR database after Stage D: the changes of `AlterTable.sql`, all the programs and triggers, and the data after both main programs. The `lab_reader` password is replaced with `REPLACE_WITH_LAB_READER_PASSWORD`.

**Tested:** restored into an empty database without errors: 1,014 rows in `salary_audit`, 20,500 contracts, 751 full-time and 749 part-time employees, and all 7 programs and 3 triggers.

## D13. Running Stage D

First build the integrated database as in [C12](#c12-running-stage-c), with the HR database from `backup3.sql`. Then, from the `step 4` folder:

```bash
for f in AlterTable Helper_ShiftMinutes Function_CalcRaisePct Function_LabStaffingReport \
         Procedure_OnboardLabTechnicians Procedure_ApplyAnnualRaises \
         Trigger_ContractSalaryGuard Trigger_EmployeeShiftCheck \
         Main1_LabOnboarding Main2_AnnualRaises Tests; do
  docker exec -i stage3_hr_db psql -U hr_admin -d hospital_hr < "$f.sql"
done
```

**Or** restore the final state from `backup4.sql` instead of `backup3.sql`:

```bash
docker cp backup4.sql stage3_hr_db:/tmp/
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/backup4.sql
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -c "ALTER USER MAPPING FOR CURRENT_USER SERVER lab_server OPTIONS (SET password 'YOUR_LAB_READER_PASSWORD')"
```

In pgAdmin, reading the `REFCURSOR` needs an open transaction:

```sql
BEGIN;
SELECT fn_lab_staffing_report('Hematology', 'workload');
FETCH 10 FROM lab_staff_cur;
COMMIT;
```

## D14. Notes

- **Server clock:** the server runs in UTC, so `changed_at` in `salary_audit` is two hours behind Israel time.
- **Numbering:** `ROLLBACK` does not return sequence and identity numbers (this is how PostgreSQL works), so the audit row in T1 has a number above 1,014.
- **Effect on Stage B queries:** the technicians now have an employment type and a contract, so the results of Q3, Q5 and Q8 change. They do not appear in Q7, because their contracts are open.
- **Load rule:** the lab data is very uniform (38–44 orders per technician), so no technician reached the 16-hour level.

---

# Stage E – Graphical user interface

An application for working with the **integrated database** of Stages C–D: the HR tables, the link tables, the salary audit and the lab tables. It can add, view, update and delete data, run the queries of Stage B and the programs of Stage D, and it shows what the triggers did.

## E1. Tools and way of work

| Tool | Use |
|-|-|
| **Python 3** | The language of the application |
| **Flask** | A small web server that runs locally (`127.0.0.1:5000`) and shows the screens in the browser |
| **psycopg 3** | Connects to PostgreSQL and runs the SQL |
| **Jinja2, HTML, CSS, JavaScript** | The templates and design of the screens, and the search boxes in long drop-down lists |
| **Playwright + Edge** | Took the screenshots by running the application in a real browser |

**Why a web application and not Tkinter:** a browser gives better tables, forms and design, and the application still runs only on the local computer.

| File | Role |
|-|-|
| [`app.py`](DBProject_345470181_329240709_328300504/step%205/app/app.py) | All the screens (routes) |
| [`schema.py`](DBProject_345470181_329240709_328300504/step%205/app/schema.py) | A description of every table: the form fields, the key, and a display query with `JOIN`s that shows names instead of foreign keys |
| [`reports.py`](DBProject_345470181_329240709_328300504/step%205/app/reports.py) | The queries of Stages B–C and the programs of Stage D |
| [`db.py`](DBProject_345470181_329240709_328300504/step%205/app/db.py) | The database connection, the `RAISE NOTICE` messages and clear error messages |
| [`step 5/app/templates/`](DBProject_345470181_329240709_328300504/step%205/app/templates), [`step 5/app/static/`](DBProject_345470181_329240709_328300504/step%205/app/static) | HTML templates, CSS and JavaScript |

The screens are **generic**: one list, one form and one delete screen work for every table, by its description in `schema.py`.

**Principles:**
- **SQL with parameters** (`%s`), and table and column names built with `psycopg.sql.Identifier`. A value the user types never becomes part of the query text.
- **Every action is one transaction.** If the database rejects it, there is a `ROLLBACK`, and the user sees a clear message and the form with the typed values.
- **The login is a real PostgreSQL user.** The password is kept only in memory, not in a file or a cookie.

## E2. Running the application

Full instructions: [`HowToRun.md`](DBProject_345470181_329240709_328300504/step%205/HowToRun.md). In short – start the integrated database ([C12](#c12-running-stage-c), [D13](#d13-running-stage-d)), and from the `step 5` folder run [`run_app.ps1`](DBProject_345470181_329240709_328300504/step%205/run_app.ps1):

```powershell
powershell -ExecutionPolicy Bypass -File run_app.ps1
```

The first run creates a virtual environment and installs `flask` and `psycopg`. The browser opens at `http://127.0.0.1:5000`. Log in as `hr_admin` with the password of the HR database.

## E3. Login and home screen

**Login:** a PostgreSQL user name and password. "Server" allows changing the host, port and database.

![Login](DBProject_345470181_329240709_328300504/step%205/images/01_Login.png)

**Home:** the entry to every screen. It shows key numbers (each is a link), employees by department and employment type, the last salary changes, and a tile for every table with its actions. The lab tables are marked "read only".

![Home](DBProject_345470181_329240709_328300504/step%205/images/02_Home.png)

## E4. Table screens – names instead of numbers

**Foreign keys are shown as names**, using `JOIN`s: the list of employees shows the department and position names, not their numbers.

![Employees](DBProject_345470181_329240709_328300504/step%205/images/03_List_Employees.png)

Every list has **search** in all the columns, **sorting** by clicking a column title, and **pages** of 25 rows. They run in the database (`ILIKE`, `ORDER BY`, `LIMIT/OFFSET`), so a table of 40,000 rows is also fast. Here – a search for "cohen", newest hire date first:

![Search and sort](DBProject_345470181_329240709_328300504/step%205/images/04_List_Search_Sort.png)

The list of contracts, with a status (active / ended) calculated from `end_date`:

![Contracts](DBProject_345470181_329240709_328300504/step%205/images/05_List_Contracts.png)

## E5. Insert

**Every foreign key is a drop-down list of names**, with a search box above long lists. The screen suggests the next free number for a new record, and contract numbers come from the sequence of Stage D.

![Insert form](DBProject_345470181_329240709_328300504/step%205/images/06_Insert_Employee_Form.png)

After saving, the screen shows the new record as it was stored:

![Inserted](DBProject_345470181_329240709_328300504/step%205/images/07_Insert_Employee_Saved.png)

The employment type (ISA) is set in the screen of the subclass table, which offers only employees without a type:

![Part-time](DBProject_345470181_329240709_328300504/step%205/images/08_Insert_Parttime_Saved.png)

## E6. Update – fill in the key, the system loads the rest

The user chooses the key, by name, and the system loads the other fields. A composite key has a field for each part. A contract is chosen in two steps: the employee, and then one of the employee's contracts.

![Choose key](DBProject_345470181_329240709_328300504/step%205/images/09_Update_Contract_ChooseKey.png)

"Load the record" reads the record (`SELECT ... WHERE <key>`) and fills the form. Then the user changes it and saves (`UPDATE ... WHERE <key>`):

![Loaded](DBProject_345470181_329240709_328300504/step%205/images/10_Update_Contract_Loaded.png)

## E7. Delete

The screen shows the record with its names, and deletes only after a confirmation:

![Delete confirm](DBProject_345470181_329240709_328300504/step%205/images/15_Delete_Employee_Confirm.png)

![Deleted](DBProject_345470181_329240709_328300504/step%205/images/16_Delete_Employee_Done.png)

If other records still use it, the database refuses (`FOREIGN KEY`), and the screen says in which table. Here – trying to delete the lab department, which has 500 employees:

![Delete refused](DBProject_345470181_329240709_328300504/step%205/images/14_Delete_Department_Refused.png)

## E8. Triggers and constraints in the screens

**`trg_contract_salary_guard`** approves a 5% raise and writes it to `salary_audit`. The screen shows the new audit row (the yellow message):

![Salary trigger](DBProject_345470181_329240709_328300504/step%205/images/11_Update_Contract_Trigger_Audit.png)

The same trigger **rejects** a salary cut. The message is the text of its `RAISE EXCEPTION`:

![Salary trigger rejects](DBProject_345470181_329240709_328300504/step%205/images/12_Update_Contract_Trigger_Rejects.png)

**`trg_employee_shift_check`** rejects a shift before the hire date:

![Shift trigger](DBProject_345470181_329240709_328300504/step%205/images/13_Insert_Shift_Trigger_Rejects.png)

**`CHECK` constraints** are shown as a clear sentence, for example "The salary must be greater than 0".

## E9. Integration tables and the lab system

The link tables of Stage C work like any other table. `employee_lab_technician` shows the HR employee next to the lab technician, whose data is read from the lab through `postgres_fdw`:

![Link table](DBProject_345470181_329240709_328300504/step%205/images/17_Link_Employee_LabTechnician.png)

The trigger of Stage C checks every link. Here we tried to link an employee to a technician that the lab registered as another employee:

![Link trigger](DBProject_345470181_329240709_328300504/step%205/images/18_Link_Trigger_Rejects.png)

`lab_department_map` – the department name in the lab, the HR department, and the number of orders:

![Department map](DBProject_345470181_329240709_328300504/step%205/images/19_Link_LabDepartmentMap.png)

**The lab tables are read only**, as decided in Stage C. The orders screen uses the view `v_lab_order_overview`:

![Lab orders](DBProject_345470181_329240709_328300504/step%205/images/20_Lab_Orders_ReadOnly.png)

## E10. Employee profile

Clicking an employee opens a profile with the data from all the tables: department, position, employment type, salary, contracts, certifications, last shifts and salary audit. A lab technician also has the workload from `v_hr_lab_staff`. The raise the employee deserves now is calculated by `fn_calc_raise_pct`.

![Profile](DBProject_345470181_329240709_328300504/step%205/images/21_Employee_Profile.png)

## E11. Queries screen (Stage B, Stage C)

All 8 SELECT, 3 UPDATE and 3 DELETE queries of Stage B, and two queries on the views of Stage C.

![Queries](DBProject_345470181_329240709_328300504/step%205/images/22_Queries.png)

A SELECT query shows its description, SQL code, number of rows, run time and result. **Q3** and **Q7**:

![Q3](DBProject_345470181_329240709_328300504/step%205/images/23_Query_Q3.png)

![Q7](DBProject_345470181_329240709_328300504/step%205/images/24_Query_Q7.png)

UPDATE and DELETE queries change data, so they have two options: **Test run** (runs and does `ROLLBACK`) or **Run and save** (`COMMIT`, after a confirmation). **U1** would change 120 contracts, and the trigger would write 120 rows to `salary_audit`:

![U1](DBProject_345470181_329240709_328300504/step%205/images/25_Query_U1_TestRun.png)

## E12. Procedures and functions screen (Stage D)

Runs the 2 functions and 2 procedures of Stage D, with their parameters as form fields. The procedures also have Test run (the default) and Run and save. The `RAISE NOTICE` messages appear below the result.

![Programs](DBProject_345470181_329240709_328300504/step%205/images/26_Programs.png)

**Function 1 – `fn_calc_raise_pct`** returns 0% here, because the technician got a raise less than 12 months before the chosen date:

![fn_calc_raise_pct](DBProject_345470181_329240709_328300504/step%205/images/27_Function_CalcRaisePct.png)

**Function 2 – `fn_lab_staffing_report`** returns a `REFCURSOR`. The screen reads it with `FETCH ALL` in the same transaction:

![fn_lab_staffing_report](DBProject_345470181_329240709_328300504/step%205/images/28_Function_LabStaffingReport_RefCursor.png)

**Procedure 2 – `pr_apply_annual_raises`**, a test run for the lab on 15/01/2028: 500 employees would get a raise. The screen shows the `INOUT` parameters and the audit rows, and ends with `ROLLBACK`:

![pr_apply_annual_raises](DBProject_345470181_329240709_328300504/step%205/images/29_Procedure_AnnualRaises_TestRun.png)

**Procedure 1 – `pr_onboard_lab_technicians`:** all the technicians were already onboarded, so we prepared a case. For one technician (Sample Technician A) we deleted the part-time row and the contract, and cleared `onboarded_on`:

![Onboarded cleared](DBProject_345470181_329240709_328300504/step%205/images/30_Link_Onboarded_Cleared.png)

The procedure (Run and save) found the technician, created the part-time row and the contract again, and increased the budget of the lab:

![pr_onboard_lab_technicians](DBProject_345470181_329240709_328300504/step%205/images/31_Procedure_Onboard_Saved.png)

The profile after the onboarding:

![After onboarding](DBProject_345470181_329240709_328300504/step%205/images/32_Profile_After_Onboarding.png)

## E13. Tests

All the tests ran on a database restored from `backup4.sql`:
- **All the screens load:** a script opened 90 pages – the lists of all 18 tables, every form, all 16 queries, the profile and the programs. The slowest page took less than a second.
- **CRUD in every table that can be changed:** a script added, updated and deleted a test record in each of the 13 tables, and checked every trigger and constraint (33 steps, all passed). The test records were deleted.
- **The scenarios in the screenshots** ran in a real Edge browser, like a user. The changes were saved only in the local test database; `backup4.sql` did not change.
