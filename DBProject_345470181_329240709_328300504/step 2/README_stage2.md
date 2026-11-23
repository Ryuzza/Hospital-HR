\---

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

Files in the `step 2` folder: `Queries.sql`, `RollbackCommit.sql`, `Constraints.sql`, `Index.sql`, `backup/backup2\_2026-11-23.sql`.

> \*\*הערה על זמני ריצה:\*\* הזמן "Query complete" ש-pgAdmin מציג כולל גם תקורה של pgAdmin עצמו (כ-70 מילישניות בכל הרצה), ולכן הוא לא מדויק לשאילתות קצרות מאוד. זמן הביצוע האמיתי בתוך בסיס הנתונים נמדד בעזרת `EXPLAIN ANALYZE` (השורה Execution Time), כפי שעשינו בחלק האינדקסים.

## B1. SELECT queries written in two forms

### Q1

**תיאור:** עובדים שיש להם לפחות הסמכה אחת שתוקפה יפוג ב-90 הימים הקרובים, עם המייל, המחלקה והתפקיד שלהם. מיועד למסך ההסמכות: מחלקת משאבי האנוש יכולה לפנות לעובדים אלה ולתאם חידוש של ההסמכה בזמן.

#### Form A – IN

```sql
SELECT e.full\_name, e.email, d.name AS department, p.title AS position
FROM employee e, department d, position p
WHERE e.department\_id = d.department\_id
  AND e.position\_id = p.position\_id
  AND e.employee\_id IN (SELECT ec.employee\_id
                        FROM employee\_certification ec
                        WHERE ec.expired\_on BETWEEN CURRENT\_DATE AND CURRENT\_DATE + 90)
ORDER BY d.name, e.full\_name;
```

!\[q1\_a](DBProject\_345470181\_329240709\_328300504/step%202/images/q1\_a.png)

#### Form B – EXISTS

```sql
SELECT e.full\_name, e.email, d.name AS department, p.title AS position
FROM employee e, department d, position p
WHERE e.department\_id = d.department\_id
  AND e.position\_id = p.position\_id
  AND EXISTS (SELECT \*
              FROM employee\_certification ec
              WHERE ec.employee\_id = e.employee\_id
                AND ec.expired\_on BETWEEN CURRENT\_DATE AND CURRENT\_DATE + 90)
ORDER BY d.name, e.full\_name;
```

!\[q1\_b](DBProject\_345470181\_329240709\_328300504/step%202/images/q1\_b.png)

#### Comparison

||Form A|Form B|
|-|-|-|
|Rows|35|35|
|Time (pgAdmin)|0.084 s|0.077 s|

**הסבר – מה ההבדל ומה יעיל יותר:**

* **צורה A (IN):** תת-השאילתא אינה תלויה בשאילתא החיצונית, ולכן היא מחושבת פעם אחת ומחזירה את רשימת העובדים עם הסמכה שעומדת לפוג. כל עובד נבדק מול הרשימה.
* **צורה B (EXISTS):** תת-השאילתא מתואמת (correlated) – היא משתמשת ב-`e.employee\_id` של השאילתא החיצונית, ולכן היא נבדקת לכל עובד בנפרד, אבל עוצרת ברגע שנמצאה שורה מתאימה אחת.
* **בפועל:** PostgreSQL ממיר את שתי הצורות לאותה תוכנית ביצוע (Hash Semi Join), ולכן זמני הריצה כמעט זהים. ההפרש של כמה מילישניות הוא רעש מדידה.
* **מה עדיף:** כשתוצאת תת-השאילתא קטנה (כאן 35 שורות), IN פשוטה ויעילה. כשהטבלה הפנימית גדולה ויש אינדקס על עמודת הקישור, EXISTS עדיפה בדרך כלל, כי היא עוצרת בהתאמה הראשונה.

### Q2

**תיאור:** עובדים שלא עבדו אף משמרת לילה ב-3 החודשים האחרונים, עם המחלקה, התפקיד ותאריך הגיוס. מיועד למסך לוח המשמרות: אפשר לשבץ את העובדים האלה למשמרות לילה כדי לחלק את העומס בצורה הוגנת.

