[Назад к разделу](README.md) · [На главную](../README.md)

# Мониторинг

Что и как проверять на работающем сервере: сеансы и запросы, блокировки,
ожидания, память, табличные пространства, репликация. Источники данных —
системные представления `V$`, журналы сервера и утилита `altiMon`.

## Содержание

1. [Общее состояние](#1-общее-состояние)
2. [Сеансы и запросы](#2-сеансы-и-запросы)
3. [Блокировки](#3-блокировки)
4. [Ожидания](#4-ожидания)
5. [Память](#5-память)
6. [Табличные пространства](#6-табличные-пространства)
7. [Репликация](#7-репликация)
8. [Журналы сервера](#8-журналы-сервера)
9. [altiMon](#9-altimon)
10. [Регулярная проверка](#10-регулярная-проверка)
11. [Ограничения](#11-ограничения)
12. [Связанные документы](#12-связанные-документы)

## 1. Общее состояние

Фаза запуска и время работы:

```sql
SELECT STARTUP_PHASE, WORKING_TIME_SEC
FROM V$INSTANCE;
```

Работающий сервер находится в фазе `SERVICE`. `WORKING_TIME_SEC` — число
секунд с момента запуска.

Версия продукта и протокола:

```sql
SELECT PRODUCT_VERSION, PROTOCOL_VERSION
FROM V$VERSION;
```

Для читаемого вывода в isql задайте ширину строк и столбцов:

```sql
SET LINESIZE 200;
SET COLSIZE 60;
```

## 2. Сеансы и запросы

Список клиентских сеансов:

```sql
SELECT ID, DB_USERNAME, SESSION_STATE, COMM_NAME,
       CLIENT_PID, LOGIN_TIME
FROM V$SESSION
ORDER BY ID;
```

`ID` — идентификатор сеанса. Он же используется для принудительного закрытия:

```sql
ALTER DATABASE mydb SESSION CLOSE 42;
```

Текущий запрос сеанса:

```sql
SELECT S.ID, S.DB_USERNAME,
       ST.EXECUTE_STATE, ST.EXECUTE_TIME,
       SUBSTR(ST.QUERY, 1, 200) AS QUERY_TEXT
FROM V$SESSION S
JOIN V$STATEMENT ST ON ST.ID = S.CURRENT_STMT_ID
ORDER BY ST.EXECUTE_TIME DESC;
```

`V$STATEMENT` хранит сведения о последнем выражении каждого сеанса.
`EXECUTE_TIME` — время выполнения в микросекундах. Для поиска длительных
запросов сортируйте по этому столбцу и проверяйте `QUERY_START_TIME`.

Тексты выражений, находящихся в кэше планов:

```sql
SELECT SQL_TEXT_ID, SQL_TEXT, CHILD_PCO_COUNT
FROM V$SQL_PLAN_CACHE_SQLTEXT
ORDER BY SQL_TEXT_ID;
```

## 3. Блокировки

Ожидания между транзакциями:

```sql
SELECT W.TRANS_ID, WT.SESSION_ID AS WAITING_SID,
       W.WAIT_FOR_TRANS_ID, HT.SESSION_ID AS BLOCKING_SID
FROM V$LOCK_WAIT W
JOIN V$TRANSACTION WT ON WT.ID = W.TRANS_ID
JOIN V$TRANSACTION HT ON HT.ID = W.WAIT_FOR_TRANS_ID;
```

Запросы, удерживающие блокировки или ожидающие их:

```sql
SELECT SESSION_ID, LOCK_ITEM_TYPE, IS_GRANT,
       SUBSTR(QUERY, 1, 120) AS QUERY_TEXT
FROM V$LOCK_STATEMENT
ORDER BY SESSION_ID;
```

`IS_GRANT=1` означает, что блокировка выдана; `0` — что сеанс её ожидает.
Если ожидание превышает допустимое время, сервер возвращает `ERR-11075`.
Долгую транзакцию можно завершить, закрыв её сеанс:

```sql
ALTER DATABASE mydb SESSION CLOSE 42;
```

> **Внимание:** закрытие сеанса откатывает его незавершённую транзакцию.
> Убедитесь, что сеанс действительно мешает работе.

## 4. Ожидания

Суммарные ожидания с момента запуска:

```sql
SELECT EVENT, TOTAL_WAITS, TOTAL_TIMEOUTS, TIME_WAITED
FROM V$SYSTEM_EVENT
WHERE TOTAL_WAITS > 0
ORDER BY TIME_WAITED DESC;
```

Ожидания текущих сеансов:

```sql
SELECT SID, EVENT, WAIT_CLASS, WAIT_TIME
FROM V$SESSION_WAIT
ORDER BY WAIT_TIME DESC;
```

Рост `TIME_WAITED` по событию `enq: TX - row lock contention, data row`
указывает на конкуренцию за строки, а рост `enq: TX - allocate TXSEG entry` —
на нехватку записей сегмента транзакций. Ожидания ввода-вывода
(`db file single page read`, `db file single page write`) анализируются вместе
с `V$FILESTAT` и `V$BUFFPOOL_STAT`.

## 5. Память

Использование памяти по категориям:

```sql
SELECT NAME, ALLOC_SIZE, ALLOC_COUNT, MAX_TOTAL_SIZE
FROM V$MEMSTAT
ORDER BY ALLOC_SIZE DESC;
```

`ALLOC_SIZE` — текущий объём, `MAX_TOTAL_SIZE` — максимум с момента запуска.
Рост категории `Temp_Memory` во время сортировок и хеширования означает, что
запросы не помещаются в отведённые области.

Свободные страницы memory-табличных пространств:

```sql
SELECT SPACE_NAME, CURRENT_SIZE,
       ALLOC_PAGE_COUNT, FREE_PAGE_COUNT
FROM V$MEM_TABLESPACES;
```

Если `FREE_PAGE_COUNT` близко к нулю, memory-пространство исчерпано.
Увеличьте его размер или освободите данные.

Эффективность буферного пула:

```sql
SELECT POOL_SIZE, PAGE_SIZE, HIT_RATIO,
       GET_PAGES, READ_PAGES
FROM V$BUFFPOOL_STAT;
```

Низкий `HIT_RATIO` при большом `READ_PAGES` означает, что рабочий набор не
помещается в буферный пул.

## 6. Табличные пространства

Список пространств и их состояние:

```sql
SELECT ID, NAME, TYPE, STATE
FROM V$TABLESPACES
ORDER BY ID;
```

Файлы данных, текущий и максимальный размер:

```sql
SELECT NAME, SPACEID, CURRSIZE, MAXSIZE, AUTOEXTEND
FROM V$DATAFILES
ORDER BY SPACEID, ID;
```

При `AUTOEXTEND=1` файл растёт до `MAXSIZE`; при исчерпании предела требуется
добавить файл или увеличить `MAXSIZE`. Для disk-пространств свободное место
оценивается по `CURRSIZE`, `MAXSIZE` и состоянию файлов; для memory-пространств
используйте `FREE_PAGE_COUNT` из `V$MEM_TABLESPACES`.

## 7. Репликация

Состояние отправителя:

```sql
SELECT REP_NAME, STATUS, XSN, COMMIT_XSN,
       SENDER_IP, PEER_IP, NET_ERROR_FLAG
FROM V$REPSENDER;
```

Состояние получателя и счётчики ошибок применения:

```sql
SELECT REP_NAME, APPLY_XSN,
       INSERT_FAILURE_COUNT, UPDATE_FAILURE_COUNT,
       DELETE_FAILURE_COUNT
FROM V$REPRECEIVER;
```

Рост счётчиков `*_FAILURE_COUNT` означает конфликты применения. Их разбор и
настройка описаны в [разрешении конфликтов](replication.md).

## 8. Журналы сервера

Основные журналы находятся в `$ALTIBASE_HOME/trc`:

| Файл | Содержимое |
|---|---|
| `altibase_boot.log` | Фазы запуска и останова, сообщения инициализации. |
| `altibase_error.log` | Ошибки запуска и работы сервера. |
| `altibase_sm.log` | Сообщения подсистемы хранения. |
| `altibase_qp.log` | Сообщения обработчика запросов. |
| `altibase_rp.log` | Репликация и часть сообщений о конфликтах. |
| `altibase_rp_conflict.log` | Подробные записи о конфликтах применения. |

При разборе сбоя начинайте с `altibase_boot.log` и `altibase_error.log`.
Сообщения подсистемы хранения и запросов позволяют локализовать причину,
если запуск завершился, но операция завершается ошибкой.

## 9. altiMon

`altiMon` собирает метрики сервера и хоста в журналы. Запуск и остановка:

```bash
altimon.sh start
altimon.sh stop
```

Метрики и журналы настраиваются в `$ALTIBASE_HOME/altiMon/conf/config.xml`.
Значения пишутся в `$ALTIBASE_HOME/altiMon/logs`: `altimon.log`, отдельные
файлы метрик, `alert.log` и `report.html`. Полное описание — в
[справочнике altiMon](../reference/utilities/alti-mon.md).

## 10. Регулярная проверка

Минимальный набор проверок:

1. `V$INSTANCE.STARTUP_PHASE` равно `SERVICE`, `WORKING_TIME_SEC` растёт.
2. В `V$SESSION` нет неожиданно большого числа сеансов.
3. В `V$LOCK_WAIT` нет длительных ожиданий.
4. `V$SYSTEM_EVENT` не показывает роста ожиданий блокировок и ввода-вывода.
5. `V$MEM_TABLESPACES.FREE_PAGE_COUNT` и размеры файлов не приближаются к
   пределу.
6. `V$REPSENDER` и `V$REPRECEIVER` не растут по счётчикам ошибок.
7. Журналы `altibase_error.log`, `altibase_rp.log` и
   `altibase_rp_conflict.log` не пополняются ошибками.

Проверки можно выполнять вручную или поручить `altiMon` и внешней системе
мониторинга, которая читает его журналы.

## 11. Ограничения

- `V$SYSSTAT` и часть счётчиков обновляются периодически; значение может
  отставать на несколько секунд.
- `V$STATEMENT` показывает последнее выражение сеанса, а не полную историю.
- `V$SESSION_WAIT` содержит только подключённые сеансы.
- `V$MEMSTAT` показывает память процесса, а не только память базы.
- Показатели ОС в `altiMon` зависят от поддержки PICL; на неподдерживаемой
  платформе собираются только метрики БД.

## 12. Связанные документы

- [Словарь данных](../reference/data-dictionary.md) — описание `V$`-представлений.
- [altiMon](../reference/utilities/alti-mon.md) — настройка и журналы.
- [Настройка производительности](performance-tuning.md) — анализ узких мест.
- [Диагностика проблем](troubleshooting.md) — разбор типовых сбоев.
- [Репликация](replication.md) — конфликты и их разрешение.
- [Конфигурация](../reference/configuration.md) — параметры памяти, журналов и
  репликации.

[Назад к разделу](README.md) · [На главную](../README.md)
