[Назад к разделу](README.md) · [На главную](../README.md)

# Разрешение конфликтов репликации

При репликации получатель применяет изменения к своим таблицам. Конфликт
возникает, если вставляемая строка уже существует, обновляемая строка изменена
локально или её before-image не совпадает с ожидаемым. DBVM поддерживает три
схемы разрешения конфликтов.

| Схема | Как задаётся | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| Пользовательская | Параметры `REPLICATION_INSERT_REPLACE` и `REPLICATION_UPDATE_REPLACE` на получателе | `0` — конфликт; `1` — delete + insert | `0` — проверка before-image; `1` — перезапись по первичному ключу | Конфликт |
| Master-slave | `AS MASTER` или `AS SLAVE` в `CREATE REPLICATION` на обоих серверах | `CHECK` для `AS MASTER`, `FORCE` для `AS SLAVE` | `CHECK` для `AS MASTER`, `FORCE` для `AS SLAVE` | `CHECK` или `FORCE` |
| Timestamp | Столбец `TIMESTAMP` в таблице и `REPLICATION_TIMESTAMP_RESOLUTION=1` | Сравнение метки after-image с локальной | Сравнение метки after-image с локальной | Не разрешается |

Политика `AS MASTER`/`AS SLAVE` и параметры замены задаются на объект
репликации и действуют на все его таблицы, включая `DELETE`. Timestamp-схема
включается для отдельной таблицы со столбцом `TIMESTAMP` и имеет приоритет для
её `INSERT` и `UPDATE`. Разные объекты нужны, если разным таблицам нужны разные
политики объекта или разные удалённые серверы; для последних включите
`REPLICATION_ALLOW_DUPLICATE_HOSTS=1`.

Для таблицы со столбцом `TIMESTAMP` при `REPLICATION_TIMESTAMP_RESOLUTION=1`
действует timestamp-схема. Для `INSERT` и `UPDATE` параметры
`REPLICATION_INSERT_REPLACE`, `REPLICATION_UPDATE_REPLACE` и политика
`AS MASTER`/`AS SLAVE` в такой таблице не применяются. `DELETE` по-прежнему
обрабатывается по политике `AS MASTER`/`AS SLAVE`, если она задана.

## 1. Подготовка

Пример использует серверы A (`192.0.2.10`) и B (`192.0.2.11`). Адреса
`192.0.2.0/24` зарезервированы для документации; замените их на реальные.
Порт репликации на обоих серверах — `35001`.

Проверьте порт:

```sql
SELECT NAME, VALUE1 FROM V$PROPERTY WHERE NAME = 'REPLICATION_PORT_NO';
```

Если значение равно `0`, репликация отключена. Задайте
`REPLICATION_PORT_NO` в `altibase.properties` и перезапустите сервер.

Создайте пользователя и таблицы на обоих серверах:

```sql
-- пользователь SYS
CREATE USER app IDENTIFIED BY app
    DEFAULT TABLESPACE SYS_TBS_DISK_DATA;

CONNECT app/app;

CREATE TABLE items_replace (
    id   INTEGER PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    qty  INTEGER
);

CREATE TABLE items_ms (
    id   INTEGER PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    qty  INTEGER
);

CREATE TABLE items_ts (
    id         INTEGER PRIMARY KEY,
    name       VARCHAR(50) NOT NULL,
    qty        INTEGER,
    updated_at TIMESTAMP
);

INSERT INTO items_replace VALUES (1, 'widget', 10);
INSERT INTO items_ms      VALUES (1, 'widget', 10);
INSERT INTO items_ts
    VALUES (1, 'widget', 10, BYTE'0000000100000001');
INSERT INTO items_ts
    VALUES (2, 'gear', 5, BYTE'0000000200000002');
COMMIT;
```

Таблицы должны иметь первичный ключ. В примере `DDL_REPLICATE` не включён,
поэтому DDL не передаётся и таблицы создаются на обоих серверах заранее. Явные
значения `BYTE(8)` для `TIMESTAMP` нужны только для воспроизводимости примеров;
обычно метку генерирует сервер.
Команды репликации в следующих разделах выполняются от имени `SYS`.

## 2. Пользовательская схема

Схема действует, если в `CREATE REPLICATION` нет `AS MASTER` или `AS SLAVE`.
На получателе B включите замену:

```sql
ALTER SYSTEM SET REPLICATION_INSERT_REPLACE = 1;
ALTER SYSTEM SET REPLICATION_UPDATE_REPLACE = 1;
```

Если `ALTER SYSTEM SET` недоступен, добавьте эти параметры в
`altibase.properties` и перезапустите сервер.

Создайте объект репликации на обоих серверах:

