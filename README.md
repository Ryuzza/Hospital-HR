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
