[Назад к разделу](README.md) · [На главную](../README.md)

# Первая база

Создание небольшого набора объектов в БД, которую мы запустили в
[быстром старте](quick-start.md): табличное пространство, пользователь,
таблица, последовательность, триггер, индекс, процедура, функция, пакет,
представление и синоним. В конце объекты используются в четырёх отдельных
выборках: через синоним, поиск по имени, через представление и вызов функции.

Продолжаем работать в том же контейнере. Если сеанс `iSQL>` уже закрыт,
вернитесь к быстрому старту и запустите контейнер снова.

Все команды урока выполняются в приглашении `iSQL>`. Ниже — первые слова
используемых команд:

- `CREATE`
- `GRANT`
- `CONNECT`
- `EXEC`
- `COMMIT`
- `SELECT`
- `exit`

## Содержание

1. [Табличное пространство](#1-табличное-пространство)
2. [Пользователь и роль](#2-пользователь-и-роль)
3. [Таблица](#3-таблица)
4. [Последовательность](#4-последовательность)
5. [Триггер](#5-триггер)
6. [Индекс](#6-индекс)
7. [Процедура](#7-процедура)
8. [Функция](#8-функция)
9. [Пакет](#9-пакет)
10. [Представление](#10-представление)
11. [Синоним](#11-синоним)
12. [Вставка и выборка](#12-вставка-и-выборка)

## 1. Табличное пространство

Создадим отдельное пространство, где будут лежать объекты урока:

```sql
CREATE MEMORY DATA TABLESPACE demo_tbs SIZE 16M;
```

```text
Create success.
```

## 2. Пользователь и роль

Роль объединит привилегии, а пользователь `demo` станет владельцем объектов:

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

Подключимся созданным пользователем:

```sql
CONNECT demo/demo;
```

```text
Connect success.
```

## 3. Таблица

В таблице `employees` — четыре типа данных: `INTEGER`, `VARCHAR`, `NUMERIC`
и `DATE`.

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

## 4. Последовательность

Последовательность будет выдавать значения для `id`:

```sql
CREATE SEQUENCE emp_seq START WITH 1 INCREMENT BY 1;
```

```text
Create success.
```

## 5. Триггер

Триггер подставит следующее значение `emp_seq.NEXTVAL` в `id` перед вставкой, поэтому
`id` не нужно указывать в `INSERT`:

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

## 6. Индекс

Индекс по имени используется для поиска сотрудников:

```sql
CREATE INDEX emp_name_idx ON employees(name);
```

```text
Create success.
```

## 7. Процедура

Процедура добавляет сотрудника:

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

## 8. Функция

Функция возвращает количество сотрудников:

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

## 9. Пакет

Пакет объединяет процедуру и функцию в один интерфейс:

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

## 10. Представление

Представление скрывает служебные детали таблицы:

```sql
CREATE VIEW v_employees AS
SELECT id, name, city, salary, hired_at FROM employees;
```

```text
Create success.
```

## 11. Синоним

Синоним даёт таблице короткое имя:

```sql
CREATE SYNONYM emp FOR employees;
```

```text
Create success.
```

## 12. Вставка и выборка

Добавим двух сотрудников через процедуру пакета:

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

Теперь выборка через синоним, поиск по имени, выборка через представление
и вызов функции:

```sql
SELECT * FROM emp;
```

```text
ID  NAME      CITY      SALARY   HIRED_AT
--  --------  --------  -------  -----------
1   Ivan      Moscow    120000   22-OCT-2026
2   Maria     Kazan     135000   01-NOV-2026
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
NAME      SALARY
--------  -------
Ivan      120000
Maria     135000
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

Завершите сеанс:

```sql
exit;
```

Дальше — [завершение работы с контейнером](quick-start.md#5-завершение-работы-с-контейнером).

[Назад к разделу](README.md) · [На главную](../README.md)