```sql
-- сервер A
CREATE REPLICATION rep_conflict
    WITH '192.0.2.11', 35001
    FROM app.items_replace TO app.items_replace;

-- сервер B
CREATE REPLICATION rep_conflict
    WITH '192.0.2.10', 35001
    FROM app.items_replace TO app.items_replace;
```

Запустите отправитель на сервере A:

```sql
ALTER REPLICATION rep_conflict START;
```

Проверьте состояние объекта:

```sql
SELECT REPLICATION_NAME, CONFLICT_RESOLUTION, IS_STARTED
FROM SYSTEM_.SYS_REPLICATIONS_
WHERE REPLICATION_NAME = 'REP_CONFLICT';
```

У пользовательской схемы `CONFLICT_RESOLUTION` равно `0`. На сервере A после
запуска `IS_STARTED` равно `1`; на сервере B значение остаётся `0`, но
получатель принимает изменения при подключении отправителя.

Проверьте замену при конфликте `INSERT`. Сначала создайте на B локальную
строку, которой нет на A:

```sql
-- сервер B
INSERT INTO app.items_replace VALUES (2, 'local', 5);
COMMIT;
```

Затем вставьте строку с тем же ключом на A:

```sql
-- сервер A
INSERT INTO app.items_replace VALUES (2, 'remote', 7);
COMMIT;
```

На B строка `id=2` станет `remote` с `qty=7`: получатель удалил локальную
строку и вставил новую.

Проверьте замену при конфликте `UPDATE`. Измените строку на B локально, чтобы
before-image не совпадал:

```sql
-- сервер B
UPDATE app.items_replace SET qty = 99 WHERE id = 2;
COMMIT;
```

Затем обновите строку на A; before-image на A по-прежнему равен `7`:

```sql
-- сервер A
UPDATE app.items_replace SET qty = 30 WHERE id = 2;
COMMIT;
```

На B значение станет `30`, хотя локальное before-image было `99`.

При `REPLICATION_INSERT_REPLACE=0` или `REPLICATION_UPDATE_REPLACE=0` конфликт
записывается в `altibase_rp.log`, а строка на получателе не меняется.

## 3. Master-slave

Политика задаётся на обоих серверах и должна быть противоположной: `AS MASTER`
на одной стороне и `AS SLAVE` на другой. Остановите и удалите объект
предыдущего варианта:

```sql
-- сервер A
ALTER REPLICATION rep_conflict STOP;
DROP REPLICATION rep_conflict;

-- сервер B (объект не запускался)
DROP REPLICATION rep_conflict;
```

Создайте объект с политиками:

```sql
-- сервер A — мастер
CREATE REPLICATION rep_conflict AS MASTER
    WITH '192.0.2.11', 35001
    FROM app.items_ms TO app.items_ms;

-- сервер B — slave
CREATE REPLICATION rep_conflict AS SLAVE
    WITH '192.0.2.10', 35001
    FROM app.items_ms TO app.items_ms;
```

Запустите отправитель на A:

```sql
ALTER REPLICATION rep_conflict START;
```

Проверьте политики:

```sql
SELECT REPLICATION_NAME, CONFLICT_RESOLUTION
FROM SYSTEM_.SYS_REPLICATIONS_
WHERE REPLICATION_NAME = 'REP_CONFLICT';
```

На мастере `CONFLICT_RESOLUTION` равно `1`, на slave — `2`.

Проверьте принудительное применение. Создайте на B локальную строку с ключом,
которого нет на A:

```sql
-- сервер B
INSERT INTO app.items_ms VALUES (2, 'local', 5);
COMMIT;
```

Вставьте строку с тем же ключом на A:

```sql
-- сервер A
INSERT INTO app.items_ms VALUES (2, 'remote', 7);
COMMIT;
```

Получатель B работает как `AS SLAVE`, поэтому применяет изменение
принудительно (`FORCE`): строка `id=2` станет `remote` с `qty=7`.

Проверьте `UPDATE` с несовпадающим before-image:

```sql
-- сервер B
UPDATE app.items_ms SET qty = 99 WHERE id = 2;
COMMIT;

-- сервер A
UPDATE app.items_ms SET qty = 30 WHERE id = 2;
COMMIT;
```

На B значение снова станет `30`. Если бы получатель был `AS MASTER`, он
выполнил бы проверку (`CHECK`), оставил `99` и записал конфликт в
`altibase_rp.log`.

Если задать одинаковые политики или указать политику только на одной стороне,
рукопожатие завершится ошибкой.

## 4. Timestamp-схема

Схема включается для таблицы со столбцом `TIMESTAMP`, если
`REPLICATION_TIMESTAMP_RESOLUTION=1`. Это значение по умолчанию; проверьте его:

```sql
SELECT NAME, VALUE1 FROM V$PROPERTY
WHERE NAME = 'REPLICATION_TIMESTAMP_RESOLUTION';
```

