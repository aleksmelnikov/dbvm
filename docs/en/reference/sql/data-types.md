[Back to section](README.md) · [Home](../../README.md)

# Data types

DBVM data type reference: supported types, ranges, storage sizes, literals and
conversions.

## Contents

- [1. General rules](#1-general-rules)
    - [1.1. Declaring a type](#11-declaring-a-type)
    - [1.2. Aliases](#12-aliases)
    - [1.3. FIXED, VARIABLE and IN ROW](#13-fixed-variable-and-in-row)
- [2. Character types](#2-character-types)
- [3. Numeric types](#3-numeric-types)
- [4. Date and time](#4-date-and-time)
- [5. Binary types](#5-binary-types)
- [6. Large objects (LOB)](#6-large-objects-lob)
- [7. Spatial data](#7-spatial-data)
- [8. Special types](#8-special-types)
- [9. Literals](#9-literals)
- [10. NULL](#10-null)
- [11. Type conversions](#11-type-conversions)
- [12. Example](#12-example)
- [13. Open issues](#13-open-issues)

## 1. General rules

A data type determines which values a column can store, how much space a value
occupies and which operations can be applied to it.

### 1.1. Declaring a type

A type is specified after a column or variable name:

```sql
column_name type [(arguments)]
```

Type names are case-insensitive. Precision and scale are integers. For
variable-length types, storage can be specified as `FIXED` or `VARIABLE`, and
`IN ROW` can be used to keep part of a value in the row.

### 1.2. Aliases

| Alias | Equivalent | Note |
|---|---|---|
| `INT` | `INTEGER` | — |
| `VARCHAR2` | `VARCHAR` | — |
| `DECIMAL` | `NUMERIC` | — |
| `RAW` | `VARBYTE` | — |
| `NUMBER(p[, s])` | `NUMERIC(p[, s])` | — |
| `NUMBER` without arguments | `FLOAT` | Not the same as `NUMERIC` with default arguments. |

### 1.3. FIXED, VARIABLE and IN ROW

`FIXED` and `VARIABLE` specify the preferred storage mode for a column value: in the main row or in a separate area. Disk tables ignore these options and use the disk-table storage format. For memory tables the specified mode is used, but DBVM may store a variable column as `FIXED` when its maximum size fits in the row.

`IN ROW` accepts values from 0 to 4000 and specifies the maximum actual value length that remains in the row. For example, with `VARCHAR(400) IN ROW 200`, a value is stored in the row when its actual length does not exceed 200 bytes; the variable-column descriptor (`smVCDescInMode`) is kept in the fixed part of the row: when the value fits, both the descriptor and the data are stored in the row; otherwise the descriptor marks the value as out-of-row and points to its data. For variable columns in memory tables, the default threshold is set by `MEMORY_VARIABLE_COLUMN_IN_ROW_SIZE` (32 bytes).

`BLOB` and `CLOB` columns use a separate LOB storage type; `IN ROW` only controls where their data is stored.

## 2. Character types

| Type | Syntax | Length | Size | Note |
|---|---|---|---|---|
| `CHAR` | `CHAR[(M)]` | 0…32000 bytes | `M + 2` | Fixed length; padded with spaces on the right. |
| `VARCHAR` | `VARCHAR[(M)]` | 0…32000 bytes | `L + 2` | Variable length; no padding is added. |
| `NCHAR` | `NCHAR[(M)]` | 0…16000 characters (UTF16), 0…10666 (UTF8) | `2*M + 2` (UTF16), `3*M + 2` (UTF8) | National character set; fixed length. |
| `NVARCHAR` | `NVARCHAR[(M)]` | 0…16000 characters (UTF16), 0…10666 (UTF8) | `2*L + 2` (UTF16), `3*L + 2` (UTF8) | National character set; variable length. |

`M` is the declared length and `L` is the actual value length. For `CHAR`,
`VARCHAR` and their aliases the length is specified in bytes; for `NCHAR` and
`NVARCHAR` it is specified in characters. If the length is omitted, 1 is used.
The listed maxima apply to table columns. An explicit length of `0` is valid
for `CHAR`, `VARCHAR`, `NCHAR`, and `NVARCHAR` and is preserved in metadata.

`CHAR` pads a short value with spaces up to the declared length. `VARCHAR`
stores only the characters actually entered. `NCHAR` and `NVARCHAR` differ from
`CHAR` and `VARCHAR` in that they use the national character set.

## 3. Numeric types

| Type | Syntax | Range and precision | Size | Note |
|---|---|---|---|---|
| `SMALLINT` | `SMALLINT` | −32767…32767 | 2 bytes | Integer. |
| `INTEGER` | `INTEGER`, `INT` | −2147483647…2147483647 | 4 bytes | Integer. |
| `BIGINT` | `BIGINT` | −9223372036854775807…9223372036854775807 | 8 bytes | Integer. |
| `NUMERIC` | `NUMERIC[(p[, s])]` | `p` 0…38, `s` −84…128 | `3 + floor((p + 2) / 2)` | Fixed-point decimal. |
| `DECIMAL` | `DECIMAL[(p[, s])]` | Same as `NUMERIC` | Same as `NUMERIC` | Alias for `NUMERIC`. |
| `FLOAT` | `FLOAT[(p)]` | `p` 0…38; values approximately from −1E+125 to 1E+125 | `3 + floor((p + 2) / 2)` | Decimal floating-point number. |
| `NUMBER` | `NUMBER[(p[, s])]` | `p` 0…38, `s` −84…128 | `3 + floor((p + 2) / 2)` | With arguments — `NUMERIC`; without arguments — `FLOAT`. |
| `REAL` | `REAL` | IEEE 754, approximately ±3.4E38 | 4 bytes | Single-precision floating-point number. |
| `DOUBLE` | `DOUBLE` | IEEE 754, approximately ±1.8E308 | 8 bytes | Double-precision floating-point number. |

If precision is omitted for `NUMERIC`, 38 is used; if scale is omitted, 0 is
used. An explicit precision of `p = 0` is also valid; `DESC` displays such a
type without arguments. Scale can be negative: for example, `NUMERIC(7, -2)`
stores a value rounded to hundreds.

For `FLOAT`, precision is the number of significant decimal digits; the default
is 38. An explicit precision of `p = 0` is valid and is also displayed without
arguments. In the size formulas, `(p + 2) / 2` uses integer division.

`NUMBER` without arguments is not a synonym for `NUMERIC` with default
arguments: it behaves as `FLOAT`. `NUMBER(p)` and `NUMBER(p, s)` are equivalent
to `NUMERIC(p)` and `NUMERIC(p, s)`.

> **DBVM-specific behavior.** The minimum of signed integers is shifted up by
> one: −32768, −2147483648 and −9223372036854775808 are reserved as NULL
> markers. Therefore the valid minimum of `SMALLINT`, `INTEGER` and `BIGINT` is
> one greater than the usual minimum.

## 4. Date and time

| Type | Syntax | Range | Size | Note |
|---|---|---|---|---|
| `DATE` | `DATE` | 0000-01-01…9999-12-31 | 8 bytes | Date and time with microsecond precision. |

`DATE` stores date and time; the time zone is not stored in the value. The
output format depends on `DEFAULT_DATE_FORMAT` (default `DD-MON-RRRR`); use
`TO_DATE` and `TO_CHAR` for explicit parsing and formatting.

The special `TIMESTAMP` type is described in section 8.

## 5. Binary types

| Type | Syntax | Length | Size | Note |
|---|---|---|---|---|
| `BIT` | `BIT[(M)]` | 0…64000 bits | `ceil(M / 8) + 4` | Fixed-length bit value. |
| `VARBIT` | `VARBIT[(M)]` | 0…64000 bits | `ceil(L / 8) + 4` | Variable-length bit value. |
| `BYTE` | `BYTE[(M)]` | 0…32000 bytes | `M + 2` | Fixed-length binary value. |
| `VARBYTE` | `VARBYTE[(M)]`, `RAW[(M)]` | 0…32000 bytes | `L + 2` | Variable-length binary value. |
| `NIBBLE` | `NIBBLE[(M)]` | 0…254 nibbles | `ceil(M / 2) + 1` | Packed 4-bit units. |

If the length is omitted, 1 is used for `BIT`, `VARBIT`, `BYTE`, `VARBYTE` and
`NIBBLE`. `M` is the declared length and `L` is the actual value length. An
explicit length of `0` is valid, but for these binary types
`SYS_COLUMNS_.PRECISION` remains zero while `DESC` displays the maximum length:
64000 for `BIT`/`VARBIT`, 32000 for `BYTE`/`VARBYTE`, and 254 for `NIBBLE`.

## 6. Large objects (LOB)

| Type | Syntax | Maximum size | Note |
|---|---|---|---|
| `BLOB` | `BLOB` | 104,857,600 bytes (100 MiB) | Binary data. |
| `CLOB` | `CLOB` | 104,857,600 bytes (100 MiB) | Text data. |

`BLOB` and `CLOB` values are stored outside the main row; the row contains a
locator. Part of a value can be stored in the row using `IN ROW` or the
`MEMORY_LOB_COLUMN_IN_ROW_SIZE` (default 64 bytes) and
`DISK_LOB_COLUMN_IN_ROW_SIZE` (default 3900 bytes) properties.

`BLOB` and `CLOB` cannot be used in `ORDER BY`, `GROUP BY`, `HAVING`,
`CONNECT BY`, `DISTINCT`, or set operators (`UNION`, `INTERSECT`, `MINUS`).

## 7. Spatial data

| Type | Syntax | Length and size | Note |
|---|---|---|---|
| `GEOMETRY` | `GEOMETRY[(M)]` | `M` 8…104857600 bytes; default 32000; size `M + 40` | Spatial value. |

A coordinate system `SRID` can be specified for a `GEOMETRY` column. Spatial
predicates and functions are described in the spatial data reference. The
client does not display a `GEOMETRY` value directly; use `ST_ASTEXT` for text
output.

Like LOB, `GEOMETRY` cannot be used in `ORDER BY`, `GROUP BY`, `HAVING`,
`CONNECT BY`, `DISTINCT`, or set operators. Spatial predicates are used for
searches.

## 8. Special types

These types either have a special purpose or are not ordinary column types.

| Type | Availability | Purpose |
|---|---|---|
| `TIMESTAMP` | A column, at most one per table | Service timestamp stored as `BYTE(8)`. `DEFAULT` is prohibited. An `INSERT` without a value generates one automatically; an `UPDATE` refreshes it when the column is not listed in `SET`. An explicit `BYTE(8)` value is allowed. Used for replication conflict resolution. |
| `BOOLEAN` | PSM only | Boolean value; cannot be a table column type. |
| `INTERVAL` | Not declared | Internal interval type; cannot be a column type. |
| `BINARY` | Not declared | Internal binary protocol type; cannot be a column type. |
| `BLOB_LOCATOR`, `CLOB_LOCATOR` | Not declared | Internal LOB locator types; cannot be column types. |
| `ECHAR`, `EVARCHAR` | Not declared directly | Created by the column encryption mechanism. |

Do not confuse `TIMESTAMP`, `BOOLEAN`, `INTERVAL` and `BINARY` with
same-named concepts in other DBMSs: in DBVM their availability depends on the
context shown in the table.

## 9. Literals

Character values are written in single quotation marks. A single quotation mark
inside a string is doubled:

```sql
'text'
'It''s'
N'text'
U'text'
```

`N'...'` specifies a national character set literal, `U'...'` specifies a
Unicode literal.

Numeric literals are written without quotation marks:

```sql
123
-45.67
1.2E3
```

To specify a type explicitly, use the `TYPE'value'` form:

```sql
DATE'22-OCT-2026'
CHAR'1928'
INTEGER'1020'
FLOAT'123.1234'
BIT'1000'
```

The date format in a `DATE'...'` literal depends on `DEFAULT_DATE_FORMAT`. To
use a format independent of the setting, use `TO_DATE`:

```sql
TO_DATE('2026-10-22', 'YYYY-MM-DD')
```

## 10. NULL

`NULL` means the absence of a value. It is allowed in columns of any type
unless the column is declared `NOT NULL` or is part of the primary key.

`NULL` is not equal to zero or a string of spaces. Comparisons with `NULL` and
arithmetic operations on it produce an indeterminate result; use `IS NULL` and
`IS NOT NULL` to test for it and `NVL` to substitute a value.

In character and binary types, a zero-length value is treated as `NULL`; in
particular, the empty string `''` is stored as `NULL`.

For signed integers and floating-point numbers, some bit patterns are reserved
for `NULL`. Therefore the ranges of integer types start one greater than the
usual minimum.

## 11. Type conversions

DBVM performs implicit conversions in the following cases:

- when a numeric value is compared with a character value, the character value
  is converted to a numeric value;
- when a date is compared with a character value, the character value is
  converted to a date;
- on `INSERT` and `UPDATE`, a value is converted to the target column type;
- a function argument is converted to the type declared in the function
  signature.

Conversion to `FLOAT` or `DOUBLE` may lose precision.

Explicit conversion is performed with `CAST` or with `TO_CHAR`, `TO_DATE` and
`TO_NUMBER`:

```sql
CAST('42' AS INTEGER)
CAST(42 AS VARCHAR(10))
TO_DATE('2026-10-22', 'YYYY-MM-DD')
TO_NUMBER('1234.50')
```

If a conversion is not allowed, the DBMS returns an error. Binary types are not
implicitly converted to numeric types. `BLOB` and `GEOMETRY` do not participate
in implicit conversions to other types. `CLOB` supports operations with
character values, including comparison and concatenation. Comparison with a
character value is supported; comparing two CLOB values returns `ERR-2100C`.

## 12. Example

```sql
CREATE TABLE sample_types (
    id         INTEGER,
    code       CHAR(8),
    name       VARCHAR(100),
    amount     NUMERIC(12, 2),
    created_at DATE,
    document   CLOB
);

INSERT INTO sample_types
VALUES (
    1,
    'A-01',
    'Example',
    1234.50,
    TO_DATE('2026-10-22', 'YYYY-MM-DD'),
    NULL
);

SELECT id, CAST(amount AS VARCHAR(20)) AS amount_text
FROM sample_types
WHERE created_at >= TO_DATE('2026-01-01', 'YYYY-MM-DD');
```

## 13. Open issues

- In the tested build, `SELECT CAST(BYTE'01' AS BYTE(65534)) FROM DUAL`
  terminates iSQL with `SIGSEGV`; the server remains available. The cause has
  not been established. This length exceeds the maximum `BYTE` column length
  (32000) and is not documented as supported.

[Back to section](README.md) · [Home](../../README.md)