#### Form A – NOT IN

```sql
SELECT e.full\_name, d.name AS department, p.title AS position, e.hire\_date
FROM employee e, department d, position p
WHERE e.department\_id = d.department\_id
  AND e.position\_id = p.position\_id
  AND e.employee\_id NOT IN (SELECT es.employee\_id
                            FROM employee\_shift es, shift s
                            WHERE es.shift\_id = s.shift\_id
                              AND s.shift\_name LIKE 'Night%'
                              AND es.work\_date >= CURRENT\_DATE - 90)
ORDER BY d.name, e.full\_name;
```

!\[q2\_a](DBProject\_345470181\_329240709\_328300504/step%202/images/q2\_a.png)

#### Form B – NOT EXISTS

```sql
SELECT e.full\_name, d.name AS department, p.title AS position, e.hire\_date
FROM employee e, department d, position p
WHERE e.department\_id = d.department\_id
  AND e.position\_id = p.position\_id
  AND NOT EXISTS (SELECT \*
                  FROM employee\_shift es, shift s
                  WHERE es.shift\_id = s.shift\_id
                    AND es.employee\_id = e.employee\_id
                    AND s.shift\_name LIKE 'Night%'
                    AND es.work\_date >= CURRENT\_DATE - 90)
ORDER BY d.name, e.full\_name;
```

!\[q2\_b](DBProject\_345470181\_329240709\_328300504/step%202/images/q2\_b.png)

#### Comparison

||Form A|Form B|
|-|-|-|
|Rows|638|638|
|Time (pgAdmin)|0.106 s|0.094 s|

**הסבר – מה ההבדל ומה יעיל יותר:**

* **צורה A (NOT IN):** PostgreSQL מחשב את תת-השאילתא פעם אחת ושומר את התוצאה בטבלת גיבוב (hashed SubPlan). כל עובד נבדק מול הטבלה הזאת.
* **צורה B (NOT EXISTS):** PostgreSQL מבצע Anti Join – הוא מחפש לכל עובד אם קיימת לו משמרת לילה, ומחזיר רק את העובדים שאין להם.
* **בפועל:** הזמנים קרובים מאוד, כי שתי התוכניות סורקות את הנתונים פעם אחת.
* **מה עדיף:** NOT EXISTS. היא בטוחה גם כשתת-השאילתא מחזירה ערך NULL – במקרה כזה NOT IN מחזירה תוצאה ריקה לגמרי, וזו טעות שקשה לגלות. בנוסף, NOT EXISTS מאפשרת למתכנן לבחור אסטרטגיית join יעילה גם בטבלאות גדולות.

### Q3

**תיאור:** מחלקות שבהן ממוצע השכר הנוכחי (לפי החוזה האחרון של כל עובד) גבוה מממוצע השכר הנוכחי בכל בית החולים, עם המיקום ומספר העובדים. מיועד למסך המחלקות: הנהלת בית החולים יכולה לזהות מחלקות יקרות במיוחד.

#### Form A – subquery in FROM + GROUP BY

```sql
SELECT d.name AS department, d.location,
       COUNT(\*) AS employees,
       ROUND(AVG(c.salary), 2) AS avg\_current\_salary
FROM department d, employee e, contract c,
     (SELECT employee\_id, MAX(start\_date) AS last\_start
      FROM contract
      GROUP BY employee\_id) lc
WHERE d.department\_id = e.department\_id
  AND e.employee\_id = c.employee\_id
  AND c.employee\_id = lc.employee\_id
  AND c.start\_date = lc.last\_start
GROUP BY d.department\_id, d.name, d.location
HAVING AVG(c.salary) > (SELECT AVG(c2.salary)
                        FROM contract c2,
                             (SELECT employee\_id, MAX(start\_date) AS last\_start
                              FROM contract
                              GROUP BY employee\_id) lc2
                        WHERE c2.employee\_id = lc2.employee\_id
                          AND c2.start\_date = lc2.last\_start)
ORDER BY avg\_current\_salary DESC;
```

!\[q3\_a](DBProject\_345470181\_329240709\_328300504/step%202/images/q3\_a.png)

