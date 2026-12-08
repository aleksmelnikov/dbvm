[Back to section](README.md) · [Home](../README.md)

# First database

Creating a small set of objects in the database we started in the
[quick start](quick-start.md): a tablespace, a user, a table, a sequence, a
trigger, an index, a procedure, a function, a package, a view and a synonym.
At the end the objects are used in four separate queries: through the synonym,
a name lookup, the view and a function call.

We continue in the same container. If the `iSQL>` session is already closed,
return to the quick start and start the container again.

All commands in this lesson are entered at the `iSQL>` prompt. Below are the
first words of the commands used:

- `CREATE`
- `GRANT`
- `CONNECT`
- `EXEC`
- `COMMIT`
- `SELECT`
- `exit`

## Contents

1. [Tablespace](#1-tablespace)
2. [User and role](#2-user-and-role)
3. [Table](#3-table)
4. [Sequence](#4-sequence)
5. [Trigger](#5-trigger)
6. [Index](#6-index)
7. [Procedure](#7-procedure)
8. [Function](#8-function)
9. [Package](#9-package)
10. [View](#10-view)
11. [Synonym](#11-synonym)
12. [Insert and select](#12-insert-and-select)

## 1. Tablespace

Create a separate tablespace for the objects of this lesson:

```sql
CREATE MEMORY DATA TABLESPACE demo_tbs SIZE 16M;
```

```text
Create success.
```

## 2. User and role

The role holds the privileges, and the user `demo` owns the objects:

```sql
CREATE ROLE demo_role;
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE VIEW,
      CREATE SYNONYM, CREATE PROCEDURE, CREATE TRIGGER TO demo_role;
CREATE USER demo IDENTIFIED BY demo DEFAULT TABLESPACE demo_tbs;
GRANT demo_role TO demo;
```

```text
Create success.
Grant success.
Create success.
Grant success.
```

Connect as the new user:

```sql
CONNECT demo/demo;
```

```text
Connect success.
```

## 3. Table

The table `employees` uses four data types: `INTEGER`, `VARCHAR`, `NUMERIC`
and `DATE`.

```sql
CREATE TABLE employees (
    id        INTEGER PRIMARY KEY,
    name      VARCHAR(50) NOT NULL,
    city      VARCHAR(50),
    salary    NUMERIC(10,2),
    hired_at  DATE
) TABLESPACE demo_tbs;
```

```text
Create success.
```

## 4. Sequence

The sequence generates values for `id`:

```sql
CREATE SEQUENCE emp_seq START WITH 1 INCREMENT BY 1;
```

```text
Create success.
```

## 5. Trigger

Before each insert, the trigger puts the next `emp_seq.NEXTVAL` into `id`, so
`id` does not need to be listed in `INSERT`:

```sql
CREATE OR REPLACE TRIGGER emp_id_trg
BEFORE INSERT ON employees
REFERENCING NEW ROW NEW_ROW
FOR EACH ROW
AS BEGIN
    SELECT emp_seq.NEXTVAL INTO NEW_ROW.ID FROM DUAL;
END;
/
```

```text
Create success.
```

## 6. Index

The index on the name is used for searching employees:

```sql
CREATE INDEX emp_name_idx ON employees(name);
```

```text
Create success.
```

## 7. Procedure

The procedure adds an employee:

```sql
CREATE OR REPLACE PROCEDURE add_employee(
    p_name     VARCHAR(50),
    p_city     VARCHAR(50),
    p_salary   NUMERIC(10,2),
    p_hired_at DATE
)
AS
BEGIN
    INSERT INTO employees (name, city, salary, hired_at)
    VALUES (p_name, p_city, p_salary, p_hired_at);
END;
/
```

```text
Create success.
```

## 8. Function

The function returns the number of employees:

```sql
CREATE OR REPLACE FUNCTION get_employee_count RETURN INTEGER
AS
    v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM employees;
    RETURN v_count;
END;
/
```

```text
Create success.
```

## 9. Package

The package groups the procedure and the function behind one interface:

```sql
CREATE OR REPLACE PACKAGE emp_api AS
    PROCEDURE add_employee(
        p_name VARCHAR(50), p_city VARCHAR(50),
        p_salary NUMERIC(10,2), p_hired_at DATE);
    FUNCTION get_employee_count RETURN INTEGER;
END;
/
```

```sql
CREATE OR REPLACE PACKAGE BODY emp_api AS
    PROCEDURE add_employee(
        p_name VARCHAR(50), p_city VARCHAR(50),
        p_salary NUMERIC(10,2), p_hired_at DATE)
    AS
    BEGIN
        demo.add_employee(p_name, p_city, p_salary, p_hired_at);
    END;

    FUNCTION get_employee_count RETURN INTEGER
    AS
    BEGIN
        RETURN demo.get_employee_count();
    END;
END;
/
```

```text
Create success.
Create success.
```

## 10. View

The view hides the details of the table:

```sql
CREATE VIEW v_employees AS
SELECT id, name, city, salary, hired_at FROM employees;
```

```text
Create success.
```

## 11. Synonym

The synonym gives the table a short name:

```sql
CREATE SYNONYM emp FOR employees;
```

```text
Create success.
```

## 12. Insert and select

Add two employees through the package procedure:

```sql
EXEC emp_api.add_employee('Ivan', 'Moscow', 120000,
                          TO_DATE('2026-10-22', 'YYYY-MM-DD'));
EXEC emp_api.add_employee('Maria', 'Kazan', 135000,
                          TO_DATE('2026-11-01', 'YYYY-MM-DD'));
COMMIT;
```

```text
Execute success.
Execute success.
Commit success.
```

Now select through the synonym, search by name, select through the view and
call the function:

```sql
SELECT * FROM emp;
```

```text
ID  NAME     CITY     SALARY   HIRED_AT
--  -------  -------  -------  -----------
1   Ivan     Moscow   120000   22-OCT-2026
2   Maria    Kazan    135000   01-NOV-2026
2 rows selected.
```

```sql
SELECT id, name FROM emp WHERE name = 'Ivan';
```

```text
ID  NAME
--  ----
1   Ivan
1 row selected.
```

```sql
SELECT name, salary FROM v_employees
WHERE salary >= 100000
ORDER BY name;
```

```text
NAME     SALARY
-------  -------
Ivan     120000
Maria    135000
2 rows selected.
```

```sql
SELECT get_employee_count() FROM DUAL;
```

```text
GET_EMPLOYEE_COUNT()
--------------------
2
1 row selected.
```

End the session:

```sql
exit;
```

Next: [shutting down the container](quick-start.md#5-finishing-work-with-the-container).

[Back to section](README.md) · [Home](../README.md)
