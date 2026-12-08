[Назад к разделу](README.md) · [На главную](../README.md)

# Первые запросы

Продолжение примера с сотрудниками: фильтрация, сортировка, группировка,
агрегатные функции, соединение таблиц и подзапрос. Все запросы выполняются
в контейнере из [быстрого старта](quick-start.md).

## Содержание

1. [Запуск контейнера](#1-запуск-контейнера)
2. [Таблицы для примера](#2-таблицы-для-примера)
3. [Простые запросы](#3-простые-запросы)
4. [Группировка и агрегаты](#4-группировка-и-агрегаты)
5. [Соединение таблиц](#5-соединение-таблиц)
6. [Подзапрос](#6-подзапрос)
7. [Завершение](#7-завершение)

## 1. Запуск контейнера

Используем режим `isql`, чтобы сразу получить приглашение клиента:

```bash
docker run --name dbvm-queries -it --rm -e MODE=isql -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

Флаги команды:

- `run` — создание и запуск контейнера;
- `--name dbvm-queries` — имя контейнера;
- `-it` — интерактивный режим с терминалом;
- `--rm` — удаление контейнера при выходе;
- `-e MODE=isql` — после запуска БД автоматически открывается клиент;
- `-u altibase` — пользователь внутри контейнера;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — имя образа.

> **Внимание:** флаг `--rm` удаляет контейнер при выходе, а вместе с ним —
> данные, созданные внутри контейнера. Для демонстрации это допустимо; если
> данные нужно сохранить, запускайте контейнер без `--rm`.

## 2. Таблицы для примера

Создадим справочник департаментов и сотрудников, распределённых по департаментам.
Команды вводятся в уже открытом приглашении `iSQL>`:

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

Для соединения с департаментами создадим индекс:

```sql
CREATE INDEX emp_dept_idx ON employees(dept_id);
```

```text
Create success.
```

Проверим результат:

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

## 3. Простые запросы

Выберём сотрудников с зарплатой не ниже 120000 и отсортируем их по имени:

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

## 4. Группировка и агрегаты

`GROUP BY` объединяет строки по департаменту, а `COUNT` и `AVG` считают количество
и среднюю зарплату. Псевдонимы задаются через `AS`:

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

## 5. Соединение таблиц

Соединим сотрудников с департаментами по `dept_id`; для поиска используется индекс
`emp_dept_idx`:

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

## 6. Подзапрос

Найдём сотрудников, чья зарплата выше средней по всей таблице:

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

## 7. Завершение

Завершите сеанс:

```sql
exit;
```

Дальше — [завершение работы с контейнером](quick-start.md#5-завершение-работы-с-контейнером).

[Назад к разделу](README.md) · [На главную](../README.md)