#### Form B – correlated subquery

```sql
SELECT d.name AS department, d.location,
       COUNT(\*) AS employees,
       ROUND(AVG(c.salary), 2) AS avg\_current\_salary
FROM department d, employee e, contract c
WHERE d.department\_id = e.department\_id
  AND e.employee\_id = c.employee\_id
  AND c.start\_date = (SELECT MAX(c3.start\_date)
                      FROM contract c3
                      WHERE c3.employee\_id = c.employee\_id)
GROUP BY d.department\_id, d.name, d.location
HAVING AVG(c.salary) > (SELECT AVG(c2.salary)
                        FROM contract c2
                        WHERE c2.start\_date = (SELECT MAX(c4.start\_date)
                                               FROM contract c4
                                               WHERE c4.employee\_id = c2.employee\_id))
ORDER BY avg\_current\_salary DESC;
```

!\[q3\_b](DBProject\_345470181\_329240709\_328300504/step%202/images/q3\_b.png)

#### Comparison

||Form A|Form B|
|-|-|-|
|Rows|209|209|
|Time (pgAdmin)|0.088 s|19.475 s|

**הסבר – מה ההבדל ומה יעיל יותר:**

* **צורה A:** החוזה האחרון של כל עובד מחושב **פעם אחת** בתת-שאילתא שב-FROM, עם `GROUP BY employee\_id` – סריקה אחת של 20,000 החוזים. התוצאה (1,000 שורות) מצורפת לחוזים ב-Hash Join.
* **צורה B:** החוזה האחרון נמצא בעזרת תת-שאילתא מתואמת ב-WHERE. היא רצה מחדש **לכל אחת מ-20,000 שורות החוזים**, ובכל הרצה סורקת שוב את כל טבלת החוזים – בערך 20,000 × 20,000 בדיקות. תוכנית הביצוע מראה זאת: `SubPlan` עם `loops=20000`.
* **מה עדיף:** צורה A, בפער עצום. זו הדוגמה הבולטת לכך שתת-שאילתא מתואמת על טבלה גדולה (בלי אינדקס) יקרה מאוד.

### Q4

**תיאור:** עובדים שעבדו לפחות 15 משמרות בשנת 2026: כמה משמרות עבדו, ובכמה חודשים שונים. השאילתא מפרקת את תאריך המשמרת לשנה ולחודש. מיועד למסך לוח המשמרות: זיהוי עובדים עם עומס עבודה גבוה.

#### Form A – JOIN + GROUP BY

```sql
SELECT e.full\_name, d.name AS department,
       COUNT(\*) AS shifts\_2026,
       COUNT(DISTINCT EXTRACT(MONTH FROM es.work\_date)) AS months\_worked
FROM employee e, department d, employee\_shift es
WHERE e.department\_id = d.department\_id
  AND e.employee\_id = es.employee\_id
  AND EXTRACT(YEAR FROM es.work\_date) = 2026
GROUP BY e.employee\_id, e.full\_name, d.name
HAVING COUNT(\*) >= 15
ORDER BY shifts\_2026 DESC, e.full\_name;
```

!\[q4\_a](DBProject\_345470181\_329240709\_328300504/step%202/images/q4\_a.png)

#### Form B – correlated subqueries in SELECT and WHERE

```sql
SELECT e.full\_name, d.name AS department,
       (SELECT COUNT(\*)
        FROM employee\_shift es
        WHERE es.employee\_id = e.employee\_id
          AND EXTRACT(YEAR FROM es.work\_date) = 2026) AS shifts\_2026,
       (SELECT COUNT(DISTINCT EXTRACT(MONTH FROM es.work\_date))
        FROM employee\_shift es
        WHERE es.employee\_id = e.employee\_id
          AND EXTRACT(YEAR FROM es.work\_date) = 2026) AS months\_worked
FROM employee e, department d
WHERE e.department\_id = d.department\_id
  AND (SELECT COUNT(\*)
       FROM employee\_shift es
       WHERE es.employee\_id = e.employee\_id
         AND EXTRACT(YEAR FROM es.work\_date) = 2026) >= 15
ORDER BY shifts\_2026 DESC, e.full\_name;
```

