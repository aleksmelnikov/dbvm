[Назад к разделу](README.md) · [На главную](../../README.md)

# DML

Операторы изменения данных (Data Manipulation Language) вставляют, изменяют,
удаляют и перемещают строки, а также работают с сообщениями очередей. К DML в
DBVM относятся `INSERT`, `UPDATE`, `DELETE`, `MOVE`, `MERGE`, `ENQUEUE` и
`DEQUEUE`. Оператор `SELECT` описан отдельно в разделе [SELECT](select.md).

## Содержание

- [1. Общие правила](#1-общие-правила)
    - [1.1. Транзакции и атомарность](#11-транзакции-и-атомарность)
    - [1.2. Таблицы, представления, псевдонимы и секции](#12-таблицы-представления-псевдонимы-и-секции)
    - [1.3. Привилегии](#13-привилегии)
    - [1.4. Ограничения, триггеры и значения по умолчанию](#14-ограничения-триггеры-и-значения-по-умолчанию)
    - [1.5. Подсказки оптимизатору](#15-подсказки-оптимизатору)
    - [1.6. RETURNING и BULK COLLECT](#16-returning-и-bulk-collect)
    - [1.7. LIMIT](#17-limit)
    - [1.8. NOWAIT и WAIT](#18-nowait-и-wait)
- [2. INSERT](#2-insert)
    - [2.1. Синтаксис](#21-синтаксис)
    - [2.2. VALUES и DEFAULT VALUES](#22-values-и-default-values)
    - [2.3. INSERT SELECT](#23-insert-select)
    - [2.4. INSERT ALL](#24-insert-all)
    - [2.5. Запись PSM в VALUES](#25-запись-psm-в-values)
    - [2.6. Ограничения и примеры](#26-ограничения-и-примеры)
- [3. UPDATE](#3-update)
    - [3.1. Синтаксис](#31-синтаксис)
    - [3.2. Присваивания SET](#32-присваивания-set)
    - [3.3. Соединения и многотабличное UPDATE](#33-соединения-и-многотабличное-update)
    - [3.4. SET ROW в PSM](#34-set-row-в-psm)
    - [3.5. Ограничения и примеры](#35-ограничения-и-примеры)
- [4. DELETE](#4-delete)
    - [4.1. Четыре формы](#41-четыре-формы)
    - [4.2. Ограничения и примеры](#42-ограничения-и-примеры)
- [5. MOVE](#5-move)
- [6. MERGE](#6-merge)
- [7. ENQUEUE](#7-enqueue)
- [8. DEQUEUE и выборка сообщений](#8-dequeue-и-выборка-сообщений)
- [9. Служебные формы шардинга](#9-служебные-формы-шардинга)
- [10. Ошибки](#10-ошибки)
- [11. Нерешённые вопросы](#11-нерешённые-вопросы)

## 1. Общие правила

### 1.1. Транзакции и атомарность

DML выполняется внутри текущей транзакции. При `AUTOCOMMIT = TRUE` каждый
успешный оператор фиксируется отдельно, при `AUTOCOMMIT = FALSE` требуется
явный `COMMIT`. `ROLLBACK` отменяет незафиксированные изменения. Подробности
приведены в разделе [DCL — COMMIT и ROLLBACK](dcl.md#42-commit-и-rollback).

Оператор DML атомарен: ошибка при обработке одной из строк отменяет изменения
всего оператора. В частности, многострочный `INSERT`, не сумевший вставить
все строки из-за нарушения уникальности или ограничения, не оставляет ранее
вставленные строки этого оператора. `MOVE` также не удаляет исходную строку,
если вставка соответствующей строки в целевую таблицу завершилась ошибкой.

`INSERT`, `UPDATE`, `DELETE`, `MOVE` и `MERGE` автоматически получают табличную
блокировку `ROW EXCLUSIVE` (`IX`); direct-path `INSERT ... SELECT` использует
`SHARE ROW EXCLUSIVE` (`SIX`). `SELECT ... FOR UPDATE` блокирует выбранные строки.
Табличные и строковые блокировки удерживаются до `COMMIT` или `ROLLBACK`.

В транзакции `READ ONLY` операторы `INSERT`, `UPDATE` и `DELETE` запрещены.
DML в представлении `WITH READ ONLY`, таблице или секции `READ ONLY`, а также
в системных объектах с запрещённым доступом завершается ошибкой.

### 1.2. Таблицы, представления, псевдонимы и секции

Ссылка на таблицу в DML имеет один из видов:

```sql
[schema.]table [PARTITION (partition)] [AS alias]
(select_statement) [AS alias]
```

- Если схема не указана, объект ищется в схеме текущего пользователя.
- Имена объектов и столбцов — не более 128 байт. Имя очереди ограничено
  116 байтами, поскольку к нему добавляется служебный суффикс последовательности.
- Некавыченные имена приводятся к верхнему регистру; правила кавычек описаны
  в разделе [DDL](ddl.md).
- `PARTITION (partition)` задаёт одну конкретную секцию секционированной
  таблицы. Для VALUES неявное преобразование типа выполняется по правилам
  DBVM; совместимость типов описана в разделе [Типы данных](data-types.md).
- Целевая колонка не может быть скрытой колонкой функции индекса. Такие колонки
  сервер вычисляет сам.
- Синонимы разрешаются при поиске таблицы, представления или очереди.

Представление допускается как цель DML, если оно изменяемо или имеет включённый
построчный `INSTEAD OF` триггер нужного события. Без `INSTEAD OF` каждый
изменяемый столбец должен соответствовать key-preserved столбцу одной базовой
таблицы; все изменяемые столбцы одного представления должны отображаться в одну
базовую таблицу. Иначе возвращаются `ERR-313A4` или `ERR-313A5`.

`MOVE` и `MERGE` не принимают представление в качестве целевой таблицы.
Очередь нельзя изменять обычными `INSERT`, `UPDATE` или `MOVE`: для неё
используются `ENQUEUE`, `DEQUEUE`, а при разрешённом удалении — `DELETE`.
Fixed/dump-таблицы, performance views, dictionary tables, index tables и объекты
recycle bin не допускают DML.

### 1.3. Привилегии

Проверяются привилегии владельца, прямые гранты пользователя, гранты его ролей,
`PUBLIC`, системные привилегии `... ANY TABLE` и запись `ALL PRIVILEGES`.
`SYS` и `SYSTEM_`, а также владелец объекта проходят объектную проверку без
отдельного гранта.

| Операция | Что требуется |
|---|---|
| `INSERT` | `INSERT` на целевую таблицу; `SELECT` на таблицы и последовательности, используемые в выражениях и источнике |
| `UPDATE` | `UPDATE` на каждую изменяемую таблицу; `SELECT` на другие таблицы и последовательности в выражениях |
| `DELETE` | `DELETE` на каждую удаляемую таблицу; `SELECT` на другие таблицы и последовательности в условиях |
| `MOVE` | `INSERT` на целевую таблицу и `DELETE` на исходную |
| `MERGE` | `SELECT` на цель и источник; `UPDATE`, `INSERT` и `DELETE` на цель соответственно для присутствующих действий |
| `ENQUEUE` | `INSERT` на очередь |
| `DEQUEUE` | `SELECT` на очередь |
| Прямой `DELETE` из очереди | `DELETE` на очередь и `ALTER QUEUE ... DELETE ON` |
| `SELECT ... FOR UPDATE` | `SELECT` на исходную таблицу |

Для DML через представление нужны соответствующие привилегии на базовые
таблицы. Даже при наличии объектного или системного гранта DML над мета-таблицей
схемы `SYSTEM_` разрешён только пользователю `SYSTEM_` (исключение —
`SYS_DN_USERS_`, для которого эта проверка не применяется); иначе возвращается
`ERR-311BF`. `SYS` проходит только общую объектную проверку.

### 1.4. Ограничения, триггеры и значения по умолчанию

При вставке и обновлении сервер применяет:

- `NOT NULL`, `CHECK`, `PRIMARY KEY`, `UNIQUE` и `LOCAL UNIQUE`;
- внешние ключи, включая `ON DELETE CASCADE` и `ON DELETE SET NULL`;
- преобразование значений к типам столбцов;
- автоматическое поддержание индексов целевой таблицы;
- триггеры statement-level и row-level, а также `INSTEAD OF` триггеры;
- правила секционирования и переноса строк между секциями;
- режимы доступа таблицы и секции: `READ WRITE`, `READ ONLY`, `READ APPEND`;
- ограничения репликации и шардинга.

Если столбец отсутствует в списке вставки или для него указано `DEFAULT`,
используется его значение по умолчанию. Если `DEFAULT` не задан, подставляется
`NULL`. Для столбца `TIMESTAMP` сервер подставляет текущее системное время.
Явный `DEFAULT` для `TIMESTAMP` при создании таблицы запрещён, но `DEFAULT` в
DML для такого столбца допустимо.

Изменение ключа секции разрешено только при включённом переносе строк
(`ENABLE ROW MOVEMENT`); иначе возвращается `ERR-3128A`. Указание секции в
операторе не отменяет проверку соответствия значения её условию.

Режим `READ ONLY` запрещает запись. Режим `READ APPEND` разрешает вставку, но
запрещает обновление и удаление существующих строк.

Обновление первичного ключа реплицируемой таблицы запрещено (`ERR-31055`).
Обновление shard-ключа также запрещено. Многотабличное `UPDATE` не может
изменять сжатые столбцы.

Прямая вставка и удаление в хранилище материализованного представления
разрешены только с подсказкой `REFRESH_MVIEW`; без неё возвращается `ERR-31375`.
`UPDATE` хранилища материализованного представления не поддерживается.

### 1.5. Подсказки оптимизатору

Подсказки записываются сразу после ключевого слова оператора:

```sql
INSERT /*+ APPEND */ INTO ...
UPDATE /*+ FULL(t) */ t SET ...
DELETE /*+ INDEX(t, i1) */ FROM t ...
MOVE /*+ PARALLEL(4) */ INTO ... FROM ...
MERGE /*+ LEADING(t, s) */ INTO ... USING ...
ENQUEUE /*+ NO_PLAN_CACHE */ INTO ...
DEQUEUE /*+ KEEP_PLAN */ message FROM ...
```

Несколько подсказок перечисляются через пробел. Подсказки влияют на план, а не
на смысл DML. Применимость отдельной подсказки определяется планом операции.
Если подсказки не разобраны, они игнорируются, а оператор выполняется без них.
Знак `+` должен находиться сразу после `/*`, без пробела.

#### DML-подсказки

| Подсказка | Поведение |
|---|---|
| `/*+ APPEND */`<br>`/*+ ALTI_APPEND */` | Запрашивает direct-path `INSERT ... SELECT` для дисковой таблицы. Если у таблицы есть индексы, триггеры, внешние ключи, `CHECK`, репликация или LOB-столбцы, сервер молча использует обычную вставку. Для memory-таблицы и `INSERT ... VALUES` direct-path не применяется. |
| `/*+ REFRESH_MVIEW */`<br>`/*+ ALTI_REFRESH_MVIEW */` | Разрешает прямые `INSERT` и `DELETE` в хранилище материализованного представления. |
| `/*+ DISABLE_INSERT_TRIGGER */`<br>`/*+ ALTI_DISABLE_INSERT_TRIGGER */` | Подавляет построчные `INSERT`-триггеры. Statement-level триггеры и `INSTEAD OF` не подавляются. |
| `/*+ WITHOUT_RETRY */`<br>`/*+ ALTI_WITHOUT_RETRY */` | Отключает автоматический повтор `UPDATE`, `DELETE` и `MOVE` при конфликте строк. Поведение без подсказки зависит от свойства `__DML_WITHOUT_RETRY_ENABLE` (по умолчанию `0`). |
| `/*+ NO_PLAN_CACHE */`<br>`/*+ ALTI_NO_PLAN_CACHE */` | Не помещает план в кэш. |
| `/*+ KEEP_PLAN */`<br>`/*+ ALTI_KEEP_PLAN */` | Сохраняет план и не перестраивает его при изменении статистик; работает для direct execute и prepare/execute. |
| `/*+ PLAN_CACHE_KEEP */`<br>`/*+ ALTI_PLAN_CACHE_KEEP */` | Запоминает план в кэше. |

Статистика direct-path вставки доступна в performance view
`V$DIRECT_PATH_INSERT`.

#### Подсказки без параметров

| Подсказка | Поведение |
|---|---|
| `/*+ COST */`<br>`/*+ ALTI_COST */` | Строит план с минимальной стоимостью. |
| `/*+ RULE */`<br>`/*+ ALTI_RULE */` | Строит план по правилам, без стоимостной оптимизации. |
| `/*+ PUSH_PROJECTION */`<br>`/*+ ALTI_PUSH_PROJECTION */` | Выбирает value-материализацию для push projection. |
| `/*+ NO_PUSH_PROJECTION */`<br>`/*+ ALTI_NO_PUSH_PROJECTION */` | Выбирает RID-материализацию и отключает push projection. |
| `/*+ CNF */`<br>`/*+ ALTI_CNF */` | Нормализует предикаты `WHERE` в конъюнктивную нормальную форму. |
| `/*+ NO_EXPAND */`<br>`/*+ ALTI_NO_EXPAND */` | Эквивалент `CNF`. |
| `/*+ DNF */`<br>`/*+ ALTI_DNF */` | Нормализует предикаты `WHERE` в дизъюнктивную нормальную форму. |
| `/*+ USE_CONCAT */`<br>`/*+ ALTI_USE_CONCAT */` | Эквивалент `DNF`. |
| `/*+ ORDERED */`<br>`/*+ ALTI_ORDERED */` | Сохраняет порядок соединений из `FROM`. |
| `/*+ TEMP_TBS_MEMORY */`<br>`/*+ ALTI_TEMP_TBS_MEMORY */` | Размещает промежуточные результаты в memory-временном пространстве. |
| `/*+ TEMP_TBS_DISK */`<br>`/*+ ALTI_TEMP_TBS_DISK */` | Размещает промежуточные результаты в дисковом временном пространстве. |
| `/*+ GROUP_HASH */`<br>`/*+ ALTI_GROUP_HASH */` | Использует hash для `GROUP BY`. |
| `/*+ GROUP_SORT */`<br>`/*+ ALTI_GROUP_SORT */` | Использует сортировку для `GROUP BY`. |
| `/*+ DISTINCT_HASH */`<br>`/*+ ALTI_DISTINCT_HASH */` | Использует hash для устранения дубликатов. |
| `/*+ DISTINCT_SORT */`<br>`/*+ ALTI_DISTINCT_SORT */` | Использует сортировку для устранения дубликатов. |
| `/*+ MATERIALIZE */`<br>`/*+ ALTI_MATERIALIZE */` | Требует материализации представления. |
| `/*+ NO_MATERIALIZE */`<br>`/*+ ALTI_NO_MATERIALIZE */` | Запрещает материализацию представления. |
| `/*+ COMPACT_MATERIALIZE */`<br>`/*+ ALTI_COMPACT_MATERIALIZE */` | Выбирает компактную материализацию представления (`COMPACT WITH`). |
| `/*+ GROUPING_SETS_MATERIALIZE */`<br>`/*+ ALTI_GROUPING_SETS_MATERIALIZE */` | Материализует представление для оптимизации `GROUPING SETS`. |
| `/*+ UNNEST */`<br>`/*+ ALTI_UNNEST */` | Требует раскрытия подзапроса. |
| `/*+ NO_UNNEST */`<br>`/*+ ALTI_NO_UNNEST */` | Запрещает раскрытие подзапроса. |
| `/*+ NL_SJ */`<br>`/*+ ALTI_NL_SJ */` | Требует nested loop semi-join для раскрытого подзапроса. |
| `/*+ HASH_SJ */`<br>`/*+ ALTI_HASH_SJ */` | Требует hash semi-join для раскрытого подзапроса. |
| `/*+ MERGE_SJ */`<br>`/*+ ALTI_MERGE_SJ */` | Требует merge semi-join для раскрытого подзапроса. |
| `/*+ SORT_SJ */`<br>`/*+ ALTI_SORT_SJ */` | Требует sort semi-join для раскрытого подзапроса. |
| `/*+ NL_AJ */`<br>`/*+ ALTI_NL_AJ */` | Требует nested loop anti-join для раскрытого подзапроса. |
| `/*+ HASH_AJ */`<br>`/*+ ALTI_HASH_AJ */` | Требует hash anti-join для раскрытого подзапроса. |
| `/*+ MERGE_AJ */`<br>`/*+ ALTI_MERGE_AJ */` | Требует merge anti-join для раскрытого подзапроса. |
| `/*+ SORT_AJ */`<br>`/*+ ALTI_SORT_AJ */` | Требует sort anti-join для раскрытого подзапроса. |
| `/*+ INVERSE_JOIN */`<br>`/*+ ALTI_INVERSE_JOIN */` | Разрешает inverse join для semi/anti join. |
| `/*+ NO_INVERSE_JOIN */`<br>`/*+ ALTI_NO_INVERSE_JOIN */` | Запрещает inverse join для semi/anti join. |
| `/*+ NO_TRANSITIVE_PRED */`<br>`/*+ ALTI_NO_TRANSITIVE_PRED */` | Запрещает транзитивное преобразование предикатов. |
| `/*+ EXEC_FAST */`<br>`/*+ ALTI_EXEC_FAST */` | Разрешает simple query даже при выключенном свойстве `EXECUTOR_FAST_SIMPLE_QUERY`. |
| `/*+ NO_EXEC_FAST */`<br>`/*+ ALTI_NO_EXEC_FAST */` | Запрещает simple query. |
| `/*+ HIGH_PRECISION */`<br>`/*+ ALTI_HIGH_PRECISION */` | Включает повышенную точность арифметики с использованием float. |
| `/*+ HIGH_PERFORMANCE */`<br>`/*+ ALTI_HIGH_PERFORMANCE */` | Включает арифметический режим `PERFORMANCE_LEVEL1`. |
| `/*+ HIGH_PERFORMANCE_LEVEL1 */`<br>`/*+ ALTI_HIGH_PERFORMANCE_LEVEL1 */` | Эквивалент `HIGH_PERFORMANCE`. |
| `/*+ HIGH_PERFORMANCE_LEVEL2 */`<br>`/*+ ALTI_HIGH_PERFORMANCE_LEVEL2 */` | Включает арифметический режим `PERFORMANCE_LEVEL2`. |
| `/*+ PARTIAL_CSE */`<br>`/*+ ALTI_PARTIAL_CSE */` | Включает частичное выделение общих подвыражений. |
| `/*+ RESULT_CACHE */`<br>`/*+ ALTI_RESULT_CACHE */` | Разрешает кэширование промежуточных результатов. |
| `/*+ NO_RESULT_CACHE */`<br>`/*+ ALTI_NO_RESULT_CACHE */` | Запрещает кэширование результатов. |
| `/*+ TOP_RESULT_CACHE */`<br>`/*+ ALTI_TOP_RESULT_CACHE */` | Включает кэширование окончательного результата. |
| `/*+ DELAY */`<br>`/*+ ALTI_DELAY */` | Откладывает выполнение hierarchy, sort, window, group, set и distinct до выборки строк. |
| `/*+ NO_DELAY */`<br>`/*+ ALTI_NO_DELAY */` | Отключает отложенное выполнение. |
| `/*+ SERIAL_FILTER */`<br>`/*+ ALTI_SERIAL_FILTER */` | Включает serial execute mode даже при выключенном свойстве `SERIAL_EXECUTE_MODE`. |
| `/*+ NO_SERIAL_FILTER */`<br>`/*+ ALTI_NO_SERIAL_FILTER */` | Запрещает serial execute mode. |

#### Доступ к таблице и индексу

| Подсказка | Поведение |
|---|---|
| `/*+ FULL(table) */` | Требует полного просмотра таблицы. |
| `/*+ FULL SCAN(table) */` | Требует полного просмотра таблицы. |
| `/*+ ALTI_FULL(table) */` | Эквивалент `FULL (table)`. |
| `/*+ ALTI_FULL_SCAN(table) */` | Эквивалент `FULL SCAN (table)`. |
| `/*+ PARTIAL FULL SCAN(table, count, id) */` | Задаёт часть полного просмотра таблицы. |
| `/*+ ALTI_PARTIAL_FULL_SCAN(table, count, id) */` | Эквивалент `PARTIAL FULL SCAN`. |
| `/*+ INDEX(table [, index ...]) */` | Требует индексного просмотра; без списка индексов выбор делает оптимизатор. |
| `/*+ ALTI_INDEX(table [, index ...]) */` | Эквивалент `INDEX`. |
| `/*+ INDEX ASC(table [, index ...]) */` | Требует индексного просмотра по возрастанию. |
| `/*+ INDEX_ASC(table [, index ...]) */` | Эквивалент `INDEX ASC`. |
| `/*+ ALTI_INDEX_ASC(table [, index ...]) */` | Эквивалент `INDEX ASC`. |
| `/*+ INDEX DESC(table [, index ...]) */` | Требует индексного просмотра по убыванию. |
| `/*+ INDEX_DESC(table [, index ...]) */` | Эквивалент `INDEX DESC`. |
| `/*+ ALTI_INDEX_DESC(table [, index ...]) */` | Эквивалент `INDEX DESC`. |
| `/*+ NO INDEX(table [, index ...]) */` | Запрещает индексный просмотр таблицы или указанных индексов. |
| `/*+ NO_INDEX(table [, index ...]) */` | Эквивалент `NO INDEX`. |
| `/*+ ALTI_NO_INDEX(table [, index ...]) */` | Эквивалент `NO INDEX`. |

В подсказках имена таблиц и индексов не заключаются в кавычки. Запятые между
именами таблиц, индексов и целыми параметрами могут быть опущены.

#### Параллелизм

| Подсказка | Поведение |
|---|---|
| `/*+ PARALLEL(table, degree) */` | Задаёт степень параллелизма для указанной таблицы. |
| `/*+ PARALLEL(degree) */` | Задаёт степень параллелизма запроса. |
| `/*+ ALTI_PARALLEL(table, degree) */` | Эквивалент `PARALLEL (table, degree)`. |
| `/*+ ALTI_PARALLEL(degree) */` | Эквивалент `PARALLEL (degree)`. |
| `/*+ NOPARALLEL */`<br>`/*+ NOPARALLEL(table) */` | Отключает параллелизм для запроса или указанной таблицы. |
| `/*+ NO_PARALLEL */`<br>`/*+ NO_PARALLEL(table) */` | Эквивалент `NOPARALLEL`. |
| `/*+ ALTI_NOPARALLEL */`<br>`/*+ ALTI_NOPARALLEL(table) */` | Эквивалент `NOPARALLEL`. |
| `/*+ ALTI_NO_PARALLEL */`<br>`/*+ ALTI_NO_PARALLEL(table) */` | Эквивалент `NO_PARALLEL`. |

#### Соединения

| Подсказка | Поведение |
|---|---|
| `/*+ USE_NL(table [, table ...]) */`<br>`/*+ ALTI_USE_NL(table [, table ...]) */` | Требует nested loop join. |
| `/*+ USE_FULL_NL(table [, table ...]) */`<br>`/*+ ALTI_USE_FULL_NL(table [, table ...]) */` | Требует full nested loop join. |
| `/*+ USE_FULL_STORE_NL(table [, table ...]) */`<br>`/*+ ALTI_USE_FULL_STORE_NL(table [, table ...]) */` | Требует full store nested loop join. |
| `/*+ USE_INDEX_NL(table [, table ...]) */`<br>`/*+ ALTI_USE_INDEX_NL(table [, table ...]) */` | Требует index nested loop join. |
| `/*+ USE_ANTI(table [, table ...]) */`<br>`/*+ ALTI_USE_ANTI(table [, table ...]) */` | Использует anti outer join для `FULL OUTER JOIN`. |
| `/*+ USE_HASH(table [, table ...]) */`<br>`/*+ ALTI_USE_HASH(table [, table ...]) */` | Требует hash join; без join-предиката используется nested loop join. |
| `/*+ USE_ONE_PASS_HASH(table [, table ...]) */`<br>`/*+ ALTI_USE_ONE_PASS_HASH(table [, table ...]) */` | Требует one-pass hash join. |
| `/*+ USE_TWO_PASS_HASH(table [, table ...] [, temp_table_count]) */`<br>`/*+ ALTI_USE_TWO_PASS_HASH(table [, table ...] [, temp_table_count]) */` | Требует two-pass hash join; допускается задать число временных таблиц. |
| `/*+ USE_INVERSE_HASH(table [, table ...]) */`<br>`/*+ ALTI_USE_INVERSE_HASH(table [, table ...]) */` | Требует inverse hash join. |
| `/*+ USE_SORT(table [, table ...]) */`<br>`/*+ ALTI_USE_SORT(table [, table ...]) */` | Требует sort join; без sort-предиката используется nested loop join. |
| `/*+ USE_ONE_PASS_SORT(table [, table ...]) */`<br>`/*+ ALTI_USE_ONE_PASS_SORT(table [, table ...]) */` | Требует one-pass sort join. |
| `/*+ USE_TWO_PASS_SORT(table [, table ...] [, temp_table_count]) */`<br>`/*+ ALTI_USE_TWO_PASS_SORT(table [, table ...] [, temp_table_count]) */` | Требует two-pass sort join; допускается задать число временных таблиц. |
| `/*+ USE_MERGE(table [, table ...]) */`<br>`/*+ ALTI_USE_MERGE(table [, table ...]) */` | Требует sort merge join; без sort-предиката используется nested loop join. |
| `/*+ NO_USE_NL(table [, table ...]) */`<br>`/*+ ALTI_NO_USE_NL(table [, table ...]) */` | Исключает nested loop join. |
| `/*+ NO_USE_HASH(table [, table ...]) */`<br>`/*+ ALTI_NO_USE_HASH(table [, table ...]) */` | Исключает hash join. |
| `/*+ NO_USE_SORT(table [, table ...]) */`<br>`/*+ ALTI_NO_USE_SORT(table [, table ...]) */` | Исключает sort join. |
| `/*+ NO_USE_MERGE(table [, table ...]) */`<br>`/*+ ALTI_NO_USE_MERGE(table [, table ...]) */` | Исключает sort merge join. |

#### Представления

| Подсказка | Поведение |
|---|---|
| `/*+ PUSH_SELECT_VIEW(view) */`<br>`/*+ ALTI_PUSH_SELECT_VIEW(view) */` | Проталкивает внешний `WHERE` внутрь представления. |
| `/*+ NO_PUSH_SELECT_VIEW(view) */`<br>`/*+ ALTI_NO_PUSH_SELECT_VIEW(view) */` | Запрещает проталкивание внешнего `WHERE` внутрь представления. |
| `/*+ PUSH_PRED(view) */`<br>`/*+ ALTI_PUSH_PRED(view) */` | Проталкивает предикат внутрь представления. |
| `/*+ NO_MERGE */`<br>`/*+ ALTI_NO_MERGE */` | Запрещает слияние основного запроса и inline view. |
| `/*+ NO_MERGE(view) */`<br>`/*+ ALTI_NO_MERGE(view) */` | Запрещает слияние указанного представления. |
| `/*+ KEY_PRESERVED_TABLE(table [, table ...]) */`<br>`/*+ ALTI_KEY_PRESERVED_TABLE(table [, table ...]) */` | Указывает оптимизатору рассматривать таблицы как key-preserved. |
| `/*+ LEADING(table [, table ...]) */`<br>`/*+ ALTI_LEADING(table [, table ...]) */` | Соединяет указанные таблицы первыми в заданном порядке. |

#### Числовые параметры

| Подсказка | Поведение |
|---|---|
| `/*+ ST_OBJECT_BUFFER_SIZE(n) */`<br>`/*+ ALTI_ST_OBJECT_BUFFER_SIZE(n) */` | Задаёт размер буфера пространственных объектов: от 32 000 до 104 857 600. |
| `/*+ ST_ALLOW_INVALID_OBJECT(n) */`<br>`/*+ ALTI_ST_ALLOW_INVALID_OBJECT(n) */` | Форма разбирается, но в текущей сборке не меняет поведение; используйте свойство `ST_ALLOW_INVALID_OBJECT`. |
| `/*+ FIRST_ROWS(n) */`<br>`/*+ ALTI_FIRST_ROWS(n) */` | Строит план для эффективной выдачи первых `n` строк: от 1 до `4294967295`. |
| `/*+ HASH BUCKET COUNT(n) */` | Задаёт число hash-корзин для hash и distinct: от 1 до 102 400 000. |
| `/*+ GROUP BUCKET COUNT(n) */` | Задаёт число hash-корзин для группировки и агрегации: от 1 до 102 400 000. |
| `/*+ SET BUCKET COUNT(n) */` | Задаёт число hash-корзин для set-операций: от 1 до 102 400 000. |
| `/*+ ALTI_HASH_BUCKET_COUNT(n) */` | Эквивалент `HASH BUCKET COUNT`. |
| `/*+ ALTI_GROUP_BUCKET_COUNT(n) */` | Эквивалент `GROUP BUCKET COUNT`. |
| `/*+ ALTI_SET_BUCKET_COUNT(n) */` | Эквивалент `SET BUCKET COUNT`. |

Числовые аргументы должны быть целыми литералами.

### 1.6. RETURNING и BULK COLLECT

Для одиночных `INSERT ... VALUES`, `INSERT DEFAULT VALUES`, `UPDATE` и `DELETE`
поддерживается предложение:

```sql
RETURNING expression [, ...] [BULK COLLECT] INTO variable [, ...]
```

`RETURN` является синонимом `RETURNING`. Выражения вычисляются по новой строке
для `INSERT` и `UPDATE` и по удаляемой строке для `DELETE`. Переменные — host
variables (`:name` или `?`) либо переменные PSM. Их типы должны быть совместимы
с типами выражений. Число выражений и переменных должно совпадать. Исключение —
одна переменная record/row type: число её полей должно совпадать с числом
выражений. Псевдонимы выражений в `RETURNING` не задаются.

В выражениях `RETURNING` запрещены списки значений, подзапросы, последовательности
и прямая выборка LOB-столбцов вне PSM. Агрегатные функции не допускаются. Для
encrypted-столбца `INSERT RETURNING` запрещён; `UPDATE` и `DELETE` возвращают
расшифрованное значение.

- Без `BULK COLLECT` при обработке нескольких строк переменные получают значения
  последней обработанной строки. Порядок обработки без `ORDER BY` не гарантирован.
- `BULK COLLECT` собирает значения всех обработанных строк в ассоциативные
  массивы PSM. Массив может содержать простые значения или записи.
- Если строк не было, выходные переменные не изменяются.

`RETURNING` не поддерживается для `INSERT ... SELECT`, `INSERT ALL`,
многотабличных `UPDATE`/`DELETE`, `MOVE`, `MERGE`, `ENQUEUE` и `DEQUEUE`.
Для `DEQUEUE` используется обычный список `INTO`, а не `RETURNING`.

### 1.7. LIMIT

Для одиночных `UPDATE`, `DELETE`, `MOVE`, а также действия `UPDATE` внутри
`MERGE` поддерживаются формы:

```sql
LIMIT count
LIMIT offset, count
LIMIT count OFFSET offset
LIMIT FOR SHARD count
```

`LIMIT FOR SHARD` — служебная форма шардированного выполнителя.

- `count` — количество обрабатываемых строк; допускается ноль.
- `offset` — число строк, пропускаемых перед обработкой; должен быть больше нуля.
- Позиции нумеруются с единицы в порядке сканирования плана.
- Значения приводятся к `BIGINT`; отрицательные константы запрещены.
- Допускаются литералы, host variables, переменные PSM и выражения без
  последовательностей и подзапросов.
- В `UPDATE`, `DELETE` и `MOVE` нет `ORDER BY`, поэтому выбор строк при `LIMIT`
  и `OFFSET` недетерминирован.
- Многотабличные `UPDATE`/`DELETE` не поддерживают `LIMIT`.

### 1.8. NOWAIT и WAIT

Предложение ожидания имеет вид:

```sql
NOWAIT
WAIT n
WAIT n SEC | SECOND
WAIT n MSEC | MILLISECOND
WAIT n USEC | MICROSECOND
```

Без единицы `n` измеряется в секундах. `NOWAIT` запрещает ожидание. Если
предложение опущено, ожидание блокировки или сообщения не ограничено.
`WAIT` принимает целочисленный литерал.

В DML предложение используется в `INSERT ... VALUES`, `INSERT DEFAULT VALUES`,
`INSERT ... FOR UPDATE`, `SELECT ... FOR UPDATE` и `DEQUEUE`. Обычные `UPDATE`,
`DELETE`, `MOVE` и `MERGE` отдельного `WAIT`/`NOWAIT` не имеют. `FOR UPDATE` и
`FOR MOVE AND DELETE` задаются только у основного запроса, не внутри подзапроса.

## 2. INSERT

### 2.1. Синтаксис

```sql
INSERT [/*+ hints */] INTO dml_table_reference [AS alias]
{
    DEFAULT VALUES
  | [(column [, ...])] VALUES (expression | DEFAULT [, ...])
        [, (expression | DEFAULT [, ...]) ...]
  | VALUES psm_record_variable
  | [(column [, ...])] select_statement [FOR UPDATE [wait_clause]]
}
[RETURNING expression [, ...] [BULK COLLECT] INTO variable [, ...]]
[wait_clause];
```

`RETURNING` и завершающий `wait_clause` допустимы только для `DEFAULT VALUES`,
`VALUES` и записи PSM. У `INSERT ... SELECT` вместо них указывается необязательный
`FOR UPDATE`.

### 2.2. VALUES и DEFAULT VALUES

`DEFAULT VALUES` вставляет одну строку, используя значения по умолчанию всех
столбцов. Список столбцов при этой форме не указывается.

В `VALUES`:

- список столбцов необязателен; без него значения соответствуют всем видимым
  столбцам таблицы в порядке их определения;
- каждая строка должна содержать ровно столько значений, сколько столбцов в
  списке; иначе возвращаются `ERR-31053` или `ERR-31054`;
- `DEFAULT` эквивалентен опущению столбца: подставляется значение по умолчанию
  или `NULL`;
- многострочная форма вставляет все строки одного оператора;
- повтор столбца в списке запрещён (`ERR-31007`);
- выражения могут содержать константы, столбцы, функции, последовательности и
  скалярные подзапросы; агрегатные функции непосредственно в `VALUES` запрещены.

```sql
INSERT INTO employees DEFAULT VALUES;
INSERT INTO employees(eno, name, dept) VALUES (10, 'Ivan', DEFAULT);
INSERT INTO employees(eno, name) VALUES (11, 'Anna'), (12, 'Boris');
```

### 2.3. INSERT SELECT

`INSERT ... SELECT` вставляет результат запроса. Источник и цель могут быть одной
и той же таблицей. Число выражений списка `SELECT` должно совпадать с числом
целевых столбцов; типы приводятся к типам цели.

```sql
INSERT INTO archive(eno, hiredate)
SELECT eno, hiredate FROM employees WHERE retired = 1;

INSERT INTO employees(eno, name)
WITH src AS (SELECT 20 AS id, 'Petr' AS name FROM dual)
SELECT id, name FROM src;
```

Необязательный `FOR UPDATE` блокирует выбранные строки источника до завершения
транзакции. Для него действуют ограничения `SELECT FOR UPDATE`: запрещены
`DISTINCT`, соединения, `GROUP BY`, `HAVING`, агрегаты и операторы множеств.
`FOR MOVE AND DELETE` предназначен для переноса сообщений из очереди; его
поведение на обычной таблице имеет дефект, описанный в разделе
[Нерешённые вопросы](#11-нерешённые-вопросы).

### 2.4. INSERT ALL

`INSERT ALL` вставляет каждую строку результата `SELECT` в каждую указанную
таблицу. Условного распределения по `WHEN` нет: единственная допустимая форма —
`ALL`.

```sql
INSERT /*+ APPEND */ ALL
    INTO sales_history(eno, hiredate, salary)
        VALUES (src_id, join_date, sal)
    INTO dept_history(eno, dept_id, change_date)
        VALUES (src_id, dept_id, SYSDATE)
SELECT eno AS src_id, join_date, sal, dno AS dept_id
FROM employees;
```

Каждый элемент `INTO` содержит одну таблицу, необязательный список столбцов и
один список значений. Псевдоним target-таблицы в этой форме не задаётся.
Выражения `VALUES` могут ссылаться на столбцы `SELECT`; для выражений следует
задавать псевдонимы в списке `SELECT`. Возвращаемое число строк равно сумме
вставленных строк по всем таблицам.

Ограничения:

- цель не может быть очередью;
- `RETURNING` и `WAIT` не поддерживаются;
- скалярный подзапрос в значениях первого элемента `INTO` не поддерживается
  (`ERR-31185`);
- допустим необязательный `FOR UPDATE` после `SELECT`.

### 2.5. Запись PSM в VALUES

В PSM вместо списка выражений можно указать переменную record/row type или
элемент ассоциативного массива записей:

```sql
INSERT INTO employees VALUES employee_rec;
```

Список столбцов при этой форме не указывается. Число и порядок полей записи
должны соответствовать столбцам таблицы. Вне PSM такая форма не допускается.

### 2.6. Ограничения и примеры

- Цель может быть таблицей, изменяемым представлением или inline view.
- Для секции значение ключа должно соответствовать её условию (`ERR-3128A`).
- Очередь принимает сообщения только через `ENQUEUE` (`ERR-31220`).
- Для хранилища материализованного представления требуется `REFRESH_MVIEW`.
- `APPEND` применяется к `INSERT ... SELECT`, а не к `VALUES`.
- При нарушении уникальности возвращается `ERR-11058`, `NOT NULL` — `ERR-31056`
  или `ERR-31074`, `CHECK` — `ERR-31392`, внешнего ключа — `ERR-31077`.
- Вставка запускает statement- и row-триггеры цели.

Пример с возвратом значений:

```sql
VAR v_eno OUTPUT INTEGER;
VAR v_name OUTPUT VARCHAR(40);

PREPARE INSERT INTO employees(eno, name) VALUES (30, 'Sidor')
RETURNING eno, name INTO :v_eno, :v_name;
PRINT VAR;
```

## 3. UPDATE

### 3.1. Синтаксис

```sql
UPDATE [/*+ hints */] table_reference [, table_reference ...]
SET assignment [, ...]
[WHERE condition]
[RETURNING expression [, ...] [BULK COLLECT] INTO variable [, ...]]
[LIMIT count | offset, count | count OFFSET offset];
```

После `UPDATE` нет ключевого слова `FROM`. Несколько таблиц разделяются запятой
или соединяются через `[INNER | LEFT [OUTER] | RIGHT [OUTER] | FULL [OUTER]] JOIN
... ON ...`. `FULL OUTER JOIN` для многотабличного DML запрещён.

### 3.2. Присваивания SET

Поддерживаются четыре формы:

```sql
column = expression
column = DEFAULT
(column [, ...]) = (expression [, ...])
(column [, ...]) = (subquery)
```

Одноколоночная запись `(column) = expression` также допустима. В многотабличном
`UPDATE` имя столбца можно квалифицировать псевдонимом таблицы; при неоднозначности
квалификация обязательна.

- Один и тот же столбец одной таблицы нельзя присвоить дважды (`ERR-31072`).
- В правой части допустимы константы, столбцы текущей и соединённых таблиц,
  функции, последовательности и скалярные подзапросы.
- Агрегатные и аналитические функции непосредственно в присваивании запрещены
  (`ERR-31061`, `ERR-3146D`). Агрегаты внутри скалярного подзапроса допустимы.
- Скалярный подзапрос должен возвращать не более одной строки. Если строк нет,
  столбцу присваивается `NULL`.
- В кортежной форме число столбцов и значений должно совпадать; `DEFAULT` внутри
  кортежного списка не допускается и задаётся отдельным присваиванием.
- `DEFAULT` восстанавливает значение по умолчанию; для `TIMESTAMP` — текущее
  системное время.

```sql
UPDATE employees SET salary = salary * 1.1 WHERE dept_id = 10;

UPDATE bonuses
SET (bonus, commission) = (SELECT AVG(bonus), AVG(commission) FROM bonuses)
WHERE eno = 12;

UPDATE employees SET status = DEFAULT, modified = DEFAULT WHERE id = 30;
```

### 3.3. Соединения и многотабличное UPDATE

`UPDATE` может изменять несколько таблиц одним оператором:

```sql
UPDATE employees e, departments d
SET e.dept_name = d.name, d.employee_count = d.employee_count + 1
WHERE e.dept_id = d.id AND e.id = 30;

UPDATE employees e
LEFT JOIN departments d ON e.dept_id = d.id
SET e.dept_name = d.name
WHERE e.id = 30;
```

Для многотабличной формы:

- `RETURNING` и `LIMIT` запрещены;
- запрещён `FULL OUTER JOIN`;
- одну таблицу можно указать несколько раз с разными псевдонимами; повторный
  псевдоним запрещён;
- каждое изменяемое представление должно удовлетворять правилам
  key-preserved и одной базовой таблицы;
- сжатые столбцы изменять нельзя;
- возвращаемое число строк равно сумме обновлённых строк по целевым таблицам.

### 3.4. SET ROW в PSM

В PSM поддерживается присваивание всей строки:

```sql
UPDATE employees SET ROW = employee_rec WHERE eno = 10;
```

Эта форма занимает весь список `SET` и не совмещается с другими присваиваниями.

Правая часть — переменная record/row type, элемент ассоциативного массива
записей, вызов функции, возвращающей запись, либо разрешённый внутри PSM список
host variables. Число полей должно совпадать
с числом столбцов таблицы. Вне PSM `SET ROW` не допускается. В `MERGE` эта форма
не используется.

### 3.5. Ограничения и примеры

- Без `WHERE` обновляются все строки цели.
- `LIMIT` выбирает строки в порядке плана; порядок пользователем не задаётся.
- Изменение ключа секции требует `ENABLE ROW MOVEMENT`.
- Первичный ключ реплицируемой таблицы и shard-ключ обновлять нельзя.
- DML через read-only представление или в режиме `READ ONLY` запрещён.
- Нарушения ограничений отменяют весь оператор.
- `UPDATE` запускает соответствующие триггеры и проверяет внешние ключи.

```sql
UPDATE employees SET salary = 2500 WHERE eno = 15;
UPDATE employees SET salary = salary * 1.07;
UPDATE employees SET salary = 0 LIMIT 100;
UPDATE employees SET salary = salary + 1 LIMIT 100 OFFSET 20;
```

## 4. DELETE

### 4.1. Четыре формы

```sql
DELETE [/*+ hints */] table_reference [AS alias]
[WHERE condition]
[RETURNING expression [, ...] [BULK COLLECT] INTO variable [, ...]]
[LIMIT ...];

DELETE [/*+ hints */] FROM table_reference [AS alias]
[WHERE condition]
[RETURNING ...]
[LIMIT ...];
```

Первые две формы эквивалентны и удаляют строки из одной таблицы, представления
или inline view.

Многотабличное удаление:

```sql
DELETE [/*+ hints */] target [, target ...]
FROM table_reference [, table_reference ...]
[WHERE condition];

DELETE [/*+ hints */] FROM target [, target ...]
USING table_reference [, table_reference ...]
[WHERE condition];
```

`target` — имя таблицы без квалификации схемы или её псевдоним. Если таблица в
`FROM`/`USING` имеет псевдоним, в списке целей указывается псевдоним. Соединения
задаются запятой или `JOIN ... ON ...`, как в `UPDATE`.

### 4.2. Ограничения и примеры

- Без `WHERE` удаляются все строки.
- `RETURNING` возвращает значения удаляемых строк.
- `LIMIT` работает только для одиночной формы; порядок выбора не гарантирован.
- Для многотабличного удаления `RETURNING` и `LIMIT` запрещены.
- `FULL OUTER JOIN` запрещён.
- Целью может быть изменяемое представление или inline view при выполнении
  правил key-preserved/`INSTEAD OF`.
- Очередь допускает прямой `DELETE` только при `DELETE ON`.
- Удаление родительской строки проверяет внешние ключи; `CASCADE` и `SET NULL`
  применяются согласно определению ограничения.
- Счётчик числа удалённых строк для многотабличной формы в текущей сборке
  ненадёжен; см. [Нерешённые вопросы](#11-нерешённые-вопросы).

```sql
DELETE FROM orders;
DELETE employee FROM employees employee, departments department
WHERE employee.dept_id = department.id AND department.name = 'CLOSED';

DELETE FROM e USING employees e, departments d
WHERE e.dept_id = d.id AND d.name = 'CLOSED';

DELETE FROM employees WHERE eno = 2 LIMIT 1;
```

## 5. MOVE

`MOVE` переносит выбранные строки из одной таблицы в другую: соответствующие
строки вставляются в цель и удаляются из источника в одном операторе.

```sql
MOVE [/*+ hints */]
INTO [schema.]target [PARTITION (partition)] [(column [, ...])]
FROM [schema.]source [PARTITION (partition)] [(expression | DEFAULT [, ...])]
[WHERE condition]
[LIMIT count | offset, count | count OFFSET offset];
```

Правила:

- требуются `INSERT` на цель и `DELETE` на источник;
- источник и цель должны быть разными таблицами (`ERR-31205`);
- представления, очереди и материализованные представления не допускаются;
- список значений может содержать столбцы источника, константы, выражения и
  `DEFAULT`; агрегатные и аналитические функции запрещены;
- если список значений опущен, используются все видимые столбцы источника в
  физическом порядке;
- если список целевых столбцов опущен, используются все столбцы цели;
- неуказанные целевые столбцы получают `DEFAULT` или `NULL`;
- число целевых столбцов и выражений должно совпадать;
- `WHERE` и `LIMIT` относятся к источнику;
- подсказки после `MOVE` применяются к плану выборки источника;
- `RETURNING` не поддерживается;
- триггеры и ограничения применяются и к цели, и к источнику;
- при ошибке вставки исходная строка не удаляется;
- возвращаемое число строк равно числу перемещённых строк.

```sql
MOVE INTO archive(eno, name)
FROM employees(eno, name)
WHERE retired = 1;

MOVE INTO history PARTITION(P2026) (id, value)
FROM staging PARTITION(PNEW) (id, value + 1)
WHERE processed = 0
LIMIT 1000;
```

## 6. MERGE

`MERGE` сравнивает строки источника с целью по условию `ON` и выполняет
доступные действия обновления и вставки.

```sql
MERGE [/*+ hints */]
INTO [schema.]target [PARTITION (partition)] [AS target_alias]
USING table_reference | joined_table | (select_statement) [AS source_alias]
ON condition
merge_action [, ...];
```

Действия:

```sql
WHEN MATCHED THEN
UPDATE SET assignment [, ...]
[WHERE condition]
[LIMIT ...]
[DELETE [WHERE condition] [LIMIT ...]]

WHEN NOT MATCHED THEN
INSERT [(column [, ...])] VALUES (expression | DEFAULT [, ...])
[WHERE condition]

WHEN NO ROWS THEN
INSERT [(column [, ...])] VALUES (expression | DEFAULT [, ...])
```

Правила:

- цель — таблица, не представление; допустима одна секция цели;
- источник — таблица, представление, inline view или соединение; формы `FROM`
  совпадают с `SELECT`, включая table functions, remote tables, `PIVOT`/`UNPIVOT`
  и `LATERAL`;
- подсказка после `MERGE` применяется к сформированным планам источника и
  действий DML;
- `WHEN MATCHED`, `WHEN NOT MATCHED` и `WHEN NO ROWS` могут встречаться не более
  одного раза и в любом порядке;
- нужен хотя бы один `UPDATE` или `INSERT`; `WHEN MATCHED THEN DELETE` без
  `UPDATE` не допускается;
- `WHEN NO ROWS` выполняется один раз, если результат источника пуст. Это не
  означает «нет несовпавших строк» и не допускает `WHERE`;
- `WHEN NOT MATCHED` проверяет своё `WHERE` перед вставкой;
- вложенный `DELETE` выполняется только после успешного `UPDATE` и только для
  обновлённой строки;
- столбец цели, использованный в `ON`, нельзя обновлять (`ERR-31387`);
- в `UPDATE` допустимы обычные присваивания `SET`, кроме `SET ROW`;
- неоднозначность `ON` не запрещена: несколько строк источника могут несколько
  раз обновить или вставить одну строку цели;
- `RETURNING` не поддерживается;
- возвращаемое число строк равно сумме обновлений и вставок; последующее
  удаление в этом счётчике не увеличивается.

Пример:

```sql
MERGE INTO employees d
USING new_employees s
ON d.eno = s.eno
WHEN MATCHED THEN
    UPDATE SET d.name = s.name, d.salary = s.salary
    WHERE s.active = 1
WHEN NOT MATCHED THEN
    INSERT (d.eno, d.name, d.salary)
    VALUES (s.eno, s.name, s.salary)
    WHERE s.active = 1;
```

## 7. ENQUEUE

`ENQUEUE` добавляет одно сообщение в очередь.

```sql
ENQUEUE [/*+ hints */]
INTO [schema.]queue [(column [, ...])]
VALUES (expression | DEFAULT [, ...]);
```

Очередь, созданная размером, имеет столбцы:

| Столбец | Тип | Назначение |
|---|---|---|
| `MSGID` | `BIGINT` | Первичный ключ; генерируется служебной последовательностью |
| `MESSAGE` | `VARCHAR(size)` | Текст сообщения |
| `CORRID` | `INTEGER` | Пользовательский идентификатор корреляции |
| `ENQUEUE_TIME` | `DATE` | Время постановки; по умолчанию `SYSDATE` |

Структурированная очередь содержит `MSGID`, `ENQUEUE_TIME` и заданные
пользователем столбцы. При создании очереди пользователь не может назвать свой
столбец `MSGID` или `ENQUEUE_TIME`.

Ограничения:

- один оператор добавляет ровно одно сообщение;
- многострочный `VALUES`, `DEFAULT VALUES`, `SELECT`, `RETURNING`, `PARTITION`
  и `WAIT` не поддерживаются;
- список столбцов необязателен, но число значений должно соответствовать числу
  указанных или всех видимых столбцов;
- `MSGID` не следует указывать в списке: идентификатор генерируется только если
  столбец отсутствует в списке вставки; явный `DEFAULT` подставляет `NULL` и
  завершается `ERR-31074`. `DEFAULT` для `ENQUEUE_TIME` подставляет текущую дату;
- очередь не может быть целью обычного `INSERT`.

```sql
ENQUEUE INTO q_events(message, corrid) VALUES ('order created', 100);
ENQUEUE INTO q_events(message, corrid, enqueue_time)
VALUES ('order paid', 100, DEFAULT);
```

## 8. DEQUEUE и выборка сообщений

`DEQUEUE` извлекает одно подходящее сообщение и удаляет его из очереди.

```sql
DEQUEUE [/*+ hints */] target_list
[INTO variable [, ...] | BULK COLLECT INTO variable [, ...]]
FROM [schema.]queue
[WHERE condition]
[FIFO | LIFO]
[NOWAIT | WAIT n [unit]];
```

`target_list` использует синтаксис списка `SELECT`: столбцы, выражения,
псевдонимы и `*`. `INTO` задаёт host variables или переменные PSM; `BULK COLLECT`
собирает результат в ассоциативный массив.

Поведение:

- по умолчанию используется `FIFO`: выбирается самое старое подходящее сообщение;
- `LIFO` выбирает самое новое;
- `WHERE` фильтрует сообщения; подзапросы в нём запрещены (`ERR-31226`);
- в `FROM` допускается только одна очередь; представления и обычные таблицы
  запрещены (`ERR-31222`);
- при пустой очереди без `NOWAIT`/`WAIT` оператор ждёт появления сообщения;
  `NOWAIT` или истечение `WAIT` возвращают пустой результат;
- удаление происходит независимо от настройки `DELETE ON/OFF`; эта настройка
  ограничивает только прямой `DELETE`;
- для `DEQUEUE` проверяется привилегия `SELECT` на очередь.

```sql
DEQUEUE message, corrid FROM q_events WHERE corrid = 100 FIFO NOWAIT;
DEQUEUE message FROM q_events LIFO WAIT 5 SEC;
DEQUEUE corrid + 1 AS next_id, message FROM q_events WAIT 100 MSEC;
```

Обычный `SELECT` из очереди не удаляет сообщения. Для выборочной блокировки и
переноса используются формы:

```sql
SELECT message FROM q_events WHERE corrid = 100 FOR UPDATE NOWAIT;

SELECT message FROM q_events FOR MOVE AND DELETE;

INSERT INTO processed_events(id, message)
SELECT corrid, message FROM q_events FOR MOVE AND DELETE;
```

`FOR UPDATE` блокирует выбранные сообщения, но не извлекает их. `FOR MOVE AND
DELETE` извлекает и удаляет все строки, удовлетворяющие `WHERE`; в сочетании с
`INSERT ... SELECT` (включая `INSERT ALL`) переносит их в целевую таблицу.

**Предупреждение:** в текущей сборке `FOR MOVE AND DELETE` не проверяет, что
источник является очередью. На обычной таблице эта форма удаляет выбранные
строки. Используйте её только для очередей; дефект описан в разделе
[Нерешённые вопросы](#11-нерешённые-вопросы).

Прямой `DELETE` из очереди удаляет все подходящие сообщения и допускается только
при `DELETE ON`:

```sql
ALTER QUEUE q_events DELETE OFF;
DELETE FROM q_events;             -- ERR-31220

ALTER QUEUE q_events DELETE ON;
DELETE FROM q_events WHERE corrid = 100;
```

## 9. Служебные формы шардинга

Грамматика шардированного выполнителя допускает перед `INSERT`, `UPDATE` и
`DELETE` один из префиксов:

```sql
SHARD
NODE[META]
NODE[DATA]
NODE[DATA()]
NODE[DATA('node1' [, 'node2' ...])]
```

Кроме того, `INSERT ... SELECT` может содержать такой же префикс между целевой
таблицей и `SELECT`, а `LIMIT` — форму `FOR SHARD count`. Это внутренние формы
маршрутизации шардированных операторов; для обычной работы они не требуются.

## 10. Ошибки

Основные ошибки DML:

| Код | Причина |
|---|---|
| `ERR-31001` | Синтаксическая ошибка или недопустимая форма предложения. |
| `ERR-31003` | Синтаксис разобран, но форма не поддерживается. |
| `ERR-31007` | Повтор столбца в списке вставки. |
| `ERR-31009` | Недопустимое значение `LIMIT`. |
| `ERR-31031` | Объект не найден или не допускает запрошенную операцию. |
| `ERR-31053` / `ERR-31054` | Недостаточно / слишком много значений вставки. |
| `ERR-31055` | Обновление первичного ключа реплицируемой таблицы. |
| `ERR-31056` / `ERR-31074` | Нарушение `NOT NULL`. |
| `ERR-31057` | DML над закрытой или недоступной таблицей. |
| `ERR-31058` | Столбец не найден. |
| `ERR-31061` | Агрегатная функция в недопустимом месте. |
| `ERR-31064` / `ERR-31065` / `ERR-31066` / `ERR-31235` | `GROUP BY`/`HAVING`, агрегат, `DISTINCT`/наборные операции (`UNION`, `UNION ALL`, `INTERSECT`, `MINUS`) или соединение с `FOR UPDATE`. |
| `ERR-31072` | Повтор целевого столбца в `SET`. |
| `ERR-11058` | Нарушение уникальности. |
| `ERR-31076` / `ERR-31077` | Нарушение внешнего ключа: существуют дочерние строки / не найдена родительская строка. |
| `ERR-31185` | Подзапрос в недопустимом месте. |
| `ERR-311B1` | Недостаточно привилегий DML. |
| `ERR-311BF` | DML над мета-таблицей `SYSTEM_` не пользователем `SYSTEM_`. |
| `ERR-31205` | `MOVE` между одной и той же таблицей. |
| `ERR-31220` | DML над очередью запрещён. |
| `ERR-31221` | `ENQUEUE` для обычной таблицы. |
| `ERR-31222` | `DEQUEUE` для обычной таблицы или представления. |
| `ERR-31226` | Подзапрос в `WHERE` оператора `DEQUEUE`. |
| `ERR-3128A` | Значение ключа не соответствует секции или перенос строк запрещён. |
| `ERR-3134C` | LOB-столбец в `RETURNING` вне поддерживаемого контекста. |
| `ERR-3134E` | Не совпадает число выражений `RETURNING` и переменных `INTO`. |
| `ERR-3134F` | Последовательность в недопустимом месте. |
| `ERR-31375` | DML над материализованным представлением без разрешённой формы. |
| `ERR-31387` | Обновление столбца, использованного в `ON` оператора `MERGE`. |
| `ERR-31392` | Нарушение `CHECK`. |
| `ERR-3139D` | Явное использование скрытого столбца. |
| `ERR-313A4` / `ERR-313A5` | Нарушено key-preserved правило / столбцы представления относятся к разным базовым таблицам. |
| `ERR-313AE` | DML над представлением `WITH READ ONLY`. |
| `ERR-313D6` | Запрещён доступ на запись к таблице или секции. |
| `ERR-3140D` | Недопустимое использование `DEFAULT`. |
| `ERR-3146D` | Аналитическая функция в недопустимом месте. |

Полные описания приведены в [справочнике кодов ошибок](../error-codes.md).

## 11. Нерешённые вопросы

1. **`FOR MOVE AND DELETE` на обычной таблице.** Форма предназначена для
   очередей, но текущая проверка не ограничивает её очередью. На обычной
   таблице она возвращает выбранные строки и удаляет их; в `INSERT ... SELECT`
   (включая `INSERT ALL`) это приводит к удалению строк источника. Требуется либо
   запретить форму для не-очередей, либо явно определить её как отдельный
   удаляющий `SELECT`. До решения использовать только для очередей.
2. **Счётчик многотабличного `DELETE`.** При удалении двух совпадающих строк из
   двух таблиц фактически удаляются четыре строки, но клиент сообщает шесть.
   Счётчик `rows deleted` для многотабличной формы не следует использовать как
   число фактически удалённых строк без отдельной проверки.
3. **`UPDATE ... RETURNING` через представление.** На обычной таблице `RETURNING`
   возвращает новые значения. При обновлении простого представления в проверенной
   сборке возвращались старые значения, хотя последующий `DELETE ... RETURNING`
   уже видел обновлённую строку. Требуется уточнение исполнителя перед обещанием
   одинаковой семантики для таблиц и представлений.

[Назад к разделу](README.md) · [На главную](../../README.md)
