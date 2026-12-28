# Hospital HR – Stage E: how to run the application

The application is a local web application written in **Python 3 + Flask**. It connects to the
integrated PostgreSQL database of Stages C–D and opens in the browser at `http://127.0.0.1:5000`.

## 1. Requirements

- **Python 3.10 or newer** (`python --version`).
- **The integrated database running** – the two PostgreSQL servers of Stage C, with the lab database
  restored and the HR database restored from `step 4/backup4.sql` (see README, sections C12 and D13):

```powershell
cd "DBProject_345470181_329240709_328300504/step 3"
docker compose -f docker-compose.stage3.yml up -d
```

## 2. Start the application

**Option A – one command** (from the `step 5` folder). The first run creates a virtual environment
and installs the packages (`flask`, `psycopg`); the next runs start at once:

```powershell
powershell -ExecutionPolicy Bypass -File run_app.ps1
```

If the HR database is not on port 5432, add the port, for example `-DbPort 55432`.

> Keep the repository in a short folder (for example `C:\Projects\Hospital-HR`). Windows cannot start a
> program whose full path is longer than 260 characters, and the virtual environment is created inside
> `step 5\app\.venv`.

**Option B – step by step** (from the `step 5/app` folder):

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python app.py
```

The browser opens by itself. If it does not, open `http://127.0.0.1:5000`. Stop the application with
`Ctrl+C` in the terminal.

## 3. Log in

| Field | Value |
|-|-|
| User name | `hr_admin` (the PostgreSQL user of the HR database) |
| Password | the password of that user (`HR_DB_PASSWORD` from `docker compose`) |
| Server (click “Server”) | host `localhost`, port `5432`, database `hospital_hr` |

The login is checked by PostgreSQL itself: the application connects with the user and password that
were typed. The password is kept only in the memory of the running application – never in a file or a
cookie.

Default values of the login screen can be changed with environment variables:
`HR_DB_HOST`, `HR_DB_PORT`, `HR_DB_NAME`, `HR_DB_USER`, and `HR_GUI_PORT` for the port of the application.

## 4. The screens

| Screen | Where | What it does |
|-|-|-|
| Login | `/login` | Connects to the database |
| Home | `/` | Entry to every screen: totals, charts, a tile for every table |
| Table list | side menu → a table | Search in all columns, sort by any column, pages. Foreign keys appear as names |
| Add | “Add” | Insert form; drop-down lists show names; new numbers are suggested |
| Update by key | “Update by key” or ✎ | Fill in the key → the system loads the other fields → change and save |
| Delete by key | “Delete by key” or 🗑 | Fill in the key → the record is shown → confirm |
| Employee profile | click an employee name | All the data of one employee from all the tables, plus the lab data |
| Queries | side menu → Queries | Stage B queries (SELECT, UPDATE, DELETE) and the Stage C view queries |
| Procedures & functions | side menu | The 2 functions and 2 procedures of Stage D |

The tables of the Lab system (marked with a lock) are foreign tables of integration method B, read
through a read-only connection, so they can be viewed but not changed.