!\[q4\_b](DBProject\_345470181\_329240709\_328300504/step%202/images/q4\_b.png)

#### Comparison

||Form A|Form B|
|-|-|-|
|Rows|974|974|
|Time (pgAdmin)|0.125 s|1.504 s|

**הסבר – מה ההבדל ומה יעיל יותר:**

* **צורה A:** טבלת המשמרות (20,000 שורות) נסרקת **פעם אחת**. השורות מצורפות לעובדים, ו-GROUP BY סופר לכל עובד את המשמרות ואת החודשים השונים.
* **צורה B:** יש שלוש תת-שאילתות מתואמות – שתיים ב-SELECT ואחת ב-WHERE. כל אחת מהן רצה **לכל עובד בנפרד** וסורקת את כל טבלת המשמרות, כלומר אלפי סריקות של הטבלה.
* **מה עדיף:** צורה A – בערך פי 12 מהירה יותר. כשצריך כמה ערכים מצטברים מאותה טבלה, עדיף לחשב אותם יחד ב-JOIN ו-GROUP BY ולא בתת-שאילתא נפרדת לכל ערך.

## B2. Additional SELECT queries

### Q5

**תיאור:** גיוסים לפי שנה: כמה עובדים גויסו בכל שנה, ומתוכם כמה במשרה מלאה וכמה במשרה חלקית. השאילתא מפרקת את תאריך הגיוס לשנה. מיועד למסך העובדים – דוח מגמות גיוס.

```sql
SELECT y.hire\_year,
       COUNT(\*) AS total\_hired,
       (SELECT COUNT(\*)
        FROM employee e2, fulltime\_employee f
        WHERE e2.employee\_id = f.employee\_id
          AND EXTRACT(YEAR FROM e2.hire\_date) = y.hire\_year) AS fulltime,
       (SELECT COUNT(\*)
        FROM employee e3, parttime\_employee pt
        WHERE e3.employee\_id = pt.employee\_id
          AND EXTRACT(YEAR FROM e3.hire\_date) = y.hire\_year) AS parttime
FROM (SELECT EXTRACT(YEAR FROM hire\_date) AS hire\_year
      FROM employee) y
GROUP BY y.hire\_year
ORDER BY y.hire\_year;
```

!\[q5](DBProject\_345470181\_329240709\_328300504/step%202/images/q5.png)

### Q6

**תיאור:** עומס משמרות לפי חודש בשנת 2026: מספר המשמרות, מספר העובדים השונים שעבדו, ומספר משמרות הלילה בכל חודש. השאילתא מפרקת את תאריך המשמרת לשנה ולחודש. מיועד למסך לוח המשמרות.

```sql
SELECT m.month,
       COUNT(\*) AS shifts,
       COUNT(DISTINCT m.employee\_id) AS employees,
       (SELECT COUNT(\*)
        FROM employee\_shift es2, shift s2
        WHERE es2.shift\_id = s2.shift\_id
          AND s2.shift\_name LIKE 'Night%'
          AND EXTRACT(YEAR FROM es2.work\_date) = 2026
          AND EXTRACT(MONTH FROM es2.work\_date) = m.month) AS night\_shifts
FROM (SELECT EXTRACT(MONTH FROM work\_date) AS month, employee\_id
      FROM employee\_shift
      WHERE EXTRACT(YEAR FROM work\_date) = 2026) m
GROUP BY m.month
ORDER BY m.month;
```

!\[q6](DBProject\_345470181\_329240709\_328300504/step%202/images/q6.png)

### Q7

**תיאור:** עובדים שהחוזה האחרון שלהם הסתיים ולא חודש: המחלקה, התפקיד, תאריך סיום החוזה (מפורק ליום ולחודש), כמה ימים העובד בלי חוזה, והשכר האחרון. מיועד למסך החוזים – רשימת עבודה לחידוש חוזים.

