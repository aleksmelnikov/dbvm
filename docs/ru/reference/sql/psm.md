[Назад к разделу](README.md) · [На главную](../../README.md)

# PSM

PSM (Stored Procedures and Functions) — подпрограммы, пакеты и триггеры,
хранящиеся в базе данных и выполняемые на сервере. Язык PSM включает
объявления переменных и типов, управления ходом выполнения, курсоры,
обработку исключений и обычные операторы SQL.

Справочник построен по тому же принципу, что [DDL](ddl.md): синтаксис,
таблицы параметров, ограничения, привилегии, ошибки, метаданные и примеры.
Описание SQL-запросов — в [SELECT](select.md), описание DDL-объектов — в
[DDL](ddl.md), таблиц метаданных — в
[Словаре данных](../data-dictionary.md#47-psm-задания-и-триггеры).

## Содержание

- [1. Обзор](#1-обзор)
- [2. Блок PSM](#2-блок-psm)
- [3. Процедуры](#3-процедуры)
    - [3.1. Создание](#31-создание)
    - [3.2. Параметры](#32-параметры)
    - [3.3. Вызов](#33-вызов)
    - [3.4. Изменение и удаление](#34-изменение-и-удаление)
- [4. Функции](#4-функции)
- [5. Объявления](#5-объявления)
    - [5.1. Переменные и константы](#51-переменные-и-константы)
    - [5.2. Типы `%TYPE` и `%ROWTYPE`](#52-типы-type-и-rowtype)
    - [5.3. Записи `RECORD`](#53-записи-record)
    - [5.4. Ассоциативные массивы](#54-ассоциативные-массивы)
    - [5.5. Курсоры](#55-курсоры)
    - [5.6. Исключения](#56-исключения)
    - [5.7. `PRAGMA`](#57-pragma)
    - [5.8. `TYPESET`](#58-typeset)
    - [5.9. Встроенные функции](#59-встроенные-функции)
- [6. Операторы языка](#6-операторы-языка)
    - [6.1. Присваивание](#61-присваивание)
    - [6.2. `IF` и `CASE`](#62-if-и-case)
    - [6.3. Циклы](#63-циклы)
    - [6.4. `EXIT`, `CONTINUE`, `GOTO`, метки](#64-exit-continue-goto-метки)
    - [6.5. `NULL` и `RETURN`](#65-null-и-return)
- [7. SQL внутри PSM](#7-sql-внутри-psm)
    - [7.1. `SELECT INTO`](#71-select-into)
    - [7.2. DML](#72-dml)
    - [7.3. Курсоры](#73-курсоры)
    - [7.4. Динамический SQL](#74-динамический-sql)
- [8. Обработка исключений](#8-обработка-исключений)
    - [8.1. Системные исключения](#81-системные-исключения)
- [9. Пакеты](#9-пакеты)
- [10. Триггеры](#10-триггеры)
- [11. Внешние подпрограммы](#11-внешние-подпрограммы)
- [12. Привилегии](#12-привилегии)
- [13. Метаданные](#13-метаданные)
- [14. Ошибки](#14-ошибки)
- [15. Примеры](#15-примеры)
- [16. Ограничения и особенности](#16-ограничения-и-особенности)

## 1. Обзор

Поддерживаются следующие программные объекты:

| Объект | Назначение |
|---|---|
| Процедура | Именованный блок, вызываемый оператором `EXECUTE`/`EXEC` или из другого PSM-блока; не возвращает значение. |
| Функция | Подпрограмма с предложением `RETURN`, вызываемая в выражениях SQL и PSM. |
| Пакет | Группа типов, переменных, процедур и функций; состоит из спецификации и тела. |
| Триггер | Блок, автоматически выполняемый при `INSERT`, `UPDATE` или `DELETE` для таблицы либо при `INSERT` в представление. |
| `TYPESET` | Именованный набор объявлений типов (записей и ассоциативных массивов). |
| Внешняя подпрограмма | Процедура или функция на языке C, вызываемая через библиотеку. |

Имена объектов нечувствительны к регистру, если не заключены в двойные
кавычки. Схема указывается как `schema.object`; максимальная длина имени — 128 байт.

## 2. Блок PSM

Блок — основная конструкция тела процедуры, функции, пакета и триггера.

```sql
[ DECLARE
    { declaration ; } ]
BEGIN
    { statement ; }
[ EXCEPTION
    WHEN exception_name THEN { statement ; }
  [ WHEN OTHERS THEN { statement ; } ] ]
END [ block_name ] ;
```

| Элемент | Описание |
|---|---|
| `DECLARE` | Необязательная секция объявлений. В теле процедуры и функции она подразумевается: объявления идут сразу после `AS`/`IS` без ключевого слова `DECLARE`. |
| `BEGIN` | Начало исполняемой секции. |
| `EXCEPTION` | Необязательная секция обработчиков исключений. |
| `END` | Конец блока; допустимо повторить имя блока. |

Вместо `AS` можно использовать `IS`. Вложенные блоки создаются такой же
конструкцией внутри `BEGIN … END`.

## 3. Процедуры

### 3.1. Создание

```sql
CREATE [ OR REPLACE ] PROCEDURE [ schema. ]procedure_name
    [ ( parameter [, parameter … ] ) ]
    [ AUTHID { DEFINER | CURRENT_USER } ]
    { AS | IS }
    { declaration ; }
BEGIN
    { statement ; }
[ EXCEPTION … ]
END [ procedure_name ] ;
```

| Параметр | Описание |
|---|---|
| `OR REPLACE` | Пересоздаёт существующую процедуру, сохраняя права доступа. |
| `schema` | Схема владельца; по умолчанию — текущая схема. |
| `AUTHID DEFINER` | Значение по умолчанию: процедура выполняется с правами владельца. |
| `AUTHID CURRENT_USER` | Процедура выполняется с правами вызывающего пользователя. |

Процедура не может иметь предложение `RETURN` (синтаксическая ошибка) и
оператор `RETURN value` (`ERR-31131`). Максимальное число параметров — 12287;
превышение даёт `ERR-3113D`.

### 3.2. Параметры

```sql
parameter_name [ IN | OUT | IN OUT ] [ NOCOPY ] data_type
    [ { := | DEFAULT } expression ]
```

| Режим | Описание |
|---|---|
| `IN` | По умолчанию; значение передаётся в процедуру, изменение параметра запрещено. |
| `OUT` | Значение возвращается вызывающей стороне; начальное значение не передаётся. |
| `IN OUT` | Значение передаётся и возвращается. |

`NOCOPY` подсказывает серверу передавать `OUT`/`IN OUT` параметр по ссылке.
Значение по умолчанию можно задать через `:=` или `DEFAULT`, но только для
параметров `IN` (`OUT` и `IN OUT` с-default дают `ERR-3113B`). Повторение имени
параметра даёт `ERR-3112D`.

Вызов с именами аргументов:

```sql
EXECUTE proc_name(b => 2, a => 1);
```

Позиционные аргументы должны предшествовать именованным: нарушение порядка
приводит к `ERR-3141E`.

### 3.3. Вызов

```sql
EXECUTE procedure_name [ ( [ argument [, argument … ] ] ) ] ;
EXEC procedure_name [ ( … ) ] ;
```

Внутри PSM процедура вызывается просто по имени (`procedure_name(args);`).
Из клиента `isql` для вывода значений `OUT`-параметров используются переменные
`VAR name type`, `EXECUTE proc(:name)` и `PRINT name`.

### 3.4. Изменение и удаление

```sql
ALTER PROCEDURE [ schema. ]name COMPILE;
DROP PROCEDURE [ schema. ]name;
```

`COMPILE` перекомпилирует подпрограмму, не меняя текста. Удаление процедуры,
используемой в ограничении или функциональном индексе, запрещено
(`ERR-313BB` / `ERR-313BC`).

## 4. Функции

```sql
CREATE [ OR REPLACE ] FUNCTION [ schema. ]function_name
    [ ( parameter [, parameter … ] ) ]
    RETURN data_type
    [ DETERMINISTIC ]
    [ AUTHID { DEFINER | CURRENT_USER } ]
    { AS | IS }
    { declaration ; }
BEGIN
    { statement ; }
    RETURN expression ;
[ EXCEPTION … ]
END [ function_name ] ;
```

| Параметр | Описание |
|---|---|
| `RETURN data_type` | Обязательное предложение; тип результата. |
| `DETERMINISTIC` | Подсказка, что при одинаковых аргументах функция возвращает одинаковый результат. |
| `AUTHID` | Та же семантика, что у процедур. |

Функция обязана содержать `RETURN value` (`ERR-31133`); `RETURN` без
выражения допустим только в процедуре. Изменение
параметра `IN` внутри функции запрещено (`ERR-3113F`).

Функцию можно вызывать в SQL:

```sql
SELECT schema.func_name(1, 2) FROM DUAL;
```

Аналогично процедуре: `ALTER FUNCTION name COMPILE`, `DROP FUNCTION name`.

## 5. Объявления

### 5.1. Переменные и константы

```sql
variable_name [ CONSTANT ] [ NOCOPY ] data_type
    [ { := | DEFAULT } expression ] ;
```

`CONSTANT` требует значения по умолчанию (`ERR-3114A`); непримитивные типы нельзя объявлять
константами. Допустимые типы — обычные SQL-типы, `RECORD`, ассоциативный
массив, `table%ROWTYPE`, `variable%TYPE`.

### 5.2. Типы `%TYPE` и `%ROWTYPE`

```sql
v schema.table.column%TYPE;
r schema.table%ROWTYPE;
```

Оба атрибута связывают тип переменной с типом столбца (`%TYPE`) или со
всеми столбцами таблицы/представления (`%ROWTYPE`). Поддерживаются формы
`schema.table.column%TYPE`, `schema.table%ROWTYPE` и ссылка на тип из пакета.
Рекурсивное объявление через `%TYPE`/`%ROWTYPE` приводит к `ERR-31148` или
`ERR-31031`; `ERR-31135` в проверенной сборке не выдаётся. `%ROWTYPE` в
предложении `RETURN` допустим; ограничение лишь на использование результата
в SQL-выражении.

### 5.3. Записи `RECORD`

```sql
TYPE type_name IS RECORD (
    field_name data_type [, field_name data_type … ] );
```

Поля записи объявляются как переменные. Доступ к полю — `record.field`.
Несовпадение структур при присваивании записей обнаруживается во время
выполнения: `ERR-2100C`.

### 5.4. Ассоциативные массивы

```sql
TYPE type_name IS TABLE OF element_type
    [ INDEX BY index_type ] ;
```

Если `INDEX BY` не указан, индекс имеет тип `INTEGER`. Обращение к элементу
использует квадратные скобки:

```sql
arr[1] := 'x';
v := arr[2];
```

Методы ассоциативного массива:

| Метод | Результат |
|---|---|
| `arr.COUNT()` | Число элементов. |
| `arr.FIRST()` | Первый (минимальный) индекс. |
| `arr.LAST()` | Последний (максимальный) индекс. |
| `arr.NEXT(n)` | Следующий за `n` индекс. |
| `arr.PRIOR(n)` | Предыдущий перед `n` индекс. |
| `arr.EXISTS(n)` | `BOOLEAN`: есть ли элемент с индексом `n`. |

Ассоциативный массив можно объявить в спецификации пакета, в его теле или в
блоке. `ERR-313C5` означает запрет на объявление в спецификации только
переменной курсорного типа (`REF CURSOR`).

### 5.5. Курсоры

```sql
CURSOR cursor_name [ ( parameter [, … ] ) ] IS
    select_statement [ FOR UPDATE ] ;
```

Объявление курсора может содержать параметры и `FOR UPDATE`. Имя `SQL`
запрещено (`ERR-31143`).

### 5.6. Исключения

```sql
exception_name EXCEPTION;
PRAGMA EXCEPTION_INIT(exception_name, error_number);
```

`error_number` задаётся положительным целым; отрицательное значение даёт
синтаксическую ошибку, диапазон не проверяется. `PRAGMA EXCEPTION_INIT` должен
идти сразу после объявления исключения в той же секции; нарушение порядка —
`ERR-31422`. Повтор номеров в одном обработчике (`WHEN e1 OR e2`) даёт
`ERR-31423`; при раздельных обработчиках ошибки нет. `ERR-31424` в проверенной
сборке не выдаётся.

### 5.7. `PRAGMA`

| `PRAGMA` | Назначение |
|---|---|
| `PRAGMA AUTONOMOUS_TRANSACTION;` | Выполнить блок в отдельной транзакции. В шардированной сборке создание подпрограммы с этой прагмой отклоняется: `ERR-E1065`. |
| `PRAGMA EXCEPTION_INIT(name, n);` | Связать пользовательское исключение с номером ошибки. |
| `PRAGMA RESTRICT_REFERENCES(func, WNDS [, RNDS ]);` | Декларация побочных эффектов функции; допускается только в спецификации пакета. Поддерживаются `WNDS` и `RNDS`; `WNPS`/`RNPS` — синтаксическая ошибка. |

### 5.8. `TYPESET`

```sql
CREATE [ OR REPLACE ] TYPESET [ schema. ]name AS
    TYPE type_name IS RECORD ( … );
    TYPE type_name IS TABLE OF … [ INDEX BY … ];
END [ name ] ;
```

`TYPESET` объединяет объявления типов, которые можно использовать в PSM.
Удаляется оператором `DROP TYPESET name`.

### 5.9. Встроенные функции

`PRINT_OUT`, `RAISE_APP_ERR` и `SP_SLEEP` — системные SQL-функции. Их
непосредственный вызов как PSM-оператора завершается `ERR-31129`; они доступны
через SQL, например `SELECT PRINT_OUT('...') INTO v FROM DUAL`.

| Функция | Аргументы | Результат | Описание |
|---|---|---|---|
| `SQLCODE` | — | `INTEGER` | Код текущего исключения; вне обработчика — `0`. |
| `SQLERRM` | — | `VARCHAR` | Текст текущего исключения. |
| `RAISE_APP_ERR` | `code INTEGER, message VARCHAR(2047)` | `BOOLEAN` | Вызывает пользовательское исключение с заданными кодом и сообщением. |
| `PRINT_OUT` | `VARCHAR` | `VARCHAR` | Выводит сообщение в клиентский сеанс. |
| `SP_SLEEP` | `seconds INTEGER` | `INTEGER` | Приостанавливает выполнение. |
| `USER_ID`, `USER_NAME` | — | `INTEGER`, `VARCHAR` | Текущий пользователь. |
| `SESSION_ID` | — | `INTEGER` | Идентификатор сеанса. |
| `ROW_COUNT()` | — | `BIGINT` | Число обработанных строк последнего оператора. |

## 6. Операторы языка

### 6.1. Присваивание

```sql
variable := expression ;
SET variable = expression ;
```

Левая часть не может быть `CONSTANT` или параметром `IN` (`ERR-3113F`).

### 6.2. `IF` и `CASE`

```sql
IF condition THEN
    statements
[ ELSIF condition THEN statements ] …
[ ELSE statements ]
END IF ;

CASE
    WHEN condition THEN statements
    [ WHEN condition THEN statements ] …
    [ ELSE statements ]
END CASE ;

CASE expression
    WHEN value THEN statements
    [ WHEN value THEN statements ] …
    [ ELSE statements ]
END CASE ;
```

Допустимы оба написания — `ELSIF` и `ELSEIF`. Условием может быть
выражение, `EXISTS`/`NOT EXISTS` или регулярное сравнение.

### 6.3. Циклы

```sql
LOOP
    statements
END LOOP [ label ] ;

WHILE condition LOOP
    statements
END LOOP [ label ] ;

FOR counter IN lower .. upper [ STEP step ] LOOP
    statements
END LOOP [ label ] ;

FOR counter IN REVERSE lower .. upper [ STEP step ] LOOP
    statements
END LOOP [ label ] ;

FOR record IN cursor_name [ ( argument [, … ] ) ] LOOP
    statements
END LOOP [ label ] ;
```

`STEP` задаёт шаг изменения счётчика; `REVERSE` заставляет счётчик убывать.
Разрешено `..` с пробелами вокруг: `1 .. 3`. Переменная-счётчик создаётся
неявно; её нельзя использовать вне цикла (`ERR-311B9`). Курсорный `FOR`
открывает и закрывает курсор автоматически; запись `record` также объявляется
неявно.

### 6.4. `EXIT`, `CONTINUE`, `GOTO`, метки

```sql
EXIT [ label ] [ WHEN condition ] ;
CONTINUE ;
GOTO label ;
<< label >> statement
```

`EXIT` и `CONTINUE` допустимы только внутри цикла (`ERR-31138`). Метка в
`EXIT` должна указывать на цикл (`ERR-3113C`). `GOTO` на несуществующую метку
даёт `ERR-3120F`; метка не может быть
последним оператором блока (`ERR-31136`).

### 6.5. `NULL` и `RETURN`

```sql
NULL;
RETURN [ expression ];
```

`NULL` — пустой оператор. `RETURN expression` обязателен в функции;
`RETURN` без выражения применим в процедуре.

## 7. SQL внутри PSM

### 7.1. `SELECT INTO`

```sql
SELECT select_list INTO variable [, variable … ] FROM … ;
SELECT select_list BULK COLLECT INTO array_variable [, array_variable … ] FROM … ;
```

`SELECT` внутри PSM обязан иметь `INTO` (`ERR-3114D`). Число выражений в списке должно
совпадать с числом переменных (`ERR-3114F`). `INTO` указывается сразу
после первого списка (`ERR-3114C`). `BULK COLLECT INTO` заполняет
ассоциативные массивы всеми строками запроса; при отсутствии строк ошибки нет,
массив остаётся пустым (`COUNT() = 0`). `ERR-3116A` (`NO_DATA_FOUND`)
относится к обычному `SELECT INTO`.

### 7.2. DML

В теле PSM допустимы `INSERT`, `UPDATE`, `DELETE`, `MERGE` и
`SELECT … FOR UPDATE`, включая возвращение строк через `RETURNING INTO`.
Изменения, сделанные в процедуре, становятся видимыми после её завершения и
подчиняются общей транзакции вызова.

### 7.3. Курсоры

```sql
OPEN cursor_name [ ( argument [, … ] ) ] ;
FETCH cursor_name INTO variable [, variable … ] ;
FETCH cursor_name BULK COLLECT INTO array_variable [, … ] [ LIMIT n ] ;
CLOSE cursor_name ;
```

Атрибуты курсора:

| Атрибут | Значение |
|---|---|
| `cursor%ROWCOUNT` | Число строк, прочитанных на данный момент. |
| `cursor%FOUND` | `BOOLEAN`: последняя выборка вернула строку. |
| `cursor%NOTFOUND` | `BOOLEAN`: последняя выборка не вернула строку. |
| `cursor%ISOPEN` | `BOOLEAN`: курсор открыт. |

После `CLOSE` `%FOUND` = `false`, `%NOTFOUND` = `true`, `%ISOPEN` = `false`;
значения последней выборки не сохраняются. Для объявления переменной по строке
курсора используется `cursor%ROWTYPE`. `FETCH … BULK COLLECT INTO` выбирает
несколько строк за один вызов; `LIMIT n` ограничивает число строк.

### 7.4. Динамический SQL

```sql
EXECUTE IMMEDIATE sql_string
    [ INTO variable [, variable … ] ]
    [ USING [ IN | OUT | IN OUT ] expression [, … ] ] ;

OPEN ref_cursor_var FOR sql_string [ USING expression [, … ] ] ;
```

Параметры в строке запроса обозначаются `?` и связываются с аргументами
`USING` по порядку. Для переменной курсора объявляется тип `TYPE ref_type IS REF CURSOR;`;
`SYS_REFCURSOR` в DBVM не существует.
`OPEN FOR` возвращает результат вызывающему блоку.

## 8. Обработка исключений

```sql
BEGIN
    …
EXCEPTION
    WHEN exception_1 [ OR exception_2 ] THEN statements
    WHEN OTHERS THEN statements
END ;
```

| Конструкция | Описание |
|---|---|
| `RAISE exception_name;` | Явно вызывает пользовательское исключение. |
| `RAISE;` | Повторно вызывает текущее исключение; допустимо только внутри обработчика (`ERR-31212`). |
| `SQLCODE` | Числовой код текущего исключения. |
| `SQLERRM` | Текст сообщения текущего исключения. |
| `WHEN OTHERS` | Обрабатывает любое исключение. |

Повторное объявление одного исключения в нескольких обработчиках даёт
`ERR-31139`, использование необъявленного имени — `ERR-3113A`.
Для исключения, созданного через `PRAGMA EXCEPTION_INIT(name, 20001)`,
`SQLCODE` в проверенной сборке равен `201232`, а `SQLERRM` —
`User-Defined Exception.`.

### 8.1. Системные исключения

```sql
RAISE_APPLICATION_ERROR ( code INTEGER, message VARCHAR(2047) ) ;
```

Системная процедура `RAISE_APPLICATION_ERROR` вызывает исключение с заданными
кодом и сообщением; допустимый диапазон кода — `990000…991000`. Внутри она
вызывает встроенную функцию `RAISE_APP_ERR`. `SQLCODE` возвращает переданный
код, `SQLERRM` содержит сообщение и место вызова. Код вне диапазона даёт
`ERR-31211`.

Предопределённые имена исключений можно использовать в `RAISE` и `WHEN`:

| Исключение | `SQLCODE` | Описание |
|---|---|---|
| `CURSOR_ALREADY_OPEN` | 201062 | Курсор уже открыт. |
| `DUP_VAL_ON_INDEX` | 201063 | Повтор значения в уникальном индексе. |
| `INVALID_CURSOR` | 201064 | Недействительный курсор. |
| `NO_DATA_FOUND` | 201066 | Строки не найдены. |
| `TOO_MANY_ROWS` | 201070 | `SELECT INTO` вернул более одной строки. |
| `VALUE_ERROR` | 201071 | Ошибка преобразования значения. |

Необработанное пользовательское исключение даёт `ERR-31157`.

## 9. Пакеты

```sql
CREATE [ OR REPLACE ] PACKAGE [ schema. ]name
    [ AUTHID { DEFINER | CURRENT_USER } ]
    { AS | IS }
    { declaration ; | subprogram_specification ; }
END [ name ] ;
/

CREATE [ OR REPLACE ] PACKAGE BODY [ schema. ]name
    { AS | IS }
    { declaration ; | subprogram_body ; }
[ BEGIN initialization_statements ]
END [ name ] ;
/

ALTER PACKAGE name COMPILE [ PACKAGE | SPECIFICATION | BODY ];
DROP PACKAGE [ BODY ] name;
```

Спецификация (`PACKAGE`) описывает общедоступные переменные, типы и
подпрограммы; тело (`PACKAGE BODY`) содержит их реализацию и необязательную
секцию инициализации. Все подпрограммы спецификации должны быть реализованы
в теле (`ERR-313C1`),
и наоборот (`ERR-313CD`).

Вызов элементов пакета:

```sql
EXECUTE schema.pkg_name.proc_name(args);
SELECT schema.pkg_name.func_name(args) FROM DUAL;
```

`PRAGMA RESTRICT_REFERENCES` указывается в спецификации пакета. В
спецификации нельзя объявлять курсорные переменные и ассоциативные массивы.

## 10. Триггеры

```sql
CREATE [ OR REPLACE ] TRIGGER [ schema. ]trigger_name
    { BEFORE | AFTER | INSTEAD OF }
    { INSERT | DELETE | UPDATE [ OF column [, column … ] ] }
      [ OR INSERT | OR DELETE | OR UPDATE [ OF … ] ]
    ON [ schema. ]table_or_view
    [ REFERENCING { OLD AS old_name | NEW AS new_name } … ]
    [ FOR EACH ROW [ WHEN (condition) ] | FOR EACH STATEMENT ]
    [ ENABLE | DISABLE ]
    [ { AS | IS } | DECLARE ]
    { declaration ; }
BEGIN
    { statement ; }
[ EXCEPTION … ]
END [ trigger_name ] ;
/
```

| Параметр | Описание |
|---|---|
| `BEFORE` / `AFTER` | Для таблиц и представлений (BEFORE/AFTER на представлениях запрещены — `ERR-3134A`). |
| `INSTEAD OF` | Только для представлений и только с `FOR EACH ROW`. |
| `INSERT`/`UPDATE`/`DELETE` | События; допустимо объединять через `OR`. |
| `UPDATE OF` | Срабатывает только при изменении перечисленных столбцов; недоступно для `INSTEAD OF` (`ERR-31348`). |
| `REFERENCING` | Имена старой и новой строки; только с `FOR EACH ROW` (`ERR-311EE`). |
| `WHEN` | Дополнительное условие; без `REFERENCING` — `ERR-311FB`, подзапрос — `ERR-311F5`. |
| `FOR EACH STATEMENT` | По умолчанию; для `INSTEAD OF` запрещено (`ERR-31346`). |
| `ENABLE`/`DISABLE` | Состояние сразу после создания; по умолчанию `ENABLE`. |

В теле триггера ссылка на значения строки записывается как `:NEW.column` и
`:OLD.column`; в условии `WHEN` префикс `:` не используется. Триггер не может
вызывать хранимую процедуру или функцию (`ERR-311F6`), не может содержать ограниченные операторы
(`ERR-311F7`) и циклические изменения (`ERR-311F8`).

```sql
ALTER TRIGGER name { ENABLE | DISABLE | COMPILE };
DROP TRIGGER name;
```

## 11. Внешние подпрограммы

Процедура или функция может быть реализована на языке C в библиотеке:

```sql
CREATE [ OR REPLACE ] FUNCTION name ( params ) RETURN type
    [ DETERMINISTIC ] [ AUTHID … ]
    { AS | IS }
    LANGUAGE { C | EXTERNAL C | INTERNAL C }
    LIBRARY [ schema. ]library_name
    NAME function_name
    [ PARAMETERS ( param [ INDICATOR | LENGTH | MAXLEN ] [, … ] [, RETURN ] ) ] ;
```

Для процедуры форма `RETURN type` отсутствует; `RETURN` в списке `PARAMETERS`
допустим только для функции и указывается последним.

Библиотека создаётся отдельно (`CREATE LIBRARY`); подробности — в
[DDL, раздел 10.5](ddl.md#105-библиотеки). Параметры внешней функции
проверяются на соответствие формальному списку (`ERR-313A8`), `RETURN` должен быть последним
в списке параметров (`ERR-313AC`).

## 12. Привилегии

| Операция | Требование |
|---|---|
| `CREATE PROCEDURE/FUNCTION/TYPESET/PACKAGE` в своей схеме | Системная привилегия `CREATE PROCEDURE`. |
| То же в чужой схеме | Системная привилегия `CREATE ANY PROCEDURE`. |
| `ALTER` / `COMPILE` | Владелец объекта или `ALTER ANY PROCEDURE`. |
| `DROP` | Владелец объекта или `DROP ANY PROCEDURE`. |
| `EXECUTE` чужой подпрограммы | Объектная привилегия `EXECUTE` или системная `EXECUTE ANY PROCEDURE`. |
| Создание/удаление триггера | Владелец таблицы или `CREATE ANY TRIGGER` / `DROP ANY TRIGGER`. |

Отсутствие привилегии создания в чужой схеме даёт `ERR-311B1`. `SYS` и
`SYSTEM_` обладают всеми правами.

## 13. Метаданные

| Метаобъект | Сведения |
|---|---|
| `SYS_PROCEDURES_` | Процедуры и функции: владелец, имя, тип, число параметров, признак валидности. |
| `SYS_PROC_PARAS_` | Параметры подпрограмм: имя, порядок, режим `IN`/`OUT`, тип. |
| `SYS_PROC_PARSE_` / `SYS_PROC_RELATED_` | Текст и зависимости подпрограммы. |
| `SYS_PACKAGES_` | Спецификация (`PACKAGE_TYPE = 6`) и тело (`PACKAGE_TYPE = 7`). |
| `SYS_PACKAGE_PARAS_`, `SYS_PACKAGE_PARSE_`, `SYS_PACKAGE_RELATED_` | Параметры, текст и зависимости пакета. |
| `SYS_TRIGGERS_`, `SYS_TRIGGER_DML_TABLES_`, `SYS_TRIGGER_STRINGS_`, `SYS_TRIGGER_UPDATE_COLUMNS_` | Триггеры, таблицы, текст и столбцы `UPDATE OF`. |

Подробное описание столбцов — в
[Словаре данных](../data-dictionary.md#47-psm-задания-и-триггеры).

## 14. Ошибки

| Код | Ситуация |
|---|---|
| `ERR-31129` | Процедура или функция не найдена. |
| `ERR-3112A` | Повторное имя процедуры/функции. |
| `ERR-3112D` | Повторное имя параметра. |
| `ERR-3112F` | Неподдерживаемый тип параметра, результата или переменной. |
| `ERR-31131` | `RETURN value` в процедуре. |
| `ERR-31132` | Функция без значения `RETURN`. |
| `ERR-31133` | Функция без оператора `RETURN`. |
| `ERR-31138` | `EXIT`/`CONTINUE` вне цикла. |
| `ERR-31139` | Дублирование обработчиков исключений. |
| `ERR-3113A` | Необъявленное исключение. |
| `ERR-3113B` | Значение по умолчанию у `OUT`/`IN OUT` параметра. |
| `ERR-3113C` | Метка `EXIT` не указывает на цикл. |
| `ERR-3113D` | Слишком много параметров. |
| `ERR-3113F` | Присваивание в `CONSTANT` или параметр `IN`. |
| `ERR-311B1` | Недостаточно привилегий. |
| `ERR-311F2` | Триггер не найден. |
| `ERR-31211` | Код `RAISE_APPLICATION_ERROR` вне диапазона. |
| `ERR-31346` | `FOR EACH STATEMENT` в `INSTEAD OF`-триггере. |
| `ERR-E1065` | Неподдерживаемая конструкция шардинга (`PRAGMA AUTONOMOUS_TRANSACTION`). |

Полный список сообщений — в [Кодах ошибок](../error-codes.md).

## 15. Примеры

### 15.1. Процедура с параметрами

```sql
CREATE OR REPLACE PROCEDURE add_and_store (
    a IN INTEGER,
    b IN INTEGER,
    result OUT INTEGER
) AS
BEGIN
    result := a + b;
END add_and_store;
/

VAR r INTEGER
EXECUTE add_and_store(2, 3, :r);
PRINT r
-- 5
```

### 15.2. Функция и SQL-вызов

```sql
CREATE OR REPLACE FUNCTION double_value(a IN INTEGER) RETURN INTEGER
DETERMINISTIC
AS
BEGIN
    RETURN a * 2;
END double_value;
/

SELECT double_value(21) FROM DUAL;
-- 42
```

### 15.3. Курсор, исключения и SQLCODE

```sql
CREATE OR REPLACE PROCEDURE list_names(res IN OUT VARCHAR(200)) AS
    CURSOR c IS SELECT name FROM emp ORDER BY id;
    v VARCHAR(20);
    v_cnt INTEGER;
    e_empty EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_empty, 20001);
BEGIN
    OPEN c;
    LOOP
        FETCH c INTO v;
        EXIT WHEN c%NOTFOUND;
        res := res || v || '(' || TO_CHAR(c%ROWCOUNT) || ')';
    END LOOP;
    v_cnt := c%ROWCOUNT;
    CLOSE c;
    IF v_cnt = 0 THEN RAISE e_empty; END IF;
EXCEPTION
    WHEN e_empty THEN
        res := TO_CHAR(SQLCODE) || ':' || SQLERRM;
    WHEN OTHERS THEN
        res := SQLERRM;
END list_names;
/
```

### 15.4. Пакет

```sql
CREATE OR REPLACE PACKAGE counter_pkg AS
    g_value INTEGER;
    PROCEDURE set_value(v IN INTEGER);
    FUNCTION get_value RETURN INTEGER;
END counter_pkg;
/

CREATE OR REPLACE PACKAGE BODY counter_pkg AS
    PROCEDURE set_value(v IN INTEGER) AS
    BEGIN
        g_value := v;
    END set_value;

    FUNCTION get_value RETURN INTEGER AS
    BEGIN
        RETURN g_value;
    END get_value;
END counter_pkg;
/

EXECUTE counter_pkg.set_value(42);
SELECT counter_pkg.get_value() FROM DUAL;
```

### 15.5. Ассоциативный массив

```sql
CREATE OR REPLACE PROCEDURE arr_demo(res IN OUT VARCHAR(200)) AS
    TYPE t_arr IS TABLE OF VARCHAR(20) INDEX BY INTEGER;
    a t_arr;
BEGIN
    a[1] := 'x';
    a[2] := 'y';
    res := a[1] || a[2] || a.COUNT() || a.FIRST() || a.LAST();
END arr_demo;
/
-- xy212
```

### 15.6. Триггер

```sql
CREATE OR REPLACE TRIGGER emp_audit
AFTER INSERT OR UPDATE OR DELETE ON emp
REFERENCING OLD AS o NEW AS n
FOR EACH ROW
WHEN (n.salary > 0)
BEGIN
    INSERT INTO emp_audit_log(msg)
    VALUES ('id=' || TO_CHAR(:n.id));
END emp_audit;
/
```

## 16. Ограничения и особенности

1. Язык PSM работает с подпрограммами SQL; типы `BOOLEAN` доступны только в
   PSM и не могут быть типом столбца таблицы.
2. `AUTHID DEFINER` — значение по умолчанию; `AUTHID CURRENT_USER` меняет
   контекст проверки прав на вызывающего пользователя.
3. В процедуре запрещены `RETURN` тип и `RETURN value`, в функции — отсутствие
   `RETURN value`.
4. `NOCOPY` — подсказка, а не гарантия: сервер может скопировать параметр.
5. Значения `OUT`-параметров доступны клиенту только через переменные
   (`VAR`/`PRINT` в `isql`) либо через вызывающий PSM-блок.
6. `PRAGMA AUTONOMOUS_TRANSACTION` в шардированной сборке отклоняет создание
   подпрограммы с `ERR-E1065`; объект не создаётся.
7. В `PRAGMA RESTRICT_REFERENCES` поддерживаются только `WNDS` и `RNDS`.
8. В спецификации пакета нельзя объявлять переменные курсорного типа
   (`REF CURSOR`); ассоциативные массивы допустимы.
9. Триггер не может вызывать хранимые процедуры и функции; `INSTEAD OF`
   требует `FOR EACH ROW`; `BEFORE`/`AFTER` на представлениях запрещены.
10. Число параметров подпрограммы ограничено 12287.
11. Удаление подпрограммы, используемой в ограничении или функциональном
    индексе, запрещено.
12. Метки и `GOTO` разбираются грамматикой PSM, но в `isql` конструкции
    `<<label>>` могут не проходить клиентский парсер; используйте имена
    блоков и `EXIT label` там, где это возможно.
13. Вывод сообщений выполняется функцией `PRINT_OUT`; операторы `PRINT` и
    `PRINTLN` в DBVM не поддерживаются.

[Назад к разделу](README.md) · [На главную](../../README.md)