Если значение равно `0`, установите `1` и перезапустите репликацию: параметр
читается при построении метаданных получателя.

Остановите и удалите объект предыдущего варианта:

```sql
-- сервер A
ALTER REPLICATION rep_conflict STOP;
DROP REPLICATION rep_conflict;

-- сервер B (объект не запускался)
DROP REPLICATION rep_conflict;
```

Создайте объект без `AS MASTER` и `AS SLAVE`:

```sql
-- сервер A
CREATE REPLICATION rep_conflict
    WITH '192.0.2.11', 35001
    FROM app.items_ts TO app.items_ts;

-- сервер B
CREATE REPLICATION rep_conflict
    WITH '192.0.2.10', 35001
    FROM app.items_ts TO app.items_ts;
```

Запустите отправитель на A:

```sql
ALTER REPLICATION rep_conflict START;
```

Создайте на B локальные строки `id=3` и `id=4` с меткой `05`:

```sql
-- сервер B
INSERT INTO app.items_ts
    VALUES (3, 'local-old', 5, BYTE'0000000500000005');
INSERT INTO app.items_ts
    VALUES (4, 'local-new', 5, BYTE'0000000500000005');
COMMIT;
```

Вставьте на A те же ключи: для `id=3` более старую метку `04`, для `id=4` более
новую `06`:

```sql
-- сервер A
INSERT INTO app.items_ts
    VALUES (3, 'remote-old', 7, BYTE'0000000400000004');
INSERT INTO app.items_ts
    VALUES (4, 'remote-new', 7, BYTE'0000000600000006');
COMMIT;
```

На B строка `id=3` останется `local-old`: метка `04` меньше локальной `05`.
Строка `id=4` станет `remote-new`: метка `06` больше локальной `05`.

Проверьте `UPDATE`. На A присвойте строке `id=1` метку `04`, затем метку `02`:

```sql
-- сервер A
UPDATE app.items_ts
   SET qty = 30, updated_at = BYTE'0000000400000004'
 WHERE id = 1;
COMMIT;

UPDATE app.items_ts
   SET qty = 40, updated_at = BYTE'0000000200000002'
 WHERE id = 1;
COMMIT;
```

На B применится первое изменение: метка `04` больше локальной `01`. Второе
изменение с меткой `02` старее текущей `04` и не применится; на B останется
`qty=30`.

Правило сравнения: если метка after-image больше или равна локальной, изменение
применяется. Если метка меньше, `INSERT` пропускается, а `UPDATE` фиксирует
конфликт. `DELETE` timestamp-схемой не разрешается.

## 5. Проверка

Состояние объектов:

```sql
SELECT REPLICATION_NAME, CONFLICT_RESOLUTION, ROLE, IS_STARTED
FROM SYSTEM_.SYS_REPLICATIONS_;
```

`CONFLICT_RESOLUTION`: `0` — пользовательская схема, `1` — `AS MASTER`,
`2` — `AS SLAVE`. `ROLE` равно `0` для обычной репликации.

Состояние отправителя и получателя:

```sql
SELECT * FROM V$REPSENDER;
SELECT * FROM V$REPRECEIVER;
```

Конфликты записываются в `altibase_rp.log`. Для поиска и устранения расхождений
используется утилита `altiComp`.

## 6. Ограничения

- LOB-столбцы не участвуют в разрешении конфликтов: для них не задаётся ключ и
  не сравнивается before-image.
- Пользовательская и timestamp-схемы не разрешают конфликты `DELETE`.
  Master-slave с `AS SLAVE` применяет удаление принудительно.
- Объектная политика `AS MASTER`/`AS SLAVE` и параметры замены действуют на все
  таблицы объекта. Timestamp-схема включается для таблицы со столбцом
  `TIMESTAMP` и имеет приоритет для её `INSERT`/`UPDATE`. Разные объекты нужны
  для разных объектных политик или разных удалённых серверов
  (`REPLICATION_ALLOW_DUPLICATE_HOSTS=1`).
- Timestamp-схема имеет приоритет над `AS MASTER`/`AS SLAVE` и параметрами
  замены для `INSERT` и `UPDATE`. Чтобы вернуться к обычной схеме, установите
  `REPLICATION_TIMESTAMP_RESOLUTION=0` и перезапустите репликацию либо
  используйте таблицу без столбца `TIMESTAMP`.
- Время на серверах должно быть согласовано: метки `TIMESTAMP` сравниваются
  между узлами.
- В примере `DDL_REPLICATE` не включён, поэтому DDL не передаётся и изменения
  структуры таблиц выполняются на обоих серверах отдельно. При включённой
  опции `DDL_REPLICATE` изменения структуры реплицируются.

[Назад к разделу](README.md) · [На главную](../README.md)