```sql
SELECT e.full\_name, d.name AS department, p.title AS position,
       c.end\_date AS contract\_ended,
       EXTRACT(DAY FROM c.end\_date) AS end\_day,
       EXTRACT(MONTH FROM c.end\_date) AS end\_month,
       CURRENT\_DATE - c.end\_date AS days\_without\_contract,
       c.salary AS last\_salary
FROM employee e, department d, position p, contract c
WHERE e.department\_id = d.department\_id
  AND e.position\_id = p.position\_id
  AND e.employee\_id = c.employee\_id
  AND c.start\_date = (SELECT MAX(c2.start\_date)
                      FROM contract c2
                      WHERE c2.employee\_id = e.employee\_id)
  AND c.end\_date < CURRENT\_DATE
ORDER BY days\_without\_contract DESC, e.full\_name;
```

!\[q7](DBProject\_345470181\_329240709\_328300504/step%202/images/q7.png)

### Q8

**תיאור:** לכל דרגת שכר: מספר העובדים, ממוצע השכר הנוכחי, ושנת הגיוס המוקדמת והמאוחרת. מיועד למסך התפקידים – בדיקה שהשכר בפועל מתאים לדרגה.

```sql
SELECT p.pay\_grade,
       COUNT(\*) AS employees,
       ROUND(AVG(c.salary), 2) AS avg\_current\_salary,
       MIN(EXTRACT(YEAR FROM e.hire\_date)) AS first\_hire\_year,
       MAX(EXTRACT(YEAR FROM e.hire\_date)) AS last\_hire\_year
FROM position p, employee e, contract c
WHERE p.position\_id = e.position\_id
  AND e.employee\_id = c.employee\_id
  AND c.start\_date = (SELECT MAX(c2.start\_date)
                      FROM contract c2
                      WHERE c2.employee\_id = e.employee\_id)
GROUP BY p.pay\_grade
ORDER BY p.pay\_grade;
```

!\[q8](DBProject\_345470181\_329240709\_328300504/step%202/images/q8.png)

## B3. DELETE queries

לכל שאילתא: צילום לפני (השורות שיימחקו), צילום של ההרצה, וצילום אחרי (אותה בדיקה מחזירה 0 שורות).

### D1

**תיאור:** מחיקת הסמכות שתוקפן פג לפני שנת 2020. אלה רשומות ישנות שכבר אינן רלוונטיות לעבודה השוטפת.

```sql
DELETE FROM employee\_certification
WHERE expired\_on IS NOT NULL
  AND EXTRACT(YEAR FROM expired\_on) < 2020;
```

Result: `DELETE 323`

|Before|Run|After|
|-|-|-|
|!\[d1\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/d1\_before.png)|!\[d1\_run](DBProject\_345470181\_329240709\_328300504/step%202/images/d1\_run.png)|!\[d1\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/d1\_after.png)|

### D2

**תיאור:** מחיקת רשומות משמרות שעברה עליהן יותר משנה (ארכוב של לוח המשמרות).

```sql
DELETE FROM employee\_shift
WHERE work\_date < CURRENT\_DATE - 365;
```

Result: `DELETE 423`

|Before|Run|After|
|-|-|-|
|!\[d2\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/d2\_before.png)|!\[d2\_run](DBProject\_345470181\_329240709\_328300504/step%202/images/d2\_run.png)|!\[d2\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/d2\_after.png)|

### D3

**תיאור:** מחיקת משמרות "ערב קצר" של עובדי משרה חלקית מהחודש האחרון, בעקבות שינוי מדיניות: משמרות אלה לא ניתנות יותר לעובדי משרה חלקית.

```sql
DELETE FROM employee\_shift
WHERE work\_date >= CURRENT\_DATE - 30
  AND employee\_id IN (SELECT employee\_id FROM parttime\_employee)
  AND shift\_id IN (SELECT shift\_id FROM shift WHERE shift\_name LIKE 'Short Evening%');
```

Result: `DELETE 74`

|Before|Run|After|
|-|-|-|
|!\[d3\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/d3\_before.png)|!\[d3\_run](DBProject\_345470181\_329240709\_328300504/step%202/images/d3\_run.png)|!\[d3\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/d3\_after.png)|

## B4. UPDATE queries

לכל שאילתא: צילום לפני (השורות והערך שישתנה), צילום של ההרצה, וצילום אחרי (אותן שורות עם הערך החדש).

