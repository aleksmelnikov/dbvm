[Назад к разделу](README.md) · [На главную](../README.md)

# Работа в isql

`isql` — основной инструмент работы с БД. Он выполняет функции командного
процессора, создания и удаления БД, администрирования и восстановления.

В этом уроке рассматривается только **командный процессор**: подключение к БД,
запросы и команды isql, настройка вывода, переменные, история, работа со
скриптами и файлами. Создание и удаление БД, администрирование и восстановление
описаны в справочниках `reference/sql/ddl.md`, `reference/utilities/isql.md` и
в разделе `how-to/`.

Пример выполняется в контейнере из [быстрого старта](quick-start.md).

## Содержание

1. [Запуск контейнера](#1-запуск-контейнера)
2. [Справка по запуску](#2-справка-по-запуску)
3. [Подключение](#3-подключение)
4. [Справка по командам](#4-справка-по-командам)
5. [Таблица для примеров](#5-таблица-для-примеров)
6. [Метаданные](#6-метаданные)
7. [Форматирование вывода](#7-форматирование-вывода)
8. [Переменные сеанса](#8-переменные-сеанса)
9. [История и повтор команд](#9-история-и-повтор-команд)
10. [Сохранение вывода в файл](#10-сохранение-вывода-в-файл)
11. [Скрипты](#11-скрипты)
12. [Завершение работы](#12-завершение-работы)

## 1. Запуск контейнера

Нам понадобится оболочка ОС внутри контейнера, поэтому используем режим `shell`:

```bash
docker run --name dbvm-isql -it --rm -e MODE=shell -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

Флаги команды:

- `run` — создание и запуск контейнера;
- `--name dbvm-isql` — имя контейнера;
- `-it` — интерактивный режим с терминалом;
- `--rm` — удаление контейнера при выходе;
- `-e MODE=shell` — после запуска БД открывается оболочка ОС; значение
  регистрочувствительно;
- `-u altibase` — пользователь внутри контейнера;
- последний аргумент — имя образа.

> **Внимание:** флаг `--rm` удаляет контейнер при выходе, а вместе с ним —
> данные, созданные внутри контейнера. Для демонстрации это допустимо; если
> данные нужно сохранить, запускайте контейнер без `--rm`.

## 2. Справка по запуску

Ключ `-h` выводит справку по параметрам запуска, не подключаясь к БД:

```bash
isql -h
```

```text
=====================================================================
                         ISQL HELP Screen
=====================================================================
  Usage   : isql [-h]
                 [-s server_name]
                 [-port port_no]
                 ( [-u user_name] [-p password] | [/NOLOG] )
                 ...
            -h  : This screen
            -s  : Specify server name to connect
```

Полный перечень параметров — в [справочнике](../reference/utilities/isql.md).

## 3. Подключение

В приглашении оболочки подключимся к локальной БД пользователем `SYS`:

```bash
isql -s localhost -u sys -p manager
```

Параметры команды:

- `-s localhost` — имя или IP-адрес сервера; `localhost` — сервер внутри
  контейнера;
- `-u sys` — имя пользователя БД;
- `-p manager` — пароль пользователя.

```text
Altibase CE Client Query utility.
Release Version 7.3.0.0.0
ISQL_CONNECTION = TCP, SERVER = localhost, PORT_NO = 20300
iSQL>
```

Дальнейшие команды вводятся в приглашении `iSQL>`, а не в оболочке ОС.

## 4. Справка по командам

Команда `HELP INDEX;` показывает список команд isql:

```sql
HELP INDEX;
```

```text
/               EXIT            PREFETCHROWS
@               EXPLAINPLAN     QUERYLOGGING
ALTER           FEEDBACK        QUIT
ASYNCPREFETCH   FOREIGNKEYS     ROLLBACK
AUTOCOMMIT      FULLNAME        SAVE
...
```

Сеанс завершается командами `EXIT;`, `QUIT;` или `EXIT` без точки с запятой —
допустимы все варианты.

## 5. Таблица для примеров

Создадим небольшую таблицу и добавим две строки — она понадобится в следующих
разделах:

```sql
CREATE TABLE isql_demo (id INTEGER, name VARCHAR(20));
INSERT INTO isql_demo VALUES (1, 'alpha');
INSERT INTO isql_demo VALUES (2, 'beta');
COMMIT;
```

```text
Create success.
1 row inserted.
1 row inserted.
Commit success.
```

Выполнение запроса завершается точкой с запятой:

```sql
SELECT * FROM isql_demo;
```

```text
ID          NAME
---------------
1           alpha
2           beta
2 rows selected.
```

Точно так же можно запросить представление производительности:

```sql
SELECT PRODUCT_VERSION FROM V$VERSION;
```

```text
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

## 6. Метаданные

Команда `DESC` показывает столбцы таблицы и параметры её хранения:

```sql
DESC isql_demo;
```

```text
[ TABLESPACE : SYS_TBS_MEM_DATA ]
[ ATTRIBUTE ]
------------------------------------------------------------------------------
NAME                                     TYPE                        IS NULL
------------------------------------------------------------------------------
ID                                       INTEGER         FIXED
NAME                                     VARCHAR(20)     FIXED
ISQL_DEMO has no index
ISQL_DEMO has no primary key
```

Список объектов текущей базы даёт `TAB`:

```sql
SELECT * FROM TAB;
```

```text
USER NAME    TABLE NAME      TYPE
-----------  --------------  ------------
SYSTEM_      DBA_USERS_      SYSTEM TABLE
SYSTEM_      SYS_AUDIT_      SYSTEM TABLE
SYS          ISQL_DEMO       TABLE
...
```

Представления производительности перечисляет `V$TAB`:

```sql
SELECT * FROM V$TAB;
```

```text
TABLE NAME          TYPE
------------------  ----------------
V$ACCESS_LIST       PERFORMANCE VIEW
V$ALLCOLUMN         PERFORMANCE VIEW
V$ARCHIVE           PERFORMANCE VIEW
...
V$XID               PERFORMANCE VIEW
```

## 7. Форматирование вывода

Команда `SET VERTICAL ON` выводит каждое поле строки отдельной строкой:

```sql
SET VERTICAL ON;
SELECT * FROM V$VERSION;
SET VERTICAL OFF;
```

```text
PRODUCT_VERSION         : 7.3.0.0.0
PKG_BUILD_PLATFORM_INFO : <платформа сборки>
PRODUCT_TIME            : <дата сборки>
SM_VERSION              : 7.3.0
META_VERSION            : 9.5.1
PROTOCOL_VERSION        : 7.1.8
REPL_PROTOCOL_VERSION   : 7.4.8

1 row selected.
```

Платформа и дата сборки зависят от конкретной сборки DBVM.

`SET FEEDBACK OFF` убирает строку с числом строк:

```sql
SET FEEDBACK OFF;
SELECT * FROM isql_demo;
SET FEEDBACK ON;
```

```text
ID          NAME
---------------
1           alpha
2           beta
```

`SET TIMING ON` добавляет время выполнения:

```sql
SET TIMING ON;
SELECT * FROM isql_demo;
SET TIMING OFF;
```

```text
ID          NAME
---------------
1           alpha
2           beta
2 rows selected.
elapsed time : 0.00
```

`SET HEADING OFF` убирает заголовки столбцов:

```sql
SET HEADING OFF;
SELECT * FROM isql_demo;
SET HEADING ON;
```

```text
1           alpha
2           beta
2 rows selected.
```

## 8. Переменные сеанса

Переменная объявляется командой `VAR`, значение присваивается через `EXECUTE`,
а `PRINT` показывает результат:

```sql
VAR v VARCHAR(20);
EXECUTE :v := 'DBVM';
PRINT V;
```

```text
Execute success.
NAME                 TYPE                 VALUE
-------------------------------------------------------
V                    VARCHAR(20)          DBVM
```

## 9. История и повтор команд

`HISTORY` показывает номера и текст выполненных команд:

```sql
HISTORY;
```

```text
5  : SELECT * FROM isql_demo;
6  : SELECT PRODUCT_VERSION FROM V$VERSION;
10 : SET VERTICAL ON;
11 : SELECT * FROM V$VERSION;
...
```

Косая черта повторяет последнюю команду:

```sql
SELECT PRODUCT_VERSION FROM V$VERSION;
/
```

```text
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

## 10. Сохранение вывода в файл

`SPOOL` записывает всё, что появится в сеансе, до команды `SPOOL OFF`:

```sql
SPOOL /tmp/version.txt;
SELECT PRODUCT_VERSION FROM V$VERSION;
SPOOL OFF;
```

```text
Spool start. [/tmp/version.txt]
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
Spool Stop
```

Посмотрим файл, не выходя из сеанса. Команда `!` передаёт всё, что после неё,
оболочке контейнера:

```text
!cat /tmp/version.txt
```

```text
iSQL> SELECT PRODUCT_VERSION FROM V$VERSION;
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
iSQL> SPOOL OFF;
```

## 11. Скрипты

Сохраним последнюю команду в файл и выполним её из сеанса командой `START`:

```sql
SELECT PRODUCT_VERSION FROM V$VERSION;
SAVE /tmp/version.sql;
START /tmp/version.sql;
```

```text
iSQL> SELECT PRODUCT_VERSION FROM V$VERSION;
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
iSQL> SAVE /tmp/version.sql;
Save completed.
iSQL> START /tmp/version.sql;
iSQL> SELECT PRODUCT_VERSION FROM V$VERSION;
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

`SAVE` записывает в файл последнюю команду, `START` выполняет файл: в логе видно,
что после `START` та же команда печатается с приглашением. Посмотрим, что
оказалось в файле:

```text
!cat /tmp/version.sql
```

```text
SELECT PRODUCT_VERSION FROM V$VERSION;
```

Завершим сеанс и выполним тот же скрипт из оболочки, записав результат в файл:

```sql
exit;
```

```bash
isql -s localhost -u sys -p manager -f /tmp/version.sql -o /tmp/version.out
cat /tmp/version.out
```

```text
ISQL_CONNECTION = TCP, SERVER = localhost, PORT_NO = 20300
iSQL> SELECT PRODUCT_VERSION FROM V$VERSION;
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

## 12. Завершение работы

Выйдите из оболочки контейнера:

```bash
exit
```

Дальше — [завершение работы с контейнером](quick-start.md#5-завершение-работы-с-контейнером).

[Назад к разделу](README.md) · [На главную](../README.md)
