[Back to section](README.md) · [Home](../../README.md)

# DCL

Data Control Language statements manage users, roles, privileges,
transactions, sessions, server operations, and auditing. Required rights depend
on the statement: some commands are available to the object owner, some require
the `ALTER SYSTEM` system privilege, and some administrative forms require a
`SYSDBA` session.

## Contents

- [1. Privilege model](#1-privilege-model)
    - [1.1. Users and default privileges](#11-users-and-default-privileges)
    - [1.2. System and object privileges](#12-system-and-object-privileges)
    - [1.3. PUBLIC and roles](#13-public-and-roles)
- [2. Users and roles](#2-users-and-roles)
    - [2.1. CREATE USER](#21-create-user)
    - [2.2. ALTER USER](#22-alter-user)
    - [2.3. DROP USER](#23-drop-user)
    - [2.4. CREATE ROLE and DROP ROLE](#24-create-role-and-drop-role)
    - [2.5. Granting and revoking roles](#25-granting-and-revoking-roles)
- [3. GRANT and REVOKE](#3-grant-and-revoke)
    - [3.1. Common rules](#31-common-rules)
    - [3.2. System privileges and roles: syntax](#32-system-privileges-and-roles-syntax)
    - [3.3. System privilege catalog](#33-system-privilege-catalog)
    - [3.4. Object privileges: syntax](#34-object-privileges-syntax)
    - [3.5. Object privilege catalog](#35-object-privilege-catalog)
    - [3.6. WITH GRANT OPTION, CASCADE CONSTRAINTS, and FORCE](#36-with-grant-option-cascade-constraints-and-force)
- [4. Transactions and locks](#4-transactions-and-locks)
    - [4.1. Transaction mode](#41-transaction-mode)
    - [4.2. COMMIT and ROLLBACK](#42-commit-and-rollback)
    - [4.3. Savepoints](#43-savepoints)
    - [4.4. Distributed transactions](#44-distributed-transactions)
    - [4.5. LOCK TABLE](#45-lock-table)
    - [4.6. LOCK PROCEDURE](#46-lock-procedure)
- [5. Sessions](#5-sessions)
    - [5.1. CONNECT and DISCONNECT](#51-connect-and-disconnect)
    - [5.2. ALTER SESSION SET](#52-alter-session-set)
    - [5.3. Special session settings](#53-special-session-settings)
    - [5.4. Closing a database link](#54-closing-a-database-link)
    - [5.5. SET AGER](#55-set-ager)
- [6. Replication control](#6-replication-control)
- [7. ALTER SYSTEM](#7-alter-system)
    - [7.1. Changing properties](#71-changing-properties)
    - [7.2. Administrative operations](#72-administrative-operations)
    - [7.3. Required rights](#73-required-rights)
    - [7.4. Unsupported forms and no-op operations](#74-unsupported-forms-and-no-op-operations)
- [8. Auditing](#8-auditing)
    - [8.1. AUDIT](#81-audit)
    - [8.2. NOAUDIT and DELAUDIT](#82-noaudit-and-delaudit)
    - [8.3. Starting, stopping, and reloading](#83-starting-stopping-and-reloading)
    - [8.4. Operations and logging modes](#84-operations-and-logging-modes)
- [9. Metadata](#9-metadata)
- [10. Errors and implementation details](#10-errors-and-implementation-details)
- [11. Examples](#11-examples)
- [12. Open issues](#12-open-issues)

## 1. Privilege model

DBVM divides privileges into system and object privileges. A system privilege
allows an action in the database or schema; an object privilege allows an action
on a specific object. A role combines privileges and is granted to a user
separately. Privileges are stored in the `SYS_PRIVILEGES_`, `SYS_GRANT_SYSTEM_`,
`SYS_GRANT_OBJECT_`, and `SYS_USER_ROLES_` meta tables.

### 1.1. Users and default privileges

`CREATE USER` automatically grants the new user:

- `CREATE SESSION`;
- `CREATE TABLE`;
- `CREATE SEQUENCE`;
- `CREATE PROCEDURE`;
- `CREATE VIEW`;
- `CREATE TRIGGER`;
- `CREATE SYNONYM`;
- `CREATE MATERIALIZED VIEW`;
- `CREATE LIBRARY`;
- `CREATE DATABASE LINK`.

The user also receives the built-in `PUBLIC` role. The grantor of both the
privileges and the `PUBLIC` role is the user who executed `CREATE USER`
(usually `SYS`). Only that grantor can revoke these grants.

`CREATE SESSION` can be granted directly, through a role, or through `PUBLIC`.
`ALL PRIVILEGES` alone does not replace `CREATE SESSION` during login: if the
direct `CREATE SESSION` grant is revoked, login fails even when the user has
`ALL PRIVILEGES`.

### 1.2. System and object privileges

| Kind | What it allows | Example |
|---|---|---|
| System | An action on objects in any schema or an administrative action | `CREATE ANY TABLE`, `ALTER SYSTEM` |
| Object | An action on one object | `SELECT ON app.orders`, `EXECUTE ON app.process_order` |
| Role | Use of a privilege set granted to the role | `GRANT app_read TO user1` |

System privileges are granted by `SYS`, `SYSTEM_`, or a user with the
`GRANT ANY PRIVILEGES` privilege. Object privileges are granted by the object
owner or a user who received `WITH GRANT OPTION`. The authority of `SYS` does
not override this rule: granting a privilege on another user's object requires
the owner's grant rights.

When checking most system privileges, DBVM considers a direct grant to the
user, grants to the user's roles, grants to `PUBLIC`, and an `ALL PRIVILEGES`
row. `CREATE SESSION` is an exception: an `ALL PRIVILEGES` row does not replace
it.

The `ALTER SESSION` privilege exists in the catalog and can be granted, but the
current `ALTER SESSION` handlers do not check it.

### 1.3. PUBLIC and roles

`PUBLIC` is a built-in role with ID `0` that includes all users. System and
object privileges can be granted to `PUBLIC`, but another role cannot be
granted to `PUBLIC`.

A role is a named privilege set without a password. It cannot be used to log in.
The role list is loaded at login, so after a role is granted or revoked the user
must reconnect.

A role can receive system and object privileges, but it cannot receive other
roles. An object privilege can be granted to a role without `WITH GRANT OPTION`;
attempting to grant it with that option returns `ERR-31403`.

## 2. Users and roles

### 2.1. CREATE USER

```sql
CREATE USER user_name IDENTIFIED BY password
    [DEFAULT TABLESPACE tablespace_name]
    [TEMPORARY TABLESPACE tablespace_name]
    [ACCESS tablespace_name { ON | OFF }
        [ACCESS tablespace_name { ON | OFF } ...]]
    [LIMIT (limit_option [, ...])
        [LIMIT (limit_option [, ...]) ...]]
    [{ ENABLE | DISABLE } TCP];
```

Options can appear in any order. `DEFAULT TABLESPACE` and `TEMPORARY TABLESPACE`
can each be specified only once. `ACCESS` and `LIMIT` can be repeated. The user
name is at most 128 bytes, and the password is at most 40 bytes. With
`CASE_SENSITIVE_PASSWORD = 0` (the default), passwords are converted to
uppercase; with `CASE_SENSITIVE_PASSWORD = 1`, case is preserved. Creating a
user requires `CREATE USER`; `SYS` and `SYSTEM_` can execute the statement
without it.

| Parameter | Default | Description |
|---|---|---|
| `IDENTIFIED BY password` | Required | Sets the password. |
| `DEFAULT TABLESPACE` | Data tablespace selected by the server; usually `SYS_TBS_MEM_DATA` | Tablespace for the user's objects. |
| `TEMPORARY TABLESPACE` | `SYS_TBS_DISK_TEMP` | Tablespace for intermediate results. |
| `ACCESS tbs ON/OFF` | No separate entry | Allows or denies access to the specified tablespace. |
| `LIMIT (...)` | Password policy disabled | Sets the password policy. |
| `ENABLE TCP` / `DISABLE TCP` | TCP enabled | Allows or denies TCP connections; available only to `SYS`. |

`DEFAULT TABLESPACE` must be a data tablespace. The build configuration or
`FORCE_TABLESPACE_DEFAULT = 2` can change the default to
`SYS_TBS_DISK_DATA`. `TEMPORARY TABLESPACE` must be a system or user temporary
tablespace.

`ACCESS` for tablespaces already used as `DEFAULT TABLESPACE` and
`TEMPORARY TABLESPACE` does not create a separate access entry: those
tablespaces are available to the user automatically. An entry in
`SYS_TBS_USERS_` is created for other tablespaces.

`LIMIT` parameters:

| Parameter | Value | Maximum | Description |
|---|---|---:|---|
| `FAILED_LOGIN_ATTEMPTS` | Positive integer or `UNLIMITED` | 1000 | Failed logins allowed before lockout. |
| `PASSWORD_LOCK_TIME` | Positive integer or `UNLIMITED` | 36500 | Lockout duration in days. |
| `PASSWORD_LIFE_TIME` | Positive integer or `UNLIMITED` | 36500 | Password lifetime in days. |
| `PASSWORD_GRACE_TIME` | Positive integer or `UNLIMITED` | 36500 | Grace period in days. |
| `PASSWORD_REUSE_MAX` | Positive integer or `UNLIMITED` | 1000 | Password changes before reuse is allowed. |
| `PASSWORD_REUSE_TIME` | Positive integer or `UNLIMITED` | 36500 | Days before a password can be reused. |
| `PASSWORD_VERIFY_FUNCTION` | Function name or `NULL` | 40 bytes | Password verification function. |

Zero is not allowed for numeric `LIMIT` parameters. `UNLIMITED` is parsed as
`0`, but when filling zero values the server uses the system password-policy
properties. With the standard settings they are `0`; with nonzero system
settings, `UNLIMITED` can be replaced by the default value. Parameters omitted
from `LIMIT` also receive the system password-policy values.

`PASSWORD_VERIFY_FUNCTION NULL` clears the user-specific value. If the
`PASSWORD_VERIFY_FUNCTION` system property is set, the server can use it as the
default.

The verification function must be in the `SYS` schema, accept two `VARCHAR`
arguments (user name and password), and return a `VARCHAR` containing `TRUE`.
The server calls it as `sys.function(username, password)`; any other result is
treated as a password verification error.

Password reuse rules apply when both `PASSWORD_REUSE_MAX` and
`PASSWORD_REUSE_TIME` are set. If only one is set, a previously used password
cannot be reused.

### 2.2. ALTER USER

```sql
ALTER USER user_name
    { IDENTIFIED BY password
    | DEFAULT TABLESPACE tablespace_name
    | TEMPORARY TABLESPACE tablespace_name
    | ACCESS tablespace_name { ON | OFF }
        [ACCESS tablespace_name { ON | OFF } ...]
    | LIMIT (limit_option [, ...])
    | ACCOUNT { LOCK | UNLOCK }
    | { ENABLE | DISABLE } TCP };
```

One `ALTER USER` statement changes one parameter; the exception is `ACCESS`,
which can be repeated in the same statement. Parameter values and limits are
the same as those described for `CREATE USER`.

A user can change their own account without the `ALTER USER` privilege.
Changing another user's account requires `ALTER USER`. When changing
`DEFAULT TABLESPACE`, `TEMPORARY TABLESPACE`, or `ACCESS`, the user executing
the statement must have access to the corresponding tablespace.

`ALTER USER ... LIMIT` sets the entire policy parameter set again: parameters
omitted from the statement receive the system defaults rather than their
previous user-specific values. The statement resets the failed-login counter
and password reuse date, and recalculates the password expiry date from
`PASSWORD_LIFE_TIME` (or clears it when no lifetime is set).

`IDENTIFIED BY` applies password verification and reuse restrictions. If
`PASSWORD_LIFE_TIME` is set, the password expiry date is recalculated.

`ACCOUNT LOCK` locks the account and resets the failed-login counter.
`ACCOUNT UNLOCK` unlocks it. `ENABLE TCP` and `DISABLE TCP` are available only
to `SYS`.

### 2.3. DROP USER

```sql
DROP USER user_name [CASCADE];
```

Without `CASCADE`, the user can be dropped only if their schema contains no
objects. `CASCADE` drops the schema objects together with the user, along with
related grants, roles, password history, tablespace access entries, and foreign
keys in other tables that reference the dropped tables. If the user has a
session temporary table, `DROP USER CASCADE` fails with `ERR-31366`.

A user other than `SYS` or `SYSTEM_` needs the `DROP USER` privilege. The
`SYS` and `SYSTEM_` users cannot be dropped.

### 2.4. CREATE ROLE and DROP ROLE

```sql
CREATE ROLE role_name;
DROP ROLE role_name;
```

| Statement | Required privilege | Description |
|---|---|---|
| `CREATE ROLE` | `CREATE ROLE` or `SYS` / `SYSTEM_` | Creates an empty role. |
| `DROP ROLE` | `DROP ANY ROLE` or `SYS` / `SYSTEM_` | Drops a role. |

A role name is at most 128 bytes. It must be unique among user and role names.
`DROP ROLE` removes the role, all user assignments of that role, and the
privileges granted to the role.

`PUBLIC` is a built-in role with identifier `0`. `DROP ROLE PUBLIC` succeeds in
the current implementation and removes the role with its assignments and
granted privileges; there is no protection against removal (see section 12).

### 2.5. Granting and revoking roles

```sql
GRANT role_name [, ...] TO user_name [, ...];
REVOKE role_name [, ...] FROM user_name [, ...];
```

Restrictions:

- a role can be granted only to a user, not to another role;
- a role cannot be granted to `PUBLIC`;
- a user other than `SYS` or `SYSTEM_` needs `GRANT ANY ROLE` to grant roles;
- the same role can be granted to a user only once by the same grantor; another
  grantor can create a separate grant row;
- a role can be revoked only by its grantor;
- changes become available to a new session after the user reconnects;
- `WITH GRANT OPTION` is not part of the role-grant syntax.

The internal role list has 128 elements: the user itself, the `PUBLIC` role,
and additional roles. With the standard `PUBLIC` membership, a user can receive
at most 126 additional roles; exceeding the limit returns `ERR-31405`.

## 3. GRANT and REVOKE

### 3.1. Common rules

The following rules apply to both system and object privileges:

- a grantee can be a user, a role, or `PUBLIC`; a role grant requires an
  ordinary user as its grantee;
- a user cannot grant or revoke a privilege to or from themselves
  (`ERR-311B0`);
- grantee names must not repeat in one statement (`ERR-311B3`);
- privileges must not repeat in one statement (`ERR-311B4`);
- `ALL` or `ALL PRIVILEGES` cannot be combined with other privileges in the
  same list;
- a privilege can be revoked only by the user who granted it: `ERR-311B2` is
  returned for a privilege and `ERR-31406` for a role;
- granting a system privilege or role again by the same grantor returns
  `ERR-31206` or `ERR-31407`; an object privilege granted again returns
  `ERR-31206` when the object, grantee, privilege, and `WITH GRANT OPTION` value
  match;

An object grant additionally requires being the object owner or holding the
corresponding privilege `WITH GRANT OPTION`. `GRANT ANY PRIVILEGES` does not
allow object privileges to be granted.

### 3.2. System privileges and roles: syntax

```sql
GRANT { system_privilege | role_name } [, ...]
    TO grantee [, ...];

REVOKE { system_privilege | role_name } [, ...]
    FROM grantee [, ...];
```

A `grantee` is a user, a role, or `PUBLIC`. This form does not use
`WITH GRANT OPTION`, `CASCADE CONSTRAINTS`, or `FORCE`.

System privileges use `ALL PRIVILEGES`. A single `ALL` is an object privilege
and is not allowed in a system grant.

`ALL PRIVILEGES` details:

- granting it creates one row with the `ALL` privilege ID rather than separate
  rows for every privilege;
- when a user has only an `ALL PRIVILEGES` row, revoking one privilege first
  expands `ALL` into individual rows and then deletes the selected privilege;
- `REVOKE ALL PRIVILEGES FROM ...`, executed by `SYS`, preserves the ten
  privileges granted automatically to a new user;
- another grantor deletes all of their grant rows for the specified grantee;
- the `ALL PRIVILEGES` row alone does not allow login without `CREATE SESSION`.

### 3.3. System privilege catalog

In SQL syntax, spaces replace underscores in metadata names: for example,
`CREATE_ANY_TABLE` is written as `CREATE ANY TABLE`. The
`GRANT_ANY_PRIVILEGES` privilege is written as `GRANT ANY PRIVILEGES`, so the
statement starts with `GRANT GRANT ANY PRIVILEGES`. All 64 privileges accepted
by `GRANT` are listed below.

#### General and administrative

| Privilege | Purpose |
|---|---|
| `ALL PRIVILEGES` | All system privileges available for granting; stored as a separate row. |
| `ALTER SYSTEM` | Executes administrative `ALTER SYSTEM` operations that include this check. |
| `CREATE SESSION` | Connects to the database. |
| `ALTER SESSION` | System privilege for changing a session; not checked by the current handlers. |
| `GRANT ANY PRIVILEGES` | Grants system privileges. |

#### Tables

| Privilege | Purpose |
|---|---|
| `CREATE TABLE` | Creates tables in the user's schema. |
| `CREATE ANY TABLE` | Creates tables in any schema. |
| `ALTER ANY TABLE` | Alters tables in any schema. |
| `DELETE ANY TABLE` | Deletes rows from tables in any schema. |
| `DROP ANY TABLE` | Drops tables in any schema. |
| `INSERT ANY TABLE` | Inserts rows into tables in any schema. |
| `LOCK ANY TABLE` | Locks tables, views, and queues in any schema. |
| `SELECT ANY TABLE` | Reads tables, views, and queues in any schema. |
| `UPDATE ANY TABLE` | Updates rows in tables, views, and queues in any schema. |

#### Indexes

| Privilege | Purpose |
|---|---|
| `CREATE ANY INDEX` | Creates indexes in any schema. |
| `ALTER ANY INDEX` | Alters indexes in any schema. |
| `DROP ANY INDEX` | Drops indexes in any schema. |

#### Procedures

| Privilege | Purpose |
|---|---|
| `CREATE PROCEDURE` | Creates procedures in the user's schema. |
| `CREATE ANY PROCEDURE` | Creates procedures in any schema. |
| `ALTER ANY PROCEDURE` | Alters procedures in any schema. |
| `DROP ANY PROCEDURE` | Drops procedures in any schema. |
| `EXECUTE ANY PROCEDURE` | Executes procedures, functions, and packages in any schema. |

#### Sequences

| Privilege | Purpose |
|---|---|
| `CREATE SEQUENCE` | Creates sequences in the user's schema. |
| `CREATE ANY SEQUENCE` | Creates sequences in any schema. |
| `ALTER ANY SEQUENCE` | Alters sequences in any schema. |
| `DROP ANY SEQUENCE` | Drops sequences in any schema. |
| `SELECT ANY SEQUENCE` | Uses sequences in any schema. |

#### Users

| Privilege | Purpose |
|---|---|
| `CREATE USER` | Creates users. |
| `ALTER USER` | Alters users. |
| `DROP USER` | Drops users. |

#### Views

| Privilege | Purpose |
|---|---|
| `CREATE VIEW` | Creates views in the user's schema. |
| `CREATE ANY VIEW` | Creates views in any schema. |
| `DROP ANY VIEW` | Drops views in any schema. |

#### Tablespaces

| Privilege | Purpose |
|---|---|
| `CREATE TABLESPACE` | Creates tablespaces. |
| `ALTER TABLESPACE` | Alters tablespaces. |
| `DROP TABLESPACE` | Drops tablespaces. |

#### Triggers

| Privilege | Purpose |
|---|---|
| `CREATE TRIGGER` | Creates triggers in the user's schema. |
| `CREATE ANY TRIGGER` | Creates triggers in any schema. |
| `ALTER ANY TRIGGER` | Alters triggers in any schema. |
| `DROP ANY TRIGGER` | Drops triggers in any schema. |

#### Synonyms

| Privilege | Purpose |
|---|---|
| `CREATE SYNONYM` | Creates private synonyms. |
| `CREATE PUBLIC SYNONYM` | Creates public synonyms. |
| `CREATE ANY SYNONYM` | Creates synonyms in any schema. |
| `DROP ANY SYNONYM` | Drops synonyms in any schema. |
| `DROP PUBLIC SYNONYM` | Drops public synonyms. |

#### Directories

| Privilege | Purpose |
|---|---|
| `CREATE ANY DIRECTORY` | Creates directory objects. |
| `DROP ANY DIRECTORY` | Drops directory objects. |

#### Materialized views

| Privilege | Purpose |
|---|---|
| `CREATE MATERIALIZED VIEW` | Creates materialized views in the user's schema. |
| `CREATE ANY MATERIALIZED VIEW` | Creates materialized views in any schema. |
| `ALTER ANY MATERIALIZED VIEW` | Alters materialized views in any schema. |
| `DROP ANY MATERIALIZED VIEW` | Drops materialized views in any schema. |

#### Libraries

| Privilege | Purpose |
|---|---|
| `CREATE LIBRARY` | Creates libraries in the user's schema. |
| `CREATE ANY LIBRARY` | Creates libraries in any schema. |
| `DROP ANY LIBRARY` | Drops libraries in any schema. |
| `ALTER ANY LIBRARY` | Alters libraries in any schema. |

#### Database links

| Privilege | Purpose |
|---|---|
| `CREATE DATABASE LINK` | Creates private database links. |
| `CREATE PUBLIC DATABASE LINK` | Creates public database links. |
| `DROP PUBLIC DATABASE LINK` | Drops public database links. |

#### Roles and jobs

| Privilege | Purpose |
|---|---|
| `CREATE ROLE` | Creates roles. |
| `DROP ANY ROLE` | Drops roles. |
| `GRANT ANY ROLE` | Grants roles. |
| `CREATE ANY JOB` | Creates jobs in any schema. |
| `DROP ANY JOB` | Drops jobs in any schema. |
| `ALTER ANY JOB` | Alters jobs in any schema. |

`SYS_PRIVILEGES_` also contains `ALTER_DATABASE`, `DROP_DATABASE`,
`MANAGE_TABLESPACE`, and `SYSDBA`, but the current `GRANT` grammar cannot grant
them. They are not included in the catalog of actually grantable privileges.
`UNLIMITED_TABLESPACE` is absent from `SYS_PRIVILEGES_`.

### 3.4. Object privileges: syntax

```sql
GRANT object_privilege [, ...]
    ON [schema.]object_name
    TO grantee [, ...]
    [WITH GRANT OPTION];

REVOKE object_privilege [, ...]
    ON [schema.]object_name
    FROM grantee [, ...]
    [CASCADE CONSTRAINTS]
    [FORCE];
```

Directories use a separate form without a schema name:

```sql
GRANT { READ | WRITE } [, ...]
    ON DIRECTORY directory_name
    TO grantee [, ...]
    [WITH GRANT OPTION];

REVOKE { READ | WRITE } [, ...]
    ON DIRECTORY directory_name
    FROM grantee [, ...]
    [CASCADE CONSTRAINTS]
    [FORCE];
```

`READ` and `WRITE` are valid only for directory objects. For other objects,
`ALL` or `ALL PRIVILEGES` can replace the privilege list. Directories do not
allow `ALL` or `ALL PRIVILEGES`; `ERR-311B6` is returned.

An object name can be a synonym; the synonym is resolved to its target object
when the grant is validated.

### 3.5. Object privilege catalog

| Privilege | Objects | Purpose |
|---|---|---|
| `ALTER` | Table, view, queue, sequence | Alters the object. |
| `DELETE` | Table, view, queue | Deletes rows. |
| `EXECUTE` | Procedure, function, package, library | Executes a program object. |
| `INDEX` | Table, view, queue | Creates an index; the server accepts the grant for all listed types. |
| `INSERT` | Table, view, queue | Inserts rows. |
| `REFERENCES` | Table, view, queue | Creates a reference to the object; the server accepts the grant for all listed types. |
| `SELECT` | Table, view, queue, sequence | Reads the object. |
| `UPDATE` | Table, view, queue | Updates rows. |
| `READ` | Directory | Reads files through the directory object. |
| `WRITE` | Directory | Writes files through the directory object. |

`ALL` and `ALL PRIVILEGES` expand to the following sets:

| Object | Granted privileges |
|---|---|
| Table, view, queue | `ALTER`, `DELETE`, `INDEX`, `INSERT`, `REFERENCES`, `SELECT`, `UPDATE` |
| Sequence | `ALTER`, `SELECT` |
| Procedure, function, package, library | `EXECUTE` |

Using `READ` or `WRITE` for an ordinary object passes syntax parsing but fails
with the internal error `ERR-31018`. Use these privileges only with
`ON DIRECTORY`.

### 3.6. WITH GRANT OPTION, CASCADE CONSTRAINTS, and FORCE

`WITH GRANT OPTION` applies only to object privileges. It allows the grantee to
grant the same privilege to other users or roles. A grant with this option can
be issued to `PUBLIC`; afterward, any user can pass the corresponding privilege
on.

If the owner revokes a privilege granted `WITH GRANT OPTION`, DBVM also removes
privileges granted farther down the chain by that grantee.

`REVOKE ALL [PRIVILEGES] ON object` revokes every privilege on the object that
the current user granted to the grantee. `CASCADE CONSTRAINTS` applies when
revoking `REFERENCES`, including when `REFERENCES` is part of
`ALL`/`ALL PRIVILEGES`. If dependent foreign keys exist:

- without `CASCADE CONSTRAINTS`, the revoke fails with `ERR-311B5`;
- with `CASCADE CONSTRAINTS`, the dependent foreign keys are dropped.

If the grantee is a role, dependent foreign keys are checked for users who have
been granted that role.

`FORCE` is accepted syntactically, but in the tested build it does not bypass
the dependent-foreign-key check or change the result of revoking `REFERENCES`.

## 4. Transactions and locks

### 4.1. Transaction mode

The working form for setting a transaction mode is
`ALTER SESSION SET TRANSACTION`:

```sql
ALTER SESSION SET TRANSACTION READ ONLY;
ALTER SESSION SET TRANSACTION READ WRITE;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
```

| Mode | Effect |
|---|---|
| `READ ONLY` | Disallows data changes in the transaction. |
| `READ WRITE` | Allows data changes. |
| `READ COMMITTED` | Consistent-read isolation level. |
| `REPEATABLE READ` | Repeatable-read isolation level. |
| `SERIALIZABLE` | Serializable isolation level. |

One mode is set per statement. In `READ ONLY`, an `INSERT`, `UPDATE`, or
`DELETE` fails with `ERR-41043`.

With `AUTOCOMMIT = FALSE`, the statement requires no active transaction;
otherwise it returns `ERR-41047`. With `AUTOCOMMIT = TRUE`, it changes the mode
that subsequent transactions of the session will use.

`SET TRANSACTION` sets the mode of the current transaction: with
`AUTOCOMMIT = FALSE` it succeeds and requires no active transaction;
`ERR-41048` is returned with `AUTOCOMMIT = TRUE`, and `ERR-41076` only in a
sharded session with a shareable transaction. To set the mode for all subsequent
transactions, use `ALTER SESSION SET TRANSACTION`.

### 4.2. COMMIT and ROLLBACK

```sql
COMMIT [WORK];
ROLLBACK [WORK];
```

`COMMIT` makes all changes in the current transaction permanent. `ROLLBACK`
discards all uncommitted changes. `WORK` is optional.

Autocommit is controlled by the session setting:

```sql
ALTER SESSION SET AUTOCOMMIT = TRUE;
ALTER SESSION SET AUTOCOMMIT = FALSE;
```

With `AUTOCOMMIT = TRUE`, each successful DML statement is committed separately.
With `FALSE`, an explicit `COMMIT` is required; disconnecting the session rolls
back uncommitted changes.

### 4.3. Savepoints

```sql
SAVEPOINT savepoint_name;
ROLLBACK [WORK] TO SAVEPOINT savepoint_name;
```

`SAVEPOINT` creates a savepoint within a transaction.
`ROLLBACK TO SAVEPOINT` discards changes made after the savepoint but keeps the
savepoint itself and earlier changes. The same savepoint can be used again
until the transaction ends.

With `AUTOCOMMIT = TRUE`, `SAVEPOINT` returns success but does not create a
savepoint. `ROLLBACK TO SAVEPOINT` returns `ERR-11016` in this mode.

A savepoint name is at most 128 bytes and cannot start with `$$`.

### 4.4. Distributed transactions

Administrative forms are available for stuck distributed transactions:

```sql
COMMIT [WORK] FORCE 'transaction_id';
ROLLBACK [WORK] FORCE 'transaction_id';
COMMIT [WORK] FORCE DATABASE LINK;
ROLLBACK [WORK] FORCE DATABASE LINK;
```

`COMMIT FORCE` and `ROLLBACK FORCE` forcibly complete the specified
transaction. The `DATABASE LINK` forms apply to global database link
transactions. An invalid XID returns `ERR-410C2`. These forms do not perform a
separate privilege check.

An alternative is
`ALTER DATABASE ... DTX COMMIT|ROLLBACK transaction_id`, described in
[DDL — Databases](ddl.md#1-databases).

### 4.5. LOCK TABLE

```sql
LOCK TABLE [schema.]table_name
    [PARTITION (partition_name)]
    IN table_lock_mode MODE
    [NOWAIT | WAIT wait_time [time_unit]]
    [UNTIL NEXT DDL];
```

The statement works with tables, views, and queues. `PARTITION` specifies a
partition of a partitioned table. When locking a partition, `SHARE UPDATE`,
`SHARE`, or `ROW SHARE` applies `ROW SHARE` to the table, while `ROW EXCLUSIVE`,
`SHARE ROW EXCLUSIVE`, and `EXCLUSIVE` apply `ROW EXCLUSIVE` to the table; the
partition itself receives the requested mode.

| Lock mode | Description |
|---|---|
| `ROW SHARE` | Shared row-level lock. |
| `ROW EXCLUSIVE` | Exclusive row-level lock. |
| `SHARE UPDATE` | Shared update mode. |
| `SHARE ROW EXCLUSIVE` | Shared mode that excludes row changes. |
| `SHARE` | Shared object lock. |
| `EXCLUSIVE` | Exclusive object lock. |

Table-lock compatibility: `+` means compatible, and `-` means a conflict that
results in waiting or an error. `ROW SHARE` and `SHARE UPDATE` correspond to
`IS`, `ROW EXCLUSIVE` to `IX`, `SHARE` to `S`, `SHARE ROW EXCLUSIVE` to `SIX`,
and `EXCLUSIVE` to `X`.

| Requested \ existing | IS | IX | S | SIX | X |
|---|---:|---:|---:|---:|---:|
| IS | + | + | + | + | - |
| IX | + | + | - | - | - |
| S | + | - | + | - | - |
| SIX | + | - | - | - | - |
| X | - | - | - | - | - |

Wait parameters:

| Form | Effect |
|---|---|
| Omitted | Wait indefinitely. |
| `NOWAIT` | Do not wait; return an error immediately if the lock is unavailable. |
| `WAIT n` | Wait for `n` seconds. |
| `WAIT n SEC` or `WAIT n SECOND` | Wait for `n` seconds. |
| `WAIT n MSEC` or `WAIT n MILLISECOND` | Wait for `n` milliseconds. |
| `WAIT n USEC` or `WAIT n MICROSECOND` | Wait for `n` microseconds. |

The object owner or a user with `LOCK ANY TABLE` can lock the object. With
`AUTOCOMMIT = TRUE`, the statement returns `ERR-41057`. A normal lock is
released by `COMMIT` or `ROLLBACK`.

`UNTIL NEXT DDL` holds an exclusive lock until the next DDL statement on the
object. It requires `EXCLUSIVE` mode, a `READ ONLY` transaction, and can be
used at most once per transaction. When sharding is enabled, the form is
unavailable and returns `ERR-31478`. An incompatible lock mode returns
`ERR-31451`, using the form after DML returns `ERR-31452`, and using it again in
the same transaction returns `ERR-31453`.

### 4.6. LOCK PROCEDURE

```sql
LOCK PROCEDURE [schema.]procedure_name IN EXCLUSIVE MODE;
```

The statement is available only to `SYS` and only in `EXCLUSIVE` mode. It takes
an exclusive latch on a stored procedure before administrative operations.
Other users receive `ERR-31030`.

## 5. Sessions

### 5.1. CONNECT and DISCONNECT

```sql
CONNECT user_name/password [AS SYSDBA];
DISCONNECT;
```

`CONNECT` switches the current client session to the specified user. The user
name is at most 128 bytes, and the password is at most 40 bytes. With
`CASE_SENSITIVE_PASSWORD = 0`, the password is converted to uppercase; with
`CASE_SENSITIVE_PASSWORD = 1`, case is preserved.

`AS SYSDBA` is available only to `SYS`. A remote connection in this mode
requires `REMOTE_SYSDBA_ENABLE`, and the client and channel must support
SYSDBA. `DISCONNECT` ends the current session.

### 5.2. ALTER SESSION SET

```sql
ALTER SESSION SET property_name = value;
```

The value can be an integer, a negative integer, a string in single quotes, or
an identifier:

```sql
ALTER SESSION SET property_name = 10;
ALTER SESSION SET property_name = -1;
ALTER SESSION SET property_name = IDENTIFIER_VALUE;
ALTER SESSION SET property_name = 'string value';
```

Only properties allowed at session scope can be changed; the full list and
scopes are in the [configuration reference](../configuration.md). A missing
property or one that cannot be changed returns `ERR-41083`.

Examples:

```sql
ALTER SESSION SET DEFAULT_DATE_FORMAT = 'YYYY-MM-DD';
ALTER SESSION SET QUERY_TIMEOUT = 60;
ALTER SESSION SET NLS_TERRITORY = KOREA;
ALTER SESSION SET STACK SIZE = 1024;
```

### 5.3. Special session settings

| Setting | Allowed values | Description |
|---|---|---|
| `AUTOCOMMIT` | `TRUE`, `FALSE` | Automatic DML commit. |
| `EXPLAIN PLAN` | `ON`, `OFF`, `ONLY` | Execution-plan display in iSQL. |
| `STACK SIZE` | Integer from 1 to 65536 | Session stack size; written as two words. |
| `TRANSACTION` | `READ ONLY`, `READ WRITE`, `ISOLATION LEVEL ...` | Session transaction mode. |
| `REPLICATION` | `TRUE`, `FALSE`, `DEFAULT`, `NONE`, `EAGER`, `LAZY`, `ACKED` | Session replication mode. |

For `REPLICATION`, `TRUE` and `DEFAULT` select the default mode, while `FALSE`
and `NONE` disable replication. `EAGER`, `LAZY`, and `ACKED` are not supported
and return `ERR-410CB`. When sharding is enabled, the statement is rejected
with `ERR-E1065` regardless of the value.

Syntax for special settings:

```sql
ALTER SESSION SET AUTOCOMMIT = TRUE;
ALTER SESSION SET EXPLAIN PLAN = ONLY;
ALTER SESSION SET STACK SIZE = 65536;
ALTER SESSION SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
ALTER SESSION SET REPLICATION = DEFAULT;
```

### 5.4. Closing a database link

```sql
ALTER SESSION CLOSE DATABASE LINK ALL;
ALTER SESSION CLOSE DATABASE LINK link_name;
```

The statement closes database link connections in the current session. `ALL`
closes all such connections. If database links are disabled, `ERR-C1031` is
returned.

### 5.5. SET AGER

```sql
SET AGER = ENABLE;
SET AGER = DISABLE;
```

This internal command globally enables or blocks the logical ager; it is
enabled by default. It is not a user-variable facility: other names in the form
`SET name = value` return `ERR-41050`. Only `ENABLE` and `DISABLE` are valid
values. No separate privilege check is performed.

## 6. Replication control

`ALTER REPLICATION` controls an existing replication object. The statement is
available to `SYS` and `SYSTEM_`. Creating and dropping replication objects is
described in [DDL — Replication](ddl.md#111-replication).

```sql
ALTER REPLICATION replication_name
    { START [ RETRY | CONDITIONAL | AT SN(sn) | WITH OFFLINE ]
    | STOP [IMMEDIATE]
    | SYNC [ONLY] [PARALLEL n]
        [TABLE schema.table [PARTITION partition] [, ...]]
    | SYNC CONDITIONAL
    | QUICKSTART [RETRY]
    | RESET
    | FAILBACK
    | FAILOVER
    | FLUSH [ WAIT seconds | ALL [WAIT seconds] | FROM XLOGFILE ]
    | ADD TABLE replication_item
    | DROP TABLE replication_item
    | ADD HOST 'remote_ip', port
        [USING { TCP | IB } [latency]] [, ...]
    | DROP HOST 'remote_ip', port
        [USING { TCP | IB } [latency]] [, ...]
    | SET HOST 'remote_ip', port
        [USING { TCP | IB } [latency]] [, ...]
    | SET MODE { LAZY | EAGER | NOWAIT | CONSISTENT }
    | SET { RECOVERY | GAPLESS | GROUPING | DDL_REPLICATE }
        { ENABLE | DISABLE }
    | SET PARALLEL n [size [ K | M | G ]]
    | SET OFFLINE { ENABLE WITH 'dir' [, ...] | DISABLE }
    | DELETE ITEM_REPLACE_HISTORY };

ALTER REPLICATION TEMPORARY GET TABLE
    schema.table [PARTITION partition] [, ...]
    FROM 'remote_ip', port [USING { TCP | IB } [latency]];

replication_item ::=
    FROM schema.table [PARTITION partition]
    TO schema.table [PARTITION partition];
```

| Action | Description |
|---|---|
| `START` | Resumes transfer from the last acknowledged position. `RETRY` retries startup, `CONDITIONAL` requests conditional startup, `AT SN(n)` sets the position, and `WITH OFFLINE` starts from an offline log. |
| `STOP` | Stops replication. `IMMEDIATE` stops without waiting for accumulated changes to be applied. |
| `SYNC` | Synchronizes tables and starts transfer. `ONLY` does not start the sender, `TABLE` limits synchronization to a list, and `PARALLEL n` sets a positive parallel-worker count. |
| `SYNC CONDITIONAL` | Performs conditional synchronization. |
| `QUICKSTART` | Starts transfer from the current position; `RETRY` retries the quick start. |
| `RESET` | Removes saved metadata and resets XSN. |
| `FAILBACK` / `FAILOVER` | Switches master/slave roles. |
| `FLUSH` | Starts a flush without waiting. `WAIT n` waits up to `n` seconds for transfer through the current log, and `ALL WAIT n` waits through the most recent log. |
| `FLUSH FROM XLOGFILE` | Flushes log files; valid only for consistent replication. |
| `ADD/DROP TABLE` | Adds or removes a table pair; available while replication is stopped. |
| `ADD/DROP/SET HOST` | Adds, removes, or selects a remote server; available while replication is stopped. |
| `SET MODE` | Accepted by the grammar, but not supported by the current implementation. |
| `SET RECOVERY/GAPLESS/GROUPING/DDL_REPLICATE` | Enables or disables the corresponding option. |
| `SET PARALLEL` | Changes the parallel applier count and optional buffer size in `K`, `M`, or `G`. |
| `SET OFFLINE` | Enables offline replication with the specified directories or disables it. |
| `TEMPORARY GET TABLE` | Retrieves the specified tables or partitions from a remote server. |
| `DELETE ITEM_REPLACE_HISTORY` | Deletes replication item replacement history. |

`seconds` is a nonnegative integer. `FLUSH` does not accept a server name after
`FROM`; only `FROM XLOGFILE` is valid.

## 7. ALTER SYSTEM

### 7.1. Changing properties

```sql
ALTER SYSTEM SET property_name = value;
```

The value can be an integer, a negative integer, an identifier, or a string in
single quotes:

```sql
ALTER SYSTEM SET property_name = 10;
ALTER SYSTEM SET property_name = -1;
ALTER SYSTEM SET property_name = IDENTIFIER_VALUE;
ALTER SYSTEM SET property_name = 'string value';
```

The statement changes a system property and requires `ALTER SYSTEM` or the
`SYS` or `SYSTEM_` user. Whether a property can be changed at runtime, its
scope, and the full property list are described in the
[configuration reference](../configuration.md).

### 7.2. Administrative operations

```sql
ALTER SYSTEM CHECKPOINT;
ALTER SYSTEM SHRINK_MEMPOOL;
ALTER SYSTEM DUMP_CALLSTACKS;
ALTER SYSTEM VERIFY;
ALTER SYSTEM ARCHIVE LOG START;
ALTER SYSTEM ARCHIVE LOG STOP;
ALTER SYSTEM MEMORY COMPACT;
ALTER SYSTEM SWITCH LOGFILE;
ALTER SYSTEM COMPACT SQL_PLAN_CACHE;
ALTER SYSTEM RESET SQL_PLAN_CACHE;
ALTER SYSTEM FLUSH BUFFER_POOL;
ALTER SYSTEM REBUILD MIN_VIEWSCN;
ALTER SYSTEM START FLUSHER flusher_id;
ALTER SYSTEM STOP FLUSHER flusher_id;
ALTER SYSTEM RELOAD ACCESS LIST;
ALTER SYSTEM RELOAD SHARD META NUMBER;
ALTER SYSTEM RELOAD SHARD META NUMBER LOCAL;
ALTER SYSTEM START SECURITY;
ALTER SYSTEM STOP SECURITY;
ALTER SYSTEM START AUDIT;
ALTER SYSTEM STOP AUDIT;
ALTER SYSTEM RELOAD AUDIT;
```

| Statement | Effect |
|---|---|
| `CHECKPOINT` | Performs a checkpoint. |
| `SHRINK_MEMPOOL` | Shrinks memory pools in use. |
| `DUMP_CALLSTACKS` | Writes call stacks to the trace log. |
| `VERIFY` | Checks tablespaces. |
| `ARCHIVE LOG START` / `ARCHIVE LOG STOP` | Starts or stops the archiving thread; available only in Archivelog mode. |
| `MEMORY COMPACT` | Releases unused process heap memory; effectiveness depends on the platform. |
| `SWITCH LOGFILE` | Switches the current log file. |
| `COMPACT SQL_PLAN_CACHE` | Compacts the SQL plan cache. |
| `RESET SQL_PLAN_CACHE` | Clears the SQL plan cache and resets related statistics. |
| `FLUSH BUFFER_POOL` | Flushes the buffer pool. |
| `REBUILD MIN_VIEWSCN` | Rebuilds the minimum view SCN. |
| `START FLUSHER n` / `STOP FLUSHER n` | Starts or stops the specified flusher. |
| `RELOAD ACCESS LIST` | Reloads the access list. |
| `RELOAD SHARD META NUMBER` | Reloads the sharding metadata number and refreshes shard connections. |
| `RELOAD SHARD META NUMBER LOCAL` | Reloads the metadata number locally only. |
| `START SECURITY` / `STOP SECURITY` | Starts or stops the security module. |
| `START AUDIT` / `STOP AUDIT` / `RELOAD AUDIT` | Manages auditing. |

`flusher_id` is a nonnegative integer. `RELOAD SHARD META NUMBER` performs an
action only in the service phase and when sharding is enabled; otherwise it is
a no-op. `START/STOP SECURITY` is also available only in the service phase;
otherwise `ERR-31322` is returned.

### 7.3. Required rights

Required rights differ by operation group:

| Operations | Requirement |
|---|---|
| `SET property`, `CHECKPOINT`, `SHRINK_MEMPOOL`, `DUMP_CALLSTACKS`, `VERIFY` | `ALTER SYSTEM` or the `SYS` / `SYSTEM_` user. |
| `START SECURITY`, `STOP SECURITY` | `ALTER SYSTEM` or the `SYS` / `SYSTEM_` user. |
| `START AUDIT`, `STOP AUDIT`, `RELOAD AUDIT`, `AUDIT`, `NOAUDIT`, `DELAUDIT` | `ALTER SYSTEM` or the `SYS` / `SYSTEM_` user. |
| `SWITCH LOGFILE`, `FLUSH BUFFER_POOL`, `START/STOP FLUSHER`, `COMPACT/RESET SQL_PLAN_CACHE`, `RELOAD ACCESS LIST` | A `SYSDBA` session; only `SYS` can connect in this mode. |
| `MEMORY COMPACT`, `REBUILD MIN_VIEWSCN`, `RELOAD SHARD META NUMBER [LOCAL]`, `ARCHIVE LOG START/STOP` | No separate privilege check is performed in the current execution path. |

### 7.4. Unsupported forms and no-op operations

```sql
ALTER SYSTEM COMPACT;
ALTER SYSTEM REORGANIZE;
```

- `ALTER SYSTEM COMPACT` is explicitly rejected with `ERR-31003`. The working
  heap-compaction form is `ALTER SYSTEM MEMORY COMPACT`.
- `ALTER SYSTEM REORGANIZE` is accepted and returns success, but the current
  handler does not perform reorganization.

## 8. Auditing

Auditing records successful and unsuccessful operation execution. Configuring
audit conditions and managing auditing require `ALTER SYSTEM` or the `SYS` /
`SYSTEM_` user. Audit operations are available only in the service phase;
otherwise `ERR-31322` is returned.

### 8.1. AUDIT

Object auditing:

```sql
AUDIT operation [, ...]
    ON [schema.]object_name
    [BY SESSION | BY ACCESS]
    [WHENEVER SUCCESSFUL | WHENEVER NOT SUCCESSFUL];
```

Statement auditing for a user:

```sql
AUDIT operation [, ...]
    BY user_name
    [BY SESSION | BY ACCESS]
    [WHENEVER SUCCESSFUL | WHENEVER NOT SUCCESSFUL];
```

Global statement auditing:

```sql
AUDIT operation [, ...]
    [BY SESSION | BY ACCESS]
    [WHENEVER SUCCESSFUL | WHENEVER NOT SUCCESSFUL];
```

The default is `BY SESSION` with both successful and unsuccessful executions.
Object auditing supports only DML operations and `EXECUTE`; DCL and DDL
statements are configured for a user or globally. `BY SESSION` and `BY ACCESS`
are not specified for `CONNECT`, `DISCONNECT`, or `DDL`. With `AUDIT ALL`, the
mode applies to compatible operations, while `CONNECT`, `DISCONNECT`, and `DDL`
receive `T/T` flags.

Object auditing is supported for tables, views, queues, sequences, procedures,
functions, and packages.

### 8.2. NOAUDIT and DELAUDIT

`NOAUDIT` disables selected operations while preserving other conditions:

```sql
NOAUDIT operation [, ...]
    ON [schema.]object_name
    [WHENEVER SUCCESSFUL | WHENEVER NOT SUCCESSFUL];

NOAUDIT operation [, ...]
    [BY user_name]
    [WHENEVER SUCCESSFUL | WHENEVER NOT SUCCESSFUL];
```

`NOAUDIT` does not accept `BY SESSION` or `BY ACCESS`. If no audit condition
exists for the object, `ERR-313B4` is returned.

`DELAUDIT` removes an audit condition completely:

```sql
DELAUDIT ON [schema.]object_name;
DELAUDIT BY user_name;
DELAUDIT ALL;
```

`DELAUDIT ALL` removes the global statement and DDL audit condition. It does
not remove object audit conditions. The statement is available only while
auditing is stopped and requires the condition to exist.

### 8.3. Starting, stopping, and reloading

```sql
ALTER SYSTEM START AUDIT;
ALTER SYSTEM STOP AUDIT;
ALTER SYSTEM RELOAD AUDIT;
```

- `START AUDIT` requires at least one condition; otherwise it returns
  `ERR-313B3`. Starting an already running audit returns `ERR-313B2`.
- `STOP AUDIT` stops auditing. If auditing is already stopped, the operation
  succeeds without changing the state.
- `RELOAD AUDIT` is available only while auditing is running; otherwise it
  returns `ERR-313B5`.
- `AUDIT` and `NOAUDIT` change conditions even while auditing is running, but
  `RELOAD AUDIT` is required to apply the changes to executed statements.
- `DELAUDIT` returns `ERR-313B2` when auditing is running.

The current state is stored in `SYSTEM_.SYS_AUDIT_`. Audit logs are written to
the directory specified by `AUDIT_LOG_DIR`; file and buffer sizes are controlled
by `AUDIT_FILE_SIZE`, `AUDIT_BUFFER_SIZE`, `AUDIT_BUFFER_FLUSH_SIZE`, and
`AUDIT_BUFFER_FULL_SKIP`.

### 8.4. Operations and logging modes

| Operation | Object audit | User/global audit |
|---|---|---|
| `SELECT`, `INSERT`, `UPDATE`, `DELETE` | Yes | Yes |
| `MOVE`, `MERGE` | Yes | Yes |
| `ENQUEUE`, `DEQUEUE` | Yes | Yes |
| `LOCK` | Yes | Yes |
| `EXECUTE` or `EXEC` | Yes | Yes |
| `COMMIT`, `ROLLBACK`, `SAVEPOINT` | No | Yes |
| `CONNECT`, `DISCONNECT` | No | Yes |
| `ALTER SESSION`, `ALTER SYSTEM` | No | Yes |
| `DDL` | No | Yes |
| `ALL` | All applicable object operations | All operations |

Logging modes:

| Mode | Meaning |
|---|---|
| `BY SESSION` | One summary record for a prepared statement when it is finalized; the result is determined by accumulated success and failure counters. |
| `BY ACCESS` | One record for each access. |
| `WHENEVER SUCCESSFUL` | For `BY ACCESS`, successful executions only; for `BY SESSION`, a record when at least one execution succeeded. |
| `WHENEVER NOT SUCCESSFUL` | For `BY ACCESS`, unsuccessful executions only; for `BY SESSION`, a record when at least one execution failed. |
| No `WHENEVER` | Both successful and unsuccessful executions are considered. |

With `BY SESSION`, statistics for a prepared statement accumulate between
executions. If both results are enabled, one record is created when the
statement is finalized and the accumulated statistics are reset.

In `SYSTEM_.SYS_AUDIT_OPTS_`, operation flags appear as strings such as `S/S`,
`A/-`, or `-/-`: logging mode and audit result. For `CONNECT`, `DISCONNECT`, and
`DDL`, `T` or `-` is used instead of a logging mode.

## 9. Metadata

Viewing privilege meta tables usually requires the `SYS` user.

System privileges:

```sql
SELECT PRIV_ID, PRIV_NAME, PRIV_TYPE
FROM SYSTEM_.SYS_PRIVILEGES_
ORDER BY PRIV_ID;
```

Granted system privileges with participant names:

```sql
SELECT GU.USER_NAME AS GRANTOR,
       U.USER_NAME  AS GRANTEE,
       P.PRIV_NAME  AS PRIVILEGE
FROM SYSTEM_.SYS_GRANT_SYSTEM_ G
JOIN SYSTEM_.SYS_USERS_ GU ON GU.USER_ID = G.GRANTOR_ID
JOIN SYSTEM_.SYS_USERS_ U  ON U.USER_ID  = G.GRANTEE_ID
JOIN SYSTEM_.SYS_PRIVILEGES_ P ON P.PRIV_ID = G.PRIV_ID
ORDER BY U.USER_NAME, P.PRIV_NAME;
```

Granted object privileges:

```sql
SELECT GRANTOR_ID, GRANTEE_ID, PRIV_ID,
       USER_ID, OBJ_ID, OBJ_TYPE, WITH_GRANT_OPTION
FROM SYSTEM_.SYS_GRANT_OBJECT_
ORDER BY GRANTOR_ID, GRANTEE_ID, PRIV_ID;
```

Granted roles:

```sql
SELECT GU.USER_NAME AS GRANTOR,
       U.USER_NAME  AS GRANTEE,
       R.USER_NAME  AS ROLE_NAME
FROM SYSTEM_.SYS_USER_ROLES_ UR
JOIN SYSTEM_.SYS_USERS_ GU ON GU.USER_ID = UR.GRANTOR_ID
JOIN SYSTEM_.SYS_USERS_ U  ON U.USER_ID  = UR.GRANTEE_ID
JOIN SYSTEM_.SYS_USERS_ R  ON R.USER_ID  = UR.ROLE_ID
ORDER BY U.USER_NAME, R.USER_NAME;
```

Password policy and account state:

```sql
SELECT USER_NAME, ACCOUNT_STATUS, FAILED_LOGIN_ATTEMPTS,
       PASSWORD_LIFE_TIME, PASSWORD_LOCK_TIME
FROM SYSTEM_.SYS_PASSWORD_LIMITS_
ORDER BY USER_NAME;
```

Tablespace access:

```sql
SELECT TBS_ID, USER_ID, IS_ACCESS
FROM SYSTEM_.SYS_TBS_USERS_
ORDER BY USER_ID, TBS_ID;
```

Audit state and conditions:

```sql
SELECT IS_STARTED, START_TIME, STOP_TIME, RELOAD_TIME
FROM SYSTEM_.SYS_AUDIT_;

SELECT USER_NAME, OBJECT_NAME, OBJECT_TYPE,
       SELECT_OP, INSERT_OP, UPDATE_OP, DELETE_OP
FROM SYSTEM_.SYS_AUDIT_OPTS_
ORDER BY USER_NAME, OBJECT_NAME;
```

Column descriptions are in the [data dictionary](../data-dictionary.md). The
base table of `SYS_AUDIT_OPTS_` is `SYS_AUDIT_ALL_OPTS_`.

## 10. Errors and implementation details

| Error | Meaning |
|---|---|
| `ERR-11016` | The savepoint was not found. |
| `ERR-11094` | The operation is unavailable in NO ARCHIVE mode. |
| `ERR-31001` | Syntax error. |
| `ERR-31003` | Unsupported syntax. |
| `ERR-31018` | Internal metadata error; in particular, `READ`/`WRITE` for an ordinary object. |
| `ERR-31030` | Insufficient permission to execute the statement. |
| `ERR-3103C` | The user does not exist. |
| `ERR-3103D` | A user with this name already exists. |
| `ERR-31040` | `SYS` or `SYSTEM_` cannot be dropped. |
| `ERR-31041` | The user owns objects; `CASCADE` is required. |
| `ERR-311B0` | A user cannot grant or revoke a privilege to or from themselves. |
| `ERR-311B1` | Insufficient privileges. |
| `ERR-311B2` | The privilege was not granted by the current user. |
| `ERR-311B3` | Duplicate grantee name. |
| `ERR-311B4` | Duplicate privilege or an invalid combination with `ALL`. |
| `ERR-311B5` | Revoking `REFERENCES` requires `CASCADE CONSTRAINTS`. |
| `ERR-311B6` | The privilege is not valid for the object. |
| `ERR-311B7` | The object was not found. |
| `ERR-31206` | The privilege is already granted. |
| `ERR-31322` | The operation is available only in the service phase. |
| `ERR-3136F` | A password-policy numeric parameter exceeds its limit. |
| `ERR-31366` | `DROP USER CASCADE` is unavailable when a session temporary table exists. |
| `ERR-313B2` | Auditing is already running. |
| `ERR-313B3` | No audit conditions exist. |
| `ERR-313B4` | No audit condition exists for the object. |
| `ERR-313B5` | Auditing is not running. |
| `ERR-313D8` | Insufficient permission to grant the privilege. |
| `ERR-31400` | The role does not exist. |
| `ERR-31401` | A role cannot be granted to `PUBLIC`. |
| `ERR-31402` | A role cannot be granted to another role. |
| `ERR-31403` | An object privilege cannot be granted to a role `WITH GRANT OPTION`. |
| `ERR-31404` | The user or role was not found. |
| `ERR-31405` | The role-count limit was exceeded. |
| `ERR-31406` | The role was not granted by the current user. |
| `ERR-31407` | The role is already granted. |
| `ERR-31417` | Only `SYS` can enable or disable TCP. |
| `ERR-31451` | `UNTIL NEXT DDL` requires `EXCLUSIVE` mode. |
| `ERR-31452` | `UNTIL NEXT DDL` cannot be used after DML or outside a `READ ONLY` transaction. |
| `ERR-31453` | `UNTIL NEXT DDL` cannot be used more than once per transaction. |
| `ERR-31478` | The operation is unavailable with the current sharding attributes. |
| `ERR-41043` | Invalid access mode; in particular, DML in `READ ONLY` or SYSDBA by a user other than `SYS`. |
| `ERR-41047` | The transaction is already active. |
| `ERR-41048` | `SET TRANSACTION` is unavailable in autocommit mode. |
| `ERR-41050` | The operation is not applicable to the specified name. |
| `ERR-41057` | `LOCK TABLE` is unavailable in autocommit mode. |
| `ERR-4105A` | Other statements are still in progress. |
| `ERR-4105F` | Invalid stack size. |
| `ERR-41076` | The function is not implemented. |
| `ERR-41083` | The property does not exist or cannot be changed. |
| `ERR-410C2` | Invalid XID. |
| `ERR-410CB` | The replication mode is not supported. |
| `ERR-C1031` | Database links are disabled. |
| `ERR-E1065` | The statement is not supported when sharding is enabled. |

Full error descriptions are in the [error-code reference](../error-codes.md).

Implementation details:

- new users receive ten default privileges and the `PUBLIC` role;
- the role list is refreshed after reconnecting;
- an object privilege can be granted only by the owner or a grantee with
  `WITH GRANT OPTION`;
- revoking a system privilege or role is tied to its grantor;
- `ALL PRIVILEGES` is stored as a separate row and expanded when an individual
  privilege is revoked;
- `SET TRANSACTION` is recognized but not executed;
- `REVOKE ... FORCE` does not bypass the dependent-foreign-key check;
- `ALTER SESSION` does not check the system privilege of the same name;
- `MEMORY COMPACT`, `REBUILD MIN_VIEWSCN`, `RELOAD SHARD META NUMBER`, and
  `ARCHIVE LOG START/STOP` do not perform a separate privilege check;
- `SET AGER` and `COMMIT/ROLLBACK FORCE` also do not perform a separate
  privilege check;
- `LOCK PROCEDURE` is available only to `SYS`;
- `LOCK TABLE ... UNTIL NEXT DDL` is unavailable when sharding is enabled;
- `ALTER DATABASE`, `DROP DATABASE`, `MANAGE_TABLESPACE`, and `SYSDBA` exist in
  `SYS_PRIVILEGES_` but cannot be granted with `GRANT`;
  `UNLIMITED_TABLESPACE` is absent from this catalog.

## 11. Examples

### Granting privileges through a role

```sql
CREATE ROLE app_read;
GRANT SELECT ON app.orders TO app_read;
GRANT app_read TO app_user;
COMMIT;
```

After `app_user` reconnects, the user can read `app.orders`. Revoke:

```sql
REVOKE app_read FROM app_user;
COMMIT;
DROP ROLE app_read;
```

### Passing a privilege onward

```sql
GRANT SELECT ON app.orders TO app_lead WITH GRANT OPTION;
COMMIT;
```

`app_lead` can execute:

```sql
GRANT SELECT ON app.orders TO app_analyst;
COMMIT;
```

If the owner revokes the privilege from `app_lead`, the privilege granted to
`app_analyst` is also revoked.

### Transaction with a savepoint

```sql
ALTER SESSION SET AUTOCOMMIT = FALSE;

INSERT INTO app.orders (id, amount) VALUES (1, 100);
SAVEPOINT before_second_order;
INSERT INTO app.orders (id, amount) VALUES (2, 200);
ROLLBACK TO SAVEPOINT before_second_order;
COMMIT;
```

After `COMMIT`, only the first insert remains.

### Configuring auditing

```sql
AUDIT SELECT, INSERT ON app.orders BY ACCESS;
ALTER SYSTEM START AUDIT;

-- Application operations run here.

NOAUDIT INSERT ON app.orders;
ALTER SYSTEM RELOAD AUDIT;
ALTER SYSTEM STOP AUDIT;
DELAUDIT ON app.orders;
```

## 12. Open issues

- `REVOKE ... FORCE` is accepted but does not bypass `ERR-311B5` when dependent
  foreign keys exist. The option's semantics need clarification or removal from
  the grammar.
- `ALTER SYSTEM REORGANIZE` returns success but does not perform reorganization.
- `ALTER SYSTEM COMPACT` is explicitly unsupported; the working form is
  `ALTER SYSTEM MEMORY COMPACT`.
- `READ` and `WRITE` for ordinary objects are not rejected during privilege
  validation and fail with the internal error `ERR-31018`.
- The `ALTER SESSION` privilege is not used when checking the corresponding
  statements; several `ALTER SYSTEM` operations, `SET AGER`, and
  `COMMIT/ROLLBACK FORCE` also lack a separate privilege check. It needs to be
  determined whether this is intentional.
- There is no explicit prohibition against dropping the built-in `PUBLIC`
  role with `DROP ROLE`: the operation succeeds and removes the role with its
  assignments. Protection against its removal is required.

[Back to section](README.md) · [Home](../../README.md)