### U1

**תיאור:** העלאה של 5% בשכר לחוזים הפתוחים (בלי תאריך סיום) של עובדי משרה מלאה שגויסו לפני 2015 – תוספת ותק.

```sql
UPDATE contract
SET salary = ROUND(salary \* 1.05, 2)
WHERE end\_date IS NULL
  AND employee\_id IN (SELECT e.employee\_id
                      FROM employee e, fulltime\_employee f
                      WHERE e.employee\_id = f.employee\_id
                        AND EXTRACT(YEAR FROM e.hire\_date) < 2015);
```

Result: `UPDATE 120`

|Before|Run|After|
|-|-|-|
|!\[u1\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/u1\_before.png)|!\[u1\_run](DBProject\_345470181\_329240709\_328300504/step%202/images/u1\_run.png)|!\[u1\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/u1\_after.png)|

### U2

**תיאור:** הארכה בשנתיים של הסמכות שהונפקו על ידי מגן דוד אדום ועומדות לפוג בשנה הקרובה (חידוש קבוצתי של ההסמכות).

```sql
UPDATE employee\_certification
SET expired\_on = expired\_on + 730
WHERE expired\_on BETWEEN CURRENT\_DATE AND CURRENT\_DATE + 365
  AND certification\_id IN (SELECT certification\_id
                           FROM certification
                           WHERE issuing\_body = 'Magen David Adom');
```

Result: `UPDATE 12`

|Before|Run|After|
|-|-|-|
|!\[u2\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/u2\_before.png)|!\[u2\_run](DBProject\_345470181\_329240709\_328300504/step%202/images/u2\_run.png)|!\[u2\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/u2\_after.png)|

### U3

**תיאור:** הגדלה של 10% בתקציב של מחלקות שיש בהן יותר מ-3 עובדים.

```sql
UPDATE department
SET budget = ROUND(budget \* 1.10, 2)
WHERE department\_id IN (SELECT department\_id
                        FROM employee
                        GROUP BY department\_id
                        HAVING COUNT(\*) > 3);
```

Result: `UPDATE 61`

|Before|Run|After|
|-|-|-|
|!\[u3\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/u3\_before.png)|!\[u3\_run](DBProject\_345470181\_329240709\_328300504/step%202/images/u3\_run.png)|!\[u3\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/u3\_after.png)|

## B5. Rollback and commit

File: `RollbackCommit.sql`. הפקודה `BEGIN` פותחת טרנזקציה: השינויים בתוכה אינם קבועים עד שמבצעים `COMMIT`, ואפשר לבטל אותם עם `ROLLBACK`.

### Rollback

עדכון התקציב והמיקום של מחלקה 1, ואז ביטול השינוי. אחרי ה-ROLLBACK המחלקה חוזרת בדיוק למצב שלפני העדכון.

|1. Before|2. After UPDATE|3. After ROLLBACK|
|-|-|-|
|!\[rollback\_1\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/rollback\_1\_before.png)|!\[rollback\_2\_after\_update](DBProject\_345470181\_329240709\_328300504/step%202/images/rollback\_2\_after\_update.png)|!\[rollback\_3\_after\_rollback](DBProject\_345470181\_329240709\_328300504/step%202/images/rollback\_3\_after\_rollback.png)|

### Commit

עדכון המיקום של מחלקה 2, ואז שמירת השינוי. אחרי ה-COMMIT המיקום החדש נשאר.

|1. Before|2. After UPDATE|3. After COMMIT|
|-|-|-|
|!\[commit\_1\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/commit\_1\_before.png)|!\[commit\_2\_after\_update](DBProject\_345470181\_329240709\_328300504/step%202/images/commit\_2\_after\_update.png)|!\[commit\_3\_after\_commit](DBProject\_345470181\_329240709\_328300504/step%202/images/commit\_3\_after\_commit.png)|

## B6. Constraints

File: `Constraints.sql`. שלושה אילוצים חדשים נוספו בעזרת `ALTER TABLE`. אחרי כל אילוץ ניסינו להכניס שורה שמפרה אותו, וקיבלנו שגיאה.

