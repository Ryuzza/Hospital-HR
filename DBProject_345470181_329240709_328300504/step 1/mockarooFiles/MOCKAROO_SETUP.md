# Mockaroo setup – DEPARTMENT and EMPLOYEE

Generate DEPARTMENT first, then EMPLOYEE. For each one, set the fields below,
choose **Format: SQL**, set **Table Name**, untick **include CREATE TABLE**,
then download and save the file in this folder.

The IDs must be exactly these ranges, because the other files depend on them:
- department_id 1..500, employee_id 1..1000
- position_id 1..500 exists from the manual inserts

## DEPARTMENT – 500 rows, table name `DEPARTMENT`
| Field name | Mockaroo type | Options |
|---|---|---|
| department_id | Row Number | |
| name | Formula | `"Department " + department_id.to_s` (must be unique) |
| location | City | |
| budget | Number | min 50000, max 5000000, 2 decimals |

Save as `mockaroo_department.sql`.

## EMPLOYEE – 1000 rows, table name `EMPLOYEE`
| Field name | Mockaroo type | Options |
|---|---|---|
| employee_id | Row Number | |
| full_name | Full Name | |
| email | Formula | `"emp" + employee_id.to_s + "@company.co.il"` (must be unique) |
| hire_date | Datetime | 2005-01-01 to 2025-12-31, format `yyyy-mm-dd` |
| position_id | Number | min 1, max 500, 0 decimals |
| department_id | Number | min 1, max 500, 0 decimals |

Save as `mockaroo_employee.sql`.

## Check after inserting
```sql
SELECT COUNT(*) FROM DEPARTMENT;   -- 500
SELECT COUNT(*) FROM EMPLOYEE;     -- 1000
SELECT MIN(employee_id), MAX(employee_id) FROM EMPLOYEE;   -- 1, 1000
```
