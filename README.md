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

**Stage reports:**

* [Stage A – Design, build, data population and backup](#hospital-hr--database-project-stage-a) (sections 1–11 below)
* [Stage B – Queries and constraints](#stage-b--queries-and-constraints)
* [Stage C – Integration (method B: foreign tables) and views](#stage-c--integration-method-b-foreign-tables-and-views)
* [Stage D – Programming (PL/pgSQL)](#stage-d--programming-plpgsql)
* [Stage E – Graphical user interface](#stage-e--graphical-user-interface)

**Stage A sections:**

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


---

# Stage B – Queries and constraints

## Table of contents (Stage B)
1. [SELECT queries written in two forms](#b1-select-queries-written-in-two-forms)
2. [Additional SELECT queries](#b2-additional-select-queries)
3. [DELETE queries](#b3-delete-queries)
4. [UPDATE queries](#b4-update-queries)
5. [Rollback and commit](#b5-rollback-and-commit)
6. [Constraints](#b6-constraints)
7. [Indexes](#b7-indexes)
8. [Backup 2](#b8-backup-2)

Files in the `step 2` folder: `Queries.sql`, `RollbackCommit.sql`, `Constraints.sql`, `Index.sql`, `backup/backup2_2026-11-23.sql`.

> **הערה על זמני ריצה:** הזמן "Query complete" ש-pgAdmin מציג כולל גם תקורה של pgAdmin עצמו (כ-70 מילישניות בכל הרצה), ולכן הוא לא מדויק לשאילתות קצרות מאוד. זמן הביצוע האמיתי בתוך בסיס הנתונים נמדד בעזרת `EXPLAIN ANALYZE` (השורה Execution Time), כפי שעשינו בחלק האינדקסים.

## B1. SELECT queries written in two forms

### Q1

**תיאור:** עובדים שיש להם לפחות הסמכה אחת שתוקפה יפוג ב-90 הימים הקרובים, עם המייל, המחלקה והתפקיד שלהם. מיועד למסך ההסמכות: מחלקת משאבי האנוש יכולה לפנות לעובדים אלה ולתאם חידוש של ההסמכה בזמן.

#### Form A – IN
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

#### Form B – EXISTS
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

#### Comparison
| | Form A | Form B |
|---|---|---|
| Rows | 35 | 35 |
| Time (pgAdmin) | 0.084 s | 0.077 s |

**הסבר – מה ההבדל ומה יעיל יותר:**

- **צורה A (IN):** תת-השאילתא אינה תלויה בשאילתא החיצונית, ולכן היא מחושבת פעם אחת ומחזירה את רשימת העובדים עם הסמכה שעומדת לפוג. כל עובד נבדק מול הרשימה.
- **צורה B (EXISTS):** תת-השאילתא מתואמת (correlated) – היא משתמשת ב-`e.employee_id` של השאילתא החיצונית, ולכן היא נבדקת לכל עובד בנפרד, אבל עוצרת ברגע שנמצאה שורה מתאימה אחת.
- **בפועל:** PostgreSQL ממיר את שתי הצורות לאותה תוכנית ביצוע (Hash Semi Join), ולכן זמני הריצה כמעט זהים. ההפרש של כמה מילישניות הוא רעש מדידה.
- **מה עדיף:** כשתוצאת תת-השאילתא קטנה (כאן 35 שורות), IN פשוטה ויעילה. כשהטבלה הפנימית גדולה ויש אינדקס על עמודת הקישור, EXISTS עדיפה בדרך כלל, כי היא עוצרת בהתאמה הראשונה.

### Q2

**תיאור:** עובדים שלא עבדו אף משמרת לילה ב-3 החודשים האחרונים, עם המחלקה, התפקיד ותאריך הגיוס. מיועד למסך לוח המשמרות: אפשר לשבץ את העובדים האלה למשמרות לילה כדי לחלק את העומס בצורה הוגנת.

#### Form A – NOT IN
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

#### Form B – NOT EXISTS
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

#### Comparison
| | Form A | Form B |
|---|---|---|
| Rows | 638 | 638 |
| Time (pgAdmin) | 0.106 s | 0.094 s |

**הסבר – מה ההבדל ומה יעיל יותר:**

- **צורה A (NOT IN):** PostgreSQL מחשב את תת-השאילתא פעם אחת ושומר את התוצאה בטבלת גיבוב (hashed SubPlan). כל עובד נבדק מול הטבלה הזאת.
- **צורה B (NOT EXISTS):** PostgreSQL מבצע Anti Join – הוא מחפש לכל עובד אם קיימת לו משמרת לילה, ומחזיר רק את העובדים שאין להם.
- **בפועל:** הזמנים קרובים מאוד, כי שתי התוכניות סורקות את הנתונים פעם אחת.
- **מה עדיף:** NOT EXISTS. היא בטוחה גם כשתת-השאילתא מחזירה ערך NULL – במקרה כזה NOT IN מחזירה תוצאה ריקה לגמרי, וזו טעות שקשה לגלות. בנוסף, NOT EXISTS מאפשרת למתכנן לבחור אסטרטגיית join יעילה גם בטבלאות גדולות.

### Q3

**תיאור:** מחלקות שבהן ממוצע השכר הנוכחי (לפי החוזה האחרון של כל עובד) גבוה מממוצע השכר הנוכחי בכל בית החולים, עם המיקום ומספר העובדים. מיועד למסך המחלקות: הנהלת בית החולים יכולה לזהות מחלקות יקרות במיוחד.

#### Form A – subquery in FROM + GROUP BY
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

#### Form B – correlated subquery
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

#### Comparison
| | Form A | Form B |
|---|---|---|
| Rows | 209 | 209 |
| Time (pgAdmin) | 0.088 s | 19.475 s |

**הסבר – מה ההבדל ומה יעיל יותר:**

- **צורה A:** החוזה האחרון של כל עובד מחושב **פעם אחת** בתת-שאילתא שב-FROM, עם `GROUP BY employee_id` – סריקה אחת של 20,000 החוזים. התוצאה (1,000 שורות) מצורפת לחוזים ב-Hash Join.
- **צורה B:** החוזה האחרון נמצא בעזרת תת-שאילתא מתואמת ב-WHERE. היא רצה מחדש **לכל אחת מ-20,000 שורות החוזים**, ובכל הרצה סורקת שוב את כל טבלת החוזים – בערך 20,000 × 20,000 בדיקות. תוכנית הביצוע מראה זאת: `SubPlan` עם `loops=20000`.
- **מה עדיף:** צורה A, בפער עצום. זו הדוגמה הבולטת לכך שתת-שאילתא מתואמת על טבלה גדולה (בלי אינדקס) יקרה מאוד.

### Q4

**תיאור:** עובדים שעבדו לפחות 15 משמרות בשנת 2026: כמה משמרות עבדו, ובכמה חודשים שונים. השאילתא מפרקת את תאריך המשמרת לשנה ולחודש. מיועד למסך לוח המשמרות: זיהוי עובדים עם עומס עבודה גבוה.

#### Form A – JOIN + GROUP BY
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

#### Form B – correlated subqueries in SELECT and WHERE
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

#### Comparison
| | Form A | Form B |
|---|---|---|
| Rows | 974 | 974 |
| Time (pgAdmin) | 0.125 s | 1.504 s |

**הסבר – מה ההבדל ומה יעיל יותר:**

- **צורה A:** טבלת המשמרות (20,000 שורות) נסרקת **פעם אחת**. השורות מצורפות לעובדים, ו-GROUP BY סופר לכל עובד את המשמרות ואת החודשים השונים.
- **צורה B:** יש שלוש תת-שאילתות מתואמות – שתיים ב-SELECT ואחת ב-WHERE. כל אחת מהן רצה **לכל עובד בנפרד** וסורקת את כל טבלת המשמרות, כלומר אלפי סריקות של הטבלה.
- **מה עדיף:** צורה A – בערך פי 12 מהירה יותר. כשצריך כמה ערכים מצטברים מאותה טבלה, עדיף לחשב אותם יחד ב-JOIN ו-GROUP BY ולא בתת-שאילתא נפרדת לכל ערך.

## B2. Additional SELECT queries

### Q5

**תיאור:** גיוסים לפי שנה: כמה עובדים גויסו בכל שנה, ומתוכם כמה במשרה מלאה וכמה במשרה חלקית. השאילתא מפרקת את תאריך הגיוס לשנה. מיועד למסך העובדים – דוח מגמות גיוס.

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

**תיאור:** עומס משמרות לפי חודש בשנת 2026: מספר המשמרות, מספר העובדים השונים שעבדו, ומספר משמרות הלילה בכל חודש. השאילתא מפרקת את תאריך המשמרת לשנה ולחודש. מיועד למסך לוח המשמרות.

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

**תיאור:** עובדים שהחוזה האחרון שלהם הסתיים ולא חודש: המחלקה, התפקיד, תאריך סיום החוזה (מפורק ליום ולחודש), כמה ימים העובד בלי חוזה, והשכר האחרון. מיועד למסך החוזים – רשימת עבודה לחידוש חוזים.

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

**תיאור:** לכל דרגת שכר: מספר העובדים, ממוצע השכר הנוכחי, ושנת הגיוס המוקדמת והמאוחרת. מיועד למסך התפקידים – בדיקה שהשכר בפועל מתאים לדרגה.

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

לכל שאילתא: צילום לפני (השורות שיימחקו), צילום של ההרצה, וצילום אחרי (אותה בדיקה מחזירה 0 שורות).

### D1

**תיאור:** מחיקת הסמכות שתוקפן פג לפני שנת 2020. אלה רשומות ישנות שכבר אינן רלוונטיות לעבודה השוטפת.

```sql
DELETE FROM employee_certification
WHERE expired_on IS NOT NULL
  AND EXTRACT(YEAR FROM expired_on) < 2020;
```

Result: `DELETE 323`

| Before | Run | After |
|---|---|---|
| ![d1_before](DBProject_345470181_329240709_328300504/step%202/images/d1_before.png) | ![d1_run](DBProject_345470181_329240709_328300504/step%202/images/d1_run.png) | ![d1_after](DBProject_345470181_329240709_328300504/step%202/images/d1_after.png) |

### D2

**תיאור:** מחיקת רשומות משמרות שעברה עליהן יותר משנה (ארכוב של לוח המשמרות).

```sql
DELETE FROM employee_shift
WHERE work_date < CURRENT_DATE - 365;
```

Result: `DELETE 423`

| Before | Run | After |
|---|---|---|
| ![d2_before](DBProject_345470181_329240709_328300504/step%202/images/d2_before.png) | ![d2_run](DBProject_345470181_329240709_328300504/step%202/images/d2_run.png) | ![d2_after](DBProject_345470181_329240709_328300504/step%202/images/d2_after.png) |

### D3

**תיאור:** מחיקת משמרות "ערב קצר" של עובדי משרה חלקית מהחודש האחרון, בעקבות שינוי מדיניות: משמרות אלה לא ניתנות יותר לעובדי משרה חלקית.

```sql
DELETE FROM employee_shift
WHERE work_date >= CURRENT_DATE - 30
  AND employee_id IN (SELECT employee_id FROM parttime_employee)
  AND shift_id IN (SELECT shift_id FROM shift WHERE shift_name LIKE 'Short Evening%');
```

Result: `DELETE 74`

| Before | Run | After |
|---|---|---|
| ![d3_before](DBProject_345470181_329240709_328300504/step%202/images/d3_before.png) | ![d3_run](DBProject_345470181_329240709_328300504/step%202/images/d3_run.png) | ![d3_after](DBProject_345470181_329240709_328300504/step%202/images/d3_after.png) |

## B4. UPDATE queries

לכל שאילתא: צילום לפני (השורות והערך שישתנה), צילום של ההרצה, וצילום אחרי (אותן שורות עם הערך החדש).

### U1

**תיאור:** העלאה של 5% בשכר לחוזים הפתוחים (בלי תאריך סיום) של עובדי משרה מלאה שגויסו לפני 2015 – תוספת ותק.

```sql
UPDATE contract
SET salary = ROUND(salary * 1.05, 2)
WHERE end_date IS NULL
  AND employee_id IN (SELECT e.employee_id
                      FROM employee e, fulltime_employee f
                      WHERE e.employee_id = f.employee_id
                        AND EXTRACT(YEAR FROM e.hire_date) < 2015);
```

Result: `UPDATE 120`

| Before | Run | After |
|---|---|---|
| ![u1_before](DBProject_345470181_329240709_328300504/step%202/images/u1_before.png) | ![u1_run](DBProject_345470181_329240709_328300504/step%202/images/u1_run.png) | ![u1_after](DBProject_345470181_329240709_328300504/step%202/images/u1_after.png) |

### U2

**תיאור:** הארכה בשנתיים של הסמכות שהונפקו על ידי מגן דוד אדום ועומדות לפוג בשנה הקרובה (חידוש קבוצתי של ההסמכות).

```sql
UPDATE employee_certification
SET expired_on = expired_on + 730
WHERE expired_on BETWEEN CURRENT_DATE AND CURRENT_DATE + 365
  AND certification_id IN (SELECT certification_id
                           FROM certification
                           WHERE issuing_body = 'Magen David Adom');
```

Result: `UPDATE 12`

| Before | Run | After |
|---|---|---|
| ![u2_before](DBProject_345470181_329240709_328300504/step%202/images/u2_before.png) | ![u2_run](DBProject_345470181_329240709_328300504/step%202/images/u2_run.png) | ![u2_after](DBProject_345470181_329240709_328300504/step%202/images/u2_after.png) |

### U3

**תיאור:** הגדלה של 10% בתקציב של מחלקות שיש בהן יותר מ-3 עובדים.

```sql
UPDATE department
SET budget = ROUND(budget * 1.10, 2)
WHERE department_id IN (SELECT department_id
                        FROM employee
                        GROUP BY department_id
                        HAVING COUNT(*) > 3);
```

Result: `UPDATE 61`

| Before | Run | After |
|---|---|---|
| ![u3_before](DBProject_345470181_329240709_328300504/step%202/images/u3_before.png) | ![u3_run](DBProject_345470181_329240709_328300504/step%202/images/u3_run.png) | ![u3_after](DBProject_345470181_329240709_328300504/step%202/images/u3_after.png) |

## B5. Rollback and commit

File: `RollbackCommit.sql`. הפקודה `BEGIN` פותחת טרנזקציה: השינויים בתוכה אינם קבועים עד שמבצעים `COMMIT`, ואפשר לבטל אותם עם `ROLLBACK`.

### Rollback
עדכון התקציב והמיקום של מחלקה 1, ואז ביטול השינוי. אחרי ה-ROLLBACK המחלקה חוזרת בדיוק למצב שלפני העדכון.

| 1. Before | 2. After UPDATE | 3. After ROLLBACK |
|---|---|---|
| ![rollback_1_before](DBProject_345470181_329240709_328300504/step%202/images/rollback_1_before.png) | ![rollback_2_after_update](DBProject_345470181_329240709_328300504/step%202/images/rollback_2_after_update.png) | ![rollback_3_after_rollback](DBProject_345470181_329240709_328300504/step%202/images/rollback_3_after_rollback.png) |

### Commit
עדכון המיקום של מחלקה 2, ואז שמירת השינוי. אחרי ה-COMMIT המיקום החדש נשאר.

| 1. Before | 2. After UPDATE | 3. After COMMIT |
|---|---|---|
| ![commit_1_before](DBProject_345470181_329240709_328300504/step%202/images/commit_1_before.png) | ![commit_2_after_update](DBProject_345470181_329240709_328300504/step%202/images/commit_2_after_update.png) | ![commit_3_after_commit](DBProject_345470181_329240709_328300504/step%202/images/commit_3_after_commit.png) |

## B6. Constraints

File: `Constraints.sql`. שלושה אילוצים חדשים נוספו בעזרת `ALTER TABLE`. אחרי כל אילוץ ניסינו להכניס שורה שמפרה אותו, וקיבלנו שגיאה.

| Constraint | Change (ALTER TABLE) | Motivation – why it is needed |
|---|---|---|
| `chk_employee_email` | `CHECK (email LIKE '_%@_%._%')` on `EMPLOYEE` | המייל משמש ליצירת קשר עם העובד. האילוץ מונע הכנסה של מייל בלי @ או בלי סיומת, שלא היה אפשר לשלוח אליו הודעות. |
| `chk_employee_hire_date` | `CHECK (hire_date >= DATE '2000-01-01')` on `EMPLOYEE` | מערכת משאבי האנוש פועלת מאז שנת 2000, ולכן תאריך גיוס מוקדם יותר הוא בהכרח טעות הקלדה (למשל שנה לא נכונה). |
| `chk_shift_time_format` | `CHECK (start_time LIKE '__:__' AND end_time LIKE '__:__')` on `SHIFT` | שעות המשמרת נשמרות כטקסט, ולכן בסיס הנתונים לא בודק אותן בעצמו. האילוץ מבטיח פורמט אחיד HH:MM, כדי שמיון והשוואה של שעות יעבדו נכון. |

### Constraint 1 – e-mail format
```sql
ALTER TABLE employee ADD CONSTRAINT chk_employee_email CHECK (email LIKE '_%@_%._%');
INSERT INTO employee (employee_id, full_name, email, hire_date, position_id, department_id)
VALUES (5001, 'Test Employee', 'test.employee.hospital.co.il', '2024-01-01', 1, 1);
-- ERROR: new row for relation "employee" violates check constraint "chk_employee_email"
```
![constraint1](DBProject_345470181_329240709_328300504/step%202/images/constraint1.png)

### Constraint 2 – hire date
```sql
ALTER TABLE employee ADD CONSTRAINT chk_employee_hire_date CHECK (hire_date >= DATE '2000-01-01');
INSERT INTO employee (employee_id, full_name, email, hire_date, position_id, department_id)
VALUES (5002, 'Test Employee', 'test5002@hospital.co.il', '1995-06-01', 1, 1);
-- ERROR: new row for relation "employee" violates check constraint "chk_employee_hire_date"
```
![constraint2](DBProject_345470181_329240709_328300504/step%202/images/constraint2.png)

### Constraint 3 – shift time format
```sql
ALTER TABLE shift ADD CONSTRAINT chk_shift_time_format CHECK (start_time LIKE '__:__' AND end_time LIKE '__:__');
INSERT INTO shift (shift_id, shift_name, start_time, end_time)
VALUES (501, 'Test Shift', '8am', '16:00');
-- ERROR: new row for relation "shift" violates check constraint "chk_shift_time_format"
```
![constraint3](DBProject_345470181_329240709_328300504/step%202/images/constraint3.png)

## B7. Indexes

File: `Index.sql`. לכל אינדקס הרצנו את אותה שאילתא עם `EXPLAIN ANALYZE` לפני יצירת האינדקס ואחריה, והשווינו את סוג הסריקה ואת Execution Time.

| Index | Query | Scan before | Scan after | Execution Time before | Execution Time after |
|---|---|---|---|---|---|
| `idx_contract_employee` ON `contract(employee_id)` | the contracts of one employee | Seq Scan (19,979 rows removed by filter) | Index Scan | 1.175 ms | 0.099 ms |
| `idx_contract_employee` | Q7 (correlated subquery on contracts) | Seq Scan in SubPlan, 1,486 loops | Index Scan in SubPlan | about 1,000 ms (pgAdmin: 1.010 s) | 9.222 ms |
| `idx_employee_shift_employee` ON `employee_shift(employee_id)` | the shift schedule of one employee | Seq Scan (19,980 rows removed) | Index Scan | 1.957 ms | 0.216 ms |
| `idx_emp_cert_expired` ON `employee_certification(expired_on)` | certifications expiring in 30 days | Seq Scan (1,988 rows removed) | Bitmap Index Scan | 0.671 ms | 0.336 ms |

### Index 1 – `contract(employee_id)`
**מוטיבציה:** PostgreSQL יוצר אינדקס אוטומטית רק למפתח ראשי, לא למפתח זר. כמעט כל שאילתא על חוזים מחפשת את החוזים של עובד מסוים – למשל כדי למצוא את החוזה האחרון שלו (Q3, Q7, Q8).

**תוצאה:** בלי אינדקס, PostgreSQL קורא את כל 20,000 החוזים (Seq Scan) כדי למצוא 21 חוזים של עובד אחד. עם האינדקס הוא מגיע ישירות ל-21 השורות (Index Scan) – פי 12 מהר יותר. ההשפעה הגדולה ביותר היא על Q7: תת-השאילתא המתואמת רצה 1,486 פעמים, ובכל פעם סרקה את כל הטבלה. עם האינדקס כל הרצה היא חיפוש קצר בעץ, והזמן ירד מכשנייה ל-9 מילישניות – פי 100 בערך.

| Before | After |
|---|---|
| ![index1_before](DBProject_345470181_329240709_328300504/step%202/images/index1_before.png) | ![index1_after](DBProject_345470181_329240709_328300504/step%202/images/index1_after.png) |
| ![index1b_before](DBProject_345470181_329240709_328300504/step%202/images/index1b_before.png) | ![index1b_after](DBProject_345470181_329240709_328300504/step%202/images/index1b_after.png) |

### Index 2 – `employee_shift(employee_id)`
**מוטיבציה:** המפתח הראשי של הטבלה הוא `(work_date, shift_id, employee_id)` ומתחיל ב-`work_date`. לכן הוא לא עוזר בחיפוש לפי עובד – כמו ספר טלפונים שממוין לפי שם משפחה ולא עוזר לחפש לפי שם פרטי. הצגת לוח המשמרות של עובד היא פעולה נפוצה במסך המשמרות.

**תוצאה:** Seq Scan על 20,000 שורות הוחלף ב-Index Scan שמגיע ישירות ל-20 המשמרות של העובד: 1.957 ms לעומת 0.216 ms, בערך פי 9 מהר יותר.

| Before | After |
|---|---|
| ![index2_before](DBProject_345470181_329240709_328300504/step%202/images/index2_before.png) | ![index2_after](DBProject_345470181_329240709_328300504/step%202/images/index2_after.png) |

### Index 3 – `employee_certification(expired_on)`
**מוטיבציה:** מחלקת משאבי האנוש בודקת באופן קבוע אילו הסמכות עומדות לפוג בקרוב (טווח תאריכים קטן), למשל בשאילתא Q1.

**תוצאה:** PostgreSQL השתמש באינדקס (Bitmap Index Scan) במקום לקרוא את כל הטבלה, והזמן ירד מ-0.671 ms ל-0.336 ms – פי 2 בערך. השיפור קטן יותר מאשר באינדקסים האחרים, כי בטבלה יש רק כ-2,000 שורות, ולכן גם סריקה מלאה שלה מהירה. ככל שהטבלה תגדל, היתרון של האינדקס יגדל.

| Before | After |
|---|---|
| ![index3_before](DBProject_345470181_329240709_328300504/step%202/images/index3_before.png) | ![index3_after](DBProject_345470181_329240709_328300504/step%202/images/index3_after.png)

**מחיר האינדקסים:** כל אינדקס תופס מקום בדיסק ומאט מעט פעולות INSERT, UPDATE ו-DELETE, כי גם האינדקס צריך להתעדכן. לכן בחרנו רק עמודות שמשמשות בחיפושים נפוצים, ולא יצרנו אינדקס מיותר על `work_date` – המפתח הראשי של `employee_shift` כבר מתחיל בעמודה הזאת.

## B8. Backup 2

גיבוי מעודכן אחרי כל השינויים של שלב ב (המחיקות, העדכונים, האילוצים והאינדקסים), בשיטת שורת הפקודה (`pg_dump`). קובץ: `step 2/backup/backup2_2026-11-23.sql`. הבדיקה מראה שהגיבוי כולל את שלושת האילוצים החדשים ואת שלושת האינדקסים.

![backup2](DBProject_345470181_329240709_328300504/step%202/images/backup2.png)


---

# Stage C – Integration (method B: foreign tables) and views

שיטת האינטגרציה: **ב׳ – Foreign Tables**. שני בסיסי הנתונים נשארים נפרדים. מסד ה-HR שלנו קורא את טבלאות המעבדה ישירות מהמסד שלהן בעזרת `postgres_fdw`, והקשר בין שתי המערכות נשמר ב**טבלאות מקשרות** במסד שלנו. אף טבלה קיימת לא נמחקה ולא נוצרה מחדש.

## Table of contents (Stage C)
1. [The system we received](#c1-the-system-we-received)
2. [DSD of the received system](#c2-dsd-of-the-received-system)
3. [Reverse engineering – from the DSD to the ERD](#c3-reverse-engineering--from-the-dsd-to-the-erd)
4. [The two ERDs](#c4-the-two-erds)
5. [Integrated ERD and design decisions](#c5-integrated-erd-and-design-decisions)
6. [Integrate.sql – building the integrated database](#c6-integratesql--building-the-integrated-database)
7. [Integrated DSD](#c7-integrated-dsd)
8. [Checking the data](#c8-checking-the-data)
9. [Stage B queries on the integrated database](#c9-stage-b-queries-on-the-integrated-database)
10. [Views](#c10-views)
11. [Backup 3](#c11-backup-3)
12. [Running Stage C](#c12-running-stage-c)
13. [Files and known limitations](#c13-files-and-known-limitations)

Files in the `step 3` folder: `Integrate.sql`, `Views.sql`, `LabReadOnlyUser.sql`, `Verify.sql`, `backup3.sql`, `docker-compose.stage3.yml`, `diagrams/` (ERDPlus files and PNG), `images/` (outputs), `outputs/` (the full text output of every script), `lab_source/backup2.dump` (the backup we received).

## C1. The system we received

קיבלנו את מערכת **Hospital Lab Management** – מעבדת בית החולים (הריפו `DBProject07875`), כגיבוי `backup2.dump`: גיבוי PostgreSQL 17 בפורמט custom של בסיס הנתונים `hospital`, כולל הנתונים, האילוצים והאינדקסים של שלב ב׳ שלהם.

| Table | Rows | Meaning |
|-|-|-|
| `patient` | 2,000 | מטופלים של המעבדה |
| `lab_technician` | 500 | טכנאי מעבדה (5 התמחויות) |
| `lab_order` | 20,000 | הזמנת בדיקות: מטופל, טכנאי אחראי, עדיפות, סטטוס, המחלקה המזמינה |
| `lab_test` | 500 | קטלוג הבדיקות ומחירן |
| `contains` | 40,000 | אילו בדיקות יש בכל הזמנה, הסטטוס והתוצאה של כל בדיקה |

את מבנה הטבלאות קראנו מתוך הגיבוי עצמו: `pg_restore --schema-only backup2.dump` מחזיר את כל פקודות `CREATE TABLE`, המפתחות הראשיים, המפתחות הזרים, אילוצי ה-`CHECK` (`priority` בין 1 ל-3, `active` הוא 0 או 1, `standard_price >= 0`) והאינדקסים.

## C2. DSD of the received system

![Lab DSD](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_DSD.png)

קובץ ERDPlus: `step 3/diagrams/Lab_DSD.erdplus`.

## C3. Reverse engineering – from the DSD to the ERD

בשלב א׳ הפכנו ERD לסכמה רלציונית. כאן הולכים בכיוון ההפוך: מתחילים מהטבלאות, ובכל צעד שואלים "איזה כלל המרה יצר את הטבלה הזאת?". הכללים הפוכים לכללי ההמרה הרגילים.

### האלגוריתם

**קלט:** רשימת הטבלאות, ולכל טבלה: עמודות, `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL`, `CHECK`. **פלט:** ERD (ישויות, תכונות, קשרים וריבוי).

1. **סיווג כל טבלה לפי המפתח הראשי שלה:**
   1. ה-PK לא מכיל אף מפתח זר ← **ישות חזקה** (Regular entity).
   2. ה-PK הוא כולו מפתח זר לטבלה אחת אחרת ← **תת-ישות (ISA)** של הטבלה שאליה הוא מצביע, או הרחבה 1:1 שלה.
   3. ה-PK מורכב ממפתח זר ועוד עמודה משלו ← **ישות חלשה**. העמודה הנוספת היא המפתח החלקי, והקשר לבעלים הוא קשר מזהה.
   4. ה-PK מורכב **רק** ממפתחות זרים לשתי טבלאות (או יותר) ← זו לא ישות אלא **קשר M:N**. שאר העמודות של הטבלה הן **תכונות של הקשר**.
2. **תכונות:** כל עמודה שאינה מפתח זר היא תכונה של הישות (או של הקשר, בטבלת קשר). עמודת ה-PK היא תכונת מפתח (קו תחתון). עמודה שמותרת בה `NULL` היא תכונה אופציונלית. `UNIQUE` הוא מפתח מועמד. `CHECK` מתאר את התחום של התכונה ונרשם בתיעוד.
3. **קשרים 1:N:** כל מפתח זר שאינו חלק מה-PK הוא קשר 1:N. הטבלה שמכילה את המפתח הזר היא צד ה-N, והטבלה שאליה הוא מצביע היא צד ה-1.
   - מפתח זר `NOT NULL` ← כל שורה חייבת שותף אחד בדיוק: `(1,1)` בצד ה-1.
   - מפתח זר שמותר בו `NULL` ← `(0,1)`.
   - מפתח זר שהוא גם `UNIQUE` ← קשר **1:1**.
   - הריבוי המינימלי בצד ה-N (0 או 1) לא נקבע מהסכמה. בודקים אותו לפי הנתונים ולפי משמעות המערכת.
4. **שמות לקשרים:** כל קשר מקבל פועל שמתאר את משמעותו (`places`, `handles`, `contains`).
5. **חיפוש קשרים "נסתרים":** עמודות שנראות כמו מפתח של משהו אחר אבל אין עליהן מפתח זר. ב-ERD של המערכת שקיבלנו הן נשארות תכונות רגילות, אבל הן המועמדות הראשונות לקשרים באינטגרציה.
6. **בדיקה מול הנתונים:** שאילתות `NOT EXISTS` שבודקות אם יש שורות בלי שותף (למשל מטופל בלי הזמנות). התוצאה מאשרת או מתקנת את הריבוי המינימלי שבחרנו.

### הפעלת האלגוריתם על מערכת המעבדה

| Table | PK | Rule | Result in the ERD |
|-|-|-|-|
| `patient` | `patient_id` | 1.1 – no FK in the PK | entity `patient`; `phone`, `insurance_provider` are optional |
| `lab_technician` | `technician_id` | 1.1 | entity `lab_technician`; `employee_id`, `specialty` are optional |
| `lab_test` | `test_id` | 1.1 | entity `lab_test`; `standard_price` is optional |
| `lab_order` | `order_id` | 1.1 | entity `lab_order`, plus two FKs outside the PK (step 3) |
| `contains` | `(order_id, test_id)` | 1.4 – the PK is two FKs only | **M:N relationship** `contains` between `lab_order` and `lab_test`, with the attributes `test_status`, `result_summary` |

- `lab_order.patient_id` – מפתח זר `NOT NULL` ← קשר `places`: מטופל `(1,1)` – הזמנות `(0,N)`.
- `lab_order.technician_id` – מפתח זר `NOT NULL` ← קשר `handles`: טכנאי `(1,1)` – הזמנות `(0,N)`.
- `contains` ← הזמנה מכילה `(1,N)` בדיקות. בחרנו מינימום 1 כי הזמנה ריקה חסרת משמעות. בדיקה יכולה להופיע ב-`(0,N)` הזמנות, כי בדיקה חדשה בקטלוג עדיין לא הוזמנה.
- **בדיקה מול הנתונים (שלב 6):** אין מטופל בלי הזמנה, אין טכנאי בלי הזמנה, אין הזמנה בלי בדיקות, ואין בדיקה שאף פעם לא הוזמנה (כל הבדיקות החזירו 0). זה תואם את הריבוי שבחרנו.
- **קשרים נסתרים (שלב 5):** `lab_technician.employee_id` הוא מספר עובד בלי מפתח זר – הפניה למערכת כוח אדם, כלומר אלינו. `lab_order.requested_department` הוא שם מחלקה כטקסט חופשי – הפניה למחלקה של בית החולים. שתי העמודות האלה הן הבסיס לאינטגרציה.

![Lab ERD](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_ERD.png)

קובץ ERDPlus: `step 3/diagrams/Lab_ERD.erdplus`.

## C4. The two ERDs

| ERD שלנו – HR (שלב א׳) | ERD של המערכת שקיבלנו – Lab |
|-|-|
| ![HR ERD](DBProject_345470181_329240709_328300504/step%201/ERD.png) | ![Lab ERD](DBProject_345470181_329240709_328300504/step%203/diagrams/Lab_ERD.png) |

## C5. Integrated ERD and design decisions

![Integrated ERD](DBProject_345470181_329240709_328300504/step%203/diagrams/Integrated_ERD.png)

קובץ ERDPlus: `step 3/diagrams/Integrated_ERD.erdplus`. ה-ERD המשולב נבנה על הקובץ שלנו משלב א׳ (אותן ישויות ואותו מבנה). נוספו ישויות המעבדה, שני קשרים חדשים (באדום) והתכונה `department_type`. כדי שהקווים החדשים לא יחצו תכונות, הוזזו מעט ארבע תכונות של `employee` ו-`department`, בלי שינוי במודל.

### Design decisions

| Decision | Reason |
|-|-|
| **שיטה ב׳: שני מסדים נפרדים + `postgres_fdw`**. מסד ה-HR הוא הצד המקומי, ומסד המעבדה הוא הצד המרוחק. | המעבדה נשארת הבעלים של הנתונים שלה. אין העתקה ואין שתי גרסאות של אותו נתון. כל שאילתא שלנו רואה את המצב העדכני במעבדה. |
| **קריאה בלבד:** השרת הזר מוגדר `updatable 'false'`, והחיבור נעשה עם המשתמש `lab_reader` שיש לו רק `SELECT`. | HR צריך לקרוא את נתוני המעבדה, לא לשנות אותם. שתי שכבות הגנה – בצד שלנו ובצד שלהם. |
| טבלאות המעבדה מיובאות לסכמה נפרדת בשם **`lab`** (`lab.lab_order` וכו׳). | אין התנגשות בשמות, ותמיד ברור מאיזו מערכת מגיעה כל טבלה. |
| **קשר חדש `works_as`: `employee` `(1,1)` – `lab_technician` `(0,1)`.** | כל טכנאי מעבדה הוא עובד של בית החולים. עובד יכול להיות טכנאי אחד לכל היותר, ורוב העובדים אינם טכנאים. העמודה `employee_id` שכבר קיימת אצלם היא בדיוק ההפניה הזאת. |
| `works_as` ממומש בטבלה מקשרת **`employee_lab_technician`**: `employee_id` הוא PK ו-FK לעובד, ו-`technician_id` הוא `UNIQUE`. תכונת הקשר: `linked_on`. | PostgreSQL לא מאפשר `FOREIGN KEY` לטבלה במסד אחר. לכן הצד שלנו נאכף ב-FK רגיל, והצד המרוחק נאכף ב**טריגר**. הטריגר בודק שהטכנאי קיים במעבדה, שהמעבדה רשמה לו את אותו מספר עובד, ושהשם זהה בשתי המערכות. |
| **קליטת 500 הטכנאים כעובדי HR** עם `employee_id` שהמעבדה כבר שמרה (5001–5500). | המספרים האלה לא היו קיימים אצלנו. החלופה – לשייך את הטכנאים לעובדים הקיימים 1–1000 – נדחתה: השמות לא מתאימים (למשל "Uri Levi" מול "Reinhold Jayne"), והשיוך היה שרירותי. כך מספר העובד זהה בשתי המערכות. |
| **קשר חדש `requests`: `department` `(0,1)` – `lab_order` `(0,N)`.** | כל הזמנה מגיעה ממחלקה של בית החולים. ההשתתפות של ההזמנה אופציונלית, כי ב-1,787 הזמנות המחלקה ריקה (`NULL`). |
| `requests` ממומש בטבלה מקשרת **`lab_department_map`**: שם המחלקה כפי שהמעבדה רושמת אותו ← `department_id` שלנו. | בקשר 1:N רגיל המפתח הזר היה עובר לצד ה-N (`lab_order`), אבל זו טבלה במסד אחר שאנחנו לא משנים. במקום זה הטבלה מתרגמת את הטקסט החופשי למחלקה אמיתית, וכמה שמות יכולים להצביע על אותה מחלקה. |
| **7 מחלקות חדשות:** `Laboratory`, ומחלקה קלינית לכל שם שמופיע בהזמנות (Cardiology, Emergency, Internal Medicine, Orthopedics, Pediatrics, Surgery). | ב-HR היו רק 500 מחלקות מנהלתיות ("Department N"). רשימת המחלקות הקליניות נשלפה מנתוני המעבדה ולא הוקלדה ידנית. |
| **תכונה חדשה `department.department_type`** (`Administrative` / `Clinical` / `Laboratory`), נוספה ב-`ALTER TABLE`, ברירת מחדל `Administrative`. | ה-ERD המשולב מבחין בין מחלקות מנהלתיות, מחלקות קליניות ששולחות הזמנות, והמעבדה עצמה. 500 המחלקות הקיימות קיבלו את ערך ברירת המחדל. |
| **5 תפקידים חדשים** `Lab Technician - <specialty>`, דרגת שכר 6. | תפקיד לכל התמחות במעבדה. דרגה 6 היא דרגה של תפקיד מקצועי (Analyst) בטבלת התפקידים שלנו. |
| ערכים ש-HR מחייב אבל המעבדה לא יודעת: `hire_date` = תאריך ההזמנה הראשונה של הטכנאי; `email` בתבנית שלנו `first.last<id>@hospital.co.il`; למחלקות החדשות `location = 'Main Hospital Building'`, `budget = 0`. | התאריך המוקדם ביותר שבו המעבדה מראה שהעובד עבד. התקציב 0 פירושו "עדיין לא הוקצה". ערכים אלה ברורים ומתועדים, ו-HR יעדכן אותם. |
| **לא נוצרו לטכנאים שורות ב-`fulltime_employee` / `parttime_employee`, וגם לא חוזים.** | המעבדה לא יודעת אם טכנאי עובד במשרה מלאה או חלקית, ומה השכר שלו. לא המצאנו נתונים כאלה. ה-ISA אצלנו לא נאכף ב-SQL (ראו שלב א׳), ולכן אין שגיאה. |
| `patient`, `lab_test` ו-`contains` נשארים של המעבדה בלבד. `contract`, `certification`, `shift` נשארים של HR בלבד. | אין להם מקבילה בצד השני. מטופלים אינם חלק ממערכת כוח האדם. |
| העמודה `lab_technician.employee_id` נשארת במעבדה. | אנחנו לא משנים טבלאות של מערכת אחרת. הטריגר מוודא שהיא תמיד תואמת את הטבלה המקשרת. |

## C6. Integrate.sql – building the integrated database

הקובץ רץ **פעם אחת** על מסד ה-HR, בתוך טרנזקציה אחת (`BEGIN ... COMMIT`), כך שבמקרה של שגיאה שום דבר לא נשמר. לפני כן מריצים במסד המעבדה את `LabReadOnlyUser.sql`, שיוצר את המשתמש `lab_reader` עם הרשאת `SELECT` בלבד.

| Part | Commands | What it does |
|-|-|-|
| 1 | `CREATE EXTENSION postgres_fdw`<br>`CREATE SERVER lab_server ... OPTIONS (host 'lab_db', dbname 'hospital', updatable 'false')`<br>`CREATE USER MAPPING ... (user 'lab_reader', password ...)` | החיבור למסד המעבדה: איפה הוא נמצא, ובאיזה משתמש מתחברים. הסיסמה לא נשמרת ב-Git (בקובץ יש `REPLACE_WITH_LAB_READER_PASSWORD`). |
| 2 | `CREATE SCHEMA lab`<br>`IMPORT FOREIGN SCHEMA public LIMIT TO (...) FROM SERVER lab_server INTO lab` | יוצר 5 Foreign Tables. נוצרות רק **הגדרות** הטבלאות; השורות נשארות במסד המעבדה ונקראות בכל שאילתא. |
| 3 | `ALTER TABLE department ADD COLUMN department_type ...`<br>`ALTER TABLE department ADD CONSTRAINT chk_department_type CHECK (...)` | שינוי טבלה קיימת לפי ה-ERD המשולב, בלי ליצור אותה מחדש. |
| 4 | `CREATE TABLE employee_lab_technician`<br>`CREATE TABLE lab_department_map`<br>`CREATE FUNCTION check_employee_lab_technician()` + `CREATE TRIGGER` | שתי הטבלאות המקשרות, והטריגר שמחליף את המפתח הזר שלא ניתן ליצור בין שני מסדים. |
| 5 | `INSERT ... SELECT ... FROM lab.lab_order / lab.lab_technician` | הנתונים: 7 מחלקות, 6 שורות מיפוי, 5 תפקידים, 500 עובדים ו-500 קישורים. **כל הערכים נשלפים ממסד המעבדה דרך ה-Foreign Tables** – לא הוקלדו ידנית. כל קישור נבדק בטריגר בזמן ההכנסה. |

הרצה:

![Integrate.sql run](DBProject_345470181_329240709_328300504/step%203/images/01_Integrate_Run.png)

## C7. Integrated DSD

![Integrated DSD](DBProject_345470181_329240709_328300504/step%203/diagrams/Integrated_DSD.png)

קובץ ERDPlus: `step 3/diagrams/Integrated_DSD.erdplus`. בכחול – טבלאות ה-HR הקיימות. באדום – שתי הטבלאות המקשרות ועמודה שנוספה ב-`ALTER TABLE`. בירוק – ה-Foreign Tables של המעבדה. החצים המקווקוים הם הפניות בין שני המסדים, שנבדקות בטריגר וב-`Verify.sql` ולא ב-`FOREIGN KEY`. ב-ERDPlus אין קו מקווקו, ולכן שם ההפניה `technician_id` מופיעה כמפתח זר רגיל.

## C8. Checking the data

`Verify.sql` בודק שבכל טבלה יש נתונים, שאין קישורים שבורים בין שני המסדים, ושהטריגר וההגנה על קריאה בלבד עובדים.

**בכל 17 הטבלאות יש נתונים** – 10 טבלאות HR, 2 טבלאות מקשרות ו-5 טבלאות מעבדה:

![Row counts](DBProject_345470181_329240709_328300504/step%203/images/02_Verify_RowCounts.png)

**המחלקות החדשות, ו-0 קישורים שבורים** (כל טכנאי מקושר לעובד, כל שם מחלקה בהזמנות ממופה, והשמות זהים בשתי המערכות):

![Broken links](DBProject_345470181_329240709_328300504/step%203/images/03_Verify_DepartmentTypes_BrokenLinks.png)

**הטריגר דוחה קישור שגוי, ואי אפשר לשנות את נתוני המעבדה** (כל הבדיקות בתוך טרנזקציה שמסתיימת ב-`ROLLBACK`):

![Trigger and read-only](DBProject_345470181_329240709_328300504/step%203/images/04_Verify_Trigger_ReadOnly.png)

## C9. Stage B queries on the integrated database

הרצנו את כל שאילתות ה-`SELECT` של שלב ב׳ (`step 2/Queries.sql`, Q1–Q8, כולל שתי הצורות של Q1–Q4) על המסד המשולב. להשוואה הרצנו אותן גם על עותק נקי של מסד ה-HR, ששוחזר מגיבוי שלב ב׳ לפני האינטגרציה. **כל השאילתות רצות בלי שגיאות**. הפלט המלא: `step 3/outputs/03_StageB_Queries_on_integrated_DB.txt`.

![Stage B regression](DBProject_345470181_329240709_328300504/step%203/images/11_StageB_Regression.png)

השינויים בתוצאות צפויים ונובעים מ-500 העובדים החדשים:
- **Q2** (עובדים שלא עבדו משמרת לילה ב-3 החודשים האחרונים): 709 ← 1,209. לטכנאים אין משמרות במערכת ה-HR, ולכן כולם מופיעים. שתי הצורות של Q2 עדיין מחזירות תוצאה זהה.
- **Q5** (גיוסים לפי שנה): מספר השורות לא השתנה (21). בשנת 2025 `total_hired` עלה מ-44 ל-544, ועמודות המשרה המלאה והחלקית לא השתנו, כי לטכנאים אין סוג משרה.
- **Q3, Q7, Q8** לא השתנו, כי הן מבוססות על חוזים, ולטכנאים עדיין אין חוזים. גם **Q1, Q4, Q6** (הסמכות ומשמרות) לא השתנו.

שאילתות ה-DELETE וה-UPDATE של שלב ב׳ לא הורצו שוב, כי הן משנות נתונים. הן נוגעות רק בטבלאות HR שהמבנה שלהן לא השתנה (מלבד העמודה החדשה ב-`department`, שלא מופיעה בהן).

## C10. Views

שני המבטים מחברים טבלאות HR, טבלה מקשרת וטבלאות מעבדה, כך שכל שורה משלבת נתונים משני המסדים. קוד: `step 3/Views.sql`.

### View 1 – `v_hr_lab_staff` (the HR point of view)

**תיאור:** שורה לכל טכנאי מעבדה **כעובד HR**: הרשומה שלו אצלנו (מחלקה, תפקיד, דרגת שכר, תאריך קליטה, אימייל) ביחד עם עומס העבודה שהמעבדה רושמת לו (מספר הזמנות, הזמנות שהושלמו, הזמנות פתוחות, הזמנות דחופות, מספר הבדיקות ותאריך ההזמנה האחרונה). מחלקת משאבי האנוש משתמשת בו להחלטות כוח אדם במעבדה. החיבור: `employee` ⨝ `department` ⨝ `position` ⨝ `employee_lab_technician` ⨝ `lab.lab_technician`, ועוד סיכום של `lab.lab_order` ו-`lab.contains` לכל טכנאי.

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
**תיאור:** לכל תפקיד במעבדה: כמה עובדים יש בו, ממוצע ההזמנות לעובד, וכמה הזמנות עדיין פתוחות (סך הכול, ממוצע לעובד, והמקסימום אצל עובד אחד). HR רואה איזו התמחות הכי עמוסה ובה כדאי לגייס קודם.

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

**תוצאה:** העומס מתחלק כמעט שווה בין ההתמחויות (26.5–26.8 הזמנות פתוחות לעובד). ב-Clinical Chemistry יש הכי הרבה עובדים (110) והכי הרבה הזמנות פתוחות (2,937). Microbiology הכי עמוסה לעובד (26.8).

#### V1-Q2 – The most loaded technicians of every position
**תיאור:** בכל תפקיד – העובדים עם הכי הרבה הזמנות פתוחות (שני המקומות הראשונים, כולל שוויון), לצד הממוצע של התפקיד שלהם. אלה המועמדים הראשונים לעזרה או לאישור שעות נוספות. האימייל ותאריך הקליטה מגיעים מ-HR, כך שהמנהל יכול לפנות אליהם ישירות. השאילתא משתמשת ב-`RANK()` וב-`AVG()` כפונקציות חלון (window functions).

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

**תוצאה:** 24 עובדים. הכי עמוסים הם Sample Technician E (Clinical Chemistry) ו-Lior Cohen (Microbiology), עם 31 הזמנות פתוחות כל אחד, לעומת ממוצע של 26.7–26.8. ב-Immunology וב-Microbiology יש הרבה עובדים במקום השני (29 הזמנות), ולכן מופיעות שם יותר שורות.

### View 2 – `v_lab_order_overview` (the Lab point of view)

**תיאור:** שורה לכל הזמנת מעבדה: מה שהמעבדה יודעת (מטופל, עדיפות, סטטוס, מספר הבדיקות ומחירן), ביחד עם מה שרק HR יודע – המחלקה המזמינה כמחלקת HR (מספר וסוג), והטכנאי האחראי כעובד HR (מספר עובד, תפקיד, אימייל). המעבדה משתמשת בו כדי לחייב מחלקות וכדי ליצור קשר עם הצוות. החיבור: `lab.lab_order` ⨝ `lab.patient` ⨝ `lab.lab_technician`, ועוד סיכום של `lab.contains` ⨝ `lab.lab_test`, ⟕ `employee_lab_technician` ⨝ `employee` ⨝ `position`, ⟕ `lab_department_map` ⨝ `department`.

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

`LEFT JOIN` לצד ה-HR: הזמנה בלי מחלקה, או טכנאי שעדיין לא קושר, לא נעלמים מהמבט.

`SELECT * FROM v_lab_order_overview ORDER BY order_id LIMIT 10;`

![View 2](DBProject_345470181_329240709_328300504/step%203/images/06_View2_SelectAll.png)

#### V2-Q1 – Charging the departments
**תיאור:** לכל מחלקה מזמינה (כמחלקת HR): מספר ההזמנות, כמה הושלמו, אחוז ההזמנות הדחופות, והמחיר הכולל של הבדיקות – לחיוב פנימי של המחלקות. הזמנות בלי מחלקה מוצגות בנפרד, כי אי אפשר לחייב עליהן אף מחלקה.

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

**תוצאה:** ארבע מחלקות גדולות (Surgery, Pediatrics, Internal Medicine, Emergency) עם כ-4,470 הזמנות ומחיר בדיקות כולל של כ-881,000 כל אחת. ל-1,787 הזמנות (מחיר כולל 351,439) אין מחלקה, ולכן אי אפשר לחייב עליהן – ממצא שכדאי להעביר למעבדה.

#### V2-Q2 – Follow-up list of old open orders
**תיאור:** הזמנות שעדיין לא הושלמו יותר מ-90 יום אחרי שהוזמנו, מקובצות לפי הטכנאי האחראי, עם התפקיד והאימייל שלו ב-HR, כדי שמנהל המעבדה יוכל לפנות אליו. 10 הטכנאים עם הכי הרבה הזמנות כאלה.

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

**תוצאה:** לכל אחד מ-10 הטכנאים יש 29–31 הזמנות פתוחות ישנות, חלקן מינואר 2025. הערך הפתוח הגבוה ביותר הוא אצל Uri Cohen (9,540) ו-Sample Technician H (9,133).

## C11. Backup 3

`step 3/backup3.sql` – גיבוי `pg_dump` (SQL) של מסד ה-HR אחרי האינטגרציה והמבטים. הגיבוי כולל את כל טבלאות ה-HR, את שתי הטבלאות המקשרות, את הטריגר, את שני המבטים ואת **הגדרות** ה-Foreign Tables (בלי השורות של המעבדה – הן נשארות במסד שלהם, וזו שיטה ב׳).

- לפני הגיבוי הוחלפה סיסמת `lab_reader` ב-`USER MAPPING` בטקסט `REPLACE_WITH_LAB_READER_PASSWORD`, ומיד אחריו הוחזרה. כך הסיסמה האמיתית לא נכנסת ל-Git.
- `CREATE USER MAPPING FOR CURRENT_USER` – אפשר לשחזר עם כל משתמש PostgreSQL.
- **נבדק:** הגיבוי שוחזר למסד ריק בלי שגיאות. אחרי עדכון הסיסמה: 1,500 עובדים, 500 קישורים, 500 שורות ב-View 1 ו-20,000 שורות ב-View 2.
- כדי לשחזר את כל המערכת המשולבת צריך גם את מסד המעבדה: `step 3/lab_source/backup2.dump` (הגיבוי שקיבלנו, ללא שינוי – HR לא כותב למסד המעבדה).

## C12. Running Stage C

כל הפקודות רצות מתוך התיקייה `step 3` (PowerShell או Bash). שני שרתי PostgreSQL נפרדים על אותה רשת Docker:

```bash
docker compose -f docker-compose.stage3.yml up -d
```

הסיסמאות נלקחות ממשתני הסביבה `HR_DB_PASSWORD` ו-`LAB_DB_PASSWORD` (או מקובץ `.env` מקומי שלא נכנס ל-Git). השרתים: `stage3_hr_db` (פורט 5432, מסד `hospital_hr`) ו-`stage3_lab_db` (פורט 5433, מסד `hospital`). אם הפורט 5432 כבר תפוס (למשל ע"י השרת של שלב א׳–ב׳), מגדירים `HR_DB_PORT` לפורט אחר.

**1. שחזור מסד המעבדה שקיבלנו:**

```bash
docker cp lab_source/backup2.dump stage3_lab_db:/tmp/backup2.dump
docker exec stage3_lab_db pg_restore --no-owner --no-privileges -U lab_admin -d hospital /tmp/backup2.dump
```

**2. משתמש קריאה בלבד במעבדה:** מעתיקים את `LabReadOnlyUser.sql` לקובץ `LabReadOnlyUser.local.sql`, מחליפים בו את `REPLACE_WITH_LAB_READER_PASSWORD` בסיסמה חדשה, ומריצים:

```bash
docker cp LabReadOnlyUser.local.sql stage3_lab_db:/tmp/
docker exec stage3_lab_db psql -U lab_admin -d hospital -f /tmp/LabReadOnlyUser.local.sql
```

**3א. מסד HR – מאפס (כמו שעשינו):** משחזרים את גיבוי שלב ב׳ ומריצים את האינטגרציה. ב-`Integrate.local.sql` שמים את אותה סיסמה:

```bash
docker cp "../step 2/backup/backup2_2026-11-23.sql" stage3_hr_db:/tmp/backup2.sql
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/backup2.sql
docker cp Integrate.local.sql stage3_hr_db:/tmp/
docker exec stage3_hr_db psql -v ON_ERROR_STOP=1 -U hr_admin -d hospital_hr -f /tmp/Integrate.local.sql
```

**3ב. או – מסד HR מ-`backup3.sql`:**

```bash
docker cp backup3.sql stage3_hr_db:/tmp/
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/backup3.sql
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -c "ALTER USER MAPPING FOR CURRENT_USER SERVER lab_server OPTIONS (SET password 'YOUR_LAB_READER_PASSWORD')"
```

**4. בדיקות ומבטים:**

```bash
docker cp Verify.sql stage3_hr_db:/tmp/
docker cp Views.sql stage3_hr_db:/tmp/
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/Verify.sql
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/Views.sql
```

ב-pgAdmin: מתחברים ל-`localhost:5432`, מסד `hospital_hr`, ופותחים את הקבצים ב-Query Tool. השם `lab_db` בפקודה `CREATE SERVER` הוא שם השרת **בתוך** רשת Docker; אם מסד המעבדה רץ במקום אחר, משנים את `host`/`port` בקובץ.

## C13. Files and known limitations

| File | Purpose |
|-|-|
| `Integrate.sql` | FDW, Foreign Tables, `ALTER TABLE`, הטבלאות המקשרות, הטריגר והנתונים |
| `Views.sql` | שני המבטים, `SELECT *` של 10 שורות מכל מבט, ושתי שאילתות על כל מבט |
| `LabReadOnlyUser.sql` | המשתמש `lab_reader` (קריאה בלבד) – רץ על מסד המעבדה |
| `Verify.sql` | ספירת שורות, בדיקת קישורים שבורים, בדיקת הטריגר וההגנה על קריאה בלבד |
| `backup3.sql` | גיבוי מעודכן של מסד ה-HR (בלי סיסמה) |
| `docker-compose.stage3.yml` | שני שרתי PostgreSQL נפרדים ברשת אחת |
| `diagrams/` | `Lab_DSD`, `Lab_ERD`, `Integrated_ERD`, `Integrated_DSD` – קובצי `.erdplus` ותמונות PNG |
| `images/` | צילומי הפלטים שמופיעים בדוח |
| `outputs/` | הפלט המלא (טקסט) של כל הרצה |
| `lab_source/backup2.dump` | הגיבוי של המעבדה שקיבלנו |

**מגבלות ידועות:**
- Foreign Table היא גשר לשאילתות ולא העתק. המבטים ושאילתות האינטגרציה עובדים רק כשמסד המעבדה זמין.
- אין `FOREIGN KEY` אמיתי בין שני המסדים. הטריגר בודק כל קישור חדש, אבל אם המעבדה תמחק טכנאי בעתיד, הקישור אצלנו יישאר. לכן `Verify.sql` בודק קישורים שבורים, וצריך להריץ אותו מדי פעם.
- לטכנאים שנקלטו אין עדיין סוג משרה (מלאה/חלקית) ואין חוזה. `budget` של המחלקות החדשות הוא 0. אלה נתונים ש-HR צריך להשלים – המעבדה לא יודעת אותם, ולא המצאנו אותם.
- הנתונים של המעבדה כמעט כולם משנת 2025 (19,990 מתוך 20,000 הזמנות), ולכן השאילתות על המבטים מסכמות את כל התקופה ולא שנה מסוימת.
- תמונות ה-ERD וה-DSD נוצרו מקובצי ה-`.erdplus` שבתיקייה, ואפשר לפתוח את הקבצים ב-ERDPlus (Import) ולערוך אותם.


---

# Stage D – Programming (PL/pgSQL)

בשלב הזה כתבנו תוכניות PL/pgSQL שנשמרות בבסיס הנתונים ועובדות על **המסד המשולב משלב ג׳**: טבלאות ה-HR, הטבלאות המקשרות, וטבלאות המעבדה שנקראות דרך ה-Foreign Tables (`lab.*`).

התוכניות פותרות שתי משימות של מחלקת כוח האדם:

1. **קליטת טכנאי המעבדה** – בשלב ג׳ 500 הטכנאים נקלטו כעובדים, אבל בלי סוג משרה ובלי חוזה (מגבלה ידועה של שלב ג׳). בשלב ד׳ ה-HR משלים להם את הנתונים לפי העומס שלהם במערכת המעבדה.
2. **העלאת שכר שנתית** – חישוב אחוז ההעלאה של כל עובד לפי נתונים משתי המערכות, ועדכון החוזים והתקציבים, כולל ביקורת (Audit) על כל שינוי שכר.

## Table of contents (Stage D)
1. [Changes to the database – AlterTable.sql](#d1-changes-to-the-database--altertablesql)
2. [The programs and the programming elements](#d2-the-programs-and-the-programming-elements)
3. [Function 1 – fn_calc_raise_pct](#d3-function-1--fn_calc_raise_pct)
4. [Function 2 – fn_lab_staffing_report (REF CURSOR)](#d4-function-2--fn_lab_staffing_report-ref-cursor)
5. [Procedure 1 – pr_onboard_lab_technicians](#d5-procedure-1--pr_onboard_lab_technicians)
6. [Procedure 2 – pr_apply_annual_raises](#d6-procedure-2--pr_apply_annual_raises)
7. [Trigger 1 – trg_contract_salary_guard (UPDATE)](#d7-trigger-1--trg_contract_salary_guard-update)
8. [Trigger 2 – trg_employee_shift_check (INSERT / UPDATE)](#d8-trigger-2--trg_employee_shift_check-insert--update)
9. [Helper function – fn_shift_minutes](#d9-helper-function--fn_shift_minutes)
10. [Main program 1 – Main1_LabOnboarding.sql](#d10-main-program-1--main1_labonboardingsql)
11. [Main program 2 – Main2_AnnualRaises.sql](#d11-main-program-2--main2_annualraisessql)
12. [Backup 4](#d12-backup-4)
13. [Running Stage D](#d13-running-stage-d)
14. [Files and notes](#d14-files-and-notes)

Files in the `step 4` folder: `AlterTable.sql`, `Function_CalcRaisePct.sql`, `Function_LabStaffingReport.sql`, `Procedure_OnboardLabTechnicians.sql`, `Procedure_ApplyAnnualRaises.sql`, `Trigger_ContractSalaryGuard.sql`, `Trigger_EmployeeShiftCheck.sql`, `Helper_ShiftMinutes.sql`, `Main1_LabOnboarding.sql`, `Main2_AnnualRaises.sql`, `Tests.sql`, `backup4.sql`, `images/` (צילומי ההרצות), `outputs/` (הפלט המלא של כל הרצה).

> **הוכחת ההרצה:** כל הקבצים הורצו ב-`psql` על המסד המשולב (שני שרתי PostgreSQL 18 מ-`docker-compose.stage3.yml`). הפלט המלא נשמר ב-`step 4/outputs`, והצילומים ב-`step 4/images` מציגים את הפלט הזה. ב-`Tests.sql` כל בדיקה רצה בטרנזקציה נפרדת שמסתיימת ב-`ROLLBACK`, ולכן הבדיקות לא משנות את המסד. בצילומי הבדיקות מופיעה כל פקודה ומיד אחריה התוצאה שלה (פלט, הודעת `NOTICE` או `ERROR`).

## D1. Changes to the database – AlterTable.sql

כל השינויים של שלב ד׳ נמצאים בקובץ אחד, `AlterTable.sql`. אף טבלה קיימת לא נמחקה ולא נוצרה מחדש.

| שינוי | פקודה | למה |
|-|-|-|
| מספור אוטומטי ל-`contract.contract_id` | `CREATE SEQUENCE contract_id_seq` + `ALTER TABLE contract ALTER COLUMN contract_id SET DEFAULT nextval(...)` | הפרוצדורות יוצרות חוזים חדשים. בלי Sequence כל תוכנית הייתה צריכה `MAX(contract_id) + 1`, וזה לא בטוח כששתי הפעלות רצות במקביל. |
| עמודה `contract.last_raise_on` + אילוץ `chk_contract_last_raise` | `ALTER TABLE contract ADD COLUMN last_raise_on DATE` | תאריך ההעלאה האחרונה בחוזה. כך עובד מקבל לכל היותר העלאה שנתית אחת ב-12 חודשים. האילוץ מוודא שהתאריך לא לפני תחילת החוזה. |
| עמודה `employee_lab_technician.onboarded_on` | `ALTER TABLE employee_lab_technician ADD COLUMN onboarded_on DATE` | התאריך שבו ה-HR השלים לטכנאי סוג משרה וחוזה. `NULL` = עדיין לא נקלט. כך הפרוצדורה יודעת את מי עוד צריך לקלוט. |
| טבלה חדשה `salary_audit` | `CREATE TABLE salary_audit (...)` | יומן של כל שינוי שכר: חוזה, עובד, שכר ישן וחדש, אחוז השינוי, מתי ומי. הטריגר `trg_contract_salary_guard` כותב אליה. |

**הקוד** (`step 4/AlterTable.sql`):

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

![AlterTable](DBProject_345470181_329240709_328300504/step%204/images/00_AlterTable.png)

יצירת כל התוכניות (פונקציות, פרוצדורות וטריגרים) רצה בלי שגיאות:

![Create programs](DBProject_345470181_329240709_328300504/step%204/images/01_CreatePrograms.png)

## D2. The programs and the programming elements

| תוכנית | סוג | קובץ | מה היא עושה |
|-|-|-|-|
| `fn_calc_raise_pct` | פונקציה | `Function_CalcRaisePct.sql` | מחשבת את אחוז ההעלאה של עובד |
| `fn_lab_staffing_report` | פונקציה (מחזירה `REFCURSOR`) | `Function_LabStaffingReport.sql` | דוח איוש המעבדה |
| `pr_onboard_lab_technicians` | פרוצדורה | `Procedure_OnboardLabTechnicians.sql` | קליטת טכנאי המעבדה: סוג משרה וחוזה |
| `pr_apply_annual_raises` | פרוצדורה | `Procedure_ApplyAnnualRaises.sql` | ביצוע ההעלאות השנתיות |
| `trg_contract_salary_guard` | טריגר `BEFORE UPDATE` | `Trigger_ContractSalaryGuard.sql` | בודק שינויי שכר ותאריך סיום של חוזה, וכותב Audit |
| `trg_employee_shift_check` | טריגר `BEFORE INSERT OR UPDATE` | `Trigger_EmployeeShiftCheck.sql` | בודק שיבוץ למשמרת |
| `fn_shift_minutes` | פונקציית עזר | `Helper_ShiftMinutes.sql` | אורך משמרת בדקות |
| תוכנית ראשית 1 | בלוק `DO` | `Main1_LabOnboarding.sql` | `pr_onboard_lab_technicians` + `fn_lab_staffing_report` |
| תוכנית ראשית 2 | בלוק `DO` | `Main2_AnnualRaises.sql` | `fn_calc_raise_pct` + `pr_apply_annual_raises` |

**אלמנטים של תכנות בכל תוכנית:**

| אלמנט | fn_calc_raise_pct | fn_lab_staffing_report | pr_onboard | pr_apply_raises | trg_salary_guard | trg_shift_check | Main 1 | Main 2 |
|-|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| Cursor מפורש (`OPEN`/`FETCH`/`CLOSE`) | ✔ (עם פרמטר) | | ✔ | ✔ (עם פרמטר) | | | ✔ (על ה-Ref Cursor) | |
| Cursor מרומז (`SELECT INTO`, `FOR ... IN query`, `FOUND`, `GET DIAGNOSTICS`) | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | | |
| החזרת `REFCURSOR` | | ✔ | | | | | ✔ (קורא אותו) | |
| DML (`INSERT` / `UPDATE`) | | | ✔ (3 INSERT, 2 UPDATE) | ✔ (2 UPDATE) | ✔ (INSERT ל-Audit) | | | |
| הסתעפויות (`IF`/`ELSIF`/`CASE`) | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| לולאות (`LOOP`, `FOR`, `FOREACH`, `CONTINUE`) | ✔ | ✔ | ✔ | ✔ | | ✔ | ✔ | ✔ |
| Exceptions (`RAISE`, `EXCEPTION WHEN`, `SQLERRM`) | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| רשומות (`RECORD`, `%ROWTYPE`, `%TYPE`) | ✔ | ✔ | ✔ | ✔ | | ✔ | ✔ | |
| קריאה ל-Foreign Tables של המעבדה | ✔ | ✔ | ✔ | (דרך הפונקציה) | | | | |

**הקשר בין התוכניות:** תוכנית ראשית 1 קולטת את הטכנאים (יוצרת להם חוזים). תוכנית ראשית 2 נותנת העלאות לכל בית החולים, כולל הטכנאים. כל `UPDATE` של שכר בפרוצדורה עובר דרך הטריגר `trg_contract_salary_guard`, שבודק את השינוי ורושם אותו ב-`salary_audit`. אחרי הקליטה לטכנאים יש חוזה פעיל, ולכן הטריגר `trg_employee_shift_check` מאפשר לשבץ אותם למשמרות.

## D3. Function 1 – fn_calc_raise_pct

**תיאור:** הפונקציה מקבלת מספר עובד ותאריך, ומחזירה את אחוז ההעלאה השנתית שמגיע לעובד. החישוב משלב נתונים משתי המערכות:

- **ותק** (מתאריך הגיוס): פחות משנתיים 1.5%, פחות מ-5 שנים 2.5%, פחות מ-10 שנים 3.5%, ומעל 4.5%.
- **הסמכות** (Cursor מפורש עם פרמטר): הסמכה שלא פגה לעולם +0.75%, הסמכה בתוקף +0.5%, הסמכה שפגה −0.25% (צריך לחדש אותה).
- **משמרות לילה** בשנה האחרונה (לולאת `FOR` על שאילתא): +0.1% לכל משמרת, עד +1%.
- **משרה חלקית:** התוצאה כפול 0.8.
- **טכנאי מעבדה:** +1% אם הטכנאי טיפל לפחות בממוצע הבדיקות של כל הטכנאים. הנתון נקרא ישירות ממסד המעבדה דרך ה-Foreign Tables (`lab.lab_order`, `lab.contains`).
- **0%** אם החוזה כבר קיבל העלאה ב-12 החודשים האחרונים. התוצאה מוגבלת לטווח 0%–8%.

**חריגות:** עובד שלא קיים, או עובד בלי חוזה פתוח, זורקים שגיאה עם `SQLSTATE P0002` (`no_data_found`). הפרוצדורה ותוכנית ראשית 2 תופסות אותה.

**הקוד** (`step 4/Function_CalcRaisePct.sql`):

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

**הוכחה:**
- תוכנית ראשית 2 קוראת לפונקציה לשמונה עובדים: עובדים במשרה מלאה עם ותק שונה (4, 14, 33), עובד במשרה חלקית (1) ושני טכנאים (5001 במשרה חלקית, 5002 במשרה מלאה). עובד 2 (בלי חוזה פתוח) ועובד 999999 (לא קיים) מראים את טיפול החריגות – ראו [D11](#d11-main-program-2--main2_annualraisessql).
- השגיאות כשהן נזרקות ישירות לקורא – בדיקה T6:

![T6](DBProject_345470181_329240709_328300504/step%204/images/09_Test_T6.png)

## D4. Function 2 – fn_lab_staffing_report (REF CURSOR)

**תיאור:** דוח איוש המעבדה עבור ה-HR. לכל טכנאי מוצגים נתוני ה-HR (סוג משרה, שעות שבועיות, השכר הנוכחי) ונתוני המעבדה (הזמנות, הזמנות פתוחות, בדיקות, ו**מדד עומס** = הבדיקות של הטכנאי חלקי הממוצע בהתמחות שלו). הפונקציה לא מחזירה את השורות עצמן: היא פותחת Cursor ומחזירה אותו (`REFCURSOR`), והקורא קורא ממנו ב-`FETCH`.

פרמטרים: התמחות (או `NULL` לכל ההתמחויות), סדר המיון (`workload` / `salary` / `name`), ושם ה-Cursor. סדר המיון נבחר ב-`CASE`, ולכן ה-Cursor נפתח ב-`OPEN ... FOR EXECUTE` (SQL דינמי). לפני פתיחת ה-Cursor הפונקציה מדפיסה בלולאה סיכום של מספר הטכנאים לפי סוג משרה.

**חריגות:** סדר מיון לא מוכר (`22023`), והתמחות שלא קיימת במערכת המעבדה (`P0002`).

**הקוד** (`step 4/Function_LabStaffingReport.sql`):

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

**הוכחה:**
- תוכנית ראשית 1 קוראת את ה-Cursor בלולאת `FETCH` ומדפיסה את 10 הטכנאים העמוסים ביותר בהמטולוגיה – ראו [D10](#d10-main-program-1--main1_labonboardingsql).
- שימוש ישיר ב-`REFCURSOR` מתוך SQL – בדיקה T7: הפונקציה פותחת Cursor בשם `top_paid`, ו-`FETCH 5` קורא ממנו את 5 הטכנאים עם השכר הגבוה ביותר:

![T7](DBProject_345470181_329240709_328300504/step%204/images/10_Test_T7.png)

- השגיאות (מיון `age`, התמחות `Astrology`) – בצילום של T6 למעלה.

## D5. Procedure 1 – pr_onboard_lab_technicians

**תיאור:** הפרוצדורה משלימה את פרטי ההעסקה של טכנאי המעבדה שעדיין לא נקלטו (`onboarded_on IS NULL`). Cursor מפורש עובר על הטכנאים ומביא לכל אחד את העומס שלו ממערכת המעבדה. **יחס העומס** = הבדיקות של הטכנאי חלקי ממוצע ההתמחות.

- **יחס ≥ 1 → משרה מלאה:** שורה ב-`fulltime_employee`. ימי חופשה: 18 + שנות ותק, עד 28. קרן הפנסיה: הנפוצה ביותר בבית החולים. השכר: ממוצע השכר הנוכחי של עובדי משרה מלאה באותה דרגת שכר.
- **יחס < 1 → משרה חלקית:** שורה ב-`parttime_employee`. שעות שבועיות לפי היחס (≥0.97: 32, ≥0.93: 24, אחרת 16). שכר שעתי: ממוצע עובדי המשרה החלקית באותה דרגה. השכר החודשי: תעריף × שעות × 4.33.
- **חוזה ראשון** מתאריך הגיוס, פתוח (`INSERT ... RETURNING`, המספר מה-Sequence). הטכנאי מסומן כנקלט (`UPDATE`).
- טכנאי שלא פעיל במעבדה מדולג.
- בסוף, תקציב מחלקת המעבדה (שהיה 0 מאז שלב ג׳) גדל בעלות השנתית של החוזים החדשים + 10% רזרבה.

כל טכנאי מטופל בבלוק משנה עם `EXCEPTION`. שגיאה (למשל טכנאי שכבר יש לו סוג משרה → `unique_violation`) מבטלת רק את הטכנאי הזה ומדווחת, והשאר ממשיכים. הפרמטרים מסוג `INOUT` מחזירים כמה נקלטו למשרה מלאה, כמה למשרה חלקית, כמה דולגו וכמה נכשלו.

**הקוד** (`step 4/Procedure_OnboardLabTechnicians.sql`):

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

**הוכחה:**
- ההרצה בתוכנית ראשית 1: לפני ההרצה 500 טכנאים לא נקלטו, אין להם חוזים ותקציב המעבדה 0. אחרי ההרצה: 251 במשרה מלאה, 249 במשרה חלקית, 500 חוזים ותקציב 80,663,060.94 – ראו [D10](#d10-main-program-1--main1_labonboardingsql).
- הרצה חוזרת וחריגה – בדיקה T9. בהרצה חוזרת אין מה לקלוט. אחר כך עובד 5001 מסומן ידנית כ"לא נקלט", אבל כבר יש לו שורת משרה חלקית. ה-`unique_violation` נתפס, רק הוא נכשל (`p_failed = 1`), והסימון שלו לא השתנה:

![T9](DBProject_345470181_329240709_328300504/step%204/images/12_Test_T9.png)

## D6. Procedure 2 – pr_apply_annual_raises

**תיאור:** הפרוצדורה נותנת העלאה שנתית לכל העובדים עם חוזה פתוח, במחלקה אחת או בכל בית החולים (`NULL`). Cursor מפורש עם פרמטר (המחלקה) עובר על העובדים. לכל עובד:

1. אחוז ההעלאה מחושב ב-`fn_calc_raise_pct`. אם הוא 0% → העובד מדולג (`CONTINUE`).
2. העלות השנתית של ההעלאה (`(שכר חדש − שכר ישן) × 12`) נבדקת מול תקציב המחלקה. אם אין מספיק תקציב → העובד מדולג.
3. `UPDATE` של השכר בחוזה (הטריגר בודק ורושם Audit), ו-`UPDATE` של תקציב המחלקה. `GET DIAGNOSTICS ROW_COUNT` מוודא שהמחלקה עודכנה.

כל עובד מטופל בבלוק משנה עם `EXCEPTION` (`no_data_found` מהפונקציה, `check_violation` מהטריגר, `OTHERS`). שגיאה מבטלת רק את העובד הזה. בסוף מודפס סיכום עם סיבות הדילוג. הפרמטרים מסוג `INOUT` מחזירים כמה קיבלו העלאה, כמה דולגו ומה העלות השנתית הכוללת.

**הקוד** (`step 4/Procedure_ApplyAnnualRaises.sql`):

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

**הוכחה:**
- ההרצה בתוכנית ראשית 2: 1,014 עובדים קיבלו העלאה, עלות שנתית 5,354,104.20. השכר וה-`last_raise_on` עודכנו, וב-`salary_audit` נוספו 1,014 שורות – ראו [D11](#d11-main-program-2--main2_annualraisessql).
- הסתעפויות וחריגות – בדיקה T8: מחלקה שלא קיימת → שגיאה. הרצה חוזרת → כל 3 העובדים במחלקה 347 כבר קיבלו העלאה השנה ("no raise due: 3"). אחרי שתקציב המחלקה ירד ל-10 → כל ההעלאות נדחות בגלל תקציב ("not enough budget: 3"):

![T8](DBProject_345470181_329240709_328300504/step%204/images/11_Test_T8.png)

## D7. Trigger 1 – trg_contract_salary_guard (UPDATE)

**תיאור:** טריגר `BEFORE UPDATE OF salary, end_date ON contract`, לכל שורה. הוא שומר על כללי החוזה:

- **שינוי שכר:** אסור בחוזה שכבר הסתיים. אסור להוריד שכר. העלאה של יותר מ-20% דורשת אישור ידני ולכן נדחית. שינוי תקין מעדכן את `last_raise_on` (אם ה-`UPDATE` לא עדכן אותו) ונרשם ב-`salary_audit` עם אחוז השינוי.
- **שינוי תאריך סיום:** אסור לשנות תאריך סיום של חוזה שכבר הסתיים. אסור לסיים חוזה לפני המשמרת האחרונה של העובד בחוזה הזה.

שגיאה נזרקת עם `SQLSTATE 23514` (`check_violation`), והפרוצדורה `pr_apply_annual_raises` תופסת אותה.

**הקוד** (`step 4/Trigger_ContractSalaryGuard.sql`):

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

**הוכחה:**
- בתוכנית ראשית 2 כל 1,014 ההעלאות עברו דרך הטריגר, וכל אחת נרשמה ב-`salary_audit` (בצילום של D11 – 6 השורות של עובדי הדוגמה).
- T1 – העלאה תקינה של 5%: השכר מתעדכן ושורה חדשה נוספת ל-`salary_audit`:

![T1](DBProject_345470181_329240709_328300504/step%204/images/04_Test_T1.png)

- T2 – ארבעה שינויים שהטריגר דוחה: העלאה של 30%, הורדת שכר, שכר חדש לחוזה שהסתיים, ותאריך סיום חדש לחוזה שהסתיים:

![T2](DBProject_345470181_329240709_328300504/step%204/images/05_Test_T2.png)

- T3 – אי אפשר לסיים חוזה לפני המשמרת האחרונה. סיום אחרי המשמרת עובר:

![T3](DBProject_345470181_329240709_328300504/step%204/images/06_Test_T3.png)

## D8. Trigger 2 – trg_employee_shift_check (INSERT / UPDATE)

**תיאור:** טריגר `BEFORE INSERT OR UPDATE ON employee_shift`, לכל שורה. הוא בודק שיבוץ של עובד למשמרת:

1. לא לפני תאריך הגיוס.
2. לעובד יש חוזה פעיל בתאריך המשמרת.
3. אין חפיפה בין שתי משמרות של אותו עובד באותו יום. לולאה עוברת על המשמרות של העובד באותו שבוע, ו-`fn_shift_minutes` מחשבת את אורך כל משמרת, כולל משמרות שעוברות את חצות.
4. **עובד במשרה חלקית** לא עובר את `max_weekly_hours` שלו בשבוע (שני–ראשון).

ב-`UPDATE` הגרסה הישנה של השורה לא נספרת (`TG_OP`, `OLD`).

**הקוד** (`step 4/Trigger_EmployeeShiftCheck.sql`):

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

**הוכחה:**
- T4 – שיבוץ תקין של טכנאי 5002 (שנקלט בתוכנית ראשית 1), ושלושה שיבוצים שנדחים: חפיפה, לפני הגיוס, ובלי חוזה פעיל. אותם כללים נבדקים גם ב-`UPDATE`:

![T4](DBProject_345470181_329240709_328300504/step%204/images/07_Test_T4.png)

- T5 – טכנאי 5001 במשרה חלקית (32 שעות): ארבע משמרות של 8 שעות באותו שבוע עוברות, החמישית (40 שעות) נדחית, ומשמרת בשבוע הבא עוברת:

![T5](DBProject_345470181_329240709_328300504/step%204/images/08_Test_T5.png)

## D9. Helper function – fn_shift_minutes

**תיאור:** פונקציית עזר שמחזירה את אורך המשמרת בדקות. שעות המשמרת נשמרות כטקסט `HH:MM` (שלב א׳). משמרת שהסיום שלה לפני ההתחלה עוברת את חצות (למשל 22:30–06:30 = 480 דקות). טקסט לא תקין זורק שגיאה. הטריגר `trg_employee_shift_check` משתמש בה.

**הקוד** (`step 4/Helper_ShiftMinutes.sql`):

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

**הוכחה:** בצילום "Creating the programs" ב-[D1](#d1-changes-to-the-database--altertablesql): משמרת בוקר 08:00–16:00 ומשמרת לילה 22:30–06:30 – שתיהן 480 דקות.

## D10. Main program 1 – Main1_LabOnboarding.sql

**תיאור:** בלוק `DO` שקורא לפרוצדורה `pr_onboard_lab_technicians` (עם משתני `INOUT`) ומדפיס את התוצאה. אחר כך הוא קורא לפונקציה `fn_lab_staffing_report('Hematology', 'workload')`, מקבל ממנה `REFCURSOR`, קורא אותו בלולאת `FETCH` ומדפיס את 10 הטכנאים העמוסים ביותר. כל שגיאה מודפסת ונזרקת מחדש (`RAISE`), כך שכל התוכנית מתבטלת. לפני התוכנית ואחריה הקובץ מציג את מצב המסד.

**הקוד** (`step 4/Main1_LabOnboarding.sql`):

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

**הוכחה:** לפני ההרצה – 500 טכנאים לא נקלטו, 0 חוזים, תקציב מעבדה 0. אחרי ההרצה – 0 לא נקלטו, 251 במשרה מלאה, 249 במשרה חלקית, 500 חוזים, ותקציב 80,663,060.94. בהמשך מופיעות שורות לדוגמה מהטבלאות שהתעדכנו:

![Main 1](DBProject_345470181_329240709_328300504/step%204/images/02_Main1_LabOnboarding.png)

## D11. Main program 2 – Main2_AnnualRaises.sql

**תיאור:** בלוק `DO` שקורא לפונקציה `fn_calc_raise_pct` בלולאת `FOREACH` על 8 עובדים לדוגמה (תצוגה מקדימה). כל קריאה נמצאת בבלוק עם `EXCEPTION`, ולכן עובד בלי חוזה ועובד שלא קיים מדווחים בלי לעצור את התוכנית. אחר כך הבלוק קורא לפרוצדורה `pr_apply_annual_raises` לכל בית החולים ומדפיס סיכום. לפני התוכנית ואחריה הקובץ מציג את מצב המסד ואת שורות ה-Audit שהטריגר כתב.

**הקוד** (`step 4/Main2_AnnualRaises.sql`):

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

**הוכחה:** לפני ההרצה – 0 שורות Audit, השכר המקורי ו-`last_raise_on` ריק. אחרי ההרצה – 1,014 שורות Audit, 1,014 חוזים עם `last_raise_on`, סך המשכורות החודשי עלה מ-14,094,543.13 ל-14,540,718.48, וסך התקציבים ירד בעלות השנתית (5,354,104.20). אחוזי ההעלאה בטבלת ה-Audit זהים לתצוגה המקדימה של הפונקציה:

![Main 2](DBProject_345470181_329240709_328300504/step%204/images/03_Main2_AnnualRaises.png)

## D12. Backup 4

`step 4/backup4.sql` – גיבוי `pg_dump` (SQL) של מסד ה-HR אחרי כל שלב ד׳: השינויים מ-`AlterTable.sql`, כל התוכניות והטריגרים, והנתונים אחרי שתי התוכניות הראשיות. כמו בשלב ג׳, סיסמת `lab_reader` ב-`USER MAPPING` הוחלפה בטקסט `REPLACE_WITH_LAB_READER_PASSWORD`.

**נבדק:** הגיבוי שוחזר למסד ריק בלי שגיאות. אחרי עדכון הסיסמה במסד המשוחזר: 1,014 שורות ב-`salary_audit`, 20,500 חוזים, 751 עובדים במשרה מלאה ו-749 במשרה חלקית, כל 7 התוכניות ו-3 הטריגרים קיימים, ו-`fn_calc_raise_pct` רצה (ומחזירה 0% – העובד כבר קיבל העלאה השנה).

## D13. Running Stage D

קודם מקימים את המסד המשולב כמו בשלב ג׳ ([C12](#c12-running-stage-c)): שני השרתים, שחזור מסד המעבדה, המשתמש `lab_reader`, ומסד ה-HR מ-`backup3.sql`. אחר כך, מתוך התיקייה `step 4`:

```bash
for f in AlterTable Helper_ShiftMinutes Function_CalcRaisePct Function_LabStaffingReport \
         Procedure_OnboardLabTechnicians Procedure_ApplyAnnualRaises \
         Trigger_ContractSalaryGuard Trigger_EmployeeShiftCheck \
         Main1_LabOnboarding Main2_AnnualRaises Tests; do
  docker exec -i stage3_hr_db psql -U hr_admin -d hospital_hr < "$f.sql"
done
```

**או** משחזרים את המצב הסופי ישירות מ-`backup4.sql`, במקום `backup3.sql`, ומעדכנים את הסיסמה:

```bash
docker cp backup4.sql stage3_hr_db:/tmp/
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -f /tmp/backup4.sql
docker exec stage3_hr_db psql -U hr_admin -d hospital_hr -c "ALTER USER MAPPING FOR CURRENT_USER SERVER lab_server OPTIONS (SET password 'YOUR_LAB_READER_PASSWORD')"
```

ב-pgAdmin, כדי לקרוא את ה-`REFCURSOR` צריך טרנזקציה פתוחה:

```sql
BEGIN;
SELECT fn_lab_staffing_report('Hematology', 'workload');
FETCH 10 FROM lab_staff_cur;
COMMIT;
```

## D14. Files and notes

| File | Purpose |
|-|-|
| `AlterTable.sql` | כל השינויים במסד בשלב ד׳ (Sequence, 2 עמודות, אילוץ, טבלת `salary_audit`) |
| `Function_CalcRaisePct.sql` | פונקציה 1 – אחוז ההעלאה |
| `Function_LabStaffingReport.sql` | פונקציה 2 – דוח איוש המעבדה (`REFCURSOR`) |
| `Procedure_OnboardLabTechnicians.sql` | פרוצדורה 1 – קליטת טכנאי המעבדה |
| `Procedure_ApplyAnnualRaises.sql` | פרוצדורה 2 – ההעלאות השנתיות |
| `Trigger_ContractSalaryGuard.sql` | טריגר 1 (`UPDATE`) – כללי שכר וסיום חוזה + Audit |
| `Trigger_EmployeeShiftCheck.sql` | טריגר 2 (`INSERT`/`UPDATE`) – כללי שיבוץ למשמרות |
| `Helper_ShiftMinutes.sql` | פונקציית עזר – אורך משמרת |
| `Main1_LabOnboarding.sql` | תוכנית ראשית 1 |
| `Main2_AnnualRaises.sql` | תוכנית ראשית 2 |
| `Tests.sql` | בדיקות T1–T9: הטריגרים, החריגות וההסתעפויות (כל אחת ב-`ROLLBACK`) |
| `backup4.sql` | גיבוי מעודכן של מסד ה-HR (בלי סיסמה) |
| `images/` | צילומי ההרצות שמופיעים בדוח |
| `outputs/` | הפלט המלא (טקסט) של כל הרצה |

**הערות:**
- **שעון השרת:** השרת רץ ב-UTC. לכן `changed_at` ב-`salary_audit` מוקדם בשעתיים משעון ישראל.
- **מספור:** כל בדיקה ב-`Tests.sql` מסתיימת ב-`ROLLBACK`, אבל מספרי Sequence/Identity שנלקחו בתוכה לא חוזרים (כך PostgreSQL עובד). לכן ב-T1 שורת ה-Audit החדשה מקבלת מספר גבוה מ-1,014.
- **השפעה על שאילתות שלב ב׳:** אחרי הקליטה לטכנאים יש סוג משרה וחוזה, ולכן התוצאות של שאילתות שמבוססות על השכר הנוכחי (Q3, Q8) ועל סוג המשרה (Q5) משתנות. ב-Q7 הם לא מופיעים, כי החוזים שלהם פתוחים.
- **כלל העומס:** נתוני המעבדה אחידים מאוד (38–44 הזמנות לכל טכנאי), ולכן אף טכנאי לא הגיע לדרגה של 16 שעות שבועיות. הענף קיים בקוד ומתועד.


---

# Stage E – Graphical user interface

בשלב הזה בנינו אפליקציה גרפית לעבודה מול **המסד המשולב** של שלבים ג׳–ד׳: טבלאות ה-HR, הטבלאות המקשרות, טבלת ה-Audit של שלב ד׳, וטבלאות המעבדה שנקראות דרך ה-Foreign Tables. מהאפליקציה אפשר להוסיף, לשלוף, לעדכן ולמחוק נתונים בכל הטבלאות, להריץ את השאילתות של שלב ב׳ ואת הפונקציות והפרוצדורות של שלב ד׳, ולראות מה הטריגרים עשו.

## Table of contents (Stage E)
1. [Tools and way of work](#e1-tools-and-way-of-work)
2. [Running the application](#e2-running-the-application)
3. [Login and home screen](#e3-login-and-home-screen)
4. [Table screens – names instead of numbers](#e4-table-screens--names-instead-of-numbers)
5. [Insert](#e5-insert)
6. [Update – fill in the key, the system loads the rest](#e6-update--fill-in-the-key-the-system-loads-the-rest)
7. [Delete](#e7-delete)
8. [Triggers and constraints in the screens](#e8-triggers-and-constraints-in-the-screens)
9. [Integration tables and the lab system](#e9-integration-tables-and-the-lab-system)
10. [Employee profile](#e10-employee-profile)
11. [Queries screen (Stage B, Stage C)](#e11-queries-screen-stage-b-stage-c)
12. [Procedures and functions screen (Stage D)](#e12-procedures-and-functions-screen-stage-d)
13. [Tests](#e13-tests)
14. [Files](#e14-files)

## E1. Tools and way of work

| כלי | שימוש |
|-|-|
| **Python 3** | שפת הקוד של האפליקציה |
| **Flask** | שרת ווב קטן שרץ מקומית על המחשב (`127.0.0.1:5000`) ומציג את המסכים בדפדפן |
| **psycopg 3** | הספרייה שמתחברת ל-PostgreSQL ומריצה את פקודות ה-SQL |
| **Jinja2** (חלק מ-Flask) | תבניות ה-HTML של המסכים |
| **HTML + CSS + מעט JavaScript** | העיצוב, ותיבות חיפוש בתוך רשימות נפתחות ארוכות (1,500 עובדים, 507 מחלקות) |
| **Playwright + Edge** | צילום המסכים בדוח: סקריפט שמפעיל את האפליקציה בדפדפן אמיתי, כמו משתמש |

**למה אפליקציית ווב ולא Tkinter:** הדרישה מאפשרת כל שפה וכל כלי. דפדפן נותן טבלאות, טפסים ועיצוב נוחים יותר מ-Tkinter, והאפליקציה עדיין רצה מקומית על המחשב בלבד, בלי שרת חיצוני ובלי התקנה מיוחדת מעבר ל-Python. בשלב א׳ לא יצרנו מסכים, ולכן כל המסכים נבנו בשלב הזה.

**איך האפליקציה בנויה:**

| קובץ | תפקיד |
|-|-|
| `app.py` | כל המסכים (Routes): כניסה, בית, רשימה, הוספה, עדכון, מחיקה, פרופיל עובד, שאילתות, תוכניות |
| `schema.py` | **תיאור של כל טבלה**: השדות של הטופס, המפתח, ושאילתת התצוגה עם `JOIN` שמחליפה מפתחות זרים בשמות |
| `reports.py` | השאילתות של שלב ב׳ ושל שלב ג׳, והתוכניות של שלב ד׳ |
| `db.py` | החיבור למסד, איסוף הודעות `RAISE NOTICE`, והפיכת שגיאות של המסד להודעות ברורות |
| `templates/`, `static/` | תבניות ה-HTML, העיצוב (CSS) וה-JavaScript |

מסכי ה-CRUD **כלליים**: מסך אחד של רשימה, אחד של טופס ואחד של מחיקה, שעובדים לכל טבלה לפי התיאור שלה ב-`schema.py`. לכן כל 13 הטבלאות של ה-HR מתנהגות אותו דבר, וכדי להוסיף טבלה מספיק לתאר אותה.

**עקרונות:**
- **כל פקודה היא SQL עם פרמטרים** (`%s`), ושמות הטבלאות והעמודות נבנים עם `psycopg.sql.Identifier`. ערך שהמשתמש מקליד אף פעם לא נכנס לטקסט של השאילתא.
- **כל פעולה היא טרנזקציה אחת:** אם המסד דוחה אותה (אילוץ, מפתח זר או טריגר) – `ROLLBACK`, והמשתמש רואה הודעה ברורה ואת הטופס עם הערכים שהקליד.
- **הכניסה היא משתמש PostgreSQL אמיתי:** האפליקציה מתחברת עם שם המשתמש והסיסמה שהוקלדו. הסיסמה נשמרת רק בזיכרון של האפליקציה, לא בקובץ ולא ב-Cookie.

## E2. Running the application

ההוראות המלאות נמצאות בקובץ [`step 5/HowToRun.md`](DBProject_345470181_329240709_328300504/step%205/HowToRun.md). בקצרה – מפעילים את המסד המשולב (C12, D13), ומתוך התיקייה `step 5`:

```powershell
powershell -ExecutionPolicy Bypass -File run_app.ps1
```

בהרצה הראשונה הסקריפט יוצר סביבה וירטואלית ומתקין את `flask` ו-`psycopg`. הדפדפן נפתח לבד בכתובת `http://127.0.0.1:5000`. נכנסים עם המשתמש `hr_admin` והסיסמה של מסד ה-HR.

## E3. Login and home screen

**מסך הכניסה:** שם משתמש וסיסמה של PostgreSQL. תחת "Server" אפשר לשנות שרת, פורט ומסד. סיסמה שגויה מציגה "Wrong user name or password".

![Login](DBProject_345470181_329240709_328300504/step%205/images/01_Login.png)

**מסך הבית** – הכניסה לכל מסכי המערכת. בתפריט הצד יש קישור לכל טבלה, לשאילתות ולתוכניות. במסך עצמו:
- מספרים מרכזיים (עובדים, מחלקות, חוזים פעילים, טכנאים מקושרים, הסמכות שפגות ב-90 יום, שינויי שכר ב-Audit). כל מספר הוא קישור למסך המתאים.
- התפלגות העובדים לפי סוג מחלקה וסוג משרה, ושינויי השכר האחרונים.
- אריח לכל טבלה עם מספר השורות שלה וכפתורים: צפייה, הוספה, עדכון ומחיקה. טבלאות המעבדה מסומנות "read only".

![Home](DBProject_345470181_329240709_328300504/step%205/images/02_Home.png)

## E4. Table screens – names instead of numbers

בכל רשימה **מפתחות זרים מוצגים כשמות**: שאילתת התצוגה של כל טבלה עושה `JOIN` לטבלה שהמפתח מצביע עליה. למשל ברשימת העובדים מוצגים שם המחלקה ושם התפקיד, ולא `department_id` ו-`position_id`. סוג המשרה (מלאה/חלקית) מחושב מטבלאות ה-ISA. גם המספר של הרשומה עצמה לא מוצג – הוא משמש רק לכפתורי העריכה והמחיקה.

![Employees](DBProject_345470181_329240709_328300504/step%205/images/03_List_Employees.png)

בכל רשימה יש **חיפוש בכל העמודות**, **מיון** בלחיצה על כותרת עמודה (לחיצה נוספת הופכת את הכיוון) ו**דפים** של 25 שורות. החיפוש והמיון רצים במסד (`ILIKE`, `ORDER BY`, `LIMIT/OFFSET`), כך שגם טבלה של 40,000 שורות נטענת מהר. כאן – חיפוש "cohen", ממוין לפי תאריך הגיוס מהחדש לישן:

![Search and sort](DBProject_345470181_329240709_328300504/step%205/images/04_List_Search_Sort.png)

רשימת החוזים: שם העובד והמחלקה במקום `employee_id`, וסטטוס פעיל/הסתיים מחושב לפי `end_date`:

![Contracts](DBProject_345470181_329240709_328300504/step%205/images/05_List_Contracts.png)

## E5. Insert

בטופס ההוספה **כל מפתח זר הוא רשימה נפתחת של שמות**. מעל רשימה ארוכה יש תיבת חיפוש: מקלידים חלק מהשם, והרשימה מסננת ובוחרת את התוצאה הראשונה. לטבלאות שהמפתח שלהן מוקלד ידנית (עובד, מחלקה, תפקיד, הסמכה, משמרת) המסך מציע את המספר הפנוי הבא, ובחוזים המספר נוצר ב-Sequence של שלב ד׳. תאריכים מקבלים ערך ברירת מחדל של היום, וסוג המחלקה הוא רשימה של שלושת הערכים שהאילוץ מתיר.

![Insert form](DBProject_345470181_329240709_328300504/step%205/images/06_Insert_Employee_Form.png)

אחרי השמירה המסך עובר לרשומה החדשה, כפי שנשמרה במסד:

![Inserted](DBProject_345470181_329240709_328300504/step%205/images/07_Insert_Employee_Saved.png)

סוג המשרה (ISA) נקבע במסך של טבלת המשנה. ברשימת העובדים של המסך הזה מוצגים רק עובדים שעדיין אין להם סוג משרה:

![Part-time](DBProject_345470181_329240709_328300504/step%205/images/08_Insert_Parttime_Saved.png)

## E6. Update – fill in the key, the system loads the rest

כמו שהדרישה מבקשת: **המשתמש ממלא את המפתח, והמערכת מביאה את שאר השדות**. בחלק העליון של מסך העדכון ("Choose the record") בוחרים את המפתח – לפי שמות, לא לפי מספרים:
- מפתח של עמודה אחת (עובד, מחלקה, הסמכה…) – רשימה של שמות.
- מפתח מורכב (הסמכה של עובד, משמרת של עובד) – שדה לכל חלק של המפתח.
- **חוזה** – בחירה בשני שלבים: קודם העובד, ואז רשימת החוזים שלו (נטענת מהשרת לפי העובד שנבחר).

![Choose key](DBProject_345470181_329240709_328300504/step%205/images/09_Update_Contract_ChooseKey.png)

אחרי "Load the record" המסך שולף את הרשומה (`SELECT ... WHERE <key>`) וממלא את הטופס בערכים הנוכחיים. משנים ושומרים (`UPDATE ... WHERE <key>`):

![Loaded](DBProject_345470181_329240709_328300504/step%205/images/10_Update_Contract_Loaded.png)

בטבלאות שהמפתח שלהן הוא נתונים אמיתיים (משמרת של עובד: תאריך + משמרת + עובד; שם המחלקה במעבדה) אפשר לשנות גם את המפתח – המפתח הישן נשמר בשדות נסתרים, והעדכון נעשה לפיו.

## E7. Delete

גם המחיקה מתחילה בבחירת המפתח (או בכפתור 🗑 ברשימה). המסך מציג את הרשומה עם השמות, ומוחק רק אחרי אישור:

![Delete confirm](DBProject_345470181_329240709_328300504/step%205/images/15_Delete_Employee_Confirm.png)

![Deleted](DBProject_345470181_329240709_328300504/step%205/images/16_Delete_Employee_Done.png)

אם רשומות אחרות עדיין משתמשות ברשומה, המסד דוחה את המחיקה (`FOREIGN KEY`), והמסך מסביר באיזו טבלה. כאן – ניסיון למחוק את מחלקת המעבדה, שיש בה 500 עובדים:

![Delete refused](DBProject_345470181_329240709_328300504/step%205/images/14_Delete_Department_Refused.png)

## E8. Triggers and constraints in the screens

הטריגרים של שלבים ג׳–ד׳ עובדים גם כשמשנים נתונים מהמסכים, והמסך מראה מה הם עשו:

**`trg_contract_salary_guard`** – העלאת שכר של 5% בחוזה. הטריגר אישר את השינוי וכתב שורה ל-`salary_audit`. אחרי השמירה המסך קורא את השורה החדשה ומציג אותה (ההודעה הצהובה):

![Salary trigger](DBProject_345470181_329240709_328300504/step%205/images/11_Update_Contract_Trigger_Audit.png)

אותו טריגר **דוחה** הורדת שכר. ההודעה היא הטקסט של `RAISE EXCEPTION` מהטריגר, והטופס נשאר עם הערכים שהוקלדו:

![Salary trigger rejects](DBProject_345470181_329240709_328300504/step%205/images/12_Update_Contract_Trigger_Rejects.png)

**`trg_employee_shift_check`** – שיבוץ של העובדת החדשה למשמרת אתמול, לפני תאריך הגיוס שלה:

![Shift trigger](DBProject_345470181_329240709_328300504/step%205/images/13_Insert_Shift_Trigger_Rejects.png)

**אילוצי `CHECK`** מוצגים במשפט ברור ולא בהודעה הטכנית של PostgreSQL. למשל אימייל בלי `@` מציג "The e-mail address is not valid", ושכר שלילי מציג "The salary must be greater than 0".

## E9. Integration tables and the lab system

**הטבלאות המקשרות של שלב ג׳** עובדות כמו כל טבלה. ב-`employee_lab_technician` רואים את העובד ב-HR ואת הטכנאי במעבדה זה לצד זה (שם, התמחות), כשהנתונים של המעבדה נקראים מהמסד שלה דרך `postgres_fdw`:

![Link table](DBProject_345470181_329240709_328300504/step%205/images/17_Link_Employee_LabTechnician.png)

הטריגר של שלב ג׳ בודק כל קישור מול המעבדה. כאן ניסינו לקשר עובד לטכנאי שהמעבדה רשמה כעובד אחר:

![Link trigger](DBProject_345470181_329240709_328300504/step%205/images/18_Link_Trigger_Rejects.png)

`lab_department_map` – שם המחלקה כפי שהמעבדה רושמת אותו, המחלקה ב-HR, ומספר ההזמנות של כל מחלקה במעבדה:

![Department map](DBProject_345470181_329240709_328300504/step%205/images/19_Link_LabDepartmentMap.png)

**טבלאות המעבדה** (טכנאים, הזמנות, מטופלים, קטלוג בדיקות, בדיקות בהזמנות) מוצגות **לקריאה בלבד**. זו ההחלטה של שיטה ב׳ בשלב ג׳: השרת הזר מוגדר `updatable 'false'`, והחיבור נעשה עם משתמש שיש לו רק `SELECT`. גם כאן מוצגים שמות: מסך ההזמנות מבוסס על המבט `v_lab_order_overview` של שלב ג׳ – שם המטופל, שם הטכנאי, והמחלקה המזמינה כמחלקת HR:

![Lab orders](DBProject_345470181_329240709_328300504/step%205/images/20_Lab_Orders_ReadOnly.png)

## E10. Employee profile

לחיצה על שם של עובד פותחת **פרופיל** שמרכז את כל המידע עליו מכל הטבלאות: מחלקה, תפקיד, סוג משרה, השכר הנוכחי, החוזים, ההסמכות (עם סטטוס בתוקף/פג), המשמרות האחרונות וה-Audit של השכר. לטכנאי מעבדה מוצג גם העומס שלו במערכת המעבדה, מהמבט `v_hr_lab_staff`. אחוז ההעלאה שמגיע לו עכשיו מחושב בפונקציה `fn_calc_raise_pct` של שלב ד׳. מהפרופיל יש כפתורים לעריכה, לחוזה חדש, להסמכה ולשיבוץ – הטופס נפתח כשהעובד כבר נבחר.

![Profile](DBProject_345470181_329240709_328300504/step%205/images/21_Employee_Profile.png)

## E11. Queries screen (Stage B, Stage C)

מסך השאילתות מציג את **כל 8 שאילתות ה-SELECT של שלב ב׳**, את 3 שאילתות ה-UPDATE ו-3 שאילתות ה-DELETE, ושתי שאילתות על המבטים של שלב ג׳. כל השאילתות רצות על המסד המשולב בלי שינוי.

![Queries](DBProject_345470181_329240709_328300504/step%205/images/22_Queries.png)

שאילתת SELECT רצה מיד. המסך מציג את התיאור, את קוד ה-SQL (בלחיצה על "SQL"), את מספר השורות, את זמן הריצה ואת התוצאה. **Q3** – מחלקות שממוצע השכר הנוכחי בהן גבוה מהממוצע של בית החולים:

![Q3](DBProject_345470181_329240709_328300504/step%205/images/23_Query_Q3.png)

**Q7** – עובדים שהחוזה האחרון שלהם הסתיים ולא חודש:

![Q7](DBProject_345470181_329240709_328300504/step%205/images/24_Query_Q7.png)

שאילתות UPDATE ו-DELETE משנות נתונים, ולכן יש להן שתי אפשרויות: **Test run** (מריצה ועושה `ROLLBACK`, כדי לראות כמה שורות היו משתנות) או **Run and save** (`COMMIT`, אחרי אישור). המסך מראה גם את ההשפעה על הטריגר: **U1** (העלאה של 5%) הייתה משנה 120 חוזים, וכל שינוי שכר היה עובר בטריגר של שלב ד׳ ונרשם ב-`salary_audit` (120 שורות חדשות):

![U1](DBProject_345470181_329240709_328300504/step%205/images/25_Query_U1_TestRun.png)

## E12. Procedures and functions screen (Stage D)

במסך הזה מריצים את **2 הפונקציות ו-2 הפרוצדורות** של שלב ד׳. לכל תוכנית יש תיאור, החתימה שלה, והפרמטרים כשדות בטופס (עובד, מחלקה והתמחות נבחרים לפי שם). הפרוצדורות משנות נתונים, ולכן גם להן יש Test run (ברירת המחדל) ו-Run and save. כל הודעות ה-`RAISE NOTICE` של התוכנית מוצגות מתחת לתוצאה.

![Programs](DBProject_345470181_329240709_328300504/step%205/images/26_Programs.png)

**פונקציה 1 – `fn_calc_raise_pct`:** אחוז ההעלאה של עובד בתאריך מסוים. המסך מציג גם את השכר הנוכחי ואת השכר אחרי ההעלאה. כאן הפונקציה מחזירה 0%, כי הטכנאי קיבל העלאה ב-14/12/2026, פחות מ-12 חודשים לפני התאריך שנבחר:

![fn_calc_raise_pct](DBProject_345470181_329240709_328300504/step%205/images/27_Function_CalcRaisePct.png)

**פונקציה 2 – `fn_lab_staffing_report`:** הפונקציה מחזירה `REFCURSOR`. המסך קורא לה, קורא את ה-Cursor עם `FETCH ALL` באותה טרנזקציה, ומציג את השורות – כאן טכנאי ההמטולוגיה ממוינים לפי שכר:

![fn_lab_staffing_report](DBProject_345470181_329240709_328300504/step%205/images/28_Function_LabStaffingReport_RefCursor.png)

**פרוצדורה 2 – `pr_apply_annual_raises`:** הרצת ניסיון למחלקת המעבדה בתאריך 15/01/2028 (שנה אחרי ההעלאה האחרונה, כדי שההעלאה תגיע לכולם). המסך מציג את פרמטרי ה-`INOUT` (500 עובדים קיבלו העלאה, העלות השנתית), ואת השורות שהטריגר כתב ל-`salary_audit` באותה טרנזקציה. בסוף נעשה `ROLLBACK`:

![pr_apply_annual_raises](DBProject_345470181_329240709_328300504/step%205/images/29_Procedure_AnnualRaises_TestRun.png)

**פרוצדורה 1 – `pr_onboard_lab_technicians`:** בגיבוי של שלב ד׳ כל הטכנאים כבר נקלטו, לכן הכנו מקרה במסכי ה-CRUD: לטכנאי אחד (Sample Technician A) מחקנו את רשומת המשרה החלקית ואת החוזה, ובטבלה המקשרת מחקנו את `onboarded_on`:

![Onboarded cleared](DBProject_345470181_329240709_328300504/step%205/images/30_Link_Onboarded_Cleared.png)

הרצנו את הפרוצדורה עם Run and save. היא מצאה את הטכנאי, קלטה אותו מחדש למשרה חלקית לפי העומס שלו במעבדה, יצרה לו חוזה והגדילה את תקציב המעבדה. המסך מציג את פרמטרי ה-`INOUT`, את השינויים בטבלאות ואת הודעות הפרוצדורה:

![pr_onboard_lab_technicians](DBProject_345470181_329240709_328300504/step%205/images/31_Procedure_Onboard_Saved.png)

הפרופיל של הטכנאי אחרי הקליטה – סוג משרה וחוזה חדש:

![After onboarding](DBProject_345470181_329240709_328300504/step%205/images/32_Profile_After_Onboarding.png)

## E13. Tests

כל הבדיקות רצו על מסד ששוחזר מ-`backup4.sql` (שני השרתים של שלב ג׳):
- **כל המסכים נטענים:** סקריפט פתח 90 דפים – הרשימה של כל 18 הטבלאות (גם עם חיפוש, מיון ודף 3), כל טופס הוספה, עדכון ומחיקה, כל 16 השאילתות, הפרופיל ומסך התוכניות. כולם החזירו תשובה תקינה. הדף האיטי ביותר נטען בפחות משנייה.
- **CRUD בכל טבלה שאפשר לשנות:** סקריפט הוסיף, עדכן ומחק רשומת בדיקה בכל אחת מ-13 הטבלאות, כולל שינוי של מפתח מורכב, ובדק את התגובה של כל טריגר ואילוץ (33 צעדים, כולם הצליחו). כל רשומות הבדיקה נמחקו בסוף.
- **התרחישים שבצילומים** הורצו בדפדפן Edge אמיתי (Playwright): הקלדה בשדות, בחירה ברשימות ולחיצה על הכפתורים – כמו משתמש.

## E14. Files

| File | Purpose |
|-|-|
| `step 5/app/app.py` | האפליקציה: כל המסכים |
| `step 5/app/schema.py` | התיאור של כל הטבלאות: שדות, מפתחות ושאילתות תצוגה עם שמות |
| `step 5/app/reports.py` | השאילתות של שלבים ב׳–ג׳ והתוכניות של שלב ד׳ |
| `step 5/app/db.py` | חיבור למסד והודעות שגיאה ברורות |
| `step 5/app/icons.py` | אייקונים (SVG) |
| `step 5/app/templates/` | 12 תבניות HTML של המסכים |
| `step 5/app/static/` | `style.css`, `app.js` |
| `step 5/app/requirements.txt` | החבילות: `flask`, `psycopg[binary]` |
| `step 5/run_app.ps1` | התקנה (בפעם הראשונה) והפעלה בפקודה אחת |
| `step 5/HowToRun.md` | הוראות הכניסה וההפעלה |
| `step 5/images/` | 32 צילומי מסך של המסכים וההפעלה שלהם |

**הערות:**
- הצילומים צולמו בדפדפן Edge בגודל 1440×900. הנתונים בהם הם של `backup4.sql`, ולכן התאריכים הם של סוף 2026.
- הצילומים של העדכון והמחיקה צולמו על נתוני בדיקה (העובדת Noa Barak נוספה ונמחקה). ההעלאה של 5% בחוזה של Reinhold Jayne והקליטה מחדש של Sample Technician A נשמרו במסד הבדיקה המקומי בלבד – `backup4.sql` לא השתנה.