|Constraint|Change (ALTER TABLE)|Motivation – why it is needed|
|-|-|-|
|`chk\_employee\_email`|`CHECK (email LIKE '\_%@\_%.\_%')` on `EMPLOYEE`|המייל משמש ליצירת קשר עם העובד. האילוץ מונע הכנסה של מייל בלי @ או בלי סיומת, שלא היה אפשר לשלוח אליו הודעות.|
|`chk\_employee\_hire\_date`|`CHECK (hire\_date >= DATE '2000-01-01')` on `EMPLOYEE`|מערכת משאבי האנוש פועלת מאז שנת 2000, ולכן תאריך גיוס מוקדם יותר הוא בהכרח טעות הקלדה (למשל שנה לא נכונה).|
|`chk\_shift\_time\_format`|`CHECK (start\_time LIKE '\_\_:\_\_' AND end\_time LIKE '\_\_:\_\_')` on `SHIFT`|שעות המשמרת נשמרות כטקסט, ולכן בסיס הנתונים לא בודק אותן בעצמו. האילוץ מבטיח פורמט אחיד HH:MM, כדי שמיון והשוואה של שעות יעבדו נכון.|

### Constraint 1 – e-mail format

```sql
ALTER TABLE employee ADD CONSTRAINT chk\_employee\_email CHECK (email LIKE '\_%@\_%.\_%');
INSERT INTO employee (employee\_id, full\_name, email, hire\_date, position\_id, department\_id)
VALUES (5001, 'Test Employee', 'test.employee.hospital.co.il', '2024-01-01', 1, 1);
-- ERROR: new row for relation "employee" violates check constraint "chk\_employee\_email"
```

!\[constraint1](DBProject\_345470181\_329240709\_328300504/step%202/images/constraint1.png)

### Constraint 2 – hire date

```sql
ALTER TABLE employee ADD CONSTRAINT chk\_employee\_hire\_date CHECK (hire\_date >= DATE '2000-01-01');
INSERT INTO employee (employee\_id, full\_name, email, hire\_date, position\_id, department\_id)
VALUES (5002, 'Test Employee', 'test5002@hospital.co.il', '1995-06-01', 1, 1);
-- ERROR: new row for relation "employee" violates check constraint "chk\_employee\_hire\_date"
```

!\[constraint2](DBProject\_345470181\_329240709\_328300504/step%202/images/constraint2.png)

### Constraint 3 – shift time format

```sql
ALTER TABLE shift ADD CONSTRAINT chk\_shift\_time\_format CHECK (start\_time LIKE '\_\_:\_\_' AND end\_time LIKE '\_\_:\_\_');
INSERT INTO shift (shift\_id, shift\_name, start\_time, end\_time)
VALUES (501, 'Test Shift', '8am', '16:00');
-- ERROR: new row for relation "shift" violates check constraint "chk\_shift\_time\_format"
```

!\[constraint3](DBProject\_345470181\_329240709\_328300504/step%202/images/constraint3.png)

## B7. Indexes

File: `Index.sql`. לכל אינדקס הרצנו את אותה שאילתא עם `EXPLAIN ANALYZE` לפני יצירת האינדקס ואחריה, והשווינו את סוג הסריקה ואת Execution Time.

|Index|Query|Scan before|Scan after|Execution Time before|Execution Time after|
|-|-|-|-|-|-|
|`idx\_contract\_employee` ON `contract(employee\_id)`|the contracts of one employee|Seq Scan (19,979 rows removed by filter)|Index Scan|1.175 ms|0.099 ms|
|`idx\_contract\_employee`|Q7 (correlated subquery on contracts)|Seq Scan in SubPlan, 1,486 loops|Index Scan in SubPlan|about 1,000 ms (pgAdmin: 1.010 s)|9.222 ms|
|`idx\_employee\_shift\_employee` ON `employee\_shift(employee\_id)`|the shift schedule of one employee|Seq Scan (19,980 rows removed)|Index Scan|1.957 ms|0.216 ms|
|`idx\_emp\_cert\_expired` ON `employee\_certification(expired\_on)`|certifications expiring in 30 days|Seq Scan (1,988 rows removed)|Bitmap Index Scan|0.671 ms|0.336 ms|

