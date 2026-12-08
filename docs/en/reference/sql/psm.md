[Back to section](README.md) · [Home](../../README.md)

# PSM

PSM (Stored Procedures and Functions) comprises procedures, functions,
packages and triggers stored in the database and executed on the server. The
PSM language includes variable and type declarations, control flow, cursors,
exception handling and ordinary SQL statements.

This reference follows the same pattern as [DDL](ddl.md): syntax, parameter
tables, restrictions, privileges, errors, metadata and examples. Queries are
covered in [SELECT](select.md), DDL objects in [DDL](ddl.md) and metadata
tables in the [Data Dictionary](../data-dictionary.md#47-psm-jobs-and-triggers).

## Contents

- [1. Overview](#1-overview)
- [2. The PSM block](#2-the-psm-block)
- [3. Procedures](#3-procedures)
    - [3.1. Creation](#31-creation)
    - [3.2. Parameters](#32-parameters)
    - [3.3. Invocation](#33-invocation)
    - [3.4. Altering and dropping](#34-altering-and-dropping)
- [4. Functions](#4-functions)
- [5. Declarations](#5-declarations)
    - [5.1. Variables and constants](#51-variables-and-constants)
    - [5.2. `%TYPE` and `%ROWTYPE`](#52-type-and-rowtype)
    - [5.3. `RECORD` types](#53-record-types)
    - [5.4. Associative arrays](#54-associative-arrays)
    - [5.5. Cursors](#55-cursors)
    - [5.6. Exceptions](#56-exceptions)
    - [5.7. `PRAGMA`](#57-pragma)
    - [5.8. `TYPESET`](#58-typeset)
    - [5.9. Built-in functions](#59-built-in-functions)
- [6. Language statements](#6-language-statements)
    - [6.1. Assignment](#61-assignment)
    - [6.2. `IF` and `CASE`](#62-if-and-case)
    - [6.3. Loops](#63-loops)
    - [6.4. `EXIT`, `CONTINUE`, `GOTO`, labels](#64-exit-continue-goto-labels)
    - [6.5. `NULL` and `RETURN`](#65-null-and-return)
- [7. SQL in PSM](#7-sql-in-psm)
    - [7.1. `SELECT INTO`](#71-select-into)
    - [7.2. DML](#72-dml)
    - [7.3. Cursors](#73-cursors)
    - [7.4. Dynamic SQL](#74-dynamic-sql)
- [8. Exception handling](#8-exception-handling)
    - [8.1. System exceptions](#81-system-exceptions)
- [9. Packages](#9-packages)
- [10. Triggers](#10-triggers)
- [11. External subprograms](#11-external-subprograms)
- [12. Privileges](#12-privileges)
- [13. Metadata](#13-metadata)
- [14. Errors](#14-errors)
- [15. Examples](#15-examples)
- [16. Limitations and special cases](#16-limitations-and-special-cases)

## 1. Overview

The following program objects are supported:

| Object | Purpose |
|---|---|
| Procedure | Named block invoked with `EXECUTE`/`EXEC` or from another PSM block; returns no value. |
| Function | Subprogram with a `RETURN` clause, callable in SQL and PSM expressions. |
| Package | Group of types, variables, procedures and functions; consists of a specification and a body. |
| Trigger | Block executed automatically on `INSERT`, `UPDATE` or `DELETE` of a table, or on `INSERT` into a view. |
| `TYPESET` | Named set of type declarations (records and associative arrays). |
| External subprogram | C procedure or function invoked through a library. |

Object names are case-insensitive unless enclosed in double quotes. A schema
is specified as `schema.object`; the maximum name length is 128 bytes.

## 2. The PSM block

A block is the basic construct of the body of a procedure, function, package
or trigger.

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

| Element | Description |
|---|---|
| `DECLARE` | Optional declaration section. In a procedure or function body, declarations follow `AS`/`IS` directly, without `DECLARE`. |
| `BEGIN` | Start of the executable section. |
| `EXCEPTION` | Optional exception handler section. |
| `END` | End of block; the block name may be repeated. |

`IS` can be used instead of `AS`. Nested blocks use the same construct inside
`BEGIN … END`.

## 3. Procedures

### 3.1. Creation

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

| Parameter | Description |
|---|---|
| `OR REPLACE` | Recreates an existing procedure while keeping its grants. |
| `schema` | Owner schema; defaults to the current schema. |
| `AUTHID DEFINER` | Default: the procedure runs with the owner's privileges. |
| `AUTHID CURRENT_USER` | The procedure runs with the caller's privileges. |

A procedure cannot have a `RETURN` clause (syntax error) or a
`RETURN value` statement (`ERR-31131`). The maximum number of parameters is
12287; exceeding it raises `ERR-3113D`.

### 3.2. Parameters

```sql
parameter_name [ IN | OUT | IN OUT ] [ NOCOPY ] data_type
    [ { := | DEFAULT } expression ]
```

| Mode | Description |
|---|---|
| `IN` | Default; value is passed into the procedure and cannot be changed. |
| `OUT` | Value is returned to the caller; the initial value is not passed. |
| `IN OUT` | Value is passed in and returned. |

`NOCOPY` hints that an `OUT`/`IN OUT` parameter should be passed by reference.
A default value can be given with `:=` or `DEFAULT` only for `IN` parameters
(`OUT` and `IN OUT` with a default raise `ERR-3113B`). Duplicate parameter
names raise `ERR-3112D`.

Calling with named arguments:

```sql
EXECUTE proc_name(b => 2, a => 1);
```

Positional arguments must precede named ones; otherwise `ERR-3141E` is
raised.

### 3.3. Invocation

```sql
EXECUTE procedure_name [ ( [ argument [, argument … ] ] ) ] ;
EXEC procedure_name [ ( … ) ] ;
```

Inside PSM, a procedure is invoked simply by name (`procedure_name(args);`).
In `isql`, `OUT` values are read using `VAR name type`, `EXECUTE proc(:name)`
and `PRINT name`.

### 3.4. Altering and dropping

```sql
ALTER PROCEDURE [ schema. ]name COMPILE;
DROP PROCEDURE [ schema. ]name;
```

`COMPILE` recompiles the subprogram without changing its text. Dropping a
subprogram used by a constraint or functional index is prohibited
(`ERR-313BB` / `ERR-313BC`).

## 4. Functions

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

| Parameter | Description |
|---|---|
| `RETURN data_type` | Required clause; result type. |
| `DETERMINISTIC` | Hint that equal arguments always produce the same result. |
| `AUTHID` | Same semantics as for procedures. |

A function must contain `RETURN value` (`ERR-31133`); `RETURN` without a value
is allowed only in a procedure. Changing an `IN` parameter inside a function
is prohibited (`ERR-3113F`).

Functions can be called from SQL:

```sql
SELECT schema.func_name(1, 2) FROM DUAL;
```

As with procedures: `ALTER FUNCTION name COMPILE`, `DROP FUNCTION name`.

## 5. Declarations

### 5.1. Variables and constants

```sql
variable_name [ CONSTANT ] [ NOCOPY ] data_type
    [ { := | DEFAULT } expression ] ;
```

`CONSTANT` requires a default value (`ERR-3114A`); non-primitive types cannot
be constants. Valid types are ordinary SQL types, `RECORD`, an associative
array, `table%ROWTYPE` and `variable%TYPE`.

### 5.2. `%TYPE` and `%ROWTYPE`

```sql
v schema.table.column%TYPE;
r schema.table%ROWTYPE;
```

These attributes bind a variable to the type of a column (`%TYPE`) or to all
columns of a table or view (`%ROWTYPE`). Forms `schema.table.column%TYPE`,
`schema.table%ROWTYPE` and references to a package type are supported.
Recursive `%TYPE`/`%ROWTYPE` declarations raise `ERR-31148` or `ERR-31031`;
`ERR-31135` is not raised in the verified build. `%ROWTYPE` is allowed in
`RETURN`; only using the result in a SQL expression is restricted.

### 5.3. `RECORD` types

```sql
TYPE type_name IS RECORD (
    field_name data_type [, field_name data_type … ] );
```

Record fields are declared like variables and accessed as `record.field`.
A structure mismatch on record assignment is detected at runtime: `ERR-2100C`.

### 5.4. Associative arrays

```sql
TYPE type_name IS TABLE OF element_type
    [ INDEX BY index_type ] ;
```

Without `INDEX BY`, the index type is `INTEGER`. Elements are accessed with
square brackets:

```sql
arr[1] := 'x';
v := arr[2];
```

Associative array methods:

| Method | Result |
|---|---|
| `arr.COUNT()` | Number of elements. |
| `arr.FIRST()` | First (lowest) index. |
| `arr.LAST()` | Last (highest) index. |
| `arr.NEXT(n)` | Index following `n`. |
| `arr.PRIOR(n)` | Index preceding `n`. |
| `arr.EXISTS(n)` | `BOOLEAN`: whether index `n` exists. |

An associative array can be declared in a package specification, in its body,
or in a block. `ERR-313C5` forbids only a cursor-type (`REF CURSOR`) variable in
a package specification.

### 5.5. Cursors

```sql
CURSOR cursor_name [ ( parameter [, … ] ) ] IS
    select_statement [ FOR UPDATE ] ;
```

A cursor declaration may have parameters and `FOR UPDATE`. The name `SQL`
is prohibited (`ERR-31143`).

### 5.6. Exceptions

```sql
exception_name EXCEPTION;
PRAGMA EXCEPTION_INIT(exception_name, error_number);
```

`error_number` is a positive integer; a negative value is a syntax error, and
the range is not checked. `PRAGMA EXCEPTION_INIT` must immediately follow the
exception declaration in the same section: wrong order raises `ERR-31422`.
Duplicate numbers within one handler (`WHEN e1 OR e2`) raise `ERR-31423`;
separate handlers are allowed. `ERR-31424` is not raised in the verified build.

### 5.7. `PRAGMA`

| `PRAGMA` | Purpose |
|---|---|
| `PRAGMA AUTONOMOUS_TRANSACTION;` | Run the block in a separate transaction. In a sharded build, creating a subprogram with this pragma is rejected with `ERR-E1065`. |
| `PRAGMA EXCEPTION_INIT(name, n);` | Bind a user-defined exception to an error number. |
| `PRAGMA RESTRICT_REFERENCES(func, WNDS [, RNDS ]);` | Declare function side effects; allowed only in a package specification. `WNDS` and `RNDS` are supported; `WNPS`/`RNPS` are syntax errors. |

### 5.8. `TYPESET`

```sql
CREATE [ OR REPLACE ] TYPESET [ schema. ]name AS
    TYPE type_name IS RECORD ( … );
    TYPE type_name IS TABLE OF … [ INDEX BY … ];
END [ name ] ;
```

A `TYPESET` groups type declarations that can be used in PSM. It is removed
with `DROP TYPESET name`.

### 5.9. Built-in functions

`PRINT_OUT`, `RAISE_APP_ERR` and `SP_SLEEP` are system SQL functions. Calling
them directly as a PSM statement fails with `ERR-31129`; use them through SQL,
for example `SELECT PRINT_OUT('...') INTO v FROM DUAL`.

| Function | Arguments | Result | Description |
|---|---|---|---|
| `SQLCODE` | — | `INTEGER` | Code of the current exception; `0` outside a handler. |
| `SQLERRM` | — | `VARCHAR` | Text of the current exception. |
| `RAISE_APP_ERR` | `code INTEGER, message VARCHAR(2047)` | `BOOLEAN` | Raises a user-defined exception with the given code and message. |
| `PRINT_OUT` | `VARCHAR` | `VARCHAR` | Writes a message to the client session. |
| `SP_SLEEP` | `seconds INTEGER` | `INTEGER` | Suspends execution. |
| `USER_ID`, `USER_NAME` | — | `INTEGER`, `VARCHAR` | Current user. |
| `SESSION_ID` | — | `INTEGER` | Session identifier. |
| `ROW_COUNT()` | — | `BIGINT` | Number of rows affected by the last statement. |

## 6. Language statements

### 6.1. Assignment

```sql
variable := expression ;
SET variable = expression ;
```

The left-hand side cannot be a `CONSTANT` or an `IN` parameter (`ERR-3113F`).

### 6.2. `IF` and `CASE`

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

Both `ELSIF` and `ELSEIF` are accepted. A condition may be an expression,
`EXISTS`/`NOT EXISTS` or a regular comparison.

### 6.3. Loops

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

`STEP` sets the counter increment; `REVERSE` makes the counter decrease.
Spaces around `..` are allowed, e.g. `1 .. 3`. The counter variable is
implicit and cannot be used outside the loop (`ERR-311B9`). A cursor `FOR`
opens and closes the cursor automatically; the record variable is implicit
too.

### 6.4. `EXIT`, `CONTINUE`, `GOTO`, labels

```sql
EXIT [ label ] [ WHEN condition ] ;
CONTINUE ;
GOTO label ;
<< label >> statement
```

`EXIT` and `CONTINUE` are valid only inside a loop (`ERR-31138`). An `EXIT`
label must reference a loop (`ERR-3113C`). A `GOTO` to a missing label raises
`ERR-3120F`; a label cannot be the last statement of a block (`ERR-31136`).

### 6.5. `NULL` and `RETURN`

```sql
NULL;
RETURN [ expression ];
```

`NULL` is a no-op. `RETURN expression` is required in a function; `RETURN`
without an expression is valid in a procedure.

## 7. SQL in PSM

### 7.1. `SELECT INTO`

```sql
SELECT select_list INTO variable [, variable … ] FROM … ;
SELECT select_list BULK COLLECT INTO array_variable [, array_variable … ] FROM … ;
```

A `SELECT` in PSM must have `INTO` (`ERR-3114D`). The number of select-list
items must match the number of variables (`ERR-3114F`). `INTO` must appear
immediately after the first target list (`ERR-3114C`). `BULK COLLECT INTO`
fills associative arrays with all rows of the query; with no rows, no error is
raised and the array remains empty (`COUNT() = 0`). `ERR-3116A` (`NO_DATA_FOUND`)
applies to ordinary `SELECT INTO`.

### 7.2. DML

PSM bodies may contain `INSERT`, `UPDATE`, `DELETE`, `MERGE` and
`SELECT … FOR UPDATE`, including `RETURNING INTO`. Changes made in a
procedure become visible when it finishes and follow the calling
transaction.

### 7.3. Cursors

```sql
OPEN cursor_name [ ( argument [, … ] ) ] ;
FETCH cursor_name INTO variable [, variable … ] ;
FETCH cursor_name BULK COLLECT INTO array_variable [, … ] [ LIMIT n ] ;
CLOSE cursor_name ;
```

Cursor attributes:

| Attribute | Value |
|---|---|
| `cursor%ROWCOUNT` | Number of rows fetched so far. |
| `cursor%FOUND` | `BOOLEAN`: last fetch returned a row. |
| `cursor%NOTFOUND` | `BOOLEAN`: last fetch returned no row. |
| `cursor%ISOPEN` | `BOOLEAN`: cursor is open. |

After `CLOSE`, `%FOUND` is `false`, `%NOTFOUND` is `true` and `%ISOPEN` is
`false`; the last fetch result is not retained.
`cursor%ROWTYPE` declares a variable with the cursor's row type.
`FETCH … BULK COLLECT INTO` retrieves several rows at once; `LIMIT n` caps
the number of rows.

### 7.4. Dynamic SQL

```sql
EXECUTE IMMEDIATE sql_string
    [ INTO variable [, variable … ] ]
    [ USING [ IN | OUT | IN OUT ] expression [, … ] ] ;

OPEN ref_cursor_var FOR sql_string [ USING expression [, … ] ] ;
```

Placeholders in the SQL string are `?` and are bound to `USING` arguments in
order. A cursor variable uses a declared type: `TYPE ref_type IS REF CURSOR;`;
`SYS_REFCURSOR` does not exist in DBVM. `OPEN FOR` passes the
result set back to the calling block.

## 8. Exception handling

```sql
BEGIN
    …
EXCEPTION
    WHEN exception_1 [ OR exception_2 ] THEN statements
    WHEN OTHERS THEN statements
END ;
```

| Construct | Description |
|---|---|
| `RAISE exception_name;` | Raises a user-defined exception explicitly. |
| `RAISE;` | Re-raises the current exception; allowed only inside a handler (`ERR-31212`). |
| `SQLCODE` | Numeric code of the current exception. |
| `SQLERRM` | Text of the current exception message. |
| `WHEN OTHERS` | Handles any exception. |

Duplicating an exception in several handlers raises `ERR-31139`; using an
undeclared name raises `ERR-3113A`. For an exception created with
`PRAGMA EXCEPTION_INIT(name, 20001)`, `SQLCODE` in the verified build is
`201232` and `SQLERRM` is `User-Defined Exception.`.

### 8.1. System exceptions

```sql
RAISE_APPLICATION_ERROR ( code INTEGER, message VARCHAR(2047) ) ;
```

The system procedure `RAISE_APPLICATION_ERROR` raises an exception with the
given code and message; the valid code range is `990000…991000`. Internally
it calls the built-in function `RAISE_APP_ERR`. `SQLCODE` returns the supplied
code and `SQLERRM` contains the message and call site. An out-of-range code
raises `ERR-31211`.

Predefined exception names can be used in `RAISE` and `WHEN`:

| Exception | `SQLCODE` | Description |
|---|---|---|
| `CURSOR_ALREADY_OPEN` | 201062 | Cursor is already open. |
| `DUP_VAL_ON_INDEX` | 201063 | Duplicate value in a unique index. |
| `INVALID_CURSOR` | 201064 | Invalid cursor. |
| `NO_DATA_FOUND` | 201066 | No rows found. |
| `TOO_MANY_ROWS` | 201070 | `SELECT INTO` returned more than one row. |
| `VALUE_ERROR` | 201071 | Value conversion error. |

An unhandled user-defined exception raises `ERR-31157`.

## 9. Packages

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

The specification (`PACKAGE`) declares publicly visible variables, types and
subprograms; the body (`PACKAGE BODY`) implements them and may contain an
initialization section. Every subprogram in the specification must be
implemented in the body (`ERR-313C1`), and vice versa (`ERR-313CD`).

Calling package elements:

```sql
EXECUTE schema.pkg_name.proc_name(args);
SELECT schema.pkg_name.func_name(args) FROM DUAL;
```

`PRAGMA RESTRICT_REFERENCES` is declared in the package specification. Cursor
variables and associative arrays cannot be declared there.

## 10. Triggers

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

| Parameter | Description |
|---|---|
| `BEFORE` / `AFTER` | For tables and views (`BEFORE`/`AFTER` on views are prohibited — `ERR-3134A`). |
| `INSTEAD OF` | Only for views and only with `FOR EACH ROW`. |
| `INSERT`/`UPDATE`/`DELETE` | Events; may be combined with `OR`. |
| `UPDATE OF` | Fires only when listed columns change; unavailable for `INSTEAD OF` (`ERR-31348`). |
| `REFERENCING` | Old and new row names; only with `FOR EACH ROW` (`ERR-311EE`). |
| `WHEN` | Additional condition; without `REFERENCING` — `ERR-311FB`, a subquery — `ERR-311F5`. |
| `FOR EACH STATEMENT` | Default; prohibited for `INSTEAD OF` (`ERR-31346`). |
| `ENABLE`/`DISABLE` | State at creation; `ENABLE` by default. |

In the trigger body, row values are referenced as `:NEW.column` and
`:OLD.column`; in the `WHEN` condition the colon is omitted. A trigger cannot
call a stored procedure or function (`ERR-311F6`), cannot contain restricted
statements (`ERR-311F7`) and cannot perform cyclic modifications (`ERR-311F8`).

```sql
ALTER TRIGGER name { ENABLE | DISABLE | COMPILE };
DROP TRIGGER name;
```

## 11. External subprograms

A procedure or function can be implemented in C inside a library:

```sql
CREATE [ OR REPLACE ] FUNCTION name ( params ) RETURN type
    [ DETERMINISTIC ] [ AUTHID … ]
    { AS | IS }
    LANGUAGE { C | EXTERNAL C | INTERNAL C }
    LIBRARY [ schema. ]library_name
    NAME function_name
    [ PARAMETERS ( param [ INDICATOR | LENGTH | MAXLEN ] [, … ] [, RETURN ] ) ] ;
```

For a procedure there is no `RETURN type`; `RETURN` in `PARAMETERS` is valid
only for a function and must be last.

The library is created separately (`CREATE LIBRARY`); see
[DDL, section 10.5](ddl.md#105-libraries). External parameters are validated
against the formal parameter list (`ERR-313A8`); `RETURN` must be last in the
parameter list (`ERR-313AC`).

## 12. Privileges

| Operation | Requirement |
|---|---|
| `CREATE PROCEDURE/FUNCTION/TYPESET/PACKAGE` in own schema | System privilege `CREATE PROCEDURE`. |
| Same in another schema | System privilege `CREATE ANY PROCEDURE`. |
| `ALTER` / `COMPILE` | Object owner or `ALTER ANY PROCEDURE`. |
| `DROP` | Object owner or `DROP ANY PROCEDURE`. |
| `EXECUTE` of another user's subprogram | Object privilege `EXECUTE` or system privilege `EXECUTE ANY PROCEDURE`. |
| Creating/dropping a trigger | Table owner or `CREATE ANY TRIGGER` / `DROP ANY TRIGGER`. |

Insufficient privileges for creation in another schema raise `ERR-311B1`.
`SYS` and `SYSTEM_` have all privileges.

## 13. Metadata

| Metadata object | Information |
|---|---|
| `SYS_PROCEDURES_` | Procedures and functions: owner, name, type, parameter count, validity. |
| `SYS_PROC_PARAS_` | Parameters: name, order, `IN`/`OUT` mode, type. |
| `SYS_PROC_PARSE_` / `SYS_PROC_RELATED_` | Source text and dependencies. |
| `SYS_PACKAGES_` | Specification (`PACKAGE_TYPE = 6`) and body (`PACKAGE_TYPE = 7`). |
| `SYS_PACKAGE_PARAS_`, `SYS_PACKAGE_PARSE_`, `SYS_PACKAGE_RELATED_` | Package parameters, text and dependencies. |
| `SYS_TRIGGERS_`, `SYS_TRIGGER_DML_TABLES_`, `SYS_TRIGGER_STRINGS_`, `SYS_TRIGGER_UPDATE_COLUMNS_` | Triggers, tables, text and `UPDATE OF` columns. |

Column details are in the
[Data Dictionary](../data-dictionary.md#47-psm-jobs-and-triggers).

## 14. Errors

| Code | Situation |
|---|---|
| `ERR-31129` | Procedure or function not found. |
| `ERR-3112A` | Duplicate procedure/function name. |
| `ERR-3112D` | Duplicate parameter name. |
| `ERR-3112F` | Unsupported parameter, return or variable type. |
| `ERR-31131` | `RETURN value` in a procedure. |
| `ERR-31132` | Function without a return value. |
| `ERR-31133` | Function without a `RETURN` statement. |
| `ERR-31138` | `EXIT`/`CONTINUE` outside a loop. |
| `ERR-31139` | Duplicate exception handlers. |
| `ERR-3113A` | Undeclared exception. |
| `ERR-3113B` | Default value on `OUT`/`IN OUT` parameter. |
| `ERR-3113C` | `EXIT` label does not reference a loop. |
| `ERR-3113D` | Too many parameters. |
| `ERR-3113F` | Assignment to a `CONSTANT` or `IN` parameter. |
| `ERR-311B1` | Insufficient privileges. |
| `ERR-311F2` | Trigger not found. |
| `ERR-31211` | `RAISE_APPLICATION_ERROR` code out of range. |
| `ERR-31346` | `FOR EACH STATEMENT` in an `INSTEAD OF` trigger. |
| `ERR-E1065` | Unsupported sharding construct (`PRAGMA AUTONOMOUS_TRANSACTION`). |

The full list of messages is in [Error Codes](../error-codes.md).

## 15. Examples

### 15.1. Procedure with parameters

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

### 15.2. Function and SQL call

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

### 15.3. Cursor, exceptions and SQLCODE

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

### 15.4. Package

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

### 15.5. Associative array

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

### 15.6. Trigger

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

## 16. Limitations and special cases

1. The PSM language works with SQL subprograms; `BOOLEAN` is available only
   in PSM and cannot be a table column type.
2. `AUTHID DEFINER` is the default; `AUTHID CURRENT_USER` changes privilege
   checking to the caller.
3. A procedure cannot have a `RETURN` type or `RETURN value`; a function must
   contain `RETURN value`.
4. `NOCOPY` is a hint, not a guarantee: the server may still copy the
   parameter.
5. `OUT` values reach the client only through host variables (`VAR`/`PRINT`
   in `isql`) or a calling PSM block.
6. `PRAGMA AUTONOMOUS_TRANSACTION` is rejected at subprogram creation with
   `ERR-E1065` in a sharded build; the object is not created.
7. `PRAGMA RESTRICT_REFERENCES` supports only `WNDS` and `RNDS`.
8. Cursor-type (`REF CURSOR`) variables cannot be declared in a package
   specification; associative arrays are allowed.
9. A trigger cannot call stored procedures or functions; `INSTEAD OF`
   requires `FOR EACH ROW`; `BEFORE`/`AFTER` on views are prohibited.
10. The maximum number of subprogram parameters is 12287.
11. Dropping a subprogram used by a constraint or functional index is
    prohibited.
12. Labels and `GOTO` are parsed by the PSM grammar, but `<<label>>` may not
    pass the `isql` client parser; use block names and `EXIT label` where
    possible.
13. Messages are written with the `PRINT_OUT` function; `PRINT` and `PRINTLN`
    statements are not supported in DBVM.

[Back to section](README.md) · [Home](../../README.md)
