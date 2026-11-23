# Hospital HR – Database Project, Stage A

|||
|-|-|
|**Course**|Database Systems (בסיסי נתונים)|
|**System**|Hospital management system|
|**Selected unit**|Human Resources (HR)|
|**Submitted by**|David Uzan – 345470181<br>Ariel Yazdi – 329240709<br>Daniel Frank – 328300504|
|**Stage**|A – Design, build, data population and backup|

\---

## Table of contents

1. [Introduction](#1-introduction)
2. [ERD and DSD](#2-erd-and-dsd)
3. [Design decisions](#3-design-decisions)
4. [Data dictionary](#4-data-dictionary)
5. [Normalization (3NF)](#5-normalization-3nf)
6. [SQL scripts](#6-sql-scripts)
7. [Data population – 3 methods](#7-data-population--3-methods)
8. [Backup and restore](#8-backup-and-restore)
9. [Running the project](#9-running-the-project)
10. [Repository structure](#10-repository-structure)
11. [Notes and known limitations](#11-notes-and-known-limitations)

\---

## 1\. Introduction

The system manages the human-resources data of a hospital. It stores:

* **Departments** of the hospital and their location and budget.
* **Positions** (job titles) and their pay grade.
* **Employees**: personal details, hire date, the position they hold and the department they work in. Every employee is either a **full-time** or a **part-time** employee, each with its own specific details.
* **Employment contracts**: every employee can have several contracts over time (start date, end date, salary).
* **Certifications** (e.g. First Aid, Fire Safety) and which employees earned them, with issue and expiry dates.
* **Shifts** (shift types and hours) and the **shift schedule**: which employee worked which shift on which date.

**Main functionality the system supports:**

* Managing employees and assigning them to positions and departments.
* Tracking the contract history and salary of each employee.
* Tracking employee certifications and finding certifications that are about to expire.
* Planning and recording the shift schedule.

> \*\*Screens:\*\* per the course instructor's instructions, the Google AI Studio screens were not created for this stage.

\---

## 2\. ERD and DSD

### ERD

!\[ERD](DBProject\_345470181\_329240709\_328300504/step%201/images/ERD.png)

### DSD (relational schema)

!\[DSD](DBProject\_345470181\_329240709\_328300504/step%201/images/DSD.png)

Source files: `ERD.erdplus` and `DSD.erdplus` in the `step 1` folder.

\---

## 3\. Design decisions

|Decision|Reason|
|-|-|
|**ISA hierarchy** `EMPLOYEE` → `FULLTIME\_EMPLOYEE` / `PARTTIME\_EMPLOYEE`, **disjoint**|An employee is either full-time or part-time, never both. Each type has attributes the other doesn't have (annual leave and pension vs. hourly rate and weekly hours).|
|ISA translated in the **E/R style** (one table per entity)|The subclass tables hold only their own attributes, with `employee\_id` as both primary key and foreign key. Common attributes are stored once, in `EMPLOYEE`. `ON DELETE CASCADE` removes the subclass row when the employee is deleted.|
|**Weak entities** `EMPLOYEE\_CERTIFICATION` and `EMPLOYEE\_SHIFT`|They cannot be identified on their own; their key is made of the keys of their owners (plus `work\_date` for shifts). They also implement the M:N relationships Employee–Certification and Employee–Shift.|
|`CONTRACT` is a separate entity with a **1:N** relationship to `EMPLOYEE`|An employee signs a new contract every time the previous one ends, so the history is kept.|
|`end\_date` (contract) and `expired\_on` (certification) may be **NULL**|An open-ended contract has no end date; some certifications never expire.|
|`DEPARTMENT.name` and `EMPLOYEE.email` are **UNIQUE**|No two departments share a name; every employee has their own work e-mail.|
|Shift times stored as `VARCHAR(5)` in `HH:MM` format|ERDPlus offers no TIME type in its list, so the format is kept as text.|
|**Constraints (CHECK)** added by hand after the ERDPlus export|`pay\_grade > 0`, `budget >= 0`, `salary > 0`, `hourly\_rate > 0`, `0 < max\_weekly\_hours <= 40`, `annual\_leave\_days >= 0`, `end\_date >= start\_date`, `expired\_on > issued\_on`.|



\---

## 4\. Data dictionary

### POSITION

**Purpose:** a job position that employees can hold.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|position\_id|INT|PK|Position identifier|
|title|VARCHAR(50)|NOT NULL|Job title|
|pay\_grade|INT|NOT NULL, > 0|Pay grade of the position|

**Relationships:** one position is held by many employees (1:N with `EMPLOYEE`).

### DEPARTMENT

**Purpose:** an organizational unit of the hospital.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|department\_id|INT|PK|Department identifier|
|name|VARCHAR(100)|NOT NULL, UNIQUE|Department name|
|location|VARCHAR(100)|NOT NULL|Location of the department|
|budget|NUMERIC(12,2)|NOT NULL, >= 0|Department budget|

**Relationships:** one department has many employees (1:N with `EMPLOYEE`).

### EMPLOYEE

**Purpose:** a person employed by the hospital. Superclass of the ISA hierarchy.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|employee\_id|INT|PK|Employee identifier|
|full\_name|VARCHAR(100)|NOT NULL|Full name|
|email|VARCHAR(100)|NOT NULL, UNIQUE|Work e-mail|
|hire\_date|DATE|NOT NULL|Date the employee was hired|
|position\_id|INT|FK → POSITION, NOT NULL|Position held|
|department\_id|INT|FK → DEPARTMENT, NOT NULL|Department the employee works in|

**Relationships:** holds one position; works in one department; signs many contracts; ISA → `FULLTIME\_EMPLOYEE` / `PARTTIME\_EMPLOYEE`; M:N with `CERTIFICATION` and with `SHIFT`.

### FULLTIME\_EMPLOYEE (ISA of EMPLOYEE)

**Purpose:** details that exist only for full-time employees.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|employee\_id|INT|PK, FK → EMPLOYEE (ON DELETE CASCADE)|The employee|
|annual\_leave\_days|INT|NOT NULL, >= 0|Annual leave entitlement|
|pension\_plan|VARCHAR(50)|NOT NULL|Pension fund|

### PARTTIME\_EMPLOYEE (ISA of EMPLOYEE)

**Purpose:** details that exist only for part-time employees.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|employee\_id|INT|PK, FK → EMPLOYEE (ON DELETE CASCADE)|The employee|
|hourly\_rate|NUMERIC(6,2)|NOT NULL, > 0|Pay per hour|
|max\_weekly\_hours|INT|NOT NULL, 1–40|Maximum hours per week|

### CONTRACT

**Purpose:** an employment contract signed by an employee.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|contract\_id|INT|PK|Contract identifier|
|start\_date|DATE|NOT NULL|Contract start|
|salary|NUMERIC(10,2)|NOT NULL, > 0|Monthly salary|
|end\_date|DATE|NULL allowed, >= start\_date|Contract end; NULL = open-ended|
|employee\_id|INT|FK → EMPLOYEE, NOT NULL|The employee who signed it|

**Relationships:** each contract belongs to exactly one employee (N:1 with `EMPLOYEE`).

### CERTIFICATION

**Purpose:** a professional certification that can be awarded.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|certification\_id|INT|PK|Certification identifier|
|name|VARCHAR(100)|NOT NULL|Certification name|
|issuing\_body|VARCHAR(100)|NOT NULL|Organization that issues it|

**Relationships:** M:N with `EMPLOYEE` through `EMPLOYEE\_CERTIFICATION`.

### EMPLOYEE\_CERTIFICATION (weak entity)

**Purpose:** records that an employee earned a certification.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|issued\_on|DATE|NOT NULL|Date awarded|
|expired\_on|DATE|NULL allowed, > issued\_on|Expiry date; NULL = never expires|
|certification\_id|INT|PK, FK → CERTIFICATION|The certification|
|employee\_id|INT|PK, FK → EMPLOYEE|The employee|

### SHIFT

**Purpose:** a type of work shift.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|shift\_id|INT|PK|Shift identifier|
|shift\_name|VARCHAR(50)|NOT NULL|e.g. Morning, Night|
|start\_time|VARCHAR(5)|NOT NULL|Start time, `HH:MM`|
|end\_time|VARCHAR(5)|NOT NULL|End time, `HH:MM`|

**Relationships:** M:N with `EMPLOYEE` through `EMPLOYEE\_SHIFT`.

### EMPLOYEE\_SHIFT (weak entity)

**Purpose:** records which employee worked which shift on which date.

|Column|Type|Constraints|Meaning|
|-|-|-|-|
|work\_date|DATE|PK|Date of the shift|
|shift\_id|INT|PK, FK → SHIFT|The shift|
|employee\_id|INT|PK, FK → EMPLOYEE|The employee|

\---

## 5\. Normalization (3NF)

The functional dependencies below are the design assumptions about the hospital.

|Table|Key(s)|Functional dependencies|
|-|-|-|
|POSITION|position\_id|position\_id → title, pay\_grade|
|DEPARTMENT|department\_id; name|department\_id → name, location, budget; name → department\_id|
|EMPLOYEE|employee\_id; email|employee\_id → full\_name, email, hire\_date, position\_id, department\_id; email → employee\_id|
|FULLTIME\_EMPLOYEE|employee\_id|employee\_id → annual\_leave\_days, pension\_plan|
|PARTTIME\_EMPLOYEE|employee\_id|employee\_id → hourly\_rate, max\_weekly\_hours|
|CONTRACT|contract\_id|contract\_id → start\_date, salary, end\_date, employee\_id|
|CERTIFICATION|certification\_id|certification\_id → name, issuing\_body|
|EMPLOYEE\_CERTIFICATION|(certification\_id, employee\_id)|(certification\_id, employee\_id) → issued\_on, expired\_on|
|SHIFT|shift\_id|shift\_id → shift\_name, start\_time, end\_time|
|EMPLOYEE\_SHIFT|(work\_date, shift\_id, employee\_id)|none – all attributes are in the key|

**Result:** in every table, the left side of every FD is a superkey. Therefore every table is in **BCNF**, and so also in **3NF**.

**Assumptions the result depends on:**

* `title` does not determine `pay\_grade` (the same title can exist at different pay grades). If it did, `title → pay\_grade` would break 3NF.
* A certification's `name` does not determine its `issuing\_body`.

\---

## 6\. SQL scripts

|File|Purpose|
|-|-|
|`createTables.sql`|Creates the 10 tables with all keys and constraints (ERDPlus export + hand-added CHECKs and ON DELETE CASCADE).|
|`dropTables.sql`|Drops all tables, child tables first, so foreign keys never block a drop.|
|`insertTables.sql`|All the data, in the correct order (see section 7).|
|`selectAll.sql`|`SELECT \*` from every table.|

\---

## 7\. Data population – 3 methods

**Row counts:**

|Table|Rows|Method|
|-|-|-|
|POSITION|500|Manual INSERT|
|SHIFT|500|Manual INSERT|
|CERTIFICATION|500|Manual INSERT|
|DEPARTMENT|500|Mockaroo|
|EMPLOYEE|1,000|Mockaroo|
|FULLTIME\_EMPLOYEE|500|Python|
|PARTTIME\_EMPLOYEE|500|Python|
|CONTRACT|**20,000**|Python|
|EMPLOYEE\_CERTIFICATION|2,000|Python|
|EMPLOYEE\_SHIFT|**20,000**|Python|

**Insert order** (because of the foreign keys): manual inserts → `DEPARTMENT` → `EMPLOYEE` → Python output.
All of it is combined in `insertTables.sql` (same content as `init-db/02-seed-data.sql`).

### Method 1 – Manual INSERT commands

Folder: `ManualInserts/` – file `insert\_manual.sql`.
Explicit `INSERT INTO ... VALUES (...)` commands for `POSITION`, `SHIFT` and `CERTIFICATION`.

!\[Manual inserts](DBProject\_345470181\_329240709\_328300504/step%201/images/method1\_manual.png)

### Method 2 – Mockaroo

Folder: `mockarooFiles/` – files `mockaroo\_department.sql`, `mockaroo\_employee.sql`, `MOCKAROO\_SETUP.md`.

|Table|Field|Mockaroo type / formula|
|-|-|-|
|DEPARTMENT|department\_id|Row Number|
||name|Formula: `"Department " + this.to\_s` (unique)|
||location|City|
||budget|Number 50,000–5,000,000, 2 decimals|
|EMPLOYEE|employee\_id|Row Number|
||full\_name|Full Name|
||email|Formula built from the name and the row number (unique)|
||hire\_date|Datetime 2005–2025, format `yyyy-mm-dd`|
||position\_id|Number 1–500|
||department\_id|Number 1–500|

!\[Mockaroo department](DBProject\_345470181\_329240709\_328300504/step%201/images/method2\_mockaroo\_department.png)
!\[Mockaroo employee](DBProject\_345470181\_329240709\_328300504/step%201/images/method2\_mockaroo\_employee.png)

### Method 3 – Python script

Folder: `Programing/` – files `generate\_data.py` (code) and `insert\_programing.sql` (output).

The script reads each employee's `hire\_date` from the Mockaroo file and generates:

* **FULLTIME / PARTTIME:** the 1,000 employees are split randomly, 500 each, so every employee is in exactly one subclass (disjoint ISA).
* **CONTRACT (20,000):** consecutive, non-overlapping contracts that start on the hire date; employees with longer tenure get more contracts; some last contracts are open-ended (NULL); salary rises over time.
* **EMPLOYEE\_CERTIFICATION (2,000):** two different certifications per employee, issued after the hire date; 20% never expire.
* **EMPLOYEE\_SHIFT (20,000):** 20 different work dates per employee in the last year, never before the hire date.

A fixed random seed makes the output identical on every run. Run with `python generate\_data.py`.

!\[Python](DBProject\_345470181\_329240709\_328300504/step%201/images/method3\_python.png)

### Row counts after loading

!\[Row counts](DBProject\_345470181\_329240709\_328300504/step%201/images/row\_counts.png)

\---

## 8\. Backup and restore

Backup files are in `backup/`, named with the date of the backup.

### Method 1 – Command line (`pg\_dump`)

```powershell
docker exec <container> sh -c 'pg\_dump -U "$POSTGRES\_USER" -d "${POSTGRES\_DB:-$POSTGRES\_USER}" --no-owner --no-privileges -f /tmp/backup\_2026-11-16.sql'
docker cp "<container>:/tmp/backup\_2026-11-16.sql" .\\backup\\backup\_2026-11-16.sql
```

Result: `backup\_2026-11-16.sql` (plain SQL, all 10 tables).

!\[pg\_dump backup](DBProject\_345470181\_329240709\_328300504/step%201/images/backup\_cli.png)

### Method 2 – pgAdmin (UI)

Database → right-click → **Backup…** → format *Custom*, without owner and privileges.
Result: `backup\_2026-11-16\_pgadmin`.

!\[pgAdmin backup](DBProject\_345470181\_329240709\_328300504/step%201/images/backup\_pgadmin.png)

### Restore on another computer

On a different computer, the backup was restored into a new, empty PostgreSQL container:

```powershell
docker run --name restore\_test -e POSTGRES\_PASSWORD=test -d postgres:16
docker exec restore\_test createdb -U postgres hr\_restore
docker cp .\\backup\_2026-11-16.sql restore\_test:/tmp/backup.sql
docker exec restore\_test psql -U postgres -d hr\_restore -f /tmp/backup.sql
```

The row counts after the restore match the original database (e.g. CONTRACT = 20,000).

!\[Restore](DBProject\_345470181\_329240709\_328300504/step%201/images/restore.png)

\---

## 9\. Running the project

The database runs in Docker. On the first start, PostgreSQL automatically runs the scripts in `init-db/` in name order:

* `01-schema.sql` – same as `createTables.sql`
* `02-seed-data.sql` – same as `insertTables.sql`

```powershell
docker compose up -d        # start (loads the data on the first run)
docker compose down -v      # stop and delete the data, so init-db runs again next time
```

Database credentials are kept in `.env`, which is not committed to Git.

\---

## 10\. Repository structure

```
Hospital-HR/
├── README.md
├── docker-compose.yml
├── init-db/
│   ├── 01-schema.sql
│   └── 02-seed-data.sql
└── DBProject\_345470181\_329240709\_328300504/
    └── step 1/
        ├── ERD.erdplus
        ├── DSD.erdplus
        ├── images/
        ├── createTables.sql
        ├── dropTables.sql
        ├── insertTables.sql
        ├── selectAll.sql
        ├── ManualInserts/
        │   └── insert\_manual.sql
        ├── mockarooFiles/
        │   ├── mockaroo\_department.sql
        │   ├── mockaroo\_employee.sql
        │   └── MOCKAROO\_SETUP.md
        ├── Programing/
        │   ├── generate\_data.py
        │   └── insert\_programing.sql
        └── backup/
            ├── backup\_2026-11-16.sql
            └── backup\_2026-11-16\_pgadmin
```

\---

## 11\. Notes and known limitations

* The stage folder is named `step 1` instead of `שלב א`, because the instructor asked for no Hebrew in paths.
* The disjoint ISA (an employee is in only one subclass) is not enforced by SQL constraints; it is guaranteed by the data generation.
* The order of the shift start and end times is not checked, because night shifts end after midnight (e.g. 22:00–06:00).

