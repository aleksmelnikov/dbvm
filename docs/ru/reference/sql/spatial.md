[Назад к разделу](README.md) · [На главную](../../README.md)

# Пространственные данные

Пространственное расширение SQL: тип `GEOMETRY`, литералы WKT/EWKT, функции
создания и анализа геометрии, топологические и MBR-предикаты, индекс `RTREE`,
идентификаторы систем координат (SRID) и пакет `SYS_SPATIAL`.

Материал построен как справочник: синтаксис, параметры, ограничения,
привилегии, ошибки и рабочие примеры. Обычные типы, синтаксис `SELECT` и DDL
описаны в [Типах данных](data-types.md), [SELECT](select.md) и [DDL](ddl.md);
Описания метаобъектов приведены в
[Словаре данных](../data-dictionary.md#411-пространственные-данные).

## Содержание

- [1. Обзор поддержки](#1-обзор-поддержки)
- [2. Тип GEOMETRY](#2-тип-geometry)
    - [2.1. Объявление столбца](#21-объявление-столбца)
    - [2.2. Синонимы типа](#22-синонимы-типа)
    - [2.3. Точность и размер](#23-точность-и-размер)
    - [2.4. Литералы WKT и EWKT](#24-литералы-wkt-и-ewkt)
    - [2.5. Внутреннее представление](#25-внутреннее-представление)
- [3. SRID](#3-srid)
    - [3.1. Атрибут SRID столбца](#31-атрибут-srid-столбца)
    - [3.2. Проверка SRID при записи](#32-проверка-srid-при-записи)
    - [3.3. Метаданные SRID](#33-метаданные-srid)
- [4. Создание и преобразование геометрии](#4-создание-и-преобразование-геометрии)
    - [4.1. Из текста WKT](#41-из-текста-wkt)
    - [4.2. Из двоичного представления WKB](#42-из-двоичного-представления-wkb)
    - [4.3. Новые конструкторы](#43-новые-конструкторы)
    - [4.4. Вывод геометрии](#44-вывод-геометрии)
    - [4.5. Функции SRID](#45-функции-srid)
- [5. Свойства и доступ к элементам](#5-свойства-и-доступ-к-элементам)
- [6. Предикаты](#6-предикаты)
    - [6.1. Топологические предикаты](#61-топологические-предикаты)
    - [6.2. Отрицания](#62-отрицания)
    - [6.3. MBR-предикаты](#63-mbr-предикаты)
- [7. Геометрические операции](#7-геометрические-операции)
- [8. Пространственный индекс RTREE](#8-пространственный-индекс-rtree)
    - [8.1. Создание](#81-создание)
    - [8.2. Ограничения и ошибки](#82-ограничения-и-ошибки)
    - [8.3. Использование в запросе](#83-использование-в-запросе)
    - [8.4. Привилегии](#84-привилегии)
    - [8.5. Метаданные и мониторинг](#85-метаданные-и-мониторинг)
- [9. Параметры и подсказки](#9-параметры-и-подсказки)
- [10. Пакет SYS_SPATIAL](#10-пакет-sys_spatial)
- [11. Ошибки](#11-ошибки)
- [12. Примеры](#12-примеры)
- [13. Ограничения и особенности](#13-ограничения-и-особенности)

## 1. Обзор поддержки

Поддерживается двумерная (`2D`) геометрия семи базовых форм: `POINT`,
`LINESTRING`, `POLYGON`, `MULTIPOINT`, `MULTILINESTRING`, `MULTIPOLYGON` и
`GEOMETRYCOLLECTION`. Все они хранятся в столбцах одного SQL-типа `GEOMETRY`;
имена форм могут использоваться как синонимы типа при объявлении столбца.

Поддерживаются:

- текстовый формат WKT и расширенный формат EWKT с префиксом `SRID=…;`;
- двоичный формат WKB и расширенный EWKB;
- функции построения, анализа, преобразования и пространственные предикаты;
- пространственный индекс `RTREE` для дисковых и памятных таблиц;
- привязка столбца к системе координат через атрибут `SRID` и справочник
  `USER_SRS_`.

Не поддерживаются трёхмерные объекты, дуги, кривые, поверхности и
произвольные пользовательские геометрические типы. Функция `ST_TRANSFORM`
существует в исходном коде, но включается в сборку только при наличии
библиотеки PROJ.4; в проверенной сборке она отсутствует.

Все функции, возвращающие `GEOMETRY`, при аргументе `NULL` возвращают `NULL`.
Пространственные предикаты возвращают `BOOLEAN` и поэтому применимы в
`WHERE`, `ON`, `CASE`; тип `BOOLEAN` нельзя вывести в списке `SELECT`, при
попытке этого возникает `ERR-31193`.

Шаблон `ST_RELATE` задаёт матрицу DE-9IM из девяти позиций: пересечение
внутренней области, границы и внешней области первого объекта с внутренней
областью, границей и внешней областью второго. Допустимые значения позиции:
`T` — пересечение есть, `F` — пересечения нет, `*` — безразлично, `0` —
пересечение нулевой размерности, `1` — одномерное, `2` — двумерное.

## 2. Тип GEOMETRY

### 2.1. Объявление столбца

```sql
column_name GEOMETRY [ ( precision ) ] [ SRID srid ]
column_name type_alias [ ( precision ) ] [ SRID srid ]
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `precision` | Нет | `32000` | Максимальный размер значения геометрии в байтах. Допустимо от `8` до `104857600` (100 МБ). |
| `SRID srid` | Нет | `0` | Идентификатор системы координат столбца. `0` означает «не задан». Допустимый диапазон `−2147483647…2147483647`; `−2147483648` отвергается. |

Пример:

```sql
CREATE TABLE places (
    id       INTEGER,
    shape    GEOMETRY,
    limited  GEOMETRY(1000),
    wgs84    GEOMETRY SRID 4326
);
```

Атрибут `SRID` можно указать только для столбца `GEOMETRY` (включая его
синонимы). Для любого другого типа возникает `ERR-31474`.

Столбец `GEOMETRY` не может быть первичным ключом и не может иметь
ограничение `UNIQUE`; попытка создать такое ограничение даёт `ERR-311ED`.
Допустимы ограничения `NOT NULL` и `CHECK`.

### 2.2. Синонимы типа

Следующие имена при объявлении столбца дают тот же самый тип `GEOMETRY`:

| Имя | Форма, которую оно обозначает |
|---|---|
| `GEOMETRY` | Любая геометрия |
| `POINT` | Точка |
| `LINESTRING` | Линия |
| `POLYGON` | Полигон |
| `MULTIPOINT` | Набор точек |
| `MULTILINESTRING` | Набор линий |
| `MULTIPOLYGON` | Набор полигонов |
| `GEOMETRYCOLLECTION` | Набор геометрий |

Ограничения на форму, выраженную именем типа, не налагаются: столбец,
объявленный как `POINT`, может содержать и `LINESTRING`. Синонимы не
сохраняются в метаданных: такой столбец описывается как `GEOMETRY`.

### 2.3. Точность и размер

Значение `GEOMETRY` состоит из заголовка фиксированного размера и тела
переменной длины. В заголовок входят тип объекта, порядок байтов, признак
валидности, размер и минимальный ограничивающий прямоугольник (MBR) с
координатами `minX`, `minY`, `maxX`, `maxY`.

| Величина | Значение |
|---|---|
| Точность по умолчанию | `32000` байт |
| Минимальная точность | `8` байт |
| Максимальная точность | `104857600` байт |
| Максимальный размер хранимого значения | `104857600` байт |
| Выравнивание | 8 байт |

Выход за границы точности даёт `ERR-A100D`. Если тело объекта не помещается
в буфер объекта, возникает `ERR-A1039`; размер буфера управляется
параметром `ST_OBJECT_BUFFER_SIZE`.

### 2.4. Литералы WKT и EWKT

Типизированный литерал `GEOMETRY'…'` разбирает текст WKT. Перед текстом можно
указать SRID в форме `SRID=число;` — тогда объект получает расширенный тип с
SRID. Регистр ключевых слов WKT не важен.

```sql
GEOMETRY'POINT(1 2)'
GEOMETRY'LINESTRING(0 0, 1 1, 2 2)'
GEOMETRY'POLYGON((0 0, 0 2, 2 2, 2 0, 0 0), (0.5 0.5, 0.5 1.5, 1.5 1.5, 1.5 0.5, 0.5 0.5))'
GEOMETRY'MULTIPOINT(0 0, 1 1)'
GEOMETRY'MULTILINESTRING((0 0, 1 1), (2 2, 3 3))'
GEOMETRY'MULTIPOLYGON(((0 0, 0 1, 1 1, 1 0, 0 0)))'
GEOMETRY'GEOMETRYCOLLECTION(POINT(1 2), LINESTRING(0 0, 1 1))'
GEOMETRY'POINT EMPTY'
GEOMETRY'SRID=4326;POINT(1 2)'
```

| Правило | Пояснение |
|---|---|
| `EMPTY` | Допускается для геометрических форм; выводится как `EMPTY`. |
| `SRID=n;` | `n` должно быть в диапазоне `−2147483647…2147483647`; при выходе за диапазон — `ERR-A1010` (в объявлении столбца — `ERR-21010`). |
| `SRID=0;` | Эквивалентно отсутствию SRID. |
| Ошибка разбора | `ERR-A101A` (`Invalid WKT`). |
| Число точек | У линии должно быть не менее двух точек, у кольца — не менее четырёх, включая повтор первой точки. |

Формат `RECTANGLE(x1 y1, x2 y2)` разбирается общим WKT-парсером: он
принимается литералом `GEOMETRY'…'`, функцией `ST_GEOMFROMTEXT` и
`ST_RECTFROMTEXT` и превращается в
`POLYGON((x1 y1, x2 y1, x2 y2, x1 y2, x1 y1))`.

### 2.5. Внутреннее представление

Каждая форма имеет обычную и расширенную (`EXT`) разновидность. Расширенная
разновидность отличается наличием поля SRID. Внутренние идентификаторы типов:

| Форма | Обычный тип | Расширенный тип |
|---|---|---|
| `POINT` | 2001 | 2501 |
| `LINESTRING` | 2003 | 2503 |
| `POLYGON` | 2005 | 2505 |
| `MULTIPOINT` | 2011 | 2511 |
| `MULTILINESTRING` | 2013 | 2513 |
| `MULTIPOLYGON` | 2015 | 2515 |
| `GEOMETRYCOLLECTION` | 2020 | 2520 |
| `NULL` | 9990 | — |
| `EMPTY` | 9991 | — |

Эти числа являются внутренними и не совпадают с кодами типов WKB. На уровне
SQL пользователь работает только с формами WKT и функциями; знание
внутреннего представления в запросах не требуется.

Коды форм во внешнем двоичном формате:

| Форма | WKB | EWKB |
|---|---|---|
| `POINT` | 1 | 101 |
| `LINESTRING` | 2 | 102 |
| `POLYGON` | 3 | 103 |
| `MULTIPOINT` | 4 | 104 |
| `MULTILINESTRING` | 5 | 105 |
| `MULTIPOLYGON` | 6 | 106 |
| `GEOMETRYCOLLECTION` | 7 | 107 |

Порядок байтов в WKB может быть прямым (NDR, little endian) или обратным
(XDR, big endian).

## 3. SRID

### 3.1. Атрибут SRID столбца

SRID столбца задаётся в `CREATE TABLE` / `ALTER TABLE` через `SRID n`.
Сведения о столбце попадают в метатаблицу `SYS_GEOMETRIES_` и представление
`SYS_GEOMETRY_COLUMNS_`, где поле `SRID` принимает заданное значение.
`COORD_DIMENSION` всегда равно `2`.

SRID столбца можно изменить и позже, а также задать при добавлении столбца:

```sql
ALTER TABLE places MODIFY shape SRID 3857;
ALTER TABLE places MODIFY COLUMN shape SRID 3857;
ALTER TABLE places ADD (shape2 GEOMETRY SRID 4326);
```

Повторение типа в `MODIFY` (`MODIFY shape GEOMETRY SRID 3857`) приводит к
синтаксической ошибке. Если в столбце уже есть объекты с SRID, отличным от
нового и от `0`, изменение отвергается с `ERR-31473`. SRID не наследуется от
значения геометрии и не подставляется автоматически.

### 3.2. Проверка SRID при записи

Проверка выполняется в момент записи значения в столбец и вставки в индекс.
Правило:

| SRID столбца | SRID значения | Результат |
|---|---|---|
| `0` | любой | Значение принимается |
| не `0` | `0` (обычный WKT) | Значение принимается |
| не `0` | совпадает | Значение принимается |
| не `0` | отличается | `ERR-A104E` |

Таким образом, `0` во время проверки означает «не задан», а не «нулевой SRID».
Проверка не требует присутствия SRID в справочнике `USER_SRS_`: можно
записать произвольное число, если оно совпадает с SRID столбца.

Операции, объединяющие несколько геометрий (`ST_COLLECT`, `ST_MAKELINE`,
`ST_MAKEPOLYGON`), требуют одинаковых SRID; при различии возникает
`ERR-A104F` с указанием обоих значений.

### 3.3. Метаданные SRID

| Объект | Назначение |
|---|---|
| `SYS_GEOMETRIES_` | Метатаблица: пользователь, таблица, столбец, размерность и SRID каждого геометрического столбца. |
| `SYS_GEOMETRY_COLUMNS_` | Метапредставление с именами схемы, таблицы и столбца; синоним — `GEOMETRY_COLUMNS`. |
| `USER_SRS_` | Справочник систем координат; синоним — `SPATIAL_REF_SYS`. Столбцы: `SRID`, `AUTH_NAME`, `AUTH_SRID`, `SRTEXT`, `PROJ4TEXT`. |

Прямые `INSERT`/`UPDATE`/`DELETE` к `USER_SRS_` запрещены (`ERR-311BF`).
Изменение справочника выполняется только процедурами пакета `SYS_SPATIAL`.
Подробности о столбцах метаобъектов — в
[Словаре данных](../data-dictionary.md#411-пространственные-данные).

## 4. Создание и преобразование геометрии

### 4.1. Из текста WKT

```sql
ST_GEOMFROMTEXT ( wkt [ , srid ] )
GEOMFROMTEXT    ( wkt [ , srid ] )
ST_POINTFROMTEXT   ( wkt [ , srid ] )
POINTFROMTEXT      ( wkt [ , srid ] )
ST_LINEFROMTEXT    ( wkt [ , srid ] )
LINEFROMTEXT       ( wkt [ , srid ] )
ST_POLYFROMTEXT    ( wkt [ , srid ] )
POLYFROMTEXT       ( wkt [ , srid ] )
ST_POLYGONFROMTEXT ( wkt [ , srid ] )
ST_RECTFROMTEXT    ( rectangle_text )
RECTFROMTEXT       ( rectangle_text )
ST_MPOINTFROMTEXT  ( wkt [ , srid ] )
MPOINTFROMTEXT     ( wkt [ , srid ] )
ST_MLINEFROMTEXT   ( wkt [ , srid ] )
MLINEFROMTEXT      ( wkt [ , srid ] )
ST_MPOLYFROMTEXT   ( wkt [ , srid ] )
MPOLYFROMTEXT      ( wkt [ , srid ] )
ST_GEOMCOLLFROMTEXT ( wkt [ , srid ] )
GEOMCOLLFROMTEXT    ( wkt [ , srid ] )
ST_GEOMFROMEWKT     ( ewkt )
GEOMFROMEWKT        ( ewkt )
```

| Параметр | Тип | Описание |
|---|---|---|
| `wkt` | Символьный | Текст WKT нужной формы. |
| `srid` | `INTEGER` | Необязательный SRID. Если задан, результат получает расширенный тип; `NULL` равносилен отсутствию аргумента. |
| `ewkt` | Символьный | Текст WKT с префиксом `SRID=…;`. |

Все функции возвращают `GEOMETRY`. Неверный текст даёт `ERR-A101A`.
Функции `ST_*FROMTEXT` ожидают строго соответствующую форму: например,
`ST_POINTFROMTEXT('LINESTRING(...)')` завершается `ERR-A1019`.

`ST_RECTFROMTEXT` принимает только `RECTANGLE(x1 y1, x2 y2)`; результат —
`POLYGON` с четырьмя вершинами.

### 4.2. Из двоичного представления WKB

```sql
ST_GEOMFROMWKB       ( wkb )
ST_GEOMFROMEWKB      ( wkb )
GEOMFROMWKB          ( wkb )
GEOMFROMEWKB         ( wkb )
ST_POINTFROMWKB      ( wkb )
POINTFROMWKB         ( wkb )
ST_LINEFROMWKB       ( wkb )
LINEFROMWKB          ( wkb )
ST_LINESTRINGFROMWKB ( wkb [ , srid ] )
ST_POLYFROMWKB       ( wkb )
POLYFROMWKB          ( wkb )
ST_RECTFROMWKB       ( wkb )
RECTFROMWKB          ( wkb )
ST_MPOINTFROMWKB     ( wkb )
MPOINTFROMWKB        ( wkb )
MLINEFROMWKB         ( wkb )
ST_MPOLYFROMWKB      ( wkb )
MPOLYFROMWKB         ( wkb )
ST_GEOMCOLLFROMWKB   ( wkb )
GEOMCOLLFROMWKB      ( wkb )
```

Аргумент `wkb` имеет тип `BINARY`; результат — `GEOMETRY`. Ошибка разбора
двоичного значения — `ERR-A1046`. Дополнительный аргумент `srid` поддерживает
только `ST_LINESTRINGFROMWKB`; остальные функции принимают ровно один
аргумент. `ST_GEOMFROMEWKB` разбирает расширенный формат EWKB и сохраняет
SRID из него.

### 4.3. Новые конструкторы

| Функция | Аргументы | Результат | Описание |
|---|---|---|---|
| `ST_GEOMETRY` | `VARCHAR` | `GEOMETRY` | Разбор WKT с проверкой; точность результата равна `ST_OBJECT_BUFFER_SIZE`. |
| `ST_MAKEPOINT`, `ST_POINT` | `x DOUBLE, y DOUBLE` | `POINT` | Точка по координатам. |
| `ST_MAKELINE` | `g1 GEOMETRY, g2 GEOMETRY` | `LINESTRING` | Линия по двум объектам. Ровно два аргумента; разное SRID — `ERR-A104F`. |
| `ST_MAKEPOLYGON` | `ring GEOMETRY` | `POLYGON` | Полигон по замкнутой линии. Ровно один аргумент. |
| `ST_POLYGON` | `ring GEOMETRY, srid INTEGER` | `POLYGON` | То же с указанием SRID. |
| `ST_MAKEENVELOPE` | `minX DOUBLE, minY DOUBLE, maxX DOUBLE, maxY DOUBLE [ , srid INTEGER ]` | `POLYGON` | Прямоугольник по двум диагональным точкам; 4 или 5 аргументов. |
| `ST_COLLECT` | `g1 GEOMETRY, g2 GEOMETRY` | `GEOMETRY` | Объединение двух объектов в `MULTI*` или `GEOMETRYCOLLECTION`. Ровно два аргумента; разное SRID — `ERR-A104F`. |

`ST_COLLECT` для однотипных объектов возвращает соответствующий `MULTI`-тип
(две точки → `MULTIPOINT`), для разных типов — `GEOMETRYCOLLECTION`.

### 4.4. Вывод геометрии

| Функция | Аргументы | Тип результата | Описание |
|---|---|---|---|
| `ST_ASTEXT`, `ASTEXT` | `g [ , precision ]` | `VARCHAR` | WKT без SRID. Точность по умолчанию `256`, допустима от `32` до максимума `VARCHAR`; иное значение — `ERR-A1034`. |
| `ST_ASEWKT`, `ASEWKT` | `g` | `VARCHAR` | EWKT с префиксом `SRID=n;`, включая `SRID=0;` для обычных объектов. |
| `ST_ASBINARY`, `ASBINARY` | `g` | `BINARY` | Двоичное представление WKB. |
| `ST_ASEWKB`, `ASEWKB` | `g` | `BINARY` | Расширенное двоичное представление EWKB. |

Для пустого объекта `ST_ASTEXT` и `ST_ASEWKT` возвращают `EMPTY`.

### 4.5. Функции SRID

```sql
ST_SRID   ( g )             -- INTEGER
SRID      ( g )
ST_SETSRID( g , srid )      -- GEOMETRY
SETSRID   ( g , srid )
ST_TRANSFORM( g , to_srid )             -- GEOMETRY
ST_TRANSFORM( g , to_proj4text )        -- GEOMETRY
ST_TRANSFORM( g , from_proj4text , to_srid )
ST_TRANSFORM( g , from_proj4text , to_proj4text )
```

`ST_SRID` возвращает SRID расширенного объекта или `0` для обычного; на
`NULL` возвращает `NULL`. `ST_SETSRID` переопределяет SRID, не изменяя
координат; результат всегда имеет расширенный тип, поэтому при SRID `0`
`ST_ASEWKT` выводит `SRID=0;…`.

`ST_TRANSFORM` пересчитывает координаты через PROJ.4. Источником текста
PROJ.4 служит `PROJ4TEXT` из `USER_SRS_`:

- числовой аргумент — SRID, по которому ищется запись (нет записи — `ERR-A1050`);
- символьный аргумент — непосредственно строка определения PROJ.4;
- если аргумент `from_` не задан, он берётся из SRID исходной геометрии;
- пустая геометрия копируется без изменений, включая SRID; SRID результата
  становится `0` только при преобразовании непустого расширенного объекта с
  текстовым PROJ.4-определением;
- если SRID источника и назначения совпадают, возвращается копия исходного
  объекта;
- ошибки инициализации и преобразования PROJ.4 — `ERR-A1051` и `ERR-A1052`.

В проверенной сборке `ST_TRANSFORM` не зарегистрирован, поскольку библиотека
PROJ.4 не включена: обращение к функции даёт `ERR-31129`.

## 5. Свойства и доступ к элементам

| Функция | Аргументы | Результат | Описание и допустимая форма |
|---|---|---|---|
| `ST_DIMENSION`, `DIMENSION` | `g` | `INTEGER` | Размерность: `0` для точек, `1` для линий, `2` для полигонов; для коллекций — максимальная размерность элементов, для `EMPTY` — `-1`. |
| `ST_GEOMETRYTYPE`, `GEOMETRYTYPE` | `g` | `VARCHAR` | Имя формы: `POINT`, `LINESTRING`, `POLYGON`, `MULTIPOINT`, `MULTILINESTRING`, `MULTIPOLYGON`, `GEOMETRYCOLLECTION`. |
| `ST_ISEMPTY`, `ISEMPTY` | `g` | `INTEGER` | `1`, если объект пуст, иначе `0`. |
| `ST_ISSIMPLE`, `ISSIMPLE` | `g` | `INTEGER` | `1`, если объект простой (нет самопересечений). |
| `ST_ISVALID`, `ISVALID` | `g [ , check ]` | `INTEGER` | Полная проверка объекта: `1` для валидного, `0` для невалидного. При `check = 1` проверяется только размер структуры `POLYGON`/`MULTIPOLYGON`/`GEOMETRYCOLLECTION` и возвращается `1` либо `-1`. |
| `ST_ISVALIDHEADER`, `ISVALIDHEADER` | `g` | `INTEGER` | Проверка признака валидности в заголовке без полного обхода. |
| `ST_ISCOLLECTION` | `g` | `INTEGER` | `1` для `GEOMETRYCOLLECTION`. |
| `ST_BOUNDARY`, `BOUNDARY` | `g` | `GEOMETRY` | Граница объекта. |
| `ST_ENVELOPE`, `ENVELOPE` | `g` | `GEOMETRY` | MBR в виде `POLYGON`. |
| `ST_X`, `COORDX`, `X`, `ST_Y`, `COORDY`, `Y` | `g` | `DOUBLE` | Координата точки; для иных форм — `ERR-A1019`. |
| `ST_STARTPOINT`, `STARTPOINT` | `g` | `GEOMETRY` | Первая точка `LINESTRING`. |
| `ST_ENDPOINT`, `ENDPOINT` | `g` | `GEOMETRY` | Последняя точка `LINESTRING`. |
| `ST_ISRING`, `ISRING` | `g` | `INTEGER` | `1`, если линия замкнута и проста. |
| `ST_ISCLOSED`, `ISCLOSED` | `g` | `INTEGER` | `1`, если линия или мультилиния замкнута. |
| `ST_NUMPOINTS`, `NUMPOINTS` | `g` | `INTEGER` | Число точек; применимо ко всем формам. |
| `ST_POINTN`, `POINTN` | `g , n` | `GEOMETRY` | Точка с номером `n` (с `1`) из `LINESTRING`. |
| `ST_CENTROID`, `CENTROID` | `g` | `GEOMETRY` | Центр тяжести `POLYGON` или `MULTIPOLYGON`. |
| `ST_POINTONSURFACE`, `POINTONSURFACE` | `g` | `GEOMETRY` | Точка внутри `POLYGON` или `MULTIPOLYGON`. |
| `ST_AREA`, `AREA` | `g` | `DOUBLE` | Площадь `POLYGON` или `MULTIPOLYGON`. |
| `ST_LENGTH`, `GEOMETRYLENGTH` | `g` | `DOUBLE` | Длина `LINESTRING` или `MULTILINESTRING`. |
| `ST_EXTERIORRING`, `EXTERIORRING` | `g` | `GEOMETRY` | Внешнее кольцо `POLYGON`. |
| `ST_NUMINTERIORRING`, `NUMINTERIORRING` | `g` | `INTEGER` | Число внутренних колец (`POLYGON`, `MULTIPOLYGON`). |
| `ST_INTERIORRINGN`, `INTERIORRINGN` | `g , n` | `GEOMETRY` | Внутреннее кольцо `POLYGON` с номером `n` (с `1`). |
| `ST_NUMGEOMETRIES`, `NUMGEOMETRIES` | `g` | `INTEGER` | Число элементов `MULTI*` или `GEOMETRYCOLLECTION`. |
| `ST_GEOMETRYN`, `GEOMETRYN` | `g , n` | `GEOMETRY` | Элемент с номером `n` (с `1`) из `MULTI*` или коллекции. |
| `ST_MINX`, `MINX`, `ST_MAXX`, `MAXX`, `ST_MINY`, `MINY`, `ST_MAXY`, `MAXY` | `g` | `DOUBLE` | Экстремумы координат из MBR объекта. |
| `ST_REVERSE`, `REVERSE` | `g` | `GEOMETRY` | Обратный порядок точек; для точки возвращает её же, для `EMPTY` — `ERR-A1019`. |

Номер элемента в `ST_POINTN`, `ST_GEOMETRYN` и `ST_INTERIORRINGN` начинается с
`1`. Вызов для неприменимой формы завершается `ERR-A1019`; работа с
невалидной геометрией — `ERR-A104D` или `ERR-A1049`.

## 6. Предикаты

### 6.1. Топологические предикаты

```sql
ST_EQUALS     ( g1 , g2 )     EQUALS     ( g1 , g2 )
ST_DISJOINT   ( g1 , g2 )     DISJOINT   ( g1 , g2 )
ST_TOUCHES    ( g1 , g2 )     TOUCHES    ( g1 , g2 )
ST_WITHIN     ( g1 , g2 )     WITHIN     ( g1 , g2 )
ST_OVERLAPS   ( g1 , g2 )     OVERLAPS   ( g1 , g2 )
ST_CROSSES    ( g1 , g2 )     CROSSES    ( g1 , g2 )
ST_INTERSECTS ( g1 , g2 )     INTERSECTS ( g1 , g2 )
ST_CONTAINS   ( g1 , g2 )     CONTAINS   ( g1 , g2 )
ST_RELATE     ( g1 , g2 , pattern )   RELATE ( g1 , g2 , pattern )
```

Все возвращают `BOOLEAN`; `g1` и `g2` — `GEOMETRY`. `pattern` в `ST_RELATE` —
строка из 9 символов, каждый из которых — `*`, `T`, `F`, `0`, `1` или `2`;
иначе `ERR-A1036`.

```sql
SELECT id FROM places
 WHERE ST_CONTAINS(shape, GEOMETRY'POINT(1 2)');
```

### 6.2. Отрицания

Доступны версии с префиксом `NOT`:

```sql
NOTEQUALS   ( g1 , g2 )    NOTCONTAINS   ( g1 , g2 )
NOTTOUCHES  ( g1 , g2 )    NOTRELATE     ( g1 , g2 , pattern )
NOTWITHIN   ( g1 , g2 )    NOTCROSSES    ( g1 , g2 )
NOTOVERLAPS ( g1 , g2 )
```

Они возвращают `BOOLEAN` и равнозначны отрицанию соответствующего
положительного предиката. Версий с префиксом `ST_NOT…` нет.

### 6.3. MBR-предикаты

```sql
ST_ISMBRINTERSECTS ( g1 , g2 )   ISMBRINTERSECTS ( g1 , g2 )   ISMBBINTERSECTS ( g1 , g2 )
ST_ISMBRCONTAINS   ( g1 , g2 )   ISMBRCONTAINS   ( g1 , g2 )   ISMBBCONTAINS   ( g1 , g2 )
ST_ISMBRWITHIN     ( g1 , g2 )   ISMBRWITHIN     ( g1 , g2 )   ISMBBWITHIN     ( g1 , g2 )
```

Предикаты сравнивают только минимальные ограничивающие прямоугольники и
возвращают `BOOLEAN`. В `ST_ISMBRCONTAINS` первым аргументом является
содержащий объект, в `ST_ISMBRWITHIN` — объект, проверяемый на вхождение;
`ST_ISMBRINTERSECTS` симметричен.
Имена `ISMBB*` сохранены для совместимости и являются
полноценными синонимами `ISMBR*`. Диапазон по `RTREE` строят MBR-предикаты
(`ST_ISMBR*`/`ISMBB*`) и большинство топологических (`ST_CONTAINS`,
`ST_INTERSECTS`, `ST_WITHIN`, `ST_TOUCHES`, `ST_OVERLAPS`, `ST_CROSSES`,
`ST_EQUALS`); `ST_DISJOINT` и `ST_RELATE` диапазон не строят.

`IS NULL` и `IS NOT NULL` над геометрическим столбцом индекс `RTREE` не
используют: всегда выполняется полное сканирование.

## 7. Геометрические операции

| Функция | Аргументы | Результат | Описание |
|---|---|---|---|
| `ST_DISTANCE`, `DISTANCE` | `g1 , g2` | `DOUBLE` | Кратчайшее расстояние между объектами. |
| `ST_INTERSECTION`, `INTERSECTION` | `g1 , g2` | `GEOMETRY` | Пересечение. |
| `ST_DIFFERENCE`, `DIFFERENCE` | `g1 , g2` | `GEOMETRY` | Разность. |
| `ST_UNION`, `UNION` | `g1 , g2` | `GEOMETRY` | Объединение. |
| `ST_SYMDIFFERENCE`, `SYMDIFFERENCE` | `g1 , g2` | `GEOMETRY` | Симметрическая разность. |
| `ST_BUFFER`, `BUFFER` | `g , distance DOUBLE` | `GEOMETRY` | Буферная зона. Отрицательное расстояние — `ERR-A1035`. |
| `ST_CONVEXHULL`, `CONVEXHULL` | `g` | `GEOMETRY` | Выпуклая оболочка. |

Операции с невалидной геометрией завершаются `ERR-A104D` либо `ERR-A1049`.
`ST_CONVEXHULL` для `POINT`, `MULTIPOINT`, `LINESTRING`, `MULTILINESTRING` и
`EMPTY` возвращает копию исходного объекта; преобразование выполняется только
для `POLYGON` и `MULTIPOLYGON`.

## 8. Пространственный индекс RTREE

### 8.1. Создание

```sql
CREATE INDEX index_name
    ON table_name ( geometry_column )
    [ INDEXTYPE IS RTREE ];
```

Тип индекса по умолчанию для столбца `GEOMETRY` — `RTREE`, поэтому
`INDEXTYPE IS RTREE` можно опустить. Индекс существует для дисковых и
памятных таблиц; его внутренний тип — `6`.

```sql
CREATE INDEX places_g_idx ON places(shape);
CREATE INDEX places_wgs_idx ON places(wgs84) INDEXTYPE IS RTREE;
```

### 8.2. Ограничения и ошибки

| Ограничение | Ошибка |
|---|---|
| Индекс `RTREE` не может быть уникальным | `ERR-3123C` |
| Индекс `RTREE` не может быть составным | `ERR-31237` |
| Индекс `RTREE` нельзя построить по негеометрическому столбцу | `ERR-31237` |
| `INDEXTYPE IS BTREE` по столбцу `GEOMETRY` | `ERR-31237` |
| Неизвестный тип индекса, например `INDEXTYPE IS TDRTREE` | `ERR-11059` |
| Повторный индекс `RTREE` по тому же столбцу | `ERR-31051` |
| Несекционированный индекс по секционированной таблице в памяти (или volatile) | `ERR-313D0` |

Тип `TDRTREE` допускается грамматикой оператора, но не зарегистрирован в
системе, поэтому завершается `ERR-11059`.

### 8.3. Использование в запросе

Индекс `RTREE` используется для range-поиска, если в условии присутствует
один из MBR-предикатов `ST_ISMBRCONTAINS`, `ST_ISMBRINTERSECTS`,
`ST_ISMBRWITHIN` (синонимы `ISMBB*`) или один из топологических предикатов
`ST_CONTAINS`, `ST_INTERSECTS`, `ST_WITHIN`, `ST_TOUCHES`, `ST_OVERLAPS`,
`ST_CROSSES`, `ST_EQUALS`. `ST_DISJOINT` и `ST_RELATE` диапазон не строят.
В плане запроса появляется строка вида:

```text
SCAN ( TABLE: SYS.PLACES, INDEX: SYS.PLACES_G_IDX, RANGE SCAN, ACCESS: ??, COST: 0.02 )
```

Предикаты, не участвующие в построении диапазона, остаются фильтром.
Условия, объединённые через `OR`, сливаются в один range-поиск.

### 8.4. Привилегии

Создание индекса подчиняется общим правилам DDL: создатель должен быть
владельцем таблицы либо обладать `CREATE ANY INDEX` / `INDEX` на таблице.
Отдельной привилегии для пространственного индекса нет.

### 8.5. Метаданные и мониторинг

| Объект | Сведения |
|---|---|
| `SYS_INDICES_` | `INDEX_TYPE = 6` у индекса `RTREE`, `IS_UNIQUE = F`, `COLUMN_CNT = 1`. |
| `V$DISK_RTREE_HEADER` | Заголовок дискового R-дерева: идентификаторы, состояние, экстенты. |
| `V$MEM_RTREE_HEADER` | Заголовок R-дерева в памяти. |
| `V$MEM_RTREE_NODEPOOL` | Пул узлов памятных R-деревьев. |
| `D$DISK_INDEX_RTREE_*`, `D$MEM_INDEX_RTREE_*`, `D$VOL_INDEX_RTREE_*` | Внутренние таблицы дампа структуры R-дерева. |

## 9. Параметры и подсказки

| Параметр | Диапазон | По умолчанию | Назначение |
|---|---|---|---|
| `ST_OBJECT_BUFFER_SIZE` | `32000…104857600` | `32000` | Размер буфера для результатов геометрических функций. Задаётся в `altibase.properties`, `ALTER SYSTEM` и `ALTER SESSION`. |
| `ST_ALLOW_INVALID_OBJECT` | `0…2` | `0` | `0` — проверять объекты; `1` и `2` — допускать невалидные объекты. |
| `ST_GEOMETRY_VALIDATION_ENABLE` | `0…1` | `1` | Включение проверки записываемой геометрии. |
| `ST_USE_CLIPPER_LIBRARY` | `0…1` | `0` | `0` — библиотека GPC, `1` — встроенный клиппер. |
| `ST_CLIP_TOLERANCE` | `0…8` | `3` | Точность операций клиппинга (от `1e-4` до `1e-12`, по умолчанию `1e-7`). |

Размер буфера можно переопределить для одного оператора подсказкой:

```sql
SELECT /*+ ST_OBJECT_BUFFER_SIZE(100000) */
       ST_ASTEXT(shape)
  FROM places;
```

Допустимы оба имени подсказки: `ST_OBJECT_BUFFER_SIZE(n)` и
`ALTI_ST_OBJECT_BUFFER_SIZE(n)`. При нехватке буфера во время выполнения
геометрической функции возникает `ERR-A1039`.

`ST_ALLOW_INVALID_OBJECT` и `ST_GEOMETRY_VALIDATION_ENABLE` управляют одним и
тем же внутренним флагом проверки; последнее заданное значение имеет
приоритет. Оба параметра изменяемые, поэтому изменение действует без
перезапуска сервера.

## 10. Пакет SYS_SPATIAL

Пакет `SYS_SPATIAL` и публичный синоним создаются отдельным скриптом поставки
`packages/sys_spatial.sql`; в проверенной сборке они не установлены, вызов
завершается `ERR-313C3`. Перед примерами этого раздела и §12.4 выполните
установку пакета.

```sql
CREATE OR REPLACE PACKAGE SYS_SPATIAL IS
    PROCEDURE ADD_SPATIAL_REF_SYS (
        SRID      IN INTEGER,
        AUTH_NAME IN VARCHAR(256),
        AUTH_SRID IN INTEGER,
        SRTEXT    IN VARCHAR(2048),
        PROJ4TEXT IN VARCHAR(2048) );

    PROCEDURE DELETE_SPATIAL_REF_SYS (
        SRID      IN INTEGER,
        AUTH_NAME IN VARCHAR(256) );
END SYS_SPATIAL;
```

| Процедура | Действие |
|---|---|
| `ADD_SPATIAL_REF_SYS` | Добавляет строку в `USER_SRS_`. `SRID` не должен повторяться, как и `AUTH_SRID`; дубликат — `ERR-11058`. |
| `DELETE_SPATIAL_REF_SYS` | Удаляет строку по паре `(SRID, AUTH_NAME)`. Если строк нет — `ERR-3147A`. |

Обе процедуры работают с метаданными: после вызова требуется `COMMIT`.

```sql
EXECUTE SYS_SPATIAL.ADD_SPATIAL_REF_SYS(
    4326, 'EPSG', 4326,
    'GEOGCS["WGS 84"]',
    '+proj=longlat +datum=WGS84 +no_defs' );
COMMIT;

SELECT SRID, AUTH_NAME, AUTH_SRID FROM SYSTEM_.USER_SRS_;
```

Для вызова процедур пакета нужна привилегия `EXECUTE ANY PROCEDURE`; без неё
возникает `ERR-311B1`. Прямые изменения `USER_SRS_` запрещены (`ERR-311BF`).

Процедуры пакета являются обёртками над внутренними функциями
`ADD_USER_SRS` и `DELETE_USER_SRS`. Прямой вызов этих внутренних функций как
скалярной функции в `SELECT` в проверенной сборке привёл к аварийному
завершению сервера; используйте только `SYS_SPATIAL`.

## 11. Ошибки

### 11.1. Пространственные ошибки

| Код | Имя | Причина |
|---|---|---|
| `ERR-A100D` | `stERR_ABORT_INVALID_LENGTH` | Недопустимая точность `GEOMETRY` или длина данных. |
| `ERR-A1010` | `stERR_ABORT_VALUE_OVERFLOW` | SRID вне диапазона `INTEGER`. |
| `ERR-A1018` | `stERR_ABORT_NOT_SUPPORTED_OBJECT_TYPE` | Неподдерживаемый тип объекта. |
| `ERR-A1019` | `stERR_ABORT_OBJECT_TYPE_NOT_APPLICABLE` | Форма геометрии не применима к функции. |
| `ERR-A101A` | `stERR_ABORT_INVALID_WKT` | Ошибка разбора WKT. |
| `ERR-A1034` | `stERR_ABORT_INVALID_FUNCTION_PRECISION` | Недопустимая точность `ST_ASTEXT`. |
| `ERR-A1035` | `stERR_ABORT_INVALID_BUFFER_DISTANCE` | Отрицательное расстояние в `ST_BUFFER`. |
| `ERR-A1036` | `stERR_ABORT_INVALID_RELATE_PATTERN` | Неверный шаблон `ST_RELATE`. |
| `ERR-A1039` | `stERR_ABORT_OBJECT_BUFFER_OVERFLOW` | Не хватает `ST_OBJECT_BUFFER_SIZE`. |
| `ERR-A1046` | `stERR_ABORT_INVALID_WKB` | Ошибка разбора WKB. |
| `ERR-A104D` | `stERR_ABORT_INVALID_GEOMETRY` | Операция над невалидной геометрией. |
| `ERR-A104E` | `stERR_ABORT_INVALID_SRID` | SRID значения не совпадает с SRID столбца. |
| `ERR-A104F` | `stERR_ABORT_MIXED_SRID` | Разные SRID в `ST_COLLECT`, `ST_MAKELINE`, `ST_MAKEPOLYGON`. |
| `ERR-A1050` | `stERR_ABORT_UNKNOWN_SRID` | Нет записи в `USER_SRS_`. |
| `ERR-A1051` | `stERR_ABORT_PROJ4_INIT_FAILED` | Ошибка инициализации PROJ.4. |
| `ERR-A1052` | `stERR_ABORT_PROJ4_TRANSFORM_FAILED` | Ошибка преобразования PROJ.4. |

Полный список сообщений — в [Кодах ошибок](../error-codes.md).

### 11.2. Ошибки DDL и вызовов

| Код | Ситуация |
|---|---|
| `ERR-11058` | Дубликат `SRID` или `AUTH_SRID` в `USER_SRS_`. |
| `ERR-11059` | Неизвестное имя типа индекса. |
| `ERR-31051` | Повторный индекс `RTREE` по тому же столбцу. |
| `ERR-311ED` | `PRIMARY KEY` или `UNIQUE` на столбце `GEOMETRY`. |
| `ERR-31237` | Индекс нельзя создать для данного типа данных. |
| `ERR-3123C` | Уникальный или составной индекс по геометрии. |
| `ERR-313D0` | Несекционированный индекс по секционированной таблице в памяти (или volatile). |
| `ERR-31473` | Изменение SRID столбца конфликтует с уже сохранёнными значениями. |
| `ERR-31474` | Атрибут `SRID` у столбца не-geometry. |
| `ERR-3147A` | `DELETE_SPATIAL_REF_SYS`: нет подходящей строки. |
| `ERR-311B1` | Нет привилегии на выполнение процедуры пакета. |
| `ERR-311BF` | Прямая DML-операция над метатаблицей. |
| `ERR-31129` | Функция не зарегистрирована в сборке (`ST_TRANSFORM`). |
| `ERR-31193` | Предикат с типом `BOOLEAN` в списке `SELECT`. |

## 12. Примеры

### 12.1. Таблица, индекс и запрос

```sql
CREATE TABLE places (
    id    INTEGER,
    name  VARCHAR(100),
    shape GEOMETRY SRID 4326
);

CREATE INDEX places_shape_idx ON places(shape) INDEXTYPE IS RTREE;

INSERT INTO places VALUES
  (1, 'Точка A', GEOMETRY'SRID=4326;POINT(37.6 55.7)');

SELECT id, name, ST_ASTEXT(shape)
  FROM places
 WHERE ST_ISMBRINTERSECTS(
           shape,
           GEOMETRY'SRID=4326;POLYGON((37 55,37 56,38 56,38 55,37 55))' );
```

### 12.2. Построение геометрии

```sql
SELECT ST_ASTEXT(ST_MAKEPOINT(1, 2)) FROM DUAL;
-- POINT(1 2)

SELECT ST_ASTEXT(ST_MAKEENVELOPE(0, 0, 2, 3)) FROM DUAL;
-- POLYGON((0 0, 2 0, 2 3, 0 3, 0 0))

SELECT ST_ASEWKT(ST_SETSRID(GEOMETRY'POINT(1 2)', 4326)) FROM DUAL;
-- SRID=4326;POINT(1 2)

SELECT ST_ASTEXT(ST_COLLECT(GEOMETRY'POINT(1 2)', GEOMETRY'POINT(3 4)')) FROM DUAL;
-- MULTIPOINT(1 2, 3 4)
```

### 12.3. Проверка валидности

```sql
SELECT ST_ISVALID(GEOMETRY'POLYGON((0 0,2 2,0 2,2 0,0 0))') FROM DUAL;
-- 0

SELECT ST_AREA(GEOMETRY'POLYGON((0 0,2 2,0 2,2 0,0 0))') FROM DUAL;
-- ERR-A104D
```

### 12.4. Справочник систем координат

```sql
EXECUTE SYS_SPATIAL.ADD_SPATIAL_REF_SYS(
    3857, 'EPSG', 3857,
    'PROJCS["WGS 84 / Pseudo-Mercator"]',
    '+proj=merc +a=6378137 +b=6378137 +lat_ts=0 +lon_0=0 '
    '+x_0=0 +y_0=0 +datum=WGS84 +units=m +no_defs' );
COMMIT;

SELECT SRID, AUTH_NAME, AUTH_SRID
  FROM SPATIAL_REF_SYS
 ORDER BY SRID;
```

## 13. Ограничения и особенности

1. Поддерживается только двумерная геометрия; Z-координаты и 3D-типы в WKT
   не разбираются.
2. Имена `POINT`, `LINESTRING` и др. при объявлении столбца — синонимы
   `GEOMETRY`, а не отдельные типы с проверкой формы значения.
3. `ST_ASEWKT` добавляет префикс `SRID=0;` даже для объектов без SRID.
4. `ST_TRANSFORM` отсутствует в проверенной сборке; при наличии PROJ.4
   функция доступна в четырёх форматах, перечисленных выше.
5. Прямой вызов `ADD_USER_SRS` / `DELETE_USER_SRS` из `SELECT` приводил к
   аварийному завершению сервера; используйте пакет `SYS_SPATIAL`.
6. Невалидная геометрия (например, самопересекающееся кольцо) может быть
   создана литералом и записана в таблицу; `ST_ISVALID` возвращает `0`, а
   геометрические операции завершаются `ERR-A104D`.
7. `IS NULL` и `IS NOT NULL` по геометрическому столбцу всегда дают полное
   сканирование, даже при наличии `RTREE`.
8. Результат пространственных предикатов имеет тип `BOOLEAN`, поэтому такие
   выражения нельзя вывести в списке `SELECT`; используйте `WHERE`.
9. Содержимое `USER_SRS_` изменяется только через `SYS_SPATIAL`; изменения
   требуют `COMMIT` и не сохраняются при откате транзакции.
10. Пространственные имена (`AREA`, `POINT`, `GEOMETRY`, `SRID`, `ASTEXT` и
    др.) не зарезервированы и могут быть именами таблиц и столбцов;
    исключение составляют общие SQL-ключевые слова `UNION` и `WITHIN`.
11. `GEOMETRY` допустим как тип параметра и локальной переменной PSM; в
    триггере значение геометрического столбца использовано быть не может.
12. Процедур `ADDGEOMETRYCOLUMNS` и `DROPGEOMETRYCOLUMNS` в DBVM нет: записи
    о геометрических столбцах ведутся автоматически.
13. `NULL` и `EMPTY` учитываются при подсчёте через `RTREE`: результат
    `COUNT(*)` с подсказкой `index` совпадает с полным сканированием;
    предикаты MBR эти значения не выбирают.

[Назад к разделу](README.md) · [На главную](../../README.md)
