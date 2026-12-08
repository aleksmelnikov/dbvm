[Назад к разделу](README.md) · [На главную](../../README.md)

# SELECT

`SELECT` читает строки таблиц, представлений, очередей и других источников,
вычисляет выражения и возвращает реляционный результат. Оператор может содержать
несколько запросных блоков, соединённых операторами множеств, общие табличные
выражения (`WITH`), группировку, иерархическую обработку, оконные функции,
`PIVOT`/`UNPIVOT`, сортировку и ограничение числа строк.

В этом разделе квадратные скобки обозначают необязательную часть синтаксиса, а
фигурные скобки — выбор одного из вариантов.

## Содержание

- [1. Общие правила](#1-общие-правила)
    - [1.1. Порядок обработки](#11-порядок-обработки)
    - [1.2. DUAL и запрос без FROM](#12-dual-и-запрос-без-from)
    - [1.3. Имена, псевдонимы и столбцы результата](#13-имена-псевдонимы-и-столбцы-результата)
    - [1.4. Привилегии](#14-привилегии)
    - [1.5. Транзакции, блокировки и побочные эффекты](#15-транзакции-блокировки-и-побочные-эффекты)
    - [1.6. Подсказки оптимизатору](#16-подсказки-оптимизатору)
- [2. Полный синтаксис](#2-полный-синтаксис)
- [3. Список SELECT и выражения](#3-список-select-и-выражения)
    - [3.1. Целевые элементы](#31-целевые-элементы)
    - [3.2. ALL и DISTINCT](#32-all-и-distinct)
    - [3.3. Арифметические и строковые выражения](#33-арифметические-и-строковые-выражения)
    - [3.4. CASE и CAST](#34-case-и-cast)
    - [3.5. Предикаты](#35-предикаты)
    - [3.6. Функции и последовательности](#36-функции-и-последовательности)
- [4. Операторы множеств](#4-операторы-множеств)
- [5. WITH](#5-with)
    - [5.1. Обычные CTE](#51-обычные-cte)
    - [5.2. Рекурсивные CTE](#52-рекурсивные-cte)
- [6. FROM и соединения](#6-from-и-соединения)
    - [6.1. Ссылки на таблицы](#61-ссылки-на-таблицы)
    - [6.2. Соединения ANSI](#62-соединения-ansi)
    - [6.3. Запятая и Oracle outer join](#63-запятая-и-oracle-outer-join)
    - [6.4. LATERAL, CROSS APPLY и OUTER APPLY](#64-lateral-cross-apply-и-outer-apply)
    - [6.5. Inline views](#65-inline-views)
    - [6.6. Табличные функции](#66-табличные-функции)
    - [6.7. Удалённые таблицы](#67-удалённые-таблицы)
- [7. WHERE и подзапросы](#7-where-и-подзапросы)
- [8. GROUP BY и HAVING](#8-group-by-и-having)
    - [8.1. Обычная группировка](#81-обычная-группировка)
    - [8.2. Агрегатные функции](#82-агрегатные-функции)
    - [8.3. ROLLUP, CUBE и GROUPING SETS](#83-rollup-cube-и-grouping-sets)
- [9. Оконные функции](#9-оконные-функции)
    - [9.1. Синтаксис OVER](#91-синтаксис-over)
    - [9.2. Рамки окна](#92-рамки-окна)
    - [9.3. Функции](#93-функции)
    - [9.4. WITHIN GROUP и KEEP](#94-within-group-и-keep)
- [10. Иерархические запросы](#10-иерархические-запросы)
- [11. PIVOT и UNPIVOT](#11-pivot-и-unpivot)
- [12. ORDER BY](#12-order-by)
- [13. TOP, LIMIT и LOOP](#13-top-limit-и-loop)
- [14. FOR UPDATE, FOR MOVE AND DELETE и WITH READ ONLY](#14-for-update-for-move-and-delete-и-with-read-only)
- [15. SELECT в PSM: INTO и BULK COLLECT INTO](#15-select-в-psm-into-и-bulk-collect-into)
- [16. Псевдостолбцы](#16-псевдостолбцы)
- [17. Служебные и внутренние формы](#17-служебные-и-внутренние-формы)
- [18. Ошибки](#18-ошибки)
- [19. Нерешённые вопросы и дефекты](#19-нерешённые-вопросы-и-дефекты)

## 1. Общие правила

### 1.1. Порядок обработки

Логический порядок обработки обычного запросного блока:

1. `FROM` и соединения.
2. `START WITH`/`CONNECT BY` для иерархического запроса.
3. `WHERE`.
4. `GROUP BY` и агрегация.
5. `HAVING`.
6. Вычисление списка `SELECT`, `DISTINCT` и оконных функций.
7. `ORDER BY`.
8. `TOP`/`LIMIT` или `LOOP`.

Операторы множеств соединяют уже обработанные запросные блоки. `ORDER BY`,
`LIMIT` и `LOOP` размещаются после всего выражения множества, если относятся ко
всему результату. `TOP` находится внутри отдельного блока `SELECT`.

Без `ORDER BY` порядок строк не определён. Наличие индекса, физического порядка
строк или плана выполнения не гарантирует конкретную последовательность.

### 1.2. DUAL и запрос без FROM

Если предложение `FROM` отсутствует, сервер использует эквивалент `X$DUAL`.
Поэтому следующие запросы возвращают по одной строке:

```sql
SELECT 1 AS one;
SELECT 1 AS one FROM DUAL;
SELECT 1 AS one FROM DUAL WHERE 1 = 1;
```

`DUAL` содержит один столбец `DUMMY` со значением `X`:

```sql
SELECT * FROM DUAL;       -- DUMMY = 'X'
SELECT COUNT(*) FROM DUAL;
```

`WHERE` может отфильтровать единственную строку `DUAL`. Условие должно быть
предикатом: `WHERE 1` отклоняется, а `WHERE 1 = 1` допустимо.

### 1.3. Имена, псевдонимы и столбцы результата

- Некавыченные имена приводятся к верхнему регистру. Имя в двойных кавычках
  сохраняет регистр и позволяет использовать иначе недопустимые символы.
- Имена таблиц, столбцов и псевдонимов ограничены 128 байтами.
- Схема указывается как `schema.table`; без схемы объект ищется в схеме текущего
  пользователя. Синонимы разрешаются при поиске объекта.
- Псевдоним таблицы задаётся после имени, секции и `PIVOT`/`UNPIVOT`: `[AS] alias`.
  После псевдонима исходное имя таблицы в запросе не используется. Псевдонимы
  источников должны быть уникальными: повтор одного псевдонима делает ссылки на
  столбцы неоднозначными (`ERR-31059`), хотя запрос без обращения к столбцам
  этих источников в проверенной сборке может выполниться.
- Псевдоним столбца задаётся после выражения: `[AS] alias`. Допускается также
  строковый псевдоним, например `SELECT 1 AS "one value"`.
- Псевдоним столбца виден в `ORDER BY`, но не в `WHERE`, `ON`, `GROUP BY` и
  `HAVING` того же запросного блока.
- Для выражения без псевдонима сервер формирует имя отображаемого столбца по
  тексту выражения или имени функции. Для переносимости клиентского кода
  псевдонимы следует задавать явно.
- Обычный `SELECT` допускает повторяющиеся имена результата. Для CTE, inline
  view, представления и клиентского доступа по именам лучше использовать
  уникальные псевдонимы.
- `*` раскрывается в порядке источников `FROM`, а внутри источника — в порядке
  столбцов. Поддерживаются `*`, `table.*` и `schema.table.*`.

В одном запросном блоке может участвовать не более 32 табличных ссылок и
представлений, включая ссылки в условиях. Несколько псевдонимов одной таблицы
учитываются отдельно. На 33 ссылке возвращается `ERR-31209`. Кроме того, для
обработки одного запроса доступно не более 65535 внутренних кортежей; превышение
возвращает `ERR-3111D`.

### 1.4. Привилегии

Проверяются привилегии владельца, прямые гранты пользователя, гранты его ролей,
`PUBLIC`, системные привилегии `SELECT ANY TABLE`/`SELECT ANY SEQUENCE` и
пользователи `SYS`/`SYSTEM_`.

| Операция | Что требуется |
|---|---|
| Чтение таблицы, секции или синонима | `SELECT` на базовый объект |
| Чтение представления | `SELECT` на представление; запрос выполняется с правами владельца представления |
| Использование `sequence.CURRVAL`/`NEXTVAL` | `SELECT` на последовательность |
| Вызов сохранённой функции или пакета | Право `EXECUTE` на объект |
| Fixed table, performance view (`X$`, `V$`) | Отдельная объектная проверка не выполняется; действуют ограничения имён и типа объекта |
| Мета-таблицы схемы `SYSTEM_` | Отдельной проверки SELECT на метатаблицы нет |
| Удалённая таблица | Локальный `SELECT` на неё не проверяется; права проверяются удалённой стороной при выполнении удалённого запроса |

Чтение представления не требует дополнительного `SELECT` на его базовые
таблицы у вызывающего пользователя. В проверенной сборке грант `SELECT` только
на представление позволял читать его даже после отзыва прямого гранта на
базовую таблицу.

Подробное описание грантов и ролей приведено в разделе [DCL](dcl.md).

### 1.5. Транзакции, блокировки и побочные эффекты

Обычный `SELECT` не изменяет строки. Чтение выполняется в текущей транзакции и
подчиняется её режиму изоляции. `SELECT ... FOR UPDATE` приобретает строковые
блокировки до `COMMIT`/`ROLLBACK`. `FOR MOVE AND DELETE` предназначен для
очередей; его поведение на обычной таблице описано в разделе
[FOR UPDATE и связанные формы](#14-for-update-for-move-and-delete-и-with-read-only).

Исключения из принципа «только чтение»:

- `sequence.NEXTVAL` изменяет состояние последовательности; откат транзакции не
  возвращает выданное значение;
- пользовательская функция может выполнять DML или изменять состояние пакета;
- `FOR MOVE AND DELETE` в текущей сборке способен удалять строки обычной таблицы;
- служебные shard-формы выполняют маршрутизацию запроса, но не являются обычным
  пользовательским DML.

### 1.6. Подсказки оптимизатору

Подсказки записываются сразу после `SELECT`, до `ALL`/`DISTINCT` и `TOP`:

```sql
SELECT /*+ INDEX(t, i1) */ id FROM t;
SELECT /*+ FULL(t) */ id FROM t;
SELECT /*+ USE_NL(a, b) */ a.id FROM a, b WHERE a.id = b.id;
```

Знак `+` должен находиться сразу после `/*`. Несколько подсказок разделяются
пробелом. Подсказки влияют на план, а не на смысл результата; неразобранные
подсказки игнорируются.

Полный каталог форм и параметров — доступ к таблицам и индексам, соединения,
представления, параллелизм, кэширование, группировка, set-операции, Subquery
Unnesting, `FIRST_ROWS`, размеры корзин и пространственные параметры — приведён
в разделе [DML — подсказки оптимизатору](dml.md#15-подсказки-оптимизатору). Он
применим и к `SELECT`; DML-специфичные подсказки (`APPEND`,
`DISABLE_INSERT_TRIGGER`, `WITHOUT_RETRY` и другие) к обычному `SELECT` не
относятся.

## 2. Полный синтаксис

```sql
[WITH cte_name [(column [, ...])] AS (select_statement)
      [, cte_name [(column [, ...])] AS (select_statement)] ...]

query_expression
[ORDER BY sort_specification [, ...]]
[LIMIT limit_values | LOOP expression]
[FOR UPDATE [NOWAIT | WAIT number [SEC | MSEC | USEC]]
 | FOR MOVE AND DELETE]
[WITH READ ONLY]
```

`query_expression`:

```sql
query_term
[{ UNION [ALL] | INTERSECT | MINUS } query_term ...]
| (query_expression)
```

`query_term` — один блок:

```sql
SELECT /*+ hints */ { ALL | DISTINCT }
       [TOP number | TOP (number) | TOP 100 PERCENT]
       target_list
       [INTO variable [, ...] | BULK COLLECT INTO variable [, ...]]
       [FROM table_reference [, ...]]
       [WHERE expression]
       [START WITH expression CONNECT BY expression [IGNORE LOOP]
        | CONNECT BY [NOCYCLE] expression [IGNORE LOOP] [START WITH expression]]
       [GROUP BY group_expression [, ...]]
       [HAVING expression]
```

`sort_specification`:

```sql
expression [ASC | DESC] [NULLS FIRST | NULLS LAST]
```

`limit_values`:

```sql
count
| start, count
| count OFFSET start
```

`WITH` не содержит ключевого слова `RECURSIVE`. Рекурсивность определяется
самоссылкой внутри CTE. Полные ограничения приведены в разделе [WITH](#5-with).

## 3. Список SELECT и выражения

### 3.1. Целевые элементы

```sql
target_list:
    *
  | table.*
  | schema.table.*
  | arithmetic_expression [[AS] alias]
  | arithmetic_expression 'alias'
```

Примеры:

```sql
SELECT id, val, n + 1 AS next_n FROM T;
SELECT T.*, S_SEQ.NEXTVAL AS seq_value FROM T;
SELECT CASE WHEN n >= 30 THEN 'high' ELSE 'low' END AS category FROM T;
SELECT (SELECT MAX(n) FROM T) AS max_n FROM DUAL;
```

Ограничения целевого выражения:

- список значений, логическое условие и сравнение не могут быть самостоятельным
  элементом списка `SELECT`;
- типы `BOOLEAN`, `ROW`, `RECORD`, `ASSOCIATIVE ARRAY` и `REF CURSOR` не
  возвращаются как один столбец обычного `SELECT`;
- скалярный подзапрос должен возвращать не более одного столбца и одной строки;
- host variable и переменная PSM в списке `SELECT` допустимы только в
  поддерживаемом PSM-контексте;
- Oracle-оператор outer join `(+)` недопустим в целевом выражении;
- `_PROWID` может использоваться в простом запросе, но не с `DISTINCT`,
  `GROUP BY`, `ORDER BY` или set-операторами.

### 3.2. ALL и DISTINCT

```sql
SELECT [ALL | DISTINCT] target_list ...
```

`ALL` сохраняет все строки и совпадает с поведением по умолчанию. `DISTINCT`
удаляет повторяющиеся комбинации значений целевых столбцов; `NULL` считается
повторяющимся значением наравне с другими.

Для `DISTINCT` все целевые выражения должны поддерживать сравнение на равенство.
Запрещены LOB, binary/geometry, `_PROWID`, списки и несравнимые коллекционные
типы. Выражение `ORDER BY` при `DISTINCT` должно соответствовать одному из
выражений списка `SELECT`.

```sql
SELECT DISTINCT grp FROM T ORDER BY grp;
SELECT DISTINCT grp, val FROM T ORDER BY grp, val;
```

### 3.3. Арифметические и строковые выражения

Поддерживаются:

```sql
+expression
-expression
expression + expression
expression - expression
expression * expression
expression / expression
expression || expression
(expression)
```

`||` выполняет конкатенацию с правилами преобразования типов DBVM. Оператор `%`
не является остатком от деления: он используется для атрибутов PSM-курсора.
Для остатка применяется функция `MOD`.

Литералы и правила их типов описаны в разделе
[Типы данных](data-types.md). Псевдодаты `SYSDATE`, `SYSTIMESTAMP`,
`SYSDATETIME`, `CURRENT_DATE`, `CURRENT_TIMESTAMP`, `UNIX_DATE` и
`UNIX_TIMESTAMP` используются без скобок и имеют одно значение внутри оператора.

### 3.4. CASE и CAST

Поддерживаются простой и поисковый `CASE`:

```sql
CASE expression
    WHEN value THEN expression
    [WHEN value THEN expression ...]
    [ELSE expression]
END

CASE
    WHEN condition THEN expression
    [WHEN condition THEN expression ...]
    [ELSE expression]
END
```

Если подходящей ветви нет и `ELSE` отсутствует, результат — `NULL`. Типы ветвей
приводятся к общему типу по правилам DBVM.

```sql
SELECT CASE grp WHEN 1 THEN 'one' ELSE 'other' END AS label FROM T;
SELECT CASE WHEN n BETWEEN 20 AND 30 THEN 'middle' ELSE 'edge' END AS band
FROM T;
```

Явное преобразование типа:

```sql
CAST(expression AS data_type)
```

Например, `CAST(n AS VARCHAR(20))`, `CAST('42' AS INTEGER)`,
`CAST(dt AS DATE)`. Ограничения и таблица преобразований приведены в разделе
[Типы данных](data-types.md).

### 3.5. Предикаты

`WHERE`, `ON`, `HAVING`, `START WITH` и условия `CONNECT BY` требуют выражения,
являющегося предикатом. Арифметическое выражение или число без сравнения не
подходят: `WHERE 1` возвращает `ERR-311D5`.

Приоритет операторов (от высокого к низкому): `*` и `/`, затем `+` и `-`, затем
`||`, сравнения, `NOT`, `AND`, `OR`. Круглые скобки изменяют этот порядок.

```sql
condition:
    [NOT] condition
  | condition AND condition
  | condition OR condition
  | expression [NOT] BETWEEN low AND high
  | expression [NOT] LIKE pattern [ESCAPE escape_char]
  | expression { = | <> | != | < | <= | > | >= } expression
  | expression { = | <> | != | < | <= | > | >= }
      { ALL | ANY | SOME } (expression_list | subquery)
  | expression { IN | NOT IN } (expression_list | subquery)
  | expression IS [NOT] NULL
  | [NOT] EXISTS (subquery)
  | UNIQUE (subquery)
```

`!=` является синонимом `<>`. `SOME` является синонимом `ANY`. `IN` эквивалентно
`= ANY`, а `NOT IN` — `<> ALL`. Для NULL действуют обычные трёхзначные правила:

- сравнение с `NULL` даёт `UNKNOWN`;
- `NOT IN` с подзапросом, вернувшим `NULL`, не выбирает строку;
- `EXISTS` проверяет наличие строки, а не значение её столбцов.

`UNIQUE(subquery)` в DBVM возвращает истину только тогда, когда подзапрос вернул
ровно одну строку. Это не проверка отсутствия дубликатов во множестве.

`REGEXP_LIKE` и другие регулярные выражения используются как функции,
возвращающие логический результат, например:

```sql
SELECT id FROM T WHERE REGEXP_LIKE(val, '^[a-z]+$');
```

### 3.6. Функции и последовательности

В выражениях допустимы встроенные функции, сохранённые функции, функции пакетов
и табличные функции в конструкции `TABLE(...)`. Именованная передача аргументов
через `=>` в SQL-вызове не поддерживается.

Входные host variables (`:name` или `?`) допускаются в предикатах и других
местах, где клиент передаёт определённый тип. В прямом SQL вне PSM переменная
без определённого типа не допускается в списке `SELECT`, `GROUP BY` и
`ORDER BY`; внутри PSM используются типизированные переменные процедуры.

Последовательность используется как `[schema.]sequence.CURRVAL` или
`[schema.]sequence.NEXTVAL`:

```sql
SELECT S_SEQ.NEXTVAL AS n FROM DUAL;
SELECT S_SEQ.CURRVAL AS n FROM DUAL;
```

В сборке с включённым шардингом `CURRVAL` отклоняется с `ERR-E1065`.

Ограничения последовательностей:

| Место | Ограничение |
|---|---|
| Список `SELECT` простого запроса | Допустимо |
| `WHERE`, `ON` | Запрещено |
| `GROUP BY`, `HAVING`, запрос с агрегацией | Запрещено |
| `SELECT DISTINCT` | Запрещено |
| `ORDER BY` | Запрещено |
| Set-операторы | Запрещено |
| Определение представления | Запрещено |
| `LIMIT`, `LOOP` | Запрещено |

## 4. Операторы множеств

```sql
select_branch
[{ UNION [ALL] | INTERSECT | MINUS } select_branch ...]
```

| Оператор | Дубликаты |
|---|---|
| `UNION` | Удаляются |
| `UNION ALL` | Сохраняются |
| `INTERSECT` | Удаляются |
| `MINUS` | Строки левой части, отсутствующие справа; дубликаты удаляются |

Форм `INTERSECT ALL`, `MINUS ALL` и `EXCEPT` нет. Слово `EXCEPT` не является
синонимом `MINUS`.

Правила:

- все операторы имеют одинаковый приоритет и выполняются слева направо;
- круглые скобки вокруг `query_expression` меняют группировку;
- число целевых выражений в каждой ветви должно совпадать;
- имена столбцов результата берутся из первой ветви;
- для `UNION`, `INTERSECT` и `MINUS` соответствующие типы должны быть
  сравнимыми; `UNION ALL` выполняет приведение к общему типу, но списки и
  `_PROWID` всё равно запрещены;
- `ORDER BY` относится ко всему результату и допускает только имя или позицию
  столбца первой ветви, не произвольное выражение;
- `LIMIT`/`LOOP` также относятся ко всему результату;
- `FOR UPDATE` с set-операторами запрещён.

Пример левой ассоциативности:

```sql
-- Результат: 1 и 2. Сначала (1 MINUS 2), затем UNION 2.
SELECT 1 AS x FROM DUAL
MINUS SELECT 2 FROM DUAL
UNION SELECT 2 FROM DUAL;

-- Результат: 1. Сначала (1 UNION ALL 2), затем MINUS 2.
SELECT 1 AS x FROM DUAL
UNION ALL SELECT 2 FROM DUAL
MINUS SELECT 2 FROM DUAL;
```

Глубина дерева set-операторов ограничена свойством
`__MAX_SET_OP_RECURSION_DEPTH`: по умолчанию 1024, допустимый диапазон
128…16384. Превышение возвращает ошибку достижения максимальной глубины.

## 5. WITH

`WITH` задаёт общие табличные выражения (CTE), видимые в основном запросе и
другом CTE того же оператора.

```sql
WITH q1 [(column [, ...])] AS (select_statement)
   , q2 [(column [, ...])] AS (select_statement)
SELECT ...
```

### 5.1. Обычные CTE

Правила:

- ключевое слово `RECURSIVE` не используется;
- список псевдонимов столбцов необязателен; если он задан, число имен должно
  совпадать с числом целевых выражений CTE; CTE не может содержать более 1024
  столбцов;
- CTE обрабатываются в порядке написания: следующий CTE может ссылаться на
  предыдущие, но не на последующие;
- имя CTE имеет приоритет над одноимённой базовой таблицей в своей области
  видимости;
- обычный CTE можно использовать несколько раз;
- тело CTE — `select_statement`: оно может содержать `ORDER BY`, `LIMIT` или
  `LOOP`, но не другой ведущий `WITH` и не `FOR UPDATE`;
- `WITH` допускается перед основным запросом, внутри inline view и внутри
  скалярного подзапроса;
- материализация CTE не гарантирована; оптимизатор может сливать запрос или выполнить
  материализацию по плану.

```sql
WITH q1 AS (SELECT id, val FROM T WHERE grp = 1),
     q2 AS (SELECT * FROM q1)
SELECT * FROM q2 ORDER BY id;
```

### 5.2. Рекурсивные CTE

Рекурсивным CTE становится при ссылке на собственное имя. Для него обязательны
псевдонимы столбцов и верхнеуровневый `UNION ALL` ровно из двух ветвей:

```sql
WITH REC(n) AS (
    SELECT 1 FROM DUAL
    UNION ALL
    SELECT n + 1 FROM REC WHERE n < 4
)
SELECT n FROM REC ORDER BY n;
```

Ограничения:

| Условие | Требование |
|---|---|
| Оператор | Только `UNION ALL` |
| Число ветвей | Ровно две |
| Список столбцов | Обязателен |
| Опорная ветвь | Не ссылается на CTE |
| Рекурсивная ветвь | Ссылается на CTE непосредственно в `FROM` |
| Число ссылок на себя в рекурсивной ветви | Одна |
| Косвенная рекурсия через subquery/view | Запрещена |
| `DISTINCT`, `GROUP BY`, `GROUPING SETS`, `CONNECT BY`, `HAVING`, агрегаты в рекурсивной ветви | Запрещены |
| Повторное имя CTE в списке `WITH` | Запрещено |

Дополнительные стандартные предложения `SEARCH DEPTH FIRST`, `SEARCH BREADTH
FIRST` и `CYCLE` в рекурсивном CTE не поддерживаются.

Тип и точность столбцов рекурсивного CTE определяются опорной ветвью; значения
рекурсивной ветви приводятся к ним. Запись предыдущей строки в саму таблицу в
одном оператосе не выполняется: рекурсия работает с промежуточным набором.

Максимальная глубина рекурсии задаётся свойством
`RECURSION_LEVEL_MAXIMUM`: по умолчанию 1000, минимум 1, максимум
`4294967295`. При превышении возвращается `ERR-3144A`.

В проверенной сборке рекурсивная ветвь с внутренним соединением выполнялась,
как и обычный `LEFT JOIN`; текст ошибки `ERR-31447` всё ещё утверждает общий
запрет `JOIN`. До уточнения этой несогласованности для рекурсии следует
предпочитать простую прямую ссылку без соединений.

## 6. FROM и соединения

### 6.1. Ссылки на таблицы

```sql
table_reference:
    [schema.]table
      [PARTITION (partition)]
      [PIVOT (...) | UNPIVOT ...]
      [[AS] alias]
  | (select_or_with_select_statement)
      [PIVOT (...) | UNPIVOT ...]
      [[AS] alias]
  | LATERAL (select_or_with_select_statement)
      [PIVOT (...) | UNPIVOT ...]
      [[AS] alias]
  | table [[AS] alias]
      { INNER | LEFT [OUTER] | RIGHT [OUTER] | FULL [OUTER] }
      JOIN table [[AS] alias] ON expression
  | table [[AS] alias]
      { CROSS | OUTER } APPLY single_table_reference [[AS] alias]
  | remote_table@link [[AS] alias]
  | REMOTE_TABLE(link, 'remote_query') [[AS] alias]
  | TABLE(table_function_argument) [[AS] alias]
```

`PARTITION(partition)` выбирает одну секцию секционированной таблицы. Для
обычной несекционированной таблицы такая форма неприменима. Чтение секции не
требует дополнительной привилегии сверх `SELECT` на таблицу.

Источником может быть таблица, представление, синоним, очередь, inline view,
табличная функция или удалённая таблица. Fixed/dump-таблицы и performance views
описаны в разделе служебных форм.

### 6.2. Соединения ANSI

```sql
left_reference
[INNER] JOIN right_reference ON condition

left_reference
{ LEFT | RIGHT | FULL } [OUTER] JOIN right_reference ON condition
```

`OUTER` необязательно. `ON` обязательно для каждой формы `JOIN` и должно быть
предикатом. В `ON` запрещены агрегатные функции и последовательности. LOB-столбцы
не могут участвовать в условии соединения; попытка сравнения возвращает ошибку
преобразования `ERR-2100C`.

| Форма | Результат |
|---|---|
| `INNER JOIN` / `JOIN` | Только совпадающие строки |
| `LEFT OUTER JOIN` | Все строки левой части; отсутствующие справа — `NULL` |
| `RIGHT OUTER JOIN` | Все строки правой части; отсутствующие слева — `NULL` |
| `FULL OUTER JOIN` | Объединение левой и правой частей с `NULL` для отсутствующих строк |

```sql
SELECT a.id, a.val, b.val
FROM A a
LEFT OUTER JOIN B b ON a.id = b.id
ORDER BY a.id;
```

Не поддерживаются формы `CROSS JOIN`, `NATURAL JOIN`, `JOIN ... USING`,
`STRAIGHT_JOIN` и `PARTITION` с несколькими секциями. Декартово произведение
задаётся запятой: `FROM A, B`.

`Semi join` и `anti join` — не отдельные ключевые слова синтаксиса, а способы
выполнения `EXISTS`/`IN` и `NOT EXISTS`/`NOT IN`. Semi join возвращает каждую
строку левой части не более одного раза, даже если справа несколько совпадений;
anti join возвращает строки левой части без совпадений справа.

### 6.3. Запятая и Oracle outer join

Запятая между источниками означает декартово произведение; соединение обычно
задаётся в `WHERE`:

```sql
SELECT a.id, a.val, b.val
FROM A a, B b
WHERE a.id = b.id;
```

Поддерживается также устаревший Oracle-оператор `(+)`, размещаемый после ссылки
на столбец:

```sql
SELECT a.id, a.val, b.val
FROM A a, B b
WHERE a.id = b.id (+)
ORDER BY a.id;
```

Этот пример эквивалентен `LEFT OUTER JOIN`. Оператор `(+)` недопустим в целевом
списке. Для новых запросов предпочтительны явные ANSI-соединения: они яснее
показывают направление внешнего соединения и лучше поддаются проверке.

### 6.4. LATERAL, CROSS APPLY и OUTER APPLY

`LATERAL` разрешает inline view ссылаться на источники, расположенные перед ним
в том же `FROM`:

```sql
SELECT a.id, x.val
FROM A a,
     LATERAL (SELECT b.val FROM B b WHERE b.id = a.id) x
ORDER BY a.id;
```

Запятая перед `LATERAL` даёт внутреннюю семантику: строки `A` без совпадений не
возвращаются. `CROSS APPLY` эквивалентен этому варианту:

```sql
SELECT a.id, x.val
FROM A a
CROSS APPLY (SELECT b.val FROM B b WHERE b.id = a.id) x
ORDER BY a.id;
```

`OUTER APPLY` сохраняет строки левой части и заполняет отсутствующие столбцы
правой части значением `NULL`:

```sql
SELECT a.id, x.val
FROM A a
OUTER APPLY (SELECT b.val FROM B b WHERE b.id = a.id) x
ORDER BY a.id;
```

Ограничения:

- правая часть `APPLY` — одна ссылка на источник, а не список через запятую;
- `APPLY` не использует `ON`; условие размещается внутри inline view;
- одновременное указание `LATERAL` и `APPLY` для одного источника запрещено;
- forward reference на следующий источник `FROM` недоступен;
- `RIGHT OUTER JOIN` и `FULL OUTER JOIN` между коррелированным lateral view и
  левым объектом запрещены (`ERR-31409`).

В проверенной сборке DBVM fixed table, `PIVOT` и `UNPIVOT` внутри lateral view
выполняются.

### 6.5. Inline views

```sql
(SELECT ... [ORDER BY ...] [LIMIT ...] [LOOP ...]) [[AS] alias]
```

Inline view является источником со столбцами результата внутреннего запроса.
Псевдоним практически необходим для обращения к его столбцам. Внутренний
`ORDER BY` допускается, но без внешнего `ORDER BY` он не гарантирует порядок
окончательного результата.

```sql
SELECT q.id, q.val
FROM (SELECT id, val FROM T WHERE grp = 1) q
ORDER BY q.id;
```

### 6.6. Табличные функции

```sql
TABLE(function_call)
TABLE(schema.function_call)
TABLE(collection_expression)
TABLE(VC2COLL(expression [, ...]))
```

В текущей реализации табличной функцией считается функция, возвращающая:

- `ASSOCIATIVE ARRAY` скалярного типа;
- `LIST`;
- `RECORD`/`ROW TYPE`;
- `ASSOCIATIVE ARRAY` записей.

Для массива скаляров и списка создаётся один столбец `COLUMN_VALUE`. Для
записи создаются столбцы с именами её полей. Пустая коллекция даёт ноль строк.

```sql
SELECT * FROM TABLE(F_ARR(3)) ORDER BY 1;
SELECT * FROM TABLE(VC2COLL('a', 'b')) ORDER BY 1;
```

Простые скалярные функции в `FROM` без `TABLE(...)` не поддерживаются.
Неустойчивость табличных функций в длинной последовательности запросов
описана в разделе [Нерешённые вопросы](#19-нерешённые-вопросы-и-дефекты).

### 6.7. Удалённые таблицы

Две рабочие формы:

```sql
SELECT * FROM remote_table@link [[AS] alias];
SELECT * FROM REMOTE_TABLE(link, 'remote SELECT statement') [[AS] alias];
```

`link` — имя database link, `remote_table` — имя таблицы на удалённой стороне.
У формы `REMOTE_TABLE` запрос передаётся строковым литералом. Метаданные
результата получаются с удалённой стороны, поэтому число и имена столбцов
определяются удалённым запросом.

Для удалённых таблиц отключено локальное кэширование плана. Форма
`REMOTE_TABLE_STORE` присутствует в грамматике, но в проверенной сборке
отклоняется синтаксической ошибкой; использовать её не следует.

## 7. WHERE и подзапросы

`WHERE` фильтрует строки до группировки, агрегации, оконных функций и
сортировки. Агрегатные функции непосредственно в `WHERE` запрещены; для фильтра
групп применяется `HAVING`. Последовательности в `WHERE` запрещены.

Подзапросы допустимы:

- как скалярное целевое выражение;
- в сравнении с `ALL`/`ANY`/`SOME`;
- в `IN`/`NOT IN`;
- в `EXISTS`/`NOT EXISTS` и `UNIQUE`;
- как коррелированное условие, ссылающееся на текущий внешний запрос;
- как inline view в `FROM`;
- с собственным `WITH`.

Скалярный подзапрос возвращает `NULL`, если строк нет, и вызывает `ERR-31002`,
если строк больше одной. Подзапрос в `GROUP BY` запрещён. Внутри скалярного
подзапроса `ORDER BY` не размещается; для упорядочивания используется inline
view. `LIMIT` внутри подзапроса допустим.

```sql
SELECT id, (SELECT MAX(n) FROM T) AS max_n FROM T;

SELECT id
FROM T
WHERE EXISTS (SELECT 1 FROM B b WHERE b.id = T.id)
ORDER BY id;

SELECT id
FROM T
WHERE n > ANY (SELECT n FROM T WHERE id IN (1, 2))
ORDER BY id;
```

## 8. GROUP BY и HAVING

### 8.1. Обычная группировка

```sql
GROUP BY expression [, ...]
HAVING expression
```

В `GROUP BY` допускаются столбцы и вычисляемые выражения. Не допускаются:

- псевдонимы столбцов списка `SELECT`;
- порядковые номера: `GROUP BY 1` означает константу `1`, а не первый столбец;
- агрегатные функции;
- подзапросы;
- последовательности;
- LOB, binary/geometry, `_PROWID`;
- списки, логические и сравнивающие выражения;
- типы `BOOLEAN`, `ROW`, `RECORD`, `ASSOCIATIVE ARRAY`, `REF CURSOR`.

При наличии `GROUP BY` список `SELECT` может содержать константы, выражения
группировки, агрегаты и функции от них. Столбец, не входящий в группировку и не
используемый агрегатом, вызывает `ERR-3105C`.

Если `GROUP BY` отсутствует, но есть агрегат или `HAVING`, весь результат
считается одной группой. `SELECT COUNT(*) FROM T HAVING COUNT(*) > 1` допустим.
Обратный случай — неагрегатный столбец рядом с агрегатом без `GROUP BY` —
недопустим.

`HAVING` выполняется после группировки и также должен быть предикатом. В нём
допустимы агрегаты и выражения группировки. Вложенный агрегат в списке `SELECT`
в проверенной сборке отклоняется; конструкции вида `SUM(SUM(n))` не следует
использовать без отдельной проверки.

### 8.2. Агрегатные функции

Общая форма:

```sql
function_name([ALL | DISTINCT] expression)
function_name(*)          -- для COUNT
COUNT(ALL *)
```

Основные группы:

| Функции | Назначение |
|---|---|
| `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` | Количество, сумма, среднее, минимум, максимум |
| `STDDEV`, `STDDEV_POP`, `STDDEV_SAMP` | Среднеквадратическое отклонение |
| `VARIANCE`, `VAR_POP`, `VAR_SAMP` | Дисперсия |
| `COVAR_POP`, `COVAR_SAMP`, `CORR` | Ковариация и корреляция |
| `STATS_ONE_WAY_ANOVA(group_expr, value_expr [, option])` | Однофакторный дисперсионный анализ; `option` выбирает возвращаемую статистику |
| `GROUP_CONCAT` | Конкатенация строковых значений |
| `LISTAGG`, `MEDIAN`, `PERCENTILE_CONT`, `PERCENTILE_DISC` | Упорядоченные агрегаты, обычно с `WITHIN GROUP` |
| `RANK`, `PERCENT_RANK`, `CUME_DIST` | Гипотетические агрегаты с `WITHIN GROUP` |

Агрегаты игнорируют `NULL`, кроме `COUNT(*)`, который считает строки. На пустом
наборе `COUNT` возвращает 0, а остальные обычные агрегаты — `NULL`.
`DISTINCT` внутри агрегата устраняет повторяющиеся аргументы до вычисления.

Для `STATS_ONE_WAY_ANOVA` третий аргумент — строковая константа: по умолчанию
`SIG`; также допустимы `SUM_SQUARES_BETWEEN`, `SUM_SQUARES_WITHIN`, `DF_BETWEEN`,
`DF_WITHIN`, `MEAN_SQUARES_BETWEEN`, `MEAN_SQUARES_WITHIN` и `F_RATIO`.

### 8.3. ROLLUP, CUBE и GROUPING SETS

```sql
GROUP BY expression [, ...] [WITH ROLLUP]
GROUP BY ROLLUP(expression [, ...]) [other_normal_expression ...]
GROUP BY CUBE(expression [, ...]) [other_normal_expression ...]
GROUP BY GROUPING SETS
       (grouping_element [, grouping_element ...])
```

`grouping_element` — обычное выражение, `ROLLUP(...)`, `CUBE(...)` или `()`.
Пустая скобка задаёт итоговую группу по всему набору.

| Форма | Группы |
|---|---|
| Обычный `GROUP BY a, b` | Только сочетание `a, b` |
| `ROLLUP(a, b)` | `(a,b)`, `(a)`, `()` |
| `CUBE(a, b)` | `(a,b)`, `(a)`, `(b)`, `()` |
| `GROUPING SETS((a,b), (a), ())` | Только указанные сочетания |
| `GROUP BY a, b WITH ROLLUP` | Эквивалент `ROLLUP(a, b)` с учётом всех выражений списка |

Внутри `ROLLUP`, `CUBE` и `GROUPING SETS` поддерживаются составные элементы —
несколько столбцов во внутренних скобках рассматриваются как одна группа:

```sql
ROLLUP((a, b), (c, d))       -- (a,b,c,d), (a,b), ()
CUBE((a, b), (c, d))         -- (a,b,c,d), (a,b), (c,d), ()
GROUPING SETS((a, b), (c, d)) -- только (a,b) и (c,d)
```

Выражения вне расширенной формы сочетаются с каждым её набором. Например,
`GROUP BY a, ROLLUP(b, c), d` формирует группы `(a,d,b,c)`, `(a,d,b)` и `(a,d)`.
Для `n` элементов `ROLLUP` создаёт `n+1` наборов, а `CUBE` — `2^n`; составной
элемент считается одним элементом.

Ограничения:

- расширенная форма `ROLLUP`, `CUBE` или `GROUPING SETS` может встречаться не
  более одного раза в `GROUP BY`;
- `CUBE` допускает не более 15 выражений; сервер также ограничивает число
  раскрытых столбцов CUBE 60;
- оконные функции нельзя сочетать с расширенной группировкой в одном запросном
  блоке;
- агрегатная функция, принимающая подзапрос аргументом, запрещена в `ROLLUP` и
  `CUBE` (`ERR-31183`); в `GROUPING SETS` и обычном запросе такой агрегат в
  проверенной сборке допустим;
- вложенный агрегат с `GROUPING SETS` запрещён (`ERR-3140C`);
- `GROUPING(expr)` возвращает 0 для подробной группы и 1 для свернутой группы;

```sql
SELECT grp, val, COUNT(*) AS cnt
FROM T
GROUP BY GROUPING SETS((grp, val), (grp), ())
ORDER BY grp, val;

SELECT grp, GROUPING(grp) AS g, COUNT(*) AS cnt
FROM T
GROUP BY ROLLUP(grp)
ORDER BY grp;
```

В проверенной сборке `GROUPING(grp)` вне `ROLLUP`/`CUBE`/`GROUPING SETS`
возвращает 0, хотя текст отдельной ошибки описывает это как запрещённое
использование. Для итоговых групп NULL в значении группировки — обычный
результат; отличить подробную группу с NULL от свернутой помогает `GROUPING`.

В проверенной сборке запрет действует для `ROLLUP` и `CUBE`, но `GROUPING SETS`
допускает агрегат с подзапросом аргументом.

`NULLS FIRST`/`NULLS LAST` в `ORDER BY` того же блока с `GROUPING SETS` в
проверенной сборке вызывают синтаксическую ошибку. Рабочий обход — внешний
запрос:

```sql
SELECT *
FROM (
    SELECT grp, val, COUNT(*) AS cnt
    FROM T
    GROUP BY GROUPING SETS((grp, val), (grp), ())
) q
ORDER BY grp NULLS LAST, val NULLS LAST;
```

## 9. Оконные функции

### 9.1. Синтаксис OVER

```sql
analytic_function
OVER (
    [PARTITION BY expression [, ...]]
    [ORDER BY expression [ASC | DESC] [NULLS FIRST | NULLS LAST] [, ...]]
    [{ ROWS | RANGE } frame]
)
```

Оконная функция вычисляется для каждой строки внутри раздела. Без `PARTITION BY`
раздел один — весь результат запросного блока. Без явной рамки:

- при наличии `ORDER BY` рамка по умолчанию — от начала раздела до текущей
  строки;
- без `ORDER BY` функция обычно работает по всему разделу.

Ограничения:

- `OVER` допустим только для поддерживаемых агрегатных/аналитических функций;
- оконная функция допускается в списке `SELECT` и `ORDER BY`, но не в `WHERE`,
  `ON`, `GROUP BY`, `HAVING`, `START WITH` и `CONNECT BY`;
-ranking-функции `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `NTILE`, `LAG` и `LEAD`
  требуют `ORDER BY` внутри `OVER`;
- аргументы и выражения `PARTITION BY`/`ORDER BY` не могут содержать другую
  оконную функцию;
- LOB, binary/geometry и списки в выражениях раздела запрещены;
- явная рамка требует `ORDER BY` внутри `OVER` и допускается не для всех
  аналитических функций; неподдерживаемая функция отклоняется;
- именованных окон (`WINDOW w AS ...`), `GROUPS`, `EXCLUDE` и `FILTER` нет.

`QUALIFY` также не поддерживается. Чтобы отфильтровать результат оконной
функции, поместите запрос с `OVER` во внешний inline view и задайте условие во
внешнем `WHERE`.

```sql
SELECT id, grp,
       ROW_NUMBER() OVER (PARTITION BY grp ORDER BY id) AS rn,
       SUM(n) OVER (PARTITION BY grp ORDER BY id
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running
FROM T
ORDER BY id;
```

### 9.2. Рамки окна

```sql
{ ROWS | RANGE }
{ BETWEEN start_point AND end_point
  | start_point }

start_point:
    UNBOUNDED PRECEDING
  | CURRENT ROW
  | number PRECEDING
  | number FOLLOWING
  | INTERVAL number { DAY | YEAR | HOUR | MONTH | MINUTE | SECOND }
        { PRECEDING | FOLLOWING }

end_point:
    UNBOUNDED FOLLOWING
  | CURRENT ROW
  | number PRECEDING
  | number FOLLOWING
  | INTERVAL number { DAY | YEAR | HOUR | MONTH | MINUTE | SECOND }
        { PRECEDING | FOLLOWING }
```

`ROWS` считает физические строки; `RANGE` использует диапазон значений
выражения `ORDER BY`. Интервальные границы допустимы для `RANGE`, но не для
`ROWS`. Отрицательное число в границе не записывается: направление задаётся
`PRECEDING`/`FOLLOWING`.

Краткая форма `ROWS 2 PRECEDING` означает `BETWEEN 2 PRECEDING AND CURRENT ROW`.
Начало не может быть после конца; например, `BETWEEN 1 FOLLOWING AND 1 PRECEDING`
возвращает `ERR-313A1`.

### 9.3. Функции

| Функция | Аргументы и поведение |
|---|---|
| `ROW_NUMBER()` | Последовательный номер строки в разделе |
| `RANK()` | Ранг с пропусками после равных значений |
| `DENSE_RANK()` | Ранг без пропусков |
| `NTILE(n)` | Распределяет строки раздела по `n` группам |
| `LAG(expr [, offset [, default]])` | Значение из предыдущей строки; offset по умолчанию 1 |
| `LEAD(expr [, offset [, default]])` | Значение из следующей строки; offset по умолчанию 1 |
| `FIRST_VALUE(expr)` | Первое значение рамки |
| `LAST_VALUE(expr)` | Последнее значение рамки |
| `NTH_VALUE(expr, n)` | Значение с позицией `n`, считая от начала рамки; `n >= 1` |
| `RATIO_TO_REPORT(expr)` | Отношение значения к сумме раздела; `ORDER BY` внутри `OVER` запрещён |
| `SUM`, `AVG`, `MIN`, `MAX`, `COUNT`, `MEDIAN`, `GROUP_CONCAT`, `LISTAGG`, `PERCENTILE_CONT`, `PERCENTILE_DISC`, `CORR`, `COVAR_POP`, `COVAR_SAMP`, `STDDEV`, `STDDEV_POP`, `STDDEV_SAMP`, `VARIANCE`, `VAR_POP`, `VAR_SAMP` | Вычисляются по рамке |

Для `LAG`, `LEAD`, `FIRST_VALUE`, `LAST_VALUE` и `NTH_VALUE` перед `OVER`
допускается `IGNORE NULLS`:

```sql
SELECT id,
       LAG(n) IGNORE NULLS OVER (ORDER BY id) AS prev_n,
       FIRST_VALUE(val) IGNORE NULLS OVER (ORDER BY id) AS first_val
FROM T
ORDER BY id;
```

Поддерживаются также эквивалентные имена `LAG_IGNORE_NULLS`, `LEAD_IGNORE_NULLS`,
`FIRST_VALUE_IGNORE_NULLS`, `LAST_VALUE_IGNORE_NULLS` и `NTH_VALUE_IGNORE_NULLS`.
В проверенной сборке `FIRST_VALUE_IGNORE_NULLS(...) OVER` и
`LAG_IGNORE_NULLS(...) OVER` выполняются.

### 9.4. WITHIN GROUP и KEEP

`WITHIN GROUP` задаёт отдельную сортировку для упорядоченного агрегата:

```sql
LISTAGG(val, ',') WITHIN GROUP (ORDER BY id) AS vals
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY n) AS median
PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY n) AS percentile
RANK(n) WITHIN GROUP (ORDER BY n) AS hypothetical_rank
```

Внутри `WITHIN GROUP` допустимы `ASC`/`DESC` и `NULLS FIRST`/`NULLS LAST`.
`WITHIN GROUP` не заменяет `OVER`: первые функции являются агрегатами,
упорядочивающими весь набор группы.

`LISTAGG`, `PERCENTILE_CONT` и `PERCENTILE_DISC` могут использоваться и как
оконные функции, но для них требуется сочетание `WITHIN GROUP ... OVER (...)`.
В частности, `LISTAGG(...) OVER (...)` без `WITHIN GROUP` возвращает `ERR-21064`.
`GROUP_CONCAT` и `MEDIAN` допускают `OVER` без `WITHIN GROUP`.

`KEEP` выбирает первое или последнее значение внутри группы по ранжированию:

```sql
MIN(val) KEEP (DENSE_RANK FIRST ORDER BY id) AS first_val
MAX(val) KEEP (DENSE_RANK LAST ORDER BY id DESC) AS last_val
```

Допустимы только варианты `DENSE_RANK FIRST` и `DENSE_RANK LAST`. `KEEP`
поддерживается для совместимых агрегатов `MIN`, `MAX`, `SUM`, `AVG`, `COUNT`,
`VARIANCE` и `STDDEV`; одновременный `ORDER BY` внутри `OVER` для `KEEP`-варианта
запрещён. Список `ORDER BY` внутри `KEEP` ограничен 32 выражениями.

## 10. Иерархические запросы

```sql
SELECT ...
FROM table_or_view
[WHERE ...]
[START WITH condition
 CONNECT BY condition [IGNORE LOOP]
 | CONNECT BY [NOCYCLE] condition [IGNORE LOOP] [START WITH condition]]
[GROUP BY ...]
[HAVING ...]
[ORDER [SIBLINGS] BY ...]
```

`START WITH` необязателен и может размещаться до или после `CONNECT BY`.
`CONNECT BY` задаёт переход от родительской строки к дочерней. `PRIOR` помечает
значение из родительской строки:

Если `START WITH` отсутствует, корневыми считаются все строки источника; одна и
та же строка может поэтому встретиться в результате несколько раз на разных
путях. Обычный `ORDER BY` и `GROUP BY` заменяют иерархический порядок общим
порядком обработки; `ORDER SIBLINGS BY` сохраняет дерево и сортирует только
сиблингов.

```sql
SELECT id, parent_id, LEVEL,
       CONNECT_BY_ISLEAF AS leaf,
       CONNECT_BY_ROOT name AS root_name,
       SYS_CONNECT_BY_PATH(name, '/') AS path
FROM HIER
START WITH parent_id IS NULL
CONNECT BY PRIOR id = parent_id
ORDER BY id;
```

| Средство | Поведение |
|---|---|
| `LEVEL` | `BIGINT`, корневая строка имеет уровень 1 |
| `PRIOR expr` | Выражение родительской строки |
| `CONNECT_BY_ROOT column` | Значение столбца в корне текущей иерархии |
| `CONNECT_BY_ISLEAF` | 1 для листа, 0 для строки с детьми |
| `SYS_CONNECT_BY_PATH(expr, delimiter)` | Путь от корня к текущей строке |
| `CONNECT BY NOCYCLE` | Не разворачивать уже встреченные строки |
| `IGNORE LOOP` | Эквивалентное подавление цикла |
| `ORDER SIBLINGS BY` | Сортировка внутри группы сиблингов без нарушения дерева |

`SYS_CONNECT_BY_PATH` возвращает `VARCHAR` размера свойства
`SYS_CONNECT_BY_PATH_PRECISION`: по умолчанию 4000, диапазон 1…32000.

Ограничения:

- без `NOCYCLE`/`IGNORE LOOP` обнаруженный цикл вызывает `ERR-311A4`;
- `PRIOR` требует наличия `CONNECT BY`; без него возвращается `ERR-311A3`;
- `PRIOR` и агрегаты запрещены в `START WITH`;
- агрегаты запрещены в `CONNECT BY`;
- скалярный подзапрос в условии `CONNECT BY` в проверенной сборке допускается;
- `LEVEL` допустим в `SELECT`, `WHERE`, `ORDER BY`, `GROUP BY` и `HAVING`;
- `CONNECT_BY_ISLEAF` запрещён в `START WITH` и `CONNECT BY`;
- `CONNECT_BY_ROOT` и `SYS_CONNECT_BY_PATH` требуют `CONNECT BY` и запрещены
  внутри `START WITH`/`CONNECT BY`;
- `ORDER SIBLINGS BY` допустим только для иерархического запроса; псевдостолбцы
  в нём запрещены;
- `FOR UPDATE` с иерархией и LOB-предикатами ограничен.

В проверенной сборке иерархический запрос работал и над представлением, и над
inline view. Формы `JOIN` и скалярные подзапросы в `CONNECT BY` также выполняются.
Смысл `PRIOR` в многотабличном запросе требует особой аккуратности; для однозначного
дерева следует использовать один источник.

## 11. PIVOT и UNPIVOT

### 11.1. PIVOT

```sql
table [PARTITION (...)]
PIVOT (
    aggregate(expression) [[AS] aggregate_alias]
  [, aggregate(expression) [[AS] aggregate_alias] ...]
    FOR column
    IN (constant [[AS] value_alias]
       [, constant [[AS] value_alias] ...])
)
[[AS] alias]
```

`PIVOT` превращает значения одного столбца в столбцы результата. Столбцы, не
участвующие в `FOR`/`IN`, остаются в результате и образуют группировку строк.
В качестве агрегатов допускаются только агрегатные функции, включая `COUNT(*)`.
Один столбец `FOR`; круглые скобки вокруг него необязательны. Значения `IN` —
константы с необязательным унарным `+` или `−`; бинарные арифметические
выражения (`10+0`, `10*1`) не допускаются.

```sql
SELECT *
FROM PIV
PIVOT(SUM(q1) FOR q1 IN (10 AS q10, 11 AS q11))
ORDER BY id;

SELECT *
FROM PIV
PIVOT(SUM(q1) AS s, COUNT(*) AS c
      FOR q1 IN (10 AS q10, 11 AS q11))
ORDER BY id;
```

Правила имён создаваемых столбцов:

| Псевдоним агрегата | Псевдоним значения | Имя столбца |
|---|---|---|
| Нет | Нет | Значение `IN` |
| Есть | Нет | `значение_псевдоним_агрегата` |
| Нет | Есть | Псевдоним значения |
| Есть | Есть | `псевдоним_значения_псевдоним_агрегата` |

Если несколько агрегатов используются без псевдонимов, имена могут совпасть;
сервер возвращает `ERR-31343`. Явные псевдонимы агрегатов и значений устраняют
эту неоднозначность. Длина созданного имени ограничена 128 байтами.

### 11.2. UNPIVOT

```sql
table
UNPIVOT [INCLUDE NULLS | EXCLUDE NULLS]
(
    (value_column [, ...])
    FOR (measure_column [, ...])
    IN ((source_column [, ...]) [AS (constant_alias [, ...])]
       [, (source_column [, ...]) [AS (constant_alias [, ...])] ...])
)
[[AS] alias]
```

Скобки вокруг одиночных `value_column` и `measure_column` необязательны.
`UNPIVOT` превращает несколько исходных столбцов в строки; остальные столбцы
повторяются для каждой созданной строки. По умолчанию применяется `EXCLUDE
NULLS`: строки с `NULL` во всех значениях текущего элемента не создаются.
`INCLUDE NULLS` сохраняет их.

```sql
SELECT *
FROM PIV
UNPIVOT(qval FOR qname IN (q1 AS 'Q1', q2 AS 'Q2', q3 AS 'Q3'))
ORDER BY id, qname;

SELECT *
FROM PIV
UNPIVOT INCLUDE NULLS
       (qval FOR qname IN (q1 AS 'Q1', q2 AS 'Q2', q3 AS 'Q3'))
ORDER BY id, qname;
```

Если `AS` отсутствует, именем метки становится имя исходного столбца. Псевдоним
метки — константа или константное арифметическое выражение, обычно строка.
Число value-, measure- и source-столбцов в каждом элементе `IN` должно совпадать;
иначе возвращается `ERR-3142D`. Исходный столбец, преобразованный `UNPIVOT`, не
может быть затем выбран непосредственно как столбец преобразованного источника
(`ERR-3142E`).

Для одного источника допускается либо `PIVOT`, либо `UNPIVOT`, но не обе формы
одновременно. XML-варианта `PIVOT XML` нет.

## 12. ORDER BY

```sql
ORDER BY expression [ASC | DESC] [NULLS FIRST | NULLS LAST] [, ...]
ORDER SIBLINGS BY expression [ASC | DESC] [NULLS FIRST | NULLS LAST] [, ...]
```

Правила:

- положительный целый литерал означает позицию столбца в списке `SELECT`;
- позиция вне диапазона возвращает `ERR-3105E`;
- направление по умолчанию — `ASC`;
- псевдоним целевого столбца допустим; он раскрывается в целевое выражение;
- при `GROUP BY` допустимы константы, выражения группы, агрегаты и их
  комбинации;
- при `DISTINCT` допустимо выбранное выражение, константа, скалярный подзапрос
  или комбинация выбранных выражений; каждый используемый столбец должен входить
  в список `SELECT`;
- после set-оператора допускаются только имя или позиция выходного столбца;
- `ORDER BY` задаётся один раз для всего `SELECT`; внутри скалярного подзапроса
  он не размещается, а inline view может иметь собственный `ORDER BY`;
- `NULLS FIRST`/`NULLS LAST` задают положение NULL однозначно. Без явного
  указания NULL размещаются последними при сортировке без индекса. При
  использовании ascending index NULL также последние для `ASC`, но становятся
  первыми для `DESC`;
- константные ключи сортировки удаляются из плана;
- без `ORDER BY` порядок не гарантируется.

В `ORDER BY` запрещены LOB, binary/geometry, `_PROWID`, `BOOLEAN`, `ROW`,
`RECORD`, `ASSOCIATIVE ARRAY`, `REF CURSOR`, списки, логические и сравнивающие
выражения, а также подзапрос, возвращающий более одного столбца.

```sql
SELECT id, val FROM T ORDER BY id DESC NULLS LAST;
SELECT id AS ident FROM T ORDER BY ident;
SELECT grp, COUNT(*) AS cnt FROM T GROUP BY grp ORDER BY cnt DESC;
```

## 13. TOP, LIMIT и LOOP

### 13.1. TOP

```sql
SELECT [ALL | DISTINCT] TOP number target_list ...
SELECT [ALL | DISTINCT] TOP (number) target_list ...
SELECT [ALL | DISTINCT] TOP 100 PERCENT target_list ...
```

`TOP n` оставляет первые `n` строк запросного блока после его обычной обработки.
`TOP 0` возвращает ноль строк. `TOP 100 PERCENT` снимает ограничение. Форма
`TOP ALL` не поддерживается. Аргумент `n` — неотрицательное целое, литерал или
переменная PSM/host variable; произвольное арифметическое выражение в `TOP` не
задаётся.

`TOP` находится внутри каждого блока `SELECT`, поэтому в set-запросе может
применяться к отдельным ветвям. Для ограничения всего результата используйте
`LIMIT`. Совместное использование `TOP` и `LIMIT` в одном операторе в
проверенной сборке даёт синтаксическую ошибку. Форм `FETCH FIRST`,
`FETCH NEXT` и `OFFSET ... FETCH` нет; ограничение задаётся только `TOP` или
`LIMIT`.

### 13.2. LIMIT

```sql
LIMIT count
LIMIT start, count
LIMIT count OFFSET start
```

Число должно быть неотрицательным целым, приводимым к `BIGINT`. Выражение,
переменная PSM или host variable допускаются там, где разрешён соответствующий
контекст; последовательности и подзапросы в `LIMIT` запрещены.

**В DBVM `LIMIT` задаёт 1-номера строк, а не стандартную пару `offset,count`.**

| Форма | Диапазон возвращаемых строк |
|---|---|
| `LIMIT 2` | Строки 1 и 2 |
| `LIMIT 2, 2` | Строки 2 и 3 |
| `LIMIT 2 OFFSET 2` | Строки 2 и 3 |
| `LIMIT 2 OFFSET 1` | Строки 1 и 2; первая не пропускается |
| `LIMIT 0` | Нет строк |
| `LIMIT 2, 0` | Нет строк |

В двухзначной форме первое значение — начальная 1-позиция, второе — количество
строк. Начальная позиция должна быть больше 0. Поэтому `LIMIT 0, 2` и
`LIMIT 2 OFFSET 0` возвращают `ERR-31009`. Отрицательные значения также
недопустимы.

`LIMIT` выполняется после `ORDER BY`, если он задан:

```sql
SELECT id FROM T ORDER BY id LIMIT 2, 2;  -- id = 2, 3
```

Без `ORDER BY` выборка первых строк неопределённа. Для set-запроса `LIMIT`
применяется ко всему результату после операторов множеств.

### 13.3. LOOP

`LOOP expression` — внутренняя альтернатива `LIMIT`, используемая при
преобразовании `UNPIVOT` и табличных функций:

```sql
select_statement LOOP expression
```

Она не может сочетаться с `LIMIT` в одном операторе. Последовательности и
подзапросы в выражении `LOOP` запрещены. Прямое пользовательское применение
`LOOP` с целым числом в проверенной сборке завершается `ERR-21013`; форму следует
считать служебной, а не генератором строк для прикладных запросов.

## 14. FOR UPDATE, FOR MOVE AND DELETE и WITH READ ONLY

### 14.1. FOR UPDATE

```sql
select_statement
FOR UPDATE [NOWAIT | WAIT number [SEC | MSEC | USEC]]
```

Блокирует выбранные строки до завершения транзакции. Требуется только `SELECT`
на исходную таблицу. Для простого представления блокировка распространяется на
его базовые строки.

| Вариант ожидания | Значение |
|---|---|
| Без `NOWAIT`/`WAIT` | Ожидание без явного предела |
| `NOWAIT` | Не ждать; при конфликте вернуть ошибку |
| `WAIT n` | Ждать `n` секунд |
| `WAIT n SEC` / `SECOND` | Секунды |
| `WAIT n MSEC` / `MILLISECOND` | Миллисекунды |
| `WAIT n USEC` / `MICROSECOND` | Микросекунды |

Ограничения:

- `FOR UPDATE` размещается только у основного запроса, не внутри подзапроса;
- запрещены `DISTINCT`, `GROUP BY`, `HAVING`, агрегаты и set-операторы;
- запрещены соединения и несколько источников `FROM`;
- `ORDER BY`, `TOP` и `LIMIT` сами по себе не запрещены;
- варианты `OF column`, `FOR SHARE`, `SKIP LOCKED` и `NOWAIT` с отдельным
  списком таблиц не поддерживаются.

### 14.2. FOR MOVE AND DELETE

```sql
select_statement FOR MOVE AND DELETE
```

Форма предназначена для выборочного извлечения и удаления сообщений очереди.
В `INSERT ... SELECT` она переносит сообщения в целевую таблицу. Обычный `SELECT`
из очереди только читает сообщения, а `FOR UPDATE` блокирует их, не извлекая.
Подробности приведены в разделе [DML — DEQUEUE](dml.md#8-dequeue-и-выборка-сообщений).

В текущей сборке форма не ограничена очередью и удаляет строки обычной таблицы.
До исправления использовать её только для очередей.

### 14.3. WITH READ ONLY

Грамматика принимает суффикс `WITH READ ONLY` после основного запроса, в том
числе после `FOR UPDATE`:

```sql
SELECT id FROM T WITH READ ONLY;
```

У самостоятельного `SELECT` этот суффикс не делает транзакцию read-only и не
меняет результат. Его смысл используется при создании представления, где
`WITH READ ONLY` запрещает DML через представление; см. [DDL](ddl.md).

## 15. SELECT в PSM: INTO и BULK COLLECT INTO

Внутри сохранённой процедуры, функции или пакета `SELECT` может присваивать
результат переменным:

```sql
SELECT expression [, ...]
INTO variable [, ...]
FROM ...;

SELECT expression [, ...]
BULK COLLECT INTO collection_variable [, ...]
FROM ...;
```

`INTO` размещается сразу после первого списка `SELECT`, до `FROM`. Обычный
`SELECT` в PSM без `INTO` не допускается; для чтения без присваивания
используется курсор или `EXECUTE IMMEDIATE`.

Вне PSM `INTO` предназначен для выходных host variables (`:name` или `?`),
которые связывает клиентский API или прекомпилятор. В интерактивном iSQL без
привязки переменных эта форма не используется.

Правила:

- число целевых выражений и переменных должно совпадать;
- одна переменная `RECORD`/`ROW TYPE` может соответствовать нескольким целевым
  столбцам, если число её полей совпадает;
- для `BULK COLLECT INTO` переменные должны быть `ASSOCIATIVE ARRAY`; элементы
  массива могут быть скалярами или записями;
- без `BULK COLLECT` запрос должен вернуть не более одной строки: ноль строк —
  `NO_DATA_FOUND`, больше одной — `TOO_MANY_ROWS`;
- переменная должна быть доступна для записи; константа и `IN`-параметр не
  подходят;
- `INTO` в правой ветви set-оператора и внутри подзапроса недопустим;
- `SELECT ... FOR UPDATE` можно использовать внутри PSM и в объявлении курсора.

```sql
CREATE OR REPLACE PROCEDURE P_SELECT_INTO
AS
    v INTEGER;
    s VARCHAR(20);
    TYPE t_arr IS TABLE OF INTEGER INDEX BY INTEGER;
    a t_arr;
BEGIN
    SELECT 1 INTO v FROM DUAL;
    SELECT COUNT(*) INTO v FROM T;
    SELECT id BULK COLLECT INTO a FROM T;
    SELECT val INTO s FROM T WHERE id = 1;
END;
/
```

Полный синтаксис PSM и курсоров приведён в разделе [PSM](psm.md).

## 16. Псевдостолбцы

| Имя | Тип | Поведение |
|---|---|---|
| `ROWNUM` | `BIGINT` | 1-номер строки запросного блока до сортировки |
| `LEVEL` | `BIGINT` | Уровень иерархии; вне иерархии 0 |
| `CONNECT_BY_ISLEAF` | `BIGINT` | 1 для листа, 0 для внутреннего узла |
| `PRIOR` | Оператор | Помечает родительское выражение в `CONNECT BY` |
| `_PROWID` | Скрытый идентификатор строки | Допустим в простом запросе, но не в `DISTINCT`, `GROUP BY`, `ORDER BY` и set-операторах |

`ROWNUM` нумерует строки, которые прошли остальные условия `WHERE`, а не
физические позиции таблицы. Поэтому `WHERE id = 4 AND ROWNUM = 1` может вернуть
строку `id = 4`, если она первая среди подходящих. `ROWNUM > 1` никогда не
истинно: проверка выполняется до увеличения номера. Каждая ветвь set-запроса
получает собственную нумерацию.

```sql
SELECT ROWNUM, id FROM T WHERE ROWNUM <= 2 ORDER BY id;
SELECT id FROM T WHERE id > 1 AND ROWNUM <= 2 ORDER BY id;
```

`LEVEL` вне иерархии имеет значение 0. В иерархии корень — 1, дети — 2 и далее.
`CONNECT_BY_ISLEAF`, `CONNECT_BY_ROOT` и `SYS_CONNECT_BY_PATH` без `CONNECT BY`
возвращают ошибки.

Служебные `LOOP_LEVEL` и `LOOP_VALUE` используются только преобразованными
запросами табличных функций и `UNPIVOT`; к ним относится раздел
[Служебные формы](#17-служебные-и-внутренние-формы).

## 17. Служебные и внутренние формы

Следующие конструкции не являются обычным прикладным синтаксисом `SELECT`.

### 17.1. LOOP_VALUE и LOOP_LEVEL

`LOOP` создаёт повторения строки для промежуточного плана. Внутри такого
запроса доступны:

- `LOOP_LEVEL` — `BIGINT`, текущий индекс повторения;
- `LOOP_VALUE` — значение коллекционного выражения.

Пользовательский `LOOP 3` в проверенной сборке даёт `ERR-21013`, хотя
грамматика и сообщения об ошибках допускают целый тип. Не использовать эту
форму напрямую.

### 17.2. Dump-таблицы

```sql
D$dump_table(object [, object ...]) [[AS] alias]
```

Имя dump-таблицы должно начинаться с `D$`. Элементы списка — идентификаторы
объектов, их `schema.object` варианты или целые идентификаторы; допускается
`PARTITION(partition)`. Это внутренний доступ к содержимому dump-таблиц, а не
обычная таблица приложения.

### 17.3. Shard-формы

Перед запросом и внутри него грамматика шардированного исполнителя допускает
префиксы:

```sql
SHARD
NODE[META]
NODE[DATA]
NODE[DATA()]
NODE[DATA('node1' [, 'node2' ...])]
```

Они могут использоваться как префикс всего `SELECT`, как обёртка
`shard_prefix(select_statement)` в `FROM`, а также во внутренних формах:

```sql
LIMIT FOR SHARD shard_count
```

Это формы маршрутизации по узлам шардинга. Для обычного чтения
шардированной таблицы они не нужны; синтаксис и примеры также приведены в
разделе [DML — служебные формы шардинга](dml.md#9-служебные-формы-шардинга).

## 18. Ошибки

| Код | Причина |
|---|---|
| `ERR-2100C` | Неприменимое преобразование типа, в частности при сравнении LOB в условии соединения |
| `ERR-21064` | Для `LISTAGG`/`PERCENTILE_*` отсутствует требуемый `WITHIN GROUP` |
| `ERR-31001` | Синтаксическая ошибка или недопустимая форма предложения |
| `ERR-31002` | Скалярный подзапрос вернул более одной строки |
| `ERR-31009` | Недопустимое значение или диапазон `LIMIT` |
| `ERR-31031` | Таблица или представление не найдены |
| `ERR-31058` | Столбец не найден |
| `ERR-31059` | Неоднозначное имя столбца |
| `ERR-3105A` | В `ORDER BY` после set-оператора указано имя, отсутствующее в первой ветви |
| `ERR-3105B` | Повторяющийся псевдоним целевого столбца в `ORDER BY` |
| `ERR-3105C` | Целевое выражение не является выражением группы |
| `ERR-3105E` | Недопустимая позиция в `ORDER BY` |
| `ERR-31061` | Агрегатная функция в недопустимом месте |
| `ERR-31062` | Не совпадает число столбцов ветвей set-оператора |
| `ERR-31064` | `GROUP BY`/`HAVING` с `FOR UPDATE` |
| `ERR-31065` | Агрегат с `FOR UPDATE` |
| `ERR-31066` | `DISTINCT` или set-оператор с `FOR UPDATE` |
| `ERR-3116A` | `NO_DATA_FOUND` в PSM `SELECT INTO` |
| `ERR-3116E` | `TOO_MANY_ROWS` в PSM `SELECT INTO` |
| `ERR-31185` | Подзапрос в недопустимом месте |
| `ERR-31183` | Подзапрос в агрегате `ROLLUP`/`CUBE` |
| `ERR-311A3` | `PRIOR` без `CONNECT BY` |
| `ERR-311A4` | Обнаружен цикл иерархического запроса |
| `ERR-311B1` | Недостаточно привилегии `SELECT`/`SELECT ANY TABLE` |
| `ERR-311D5` | Выражение в `WHERE`/`ON`/`HAVING` не является предикатом |
| `ERR-3111D` | Превышено число внутренних кортежей запроса |
| `ERR-31209` | Более 32 таблиц в одной фразе |
| `ERR-31235` | Соединение с `FOR UPDATE` |
| `ERR-312E3` | Недопустимая оконная функция или её контекст |
| `ERR-31342` | Не агрегатная функция в `PIVOT` |
| `ERR-31343` | Повторяющиеся имена столбцов `PIVOT` |
| `ERR-31367` | Для оконной ranking-функции отсутствует `ORDER BY` |
| `ERR-31395` | Неподдерживаемая комбинация расширенной группировки |
| `ERR-31396` | Более 15 выражений в `CUBE` |
| `ERR-313A1` | Недопустимая рамка окна |
| `ERR-31409` | `RIGHT`/`FULL OUTER JOIN` с коррелированным lateral view |
| `ERR-3140C` | Вложенный агрегат с `GROUPING SETS` |
| `ERR-3141D` | Неподдерживаемый результат табличной функции |
| `ERR-3142D` | Не совпадает число аргументов `UNPIVOT` |
| `ERR-3142E` | Неверный исходный столбец `UNPIVOT` |
| `ERR-31441` | У рекурсивного CTE нет опорной ветви |
| `ERR-31442` | Более одной ссылки на себя в рекурсивной ветви |
| `ERR-31443` | Рекурсивный CTE не использует `UNION ALL` |
| `ERR-31444` | `UNION ALL` рекурсивного CTE содержит не две ветви |
| `ERR-31446` | Для рекурсивного CTE не задан список столбцов |
| `ERR-31448` | Косвенная ссылка на себя вместо прямой ссылки в `FROM` |
| `ERR-31449` | Повторяющееся имя CTE |
| `ERR-3144A` | Достигнут предел `RECURSION_LEVEL_MAXIMUM` |

Полные описания приведены в [справочнике кодов ошибок](../error-codes.md).

## 19. Нерешённые вопросы и дефекты

1. **Табличные функции в длинной последовательности запросов.** В одном
   проверенном сеансе `SELECT * FROM TABLE(F_ARR(3)) ORDER BY 1` завершился
   внутренней assertion-проверкой менеджера памяти, ошибкой сервера и разрывом
   соединения.
   Изолированный повтор того же запроса успешно вернул `10`, `20`, `30`; также
   успешно выполнились `TABLE(VC2COLL(...))` и пустой массив. Причина
   нестабильности не установлена. До локализации не использовать табличные
   функции в критической последовательности без проверки устойчивости.
2. **`GROUPING SETS` и `NULLS FIRST/LAST`.** В том же запросном блоке после
   `GROUPING SETS` явное положение NULL в `ORDER BY` вызывает `ERR-31001`.
   Обычный `ORDER BY` без `NULLS` работает; внешний inline view позволяет
   применить `NULLS FIRST/LAST` корректно.
3. **`ROWNUM` в иерархии.** Сообщения `ERR-31298`/`ERR-31299` утверждают запрет
   `ROWNUM` в `START WITH`/`CONNECT BY`, но в проверенной сборке такие формы
   разбираются и выполняются, причём `START WITH ROWNUM = 1` вернул повторяющиеся
   строки. Не использовать `ROWNUM` внутри иерархических условий.
4. **`GROUPING` вне расширенной группировки.** В проверенной сборке
   `GROUPING(grp)` с обычным `GROUP BY grp` возвращает 0, хотя описание ошибки
   `ERR-31393` требует `ROLLUP`/`CUBE`/`GROUPING SETS`. Для переносимости
   применять функцию только вместе с расширенной группировкой.
5. **Прямой `LOOP` с целым числом.** `SELECT LOOP_LEVEL, LOOP_VALUE FROM DUAL
   LOOP 3` возвращает `ERR-21013` (переполнение вычислительного стека), хотя
   справочник ошибок допускает целые типы. Считать `LOOP` внутренней формой.
6. **Рекурсивный CTE и `JOIN`.** В проверенной сборке внутренний и левый
   `JOIN` в рекурсивной ветви работали, но `ERR-31447` содержит общий текст
   «JOIN is not allowed». Требуется согласование проверки и сообщения; до этого
   для рекурсии следует избегать соединений.
7. **Повторные псевдонимы источников.** `SELECT COUNT(*) FROM T x, T x`
   выполняется, но обращение `x.id` даёт `ERR-31059`. Всегда задавать уникальные
   псевдонимы.
8. **`PRIOR` в `WHERE`.** Такая форма даёт `ERR-31001`. При наличии `CONNECT BY`
   `PRIOR` работает в списке `SELECT`, условии `CONNECT BY` и `ORDER BY`; для
   фильтра использовать `LEVEL` или обычные столбцы.

[Назад к разделу](README.md) · [На главную](../../README.md)