### Index 1 – `contract(employee\_id)`

**מוטיבציה:** PostgreSQL יוצר אינדקס אוטומטית רק למפתח ראשי, לא למפתח זר. כמעט כל שאילתא על חוזים מחפשת את החוזים של עובד מסוים – למשל כדי למצוא את החוזה האחרון שלו (Q3, Q7, Q8).

**תוצאה:** בלי אינדקס, PostgreSQL קורא את כל 20,000 החוזים (Seq Scan) כדי למצוא 21 חוזים של עובד אחד. עם האינדקס הוא מגיע ישירות ל-21 השורות (Index Scan) – פי 12 מהר יותר. ההשפעה הגדולה ביותר היא על Q7: תת-השאילתא המתואמת רצה 1,486 פעמים, ובכל פעם סרקה את כל הטבלה. עם האינדקס כל הרצה היא חיפוש קצר בעץ, והזמן ירד מכשנייה ל-9 מילישניות – פי 100 בערך.

|Before|After|
|-|-|
|!\[index1\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/index1\_before.png)|!\[index1\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/index1\_after.png)|
|!\[index1b\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/index1b\_before.png)|!\[index1b\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/index1b\_after.png)|

### Index 2 – `employee\_shift(employee\_id)`

**מוטיבציה:** המפתח הראשי של הטבלה הוא `(work\_date, shift\_id, employee\_id)` ומתחיל ב-`work\_date`. לכן הוא לא עוזר בחיפוש לפי עובד – כמו ספר טלפונים שממוין לפי שם משפחה ולא עוזר לחפש לפי שם פרטי. הצגת לוח המשמרות של עובד היא פעולה נפוצה במסך המשמרות.

**תוצאה:** Seq Scan על 20,000 שורות הוחלף ב-Index Scan שמגיע ישירות ל-20 המשמרות של העובד: 1.957 ms לעומת 0.216 ms, בערך פי 9 מהר יותר.

|Before|After|
|-|-|
|!\[index2\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/index2\_before.png)|!\[index2\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/index2\_after.png)|

### Index 3 – `employee\_certification(expired\_on)`

**מוטיבציה:** מחלקת משאבי האנוש בודקת באופן קבוע אילו הסמכות עומדות לפוג בקרוב (טווח תאריכים קטן), למשל בשאילתא Q1.

**תוצאה:** PostgreSQL השתמש באינדקס (Bitmap Index Scan) במקום לקרוא את כל הטבלה, והזמן ירד מ-0.671 ms ל-0.336 ms – פי 2 בערך. השיפור קטן יותר מאשר באינדקסים האחרים, כי בטבלה יש רק כ-2,000 שורות, ולכן גם סריקה מלאה שלה מהירה. ככל שהטבלה תגדל, היתרון של האינדקס יגדל.

|Before|After|
|-|-|
|!\[index3\_before](DBProject\_345470181\_329240709\_328300504/step%202/images/index3\_before.png)|!\[index3\_after](DBProject\_345470181\_329240709\_328300504/step%202/images/index3\_after.png)|

**מחיר האינדקסים:** כל אינדקס תופס מקום בדיסק ומאט מעט פעולות INSERT, UPDATE ו-DELETE, כי גם האינדקס צריך להתעדכן. לכן בחרנו רק עמודות שמשמשות בחיפושים נפוצים, ולא יצרנו אינדקס מיותר על `work\_date` – המפתח הראשי של `employee\_shift` כבר מתחיל בעמודה הזאת.

## B8. Backup 2

גיבוי מעודכן אחרי כל השינויים של שלב ב (המחיקות, העדכונים, האילוצים והאינדקסים), בשיטת שורת הפקודה (`pg\_dump`). קובץ: `step 2/backup/backup2\_2026-11-23.sql`. הבדיקה מראה שהגיבוי כולל את שלושת האילוצים החדשים ואת שלושת האינדקסים.

!\[backup2](DBProject\_345470181\_329240709\_328300504/step%202/images/backup2.png)

