[Back to section](README.md) · [Home](../README.md)

# First queries

Continuing the employees example: filtering, sorting, grouping, aggregate
functions, a join and a subquery. All queries run in the container from the
[quick start](quick-start.md).

## Contents

1. [Starting the container](#1-starting-the-container)
2. [Tables for the example](#2-tables-for-the-example)
3. [Simple queries](#3-simple-queries)
4. [Grouping and aggregates](#4-grouping-and-aggregates)
5. [Joining tables](#5-joining-tables)
6. [Subquery](#6-subquery)
7. [Finishing](#7-finishing)

## 1. Starting the container

Use `isql` mode to get the client prompt immediately:

```bash
docker run --name dbvm-queries -it --rm -e MODE=isql -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

Flags of the command:

- `run` — create and start the container;
- `--name dbvm-queries` — container name;
- `-it` — interactive mode with a terminal;
- `--rm` — remove the container on exit;
- `-e MODE=isql` — open the client automatically after the database starts;
- `-u altibase` — user inside the container;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — image name.

> **Warning:** the `--rm` flag removes the container on exit, along with the
> data created inside it. This is acceptable for a demo; to keep the data, run
> the container without `--rm`.

## 2. Tables for the example

Create a directory of departments and employees assigned to them.
The commands are entered at the already open `iSQL>` prompt:

```sql
CREATE TABLE departments (
    id   INTEGER,
    name VARCHAR(50)
);
INSERT INTO departments VALUES (1, 'Development');
INSERT INTO departments VALUES (2, 'Analytics');
COMMIT;
CREATE TABLE employees (
    id      INTEGER,
    name    VARCHAR(50),
    dept_id INTEGER,
    salary  NUMERIC(10,2)
);
INSERT INTO employees VALUES (1, 'Ivan', 1, 120000);
INSERT INTO employees VALUES (2, 'Maria', 2, 135000);
INSERT INTO employees VALUES (3, 'Peter', 1, 110000);
INSERT INTO employees VALUES (4, 'Anna', 2, 150000);
COMMIT;
```

```text
Create success.
1 row inserted.
1 row inserted.
Commit success.
Create success.
1 row inserted.
1 row inserted.
1 row inserted.
1 row inserted.
Commit success.
```

Create an index for joining by department:

```sql
CREATE INDEX emp_dept_idx ON employees(dept_id);
```

```text
Create success.
```

Inspect the result:

```sql
SELECT * FROM departments;
SELECT * FROM employees;
```

```text
ID  NAME
--  ----------
1   Development
2   Analytics
2 rows selected.

ID  NAME   DEPT_ID  SALARY
--  -----  -------  ------
1   Ivan   1        120000
2   Maria  2        135000
3   Peter  1        110000
4   Anna   2        150000
4 rows selected.
```

## 3. Simple queries

Select employees with a salary of at least 120000 and sort them by name:

```sql
SELECT name, salary
FROM employees
WHERE salary >= 120000
ORDER BY name;
```

```text
NAME   SALARY
-----  ------
Anna   150000
Ivan   120000
Maria  135000
3 rows selected.
```

## 4. Grouping and aggregates

`GROUP BY` groups rows by department, and `COUNT` and `AVG` compute the number
of employees and the average salary. Aliases are introduced with `AS`:

```sql
SELECT dept_id, COUNT(*) AS cnt, AVG(salary) AS avg_salary
FROM employees
GROUP BY dept_id
ORDER BY dept_id;
```

```text
DEPT_ID  CNT  AVG_SALARY
-------  ---  ----------
1        2    115000
2        2    142500
2 rows selected.
```

## 5. Joining tables

Join employees with departments on `dept_id`; the lookup uses the
`emp_dept_idx` index:

```sql
SELECT e.name, d.name AS department, e.salary
FROM employees e JOIN departments d ON e.dept_id = d.id
ORDER BY e.name;
```

```text
NAME   DEPARTMENT  SALARY
-----  ----------  ------
Anna   Analytics   150000
Ivan   Development 120000
Maria  Analytics   135000
Peter  Development 110000
4 rows selected.
```

## 6. Subquery

Find employees whose salary is above the average across the table:

```sql
SELECT name, salary
FROM employees
WHERE salary > (SELECT AVG(salary) FROM employees)
ORDER BY name;
```

```text
NAME   SALARY
-----  ------
Anna   150000
Maria  135000
2 rows selected.
```

## 7. Finishing

End the session:

```sql
exit;
```

Next: [shutting down the container](quick-start.md#5-finishing-work-with-the-container).

[Back to section](README.md) · [Home](../README.md)
