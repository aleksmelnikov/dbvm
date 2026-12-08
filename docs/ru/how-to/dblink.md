[Назад к разделу](README.md) · [На главную](../README.md)

# Database Link

Доступ к объектам удалённой базы через Database Link: включение модуля,
настройка цели в `dblink.conf`, запуск процесса `AltiLinker`, создание ссылки,
чтение и изменение удалённых данных. Пример использует две базы DBVM.

## Содержание

1. [Подготовка](#1-подготовка)
2. [Настройка цели](#2-настройка-цели)
3. [Запуск AltiLinker](#3-запуск-altilinker)
4. [Создание ссылки](#4-создание-ссылки)
5. [Чтение данных](#5-чтение-данных)
6. [Изменение данных](#6-изменение-данных)
7. [Управление ссылками](#7-управление-ссылками)
8. [Диагностика](#8-диагностика)
9. [Ошибки](#9-ошибки)
10. [Ограничения](#10-ограничения)
11. [Связанные документы](#11-связанные-документы)

## 1. Подготовка

Database Link выключен по умолчанию. Включите его в
`$ALTIBASE_HOME/conf/altibase.properties`:

```ini
DBLINK_ENABLE = 1
```

Параметр читается при запуске, поэтому перезапустите сервер:

```bash
server stop
server start
```

Убедитесь, что значение применилось:

```sql
SELECT NAME, VALUE1
FROM V$PROPERTY
WHERE NAME = 'DBLINK_ENABLE';
```

Создайте файл конфигурации из шаблона:

```bash
cp "$ALTIBASE_HOME/conf/dblink.conf.sample" \
   "$ALTIBASE_HOME/conf/dblink.conf"
```

## 2. Настройка цели

`dblink.conf` описывает процесс `AltiLinker` и цели подключения. Включите
линкер и задайте его порт:

```ini
ALTILINKER_ENABLE = 1
ALTILINKER_PORT_NO = 4110
```

Порт `4110` должен быть свободен на сервере. В секции `TARGETS`
опишите удалённую базу:

```ini
TARGETS = (
    (
        NAME           = "target1"
        JDBC_DRIVER    = "/opt/dbvm/altibase_home/lib/Altibase.jar"
        CONNECTION_URL = "jdbc:Altibase://db2.example.com:20300/mydb"
        USER           = "app"
        PASSWORD       = "app"
    )
)
```

| Параметр | Назначение |
|---|---|
| `NAME` | Имя цели для `USING` в `CREATE DATABASE LINK`. |
| `JDBC_DRIVER` | Абсолютный путь к JAR-файлу JDBC-драйвера. |
| `CONNECTION_URL` | JDBC-URL удалённой базы. |
| `USER`, `PASSWORD` | Учётные данные удалённой базы. |

Для драйвера DBVM используется `$ALTIBASE_HOME/lib/Altibase.jar`. Имя базы в
URL (`mydb`) обязательно, но с `DB_NAME` удалённой базы не сверяется. Если
JDBC-драйвер требует явного класса, добавьте `JDBC_DRIVER_CLASS_NAME`.

Файл читается при старте `AltiLinker`, поэтому после правки перезапустите
процесс.

## 3. Запуск AltiLinker

Запустите процесс из сеанса `SYSDBA`:

```sql
ALTER DATABASE LINKER START;
```

Проверьте состояние:

```sql
SELECT STATUS, SESSION_COUNT, REMOTE_SESSION_COUNT,
       JVM_MEMORY_USAGE, START_TIME
FROM V$DBLINK_ALTILINKER_STATUS;
```

Остановка и повторный запуск применяют изменённый `dblink.conf`:

```sql
ALTER DATABASE LINKER STOP;
ALTER DATABASE LINKER START;
```

Если процесс не завершается, используйте `ALTER DATABASE LINKER STOP FORCE`.
Диагностическую информацию о процессе записывает
`ALTER DATABASE LINKER DUMP`.

## 4. Создание ссылки

Пример предполагает, что на обеих базах создан пользователь `app` и таблица
`app.items`. Ссылка создаётся в текущей схеме и указывает на цель из
`dblink.conf`:

```sql
CONNECT sys/manager as sysdba;

GRANT CREATE DATABASE LINK TO app;
GRANT CREATE PUBLIC DATABASE LINK TO app;

CONNECT app/app;

CREATE PRIVATE DATABASE LINK link1
    CONNECT TO app IDENTIFIED BY app
    USING target1;
```

`PRIVATE` делает ссылку доступной владельцу и сеансам `SYSDBA`. `PUBLIC`
открывает её всем пользователям. Для публичной ссылки используйте другое имя:

```sql
CREATE PUBLIC DATABASE LINK link2
    CONNECT TO app IDENTIFIED BY app
    USING target1;
```

`USING` принимает имя цели, а не строку подключения. Учётные данные после
`CONNECT TO` относятся к удалённой базе; они могут отличаться от локальных.

Проверьте, что ссылка зарегистрирована:

```sql
SELECT LINK_NAME, LINK_TYPE, TARGET_NAME, CREATED
FROM SYSTEM_.SYS_DATABASE_LINKS_
WHERE LINK_NAME = 'LINK1';
```

Запрос выполняется пользователем `SYS`: мета-таблица `SYS_DATABASE_LINKS_`
принадлежит системной схеме.

## 5. Чтение данных

Обращение через `@` выполняет SELECT на удалённой базе:

```sql
SELECT id, name
FROM app.items@link1
WHERE id > 10;
```

Через `@` доступны таблицы и представления; оператор должен быть SELECT.
Для произвольного запроса используется `REMOTE_TABLE`:

```sql
SELECT *
FROM REMOTE_TABLE(link1, 'SELECT id, name FROM app.items WHERE id > 10');
```

`REMOTE_TABLE` передаёт текст запроса удалённой базе. Удалённая база
выполняет его под пользователем из `CONNECT TO`.

Убедитесь, что запрос возвращает данные удалённой таблицы, а не локальной:

```sql
SELECT COUNT(*) FROM app.items@link1;
```

## 6. Изменение данных

Операторы DML и DDL на удалённом узле выполняются процедурой
`REMOTE_EXECUTE_IMMEDIATE`:

```sql
EXEC REMOTE_EXECUTE_IMMEDIATE(
    'link1',
    'INSERT INTO app.items VALUES (2, ''remote'')');
```

Первый аргумент — имя ссылки, второй — текст оператора для удалённой базы.
Фиксация изменений определяется параметрами
`DBLINK_GLOBAL_TRANSACTION_LEVEL` и
`DBLINK_REMOTE_STATEMENT_AUTOCOMMIT`. Проверьте результат на удалённой базе
или через ссылку:

```sql
SELECT id, name FROM app.items@link1 WHERE id = 2;
COMMIT;
```

Для изменения схемы используется тот же механизм:

```sql
EXEC REMOTE_EXECUTE_IMMEDIATE(
    'link1',
    'CREATE INDEX idx_items_name ON app.items (name)');
```

Перед выполнением DDL убедитесь, что удалённый пользователь имеет
соответствующие привилегии.

## 7. Управление ссылками

Удаление ссылки:

```sql
DROP PRIVATE DATABASE LINK link1;
DROP PUBLIC DATABASE LINK link1;
```

Тип ссылки в `DROP` должен совпадать с типом при создании. Приватную ссылку
может удалить владелец или `SYS`; публичную — `SYS`/`SYSTEM_` или пользователь
с привилегией `DROP PUBLIC DATABASE LINK`.

Состояние удалённых транзакций и выражений:

```sql
SELECT * FROM V$DBLINK_GLOBAL_TRANSACTION_INFO;
SELECT * FROM V$DBLINK_REMOTE_STATEMENT_INFO;
SELECT * FROM V$DBLINK_REMOTE_TRANSACTION_INFO;
```

Эти представления помогают найти зависшие удалённые выражения и транзакции.
Перед остановкой линкера убедитесь, что незавершённых удалённых транзакций
нет.

## 8. Диагностика

Проверка соединения с целью выполняется через саму ссылку:

```sql
SELECT COUNT(*) FROM app.items@link1;
```

Если запрос завершается ошибкой, проверьте по порядку:

1. `DBLINK_ENABLE` равно `1`.
2. `ALTILINKER_ENABLE` равно `1`, процесс запущен.
3. Порт `ALTILINKER_PORT_NO` свободен и доступен.
4. `JDBC_DRIVER` указывает на существующий JAR.
5. `CONNECTION_URL` содержит правильные хост, порт и имя базы.
6. Учётные данные `USER`/`PASSWORD` действуют на удалённой базе.

Состояние линкера и сеансов:

```sql
SELECT * FROM V$DBLINK_ALTILINKER_STATUS;
SELECT * FROM V$DBLINK_LINKER_SESSION_INFO;
SELECT * FROM V$DBLINK_LINKER_DATA_SESSION_INFO;
```

## 9. Ошибки

| Код | Причина | Действие |
|---|---|---|
| `ERR-C1031` | Database Link выключен. | Включите `DBLINK_ENABLE` и `ALTILINKER_ENABLE`. |
| `ERR-C1005` | Не удалось разобрать `dblink.conf`. | Проверьте синтаксис и кавычки. |
| `ERR-C1006` | Не удалось открыть `dblink.conf`. | Проверьте путь и права доступа. |
| `ERR-C1015` | Ссылка уже существует. | Удалите её или задайте другое имя. |
| `ERR-C1036` | Ссылка не найдена. | Проверьте имя и схему. |

Точные описания кодов — в [справочнике ошибок](../reference/error-codes.md).

## 10. Ограничения

- `DBLINK_ENABLE` читается при запуске сервера; изменение требует перезапуска.
- `dblink.conf` читается при старте `AltiLinker`; после правки перезапустите
  процесс.
- Через `@` выполняется только SELECT; DML и DDL требуют
  `REMOTE_EXECUTE_IMMEDIATE`.
- `REMOTE_TABLE` и `REMOTE_EXECUTE_IMMEDIATE` работают с текстом SQL, поэтому
  привилегии проверяются на удалённой базе.
- Доступность ссылки зависит от сети и порта `ALTILINKER_PORT_NO`; при
  нескольких базах на одном хосте порты должны различаться.
- Правила фиксации удалённых изменений задаются параметрами глобальных
  транзакций; значения по умолчанию описаны в
  [справочнике конфигурации](../reference/configuration.md).

## 11. Связанные документы

- [Ссылки на базы данных](../reference/sql/ddl.md#112-ссылки-на-базы-данных) —
  синтаксис `CREATE`, `DROP` и управление линкером.
- [Конфигурация](../reference/configuration.md) — `DBLINK_*` и параметры
  глобальных транзакций.
- [Словарь данных](../reference/data-dictionary.md) — представления
  `V$DBLINK_*` и `SYS_DATABASE_LINKS_`.
- [Коды ошибок](../reference/error-codes.md) — `ERR-C10xx`.
- [Учебник по Database Link](../tutorials/dblink.md) — сквозной пример с
  контейнерами.

[Назад к разделу](README.md) · [На главную](../README.md)
