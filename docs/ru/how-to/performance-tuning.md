[Назад к разделу](README.md) · [На главную](../README.md)

# Настройка производительности

Порядок действий при медленной работе: измерить, найти узкое место, изменить
один параметр или запрос, проверить результат и при необходимости откатить
изменение. Диагностические представления описаны в
[мониторинге](monitoring.md).

## Содержание

1. [Методика](#1-методика)
2. [Ожидания и загрузка](#2-ожидания-и-загрузка)
3. [Планы и статистика](#3-планы-и-статистика)
4. [Кэш планов](#4-кэш-планов)
5. [Память запросов](#5-память-запросов)
6. [Буферный пул и диск](#6-буферный-пул-и-диск)
7. [Контрольные точки и журнал](#7-контрольные-точки-и-журнал)
8. [Проверка и откат](#8-проверка-и-откат)
9. [Ограничения](#9-ограничения)
10. [Связанные документы](#10-связанные-документы)

## 1. Методика

Настройка начинается с воспроизводимого измерения:

1. Зафиксируйте запрос или сценарий, время выполнения и число строк.
2. Снимите показатели ожиданий, кэша и памяти до изменения.
3. Измените один параметр или один запрос.
4. Повторите измерение в тех же условиях.
5. Оставьте изменение, только если эффект подтверждён.

Несколько одновременных изменений затрудняют поиск причины. Параметры,
которые не сохраняются в `altibase.properties`, после перезапуска возвращаются
к значениям файла; для постоянного эффекта исправьте файл.

## 2. Ожидания и загрузка

Суммарные ожидания с момента запуска:

```sql
SELECT EVENT, TOTAL_WAITS, TOTAL_TIMEOUTS, TIME_WAITED
FROM V$SYSTEM_EVENT
WHERE TOTAL_WAITS > 0
ORDER BY TIME_WAITED DESC;
```

Основные счётчики:

```sql
SELECT NAME, VALUE
FROM V$SYSSTAT
WHERE NAME IN (
    'execute success count',
    'prepare failure count',
    'memory table cursor full scan count',
    'memory table cursor index scan count',
    'data page read',
    'data page gets',
    'lock row retry count',
    'query timeout'
)
ORDER BY NAME;
```

Отношение `data page read` к `data page gets` показывает долю физических
чтений (промахов буферного пула). Доля чтений, обслуженных буферным пулом,
равна `(data page gets - data page read) / data page gets`; её возвращает
`V$BUFFPOOL_STAT.HIT_RATIO`. Рост `lock row retry count` и `query timeout`
может указывать на конкуренцию за строки и слишком жёсткий тайм-аут.

Рост `TIME_WAITED` по событию `enq: TX - row lock contention, data row`
указывает на конкуренцию за строки, а рост `enq: TX - allocate TXSEG entry` —
на нехватку записей сегмента транзакций. Если доминируют события `db file%`
или `latch: buffer busy waits`, проверяйте буферный пул и диск.

## 3. Планы и статистика

План выполнения запроса в isql:

```sql
ALTER SESSION SET EXPLAIN PLAN = ONLY;

SELECT id, name
FROM app.items
WHERE id = 42;

ALTER SESSION SET EXPLAIN PLAN = OFF;
```

`ONLY` строит план без выполнения запроса. В плане ищите `FULL SCAN` по
таблицам с селективным условием, большие `COST` и лишние промежуточные
операции. Если условие выбирает малую часть строк, а план показывает полное
сканирование, проверьте индекс по этому столбцу.

Статистику оптимизатора собирайте после массовой загрузки или существенного
изменения данных:

```sql
EXEC GATHER_TABLE_STATS('APP', 'ITEMS');
EXEC GATHER_INDEX_STATS('APP', 'IDX_ITEMS_NAME');
```

`GATHER_TABLE_STATS` и `GATHER_INDEX_STATS` принимают имя схемы и объекта;
`GATHER_DATABASE_STATS` собирает статистику по всей базе. Без актуальной
статистики оптимизатор может выбирать неподходящий план.

## 4. Кэш планов

Состояние кэша:

```sql
SELECT MAX_CACHE_SIZE, CURRENT_CACHE_SIZE,
       CACHE_HIT_COUNT, CACHE_MISS_COUNT
FROM V$SQL_PLAN_CACHE;
```

Если `CURRENT_CACHE_SIZE` близок к `MAX_CACHE_SIZE`, а `CACHE_MISS_COUNT`
растёт, увеличьте размер кэша:

```sql
ALTER SYSTEM SET SQL_PLAN_CACHE_SIZE = 134217728;
```

Значение задаётся в байтах; `134217728` — 128 МБ. Проверьте новый размер:

```sql
SELECT MAX_CACHE_SIZE, CURRENT_CACHE_SIZE
FROM V$SQL_PLAN_CACHE;
```

Для просмотра планов и текстов:

```sql
SELECT SQL_TEXT_ID, SQL_TEXT, CHILD_PCO_COUNT
FROM V$SQL_PLAN_CACHE_SQLTEXT
ORDER BY SQL_TEXT_ID;

SELECT SQL_TEXT_ID, PCO_ID, PLAN_STATE, HIT_COUNT, PLAN_SIZE
FROM V$SQL_PLAN_CACHE_PCO
ORDER BY HIT_COUNT DESC;
```

Сброс кэша удаляет все планы и вызывает повторный разбор запросов:

```sql
ALTER SYSTEM RESET SQL_PLAN_CACHE;
```

Команда требует `SYSDBA`. Применяйте её после массового изменения схемы или
статистики, когда старые планы заведомо неактуальны.

## 5. Память запросов

Размеры областей сортировки и хеширования:

```sql
SELECT NAME, VALUE1
FROM V$PROPERTY
WHERE NAME IN ('SORT_AREA_SIZE', 'HASH_AREA_SIZE',
               'TOTAL_WA_SIZE', 'EXECUTE_STMT_MEMORY_MAXIMUM');
```

Если сложные запросы постоянно используют временную память, увеличивайте
`SORT_AREA_SIZE` и `HASH_AREA_SIZE` постепенно. `TOTAL_WA_SIZE` ограничивает
суммарную память сортировки и хеширования, а
`EXECUTE_STMT_MEMORY_MAXIMUM` — память одного выполняемого оператора.

Тайм-аут запроса:

```sql
ALTER SYSTEM SET QUERY_TIMEOUT = 300;
```

Слишком малый тайм-аут обрывает допустимые длительные запросы; слишком
большой позволяет одному запросу долго занимать ресурсы. Значение `0`
означает отсутствие ограничения по тайм-ауту.

## 6. Буферный пул и диск

Эффективность буферного пула:

```sql
SELECT POOL_SIZE, PAGE_SIZE, HIT_RATIO,
       GET_PAGES, READ_PAGES
FROM V$BUFFPOOL_STAT;
```

При низком `HIT_RATIO` и большом `READ_PAGES` увеличьте `BUFFER_AREA_SIZE`:

```sql
ALTER SYSTEM SET BUFFER_AREA_SIZE = 268435456;
```

Значение задаётся в байтах; `268435456` — 256 МБ. Рост буферного пула
уменьшает физические чтения, но увеличивает потребление памяти процессом.

Для дисковых файлов проверьте автоматическое расширение:

```sql
SELECT NAME, CURRSIZE, MAXSIZE, AUTOEXTEND
FROM V$DATAFILES
WHERE AUTOEXTEND = 1;
```

Если файл достиг `MAXSIZE`, увеличьте предел:

```sql
ALTER TABLESPACE app_data ALTER DATAFILE '/data/app_data01.dbf'
    AUTOEXTEND ON NEXT 64M MAXSIZE 8G;
```

Путь и имя файла должны совпадать с существующим файлом из `V$DATAFILES`.

## 7. Контрольные точки и журнал

Частота контрольных точек влияет на объём работы при восстановлении и на
нагрузку ввода-вывода:

```sql
SELECT NAME, VALUE1
FROM V$PROPERTY
WHERE NAME IN ('CHECKPOINT_INTERVAL_IN_SEC',
               'CHECKPOINT_INTERVAL_IN_LOG');
```

`CHECKPOINT_INTERVAL_IN_SEC` задаёт интервал в секундах,
`CHECKPOINT_INTERVAL_IN_LOG` — интервал по числу записей журнала. Более
частые контрольные точки сокращают время восстановления, но увеличивают
запись на диск. Изменяйте параметры по результатам измерений, а не
одновременно.

## 8. Проверка и откат

После изменения повторите исходный сценарий и сравните:

- время выполнения запроса и `V$STATEMENT.EXECUTE_TIME`;
- `TIME_WAITED` по доминирующему событию;
- `V$BUFFPOOL_STAT.HIT_RATIO`;
- `V$SQL_PLAN_CACHE.CACHE_MISS_COUNT`;
- использование памяти в `V$MEMSTAT`.

Для отката динамического параметра установите прежнее значение через
`ALTER SYSTEM SET`. Для параметра, изменённого в файле, верните строку и
перезапустите сервер.

## 9. Ограничения

- Настройка не заменяет исправление неэффективного SQL: рост памяти и кэша
  лишь маскирует полное сканирование больших таблиц.
- `ALTER SYSTEM SET` не сохраняет значение в файл.
- Часть параметров применяется только после перезапуска.
- `EXPLAIN PLAN` показывает оценку оптимизатора, а не фактическое время
  выполнения.
- Статистика оптимизатора устаревает после массовых изменений данных.
- Сброс кэша планов вызывает временный рост времени разбора запросов.

## 10. Связанные документы

- [Мониторинг](monitoring.md) — сеансы, блокировки, ожидания и память.
- [Конфигурация](../reference/configuration.md) — параметры памяти, кэша и
  контрольных точек.
- [SELECT](../reference/sql/select.md) — синтаксис запросов и подсказки.
- [Индексы и табличные пространства](../reference/sql/ddl.md) — создание
  индексов и изменение файлов.
- [Словарь данных](../reference/data-dictionary.md) — `V$SQL_PLAN_CACHE`,
  `V$SYSSTAT`, `V$BUFFPOOL_STAT`.

[Назад к разделу](README.md) · [На главную](../README.md)
