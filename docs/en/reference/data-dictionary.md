[Back to section](README.md) · [Home](../README.md)

# Data dictionary

The data dictionary is the system metadata of DBVM: descriptions of database objects and information about the running instance. It is available through SQL and does not require a separate API.

The DBVM data dictionary includes several object types:

| Prefix | Type |
|---|---|
| `SYSTEM_.SYS_*`, `DBA_USERS_`, `USER_SRS_` | Dictionary meta tables and meta views |
| `SYSTEM_.NEXT_*` | Internal identifier sequences |
| `SYS_SHARD.*` | Sharding metadata when sharding is enabled |
| `V$` | Performance views |
| `X$` | Fixed tables — internal subsystem data |
| `D$` | Dump tables — physical pages and structures |
| `S$` | Shard performance views, when sharding is enabled |

Object descriptions are provided in the catalogs below; the alphabetical index is in Appendix A.

## Contents

- [1. Purpose and composition](#1-purpose-and-composition)
    - [1.1. Meta tables](#11-meta-tables)
    - [1.2. Performance views](#12-performance-views)
    - [1.3. Difference from user objects](#13-difference-from-user-objects)
- [2. Access to the data dictionary](#2-access-to-the-data-dictionary)
    - [2.1. Reading](#21-reading)
    - [2.2. Modification](#22-modification)
    - [2.3. Restrictions](#23-restrictions)
- [3. Meta tables](#3-meta-tables)
    - [3.1. Structure and purpose](#31-structure-and-purpose)
    - [3.2. Retrieving information](#32-retrieving-information)
    - [3.3. Modifying data](#33-modifying-data)
    - [3.4. Modifying the schema](#34-modifying-the-schema)
- [4. Meta table catalog](#4-meta-table-catalog)
    - [4.1. Database and version](#41-database-and-version)
    - [4.2. Users, roles and privileges](#42-users-roles-and-privileges)
    - [4.3. Tablespaces](#43-tablespaces)
    - [4.4. Tables, columns and partitions](#44-tables-columns-and-partitions)
    - [4.5. Indexes and constraints](#45-indexes-and-constraints)
    - [4.6. Views](#46-views)
    - [4.7. PSM, jobs and triggers](#47-psm-jobs-and-triggers)
    - [4.8. Synonyms and directories](#48-synonyms-and-directories)
    - [4.9. Replication and DB Link](#49-replication-and-db-link)
    - [4.10. Audit, security and XA](#410-audit-security-and-xa)
    - [4.11. Spatial data](#411-spatial-data)
    - [4.12. Internal objects](#412-internal-objects)
    - [4.13. Sharding meta tables (SYS_SHARD)](#413-sharding-meta-tables-sys_shard)
- [5. Performance views (V$ and S$)](#5-performance-views-v-and-s)
    - [5.1. Structure and features](#51-structure-and-features)
    - [5.2. Usage](#52-usage)
- [6. V$ view catalog](#6-v-view-catalog)
    - [6.1. Instance, version and parameters](#61-instance-version-and-parameters)
    - [6.2. Sessions and service threads](#62-sessions-and-service-threads)
    - [6.3. Transactions, log and undo](#63-transactions-log-and-undo)
    - [6.4. Waits and events](#64-waits-and-events)
    - [6.5. SQL, plan cache and profiles](#65-sql-plan-cache-and-profiles)
    - [6.6. Locks and latches](#66-locks-and-latches)
    - [6.7. Memory and buffers](#67-memory-and-buffers)
    - [6.8. Disk and tablespaces](#68-disk-and-tablespaces)
    - [6.9. Replication](#69-replication)
    - [6.10. DB Link](#610-db-link)
    - [6.11. Diagnostics and other](#611-diagnostics-and-other)
- [7. S$ views (sharding)](#7-s-views-sharding)
    - [7.1. S$ catalog](#71-s-catalog)
- [8. Fixed tables (X$)](#8-fixed-tables-x)
    - [8.1. X$ catalog](#81-x-catalog)
- [9. Dump tables (D$)](#9-dump-tables-d)
    - [9.1. D$ catalog](#91-d-catalog)
- [Appendix A. Alphabetical index](#appendix-a-alphabetical-index)

## 1. Purpose and composition

### 1.1. Meta tables

Meta tables store definitions of database objects: tables, columns, indexes, constraints, views, PSM objects, users and privileges. They are owned by the system user `SYSTEM_`, use ordinary data types and are updated by the DBMS when DDL statements are executed. Regular users have limited access to them.

The `SYS_USERS_`, `SYS_PASSWORD_LIMITS_`, `SYS_RECYCLEBIN_`, `SYS_TABLE_SIZE_`, `SYS_AUDIT_OPTS_`, and `SYS_GEOMETRY_COLUMNS_` meta views provide convenient queries over meta tables and internal fixed tables. When sharding is enabled, its metadata is stored separately in the `SYS_SHARD` schema.

### 1.2. Performance views

Performance views `V$` and `S$` (the latter when sharding is enabled) exist in memory and look like ordinary tables. They are generated dynamically when queried and show the state of the instance: sessions, transactions, memory, locks, SQL and replication. These views are always read-only.

### 1.3. Difference from user objects

Meta tables and performance views are defined by the system, not by users. Meta tables are owned by `SYSTEM_` and are changed mainly through DDL and access control; meta views and performance views are read-only and reflect the current state rather than stored data. `X$` and `D$` objects are internal DBMS structures not intended for modification.

## 2. Access to the data dictionary

### 2.1. Reading

Meta tables and performance views are read with ordinary `SELECT` statements, and their structure is shown by the `DESC` command. Meta tables must be qualified with the `SYSTEM_` schema:

```sql
SELECT * FROM SYSTEM_.SYS_TABLES_;
DESC SYSTEM_.SYS_TABLES_;
```

In iSQL, `SELECT * FROM V$TAB;` lists the `V$` views; `S$` views are not included. This is an iSQL client command, not a query against a table.

### 2.2. Modification

Direct `INSERT`, `UPDATE` and `DELETE` statements against meta tables are prohibited: the DBMS returns error `ERR-311BF`. Metadata is changed through DDL, and the meta table schema changes when the database version is upgraded or migrated. Performance views are always read-only.

### 2.3. Restrictions

Meta tables are owned by the `SYSTEM_` user, so access to them is restricted by privileges. `X$` and `D$` objects are internal DBMS structures: they are not intended for modification or application queries. `S$` views are available when sharding is enabled. Performance views show the state at query time and do not keep history.

## 3. Meta tables

### 3.1. Structure and purpose

Meta tables are system tables in the `SYSTEM_` schema; their names end with an underscore. They store object definitions and relationships: `SYS_TABLES_` describes tables, `SYS_COLUMNS_` describes columns, and `SYS_INDICES_` describes indexes. Meta views use the same names and access syntax, but are views rather than stored tables. In `SYS_TABLES_.TABLE_TYPE`, object types include `T` (table), `V` (view), and `S` (sequence).

Records are linked by `USER_ID`, `TABLE_ID` and `INDEX_ID`. The DBMS loads this information at startup and updates it when DDL statements are executed.

### 3.2. Retrieving information

Meta tables are available through `SELECT` and `DESC`. Use `SYS_TABLES_` to find an object and `SYS_COLUMNS_` for its columns:

```sql
SELECT T.TABLE_NAME, C.COLUMN_NAME, C.COLUMN_ORDER
FROM SYSTEM_.SYS_TABLES_ T
JOIN SYSTEM_.SYS_COLUMNS_ C ON C.TABLE_ID = T.TABLE_ID
WHERE T.TABLE_NAME = 'SYS_TABLES_'
ORDER BY C.COLUMN_ORDER;
```

### 3.3. Modifying data

Direct `INSERT`, `UPDATE` and `DELETE` statements against meta tables are prohibited and fail with error `ERR-311BF`. Change metadata through DDL, not DML.

### 3.4. Modifying the schema

The set of meta table columns can change between versions. During an upgrade, some changes are applied automatically and others require a database migration. For application queries, use documented columns and check the structure with `DESC`.

## 4. Meta table catalog

Objects are grouped by purpose. Within a group they follow a logical order; the alphabetical index is in Appendix A.

### 4.1. Database and version

#### 4.1.1. SYS_DATABASE_

This is the table that contains the database name and meta table version information.

| Column | Type | Description |
|---|---|---|
| `DB_NAME` | `VARCHAR(40)` | Database name. |
| `OWNER_DN` | `VARCHAR(2048)` | Owner DN. |
| `META_MAJOR_VER` | `INTEGER` | Metadata major version. |
| `META_MINOR_VER` | `INTEGER` | Metadata minor version. |
| `META_PATCH_VER` | `INTEGER` | Metadata patch version. |
| `PREV_META_MAJOR_VER` | `INTEGER` | Previous metadata major version. |
| `PREV_META_MINOR_VER` | `INTEGER` | Previous metadata minor version. |
| `PREV_META_PATCH_VER` | `INTEGER` | Previous metadata patch version. |

### 4.2. Users, roles and privileges

#### 4.2.1. SYS_USERS_

This meta view is based on `DBA_USERS_`. Its columns match the base table, but `PASSWORD` always returns an empty string; the actual password value is stored in `DBA_USERS_` and is accessible only to the `SYS` user.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `PASSWORD` | `VARCHAR(256)` | Empty string; the view hides the password. |
| `DEFAULT_TBS_ID` | `INTEGER` | Default tablespace identifier. |
| `TEMP_TBS_ID` | `INTEGER` | Temporary tablespace identifier. |
| `ACCOUNT_LOCK` | `CHAR(1)` | Account lock. |
| `ACCOUNT_LOCK_DATE` | `DATE` | Account lock date. |
| `PASSWORD_LIMIT_FLAG` | `CHAR(1)` | Password lifetime limit flag. |
| `FAILED_LOGIN_ATTEMPTS` | `INTEGER` | Failed login attempts. |
| `FAILED_LOGIN_COUNT` | `INTEGER` | Failed login count. |
| `PASSWORD_LOCK_TIME` | `INTEGER` | Account lock time after failed logins. |
| `PASSWORD_EXPIRY_DATE` | `DATE` | Password expiry date. |
| `PASSWORD_LIFE_TIME` | `INTEGER` | Password lifetime. |
| `PASSWORD_GRACE_TIME` | `INTEGER` | Password grace period. |
| `PASSWORD_REUSE_DATE` | `DATE` | Last password reuse date. |
| `PASSWORD_REUSE_TIME` | `INTEGER` | Password reuse interval. |
| `PASSWORD_REUSE_MAX` | `INTEGER` | Maximum password reuse count. |
| `PASSWORD_REUSE_COUNT` | `INTEGER` | Password reuse count. |
| `PASSWORD_VERIFY_FUNCTION` | `VARCHAR(128)` | Password verification function. |
| `USER_TYPE` | `CHAR(1)` | User type. |
| `DISABLE_TCP` | `CHAR(1)` | TCP disabled flag. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

#### 4.2.2. DBA_USERS_

This is a meta table which records the information of database user and it can only be viewed by the SYS user. Note that the information of tables and columns is identical with the SYS_USERS_.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `PASSWORD` | `VARCHAR(256)` | Password. |
| `DEFAULT_TBS_ID` | `INTEGER` | Default tablespace identifier. |
| `TEMP_TBS_ID` | `INTEGER` | Temporary tablespace identifier. |
| `ACCOUNT_LOCK` | `CHAR(1)` | Account lock. |
| `ACCOUNT_LOCK_DATE` | `DATE` | Account lock date. |
| `PASSWORD_LIMIT_FLAG` | `CHAR(1)` | Password lifetime limit flag. |
| `FAILED_LOGIN_ATTEMPTS` | `INTEGER` | Failed login attempts. |
| `FAILED_LOGIN_COUNT` | `INTEGER` | Failed login count. |
| `PASSWORD_LOCK_TIME` | `INTEGER` | Account lock time after failed logins. |
| `PASSWORD_EXPIRY_DATE` | `DATE` | Password expiry date. |
| `PASSWORD_LIFE_TIME` | `INTEGER` | Password lifetime. |
| `PASSWORD_GRACE_TIME` | `INTEGER` | Password grace period. |
| `PASSWORD_REUSE_DATE` | `DATE` | Last password reuse date. |
| `PASSWORD_REUSE_TIME` | `INTEGER` | Password reuse interval. |
| `PASSWORD_REUSE_MAX` | `INTEGER` | Maximum password reuse count. |
| `PASSWORD_REUSE_COUNT` | `INTEGER` | Password reuse count. |
| `PASSWORD_VERIFY_FUNCTION` | `VARCHAR(128)` | Password verification function. |
| `USER_TYPE` | `CHAR(1)` | User type. |
| `DISABLE_TCP` | `CHAR(1)` | TCP disabled flag. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

#### 4.2.3. SYS_USER_ROLES_

This meta table stores information about the roles granted to the user.

| Column | Type | Description |
|---|---|---|
| `GRANTOR_ID` | `INTEGER` | Grantor identifier. |
| `GRANTEE_ID` | `INTEGER` | Grantee identifier. |
| `ROLE_ID` | `INTEGER` | Role identifier. |

#### 4.2.4. SYS_PRIVILEGES_

This meta table contains information about the kinds of privileges supported by DBVM. For more detailed information, please refer to the descriptions of database privileges and of the GRANT statement in the Reference.

| Column | Type | Description |
|---|---|---|
| `PRIV_ID` | `INTEGER` | Privilege identifier. |
| `PRIV_TYPE` | `INTEGER` | Privilege type. |
| `PRIV_NAME` | `VARCHAR(128)` | Privilege name. |

#### 4.2.5. SYS_GRANT_OBJECT_

This contains information about object privileges granted to a user.

| Column | Type | Description |
|---|---|---|
| `GRANTOR_ID` | `INTEGER` | Grantor identifier. |
| `GRANTEE_ID` | `INTEGER` | Grantee identifier. |
| `PRIV_ID` | `INTEGER` | Privilege identifier. |
| `USER_ID` | `INTEGER` | User identifier. |
| `OBJ_ID` | `BIGINT` | Object identifier. |
| `OBJ_TYPE` | `VARCHAR(1)` | Object type. |
| `WITH_GRANT_OPTION` | `INTEGER` | Grant option. |

#### 4.2.6. SYS_GRANT_SYSTEM_

This contains information about system privileges granted to users.

| Column | Type | Description |
|---|---|---|
| `GRANTOR_ID` | `INTEGER` | Grantor identifier. |
| `GRANTEE_ID` | `INTEGER` | Grantee identifier. |
| `PRIV_ID` | `INTEGER` | Privilege identifier. |

#### 4.2.7. SYS_PASSWORD_HISTORY_

This meta table stores alterations made to user passwords that have been assigned a password policy.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `PASSWORD` | `VARCHAR(256)` | Password. |
| `PASSWORD_DATE` | `DATE` | Password date. |

#### 4.2.8. SYS_PASSWORD_LIMITS_

This meta view calculates password management policies and the current account state from `DBA_USERS_`.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `ACCOUNT_STATUS` | `VARCHAR(30)` | Account state. |
| `REMAIN_GRACE_DAY` | `VARCHAR(10)` | Remaining grace period day. |
| `FAILED_LOGIN_ATTEMPTS` | `VARCHAR(10)` | Failed login attempts. |
| `PASSWORD_LOCK_TIME` | `VARCHAR(10)` | Password lock time. |
| `PASSWORD_LIFE_TIME` | `VARCHAR(10)` | Password lifetime time. |
| `PASSWORD_GRACE_TIME` | `VARCHAR(10)` | Password grace period time. |
| `PASSWORD_REUSE_TIME` | `VARCHAR(10)` | Password reuse time. |
| `PASSWORD_REUSE_MAX` | `VARCHAR(10)` | Maximum password reuses. |
| `PASSWORD_VERIFY_FUNCTION` | `VARCHAR(128)` | Password VERIFY function. |

### 4.3. Tablespaces

#### 4.3.1. SYS_TBS_USERS_

This meta table contains information about the relationship between users and user-defined tablespaces.

| Column | Type | Description |
|---|---|---|
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `USER_ID` | `INTEGER` | User identifier. |
| `IS_ACCESS` | `INTEGER` | Access flag. |

### 4.4. Tables, columns and partitions

#### 4.4.1. SYS_TABLES_

This table contains information about meta tables, user-defined tables, sequences and views.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `COLUMN_COUNT` | `INTEGER` | Number of columns. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `TABLE_TYPE` | `CHAR(1)` | Table type. |
| `REPLICATION_COUNT` | `INTEGER` | Number of replications. |
| `REPLICATION_RECOVERY_COUNT` | `INTEGER` | Replication recovery count. |
| `MAXROW` | `BIGINT` | Maximum number of rows. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `TBS_NAME` | `VARCHAR(128)` | Tablespace name. |
| `PCTFREE` | `INTEGER` | Free space percentage. |
| `PCTUSED` | `INTEGER` | Used space threshold. |
| `INIT_TRANS` | `INTEGER` | Initial transaction count. |
| `MAX_TRANS` | `INTEGER` | Maximum number of transactions. |
| `INITEXTENTS` | `BIGINT` | Initial extent count. |
| `NEXTEXTENTS` | `BIGINT` | Next extent count. |
| `MINEXTENTS` | `BIGINT` | Minimum extent count. |
| `MAXEXTENTS` | `BIGINT` | Maximum extent count. |
| `IS_PARTITIONED` | `CHAR(1)` | Partitioned flag. |
| `TEMPORARY` | `CHAR(1)` | Temporary table flag. |
| `HIDDEN` | `CHAR(1)` | Hidden table flag. |
| `ACCESS` | `CHAR(1)` | Table access mode. |
| `PARALLEL_DEGREE` | `INTEGER` | Degree of parallelism. |
| `USABLE` | `CHAR(1)` | Usable flag. |
| `SHARD_FLAG` | `INTEGER` | Sharding flag. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

#### 4.4.2. SYS_COLUMNS_

Information about columns defined in all tables, virtual columns in all views, and virtual columns in all sequences is stored in this meta table.

| Column | Type | Description |
|---|---|---|
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `DATA_TYPE` | `INTEGER` | Data type. |
| `LANG_ID` | `INTEGER` | Language identifier. |
| `OFFSET` | `BIGINT` | Offset. |
| `SIZE` | `BIGINT` | Size. |
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `PRECISION` | `INTEGER` | Precision. |
| `SCALE` | `INTEGER` | Scale. |
| `COLUMN_ORDER` | `INTEGER` | Column position. |
| `COLUMN_NAME` | `VARCHAR(128)` | Column name. |
| `IS_NULLABLE` | `CHAR(1)` | Nullable flag. |
| `DEFAULT_VAL` | `VARCHAR(4000)` | Default value. |
| `STORE_TYPE` | `CHAR(1)` | Store type. |
| `IN_ROW_SIZE` | `INTEGER` | Row data size. |
| `REPL_CONDITION` | `INTEGER` | Replication condition. |
| `IS_HIDDEN` | `CHAR(1)` | Hidden column flag. |
| `IS_KEY_PRESERVED` | `CHAR(1)` | Key-preserved flag. |

#### 4.4.3. SYS_COMMENTS_

This meta table is for storing comments such as descriptions of user-defined tables, views and associated columns.

| Column | Type | Description |
|---|---|---|
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `COLUMN_NAME` | `VARCHAR(128)` | Column name. |
| `COMMENTS` | `VARCHAR(4000)` | Comment. |

#### 4.4.4. SYS_LOBS_

This is the meta table containing information about LOB columns defined in tables.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `LOGGING` | `CHAR(1)` | Logging. |
| `BUFFER` | `CHAR(1)` | Buffer. |
| `IS_DEFAULT_TBS` | `CHAR(1)` | Default tablespace flag. |

#### 4.4.5. SYS_COMPRESSION_TABLES_

This meta table stores information about compressed columns.

| Column | Type | Description |
|---|---|---|
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `DIC_TABLE_ID` | `INTEGER` | Dictionary table identifier. |
| `MAXROWS` | `BIGINT` | Maximum number of rows. |

#### 4.4.6. SYS_PART_TABLES_

This is the meta table for the management of partitioned tables. The table information in SYS_PART_TABLES_ is information about partitioned tables for which IS_PARTITIONED in SYS_TABLES_ is set to 'T'.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `PARTITION_METHOD` | `INTEGER` | Partition method. |
| `PARTITION_KEY_COUNT` | `INTEGER` | Number of partition keys. |
| `ROW_MOVEMENT` | `CHAR(1)` | Row movement. |

#### 4.4.7. SYS_PART_KEY_COLUMNS_

This meta table shows information about the partitioning key columns for the partitioned objects.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `PARTITION_OBJ_ID` | `INTEGER` | Partition object identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `OBJECT_TYPE` | `INTEGER` | Object type. |
| `PART_COL_ORDER` | `INTEGER` | Part COL order. |

#### 4.4.8. SYS_PART_LOBS_

This is a meta table for managing LOB columns for respective partitions.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `PARTITION_ID` | `INTEGER` | Partition identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `LOGGING` | `CHAR(1)` | Logging. |
| `BUFFER` | `CHAR(1)` | Buffer. |

#### 4.4.9. SYS_TABLE_PARTITIONS_

This is a meta table for the management of table partitions.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `PARTITION_OID` | `BIGINT` | Partition OID. |
| `PARTITION_ID` | `INTEGER` | Partition identifier. |
| `PARTITION_NAME` | `VARCHAR(128)` | Partition name. |
| `PARTITION_MIN_VALUE` | `VARCHAR(4000)` | Partition minimum value. |
| `PARTITION_MAX_VALUE` | `VARCHAR(4000)` | Partition maximum value. |
| `PARTITION_ORDER` | `INTEGER` | Partition order. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `PARTITION_ACCESS` | `CHAR(1)` | Partition access. |
| `PARTITION_USABLE` | `CHAR(1)` | Partition usable flag. |
| `REPLICATION_COUNT` | `INTEGER` | Number of replications. |
| `REPLICATION_RECOVERY_COUNT` | `INTEGER` | Replication recovery count. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

#### 4.4.10. SYS_TABLE_SIZE_

This meta view shows information about the actual size of disk and memory tables in the system.

| Column | Type | Description |
|---|---|---|
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `TBS_NAME` | `VARCHAR(128)` | Tablespace name. |
| `MEMORY_SIZE` | `BIGINT` | Memory size. |
| `DISK_SIZE` | `BIGINT` | Disk size. |

#### 4.4.11. SYS_RECYCLEBIN_

This meta view shows information about tables in the recycle bin. If the value for the RECYCLEBIN_ENABLE property is set to 1, the view contains information about tables moved to the recycle bin using the DROP statement.

| Column | Type | Description |
|---|---|---|
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `ORIGINAL_TABLE_NAME` | `VARCHAR(128)` | Original table name. |
| `TBS_NAME` | `VARCHAR(128)` | Tablespace name. |
| `MEMORY_SIZE` | `BIGINT` | Memory size. |
| `DISK_SIZE` | `BIGINT` | Disk size. |
| `DROPPED` | `DATE` | Drop date. |

### 4.5. Indexes and constraints

#### 4.5.1. SYS_INDICES_

This is the meta table that contains information about all indexes defined for all tables.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_TYPE` | `INTEGER` | Index type. |
| `IS_UNIQUE` | `CHAR(1)` | Uniqueness flag. |
| `COLUMN_CNT` | `INTEGER` | Number of columns. |
| `IS_RANGE` | `CHAR(1)` | Range-partition flag. |
| `IS_PERS` | `CHAR(1)` | Persistent-object flag. |
| `IS_DIRECTKEY` | `CHAR(1)` | Direct-key flag. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `IS_PARTITIONED` | `CHAR(1)` | Partitioned flag. |
| `INDEX_TABLE_ID` | `INTEGER` | Index table identifier. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

#### 4.5.2. SYS_INDEX_COLUMNS_

This is the meta table that contains information about all columns associated with indexes defined for all tables.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `INDEX_COL_ORDER` | `INTEGER` | Index COL order. |
| `SORT_ORDER` | `CHAR(1)` | Sort order. |
| `TABLE_ID` | `INTEGER` | Table identifier. |

#### 4.5.3. SYS_INDEX_PARTITIONS_

This is the meta table for managing index partitions.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `TABLE_PARTITION_ID` | `INTEGER` | Table partition identifier. |
| `INDEX_PARTITION_ID` | `INTEGER` | Index partition identifier. |
| `INDEX_PARTITION_NAME` | `VARCHAR(128)` | Index partition name. |
| `PARTITION_MIN_VALUE` | `VARCHAR(4000)` | Partition minimum value. |
| `PARTITION_MAX_VALUE` | `VARCHAR(4000)` | Partition maximum value. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

#### 4.5.4. SYS_INDEX_RELATED_

This meta table contains information about the stored functions on which the function-based indexes are based.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `RELATED_USER_ID` | `INTEGER` | Related user identifier. |
| `RELATED_PROC_NAME` | `VARCHAR(128)` | Related procedure name. |

#### 4.5.5. SYS_PART_INDICES_

This is the meta table for managing partitioned indexes. It contains information about partitioned indexes for which IS_PARTITIONED in SYS_INDICES_ is set to ‘T’.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `PARTITION_TYPE` | `INTEGER` | Partition type. |
| `IS_LOCAL_UNIQUE` | `CHAR(1)` | Local uniqueness flag. |

#### 4.5.6. SYS_CONSTRAINTS_

This meta table contains information about table constraints.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `CONSTRAINT_ID` | `INTEGER` | Constraint identifier. |
| `CONSTRAINT_NAME` | `VARCHAR(128)` | Constraint name. |
| `CONSTRAINT_TYPE` | `INTEGER` | Constraint type. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `COLUMN_CNT` | `INTEGER` | Number of columns. |
| `REFERENCED_TABLE_ID` | `INTEGER` | Referenced table identifier. |
| `REFERENCED_INDEX_ID` | `INTEGER` | Referenced index identifier. |
| `DELETE_RULE` | `INTEGER` | Delete rule. |
| `CHECK_CONDITION` | `VARCHAR(4000)` | Check condition. |
| `VALIDATED` | `CHAR(1)` | Constraint validation flag. |

#### 4.5.7. SYS_CONSTRAINT_COLUMNS_

This meta table contains information about columns related to all constraints defined in user tables.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `CONSTRAINT_ID` | `INTEGER` | Constraint identifier. |
| `CONSTRAINT_COL_ORDER` | `INTEGER` | Constraint COL order. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |

#### 4.5.8. SYS_CONSTRAINT_RELATED_

This meta table contains information about the stored functions referenced by the constraints.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `CONSTRAINT_ID` | `INTEGER` | Constraint identifier. |
| `RELATED_USER_ID` | `INTEGER` | Related user identifier. |
| `RELATED_PROC_NAME` | `VARCHAR(128)` | Related procedure name. |

### 4.6. Views

#### 4.6.1. SYS_VIEWS_

Basic information about views is stored in the SYS_TABLES_ meta table. This meta table contains additional information about views.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `VIEW_ID` | `INTEGER` | View identifier. |
| `STATUS` | `INTEGER` | View state. |
| `READ_ONLY` | `CHAR(1)` | Read-only flag. |

#### 4.6.2. SYS_VIEW_PARSE_

This meta table contains the text of view creation statements.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `VIEW_ID` | `INTEGER` | View identifier. |
| `SEQ_NO` | `INTEGER` | Sequence number. |
| `PARSE` | `VARCHAR(100)` | Parse text. |

#### 4.6.3. SYS_VIEW_RELATED_

This meta table contains information about objects accessed by user-defined views.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `VIEW_ID` | `INTEGER` | View identifier. |
| `RELATED_USER_ID` | `INTEGER` | Related user identifier. |
| `RELATED_OBJECT_NAME` | `VARCHAR(128)` | Related object name. |
| `RELATED_OBJECT_TYPE` | `INTEGER` | Related object type. |

#### 4.6.4. SYS_MATERIALIZED_VIEWS_

This is a meta table that contains information about materialized views.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `MVIEW_ID` | `INTEGER` | Materialized view identifier. |
| `MVIEW_NAME` | `VARCHAR(128)` | Materialized view name. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `VIEW_ID` | `INTEGER` | View identifier. |
| `REFRESH_TYPE` | `CHAR(1)` | Refresh type. |
| `REFRESH_TIME` | `CHAR(1)` | Refresh time. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |
| `LAST_REFRESH_TIME` | `DATE` | Last refresh time. |

### 4.7. PSM, jobs and triggers

#### 4.7.1. SYS_PROCEDURES_

This table is for storing information about stored procedures and stored functions, such as the stored procedure name, return type, number of parameters, whether it can be executed, etc.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `PROC_OID` | `BIGINT` | Procedure OID. |
| `PROC_NAME` | `VARCHAR(128)` | Procedure name. |
| `OBJECT_TYPE` | `INTEGER` | Object type. |
| `STATUS` | `INTEGER` | Procedure state. |
| `PARA_NUM` | `INTEGER` | Number of parameters. |
| `RETURN_DATA_TYPE` | `INTEGER` | Return data type. |
| `RETURN_LANG_ID` | `INTEGER` | Return value language identifier. |
| `RETURN_SIZE` | `INTEGER` | Return size. |
| `RETURN_PRECISION` | `INTEGER` | Return precision. |
| `RETURN_SCALE` | `INTEGER` | Return scale. |
| `PARSE_NO` | `INTEGER` | Parse text number. |
| `PARSE_LEN` | `INTEGER` | Parse text length. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |
| `AUTHID` | `INTEGER` | Privilege-check mode. |

#### 4.7.2. SYS_PROC_PARAS_

This meta table contains information about the parameters of stored procedures and stored functions.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `PROC_OID` | `BIGINT` | Procedure OID. |
| `PARA_NAME` | `VARCHAR(128)` | PARA name. |
| `PARA_ORDER` | `INTEGER` | PARA order. |
| `INOUT_TYPE` | `INTEGER` | Parameter direction type. |
| `DATA_TYPE` | `INTEGER` | Data type. |
| `LANG_ID` | `INTEGER` | Language identifier. |
| `SIZE` | `INTEGER` | Size. |
| `PRECISION` | `INTEGER` | Precision. |
| `SCALE` | `INTEGER` | Scale. |
| `DEFAULT_VAL` | `VARCHAR(4000)` | Default value. |

#### 4.7.3. SYS_PROC_PARSE_

This meta table contains the text constituting user-defined stored procedures and stored functions.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `PROC_OID` | `BIGINT` | Procedure OID. |
| `SEQ_NO` | `INTEGER` | Sequence number. |
| `PARSE` | `VARCHAR(100)` | Parse text. |

#### 4.7.4. SYS_PROC_RELATED_

This table contains information about tables, sequences, stored procedures, stored functions, and views accessed by a stored procedure or stored function.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `PROC_OID` | `BIGINT` | Procedure OID. |
| `RELATED_USER_ID` | `INTEGER` | Related user identifier. |
| `RELATED_OBJECT_NAME` | `VARCHAR(128)` | Related object name. |
| `RELATED_OBJECT_TYPE` | `INTEGER` | Related object type. |

#### 4.7.5. SYS_PACKAGES_

This meta table shows information about packages.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `PACKAGE_OID` | `BIGINT` | Package OID. |
| `PACKAGE_NAME` | `VARCHAR(128)` | Package name. |
| `PACKAGE_TYPE` | `INTEGER` | Package type. |
| `STATUS` | `INTEGER` | Package state. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |
| `AUTHID` | `INTEGER` | Privilege-check mode. |

#### 4.7.6. SYS_PACKAGE_PARAS_

This meta table contains information about subprogram(stored procedures and stored functions) parameters contained in packages.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `OBJECT_NAME` | `VARCHAR(128)` | Object name. |
| `PACKAGE_NAME` | `VARCHAR(128)` | Package name. |
| `PACKAGE_OID` | `BIGINT` | Package OID. |
| `SUB_ID` | `INTEGER` | Subordinate identifier. |
| `SUB_TYPE` | `INTEGER` | Subordinate type. |
| `PARA_NAME` | `VARCHAR(128)` | PARA name. |
| `PARA_ORDER` | `INTEGER` | PARA order. |
| `INOUT_TYPE` | `INTEGER` | Parameter direction type. |
| `DATA_TYPE` | `INTEGER` | Data type. |
| `LANG_ID` | `INTEGER` | Language identifier. |
| `SIZE` | `INTEGER` | Size. |
| `PRECISION` | `INTEGER` | Precision. |
| `SCALE` | `INTEGER` | Scale. |
| `DEFAULT_VAL` | `VARCHAR(4000)` | Default value. |

#### 4.7.7. SYS_PACKAGE_PARSE_

This meta table contains the statement text of user-defined packages.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `PACKAGE_OID` | `BIGINT` | Package OID. |
| `PACKAGE_TYPE` | `INTEGER` | Package type. |
| `SEQ_NO` | `INTEGER` | Sequence number. |
| `PARSE` | `VARCHAR(100)` | Parse text. |

#### 4.7.8. SYS_PACKAGE_RELATED_

This meta table contains information about tables, sequences, stored procedures, stored functions or views that are accessed by stored procedures and stored functions inside the package.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `PACKAGE_OID` | `BIGINT` | Package OID. |
| `RELATED_USER_ID` | `INTEGER` | Related user identifier. |
| `RELATED_OBJECT_NAME` | `VARCHAR(128)` | Related object name. |
| `RELATED_OBJECT_TYPE` | `INTEGER` | Related object type. |

#### 4.7.9. SYS_JOBS_

This meta table stores information about job objects.

| Column | Type | Description |
|---|---|---|
| `JOB_ID` | `INTEGER` | Job identifier. |
| `JOB_NAME` | `VARCHAR(128)` | Job name. |
| `EXEC_QUERY` | `VARCHAR(1000)` | Executed query text. |
| `START_TIME` | `DATE` | Start time. |
| `END_TIME` | `DATE` | End time. |
| `INTERVAL` | `INTEGER` | Interval. |
| `INTERVAL_TYPE` | `CHAR(2)` | Interval type. |
| `STATE` | `INTEGER` | Job state. |
| `LAST_EXEC_TIME` | `DATE` | Last execute time. |
| `EXEC_COUNT` | `INTEGER` | Execution count. |
| `ERROR_CODE` | `CHAR(7)` | Error code. |
| `IS_ENABLE` | `CHAR(1)` | Enabled flag. |
| `COMMENT` | `VARCHAR(4000)` | Comment. |

#### 4.7.10. SYS_TRIGGERS_

This meta table contains default information about triggers.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `TRIGGER_OID` | `BIGINT` | Trigger OID. |
| `TRIGGER_NAME` | `VARCHAR(128)` | Trigger name. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `IS_ENABLE` | `INTEGER` | Enabled flag. |
| `EVENT_TIME` | `INTEGER` | Event time. |
| `EVENT_TYPE` | `INTEGER` | Event type. |
| `UPDATE_COLUMN_CNT` | `INTEGER` | Number of update columns. |
| `GRANULARITY` | `INTEGER` | Granularity. |
| `REF_ROW_CNT` | `INTEGER` | Number of REF rows. |
| `SUBSTRING_CNT` | `INTEGER` | Number of substrings. |
| `STRING_LENGTH` | `INTEGER` | String length. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

#### 4.7.11. SYS_TRIGGER_DML_TABLES_

This meta table contains information about tables referenced by triggers.

| Column | Type | Description |
|---|---|---|
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `TRIGGER_OID` | `BIGINT` | Trigger OID. |
| `DML_TABLE_ID` | `INTEGER` | DML table identifier. |
| `STMT_TYPE` | `INTEGER` | Statement type. |

#### 4.7.12. SYS_TRIGGER_STRINGS_

This is the meta table in which the trigger statements are saved.

| Column | Type | Description |
|---|---|---|
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `TRIGGER_OID` | `BIGINT` | Trigger OID. |
| `SEQNO` | `INTEGER` | Sequence number. |
| `SUBSTRING` | `VARCHAR(100)` | Substring. |

#### 4.7.13. SYS_TRIGGER_UPDATE_COLUMNS_

This meta table contains information about columns that cause triggers to fire when updated.

| Column | Type | Description |
|---|---|---|
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `TRIGGER_OID` | `BIGINT` | Trigger OID. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |

#### 4.7.14. SYS_LIBRARIES_

This is the meta table that contains information about external library objects.

| Column | Type | Description |
|---|---|---|
| `LIBRARY_ID` | `BIGINT` | Library identifier. |
| `USER_ID` | `INTEGER` | User identifier. |
| `LIBRARY_NAME` | `VARCHAR(128)` | Library name. |
| `FILE_SPEC` | `VARCHAR(4000)` | File specification. |
| `DYNAMIC` | `VARCHAR(1)` | Dynamic. |
| `STATUS` | `VARCHAR(7)` | Library state. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

#### 4.7.15. SYS_DIRECTORIES_

This table contains information about directories that are used when files are managed using stored procedures.

| Column | Type | Description |
|---|---|---|
| `DIRECTORY_ID` | `BIGINT` | Directory identifier. |
| `USER_ID` | `INTEGER` | User identifier. |
| `DIRECTORY_NAME` | `VARCHAR(128)` | Directory name. |
| `DIRECTORY_PATH` | `VARCHAR(4000)` | Directory path. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

### 4.8. Synonyms and directories

#### 4.8.1. SYS_SYNONYMS_

This is the table for storing information about synonyms, which provide alias functions for database objects.

| Column | Type | Description |
|---|---|---|
| `SYNONYM_OWNER_ID` | `INTEGER` | Synonym owner identifier. |
| `SYNONYM_NAME` | `VARCHAR(128)` | Synonym name. |
| `OBJECT_OWNER_NAME` | `VARCHAR(128)` | Object owner name. |
| `OBJECT_NAME` | `VARCHAR(128)` | Object name. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

### 4.9. Replication and DB Link

#### 4.9.1. SYS_REPLICATIONS_

This meta table contains information related to replication.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `LAST_USED_HOST_NO` | `INTEGER` | Last used host number. |
| `HOST_COUNT` | `INTEGER` | Number of hosts. |
| `IS_STARTED` | `INTEGER` | Started flag. |
| `XSN` | `BIGINT` | XSN. |
| `ITEM_COUNT` | `INTEGER` | Number of items. |
| `CONFLICT_RESOLUTION` | `INTEGER` | Conflict resolution. |
| `REPL_MODE` | `INTEGER` | Replication mode. |
| `ROLE` | `INTEGER` | Role. |
| `OPTIONS` | `INTEGER` | Options. |
| `INVALID_RECOVERY` | `INTEGER` | Invalid recovery. |
| `REMOTE_FAULT_DETECT_TIME` | `DATE` | Remote fault detection time. |
| `GIVE_UP_TIME` | `DATE` | Give UP time. |
| `GIVE_UP_XSN` | `BIGINT` | Give UP XSN. |
| `PARALLEL_APPLIER_COUNT` | `INTEGER` | Number of parallel appliers. |
| `APPLIER_INIT_BUFFER_SIZE` | `BIGINT` | Applier initial buffer size. |
| `REMOTE_XSN` | `BIGINT` | Remote XSN. |
| `PEER_REPLICATION_NAME` | `VARCHAR(40)` | Peer replication name. |
| `REMOTE_LAST_DDL_XSN` | `BIGINT` | Remote last DDL XSN. |
| `CURRENT_READ_XLOGFILE_NO` | `INTEGER` | Current read transaction log file number. |
| `CURRENT_READ_XLOGFILE_OFFSET` | `INTEGER` | Current read transaction log file offset. |

#### 4.9.2. SYS_REPL_HOSTS_

This meta table contains information related to remote servers defined in replication objects.

| Column | Type | Description |
|---|---|---|
| `HOST_NO` | `INTEGER` | Host number. |
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `HOST_IP` | `VARCHAR(64)` | Host IP address. |
| `PORT_NO` | `INTEGER` | Port number. |
| `CONN_TYPE` | `VARCHAR(20)` | Connection type. |
| `IB_LATENCY` | `VARCHAR(10)` | IB latency. |

#### 4.9.3. SYS_REPL_ITEMS_

This meta table contains information about replication target tables.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `LOCAL_USER_NAME` | `VARCHAR(128)` | Local user name. |
| `LOCAL_TABLE_NAME` | `VARCHAR(128)` | Local table name. |
| `LOCAL_PARTITION_NAME` | `VARCHAR(128)` | Local partition name. |
| `REMOTE_USER_NAME` | `VARCHAR(128)` | Remote user name. |
| `REMOTE_TABLE_NAME` | `VARCHAR(128)` | Remote table name. |
| `REMOTE_PARTITION_NAME` | `VARCHAR(128)` | Remote partition name. |
| `IS_PARTITION` | `CHAR(1)` | Partition flag. |
| `INVALID_MAX_SN` | `BIGINT` | Invalid maximum sequence number. |
| `CONDITION` | `VARCHAR(1000)` | Condition. |
| `REPLICATION_UNIT` | `CHAR(1)` | Replication unit. |
| `IS_CONDITION_SYNCED` | `INTEGER` | Condition-synchronized flag. |

#### 4.9.4. SYS_REPL_OFFLINE_DIR_

This meta table stores log directory information related to the offline replication option.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `LFG_ID` | `INTEGER` | LFG identifier. |
| `PATH` | `VARCHAR(512)` | Path. |

#### 4.9.5. SYS_REPL_OLD_CHECKS_

This meta table is for storing information about replication target columns that is being replicated by replication sender thread and has CHECK constraints.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `CONSTRAINT_ID` | `INTEGER` | Constraint identifier. |
| `CHECK_NAME` | `VARCHAR(40)` | Check name. |
| `CONDITION` | `VARCHAR(4000)` | Condition. |

#### 4.9.6. SYS_REPL_OLD_CHECK_COLUMNS_

This meta table is for storing information about CHECK constraints on replication target column that replication sender thread is currently processing.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `CONSTRAINT_ID` | `INTEGER` | Constraint identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |

#### 4.9.7. SYS_REPL_OLD_COLUMNS_

This meta table is for storing information about columns that are currently replicated by the replication Sender thread.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `COLUMN_NAME` | `VARCHAR(128)` | Column name. |
| `MT_DATATYPE_ID` | `INTEGER` | MT data type identifier. |
| `MT_LANGUAGE_ID` | `INTEGER` | MT language identifier. |
| `MT_FLAG` | `INTEGER` | MT flag. |
| `MT_PRECISION` | `INTEGER` | MT precision. |
| `MT_SCALE` | `INTEGER` | MT scale. |
| `MT_ENCRYPT_PRECISION` | `INTEGER` | MT encryption precision. |
| `MT_POLICY_NAME` | `VARCHAR(16)` | MT policy name. |
| `MT_SRID` | `INTEGER` | MT SRID. |
| `SM_ID` | `INTEGER` | SM identifier. |
| `SM_FLAG` | `INTEGER` | SM flag. |
| `SM_OFFSET` | `INTEGER` | SM offset. |
| `SM_VARORDER` | `INTEGER` | SM variable order. |
| `SM_SIZE` | `INTEGER` | SM size. |
| `SM_DIC_TABLE_OID` | `BIGINT` | SM dictionary table OID. |
| `SM_COL_SPACE` | `INTEGER` | SM COL space. |
| `QP_FLAG` | `INTEGER` | QP flag. |
| `DEFAULT_VAL` | `VARCHAR(4000)` | Default value. |

#### 4.9.8. SYS_REPL_OLD_INDEX_COLUMNS_

This meta table is for storing information about columns currently being replicated by the replication Sender thread.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `KEY_COLUMN_ID` | `INTEGER` | Key column identifier. |
| `KEY_COLUMN_FLAG` | `INTEGER` | Key column flag. |
| `COMPOSITE_ORDER` | `INTEGER` | Composite order. |

#### 4.9.9. SYS_REPL_OLD_INDICES_

This meta table contains information about indexes currently being replicated by the replication Sender thread.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `TYPE_ID` | `INTEGER` | TYPE identifier. |
| `IS_UNIQUE` | `CHAR(1)` | Uniqueness flag. |
| `IS_LOCAL_UNIQUE` | `CHAR(1)` | Local uniqueness flag. |
| `IS_RANGE` | `CHAR(1)` | Range-partition flag. |

#### 4.9.10. SYS_REPL_OLD_ITEMS_

This meta table contains information about tables currently being replicated by the replication Sender thread.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `PARTITION_NAME` | `VARCHAR(128)` | Partition name. |
| `PRIMARY_KEY_INDEX_ID` | `INTEGER` | Primary key index identifier. |
| `REMOTE_USER_NAME` | `VARCHAR(128)` | Remote user name. |
| `REMOTE_TABLE_NAME` | `VARCHAR(128)` | Remote table name. |
| `REMOTE_PARTITION_NAME` | `VARCHAR(128)` | Remote partition name. |
| `PARTITION_ORDER` | `INTEGER` | Partition order. |
| `PARTITION_MIN_VALUE` | `VARCHAR(4000)` | Partition minimum value. |
| `PARTITION_MAX_VALUE` | `VARCHAR(4000)` | Partition maximum value. |
| `INVALID_MAX_SN` | `BIGINT` | Invalid maximum sequence number. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `TABLE_PARTITION_TYPE` | `INTEGER` | Table partition type. |
| `IS_PARTITION` | `CHAR(1)` | Partition flag. |
| `REPLICATION_UNIT` | `CHAR(1)` | Replication unit. |
| `TBS_TYPE` | `INTEGER` | Tablespace type. |
| `PARTITION_METHOD` | `INTEGER` | Partition method. |
| `PARTITION_COUNT` | `INTEGER` | Number of partitions. |

#### 4.9.11. SYS_REPL_TABLE_OID_IN_USE_

This meta table is for managing information about TABLE OID of tables included in DDL log but not yet replicated.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `OLD_TABLE_OID` | `BIGINT` | Old table OID. |
| `TABLE_OID` | `BIGINT` | Table OID. |

#### 4.9.12. SYS_REPL_RECOVERY_INFOS_

This is the meta table in which log information is written for use in recovery of the remote server.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `MASTER_BEGIN_SN` | `BIGINT` | Master begin sequence number. |
| `MASTER_COMMIT_SN` | `BIGINT` | Master commit sequence number. |
| `REPLICATED_BEGIN_SN` | `BIGINT` | Replicated begin sequence number. |
| `REPLICATED_COMMIT_SN` | `BIGINT` | Replicated commit sequence number. |

#### 4.9.13. SYS_DATABASE_LINKS_

This meta table is for storing Database Link information.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `LINK_ID` | `INTEGER` | Link identifier. |
| `LINK_OID` | `BIGINT` | Link OID. |
| `LINK_NAME` | `VARCHAR(40)` | Database Link name. |
| `USER_MODE` | `INTEGER` | User mode. |
| `REMOTE_USER_ID` | `VARCHAR(128)` | Remote user identifier. |
| `REMOTE_USER_PWD` | `BYTE(40)` | Remote user password. |
| `LINK_TYPE` | `INTEGER` | Link type. |
| `TARGET_NAME` | `VARCHAR(40)` | Target name. |
| `CREATED` | `DATE` | Creation time. |
| `LAST_DDL_TIME` | `DATE` | Time of the last schema change. |

### 4.10. Audit, security and XA

#### 4.10.1. SYS_AUDIT_

This meta table stores information about the operation status of the audit.

| Column | Type | Description |
|---|---|---|
| `IS_STARTED` | `INTEGER` | Started flag. |
| `START_TIME` | `DATE` | Start time. |
| `STOP_TIME` | `DATE` | Stop time. |
| `RELOAD_TIME` | `DATE` | Reload time. |

#### 4.10.2. SYS_AUDIT_OPTS_

This meta view shows auditing conditions; its base table is the SYS_AUDIT_ALL_OPTS_ meta table. Each operation column contains two flags separated by `/`: successful and failed execution.

| Column | Type | Description |
|---|---|---|
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `OBJECT_NAME` | `VARCHAR(128)` | Object name. |
| `OBJECT_TYPE` | `VARCHAR(40)` | Object type. |
| `SELECT_OP` | `CHAR(3)` | Select operation. |
| `INSERT_OP` | `CHAR(3)` | Insert operation. |
| `UPDATE_OP` | `CHAR(3)` | Update operation. |
| `DELETE_OP` | `CHAR(3)` | Delete operation. |
| `MOVE_OP` | `CHAR(3)` | Move operation. |
| `MERGE_OP` | `CHAR(3)` | Merge operation. |
| `ENQUEUE_OP` | `CHAR(3)` | Enqueue operation. |
| `DEQUEUE_OP` | `CHAR(3)` | Dequeue operation. |
| `LOCK_TABLE_OP` | `CHAR(3)` | Lock table operation. |
| `EXECUTE_OP` | `CHAR(3)` | Execute operation. |
| `COMMIT_OP` | `CHAR(3)` | Commit operation. |
| `ROLLBACK_OP` | `CHAR(3)` | Rollback operation. |
| `SAVEPOINT_OP` | `CHAR(3)` | Savepoint operation. |
| `CONNECT_OP` | `CHAR(3)` | Connect operation. |
| `DISCONNECT_OP` | `CHAR(3)` | Disconnect operation. |
| `ALTER_SESSION_OP` | `CHAR(3)` | Alter session operation. |
| `ALTER_SYSTEM_OP` | `CHAR(3)` | Alter system operation. |
| `DDL_OP` | `CHAR(3)` | DDL operation. |

#### 4.10.3. SYS_ENCRYPTED_COLUMNS_

This is the meta table for managing additional security information based on the security settings for individual columns.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `ENCRYPT_PRECISION` | `INTEGER` | Encryption precision. |
| `POLICY_NAME` | `VARCHAR(16)` | Policy name. |
| `POLICY_CODE` | `VARCHAR(128)` | Policy code. |

#### 4.10.4. SYS_SECURITY_

This table contains information about the state of the security module.

| Column | Type | Description |
|---|---|---|
| `MODULE_NAME` | `VARCHAR(24)` | Module name. |
| `MODULE_VERSION` | `VARCHAR(40)` | Module version. |
| `ECC_POLICY_NAME` | `VARCHAR(16)` | ECC policy name. |
| `ECC_POLICY_CODE` | `VARCHAR(64)` | ECC policy code. |

#### 4.10.5. SYS_XA_HEURISTIC_TRANS_

This is a meta table that contains identifiers and information about the status of the database’s global transactions.

| Column | Type | Description |
|---|---|---|
| `FORMAT_ID` | `BIGINT` | Format identifier. |
| `GLOBAL_TX_ID` | `VARCHAR(128)` | Global transaction identifier. |
| `BRANCH_QUALIFIER` | `VARCHAR(128)` | Branch qualifier. |
| `STATUS` | `INTEGER` | XA heuristic transaction state. |
| `OCCUR_TIME` | `DATE` | Occurrence time. |

### 4.11. Spatial data

#### 4.11.1. SYS_GEOMETRIES_

This is a meta table that contains information about tables that have GEOMETRY columns.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `TABLE_ID` | `INTEGER` | Table identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `COORD_DIMENSION` | `INTEGER` | Coordinate dimension. |
| `SRID` | `INTEGER` | Spatial reference identifier. |

#### 4.11.2. SYS_GEOMETRY_COLUMNS_

This meta view is used to manage and specify SRID in the GEOMETRY column. The synonym of this meta view is `GEOMETRY_COLUMNS`.

| Column | Type | Description |
|---|---|---|
| `F_TABLE_SCHEMA` | `VARCHAR(128)` | F table schema. |
| `F_TABLE_NAME` | `VARCHAR(128)` | F table name. |
| `F_GEOMETRY_COLUMN` | `VARCHAR(128)` | F geometry column. |
| `COORD_DIMENSION` | `INTEGER` | Coordinate dimension. |
| `SRID` | `INTEGER` | Spatial reference identifier. |

#### 4.11.3. USER_SRS_

This meta table is used to manage information about SRID and the SRS according to it. The synonym of this meta table is SPATIAL_REF_SYS. To add SRS meta data to SPATIAL_REF_SYS table and to delete from it, ADD_SPATIAL_REF_SYS and DELETE_SPATIAL_REF_SYS procedures in SYS_SPATIAL package should be used. It is recommended to set SRID and AUTH_SRID's value the same when adding the meta data. For more information, please refer to Spatial Manual.

| Column | Type | Description |
|---|---|---|
| `SRID` | `INTEGER` | Spatial reference identifier. |
| `AUTH_NAME` | `VARCHAR(256)` | Spatial reference name. |
| `AUTH_SRID` | `INTEGER` | Source spatial reference identifier. |
| `SRTEXT` | `VARCHAR(2048)` | SR text. |
| `PROJ4TEXT` | `VARCHAR(2048)` | PROJ.4 parameter text. |

### 4.12. Internal objects

The `SYSTEM_` schema contains service tables and sequences that are not described in other sections of this document. Their columns or purpose are listed below.

#### 4.12.1. SYS_AUDIT_ALL_OPTS_

This meta table stores audit conditions for users and objects. Each operation has separate flags for auditing successful and failed execution.

| Column | Type | Description |
|---|---|---|
| `USER_ID` | `INTEGER` | User identifier. |
| `OBJECT_NAME` | `VARCHAR(128)` | Object name; `NULL` means the condition applies to all user objects. |
| `SELECT_SUCCESS` | `CHAR(1)` | Flag for auditing successful SELECT operations. |
| `SELECT_FAILURE` | `CHAR(1)` | Flag for auditing failed SELECT operations. |
| `INSERT_SUCCESS` | `CHAR(1)` | Flag for auditing successful INSERT operations. |
| `INSERT_FAILURE` | `CHAR(1)` | Flag for auditing failed INSERT operations. |
| `UPDATE_SUCCESS` | `CHAR(1)` | Flag for auditing successful UPDATE operations. |
| `UPDATE_FAILURE` | `CHAR(1)` | Flag for auditing failed UPDATE operations. |
| `DELETE_SUCCESS` | `CHAR(1)` | Flag for auditing successful DELETE operations. |
| `DELETE_FAILURE` | `CHAR(1)` | Flag for auditing failed DELETE operations. |
| `MOVE_SUCCESS` | `CHAR(1)` | Flag for auditing successful MOVE operations. |
| `MOVE_FAILURE` | `CHAR(1)` | Flag for auditing failed MOVE operations. |
| `MERGE_SUCCESS` | `CHAR(1)` | Flag for auditing successful MERGE operations. |
| `MERGE_FAILURE` | `CHAR(1)` | Flag for auditing failed MERGE operations. |
| `ENQUEUE_SUCCESS` | `CHAR(1)` | Flag for auditing successful ENQUEUE operations. |
| `ENQUEUE_FAILURE` | `CHAR(1)` | Flag for auditing failed ENQUEUE operations. |
| `DEQUEUE_SUCCESS` | `CHAR(1)` | Flag for auditing successful DEQUEUE operations. |
| `DEQUEUE_FAILURE` | `CHAR(1)` | Flag for auditing failed DEQUEUE operations. |
| `LOCK_SUCCESS` | `CHAR(1)` | Flag for auditing successful LOCK operations. |
| `LOCK_FAILURE` | `CHAR(1)` | Flag for auditing failed LOCK operations. |
| `EXECUTE_SUCCESS` | `CHAR(1)` | Flag for auditing successful EXECUTE operations. |
| `EXECUTE_FAILURE` | `CHAR(1)` | Flag for auditing failed EXECUTE operations. |
| `COMMIT_SUCCESS` | `CHAR(1)` | Flag for auditing successful COMMIT operations. |
| `COMMIT_FAILURE` | `CHAR(1)` | Flag for auditing failed COMMIT operations. |
| `ROLLBACK_SUCCESS` | `CHAR(1)` | Flag for auditing successful ROLLBACK operations. |
| `ROLLBACK_FAILURE` | `CHAR(1)` | Flag for auditing failed ROLLBACK operations. |
| `SAVEPOINT_SUCCESS` | `CHAR(1)` | Flag for auditing successful SAVEPOINT operations. |
| `SAVEPOINT_FAILURE` | `CHAR(1)` | Flag for auditing failed SAVEPOINT operations. |
| `CONNECT_SUCCESS` | `CHAR(1)` | Flag for auditing successful CONNECT operations. |
| `CONNECT_FAILURE` | `CHAR(1)` | Flag for auditing failed CONNECT operations. |
| `DISCONNECT_SUCCESS` | `CHAR(1)` | Flag for auditing successful DISCONNECT operations. |
| `DISCONNECT_FAILURE` | `CHAR(1)` | Flag for auditing failed DISCONNECT operations. |
| `ALTER_SESSION_SUCCESS` | `CHAR(1)` | Flag for auditing successful ALTER SESSION operations. |
| `ALTER_SESSION_FAILURE` | `CHAR(1)` | Flag for auditing failed ALTER SESSION operations. |
| `ALTER_SYSTEM_SUCCESS` | `CHAR(1)` | Flag for auditing successful ALTER SYSTEM operations. |
| `ALTER_SYSTEM_FAILURE` | `CHAR(1)` | Flag for auditing failed ALTER SYSTEM operations. |
| `DDL_SUCCESS` | `CHAR(1)` | Flag for auditing successful DDL operations. |
| `DDL_FAILURE` | `CHAR(1)` | Flag for auditing failed DDL operations. |
| `CREATED` | `DATE` | Date the condition was created. |
| `LAST_DDL_TIME` | `DATE` | Date the condition was last changed. |

#### 4.12.2. SYS_DN_USERS_

This meta table maps user certificates to database accounts and defines the validity period.

| Column | Type | Description |
|---|---|---|
| `USER_DN` | `VARCHAR(2048)` | Distinguished name (DN) from the user certificate. |
| `USER_AID` | `VARCHAR(2048)` | User authentication identifier (AID). |
| `USER_NAME` | `VARCHAR(128)` | Database user name. |
| `REGISTERED` | `DATE` | Registration date. |
| `START_PERIOD` | `DATE` | Start of the validity period. |
| `END_PERIOD` | `DATE` | End of the validity period. |

#### 4.12.3. SYS_DUMMY_

Service table with a single row and a placeholder value. Used by internal queries that need a row source.

| Column | Type | Description |
|---|---|---|
| `DUMMY` | `VARCHAR(1)` | Placeholder value. |

#### 4.12.4. SYS_REPL_ITEMS_HISTORY_

This meta table stores the history of OID changes for tables and partitions involved in replication.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `USER_NAME` | `VARCHAR(128)` | Table user name. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `PARTITION_NAME` | `VARCHAR(128)` | Partition name. |
| `OLD_OID` | `BIGINT` | Table or partition OID before the change. |
| `NEW_OID` | `BIGINT` | Table or partition OID after the change. |

#### 4.12.5. SYS_REPL_ITEM_REPLACE_HISTORY_

This meta table stores the mapping between old and new OIDs of tables and partitions when they are replaced in replication.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `USER_NAME` | `VARCHAR(128)` | Table user name. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `PARTITION_NAME` | `VARCHAR(128)` | Partition name; an empty string for a non-partitioned table. |
| `OLD_OID` | `BIGINT` | OID before replacement. |
| `NEW_OID` | `BIGINT` | OID after replacement. |

#### 4.12.6. SYS_REPL_RECEIVER_

This meta table stores the state of the replication receiver: the last received XSN and the log read position.

| Column | Type | Description |
|---|---|---|
| `REPLICATION_NAME` | `VARCHAR(40)` | Replication name. |
| `REMOTE_XSN` | `BIGINT` | Last XSN received from the remote server. |
| `CURRENT_READ_XLOGFILE_NO` | `INTEGER` | Number of the log file being read by the receiver. |
| `CURRENT_READ_XLOGFILE_OFFSET` | `INTEGER` | Offset in the log file being read. |

`NEXT_*` sequences are not tables, have no columns, and are used by the DBMS to generate identifiers.

#### 4.12.7. NEXT_CONSTRAINT_ID

Internal sequence for constraint identifiers.

#### 4.12.8. NEXT_DATABASE_LINK_ID

Internal sequence for Database Link identifiers.

#### 4.12.9. NEXT_DICTIONARY_ID

Internal sequence for dictionary object identifiers.

#### 4.12.10. NEXT_DIRECTORY_ID

Internal sequence for directory identifiers.

#### 4.12.11. NEXT_INDEX_ID

Internal sequence for index identifiers.

#### 4.12.12. NEXT_INDEX_PARTITION_ID

Internal sequence for index partition identifiers.

#### 4.12.13. NEXT_JOB_ID

Internal sequence for job identifiers.

#### 4.12.14. NEXT_LIBRARY_ID

Internal sequence for external library identifiers.

#### 4.12.15. NEXT_MATERIALIZED_VIEW_ID

Internal sequence for materialized view identifiers.

#### 4.12.16. NEXT_REPL_HOST_NO

Internal sequence for replication host numbers.

#### 4.12.17. NEXT_TABLE_ID

Internal sequence for table identifiers.

#### 4.12.18. NEXT_TABLE_PARTITION_ID

Internal sequence for table partition identifiers.

#### 4.12.19. NEXT_USER_ID

Internal sequence for user identifiers.

## 4.13. Sharding meta tables (SYS_SHARD)

When sharding is enabled, the `SYS_SHARD` schema contains sharding cluster metadata: version, nodes, replica sets, object and range distribution, failover history, and rebuild state. These tables are maintained by the sharding subsystem and are not intended for direct modification by applications.

#### 4.13.1. SYS_SHARD.VERSION_

Sharding metadata version table.

| Column | Type | Description |
|---|---|---|
| `MAJOR_VER` | `INTEGER` | Major version. |
| `MINOR_VER` | `INTEGER` | Minor version. |
| `PATCH_VER` | `INTEGER` | Patch version. |

#### 4.13.2. SYS_SHARD.LOCAL_META_INFO_

Local sharding node settings: identifier, database name, addresses, ports, replication mode, and parallelism.

| Column | Type | Description |
|---|---|---|
| `SHARD_NODE_ID` | `INTEGER` | Sharding node identifier. |
| `SHARDED_DB_NAME` | `VARCHAR(40)` | Sharded database name. |
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `HOST_IP` | `VARCHAR(64)` | External IP address. |
| `PORT_NO` | `INTEGER` | External port. |
| `INTERNAL_HOST_IP` | `VARCHAR(64)` | Internal IP address. |
| `INTERNAL_PORT_NO` | `INTEGER` | Internal port. |
| `INTERNAL_REPLICATION_HOST_IP` | `VARCHAR(64)` | Internal replication IP address. |
| `INTERNAL_REPLICATION_PORT_NO` | `INTEGER` | Internal replication port. |
| `INTERNAL_CONN_TYPE` | `INTEGER` | Internal connection type. |
| `K_SAFETY` | `INTEGER` | K-safety level. |
| `REPLICATION_MODE` | `INTEGER` | Replication mode. |
| `PARALLEL_COUNT` | `INTEGER` | Number of internal replication parallel threads. |

#### 4.13.3. SYS_SHARD.GLOBAL_META_INFO_

Global sharding metadata version number.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Record identifier. |
| `SHARD_META_NUMBER` | `BIGINT` | Global sharding metadata number. |

#### 4.13.4. SYS_SHARD.NODES_

Sharding cluster nodes and their external and internal addresses.

| Column | Type | Description |
|---|---|---|
| `NODE_ID` | `INTEGER` | Node identifier. |
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `HOST_IP` | `VARCHAR(64)` | External IP address. |
| `PORT_NO` | `INTEGER` | External port. |
| `ALTERNATE_HOST_IP` | `VARCHAR(64)` | Alternate external IP address. |
| `ALTERNATE_PORT_NO` | `INTEGER` | Alternate external port. |
| `INTERNAL_HOST_IP` | `VARCHAR(64)` | Internal IP address. |
| `INTERNAL_PORT_NO` | `INTEGER` | Internal port. |
| `INTERNAL_ALTERNATE_HOST_IP` | `VARCHAR(64)` | Alternate internal IP address. |
| `INTERNAL_ALTERNATE_PORT_NO` | `INTEGER` | Alternate internal port. |
| `INTERNAL_CONN_TYPE` | `INTEGER` | Internal connection type. |
| `SMN` | `BIGINT` | Sharding metadata number. |

#### 4.13.5. SYS_SHARD.REPLICA_SETS_

Replica set membership and replication directions between nodes.

| Column | Type | Description |
|---|---|---|
| `REPLICA_SET_ID` | `INTEGER` | Replica set identifier. |
| `PRIMARY_NODE_NAME` | `VARCHAR(40)` | Primary node name. |
| `FIRST_BACKUP_NODE_NAME` | `VARCHAR(40)` | First backup node name. |
| `SECOND_BACKUP_NODE_NAME` | `VARCHAR(40)` | Second backup node name. |
| `STOP_FIRST_BACKUP_NODE_NAME` | `VARCHAR(40)` | Stopped first backup node name. |
| `STOP_SECOND_BACKUP_NODE_NAME` | `VARCHAR(40)` | Stopped second backup node name. |
| `FIRST_REPLICATION_NAME` | `VARCHAR(40)` | First replication name. |
| `FIRST_REPL_FROM_NODE_NAME` | `VARCHAR(40)` | Source node of the first replication. |
| `FIRST_REPL_TO_NODE_NAME` | `VARCHAR(40)` | Target node of the first replication. |
| `SECOND_REPLICATION_NAME` | `VARCHAR(40)` | Second replication name. |
| `SECOND_REPL_FROM_NODE_NAME` | `VARCHAR(40)` | Source node of the second replication. |
| `SECOND_REPL_TO_NODE_NAME` | `VARCHAR(40)` | Target node of the second replication. |
| `SMN` | `BIGINT` | Sharding metadata number. |

#### 4.13.6. SYS_SHARD.FAILOVER_HISTORY_

History of replica set changes during failover.

| Column | Type | Description |
|---|---|---|
| `REPLICA_SET_ID` | `INTEGER` | Replica set identifier. |
| `PRIMARY_NODE_NAME` | `VARCHAR(40)` | Primary node name. |
| `FIRST_BACKUP_NODE_NAME` | `VARCHAR(40)` | First backup node name. |
| `SECOND_BACKUP_NODE_NAME` | `VARCHAR(40)` | Second backup node name. |
| `STOP_FIRST_BACKUP_NODE_NAME` | `VARCHAR(40)` | Stopped first backup node name. |
| `STOP_SECOND_BACKUP_NODE_NAME` | `VARCHAR(40)` | Stopped second backup node name. |
| `FIRST_REPLICATION_NAME` | `VARCHAR(40)` | First replication name. |
| `FIRST_REPL_FROM_NODE_NAME` | `VARCHAR(40)` | Source node of the first replication. |
| `FIRST_REPL_TO_NODE_NAME` | `VARCHAR(40)` | Target node of the first replication. |
| `SECOND_REPLICATION_NAME` | `VARCHAR(40)` | Second replication name. |
| `SECOND_REPL_FROM_NODE_NAME` | `VARCHAR(40)` | Source node of the second replication. |
| `SECOND_REPL_TO_NODE_NAME` | `VARCHAR(40)` | Target node of the second replication. |
| `SMN` | `BIGINT` | Sharding metadata number. |

#### 4.13.7. SYS_SHARD.OBJECTS_

Distribution of sharded objects across shards, nodes, and partitions.

| Column | Type | Description |
|---|---|---|
| `SHARD_ID` | `INTEGER` | Shard identifier. |
| `USER_NAME` | `VARCHAR(128)` | Object owner name. |
| `OBJECT_NAME` | `VARCHAR(128)` | Object name. |
| `OBJECT_TYPE` | `CHAR(1)` | Object type. |
| `SPLIT_METHOD` | `CHAR(1)` | Split method. |
| `KEY_COLUMN_NAME` | `VARCHAR(128)` | Key column name. |
| `SUB_SPLIT_METHOD` | `CHAR(1)` | Sub-split method. |
| `SUB_KEY_COLUMN_NAME` | `VARCHAR(128)` | Sub-key column name. |
| `DEFAULT_NODE_ID` | `INTEGER` | Default node identifier. |
| `DEFAULT_PARTITION_NAME` | `VARCHAR(128)` | Default partition name. |
| `DEFAULT_PARTITION_REPLICA_SET_ID` | `INTEGER` | Default partition replica set identifier. |
| `SMN` | `BIGINT` | Sharding metadata number. |

#### 4.13.8. SYS_SHARD.RANGES_

Range boundaries and the nodes to which they are assigned.

| Column | Type | Description |
|---|---|---|
| `SHARD_ID` | `INTEGER` | Shard identifier. |
| `PARTITION_NAME` | `VARCHAR(128)` | Partition name. |
| `VALUE` | `VARCHAR(100)` | Range boundary. |
| `SUB_VALUE` | `VARCHAR(100)` | Sub-range boundary. |
| `NODE_ID` | `INTEGER` | Node identifier. |
| `SMN` | `BIGINT` | Sharding metadata number. |
| `REPLICA_SET_ID` | `INTEGER` | Replica set identifier. |

#### 4.13.9. SYS_SHARD.CLONES_

Placement of shard clones across nodes and replica sets.

| Column | Type | Description |
|---|---|---|
| `SHARD_ID` | `INTEGER` | Shard identifier. |
| `NODE_ID` | `INTEGER` | Node identifier. |
| `SMN` | `BIGINT` | Sharding metadata number. |
| `REPLICA_SET_ID` | `INTEGER` | Replica set identifier. |

#### 4.13.10. SYS_SHARD.SOLOS_

Placement of solo shards across nodes and replica sets.

| Column | Type | Description |
|---|---|---|
| `SHARD_ID` | `INTEGER` | Shard identifier. |
| `NODE_ID` | `INTEGER` | Node identifier. |
| `SMN` | `BIGINT` | Sharding metadata number. |
| `REPLICA_SET_ID` | `INTEGER` | Replica set identifier. |

#### 4.13.11. SYS_SHARD.REBUILD_STATE_

Sharded data rebuild state.

| Column | Type | Description |
|---|---|---|
| `VALUE` | `INTEGER` | Rebuild state. |

#### 4.13.12. SYS_SHARD.NEXT_NODE_ID

Internal sequence for sharding node identifiers.

#### 4.13.13. SYS_SHARD.NEXT_SHARD_ID

Internal sequence for shard identifiers.

## 5. Performance views (V$ and S$)

### 5.1. Structure and features

Performance views exist in memory and are generated when queried. `V$` views show instance state, and `S$` views show shard node state. They are read-only, and their columns can change between versions. Many `V$` views are built on internal `X$` fixed tables.

### 5.2. Usage

Read performance views with `SELECT` and inspect their structure with `DESC`. The list of views and their columns can be obtained with these queries:

```sql
SELECT NAME FROM V$TABLE ORDER BY NAME;
SELECT COLNAME FROM V$ALLCOLUMN WHERE TABLENAME = 'V$SESSION' ORDER BY COLNAME;
```

In iSQL, `SELECT * FROM V$TAB;` also lists the `V$` views; `S$` views are not included.

## 6. V$ view catalog

Objects are grouped by purpose.

### 6.1. Instance, version and parameters

#### 6.1.1. V$INSTANCE

This view displays information about an DBVM database, the amount of time it took to start up, and the amount of time that has elapsed since startup.

| Column | Type | Description |
|---|---|---|
| `STARTUP_PHASE` | `VARCHAR(13)` | Startup phase. |
| `STARTUP_TIME_SEC` | `BIGINT` | Startup time (seconds). |
| `WORKING_TIME_SEC` | `BIGINT` | Working time (seconds). |

#### 6.1.2. V$VERSION

This view displays information about the version of the database.

| Column | Type | Description |
|---|---|---|
| `PRODUCT_VERSION` | `VARCHAR(128)` | Product version. |
| `PKG_BUILD_PLATFORM_INFO` | `VARCHAR(128)` | Package build platform information. |
| `PRODUCT_TIME` | `VARCHAR(128)` | Product time. |
| `SM_VERSION` | `VARCHAR(128)` | SM version. |
| `META_VERSION` | `VARCHAR(128)` | Metadata version. |
| `PROTOCOL_VERSION` | `VARCHAR(128)` | Protocol version. |
| `REPL_PROTOCOL_VERSION` | `VARCHAR(128)` | Replication protocol version. |

#### 6.1.3. V$DATABASE

This view displays internal information about the memory database.

| Column | Type | Description |
|---|---|---|
| `DB_NAME` | `VARCHAR(128)` | Database name. |
| `PRODUCT_SIGNATURE` | `VARCHAR(512)` | Product signature. |
| `DB_SIGNATURE` | `VARCHAR(512)` | Database signature. |
| `VERSION_ID` | `INTEGER` | Version identifier. |
| `COMPILE_BIT` | `INTEGER` | Compile bit. |
| `ENDIAN` | `BIGINT` | Endianness. |
| `LOGFILE_SIZE` | `BIGINT` | Log file size. |
| `TX_TBL_SIZE` | `INTEGER` | Transaction table size. |
| `LAST_SYSTEM_SCN` | `VARCHAR(29)` | Last system SCN. |
| `INIT_SYSTEM_SCN` | `VARCHAR(29)` | Initial system SCN. |
| `DURABLE_SYSTEM_SCN` | `VARCHAR(29)` | Durable system SCN. |
| `MEM_MAX_DB_SIZE` | `VARCHAR(256)` | Memory maximum database size. |
| `MEM_ALLOC_PAGE_COUNT` | `BIGINT` | Number of memory allocated pages. |
| `MEM_FREE_PAGE_COUNT` | `BIGINT` | Number of memory free pages. |
| `MAX_ACCESS_FILE_SIZ` | `VARCHAR(12)` | Maximum access file size. |

#### 6.1.4. V$NLS_PARAMETERS

This view shows NLS (National Language Support)-related information for both the server and client for each session.

| Column | Type | Description |
|---|---|---|
| `SESSION_ID` | `BIGINT` | Session identifier. |
| `NLS_USE` | `VARCHAR(40)` | NLS use. |
| `NLS_CHARACTERSET` | `VARCHAR(40)` | NLS character set. |
| `NLS_NCHAR_CHARACTERSET` | `VARCHAR(40)` | NLS NCHAR character set. |
| `NLS_COMP` | `VARCHAR(7)` | NLS component. |
| `NLS_NCHAR_CONV_EXCP` | `VARCHAR(7)` | NLS NCHAR conversion exception. |
| `NLS_NCHAR_LITERAL_REPLACE` | `VARCHAR(7)` | NLS NCHAR literal replace. |

#### 6.1.5. V$NLS_TERRITORY

This view stores the names of territories available to be set for the database or the current session.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(40)` | NLS territory name. |

#### 6.1.6. V$TIME_ZONE_NAMES

This view displays region names, abbreviations and UTC offset values available to be set for the TIME_ZONE property.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(40)` | Time zone name. |
| `UTC_OFFSET` | `VARCHAR(6)` | UTC offset. |

#### 6.1.7. V$PROPERTY

This view displays information about all internally set DBVM properties.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(256)` | Property name. |
| `STOREDCOUNT` | `INTEGER` | Stored property value count. |
| `ATTR` | `BIGINT` | Property attribute. |
| `MIN` | `VARCHAR(256)` | Minimum property value. |
| `MAX` | `VARCHAR(256)` | Maximum property value. |
| `VALUE1` | `VARCHAR(256)` | Property value in slot 1. |
| `VALUE2` | `VARCHAR(256)` | Property value in slot 2. |
| `VALUE3` | `VARCHAR(256)` | Property value in slot 3. |
| `VALUE4` | `VARCHAR(256)` | Property value in slot 4. |
| `VALUE5` | `VARCHAR(256)` | Property value in slot 5. |
| `VALUE6` | `VARCHAR(256)` | Property value in slot 6. |
| `VALUE7` | `VARCHAR(256)` | Property value in slot 7. |
| `VALUE8` | `VARCHAR(256)` | Property value in slot 8. |

#### 6.1.8. V$RESERVED_WORDS

This view displays all the keywords supported by SQL statement.

| Column | Type | Description |
|---|---|---|
| `KEYWORD` | `VARCHAR(40)` | Reserved keyword. |
| `LENGTH` | `INTEGER` | Reserved keyword length. |
| `RESERVED_TYPE` | `INTEGER` | Reserved-word category. |

#### 6.1.9. V$DATATYPE

This view displays information about the data types supported by DBVM.

| Column | Type | Description |
|---|---|---|
| `TYPE_NAME` | `VARCHAR(40)` | TYPE name. |
| `DATA_TYPE` | `SMALLINT` | Data type. |
| `ODBC_DATA_TYPE` | `SMALLINT` | ODBC data type. |
| `COLUMN_SIZE` | `INTEGER` | Column size. |
| `LITERAL_PREFIX` | `VARCHAR(4)` | Literal prefix. |
| `LITERAL_SUFFIX` | `VARCHAR(4)` | Literal suffix. |
| `CREATE_PARAM` | `VARCHAR(20)` | Create parameter. |
| `NULLABLE` | `SMALLINT` | Nullable. |
| `CASE_SENSITIVE` | `SMALLINT` | Case-sensitivity flag. |
| `SEARCHABLE` | `SMALLINT` | Searchable. |
| `UNSIGNED_ATTRIBUTE` | `SMALLINT` | Unsigned attribute. |
| `FIXED_PREC_SCALE` | `SMALLINT` | Fixed PREC scale. |
| `AUTO_UNIQUE_VALUE` | `SMALLINT` | Automatic unique value. |
| `LOCAL_TYPE_NAME` | `VARCHAR(40)` | Local TYPE name. |
| `MINIMUM_SCALE` | `SMALLINT` | Minimum scale. |
| `MAXIMUM_SCALE` | `SMALLINT` | Maximum scale. |
| `SQL_DATA_TYPE` | `SMALLINT` | SQL data type. |
| `SQL_DATETIME_SUB` | `SMALLINT` | SQL date-time subtype. |
| `NUM_PREC_RADIX` | `INTEGER` | Number PREC radix. |
| `INTERVAL_PRECISION` | `SMALLINT` | Interval precision. |

#### 6.1.10. V$DB_PROTOCOL

This view shows information about DBVM communication protocols of all incoming packets.

| Column | Type | Description |
|---|---|---|
| `OP_NAME` | `VARCHAR(50)` | Operation name. |
| `OP_ID` | `INTEGER` | Operation identifier. |
| `COUNT` | `BIGINT` | Number of items. |

### 6.2. Sessions and service threads

#### 6.2.1. V$SESSION

This view displays information about a client session created in DBVM.

| Column | Type | Description |
|---|---|---|
| `ID` | `BIGINT` | Session identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `TASK_STATE` | `VARCHAR(11)` | Task state. |
| `COMM_NAME` | `VARCHAR(64)` | Communication name. |
| `XA_SESSION_FLAG` | `INTEGER` | XA session flag. |
| `XA_ASSOCIATE_FLAG` | `INTEGER` | XA associate flag. |
| `QUERY_TIME_LIMIT` | `BIGINT` | Query time limit. |
| `DDL_TIME_LIMIT` | `BIGINT` | DDL time limit. |
| `FETCH_TIME_LIMIT` | `BIGINT` | Fetch time limit. |
| `UTRANS_TIME_LIMIT` | `BIGINT` | UTRANS time limit. |
| `IDLE_TIME_LIMIT` | `BIGINT` | Idle time limit. |
| `IDLE_START_TIME` | `INTEGER` | Idle start time. |
| `ACTIVE_FLAG` | `INTEGER` | Active flag. |
| `OPENED_STMT_COUNT` | `INTEGER` | Number of open statements. |
| `CLIENT_PACKAGE_VERSION` | `VARCHAR(40)` | Client package version. |
| `CLIENT_PROTOCOL_VERSION` | `VARCHAR(40)` | Client protocol version. |
| `CLIENT_PID` | `BIGINT` | Client PID. |
| `CLIENT_TYPE` | `VARCHAR(40)` | Client type. |
| `CLIENT_APP_INFO` | `VARCHAR(128)` | Client application information. |
| `CLIENT_NLS` | `VARCHAR(40)` | Client NLS settings. |
| `DB_USERNAME` | `VARCHAR(128)` | Database user name. |
| `DB_USERID` | `INTEGER` | Database user identifier. |
| `DEFAULT_TBSID` | `BIGINT` | Default tablespace identifier. |
| `DEFAULT_TEMP_TBSID` | `BIGINT` | Default temporary tablespace identifier. |
| `SYSDBA_FLAG` | `INTEGER` | SYSDBA flag. |
| `AUTOCOMMIT_FLAG` | `INTEGER` | Autocommit flag. |
| `SESSION_STATE` | `VARCHAR(13)` | Session state. |
| `ISOLATION_LEVEL` | `INTEGER` | Isolation level. |
| `REPLICATION_MODE` | `INTEGER` | Replication mode. |
| `TRANSACTION_MODE` | `INTEGER` | Transaction mode. |
| `COMMIT_WRITE_WAIT_MODE` | `INTEGER` | Commit write wait mode. |
| `OPTIMIZER_MODE` | `INTEGER` | Optimizer mode. |
| `HEADER_DISPLAY_MODE` | `INTEGER` | Header display mode. |
| `CURRENT_STMT_ID` | `INTEGER` | Current statement identifier. |
| `STACK_SIZE` | `INTEGER` | Stack size. |
| `DEFAULT_DATE_FORMAT` | `VARCHAR(64)` | Default date format. |
| `TRX_UPDATE_MAX_LOGSIZE` | `BIGINT` | Transaction update maximum log size. |
| `PARALLE_DML_MODE` | `INTEGER` | Paralle DML mode. |
| `LOGIN_TIME` | `INTEGER` | Login time. |
| `FAILOVER_SOURCE` | `VARCHAR(256)` | Failover source. |
| `NLS_TERRITORY` | `VARCHAR(40)` | NLS territory. |
| `NLS_ISO_CURRENCY` | `VARCHAR(40)` | NLS ISO currency. |
| `NLS_CURRENCY` | `VARCHAR(10)` | NLS currency. |
| `NLS_NUMERIC_CHARACTERS` | `VARCHAR(2)` | NLS numeric format characters. |
| `TIME_ZONE` | `VARCHAR(40)` | Time zone. |
| `LOB_CACHE_THRESHOLD` | `INTEGER` | LOB cache threshold. |
| `QUERY_REWRITE_ENABLE` | `VARCHAR(7)` | Query rewrite enablement. |
| `DBLINK_GLOBAL_TRANSACTION_LEVEL` | `INTEGER` | Database link global transaction level. |
| `DBLINK_REMOTE_STATEMENT_AUTOCOMMIT` | `INTEGER` | Database link remote statement autocommit. |
| `MAX_STATEMENTS_PER_SESSION` | `INTEGER` | Maximum statements per session. |
| `SSL_CIPHER` | `VARCHAR(256)` | SSL cipher. |
| `SSL_CERTIFICATE_SUBJECT` | `VARCHAR(256)` | SSL certificate subject. |
| `SSL_CERTIFICATE_ISSUER` | `VARCHAR(256)` | SSL certificate issuer. |
| `CLIENT_INFO` | `VARCHAR(128)` | Client information. |
| `MODULE` | `VARCHAR(128)` | Module. |
| `ACTION` | `VARCHAR(128)` | Action. |
| `REPLICATION_DDL_SYNC` | `INTEGER` | Replication DDL synchronization. |
| `REPLICATION_DDL_SYNC_TIMELIMIT` | `BIGINT` | Replication DDL synchronization time limit. |
| `MESSAGE_CALLBACK` | `VARCHAR(7)` | Message callback. |
| `SHARD_DDL_LOCK_TIMEOUT` | `INTEGER` | Shard DDL lock timeout. |
| `SHARD_DDL_LOCK_TRY_COUNT` | `INTEGER` | Shard DDL lock attempt count. |
| `DDL_LOCK_TIMEOUT` | `INTEGER` | DDL lock timeout. |

#### 6.2.2. V$SESSION_EVENT

This view shows cumulative statistical wait information about all wait events for each session that is currently connected to an DBVM.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `EVENT` | `VARCHAR(128)` | Event. |
| `TOTAL_WAITS` | `BIGINT` | Total waits. |
| `TOTAL_TIMEOUTS` | `BIGINT` | Total timeouts. |
| `TIME_WAITED` | `BIGINT` | Time waited. |
| `AVERAGE_WAIT` | `BIGINT` | Average wait time. |
| `MAX_WAIT` | `BIGINT` | Maximum wait. |
| `TIME_WAITED_MICRO` | `BIGINT` | Time waited (microseconds). |
| `EVENT_ID` | `INTEGER` | Event identifier. |
| `WAIT_CLASS_ID` | `INTEGER` | Wait class identifier. |
| `WAIT_CLASS` | `VARCHAR(128)` | Wait class. |

#### 6.2.3. V$SESSION_WAIT

This view displays information about wait events for all currently connected sessions. This view does not provide Information about wait events related to sessions that are no longer connected.

| Column | Type | Description |
|---|---|---|
| `SID` | `BIGINT` | SID. |
| `SEQNUM` | `INTEGER` | Sequence number. |
| `EVENT` | `VARCHAR(128)` | Event. |
| `P1` | `BIGINT` | Parameter 1. |
| `P2` | `BIGINT` | Parameter 2. |
| `P3` | `BIGINT` | Parameter 3. |
| `WAIT_CLASS_ID` | `INTEGER` | Wait class identifier. |
| `WAIT_CLASS` | `VARCHAR(128)` | Wait class. |
| `WAIT_TIME` | `BIGINT` | Wait time. |
| `SECOND_IN_TIME` | `BIGINT` | Second time. |

#### 6.2.4. V$SESSION_WAIT_CLASS

This view shows cumulative statistical information about waits, classified according to session and wait event, for all currently connected sessions. This view does not provide information about wait events related to sessions that are no longer connected.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `SERIAL` | `INTEGER` | Session serial number. |
| `WAIT_CLASS_ID` | `INTEGER` | Wait class identifier. |
| `WAIT_CLASS` | `VARCHAR(128)` | Wait class. |
| `TOTAL_WAITS` | `BIGINT` | Total waits. |
| `TIME_WAITED` | `DOUBLE` | Time waited. |

#### 6.2.5. V$SESSIONMGR

This view displays statistical information about sessions.

| Column | Type | Description |
|---|---|---|
| `TASK_COUNT` | `INTEGER` | Number of tasks. |
| `BASE_TIME` | `INTEGER` | Base time. |
| `LOGIN_TIMEOUT_COUNT` | `INTEGER` | Login timeout count. |
| `IDLE_TIMEOUT_COUNT` | `INTEGER` | Number of idle timeouts. |
| `QUERY_TIMEOUT_COUNT` | `INTEGER` | Number of query timeouts. |
| `DDL_TIMEOUT_COUNT` | `INTEGER` | Number of DDL timeouts. |
| `FETCH_TIMEOUT_COUNT` | `INTEGER` | Number of fetch timeouts. |
| `UTRANS_TIMEOUT_COUNT` | `INTEGER` | Number of UTRANS timeouts. |
| `SESSION_TERMINATE_COUNT` | `INTEGER` | Number of session terminates. |

#### 6.2.6. V$SESSTAT

This view shows statistics for all currently connected sessions.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `SEQNUM` | `INTEGER` | Sequence number. |
| `NAME` | `VARCHAR(128)` | Session statistic name. |
| `VALUE` | `BIGINT` | Metric value. |

#### 6.2.7. V$STATEMENT

This view shows information about the most recently executed query in each currently connected session.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Object identifier. |
| `PARENT_ID` | `INTEGER` | Parent identifier. |
| `CURSOR_TYPE` | `INTEGER` | Cursor type. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `TX_ID` | `BIGINT` | Transaction identifier. |
| `QUERY` | `VARCHAR(16384)` | Query text. |
| `LAST_QUERY_START_TIME` | `INTEGER` | Last query start time. |
| `QUERY_START_TIME` | `INTEGER` | Query start time. |
| `FETCH_START_TIME` | `INTEGER` | Fetch start time. |
| `EXECUTE_STATE` | `VARCHAR(8)` | Execute state. |
| `FETCH_STATE` | `VARCHAR(12)` | Fetch state. |
| `ARRAY_FLAG` | `INTEGER` | Array flag. |
| `ROW_NUMBER` | `INTEGER` | Row number. |
| `EXECUTE_FLAG` | `INTEGER` | Execute flag. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `TOTAL_TIME` | `BIGINT` | Total time. |
| `PARSE_TIME` | `BIGINT` | Parse text time. |
| `VALIDATE_TIME` | `BIGINT` | Validation time. |
| `OPTIMIZE_TIME` | `BIGINT` | Optimize time. |
| `EXECUTE_TIME` | `BIGINT` | Execute time. |
| `FETCH_TIME` | `BIGINT` | Fetch time. |
| `SOFT_PREPARE_TIME` | `BIGINT` | Soft prepare time. |
| `SQL_CACHE_TEXT_ID` | `VARCHAR(64)` | SQL cache text identifier. |
| `SQL_CACHE_PCO_ID` | `INTEGER` | SQL cache PCO identifier. |
| `OPTIMIZER` | `BIGINT` | Optimizer. |
| `COST` | `BIGINT` | Cost. |
| `USED_MEMORY` | `BIGINT` | Used memory. |
| `READ_PAGE` | `BIGINT` | Read page. |
| `WRITE_PAGE` | `BIGINT` | Write page. |
| `GET_PAGE` | `BIGINT` | Get page. |
| `CREATE_PAGE` | `BIGINT` | Create page. |
| `UNDO_READ_PAGE` | `BIGINT` | Rollback read page. |
| `UNDO_WRITE_PAGE` | `BIGINT` | Rollback write page. |
| `UNDO_GET_PAGE` | `BIGINT` | Rollback get page. |
| `UNDO_CREATE_PAGE` | `BIGINT` | Rollback create page. |
| `MEM_CURSOR_FULL_SCAN` | `BIGINT` | Memory cursor full scan. |
| `MEM_CURSOR_INDEX_SCAN` | `BIGINT` | Memory cursor index scan. |
| `DISK_CURSOR_FULL_SCAN` | `BIGINT` | Disk cursor full scan. |
| `DISK_CURSOR_INDEX_SCAN` | `BIGINT` | Disk cursor index scan. |
| `EXECUTE_SUCCESS` | `BIGINT` | Execute success. |
| `EXECUTE_FAILURE` | `BIGINT` | Execute failure. |
| `FETCH_SUCCESS` | `BIGINT` | Fetch success. |
| `FETCH_FAILURE` | `BIGINT` | Fetch failure. |
| `PROCESS_ROW` | `BIGINT` | Process row. |
| `MEMORY_TABLE_ACCESS_COUNT` | `BIGINT` | Number of memory table access. |
| `SEQNUM` | `INTEGER` | Sequence number. |
| `EVENT` | `VARCHAR(128)` | Event. |
| `P1` | `BIGINT` | Parameter 1. |
| `P2` | `BIGINT` | Parameter 2. |
| `P3` | `BIGINT` | Parameter 3. |
| `WAIT_TIME` | `BIGINT` | Wait time. |
| `SECOND_IN_TIME` | `BIGINT` | Second time. |
| `SIMPLE_QUERY` | `INTEGER` | Simple query. |
| `MATHEMATICS_TEMP_MEMORY` | `BIGINT` | Mathematics temporary memory. |

#### 6.2.8. V$SQLTEXT

This view displays information about SQL text that is currently being executed in the server.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `STMT_ID` | `INTEGER` | Statement identifier. |
| `PIECE` | `INTEGER` | Piece. |
| `TEXT` | `VARCHAR(64)` | Text. |

#### 6.2.9. V$SERVICE_THREAD

This view displays information about service threads.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Service thread identifier. |
| `TYPE` | `VARCHAR(20)` | Service thread type. |
| `STATE` | `VARCHAR(10)` | Service thread state. |
| `RUN_MODE` | `VARCHAR(9)` | Run mode. |
| `SESSION_ID` | `BIGINT` | Session identifier. |
| `STATEMENT_ID` | `INTEGER` | Statement identifier. |
| `START_TIME` | `INTEGER` | Start time. |
| `EXECUTE_TIME` | `BIGINT` | Execute time. |
| `TASK_COUNT` | `INTEGER` | Number of tasks. |
| `READY_TASK_COUNT` | `INTEGER` | Number of ready tasks. |
| `THREAD_ID` | `BIGINT` | Thread identifier. |

#### 6.2.10. V$SERVICE_THREAD_MGR

This view displays the number of added and removed service threads.

| Column | Type | Description |
|---|---|---|
| `ADD_THR_COUNT` | `INTEGER` | Number of add threads. |
| `REMOVE_THR_COUNT` | `INTEGER` | Number of remove threads. |

#### 6.2.11. V$INTERNAL_SESSION

This view displays information about a session created in the DBMS_CONCURRENT_EXEC package. For further information, please refer to V$SESSION.

| Column | Type | Description |
|---|---|---|
| `ID` | `BIGINT` | Internal session identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `QUERY_TIME_LIMIT` | `BIGINT` | Query time limit. |
| `DDL_TIME_LIMIT` | `BIGINT` | DDL time limit. |
| `FETCH_TIME_LIMIT` | `BIGINT` | Fetch time limit. |
| `UTRANS_TIME_LIMIT` | `BIGINT` | UTRANS time limit. |
| `IDLE_TIME_LIMIT` | `BIGINT` | Idle time limit. |
| `IDLE_START_TIME` | `INTEGER` | Idle start time. |
| `ACTIVE_FLAG` | `INTEGER` | Active flag. |
| `OPENED_STMT_COUNT` | `INTEGER` | Number of open statements. |
| `DB_USERNAME` | `VARCHAR(128)` | Database user name. |
| `DB_USERID` | `INTEGER` | Database user identifier. |
| `DEFAULT_TBSID` | `BIGINT` | Default tablespace identifier. |
| `DEFAULT_TEMP_TBSID` | `BIGINT` | Default temporary tablespace identifier. |
| `SYSDBA_FLAG` | `INTEGER` | SYSDBA flag. |
| `AUTOCOMMIT_FLAG` | `INTEGER` | Autocommit flag. |
| `SESSION_STATE` | `VARCHAR(13)` | Session state. |
| `ISOLATION_LEVEL` | `INTEGER` | Isolation level. |
| `REPLICATION_MODE` | `INTEGER` | Replication mode. |
| `TRANSACTION_MODE` | `INTEGER` | Transaction mode. |
| `COMMIT_WRITE_WAIT_MODE` | `INTEGER` | Commit write wait mode. |
| `OPTIMIZER_MODE` | `INTEGER` | Optimizer mode. |
| `HEADER_DISPLAY_MODE` | `INTEGER` | Header display mode. |
| `CURRENT_STMT_ID` | `INTEGER` | Current statement identifier. |
| `STACK_SIZE` | `INTEGER` | Stack size. |
| `DEFAULT_DATE_FORMAT` | `VARCHAR(64)` | Default date format. |
| `TRX_UPDATE_MAX_LOGSIZE` | `BIGINT` | Transaction update maximum log size. |
| `PARALLE_DML_MODE` | `INTEGER` | Paralle DML mode. |
| `LOGIN_TIME` | `INTEGER` | Login time. |
| `FAILOVER_SOURCE` | `VARCHAR(256)` | Failover source. |
| `NLS_TERRITORY` | `VARCHAR(40)` | NLS territory. |
| `NLS_ISO_CURRENCY` | `VARCHAR(40)` | NLS ISO currency. |
| `NLS_CURRENCY` | `VARCHAR(10)` | NLS currency. |
| `NLS_NUMERIC_CHARACTERS` | `VARCHAR(2)` | NLS numeric format characters. |
| `TIME_ZONE` | `VARCHAR(40)` | Time zone. |
| `LOB_CACHE_THRESHOLD` | `INTEGER` | LOB cache threshold. |
| `QUERY_REWRITE_ENABLE` | `VARCHAR(7)` | Query rewrite enablement. |

### 6.3. Transactions, log and undo

#### 6.3.1. V$TRANSACTION

This view displays information about transaction objects.

| Column | Type | Description |
|---|---|---|
| `ID` | `BIGINT` | Object identifier. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `MEMORY_VIEW_SCN` | `VARCHAR(29)` | Memory view SCN. |
| `MIN_MEMORY_LOB_VIEW_SCN` | `VARCHAR(29)` | Minimum memory LOB view SCN. |
| `DISK_VIEW_SCN` | `VARCHAR(29)` | Disk view SCN. |
| `MIN_DISK_LOB_VIEW_SCN` | `VARCHAR(29)` | Minimum disk LOB view SCN. |
| `COMMIT_SCN` | `VARCHAR(29)` | Commit SCN. |
| `STATUS` | `BIGINT` | Object state. |
| `UPDATE_STATUS` | `BIGINT` | Update state. |
| `LOG_TYPE` | `INTEGER` | Log type. |
| `XA_COMMIT_STATUS` | `BIGINT` | XA commit state. |
| `XA_PREPARED_TIME` | `VARCHAR(64)` | XA prepare time. |
| `FIRST_UNDO_NEXT_LSN_LFGID` | `INTEGER` | First-undo next LSN log file group identifier. |
| `FIRST_UNDO_NEXT_LSN_FILENO` | `INTEGER` | First rollback next LSN file number. |
| `FIRST_UNDO_NEXT_LSN_OFFSET` | `INTEGER` | First rollback next LSN offset. |
| `CURRENT_UNDO_NEXT_SN` | `BIGINT` | Next current-undo sequence number. |
| `CURRENT_UNDO_NEXT_LSN_LFGID` | `INTEGER` | Current-undo next LSN log file group identifier. |
| `CURRENT_UNDO_NEXT_LSN_FILENO` | `INTEGER` | Current rollback next LSN file number. |
| `CURRENT_UNDO_NEXT_LSN_OFFSET` | `INTEGER` | Current rollback next LSN offset. |
| `LAST_UNDO_NEXT_LSN_LFGID` | `INTEGER` | Last-undo next LSN log file group identifier. |
| `LAST_UNDO_NEXT_LSN_FILENO` | `INTEGER` | Last rollback next LSN file number. |
| `LAST_UNDO_NEXT_LSN_OFFSET` | `INTEGER` | Last rollback next LSN offset. |
| `LAST_UNDO_NEXT_SN` | `BIGINT` | Next last-undo sequence number. |
| `SLOT_NO` | `INTEGER` | Slot number. |
| `UPDATE_SIZE` | `BIGINT` | Update size. |
| `ENABLE_ROLLBACK` | `BIGINT` | Rollback enablement. |
| `FIRST_UPDATE_TIME` | `INTEGER` | First update time. |
| `LOG_BUF_SIZE` | `INTEGER` | Log buffer size. |
| `LOG_OFFSET` | `INTEGER` | Log offset. |
| `SKIP_CHECK_FLAG` | `BIGINT` | Check-skip flag. |
| `SKIP_CHECK_SCN_FLAG` | `BIGINT` | SCN check-skip flag. |
| `DDL_FLAG` | `BIGINT` | DDL flag. |
| `TSS_RID` | `BIGINT` | TSS segment RID. |
| `RESOURCE_GROUP_ID` | `INTEGER` | Resource group identifier. |
| `LEGACY_TRANS_COUNT` | `INTEGER` | Number of legacy transactions. |
| `ISOLATION_LEVEL` | `INTEGER` | Isolation level. |
| `PROCESSED_UNDO_TIME` | `INTEGER` | Undo processing time. |
| `ESTIMATED_TOTAL_UNDO_TIME` | `INTEGER` | Estimated total rollback time. |
| `TOTAL_LOG_COUNT` | `BIGINT` | Number of total logs. |
| `TOTAL_UNDO_LOG_COUNT` | `BIGINT` | Total undo log count. |
| `PROCESSED_UNDO_LOG_COUNT` | `BIGINT` | Processed undo log count. |

#### 6.3.2. V$TRANSACTION_MGR

This value displays information about the DBVM Transaction Manager.

| Column | Type | Description |
|---|---|---|
| `TOTAL_COUNT` | `INTEGER` | Number of totals. |
| `FREE_LIST_COUNT` | `INTEGER` | Number of free lists. |
| `BEGIN_ENABLE` | `BIGINT` | Begin enable. |
| `ACTIVE_COUNT` | `INTEGER` | Number of actives. |
| `SYS_MIN_DISK_VIEWSCN` | `VARCHAR(29)` | SYS minimum disk view SCN. |

#### 6.3.3. V$LOG

This view displays information about log anchors.

| Column | Type | Description |
|---|---|---|
| `BEGIN_CHKPT_LFGID` | `INTEGER` | Begin checkpoint log file group identifier. |
| `BEGIN_CHKPT_FILE_NO` | `INTEGER` | Begin checkpoint file number. |
| `BEGIN_CHKPT_FILE_OFFSET` | `INTEGER` | Begin checkpoint file offset. |
| `END_CHKPT_LFGID` | `INTEGER` | End checkpoint log file group identifier. |
| `END_CHKPT_FILE_NO` | `INTEGER` | End checkpoint file number. |
| `END_CHKPT_FILE_OFFSET` | `INTEGER` | End checkpoint file offset. |
| `SERVER_STATUS` | `VARCHAR(15)` | Server state. |
| `ARCHIVELOG_MODE` | `VARCHAR(12)` | Archive log mode. |
| `TRANSACTION_SEGMENT_COUNT` | `INTEGER` | Number of transaction segments. |
| `OLDEST_LFGID` | `INTEGER` | Oldest object log file group identifier. |
| `OLDEST_LOGFILE_NO` | `INTEGER` | Oldest object log file number. |
| `OLDEST_LOGFILE_OFFSET` | `INTEGER` | Oldest object log file offset. |

#### 6.3.4. V$LFG

This view provides statistical information to help database administrators monitor group commit activity. For details on commit, see [MVCC and transactions](../explanation/mvcc.md#8-commit-and-durability).

| Column | Type | Description |
|---|---|---|
| `LFG_ID` | `INTEGER` | LFG identifier. |
| `CUR_WRITE_LF_NO` | `INTEGER` | CUR write LF number. |
| `CUR_WRITE_LF_OFFSET` | `INTEGER` | CUR write LF offset. |
| `LF_OPEN_COUNT` | `INTEGER` | Number of LF opens. |
| `LF_PREPARE_COUNT` | `INTEGER` | Number of LF prepares. |
| `LF_PREPARE_WAIT_COUNT` | `INTEGER` | Number of LF prepare waits. |
| `LST_PREPARE_LF_NO` | `INTEGER` | List prepare LF number. |
| `END_LSN_LFGID` | `INTEGER` | End LSN log file group identifier. |
| `END_LSN_FILE_NO` | `INTEGER` | End LSN file number. |
| `END_LSN_OFFSET` | `INTEGER` | End LSN offset. |
| `FIRST_DELETED_LOGFILE` | `INTEGER` | First deleted log file. |
| `LAST_DELETED_LOGFILE` | `INTEGER` | Last deleted log file. |
| `RESET_LSN_LFGID` | `INTEGER` | Reset LSN log file group identifier. |
| `RESET_LSN_FILE_NO` | `INTEGER` | Reset LSN file number. |
| `RESET_LSN_OFFSET` | `INTEGER` | Reset LSN offset. |
| `UPDATE_TX_COUNT` | `INTEGER` | Number of update transactions. |
| `GC_WAIT_COUNT` | `INTEGER` | Number of GC waits. |
| `GC_ALREADY_SYNC_COUNT` | `INTEGER` | Number of already synchronized GC. |
| `GC_REAL_SYNC_COUNT` | `INTEGER` | Number of GC real synchronizations. |

#### 6.3.5. V$SNAPSHOT

The following table indicates the information of SNAPSHOT settings, usage information of memory and disk undo tablespace.

| Column | Type | Description |
|---|---|---|
| `SCN` | `BIGINT` | SCN. |
| `BEGIN_TIME` | `BIGINT` | Begin time. |
| `BEGIN_MEM_USAGE` | `INTEGER` | Begin memory usage. |
| `BEGIN_DISK_UNDO_USAGE` | `INTEGER` | Begin disk rollback usage. |
| `CURRENT_TIME` | `BIGINT` | Current time. |
| `CURRENT_MEM_USAGE` | `INTEGER` | Current memory usage. |
| `CURRENT_DISK_UNDO_USAGE` | `INTEGER` | Current disk rollback usage. |

#### 6.3.6. V$TSSEGS

This view outputs a list of all TSS segments that exist in the undo tablespace.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `TXSEG_ENTRY_ID` | `INTEGER` | Transaction segment entry identifier. |
| `CUR_ALLOC_EXTENT_RID` | `BIGINT` | CUR allocated extent RID. |
| `CUR_ALLOC_PAGE_ID` | `INTEGER` | CUR allocated page identifier. |
| `TOTAL_EXTENT_COUNT` | `BIGINT` | Number of total extents. |
| `TOTAL_EXTDIR_COUNT` | `BIGINT` | Number of total extent directories. |
| `PAGE_COUNT_IN_EXTENT` | `INTEGER` | Page COUNT extent. |

#### 6.3.7. V$TXSEGS

This view outputs the list of transaction segments that are bound to transactions, and thus online (active).

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Transaction segment identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `MIN_DISK_VIEW_SCN` | `VARCHAR(29)` | Minimum disk view SCN. |
| `COMMIT_SCN` | `VARCHAR(29)` | Commit SCN. |
| `FIRST_DISK_VIEW_SCN` | `VARCHAR(29)` | First disk view SCN. |
| `TSSLOT_SID` | `BIGINT` | TSS slot SID. |
| `TSSEG_EXTDESC_RID` | `BIGINT` | Tablespace segment extent descriptor RID. |
| `FST_UDSEG_EXTENT_RID` | `BIGINT` | FST rollback segment extent RID. |
| `LST_UDSEG_EXTENT_RID` | `BIGINT` | List rollback segment extent RID. |
| `FST_UNDO_PAGEID` | `INTEGER` | FST rollback page identifier. |
| `FST_UNDO_SLOTNUM` | `SMALLINT` | FST rollback slot number. |
| `LST_UNDO_PAGEID` | `INTEGER` | List rollback page identifier. |
| `LST_UNDO_SLOTNUM` | `SMALLINT` | List rollback slot number. |

#### 6.3.8. V$UDSEGS

This view outputs a list of all UNDO segments existing in the undo tablespace.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `TXSEG_ENTRY_ID` | `INTEGER` | Transaction segment entry identifier. |
| `CUR_ALLOC_EXTENT_RID` | `BIGINT` | CUR allocated extent RID. |
| `CUR_ALLOC_PAGE_ID` | `INTEGER` | CUR allocated page identifier. |
| `TOTAL_EXTENT_COUNT` | `BIGINT` | Number of total extents. |
| `TOTAL_EXTDIR_COUNT` | `BIGINT` | Number of total extent directories. |
| `PAGE_COUNT_IN_EXTENT` | `INTEGER` | Page COUNT extent. |

#### 6.3.9. V$UNDO_BUFF_STAT

This view displays buffer pool statistics related to the undo tablespace.

| Column | Type | Description |
|---|---|---|
| `READ_PAGE_COUNT` | `BIGINT` | Number of read pages. |
| `GET_PAGE_COUNT` | `BIGINT` | Number of get pages. |
| `FIX_PAGE_COUNT` | `BIGINT` | Number of fix pages. |
| `CREATE_PAGE_COUNT` | `BIGINT` | Number of create pages. |
| `HIT_RATIO` | `DOUBLE` | Hit ratio. |

#### 6.3.10. V$DISK_UNDO_USAGE

This view displays the amount of undo tablespace on disk that is currently being used.

| Column | Type | Description |
|---|---|---|
| `TX_EXT_CNT` | `BIGINT` | Number of transaction EXTs. |
| `USED_EXT_CNT` | `BIGINT` | Number of used EXTs. |
| `UNSTEALABLE_EXT_CNT` | `BIGINT` | Number of unstealable EXTs. |
| `REUSABLE_EXT_CNT` | `BIGINT` | Number of reusable EXTs. |
| `TOTAL_EXT_CNT` | `BIGINT` | Number of total EXTs. |

#### 6.3.11. V$XID

This view displays a list of XIDs, which are identifiers for distributed transactions in the DBMS. In compliance with XA, the distributed transaction identifier is generated internally by the TM (Transaction Manager) and sent to the RM (Resource Manager), that is, to other database nodes, when a distributed transaction commences.

| Column | Type | Description |
|---|---|---|
| `XID_VALUE` | `VARCHAR(256)` | XID value. |
| `ASSOC_SESSION_ID` | `INTEGER` | Association session identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `STATE` | `VARCHAR(24)` | XID state. |
| `STATE_START_TIME` | `INTEGER` | STATE start time. |
| `STATE_DURATION` | `BIGINT` | STATE duration. |
| `TX_BEGIN_FLAG` | `VARCHAR(9)` | Transaction begin flag. |
| `REF_COUNT` | `INTEGER` | Number of REFs. |

#### 6.3.12. V$DBA_2PC_PENDING

This view shows a list of XIDs (transaction IDs) for distributed transactions that exist in the DBMS and whose status is in doubt. The status of a distributed transaction is said to be "in-doubt" when a branch thereof is ready to be committed, but has not yet been committed or rolled back.

| Column | Type | Description |
|---|---|---|
| `LOCAL_TRAN_ID` | `BIGINT` | Local transaction identifier. |
| `GLOBAL_TX_ID` | `VARCHAR(256)` | Global transaction identifier. |

### 6.4. Waits and events

#### 6.4.1. V$EVENT_NAME

This displays information about various wait events for which an DBVM server is waiting.

| Column | Type | Description |
|---|---|---|
| `EVENT_ID` | `INTEGER` | Event identifier. |
| `NAME` | `VARCHAR(128)` | Wait event name. |
| `WAIT_CLASS_ID` | `INTEGER` | Wait class identifier. |
| `WAIT_CLASS` | `VARCHAR(128)` | Wait class. |

#### 6.4.2. V$SYSTEM_EVENT

This view shows cumulative statistical information about waits, classified according to wait event, from the time DBVM was started to the present.

| Column | Type | Description |
|---|---|---|
| `EVENT` | `VARCHAR(128)` | Event. |
| `TOTAL_WAITS` | `BIGINT` | Total waits. |
| `TOTAL_TIMEOUTS` | `BIGINT` | Total timeouts. |
| `TIME_WAITED` | `BIGINT` | Time waited. |
| `AVERAGE_WAIT` | `BIGINT` | Average wait time. |
| `TIME_WAITED_MICRO` | `BIGINT` | Time waited (microseconds). |
| `EVENT_ID` | `INTEGER` | Event identifier. |
| `WAIT_CLASS_ID` | `INTEGER` | Wait class identifier. |
| `WAIT_CLASS` | `VARCHAR(128)` | Wait class. |

#### 6.4.3. V$SYSTEM_WAIT_CLASS

This view shows cumulative statistical information about waits, classified according to wait class, from the time DBVM was started to the present.

| Column | Type | Description |
|---|---|---|
| `WAIT_CLASS_ID` | `INTEGER` | Wait class identifier. |
| `WAIT_CLASS` | `VARCHAR(128)` | Wait class. |
| `TOTAL_WAITS` | `BIGINT` | Total waits. |
| `TIME_WAITED` | `DOUBLE` | Time waited. |

#### 6.4.4. V$WAIT_CLASS_NAME

This view shows information for classifying DBVM server wait events. This performance view can be used to check wait classes, which are a higher concept for classifying the various kinds of wait events.

| Column | Type | Description |
|---|---|---|
| `WAIT_CLASS_ID` | `INTEGER` | Wait class identifier. |
| `WAIT_CLASS` | `VARCHAR(128)` | Wait class. |

#### 6.4.5. V$SYSTEM_CONFLICT_PAGE

This displays conflict information, classified by page type, for use in analyzing bottlenecks caused by page latch contention in disk buffer space.

| Column | Type | Description |
|---|---|---|
| `PAGE_TYPE` | `VARCHAR(21)` | Page type. |
| `LATCH_MISS_CNT` | `BIGINT` | Number of latch miss. |
| `LATCH_MISS_TIME` | `BIGINT` | Latch miss time. |

### 6.5. SQL, plan cache and profiles

#### 6.5.1. V$SQL_PLAN_CACHE

This view shows the current status of the SQL Plan Cache along with some related statistical information.

| Column | Type | Description |
|---|---|---|
| `MAX_CACHE_SIZE` | `BIGINT` | Maximum cache size. |
| `CURRENT_HOT_LRU_SIZE` | `BIGINT` | Current hot LRU size. |
| `CURRENT_COLD_LRU_SIZE` | `BIGINT` | Current cold LRU size. |
| `CURRENT_CACHE_SIZE` | `BIGINT` | Current cache size. |
| `CURRENT_CACHE_OBJ_COUNT` | `INTEGER` | Number of current cache objects. |
| `CACHE_HIT_COUNT` | `BIGINT` | Number of cache hits. |
| `CACHE_MISS_COUNT` | `BIGINT` | Number of cache miss. |
| `CACHE_IN_FAIL_COUNT` | `BIGINT` | Number of cache failures. |
| `CACHE_OUT_COUNT` | `BIGINT` | Number of cache outputs. |
| `CACHE_INSERTED_COUNT` | `BIGINT` | Number of cache inserteds. |
| `NONE_CACHE_SQL_TRY_COUNT` | `BIGINT` | Number of none cache SQL tries. |

#### 6.5.2. V$SQL_PLAN_CACHE_PCO

This view displays information about PCOs registered in the SQL Plan Cache.

| Column | Type | Description |
|---|---|---|
| `SQL_TEXT_ID` | `VARCHAR(64)` | SQL text identifier. |
| `PCO_ID` | `INTEGER` | PCO identifier. |
| `CREATE_REASON` | `VARCHAR(28)` | Create reason. |
| `HIT_COUNT` | `INTEGER` | Number of hits. |
| `REBUILD_COUNT` | `INTEGER` | Number of rebuilds. |
| `PLAN_STATE` | `VARCHAR(17)` | Plan state. |
| `LRU_REGION` | `VARCHAR(11)` | LRU region. |
| `PLAN_SIZE` | `INTEGER` | Plan size. |
| `FIX_COUNT` | `INTEGER` | Number of fixes. |
| `PLAN_CACHE_KEEP` | `VARCHAR(6)` | Plan cache keep. |

#### 6.5.3. V$SQL_PLAN_CACHE_SQLTEXT

This view displays information about Parent PCO.

| Column | Type | Description |
|---|---|---|
| `SQL_TEXT_ID` | `VARCHAR(64)` | SQL text identifier. |
| `SQL_TEXT` | `VARCHAR(16384)` | SQL statement text. |
| `CHILD_PCO_COUNT` | `INTEGER` | Number of child PCOs. |
| `CHILD_PCO_CREATE_COUNT` | `INTEGER` | Number of child PCO creates. |
| `PLAN_CACHE_KEEP` | `VARCHAR(6)` | Plan cache keep. |

#### 6.5.4. V$PLANTEXT

This view displays information about execution plans for SQL statements that are executed by the server.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `STMT_ID` | `INTEGER` | Statement identifier. |
| `PIECE` | `INTEGER` | Piece. |
| `TEXT` | `VARCHAR(64)` | Text. |

#### 6.5.5. V$PKGTEXT

This view contains information about strings of the packages executed on the system.

| Column | Type | Description |
|---|---|---|
| `PACKAGE_OID` | `BIGINT` | Package OID. |
| `PIECE` | `INTEGER` | Piece. |
| `TEXT` | `VARCHAR(64)` | Text. |

#### 6.5.6. V$PROCTEXT

This view displays information about stored procedures being used by the system.

| Column | Type | Description |
|---|---|---|
| `PROC_OID` | `BIGINT` | Procedure OID. |
| `PIECE` | `INTEGER` | Piece. |
| `TEXT` | `VARCHAR(64)` | Text. |

#### 6.5.7. V$PROCINFO

This view displays the text of stored procedures split into fragments.

| Column | Type | Description |
|---|---|---|
| `PROC_OID` | `BIGINT` | Procedure OID. |
| `MODIFY_COUNT` | `INTEGER` | Number of modifies. |
| `STATUS` | `VARCHAR(7)` | Process state. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `PROC_TYPE` | `VARCHAR(10)` | Procedure type. |
| `SHARD_SPLIT_METHOD` | `VARCHAR(7)` | Shard split method. |

### 6.6. Locks and latches

#### 6.6.1. V$LOCK

This view displays information about lock nodes for all tables in the database at the current point in time.

| Column | Type | Description |
|---|---|---|
| `LOCK_ITEM_TYPE` | `VARCHAR(7)` | Lock item type. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `DBF_ID` | `BIGINT` | Database file identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `LOCK_DESC` | `VARCHAR(32)` | Lock description. |
| `LOCK_CNT` | `INTEGER` | Number of locks. |
| `IS_GRANT` | `BIGINT` | Grant flag. |

#### 6.6.2. V$LOCK_STATEMENT

This view displays information about statements that are holding or waiting to acquire locks.

| Column | Type | Description |
|---|---|---|
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `ID` | `INTEGER` | Lock statement identifier. |
| `TX_ID` | `BIGINT` | Transaction identifier. |
| `QUERY` | `VARCHAR(16384)` | Query text. |
| `STATE` | `INTEGER` | Lock statement state. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `LOCK_ITEM_TYPE` | `VARCHAR(7)` | Lock item type. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `DBF_ID` | `BIGINT` | Database file identifier. |
| `LOCK_DESC` | `VARCHAR(32)` | Lock description. |
| `LOCK_CNT` | `INTEGER` | Number of locks. |
| `IS_GRANT` | `BIGINT` | Grant flag. |

#### 6.6.3. V$LOCK_WAIT

This view shows wait information between transactions that are executed on the system.

| Column | Type | Description |
|---|---|---|
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `WAIT_FOR_TRANS_ID` | `BIGINT` | Wait transaction identifier. |

#### 6.6.4. V$LATCH

This view displays statistical information about the BCB latch of the buffer pool, including the number of attempts to obtain a latch on pages on which it is desired to perform read or write I/O, the number of latches that were successfully obtained immediately, and the number of failures to obtain a latch. These statistics are calculated separately for read and write latches.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `TRY_READ_LATCH` | `BIGINT` | Try read latch. |
| `READ_SUCCESS_IMME` | `BIGINT` | Number of immediate read successes. |
| `READ_MISS` | `BIGINT` | Read miss. |
| `TRY_WRITE_LATCH` | `BIGINT` | Try write latch. |
| `WRITE_SUCCESS_IMME` | `BIGINT` | Number of immediate write successes. |
| `WRITE_MISS` | `BIGINT` | Write miss. |
| `SLEEPS_CNT` | `BIGINT` | Number of sleeps. |

#### 6.6.5. V$MUTEX

This view displays statistical information about mutexes, which are related to concurrency control performed by DBVM processes.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(64)` | Mutex name. |
| `TRY_COUNT` | `BIGINT` | Number of tries. |
| `LOCK_COUNT` | `BIGINT` | Number of locks. |
| `MISS_COUNT` | `BIGINT` | Number of miss. |
| `SPIN_VALUE` | `INTEGER` | Spin value. |
| `TOTAL_LOCK_TIME_US` | `BIGINT` | Total lock time microseconds. |
| `MAX_LOCK_TIME_US` | `BIGINT` | Maximum lock time microseconds. |
| `THREAD_ID` | `VARCHAR(64)` | Thread identifier. |

### 6.7. Memory and buffers

#### 6.7.1. V$MEMSTAT

This view displays statistics about the memory being used by DBVM processes.

| Column | Type | Description |
|---|---|---|
| `NAME` | `CHAR(64)` | Memory category name. |
| `ALLOC_SIZE` | `BIGINT` | Allocated memory size. |
| `ALLOC_COUNT` | `BIGINT` | Allocated block count. |
| `MAX_TOTAL_SIZE` | `BIGINT` | Maximum total memory size. |

#### 6.7.2. V$MEMALLOC

This view displays the size, used block count and free space of internal memory pools.

| Column | Type | Description |
|---|---|---|
| `ALLOC_NAME` | `CHAR(64)` | Allocated name. |
| `ALLOC_TYPE` | `CHAR(64)` | Allocated type. |
| `POOL_SIZE` | `BIGINT` | Pool size. |
| `USED_COUNT` | `BIGINT` | Number of useds. |
| `FREE_SIZE` | `BIGINT` | Free size. |

#### 6.7.3. V$MEMGC

This view displays memory space recovery (that is, memory garbage collection) information.

| Column | Type | Description |
|---|---|---|
| `GC_NAME` | `VARCHAR(128)` | GC name. |
| `CURRSYSTEMVIEWSCN` | `VARCHAR(29)` | SCN of the current system view. |
| `MINMEMSCNINTXS` | `VARCHAR(29)` | Minimum in-memory SCN across transactions. |
| `OLDESTTX` | `BIGINT` | Oldest transaction. |
| `SCNOFTAIL` | `VARCHAR(29)` | SCN of the tail. |
| `IS_EMPTY_OIDLIST` | `BIGINT` | Empty OID list flag. |
| `ADD_OID_CNT` | `BIGINT` | Number of add OIDs. |
| `GC_OID_CNT` | `BIGINT` | Number of GC OIDs. |
| `AGING_REQUEST_OID_CNT` | `BIGINT` | Number of aging request OIDs. |
| `AGING_PROCESSED_OID_CNT` | `BIGINT` | Number of aging processed OIDs. |
| `THREAD_COUNT` | `INTEGER` | Number of threads. |

#### 6.7.4. V$MEMTBL_INFO

This view displays information about the status of memory tables.

| Column | Type | Description |
|---|---|---|
| `TABLESPACE_ID` | `SMALLINT` | Tablespace identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `MEM_PAGE_CNT` | `BIGINT` | Number of memory pages. |
| `MEM_VAR_PAGE_CNT` | `BIGINT` | Number of memory variable pages. |
| `MEM_SLOT_PERPAGE` | `INTEGER` | Memory slot per page. |
| `MEM_SLOT_SIZE` | `BIGINT` | Memory slot size. |
| `FIXED_ALLOC_MEM` | `DOUBLE` | Fixed allocated memory. |
| `FIXED_USED_MEM` | `BIGINT` | Fixed used memory. |
| `VAR_ALLOC_MEM` | `DOUBLE` | Variable allocated memory. |
| `VAR_USED_MEM` | `BIGINT` | Variable used memory. |
| `MEM_FIRST_PAGEID` | `BIGINT` | Memory first page identifier. |
| `STATEMENT_REBUILD_COUNT` | `BIGINT` | Number of statement rebuilds. |
| `UNIQUE_VIOLATION_COUNT` | `BIGINT` | Number of unique violations. |
| `UPDATE_RETRY_COUNT` | `BIGINT` | Number of update retries. |
| `DELETE_RETRY_COUNT` | `BIGINT` | Number of delete retries. |
| `COMPRESSED_LOGGING` | `INTEGER` | Compressed logging. |
| `IS_CONSISTENT` | `INTEGER` | Consistency flag. |

#### 6.7.5. V$MEM_BTREE_HEADER

This view shows information about a memory BTREE header.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_TBS_ID` | `INTEGER` | Index tablespace identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `IS_UNIQUE` | `CHAR(1)` | Uniqueness flag. |
| `IS_NOT_NULL` | `CHAR(1)` | NOT NULL flag. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `PREPARE_NODE_COUNT` | `INTEGER` | Number of prepare nodes. |
| `BUILT_TYPE` | `CHAR(1)` | Build type. |

#### 6.7.6. V$MEM_BTREE_NODEPOOL

This view shows information about the node pool for memory BTREE indexes. The node pool manages node allocation and return for all memory BTREE indexes.

| Column | Type | Description |
|---|---|---|
| `TOTAL_PAGE_COUNT` | `INTEGER` | Number of total pages. |
| `TOTAL_NODE_COUNT` | `INTEGER` | Number of total nodes. |
| `FREE_NODE_COUNT` | `INTEGER` | Number of free nodes. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `NODE_SIZE` | `INTEGER` | Node size. |
| `TOTAL_ALLOC_REQ` | `BIGINT` | Total allocated request. |
| `TOTAL_FREE_REQ` | `BIGINT` | Total free request. |
| `FREE_REQ_COUNT` | `INTEGER` | Number of free requests. |

#### 6.7.7. V$MEM_RTREE_HEADER

This view shows information about the header of a memory RTREE index.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `CHAR(40)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `TREE_MBR_MIN_X` | `DOUBLE` | Tree MBR minimum X coordinate. |
| `TREE_MBR_MIN_Y` | `DOUBLE` | Tree MBR minimum Y coordinate. |
| `TREE_MBR_MAX_X` | `DOUBLE` | Tree MBR maximum X coordinate. |
| `TREE_MBR_MAX_Y` | `DOUBLE` | Tree MBR maximum Y coordinate. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `PREPARE_NODE_COUNT` | `INTEGER` | Number of prepare nodes. |

#### 6.7.8. V$MEM_RTREE_NODEPOOL

This view shows information about the node pool for memory RTREE indexes. This node pool manages node allocation and return for all memory RTREE indexes.

| Column | Type | Description |
|---|---|---|
| `TOTAL_PAGE_COUNT` | `INTEGER` | Number of total pages. |
| `TOTAL_NODE_COUNT` | `INTEGER` | Number of total nodes. |
| `FREE_NODE_COUNT` | `INTEGER` | Number of free nodes. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `NODE_SIZE` | `INTEGER` | Node size. |
| `TOTAL_ALLOC_REQ` | `BIGINT` | Total allocated request. |
| `TOTAL_FREE_REQ` | `BIGINT` | Total free request. |
| `FREE_REQ_COUNT` | `INTEGER` | Number of free requests. |

#### 6.7.9. V$BUFFPAGEINFO

This view shows statistics about the main operations managed by the buffer manager for each type of page in the buffer frame.

| Column | Type | Description |
|---|---|---|
| `PAGE_TYPE` | `VARCHAR(21)` | Page type. |
| `READ_PAGE_COUNT` | `BIGINT` | Number of read pages. |
| `GET_PAGE_COUNT` | `BIGINT` | Number of get pages. |
| `FIX_PAGE_COUNT` | `BIGINT` | Number of fix pages. |
| `CREATE_PAGE_COUNT` | `BIGINT` | Number of create pages. |
| `HIT_RATIO` | `DOUBLE` | Hit ratio. |

#### 6.7.10. V$BUFFPOOL_STAT

This view displays statistics including the buffer pool hit ratio and the buffer control block (BCB) count of the buffer pool.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Buffer pool identifier. |
| `POOL_SIZE` | `INTEGER` | Pool size. |
| `PAGE_SIZE` | `INTEGER` | Page size. |
| `HASH_BUCKET_COUNT` | `INTEGER` | Number of hash buckets. |
| `HASH_CHAIN_LATCH_COUNT` | `INTEGER` | Number of hash chain latches. |
| `LRU_LIST_COUNT` | `INTEGER` | Number of LRU lists. |
| `PREPARE_LIST_COUNT` | `INTEGER` | Number of prepare lists. |
| `FLUSH_LIST_COUNT` | `INTEGER` | Number of flush lists. |
| `CHECKPOINT_LIST_COUNT` | `INTEGER` | Number of checkpoint lists. |
| `VICTIM_SEARCH_COUNT` | `INTEGER` | Number of victim searches. |
| `HASH_PAGES` | `INTEGER` | Hash pages. |
| `HOT_LIST_PAGES` | `INTEGER` | Hot list pages. |
| `COLD_LIST_PAGES` | `INTEGER` | Cold list pages. |
| `PREPARE_LIST_PAGES` | `INTEGER` | Prepare list pages. |
| `FLUSH_LIST_PAGES` | `INTEGER` | Flush list pages. |
| `CHECKPOINT_LIST_PAGES` | `INTEGER` | Checkpoint list pages. |
| `FIX_PAGES` | `BIGINT` | Fix pages. |
| `GET_PAGES` | `BIGINT` | Get pages. |
| `READ_PAGES` | `BIGINT` | Read pages. |
| `CREATE_PAGES` | `BIGINT` | Create pages. |
| `HIT_RATIO` | `DOUBLE` | Hit ratio. |
| `HOT_HITS` | `BIGINT` | Hot hits. |
| `COLD_HITS` | `BIGINT` | Cold hits. |
| `PREPARE_HITS` | `BIGINT` | Prepare hits. |
| `FLUSH_HITS` | `BIGINT` | Flush hits. |
| `OTHER_HITS` | `BIGINT` | Other hits. |
| `PREPARE_VICTIMS` | `BIGINT` | Prepare victims. |
| `LRU_VICTIMS` | `BIGINT` | LRU victims. |
| `VICTIM_FAILS` | `BIGINT` | Victim failures. |
| `PREPARE_AGAIN_VICTIMS` | `BIGINT` | Number of re-prepared victims. |
| `VICTIM_SEARCH_WARP` | `BIGINT` | Number of victim search passes. |
| `LRU_SEARCHS` | `BIGINT` | LRU searches. |
| `LRU_SEARCHS_AVG` | `INTEGER` | Average number of LRU searches. |
| `LRU_TO_HOTS` | `BIGINT` | LRU hot. |
| `LRU_TO_COLDS` | `BIGINT` | LRU cold. |
| `LRU_TO_FLUSHS` | `BIGINT` | LRU flushes. |
| `HOT_INSERTIONS` | `BIGINT` | Hot insertions. |
| `COLD_INSERTIONS` | `BIGINT` | Cold insertions. |
| `DB_SINGLE_READ_PERF` | `DOUBLE` | Database single read performance. |
| `DB_MULTI_READ_PERF` | `DOUBLE` | Database multi read performance. |

#### 6.7.11. V$SBUFFER_STAT

This view displays statistical information about secondary buffers.

| Column | Type | Description |
|---|---|---|
| `PAGE_COUNT` | `INTEGER` | Number of pages. |
| `HASH_BUCKET_COUNT` | `INTEGER` | Number of hash buckets. |
| `HASH_CHAIN_LATCH_COUNT` | `INTEGER` | Number of hash chain latches. |
| `CHECKPOINT_LIST_COUNT` | `INTEGER` | Number of checkpoint lists. |
| `HASH_PAGES` | `INTEGER` | Hash pages. |
| `FLUSH_PAGES` | `INTEGER` | Flush pages. |
| `CHECKPOINT_LIST_PAGES` | `INTEGER` | Checkpoint list pages. |
| `GET_PAGES` | `BIGINT` | Get pages. |
| `READ_PAGES` | `BIGINT` | Read pages. |
| `WRITE_PAGES` | `BIGINT` | Write pages. |
| `HIT_RATIO` | `DOUBLE` | Hit ratio. |
| `SINGLE_PAGE_READ_USEC` | `BIGINT` | Single page read time (microseconds). |
| `SINGLE_PAGE_WRITE_USEC` | `BIGINT` | Single page write time (microseconds). |
| `MPR_READ_USEC` | `BIGINT` | MPR read time (microseconds). |
| `MPR_READ_PAGE` | `BIGINT` | MPR read page. |
| `SINGLE_READ_PERF` | `DOUBLE` | Single read performance. |
| `MULTI_READ_PERF` | `DOUBLE` | Multi read performance. |

#### 6.7.12. V$SFLUSHER

This view displays information about tasks flushing secondary buffer pages to disk.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Flusher identifier. |
| `ALIVE` | `INTEGER` | Alive. |
| `CURRENT_JOB` | `INTEGER` | Current job. |
| `DOING_IO` | `INTEGER` | Doing I/O. |
| `INIOB_COUNT` | `INTEGER` | Number of INIOBs. |
| `REPLACE_FLUSH_JOBS` | `BIGINT` | Replace flush jobs. |
| `REPLACE_FLUSH_PAGES` | `BIGINT` | Replace flush pages. |
| `REPLACE_SKIP_PAGES` | `BIGINT` | Replace skip pages. |
| `CHECKPOINT_FLUSH_JOBS` | `BIGINT` | Checkpoint flush jobs. |
| `CHECKPOINT_FLUSH_PAGES` | `BIGINT` | Checkpoint flush pages. |
| `CHECKPOINT_SKIP_PAGES` | `BIGINT` | Checkpoint skip pages. |
| `OBJECT_FLUSH_JOBS` | `BIGINT` | Object flush jobs. |
| `OBJECT_FLUSH_PAGES` | `BIGINT` | Object flush pages. |
| `OBJECT_SKIP_PAGES` | `BIGINT` | Object skip pages. |
| `LAST_SLEEP_SEC` | `INTEGER` | Last sleep time (seconds). |
| `TIMEOUT` | `BIGINT` | Timeout. |
| `SIGNALED` | `BIGINT` | Signaled. |
| `TOTAL_SLEEP_SEC` | `BIGINT` | Total sleep time (seconds). |
| `TOTAL_FLUSH_PAGES` | `BIGINT` | Total flush pages. |
| `TOTAL_DW_USEC` | `BIGINT` | Total DW time (microseconds). |
| `TOTAL_WRITE_USEC` | `BIGINT` | Total write time (microseconds). |
| `TOTAL_SYNC_USEC` | `BIGINT` | Total synchronization time (microseconds). |
| `TOTAL_FLUSH_TEMP_PAGES` | `BIGINT` | Total flush temporary pages. |
| `TOTAL_TEMP_WRITE_USEC` | `BIGINT` | Total temporary write time (microseconds). |
| `DB_WRITE_PERF` | `DOUBLE` | Database write performance. |
| `TEMP_WRITE_PERF` | `DOUBLE` | Temporary write performance. |

#### 6.7.13. V$SFLUSHINFO

This view displays flush information about secondary buffers.

| Column | Type | Description |
|---|---|---|
| `FLUSHER_COUNT` | `INTEGER` | Number of flushers. |
| `CHECKPOINT_LIST_COUNT` | `INTEGER` | Number of checkpoint lists. |
| `REQ_JOB_COUNT` | `INTEGER` | Number of request jobs. |
| `REPLACE_PAGES` | `INTEGER` | Replace pages. |
| `CHECKPOINT_PAGES` | `INTEGER` | Checkpoint pages. |
| `MIN_BCB_ID` | `INTEGER` | Minimum BCB identifier. |
| `MIN_SPACEID` | `INTEGER` | Minimum space identifier. |
| `MIN_PAGEID` | `INTEGER` | Minimum page identifier. |

#### 6.7.14. V$FLUSHER

This view displays information about flushing tasks.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Flusher identifier. |
| `ALIVE` | `INTEGER` | Alive. |
| `CURRENT_JOB` | `INTEGER` | Current job. |
| `DOING_IO` | `INTEGER` | Doing I/O. |
| `INIOB_COUNT` | `INTEGER` | Number of INIOBs. |
| `REPLACE_FLUSH_JOBS` | `BIGINT` | Replace flush jobs. |
| `REPLACE_FLUSH_PAGES` | `BIGINT` | Replace flush pages. |
| `REPLACE_SKIP_PAGES` | `BIGINT` | Replace skip pages. |
| `CHECKPOINT_FLUSH_JOBS` | `BIGINT` | Checkpoint flush jobs. |
| `CHECKPOINT_FLUSH_PAGES` | `BIGINT` | Checkpoint flush pages. |
| `CHECKPOINT_SKIP_PAGES` | `BIGINT` | Checkpoint skip pages. |
| `OBJECT_FLUSH_JOBS` | `BIGINT` | Object flush jobs. |
| `OBJECT_FLUSH_PAGES` | `BIGINT` | Object flush pages. |
| `OBJECT_SKIP_PAGES` | `BIGINT` | Object skip pages. |
| `LAST_SLEEP_SEC` | `INTEGER` | Last sleep time (seconds). |
| `TIMEOUT` | `BIGINT` | Timeout. |
| `SIGNALED` | `BIGINT` | Signaled. |
| `TOTAL_SLEEP_SEC` | `BIGINT` | Total sleep time (seconds). |
| `TOTAL_FLUSH_PAGES` | `BIGINT` | Total flush pages. |
| `TOTAL_LOG_SYNC_USEC` | `BIGINT` | Total log synchronization time (microseconds). |
| `TOTAL_DW_USEC` | `BIGINT` | Total DW time (microseconds). |
| `TOTAL_WRITE_USEC` | `BIGINT` | Total write time (microseconds). |
| `TOTAL_SYNC_USEC` | `BIGINT` | Total synchronization time (microseconds). |
| `TOTAL_FLUSH_TEMP_PAGES` | `BIGINT` | Total flush temporary pages. |
| `TOTAL_TEMP_WRITE_USEC` | `BIGINT` | Total temporary write time (microseconds). |
| `TOTAL_CALC_CHECKSUM_USEC` | `BIGINT` | Total checksum calculation time (microseconds). |
| `DB_WRITE_PERF` | `DOUBLE` | Database write performance. |
| `TEMP_WRITE_PERF` | `DOUBLE` | Temporary write performance. |

#### 6.7.15. V$FLUSHINFO

This view displays buffer flush information.

| Column | Type | Description |
|---|---|---|
| `LOW_FLUSH_LENGTH` | `INTEGER` | Low flush length. |
| `HIGH_FLUSH_LENGTH` | `INTEGER` | High flush length. |
| `LOW_PREPARE_LENGTH` | `INTEGER` | Low prepare length. |
| `CHECKPOINT_FLUSH_COUNT` | `BIGINT` | Number of checkpoint flushes. |
| `FAST_START_IO_TARGET` | `BIGINT` | Fast start I/O target. |
| `FAST_START_LOGFILE_TARGET` | `INTEGER` | Fast start log file target. |
| `REQ_JOB_COUNT` | `INTEGER` | Number of request jobs. |

#### 6.7.16. V$DB_FREEPAGELISTS

This view displays information about lists of pages that can be used, that is, free pages, in a database.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `RESOURCE_GROUP_ID` | `INTEGER` | Resource group identifier. |
| `FIRST_FREE_PAGE_ID` | `INTEGER` | First free page identifier. |
| `FREE_PAGE_COUNT` | `BIGINT` | Number of free pages. |

### 6.8. Disk and tablespaces

#### 6.8.1. V$TABLESPACES

This view shows information about tablespaces.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Tablespace identifier. |
| `NAME` | `VARCHAR(40)` | Tablespace name. |
| `NEXT_FILE_ID` | `INTEGER` | Next file identifier. |
| `TYPE` | `INTEGER` | Tablespace type. |
| `STATE` | `INTEGER` | Tablespace state. |
| `EXTENT_MANAGEMENT` | `VARCHAR(20)` | Extent management. |
| `SEGMENT_MANAGEMENT` | `VARCHAR(20)` | Segment management. |
| `DATAFILE_COUNT` | `INTEGER` | Number of data files. |
| `TOTAL_PAGE_COUNT` | `BIGINT` | Number of total pages. |
| `EXTENT_PAGE_COUNT` | `INTEGER` | Number of extent pages. |
| `ALLOCATED_PAGE_COUNT` | `BIGINT` | Number of allocated pages. |
| `PAGE_SIZE` | `INTEGER` | Page size. |
| `ATTR_LOG_COMPRESS` | `INTEGER` | Attribute log compression. |

#### 6.8.2. V$MEM_TABLESPACES

This view shows information about tablespaces that exist in memory.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `SPACE_NAME` | `VARCHAR(512)` | Space name. |
| `SPACE_STATUS` | `INTEGER` | Space state. |
| `SPACE_SHM_KEY` | `INTEGER` | Space shared memory key. |
| `AUTOEXTEND_MODE` | `INTEGER` | Autoextend mode. |
| `AUTOEXTEND_NEXTSIZE` | `BIGINT` | Autoextend next extent size. |
| `MAXSIZE` | `BIGINT` | Maximum size. |
| `CURRENT_SIZE` | `BIGINT` | Current size. |
| `DBFILE_SIZE` | `DOUBLE` | Database file size. |
| `DBFILE_COUNT_0` | `INTEGER` | Count 0. |
| `DBFILE_COUNT_1` | `INTEGER` | Count 1. |
| `TIMESTAMP` | `VARCHAR(64)` | Timestamp. |
| `ALLOC_PAGE_COUNT` | `BIGINT` | Number of allocated pages. |
| `FREE_PAGE_COUNT` | `BIGINT` | Number of free pages. |
| `RESTORE_TYPE` | `BIGINT` | Restore type. |
| `CURRENT_DB` | `INTEGER` | Current database. |
| `HIGH_LIMIT_PAGE` | `BIGINT` | High limit page. |
| `PAGE_COUNT_PER_FILE` | `BIGINT` | Page COUNT file. |
| `PAGE_COUNT_IN_DISK` | `INTEGER` | Page COUNT disk. |

#### 6.8.3. V$VOL_TABLESPACES

This view shows information about volatile tablespaces, which exist in memory.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `SPACE_NAME` | `VARCHAR(512)` | Space name. |
| `SPACE_STATUS` | `INTEGER` | Space state. |
| `INIT_SIZE` | `BIGINT` | Initial size. |
| `AUTOEXTEND_MODE` | `INTEGER` | Autoextend mode. |
| `NEXT_SIZE` | `BIGINT` | Next size. |
| `MAX_SIZE` | `BIGINT` | Maximum size. |
| `CURRENT_SIZE` | `BIGINT` | Current size. |
| `ALLOC_PAGE_COUNT` | `BIGINT` | Number of allocated pages. |
| `FREE_PAGE_COUNT` | `BIGINT` | Number of free pages. |

#### 6.8.4. V$DATAFILES

This view displays information about the data files used in tablespaces.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Data file identifier. |
| `NAME` | `VARCHAR(256)` | Data file name. |
| `SPACEID` | `INTEGER` | Space identifier. |
| `OLDEST_LSN_LFGID` | `INTEGER` | Oldest object LSN log file group identifier. |
| `OLDEST_LSN_FILENO` | `INTEGER` | Oldest object LSN file number. |
| `OLDEST_LSN_OFFSET` | `INTEGER` | Oldest object LSN offset. |
| `CREATE_LSN_LFGID` | `INTEGER` | Create LSN log file group identifier. |
| `CREATE_LSN_FILENO` | `INTEGER` | Create LSN file number. |
| `CREATE_LSN_OFFSET` | `INTEGER` | Create LSN offset. |
| `SM_VERSION` | `INTEGER` | SM version. |
| `NEXTSIZE` | `BIGINT` | Next extent size. |
| `MAXSIZE` | `BIGINT` | Maximum size. |
| `INITSIZE` | `BIGINT` | Initial extent size. |
| `CURRSIZE` | `BIGINT` | Current extent size. |
| `AUTOEXTEND` | `INTEGER` | Autoextend. |
| `IOCOUNT` | `INTEGER` | I/O count. |
| `OPENED` | `INTEGER` | Open. |
| `MODIFIED` | `INTEGER` | Modified. |
| `STATE` | `INTEGER` | Data file state. |
| `MAX_OPEN_FD_COUNT` | `INTEGER` | Number of maximum open FDs. |
| `CUR_OPEN_FD_COUNT` | `INTEGER` | Number of CUR open FDs. |

#### 6.8.5. V$STABLE_MEM_DATAFILES

This view shows the complete file path of the data files in the database.

| Column | Type | Description |
|---|---|---|
| `MEM_DATA_FILE` | `VARCHAR(4096)` | Memory data file. |

#### 6.8.6. V$FILESTAT

This view displays cumulative statistical information about I/O on individual disk files since the system was started. These statistics can be used to determine which data files are hot spots.

| Column | Type | Description |
|---|---|---|
| `SPACEID` | `INTEGER` | Space identifier. |
| `FILEID` | `INTEGER` | File identifier. |
| `PHYRDS` | `BIGINT` | Physical reads. |
| `PHYWRTS` | `BIGINT` | Physical writes. |
| `PHYBLKRD` | `BIGINT` | Physical block reads. |
| `PHYBLKWRT` | `BIGINT` | Physical block writes. |
| `SINGLEBLKRDS` | `BIGINT` | Single-block reads. |
| `READTIM` | `DOUBLE` | Read time. |
| `WRITETIM` | `DOUBLE` | Write time. |
| `SINGLEBLKRDTIM` | `DOUBLE` | Single-block read time. |
| `AVGIOTIM` | `DOUBLE` | Average I/O time. |
| `LSTIOTIM` | `DOUBLE` | Last I/O time. |
| `MINIOTIM` | `DOUBLE` | Minimum I/O time. |
| `MAXIORTM` | `DOUBLE` | Maximum read time. |
| `MAXIOWTM` | `DOUBLE` | Maximum write time. |

#### 6.8.7. V$DISKTBL_INFO

The view displays information about disk tables.

| Column | Type | Description |
|---|---|---|
| `TABLESPACE_ID` | `SMALLINT` | Tablespace identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `DISK_TOTAL_PAGE_CNT` | `BIGINT` | Number of disk total pages. |
| `DISK_PAGE_CNT` | `BIGINT` | Number of disk pages. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `META_PAGE` | `INTEGER` | Metadata page. |
| `FST_EXTRID` | `BIGINT` | FST extent RID. |
| `LST_EXTRID` | `BIGINT` | List extent RID. |
| `PCTFREE` | `SMALLINT` | Free space percentage. |
| `PCTUSED` | `SMALLINT` | Used space threshold. |
| `INIT_TRANS` | `SMALLINT` | Initial transaction count. |
| `MAX_TRANS` | `SMALLINT` | Maximum number of transactions. |
| `INITEXTENTS` | `INTEGER` | Initial extent count. |
| `NEXTEXTENTS` | `INTEGER` | Next extent count. |
| `MINEXTENTS` | `INTEGER` | Minimum extent count. |
| `MAXEXTENTS` | `INTEGER` | Maximum extent count. |
| `COMPRESSED_LOGGING` | `INTEGER` | Compressed logging. |
| `IS_CONSISTENT` | `INTEGER` | Consistency flag. |

#### 6.8.8. V$DISK_BTREE_HEADER

This view displays information about the header of a disk BTREE index.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_TBS_ID` | `INTEGER` | Index tablespace identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `IS_UNIQUE` | `CHAR(1)` | Uniqueness flag. |
| `COLLENINFO_LIST` | `CHAR(64)` | Column length information list. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |
| `IS_CREATED_WITH_LOGGING` | `CHAR(1)` | Created with logging flag. |
| `IS_CREATED_WITH_FORCE` | `CHAR(1)` | Created with force flag. |
| `COMPLETION_LSN_LFG_ID` | `INTEGER` | Completion LSN LFG identifier. |
| `COMPLETION_LSN_FILE_NO` | `INTEGER` | Completion LSN file number. |
| `COMPLETION_LSN_FILE_OFFSET` | `INTEGER` | Completion LSN file offset. |
| `INIT_TRANS` | `SMALLINT` | Initial transaction count. |
| `MAX_TRANS` | `SMALLINT` | Maximum number of transactions. |
| `FREE_NODE_HEAD` | `INTEGER` | Free node head. |
| `FREE_NODE_CNT` | `BIGINT` | Number of free nodes. |
| `INITEXTENTS` | `INTEGER` | Initial extent count. |
| `NEXTEXTENTS` | `INTEGER` | Next extent count. |
| `MINEXTENTS` | `INTEGER` | Minimum extent count. |
| `MAXEXTENTS` | `INTEGER` | Maximum extent count. |

#### 6.8.9. V$DISK_RTREE_HEADER

This view displays information about the header of a disk RTREE index.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `CHAR(40)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_TBS_ID` | `INTEGER` | Index tablespace identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |
| `IS_CREATED_WITH_LOGGING` | `CHAR(1)` | Created with logging flag. |
| `IS_CREATED_WITH_FORCE` | `CHAR(1)` | Created with force flag. |
| `COMPLETION_LSN_LFG_ID` | `INTEGER` | Completion LSN LFG identifier. |
| `COMPLETION_LSN_FILE_NO` | `INTEGER` | Completion LSN file number. |
| `COMPLETION_LSN_FILE_OFFSET` | `INTEGER` | Completion LSN file offset. |
| `INIT_TRANS` | `SMALLINT` | Initial transaction count. |
| `MAX_TRANS` | `SMALLINT` | Maximum number of transactions. |
| `FREE_NODE_HEAD` | `INTEGER` | Free node head. |
| `FREE_NODE_CNT` | `BIGINT` | Number of free nodes. |
| `FREE_NODE_SCN` | `CHAR(16)` | Free node SCN. |
| `INITEXTENTS` | `INTEGER` | Initial extent count. |
| `NEXTEXTENTS` | `INTEGER` | Next extent count. |
| `MINEXTENTS` | `INTEGER` | Minimum extent count. |
| `MAXEXTENTS` | `INTEGER` | Maximum extent count. |

#### 6.8.10. V$DISK_TEMP_INFO

This performance view shows the usage information of the entire disk temporary table.

| Column | Type | Description |
|---|---|---|
| `NAME` | `CHAR(36)` | Object name. |
| `VALUE` | `CHAR(36)` | Metric value. |
| `UNIT` | `CHAR(36)` | Unit. |

#### 6.8.11. V$DISK_TEMP_STAT

This view indicates the current memory usage of each disk temporary table. The statistics is collected if the value set is greater than the value specified in TEMP_STATS_WATCH_TIME property.

| Column | Type | Description |
|---|---|---|
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `TRANSACTION_ID` | `BIGINT` | Transaction identifier. |
| `CONSUME_TIME` | `INTEGER` | Consume time. |
| `READ_COUNT` | `BIGINT` | Number of reads. |
| `WRITE_COUNT` | `BIGINT` | Number of writes. |
| `WRITE_PAGE_COUNT` | `BIGINT` | Number of write pages. |
| `OVER_ALLOC_COUNT` | `BIGINT` | Number of over-allocations. |
| `ALLOC_WAIT_COUNT` | `BIGINT` | Number of allocated waits. |
| `WRITE_WAIT_COUNT` | `SMALLINT` | Number of write waits. |
| `QUEUE_WAIT_COUNT` | `SMALLINT` | Number of queue waits. |
| `WORK_AREA_SIZE` | `BIGINT` | Work area size. |
| `MAX_WORK_AREA_SIZE` | `BIGINT` | Maximum work area size. |
| `DISK_USAGE` | `BIGINT` | Disk usage. |
| `RUNTIME_MAP_SIZE` | `BIGINT` | Runtime map size. |

#### 6.8.12. V$SEGMENT

This view shows information about segments that make up disk tables and disk indexes, including their status, kind, and the index to which they are allocated.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `SEGMENT_PID` | `INTEGER` | Segment PID. |
| `SEGMENT_TYPE` | `VARCHAR(7)` | Segment type. |
| `SEGMENT_STATE` | `VARCHAR(7)` | Segment state. |
| `EXTENT_TOTAL_COUNT` | `BIGINT` | Number of extent totals. |

#### 6.8.13. V$USAGE

This view outputs information about the amount of space used by all of the tables and indexes that exist in the database. In order for the information presented in this view to be correct, it is first necessary to execute the built-in DBMS Stat stored procedures to gather statistical information.

| Column | Type | Description |
|---|---|---|
| `TYPE` | `CHAR(1)` | Usage type. |
| `TARGET_ID` | `BIGINT` | Target identifier. |
| `META_SPACE` | `BIGINT` | Metadata space. |
| `USED_SPACE` | `BIGINT` | Used space. |
| `AGEABLE_SPACE` | `BIGINT` | Ageable space. |
| `FREE_SPACE` | `BIGINT` | Free space. |

#### 6.8.14. V$MEM_TABLESPACE_CHECKPOINT_PATHS

This view shows the directory path of the database image files in which changed pages (dirty pages) are recorded during checkpointing for a tablespace.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `CHECKPOINT_PATH` | `VARCHAR(512)` | Checkpoint path. |

#### 6.8.15. V$MEM_TABLESPACE_STATUS_DESC

This view provides descriptions of values that indicate the memory tablespace status. These are the values that the SPACE_STATUS column in the V$MEM_TABLESPACES view can have.

| Column | Type | Description |
|---|---|---|
| `STATUS` | `INTEGER` | Tablespace state. |
| `STATUS_DESC` | `VARCHAR(64)` | STATUS description. |

### 6.9. Replication

#### 6.9.1. V$REPEXEC

This view displays information related to the replication manager.

| Column | Type | Description |
|---|---|---|
| `PORT` | `INTEGER` | Port. |
| `MAX_SENDER_COUNT` | `INTEGER` | Number of maximum senders. |
| `MAX_RECEIVER_COUNT` | `INTEGER` | Number of maximum receivers. |

#### 6.9.2. V$REPGAP

This shows the difference between the most recently created log record and the log record currently being processed by the replication Sender. Please note that this information is only available while the replication Sender thread is active.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `START_FLAG` | `BIGINT` | Start flag. |
| `REP_LAST_SN` | `BIGINT` | REP last sequence number. |
| `REP_SN` | `BIGINT` | REP sequence number. |
| `REP_GAP` | `BIGINT` | REP gap. |
| `REP_GAP_SIZE` | `BIGINT` | REP gap size. |
| `READ_LFG_ID` | `INTEGER` | Read LFG identifier. |
| `READ_FILE_NO` | `INTEGER` | Read file number. |
| `READ_OFFSET` | `INTEGER` | Read offset. |

#### 6.9.3. V$REPGAP_PARALLEL

This view shows the difference between the most recently created log record and the log record currently being processed by replication Sender threads working in parallel. Please note that this information is only available when multiple replication Sender threads are working in parallel.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `CURRENT_TYPE` | `VARCHAR(9)` | Current type. |
| `REP_LAST_SN` | `BIGINT` | REP last sequence number. |
| `REP_SN` | `BIGINT` | REP sequence number. |
| `REP_GAP` | `BIGINT` | REP gap. |
| `REP_GAP_SIZE` | `BIGINT` | REP gap size. |
| `READ_LFG_ID` | `INTEGER` | Read LFG identifier. |
| `READ_FILE_NO` | `INTEGER` | Read file number. |
| `READ_OFFSET` | `INTEGER` | Read offset. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |

#### 6.9.4. V$REPLOGBUFFER

This view displays information about the state of the log buffer used by the replication Sender while the replication Sender thread is working.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `BUFFER_MIN_SN` | `BIGINT` | Buffer minimum sequence number. |
| `READ_SN` | `BIGINT` | Read sequence number. |
| `BUFFER_MAX_SN` | `BIGINT` | Buffer maximum sequence number. |

#### 6.9.5. V$REPOFFLINE_STATUS

This view shows the status of offline replication.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `STATUS` | `BIGINT` | Replication offline state. |
| `SUCCESS_TIME` | `INTEGER` | Success time. |

#### 6.9.6. V$REPRECEIVER

This view displays information about the replication Receiver.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `MY_IP` | `VARCHAR(64)` | Own IP. |
| `MY_PORT` | `INTEGER` | Own port. |
| `PEER_IP` | `VARCHAR(64)` | Peer IP. |
| `PEER_PORT` | `INTEGER` | Peer port. |
| `APPLY_XSN` | `BIGINT` | Apply XSN. |
| `INSERT_SUCCESS_COUNT` | `BIGINT` | Number of insert success. |
| `INSERT_FAILURE_COUNT` | `BIGINT` | Number of insert failures. |
| `UPDATE_SUCCESS_COUNT` | `BIGINT` | Number of update success. |
| `UPDATE_FAILURE_COUNT` | `BIGINT` | Number of update failures. |
| `DELETE_SUCCESS_COUNT` | `BIGINT` | Number of delete success. |
| `DELETE_FAILURE_COUNT` | `BIGINT` | Number of delete failures. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `SQL_APPLY_TABLE_COUNT` | `INTEGER` | Number of SQL apply tables. |
| `APPLIER_INIT_BUFFER_USAGE` | `BIGINT` | Applier initial buffer usage. |

#### 6.9.7. V$REPRECEIVER_COLUMN

This view shows information about columns that are replication targets used by the replication Receiver.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `PARTITION_NAME` | `VARCHAR(128)` | Partition name. |
| `COLUMN_NAME` | `VARCHAR(128)` | Column name. |
| `APPLY_MODE` | `INTEGER` | Apply mode. |

#### 6.9.8. V$REPRECEIVER_PARALLEL

This view displays information about replication Receiver threads working in parallel.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `MY_IP` | `VARCHAR(64)` | Own IP. |
| `MY_PORT` | `INTEGER` | Own port. |
| `PEER_IP` | `VARCHAR(64)` | Peer IP. |
| `PEER_PORT` | `INTEGER` | Peer port. |
| `APPLY_XSN` | `BIGINT` | Apply XSN. |
| `INSERT_SUCCESS_COUNT` | `BIGINT` | Number of insert success. |
| `INSERT_FAILURE_COUNT` | `BIGINT` | Number of insert failures. |
| `UPDATE_SUCCESS_COUNT` | `BIGINT` | Number of update success. |
| `UPDATE_FAILURE_COUNT` | `BIGINT` | Number of update failures. |
| `DELETE_SUCCESS_COUNT` | `BIGINT` | Number of delete success. |
| `DELETE_FAILURE_COUNT` | `BIGINT` | Number of delete failures. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |

#### 6.9.9. V$REPRECEIVER_PARALLEL_APPLY

This view displays information about replication applier threads.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `PARALLEL_APPLIER_INDEX` | `INTEGER` | Parallel applier index. |
| `APPLY_XSN` | `BIGINT` | Apply XSN. |
| `INSERT_SUCCESS_COUNT` | `BIGINT` | Number of insert success. |
| `INSERT_FAILURE_COUNT` | `BIGINT` | Number of insert failures. |
| `UPDATE_SUCCESS_COUNT` | `BIGINT` | Number of update success. |
| `UPDATE_FAILURE_COUNT` | `BIGINT` | Number of update failures. |
| `DELETE_SUCCESS_COUNT` | `BIGINT` | Number of delete success. |
| `DELETE_FAILURE_COUNT` | `BIGINT` | Number of delete failures. |
| `STATUS` | `VARCHAR(10)` | Parallel replication apply state. |

#### 6.9.10. V$REPRECEIVER_STATISTICS

This view shows statistical information about the time that it takes for replication Receivers to perform various tasks. When the TIMED_STATISTICS property is set to 1, cumulative statistics are maintained in this view. The interval at which this statistical information is updated is determined by the TIMER_THREAD_RESOLUTION and TIMER_RUNNING_LEVEL properties.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `RECV_XLOG` | `BIGINT` | Receive transaction log. |
| `CONVERT_ENDIAN` | `BIGINT` | Convert endianness. |
| `BEGIN_TRANSACTION` | `BIGINT` | Begin transaction. |
| `COMMIT_TRANSACTION` | `BIGINT` | Commit transaction. |
| `ABORT_TRANSACTION` | `BIGINT` | Abort transaction. |
| `OPEN_TABLE_CURSOR` | `BIGINT` | Open table cursor. |
| `CLOSE_TABLE_CURSOR` | `BIGINT` | Close table cursor. |
| `INSERT_ROW` | `BIGINT` | Insert row. |
| `UPDATE_ROW` | `BIGINT` | Update row. |
| `DELETE_ROW` | `BIGINT` | Delete row. |
| `OPEN_LOB_CURSOR` | `BIGINT` | Open LOB cursor. |
| `PREPARE_LOB_WRITING` | `BIGINT` | Prepare LOB writing. |
| `WRITE_LOB_PIECE` | `BIGINT` | Write LOB piece. |
| `FINISH_LOB_WRITE` | `BIGINT` | Finish LOB write. |
| `CLOSE_LOB_CURSOR` | `BIGINT` | Close LOB cursor. |
| `COMPARE_IMAGE` | `BIGINT` | Comparison image. |
| `SEND_ACK` | `BIGINT` | Send acknowledgement. |

#### 6.9.11. V$REPRECEIVER_TRANSTBL

This view displays information about the replication Receiver’s transaction table.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `LOCAL_TID` | `BIGINT` | Local transaction identifier. |
| `REMOTE_TID` | `BIGINT` | Remote transaction identifier. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `BEGIN_SN` | `BIGINT` | Begin sequence number. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `PARALLEL_APPLIER_INDEX` | `INTEGER` | Parallel applier index. |

#### 6.9.12. V$REPRECEIVER_TRANSTBL_PARALLEL

This view displays information about transaction tables used by multiple replication Receiver threads working in parallel.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `LOCAL_TID` | `BIGINT` | Local transaction identifier. |
| `REMOTE_TID` | `BIGINT` | Remote transaction identifier. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `BEGIN_SN` | `BIGINT` | Begin sequence number. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |

#### 6.9.13. V$REPRECOVERY

This view shows information pertaining to recovery using replication.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `STATUS` | `INTEGER` | Replication recovery state. |
| `START_XSN` | `BIGINT` | Start XSN. |
| `XSN` | `BIGINT` | XSN. |
| `END_XSN` | `BIGINT` | End XSN. |
| `RECOVERY_SENDER_IP` | `VARCHAR(64)` | Recovery sender IP. |
| `PEER_IP` | `VARCHAR(64)` | Peer IP. |
| `RECOVERY_SENDER_PORT` | `INTEGER` | Recovery sender port. |
| `PEER_PORT` | `INTEGER` | Peer port. |

#### 6.9.14. V$REPSENDER

This view displays information about the replication Sender.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `START_FLAG` | `BIGINT` | Start flag. |
| `NET_ERROR_FLAG` | `BIGINT` | Network error flag. |
| `XSN` | `BIGINT` | XSN. |
| `COMMIT_XSN` | `BIGINT` | Commit XSN. |
| `STATUS` | `BIGINT` | Replication sender state. |
| `SENDER_IP` | `VARCHAR(64)` | Sender IP. |
| `PEER_IP` | `VARCHAR(64)` | Peer IP. |
| `SENDER_PORT` | `INTEGER` | Sender port. |
| `PEER_PORT` | `INTEGER` | Peer port. |
| `READ_LOG_COUNT` | `BIGINT` | Number of read logs. |
| `SEND_LOG_COUNT` | `BIGINT` | Number of send logs. |
| `REPL_MODE` | `VARCHAR(7)` | Replication mode. |
| `ACT_REPL_MODE` | `VARCHAR(7)` | Action replication mode. |

#### 6.9.15. V$REPSENDER_PARALLEL

This view displays information about replication Sender threads working in parallel.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `CURRENT_TYPE` | `VARCHAR(9)` | Current type. |
| `NET_ERROR_FLAG` | `BIGINT` | Network error flag. |
| `XSN` | `BIGINT` | XSN. |
| `COMMIT_XSN` | `BIGINT` | Commit XSN. |
| `STATUS` | `VARCHAR(15)` | Parallel replication sender state. |
| `SENDER_IP` | `VARCHAR(64)` | Sender IP. |
| `PEER_IP` | `VARCHAR(64)` | Peer IP. |
| `SENDER_PORT` | `INTEGER` | Sender port. |
| `PEER_PORT` | `INTEGER` | Peer port. |
| `READ_LOG_COUNT` | `BIGINT` | Number of read logs. |
| `SEND_LOG_COUNT` | `BIGINT` | Number of send logs. |
| `REPL_MODE` | `VARCHAR(7)` | Replication mode. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |

#### 6.9.16. V$REPSENDER_SENT_LOG_COUNT

This performance view displays the number of logs sent by the replication Sender, sorted by the DML type. The counts are updated as replication logs are sent.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `CURRENT_TYPE` | `VARCHAR(9)` | Current type. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `INSERT_LOG_COUNT` | `INTEGER` | Number of insert logs. |
| `DELETE_LOG_COUNT` | `INTEGER` | Number of delete logs. |
| `UPDATE_LOG_COUNT` | `INTEGER` | Number of update logs. |
| `LOB_LOG_COUNT` | `INTEGER` | Number of LOB logs. |

#### 6.9.17. V$REPSENDER_SENT_LOG_COUNT_PARALLEL

This performance view displays the number of logs sent by the replication Sender, sorted by DML type. The counts are updated as replication logs are sent.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `CURRENT_TYPE` | `VARCHAR(9)` | Current type. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `INSERT_LOG_COUNT` | `INTEGER` | Number of insert logs. |
| `DELETE_LOG_COUNT` | `INTEGER` | Number of delete logs. |
| `UPDATE_LOG_COUNT` | `INTEGER` | Number of update logs. |
| `LOB_LOG_COUNT` | `INTEGER` | Number of LOB logs. |

#### 6.9.18. V$REPSENDER_STATISTICS

This view shows statistical information about the time that it takes for replication Senders to perform various tasks. When the TIMED_STATISTICS property is set to 1, cumulative statistics are maintained in this view. The interval at which this statistical information is updated is determined by the TIMER_THREAD_RESOLUTION and TIMER_RUNNING_LEVEL properties.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `WAIT_NEW_LOG` | `BIGINT` | Wait new log. |
| `READ_LOG_FROM_REPLBUFFER` | `BIGINT` | Read log replication buffer. |
| `READ_LOG_FROM_FILE` | `BIGINT` | Log file from which reading starts. |
| `CHECK_USEFUL_LOG` | `BIGINT` | Check useful log. |
| `ANALYZE_LOG` | `BIGINT` | Analyze log. |
| `SEND_XLOG` | `BIGINT` | Send transaction log. |
| `RECV_ACK` | `BIGINT` | Receive acknowledgement. |
| `SET_ACKEDVALUE` | `BIGINT` | Set acknowledged value. |

#### 6.9.19. V$REPSENDER_TRANSTBL

This view displays information about the replication Sender’s transaction table.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `START_FLAG` | `BIGINT` | Start flag. |
| `LOCAL_TID` | `BIGINT` | Local transaction identifier. |
| `REMOTE_TID` | `BIGINT` | Remote transaction identifier. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `BEGIN_SN` | `BIGINT` | Begin sequence number. |

#### 6.9.20. V$REPSENDER_TRANSTBL_PARALLEL

This view displays information about transaction tables used by multiple replication Sender threads working in parallel.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `CURRENT_TYPE` | `VARCHAR(9)` | Current type. |
| `LOCAL_TID` | `BIGINT` | Local transaction identifier. |
| `REMOTE_TID` | `BIGINT` | Remote transaction identifier. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `BEGIN_SN` | `BIGINT` | Begin sequence number. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |

#### 6.9.21. V$REPSYNC

This view displays information about tables that are synchronized using replication.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `SYNC_TABLE` | `VARCHAR(128)` | Synchronization table. |
| `SYNC_PARTITION` | `VARCHAR(128)` | Synchronization partition. |
| `SYNC_RECORD_COUNT` | `BIGINT` | Number of synchronization records. |
| `SYNC_SN` | `BIGINT` | Synchronization sequence number. |

### 6.10. DB Link

#### 6.10.1. V$DBLINK_ALTILINKER_STATUS

This view shows status information about the AltiLinker process for the database link.

| Column | Type | Description |
|---|---|---|
| `STATUS` | `INTEGER` | AltiLinker state. |
| `SESSION_COUNT` | `INTEGER` | Number of sessions. |
| `REMOTE_SESSION_COUNT` | `INTEGER` | Number of remote sessions. |
| `JVM_MEMORY_POOL_MAX_SIZE` | `INTEGER` | JVM memory pool maximum size. |
| `JVM_MEMORY_USAGE` | `BIGINT` | JVM memory usage. |
| `START_TIME` | `VARCHAR(128)` | Start time. |

#### 6.10.2. V$DBLINK_DATABASE_LINK_INFO

This view displays information about the database link object existing in the database.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Database Link identifier. |
| `STATUS` | `INTEGER` | Object state. |
| `REFERENCE_COUNT` | `INTEGER` | Number of references. |

#### 6.10.3. V$DBLINK_GLOBAL_TRANSACTION_INFO

This view displays information about global transactions being executed through the current database link.

| Column | Type | Description |
|---|---|---|
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `STATUS` | `INTEGER` | Object state. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `REMOTE_TRANSACTION_COUNT` | `INTEGER` | Number of remote transactions. |
| `TRANSACTION_LEVEL` | `INTEGER` | Transaction level. |
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |

#### 6.10.4. V$DBLINK_LINKER_CONTROL_SESSION_INFO

This view displays status information about the Linker Control Session which is singularly created for the control operations between the DBVM server and the AltiLinker process.

| Column | Type | Description |
|---|---|---|
| `STATUS` | `INTEGER` | Object state. |
| `REFERENCE_COUNT` | `INTEGER` | Number of references. |

#### 6.10.5. V$DBLINK_LINKER_DATA_SESSION_INFO

This view displays the status information about Linker Data Sessions created for the execution of data operations between the DBVM server and the AltiLinker process.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Database Link data session identifier. |
| `STATUS` | `INTEGER` | Object state. |
| `LOCAL_TRANSACTION_ID` | `INTEGER` | Local transaction identifier. |
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |

#### 6.10.6. V$DBLINK_LINKER_SESSION_INFO

This view displays how many Linker Control Sessions and Linker Data Sessions exist between the DBVM server and the AltiLinker process.

| Column | Type | Description |
|---|---|---|
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `STATUS` | `INTEGER` | Object state. |
| `SESSION_TYPE` | `VARCHAR(7)` | Session type. |

#### 6.10.7. V$DBLINK_NOTIFIER_TRANSACTION_INFO

This view displays information on the distributed transaction AltiLinker is processing.

| Column | Type | Description |
|---|---|---|
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `XID` | `VARCHAR(256)` | XID. |
| `TRANSACTION_RESULT` | `VARCHAR(10)` | Transaction result. |
| `TARGET_INFO` | `VARCHAR(40)` | Target information. |

#### 6.10.8. V$DBLINK_REMOTE_STATEMENT_INFO

This view displays information about information of the query occurred in the remote server when using the database link.

| Column | Type | Description |
|---|---|---|
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `REMOTE_TRANSACTION_ID` | `INTEGER` | Remote transaction identifier. |
| `STATEMENT_ID` | `BIGINT` | Statement identifier. |
| `QUERY` | `VARCHAR(32000)` | Query text. |
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |

#### 6.10.9. V$DBLINK_REMOTE_TRANSACTION_INFO

This view displays information about all remote transactions being executed on the remote node through the database link.

| Column | Type | Description |
|---|---|---|
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `REMOTE_TRANSACTION_ID` | `INTEGER` | Remote transaction identifier. |
| `TARGET_INFO` | `VARCHAR(40)` | Target information. |
| `STATUS` | `INTEGER` | Object state. |
| `XID` | `VARCHAR(256)` | XID. |
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |

#### 6.10.10. V$SHARD_NOTIFIER_TRANSACTION_INFO

This view displays distributed transactions processed by the shard notifier.

| Column | Type | Description |
|---|---|---|
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `GLOBAL_XID` | `VARCHAR(256)` | Global XID. |
| `XID` | `VARCHAR(256)` | XID. |
| `REQUEST_TRANSACTION` | `INTEGER` | Request transaction. |
| `TRANSACTION_RESULT` | `VARCHAR(10)` | Transaction result. |
| `TARGET_INFO` | `VARCHAR(40)` | Target information. |
| `TRANSACTION_STATE` | `INTEGER` | Transaction state. |
| `COMMIT_SCN` | `BIGINT` | Commit SCN. |

#### 6.10.11. V$SPROPERTY

This view displays shard properties, including values read from the properties file.

| Column | Type | Description |
|---|---|---|
| `SID` | `VARCHAR(256)` | SID. |
| `NAME` | `VARCHAR(256)` | System property name. |
| `STOREDCOUNT` | `INTEGER` | Stored value count. |
| `ATTR` | `BIGINT` | Attribute. |
| `MIN` | `VARCHAR(256)` | Minimum. |
| `MAX` | `VARCHAR(256)` | Maximum. |
| `ISSPECIFIED` | `CHAR(5)` | Isspecified. |
| `VALUE1` | `VARCHAR(256)` | Value 1. |
| `VALUE2` | `VARCHAR(256)` | Value 2. |
| `VALUE3` | `VARCHAR(256)` | Value 3. |
| `VALUE4` | `VARCHAR(256)` | Value 4. |
| `VALUE5` | `VARCHAR(256)` | Value 5. |
| `VALUE6` | `VARCHAR(256)` | Value 6. |
| `VALUE7` | `VARCHAR(256)` | Value 7. |
| `VALUE8` | `VARCHAR(256)` | Value 8. |

### 6.11. Diagnostics and other

#### 6.11.1. V$ACCESS_LIST

This view displays access permission or deny information on specific IP packets accessing to DBVM.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Access rule identifier. |
| `OPERATION` | `VARCHAR(6)` | Operation. |
| `ADDRESS` | `VARCHAR(40)` | Address. |
| `MASK` | `VARCHAR(16)` | Mask. |
| `LIMIT` | `INTEGER` | Limit. |
| `CONNECTED` | `INTEGER` | Connected. |

#### 6.11.2. V$ARCHIVE

This view displays the information related to archiving and backups.

| Column | Type | Description |
|---|---|---|
| `LFG_ID` | `INTEGER` | LFG identifier. |
| `ARCHIVE_MODE` | `BIGINT` | Archive mode. |
| `ARCHIVE_THR_RUNNING` | `BIGINT` | Archive thread running. |
| `ARCHIVE_DEST` | `VARCHAR(1024)` | Archive destination. |
| `NEXTLOGFILE_TO_ARCH` | `INTEGER` | Next log file for archiving. |
| `OLDEST_ACTIVE_LOGFILE` | `INTEGER` | Oldest active log file. |
| `CURRENT_LOGFILE` | `INTEGER` | Current log file. |

#### 6.11.3. V$BACKUP_INFO

This view displays information about all incremental backups performed until now.

| Column | Type | Description |
|---|---|---|
| `BEGIN_BACKUP_TIME` | `CHAR(24)` | Begin backup time. |
| `END_BACKUP_TIME` | `CHAR(24)` | End backup time. |
| `INCREMENTAL_BACKUP_CHUNK_COUNT` | `INTEGER` | Number of incremental backup chunks. |
| `BACKUP_TARGET` | `INTEGER` | Backup target. |
| `BACKUP_LEVEL` | `INTEGER` | Backup level. |
| `BACKUP_TYPE` | `INTEGER` | Backup type. |
| `TABLESPACE_ID` | `INTEGER` | Tablespace identifier. |
| `FILE_ID` | `INTEGER` | File identifier. |
| `BACKUP_TAG` | `CHAR(128)` | Backup tag. |
| `BACKUP_FILE` | `CHAR(512)` | Backup file. |

#### 6.11.4. V$OBSOLETE_BACKUP_INFO

This view displays information about backups which are no longer required to be retained.

| Column | Type | Description |
|---|---|---|
| `BEGIN_BACKUP_TIME` | `CHAR(24)` | Begin backup time. |
| `END_BACKUP_TIME` | `CHAR(24)` | End backup time. |
| `INCREMENTAL_BACKUP_CHUNK_COUNT` | `INTEGER` | Number of incremental backup chunks. |
| `BACKUP_TARGET` | `INTEGER` | Backup target. |
| `BACKUP_LEVEL` | `INTEGER` | Backup level. |
| `BACKUP_TYPE` | `INTEGER` | Backup type. |
| `TABLESPACE_ID` | `INTEGER` | Tablespace identifier. |
| `FILE_ID` | `INTEGER` | File identifier. |
| `BACKUP_TAG` | `CHAR(128)` | Backup tag. |
| `BACKUP_FILE` | `CHAR(512)` | Backup file. |

#### 6.11.5. V$CATALOG

This view displays information about the structure of the tables that exist in the database.

| Column | Type | Description |
|---|---|---|
| `TABLE_OID` | `BIGINT` | Table OID. |
| `COLUMN_CNT` | `INTEGER` | Number of columns. |
| `COLUMN_VAR_SLOT_CNT` | `INTEGER` | Number of column variable slots. |
| `INDEX_CNT` | `INTEGER` | Number of indexes. |
| `INDEX_VAR_SLOT_CNT` | `INTEGER` | Number of index variable slots. |

#### 6.11.6. V$ALLCOLUMN

This view displays information about the columns in all performance views.

| Column | Type | Description |
|---|---|---|
| `TABLENAME` | `VARCHAR(39)` | Table name. |
| `COLNAME` | `VARCHAR(39)` | Column name. |

#### 6.11.7. V$TABLE

This view lists performance views.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(39)` | Performance view name. |
| `SLOTSIZE` | `INTEGER` | Slot size. |
| `COLUMNCOUNT` | `SMALLINT` | Column count. |

#### 6.11.8. V$INDEX

This view displays information about the indexes that currently exist in the database.

| Column | Type | Description |
|---|---|---|
| `TABLE_OID` | `BIGINT` | Table OID. |
| `INDEX_SEG_PID` | `INTEGER` | Index segment PID. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEXTYPE` | `VARCHAR(7)` | Index type. |

#### 6.11.9. V$SEQ

This view displays sequence-related information.

| Column | Type | Description |
|---|---|---|
| `SEQ_OID` | `BIGINT` | Sequence OID. |
| `CURRENT_SEQ` | `BIGINT` | Current sequence. |
| `START_SEQ` | `BIGINT` | Start sequence. |
| `INCREMENT_SEQ` | `BIGINT` | Increment sequence. |
| `CACHE_SIZE` | `BIGINT` | Cache size. |
| `MAX_SEQ` | `BIGINT` | Maximum sequence. |
| `MIN_SEQ` | `BIGINT` | Minimum sequence. |
| `IS_CYCLE` | `VARCHAR(7)` | Cycle flag. |

#### 6.11.10. V$LIBRARY

This view provides information of dynamically loaded library in C/C++ internal procedure. The user can check whether the desired library is properly loaded with the library information.

| Column | Type | Description |
|---|---|---|
| `FILE_SPEC` | `CHAR(4000)` | File specification. |
| `REFERENCE_COUNT` | `INTEGER` | Number of references. |
| `FILE_SIZE` | `INTEGER` | File size. |
| `CREATE_TIME` | `VARCHAR(48)` | Create time. |
| `OPEN_TIME` | `VARCHAR(48)` | Open time. |

#### 6.11.11. V$TRACELOG

This view displays information related to message logging, for use in leaving records related to internal database operation.

| Column | Type | Description |
|---|---|---|
| `MODULE_NAME` | `VARCHAR(16)` | Module name. |
| `TRCLEVEL` | `INTEGER` | Trace level. |
| `FLAG` | `VARCHAR(8)` | Flag. |
| `POWLEVEL` | `BIGINT` | Power level. |
| `DESCRIPTION` | `VARCHAR(64)` | Description. |

#### 6.11.12. V$DBMS_STATS

This view displays statistical information about the whole database.

| Column | Type | Description |
|---|---|---|
| `DATE` | `CHAR(48)` | Date. |
| `SAMPLE_SIZE` | `DOUBLE` | Sample size. |
| `NUM_ROW_CHANGE` | `BIGINT` | Number row change. |
| `TYPE` | `CHAR(1)` | Statistics type. |
| `SREAD_TIME` | `DOUBLE` | SREAD time. |
| `MREAD_TIME` | `DOUBLE` | MREAD time. |
| `MREAD_PAGE_COUNT` | `BIGINT` | Number of MREAD pages. |
| `HASH_TIME` | `DOUBLE` | Hash time. |
| `COMPARE_TIME` | `DOUBLE` | Comparison time. |
| `STORE_TIME` | `DOUBLE` | Store time. |
| `TARGET_ID` | `BIGINT` | Target identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `NUM_ROW` | `BIGINT` | Number row. |
| `NUM_PAGE` | `BIGINT` | Number page. |
| `NUM_DIST` | `BIGINT` | Number distribution. |
| `NUM_NULL` | `BIGINT` | Number null. |
| `AVG_LEN` | `BIGINT` | Average length. |
| `ONE_ROW_READ_TIME` | `DOUBLE` | Time to read one row. |
| `AVG_SLOT_COUNT` | `BIGINT` | Average slot count. |
| `INDEX_HEIGHT` | `BIGINT` | Index height. |
| `CLUSTERING_FACTOR` | `BIGINT` | Clustering factor. |
| `MIN` | `CHAR(48)` | Minimum. |
| `MAX` | `CHAR(48)` | Maximum. |
| `META_SPACE` | `BIGINT` | Metadata space. |
| `USED_SPACE` | `BIGINT` | Used space. |
| `AGEABLE_SPACE` | `BIGINT` | Ageable space. |
| `FREE_SPACE` | `BIGINT` | Free space. |

#### 6.11.13. V$DIRECT_PATH_INSERT

This view displays historical statistics on direct-path uploads.

| Column | Type | Description |
|---|---|---|
| `COMMIT_TX_COUNT` | `BIGINT` | Number of commit transactions. |
| `ABORT_TX_COUNT` | `BIGINT` | Number of abort transactions. |
| `INSERT_ROW_COUNT` | `BIGINT` | Number of insert rows. |
| `ALLOC_BUFFER_PAGE_TRY_COUNT` | `BIGINT` | Number of allocated buffer page tries. |
| `ALLOC_BUFFER_PAGE_FAIL_COUNT` | `BIGINT` | Number of allocated buffer page failures. |

#### 6.11.14. V$EXTPROC_AGENT

This view displays information about the agent process created for external procedure execution.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `PID` | `INTEGER` | PID. |
| `SOCK_FILE` | `VARCHAR(64)` | Socket file. |
| `CREATED` | `INTEGER` | Creation time. |
| `LAST_RECEIVED` | `INTEGER` | Last received. |
| `LAST_SENT` | `INTEGER` | Last sent. |
| `STATE` | `VARCHAR(11)` | External procedure agent state. |

#### 6.11.15. V$QUEUE_DELETE_OFF

This view lists tables for which row deletion is disabled.

| Column | Type | Description |
|---|---|---|
| `TABLE_OID` | `BIGINT` | Table OID. |

#### 6.11.16. V$STATNAME

This view shows the numeric identifiers and names of statistics, and is the basis for V$SYSSTAT, which shows the overall statistics for the system, and V$SESSTAT, which shows the statistics for individual sessions.

| Column | Type | Description |
|---|---|---|
| `SEQNUM` | `INTEGER` | Sequence number. |
| `NAME` | `VARCHAR(128)` | Statistic name. |

#### 6.11.17. V$SYSSTAT

This view shows the status of the system. It should be noted that the shown value may be out of date, because the status values are updated every 3 seconds based on the data for all sessions.

| Column | Type | Description |
|---|---|---|
| `SEQNUM` | `INTEGER` | Sequence number. |
| `NAME` | `VARCHAR(128)` | System statistic name. |
| `VALUE` | `BIGINT` | Metric value. |

## 7. S$ views (sharding)

`S$` views show the state of shard nodes: connections, transactions, waits, locks and properties. They are available when sharding is enabled, are read-only, and their composition can change between versions.

### 7.1. S$ catalog

#### 7.1.1. S$CONNECTION_INFO

This view displays connection information for shard nodes.

| Column | Type | Description |
|---|---|---|
| `NODE_ID` | `INTEGER` | Node identifier. |
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `COMM_NAME` | `VARCHAR(64)` | Communication name. |
| `TOUCH_COUNT` | `INTEGER` | Number of touches. |
| `LINK_FAILURE` | `INTEGER` | Link failure. |

#### 7.1.2. S$DIST_LOCK_WAIT

This view displays distributed lock waits and deadlock detection information for shard transactions.

| Column | Type | Description |
|---|---|---|
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `SHARD_PIN` | `VARCHAR(20)` | Shard PIN. |
| `DISTRIBUTION_FIRST_STMT_SCN` | `VARCHAR(29)` | Distribution first statement SCN. |
| `DISTRIBUTION_FIRST_STMT_TIME` | `VARCHAR(64)` | Distribution first statement time. |
| `DISTRIBUTION_LEVEL` | `INTEGER` | Distribution level. |
| `WAIT_FOR_TRANS_ID` | `BIGINT` | Wait transaction identifier. |
| `WAIT_FOR_SHARD_PIN` | `VARCHAR(20)` | Shard PIN wait. |
| `WAIT_FOR_DISTRIBUTION_FIRST_STMT_SCN` | `VARCHAR(29)` | Wait distribution first statement SCN. |
| `WAIT_FOR_DISTRIBUTION_FIRST_STMT_TIME` | `VARCHAR(64)` | Wait distribution first statement time. |
| `WAIT_FOR_DISTRIBUTION_LEVEL` | `INTEGER` | Wait distribution level. |
| `DISTRIBUTION_DEADLOCK_DETECTION` | `VARCHAR(64)` | Distribution deadlock detection. |
| `DISTRIBUTION_DEADLOCK_WAIT_TIME` | `BIGINT` | Distribution deadlock wait time. |
| `DISTRIBUTION_DEADLOCK_ELAPSED_TIME` | `BIGINT` | Distribution deadlock elapsed time. |

#### 7.1.3. S$LOCK_WAIT

This view displays lock waits between shard transactions.

| Column | Type | Description |
|---|---|---|
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `SHARD_PIN` | `VARCHAR(20)` | Shard PIN. |
| `DISTRIBUTION_FIRST_STMT_SCN` | `VARCHAR(29)` | Distribution first statement SCN. |
| `DISTRIBUTION_FIRST_STMT_TIME` | `VARCHAR(64)` | Distribution first statement time. |
| `DISTRIBUTION_LEVEL` | `INTEGER` | Distribution level. |
| `WAIT_FOR_TRANS_ID` | `BIGINT` | Wait transaction identifier. |
| `WAIT_FOR_SHARD_PIN` | `VARCHAR(20)` | Shard PIN wait. |
| `WAIT_FOR_DISTRIBUTION_FIRST_STMT_SCN` | `VARCHAR(29)` | Wait distribution first statement SCN. |
| `WAIT_FOR_DISTRIBUTION_FIRST_STMT_TIME` | `VARCHAR(64)` | Wait distribution first statement time. |
| `WAIT_FOR_DISTRIBUTION_LEVEL` | `INTEGER` | Wait distribution level. |

#### 7.1.4. S$PENDING_WAIT

This view displays pending waits of shard transactions.

| Column | Type | Description |
|---|---|---|
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `SHARD_PIN` | `VARCHAR(20)` | Shard PIN. |
| `WAIT_FOR_TRANS_ID` | `BIGINT` | Wait transaction identifier. |
| `WAIT_FOR_XID` | `VARCHAR(256)` | Wait XID. |
| `WAIT_FOR_SHARD_PIN` | `VARCHAR(20)` | Shard PIN wait. |

#### 7.1.5. S$PROPERTY

This view displays properties of shard nodes.

| Column | Type | Description |
|---|---|---|
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `NAME` | `VARCHAR(256)` | Property name. |
| `STOREDCOUNT` | `INTEGER` | Stored value count. |
| `ATTR` | `BIGINT` | Attribute. |
| `MIN` | `VARCHAR(256)` | Minimum. |
| `MAX` | `VARCHAR(256)` | Maximum. |
| `VALUE1` | `VARCHAR(256)` | Value 1. |
| `VALUE2` | `VARCHAR(256)` | Value 2. |
| `VALUE3` | `VARCHAR(256)` | Value 3. |
| `VALUE4` | `VARCHAR(256)` | Value 4. |
| `VALUE5` | `VARCHAR(256)` | Value 5. |
| `VALUE6` | `VARCHAR(256)` | Value 6. |
| `VALUE7` | `VARCHAR(256)` | Value 7. |
| `VALUE8` | `VARCHAR(256)` | Value 8. |

#### 7.1.6. S$SESSION

This view displays sessions on shard nodes.

| Column | Type | Description |
|---|---|---|
| `ID` | `VARCHAR(20)` | Session identifier. |
| `SHARD_META_NUMBER` | `BIGINT` | Shard metadata number. |
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `SHARD_CLIENT` | `VARCHAR(1)` | Shard client. |
| `SHARD_SESSION_TYPE` | `VARCHAR(1)` | Shard session type. |
| `SESSION_ID` | `BIGINT` | Session identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `TASK_STATE` | `VARCHAR(11)` | Task state. |
| `COMM_NAME` | `VARCHAR(64)` | Communication name. |
| `XA_SESSION_FLAG` | `INTEGER` | XA session flag. |
| `XA_ASSOCIATE_FLAG` | `INTEGER` | XA associate flag. |
| `QUERY_TIME_LIMIT` | `BIGINT` | Query time limit. |
| `DDL_TIME_LIMIT` | `BIGINT` | DDL time limit. |
| `FETCH_TIME_LIMIT` | `BIGINT` | Fetch time limit. |
| `UTRANS_TIME_LIMIT` | `BIGINT` | UTRANS time limit. |
| `IDLE_TIME_LIMIT` | `BIGINT` | Idle time limit. |
| `IDLE_START_TIME` | `INTEGER` | Idle start time. |
| `ACTIVE_FLAG` | `INTEGER` | Active flag. |
| `OPENED_STMT_COUNT` | `INTEGER` | Number of open statements. |
| `CLIENT_PACKAGE_VERSION` | `VARCHAR(40)` | Client package version. |
| `CLIENT_PROTOCOL_VERSION` | `VARCHAR(40)` | Client protocol version. |
| `CLIENT_PID` | `BIGINT` | Client PID. |
| `CLIENT_TYPE` | `VARCHAR(40)` | Client type. |
| `CLIENT_APP_INFO` | `VARCHAR(128)` | Client application information. |
| `CLIENT_NLS` | `VARCHAR(40)` | Client NLS settings. |
| `DB_USERNAME` | `VARCHAR(128)` | Database user name. |
| `DB_USERID` | `INTEGER` | Database user identifier. |
| `DEFAULT_TBSID` | `BIGINT` | Default tablespace identifier. |
| `DEFAULT_TEMP_TBSID` | `BIGINT` | Default temporary tablespace identifier. |
| `SYSDBA_FLAG` | `INTEGER` | SYSDBA flag. |
| `AUTOCOMMIT_FLAG` | `INTEGER` | Autocommit flag. |
| `SESSION_STATE` | `VARCHAR(13)` | Session state. |
| `ISOLATION_LEVEL` | `INTEGER` | Isolation level. |
| `REPLICATION_MODE` | `INTEGER` | Replication mode. |
| `TRANSACTION_MODE` | `INTEGER` | Transaction mode. |
| `COMMIT_WRITE_WAIT_MODE` | `INTEGER` | Commit write wait mode. |
| `OPTIMIZER_MODE` | `INTEGER` | Optimizer mode. |
| `HEADER_DISPLAY_MODE` | `INTEGER` | Header display mode. |
| `CURRENT_STMT_ID` | `INTEGER` | Current statement identifier. |
| `STACK_SIZE` | `INTEGER` | Stack size. |
| `DEFAULT_DATE_FORMAT` | `VARCHAR(64)` | Default date format. |
| `TRX_UPDATE_MAX_LOGSIZE` | `BIGINT` | Transaction update maximum log size. |
| `PARALLEL_DML_MODE` | `INTEGER` | Parallel DML mode. |
| `LOGIN_TIME` | `INTEGER` | Login time. |
| `FAILOVER_SOURCE` | `VARCHAR(256)` | Failover source. |
| `NLS_TERRITORY` | `VARCHAR(40)` | NLS territory. |
| `NLS_ISO_CURRENCY` | `VARCHAR(40)` | NLS ISO currency. |
| `NLS_CURRENCY` | `VARCHAR(10)` | NLS currency. |
| `NLS_NUMERIC_CHARACTERS` | `VARCHAR(2)` | NLS numeric format characters. |
| `TIME_ZONE` | `VARCHAR(40)` | Time zone. |
| `LOB_CACHE_THRESHOLD` | `INTEGER` | LOB cache threshold. |
| `QUERY_REWRITE_ENABLE` | `VARCHAR(7)` | Query rewrite enablement. |
| `DBLINK_GLOBAL_TRANSACTION_LEVEL` | `INTEGER` | Database link global transaction level. |
| `DBLINK_REMOTE_STATEMENT_AUTOCOMMIT` | `INTEGER` | Database link remote statement autocommit. |
| `MAX_STATEMENTS_PER_SESSION` | `INTEGER` | Maximum statements per session. |
| `SSL_CIPHER` | `VARCHAR(256)` | SSL cipher. |
| `SSL_CERTIFICATE_SUBJECT` | `VARCHAR(256)` | SSL certificate subject. |
| `SSL_CERTIFICATE_ISSUER` | `VARCHAR(256)` | SSL certificate issuer. |
| `MODULE` | `VARCHAR(128)` | Module. |
| `ACTION` | `VARCHAR(128)` | Action. |
| `REPLICATION_DDL_SYNC` | `INTEGER` | Replication DDL synchronization. |
| `REPLICATION_DDL_SYNC_TIMELIMIT` | `BIGINT` | Replication DDL synchronization time limit. |
| `MESSAGE_CALLBACK` | `VARCHAR(7)` | Message callback. |
| `GLOBAL_TRANSACTION_LEVEL` | `INTEGER` | Global transaction level. |
| `ARITHMETIC_OPERATION_MODE` | `INTEGER` | Arithmetic operation mode. |
| `NORMALFORM_MAXIMUM` | `INTEGER` | Maximum normal form. |
| `ST_OBJECT_BUFFER_SIZE` | `INTEGER` | ST object buffer size. |
| `NLS_NCHAR_CONV_EXCP` | `INTEGER` | NLS NCHAR conversion exception. |
| `AUTO_REMOTE_EXEC` | `INTEGER` | Automatic remote execute. |
| `TRCLOG_DETAIL_PREDICATE` | `INTEGER` | Trace log detail predicate. |
| `OPTIMIZER_DISK_INDEX_COST_ADJ` | `INTEGER` | Optimizer disk index cost adjustment. |
| `OPTIMIZER_MEMORY_INDEX_COST_ADJ` | `INTEGER` | Optimizer memory index cost adjustment. |
| `RECYCLEBIN_ENABLE` | `INTEGER` | Recycle bin enable. |
| `RESULT_CACHE_ENABLE` | `INTEGER` | Result cache enable. |
| `TOP_RESULT_CACHE_MODE` | `INTEGER` | Top result cache mode. |
| `OPTIMIZER_AUTO_STATS` | `INTEGER` | Optimizer automatic statistics. |
| `OPTIMIZER_PERFORMANCE_VIEW` | `INTEGER` | Optimizer performance view. |
| `TRCLOG_DETAIL_SHARD` | `INTEGER` | Trace log shard detail. |
| `SERIAL_EXECUTE_MODE` | `INTEGER` | Serial execute mode. |
| `TRCLOG_DETAIL_INFORMATION` | `INTEGER` | Trace log detail information. |
| `TRANSACTIONAL_DDL` | `INTEGER` | Transactional DDL. |
| `GCTX_COORD_SCN` | `BIGINT` | GC context coordinate SCN. |
| `GCTX_PREPARE_SCN` | `BIGINT` | GC context prepare SCN. |
| `GCTX_GLOBAL_COMMIT_SCN` | `BIGINT` | GC context global commit SCN. |
| `GCTX_LAST_SYSTEM_SCN` | `BIGINT` | GC context last system SCN. |
| `SHARD_STATEMENT_RETRY` | `INTEGER` | Shard statement retry. |
| `INDOUBT_FETCH_TIMEOUT` | `INTEGER` | In-doubt fetch timeout. |
| `INDOUBT_FETCH_METHOD` | `INTEGER` | In-doubt fetch method. |
| `LAST_SHARD_META_NUMBER` | `BIGINT` | Last shard metadata number. |
| `RECEIVED_SHARD_META_NUMBER` | `BIGINT` | Received shard metadata number. |
| `SHARD_STMT_EXEC_SEQ` | `INTEGER` | Shard statement execute sequence. |

#### 7.1.7. S$STATEMENT

This view displays SQL statements being executed on shard nodes.

| Column | Type | Description |
|---|---|---|
| `SHARD_SESSION_ID` | `VARCHAR(20)` | Shard session identifier. |
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `SHARD_SESSION_TYPE` | `VARCHAR(1)` | Shard session type. |
| `QUERY_TYPE` | `VARCHAR(1)` | Query type. |
| `ID` | `INTEGER` | Statement identifier. |
| `PARENT_ID` | `INTEGER` | Parent identifier. |
| `CURSOR_TYPE` | `INTEGER` | Cursor type. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `TX_ID` | `BIGINT` | Transaction identifier. |
| `QUERY` | `VARCHAR(16384)` | Query text. |
| `LAST_QUERY_START_TIME` | `INTEGER` | Last query start time. |
| `QUERY_START_TIME` | `INTEGER` | Query start time. |
| `FETCH_START_TIME` | `INTEGER` | Fetch start time. |
| `EXECUTE_STATE` | `VARCHAR(8)` | Execute state. |
| `FETCH_STATE` | `VARCHAR(12)` | Fetch state. |
| `ARRAY_FLAG` | `INTEGER` | Array flag. |
| `ROW_NUMBER` | `INTEGER` | Row number. |
| `EXECUTE_FLAG` | `INTEGER` | Execute flag. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `TOTAL_TIME` | `BIGINT` | Total time. |
| `PARSE_TIME` | `BIGINT` | Parse text time. |
| `VALIDATE_TIME` | `BIGINT` | Validation time. |
| `OPTIMIZE_TIME` | `BIGINT` | Optimize time. |
| `EXECUTE_TIME` | `BIGINT` | Execute time. |
| `FETCH_TIME` | `BIGINT` | Fetch time. |
| `SOFT_PREPARE_TIME` | `BIGINT` | Soft prepare time. |
| `SQL_CACHE_TEXT_ID` | `VARCHAR(64)` | SQL cache text identifier. |
| `SQL_CACHE_PCO_ID` | `INTEGER` | SQL cache PCO identifier. |
| `OPTIMIZER` | `BIGINT` | Optimizer. |
| `COST` | `BIGINT` | Cost. |
| `USED_MEMORY` | `BIGINT` | Used memory. |
| `READ_PAGE` | `BIGINT` | Read page. |
| `WRITE_PAGE` | `BIGINT` | Write page. |
| `GET_PAGE` | `BIGINT` | Get page. |
| `CREATE_PAGE` | `BIGINT` | Create page. |
| `UNDO_READ_PAGE` | `BIGINT` | Rollback read page. |
| `UNDO_WRITE_PAGE` | `BIGINT` | Rollback write page. |
| `UNDO_GET_PAGE` | `BIGINT` | Rollback get page. |
| `UNDO_CREATE_PAGE` | `BIGINT` | Rollback create page. |
| `MEM_CURSOR_FULL_SCAN` | `BIGINT` | Memory cursor full scan. |
| `MEM_CURSOR_INDEX_SCAN` | `BIGINT` | Memory cursor index scan. |
| `DISK_CURSOR_FULL_SCAN` | `BIGINT` | Disk cursor full scan. |
| `DISK_CURSOR_INDEX_SCAN` | `BIGINT` | Disk cursor index scan. |
| `EXECUTE_SUCCESS` | `BIGINT` | Execute success. |
| `EXECUTE_FAILURE` | `BIGINT` | Execute failure. |
| `FETCH_SUCCESS` | `BIGINT` | Fetch success. |
| `FETCH_FAILURE` | `BIGINT` | Fetch failure. |
| `PROCESS_ROW` | `BIGINT` | Process row. |
| `MEMORY_TABLE_ACCESS_COUNT` | `BIGINT` | Number of memory table access. |
| `SEQNUM` | `INTEGER` | Sequence number. |
| `EVENT` | `VARCHAR(128)` | Event. |
| `P1` | `BIGINT` | Parameter 1. |
| `P2` | `BIGINT` | Parameter 2. |
| `P3` | `BIGINT` | Parameter 3. |
| `WAIT_TIME` | `BIGINT` | Wait time. |
| `SECOND_IN_TIME` | `BIGINT` | Second time. |
| `SIMPLE_QUERY` | `INTEGER` | Simple query. |
| `MATHEMATICS_TEMP_MEMORY` | `BIGINT` | Mathematics temporary memory. |
| `GCTX_REQUEST_SCN` | `BIGINT` | GC context request SCN. |
| `DISTRIBUTION_FIRST_STMT_SCN` | `BIGINT` | Distribution first statement SCN. |
| `DISTRIBUTION_FIRST_STMT_TIME` | `BIGINT` | Distribution first statement time. |
| `DISTRIBUTION_LEVEL` | `INTEGER` | Distribution level. |
| `SHARD_PARTIAL_EXEC_TYPE` | `VARCHAR(13)` | Shard partial execute type. |

#### 7.1.8. S$TIME_SCN

This view displays time and system SCN values of shard nodes.

| Column | Type | Description |
|---|---|---|
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `TIME` | `VARCHAR(32)` | Time. |
| `SYSTEM_SCN` | `VARCHAR(29)` | System SCN. |
| `BASE` | `CHAR(1)` | Base. |

#### 7.1.9. S$TRANSACTION

This view displays transactions on shard nodes.

| Column | Type | Description |
|---|---|---|
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `ID` | `BIGINT` | Transaction identifier. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `MEMORY_VIEW_SCN` | `VARCHAR(29)` | Memory view SCN. |
| `MIN_MEMORY_LOB_VIEW_SCN` | `VARCHAR(29)` | Minimum memory LOB view SCN. |
| `DISK_VIEW_SCN` | `VARCHAR(29)` | Disk view SCN. |
| `MIN_DISK_LOB_VIEW_SCN` | `VARCHAR(29)` | Minimum disk LOB view SCN. |
| `LAST_REQUEST_VIEW_SCN` | `VARCHAR(29)` | Last request view SCN. |
| `PREPARE_SCN` | `VARCHAR(29)` | Prepare SCN. |
| `COMMIT_SCN` | `VARCHAR(29)` | Commit SCN. |
| `STATUS` | `BIGINT` | Transaction state. |
| `UPDATE_STATUS` | `BIGINT` | Update state. |
| `LOG_TYPE` | `INTEGER` | Log type. |
| `XA_COMMIT_STATUS` | `BIGINT` | XA commit state. |
| `XA_PREPARED_TIME` | `VARCHAR(64)` | XA prepare time. |
| `FIRST_UNDO_NEXT_LSN_FILENO` | `INTEGER` | First rollback next LSN file number. |
| `FIRST_UNDO_NEXT_LSN_OFFSET` | `INTEGER` | First rollback next LSN offset. |
| `CURRENT_UNDO_NEXT_SN` | `BIGINT` | Next current-undo sequence number. |
| `CURRENT_UNDO_NEXT_LSN_FILENO` | `INTEGER` | Current rollback next LSN file number. |
| `CURRENT_UNDO_NEXT_LSN_OFFSET` | `INTEGER` | Current rollback next LSN offset. |
| `LAST_UNDO_NEXT_LSN_FILENO` | `INTEGER` | Last rollback next LSN file number. |
| `LAST_UNDO_NEXT_LSN_OFFSET` | `INTEGER` | Last rollback next LSN offset. |
| `LAST_UNDO_NEXT_SN` | `BIGINT` | Next last-undo sequence number. |
| `SLOT_NO` | `INTEGER` | Slot number. |
| `UPDATE_SIZE` | `BIGINT` | Update size. |
| `ENABLE_ROLLBACK` | `BIGINT` | Rollback enablement. |
| `FIRST_UPDATE_TIME` | `INTEGER` | First update time. |
| `LOG_BUF_SIZE` | `INTEGER` | Log buffer size. |
| `LOG_OFFSET` | `INTEGER` | Log offset. |
| `SKIP_CHECK_FLAG` | `BIGINT` | Check-skip flag. |
| `SKIP_CHECK_SCN_FLAG` | `BIGINT` | SCN check-skip flag. |
| `DDL_FLAG` | `BIGINT` | DDL flag. |
| `TSS_RID` | `BIGINT` | TSS segment RID. |
| `RESOURCE_GROUP_ID` | `INTEGER` | Resource group identifier. |
| `LEGACY_TRANS_COUNT` | `INTEGER` | Number of legacy transactions. |
| `ISOLATION_LEVEL` | `INTEGER` | Isolation level. |
| `PROCESSED_UNDO_TIME` | `INTEGER` | Undo processing time. |
| `ESTIMATED_TOTAL_UNDO_TIME` | `INTEGER` | Estimated total rollback time. |
| `TOTAL_LOG_COUNT` | `BIGINT` | Number of total logs. |
| `TOTAL_UNDO_LOG_COUNT` | `BIGINT` | Total undo log count. |
| `PROCESSED_UNDO_LOG_COUNT` | `BIGINT` | Processed undo log count. |
| `GLOBAL_CONSISTENCY` | `INTEGER` | Global consistency. |
| `SHARD_PIN` | `VARCHAR(20)` | Shard PIN. |
| `DISTRIBUTION_FIRST_STMT_TIME` | `VARCHAR(64)` | Distribution first statement time. |
| `DISTRIBUTION_FIRST_STMT_SCN` | `VARCHAR(29)` | Distribution first statement SCN. |
| `DISTRIBUTION_LEVEL` | `INTEGER` | Distribution level. |
| `DISTRIBUTION_DEADLOCK_DETECTION` | `VARCHAR(64)` | Distribution deadlock detection. |
| `DISTRIBUTION_DEADLOCK_WAIT_TIME` | `BIGINT` | Distribution deadlock wait time. |
| `DISTRIBUTION_DEADLOCK_ELAPSED_TIME` | `BIGINT` | Distribution deadlock elapsed time. |
## 8. Fixed tables (X$)

### 8.1. X$ catalog

`X$` are internal fixed tables of DBVM subsystems. They exist in memory, are read-only and are not part of `SYSTEM_.SYS_TABLES_`. Their composition and columns depend on the version; the current build has 167 tables. Use them for diagnostics, not for application queries. Many of them back V$ views, as noted in their descriptions.

#### 8.1.1. X$ACCESS_LIST

Internal fixed table listing IP access rules: address, mask, allow or deny, session limit and current connection count; backs V$ACCESS_LIST.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Access rule identifier. |
| `OPERATION` | `INTEGER` | Operation code. |
| `ADDRESS` | `VARCHAR(40)` | Client IP address. |
| `MASK` | `VARCHAR(16)` | Subnet mask. |
| `LIMIT` | `INTEGER` | Access restriction. |
| `CONNECTED` | `INTEGER` | Active connection flag. |

#### 8.1.2. X$ACTIVE_TXSEGS

Internal fixed table with transaction segments attached to active transactions: SCN, TSS slot and undo references; backs V$TXSEGS.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Active transaction segment identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `MIN_DISK_VIEW_SCN` | `VARCHAR(29)` | Minimum disk view SCN. |
| `COMMIT_SCN` | `VARCHAR(29)` | Commit SCN. |
| `FIRST_DISK_VIEW_SCN` | `VARCHAR(29)` | First disk view SCN. |
| `TSSLOT_SID` | `BIGINT` | TSS slot SID. |
| `TSSEG_EXTDESC_RID` | `BIGINT` | Tablespace segment extent descriptor RID. |
| `FST_UDSEG_EXTENT_RID` | `BIGINT` | FST rollback segment extent RID. |
| `LST_UDSEG_EXTENT_RID` | `BIGINT` | List rollback segment extent RID. |
| `FST_UNDO_PAGEID` | `INTEGER` | FST rollback page identifier. |
| `FST_UNDO_SLOTNUM` | `SMALLINT` | FST rollback slot number. |
| `LST_UNDO_PAGEID` | `INTEGER` | List rollback page identifier. |
| `LST_UNDO_SLOTNUM` | `SMALLINT` | List rollback slot number. |

#### 8.1.3. X$AHEAD_ANALYZER_INFO

Internal fixed table describing the analyzer for read-ahead log replication: status, file being read and read SN for each replication.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `STATUS` | `BIGINT` | AHEAD analyzer state. |
| `READ_LOG_FILE_NO` | `BIGINT` | Read log file number. |
| `READ_SN` | `BIGINT` | Read sequence number. |

#### 8.1.4. X$ARCHIVE

Internal fixed table with log archiving settings: mode, archive directory, archiver activity and current and oldest active file numbers; source of V$ARCHIVE.

| Column | Type | Description |
|---|---|---|
| `ARCHIVE_MODE` | `BIGINT` | Archive mode. |
| `ARCHIVE_THR_RUNNING` | `BIGINT` | Archive thread running. |
| `ARCHIVE_DEST` | `VARCHAR(1024)` | Archive destination. |
| `NEXTLOGFILE_TO_ARCH` | `INTEGER` | Next log file for archiving. |
| `OLDEST_ACTIVE_LOGFILE` | `INTEGER` | Oldest active log file. |
| `CURRENT_LOGFILE` | `INTEGER` | Current log file. |

#### 8.1.5. X$BACKUP_INFO

Internal fixed table of completed incremental backups: time, level, type, tablespace, file and tag; source of V$BACKUP_INFO. In the current build `DESC` on the table fails while `SELECT` works.

| Column | Type | Description |
|---|---|---|
| `BEGIN_BACKUP_TIME` | `CHAR(24)` | Backup start time. |
| `END_BACKUP_TIME` | `CHAR(24)` | Backup end time. |
| `INCREMENTAL_BACKUP_CHUNK_COUNT` | `INTEGER` | Incremental backup chunk count. |
| `BACKUP_TARGET` | `INTEGER` | Backup target. |
| `BACKUP_LEVEL` | `INTEGER` | Backup level. |
| `BACKUP_TYPE` | `INTEGER` | Backup type. |
| `TABLESPACE_ID` | `INTEGER` | Tablespace identifier. |
| `FILE_ID` | `INTEGER` | File identifier. |
| `BACKUP_TAG` | `CHAR(128)` | Backup tag. |
| `BACKUP_FILE` | `CHAR(512)` | Backup file name. |

#### 8.1.6. X$BCB

Internal fixed table with one row per buffer control block: page, state, access counters and latch statistics; some columns feed V$LATCH.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | BCB identifier. |
| `STATE` | `INTEGER` | Object state. |
| `FRAME_PTR` | `BIGINT` | Frame pointer. |
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `PAGE_LATCH_PTR` | `CHAR(16)` | Page latch pointer. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `PAGE_TYPE` | `INTEGER` | Page type. |
| `RECV_LSN_FILENO` | `INTEGER` | Receive LSN file number. |
| `RECV_LSN_OFFSET` | `INTEGER` | Receive LSN offset. |
| `BCB_LIST_TYPE` | `INTEGER` | BCB list type. |
| `CPLIST_NO` | `INTEGER` | CP list number. |
| `BCB_MUTEX` | `INTEGER` | BCB mutex. |
| `READIO_MUTEX` | `INTEGER` | Read I/O mutex. |
| `PAGE_LATCH` | `INTEGER` | Page latch. |
| `TOUCH_COUNT` | `INTEGER` | Number of touches. |
| `FIX_COUNT` | `INTEGER` | Number of fixes. |
| `TOUCHED_TIME_SEC` | `INTEGER` | Time since last touch (seconds). |
| `READ_TIME_SEC` | `INTEGER` | Read time (seconds). |
| `WRITE_COUNT` | `INTEGER` | Number of writes. |
| `LATCH_READ_GETS` | `BIGINT` | Latch read gets. |
| `LATCH_WRITE_GETS` | `BIGINT` | Latch write gets. |
| `LATCH_READ_MISSES` | `BIGINT` | Latch read misses. |
| `LATCH_WRITE_MISSES` | `BIGINT` | Latch write misses. |
| `LATCH_SLEEPS` | `BIGINT` | Latch sleeps. |
| `HASH_BUCKET_NO` | `INTEGER` | Hash bucket number. |

#### 8.1.7. X$BCB_LIST

Internal fixed table describing BCB service lists (hot and cold LRU, prepare, flush, delayed flush): list name, block count and first and last block references.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(12)` | Object name. |
| `NUMBER` | `INTEGER` | Number. |
| `FIRST_BCB_ID` | `INTEGER` | First BCB identifier. |
| `FIRST_BCB_SPACEID` | `INTEGER` | First BCB space identifier. |
| `FIRST_BCB_PAGEID` | `INTEGER` | First BCB page identifier. |
| `LAST_BCB_ID` | `INTEGER` | Last BCB identifier. |
| `LAST_BCB_SPACEID` | `INTEGER` | Last BCB space identifier. |
| `LAST_BCB_PAGEID` | `INTEGER` | Last BCB page identifier. |
| `LENGTH` | `INTEGER` | Length. |

#### 8.1.8. X$BUFFER_PAGE_INFO

Internal fixed table with buffer manager operation counters per page type: reads, fixes, creations and evictions; backs V$BUFFPAGEINFO and V$UNDO_BUFF_STAT.

| Column | Type | Description |
|---|---|---|
| `WHO` | `INTEGER` | Who. |
| `PAGE_TYPE` | `INTEGER` | Page type. |
| `READ_PAGES` | `BIGINT` | Read pages. |
| `GET_PAGES` | `BIGINT` | Get pages. |
| `FIX_PAGES` | `BIGINT` | Fix pages. |
| `CREATE_PAGES` | `BIGINT` | Create pages. |
| `VICTIM_PAGES_FROM_LRU` | `BIGINT` | Victim pages LRU. |
| `VICTIM_PAGES_FROM_PREPARE` | `BIGINT` | Victim pages prepare. |
| `SKIP_PAGES_FROM_LRU` | `BIGINT` | Skip pages LRU. |
| `SKIP_PAGES_FROM_PREPARE` | `BIGINT` | Skip pages prepare. |
| `HIT_RATIO` | `DOUBLE` | Hit ratio. |

#### 8.1.9. X$BUFFER_POOL_STAT

Internal fixed table with buffer pool statistics: size, list and hash bucket counts, hits, evictions and read time; source of V$BUFFPOOL_STAT.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Buffer pool identifier. |
| `POOL_SIZE` | `INTEGER` | Pool size. |
| `PAGE_SIZE` | `INTEGER` | Page size. |
| `HASH_BUCKET_COUNT` | `INTEGER` | Number of hash buckets. |
| `HASH_CHAIN_LATCH_COUNT` | `INTEGER` | Number of hash chain latches. |
| `LRU_LIST_COUNT` | `INTEGER` | Number of LRU lists. |
| `PREPARE_LIST_COUNT` | `INTEGER` | Number of prepare lists. |
| `FLUSH_LIST_COUNT` | `INTEGER` | Number of flush lists. |
| `CHECKPOINT_LIST_COUNT` | `INTEGER` | Number of checkpoint lists. |
| `VICTIM_SEARCH_COUNT` | `INTEGER` | Number of victim searches. |
| `HASH_PAGES` | `INTEGER` | Hash pages. |
| `HOT_LIST_PAGES` | `INTEGER` | Hot list pages. |
| `COLD_LIST_PAGES` | `INTEGER` | Cold list pages. |
| `PREPARE_LIST_PAGES` | `INTEGER` | Prepare list pages. |
| `FLUSH_LIST_PAGES` | `INTEGER` | Flush list pages. |
| `CHECKPOINT_LIST_PAGES` | `INTEGER` | Checkpoint list pages. |
| `FIX_PAGES` | `BIGINT` | Fix pages. |
| `GET_PAGES` | `BIGINT` | Get pages. |
| `READ_PAGES` | `BIGINT` | Read pages. |
| `CREATE_PAGES` | `BIGINT` | Create pages. |
| `HIT_RATIO` | `DOUBLE` | Hit ratio. |
| `HOT_HITS` | `BIGINT` | Hot hits. |
| `COLD_HITS` | `BIGINT` | Cold hits. |
| `PREPARE_HITS` | `BIGINT` | Prepare hits. |
| `FLUSH_HITS` | `BIGINT` | Flush hits. |
| `DELAYED_FLUSH_HITS` | `BIGINT` | Delayed flush hits. |
| `OTHER_HITS` | `BIGINT` | Other hits. |
| `PREPARE_VICTIMS` | `BIGINT` | Prepare victims. |
| `LRU_VICTIMS` | `BIGINT` | LRU victims. |
| `VICTIM_FAILS` | `BIGINT` | Victim failures. |
| `PREPARE_AGAIN_VICTIMS` | `BIGINT` | Number of re-prepared victims. |
| `VICTIM_SEARCH_WARP` | `BIGINT` | Number of victim search passes. |
| `VICTIM_WAITS` | `BIGINT` | Victim waits. |
| `LRU_SEARCHS` | `BIGINT` | LRU searches. |
| `LRU_SEARCHS_AVG` | `INTEGER` | Average number of LRU searches. |
| `LRU_TO_HOTS` | `BIGINT` | LRU hot. |
| `LRU_TO_COLDS` | `BIGINT` | LRU cold. |
| `LRU_TO_FLUSHS` | `BIGINT` | LRU flushes. |
| `HOT_INSERTIONS` | `BIGINT` | Hot insertions. |
| `COLD_INSERTIONS` | `BIGINT` | Cold insertions. |
| `NORMAL_READ_USEC` | `BIGINT` | Normal read time (microseconds). |
| `NORMAL_READ_PAGE_COUNT` | `BIGINT` | Number of normal read pages. |
| `NORMAL_CALC_CHECKSUM_USEC` | `BIGINT` | Normal checksum calculation time (microseconds). |
| `MPR_READ_USEC` | `BIGINT` | MPR read time (microseconds). |
| `MPR_READ_PAGE_COUNT` | `BIGINT` | Number of MPR read pages. |
| `MPR_CALC_CHECKSUM_USEC` | `BIGINT` | MPR checksum calculation time (microseconds). |

#### 8.1.10. X$CATALOG

Internal fixed table with summary information about table structure: catalog address, column and index counts and slot sizes; used to build V$CATALOG.

| Column | Type | Description |
|---|---|---|
| `TABLE_OID` | `BIGINT` | Table OID. |
| `COLUMN_CNT` | `INTEGER` | Number of columns. |
| `COLUMN_VAR_SLOT_CNT` | `INTEGER` | Number of column variable slots. |
| `INDEX_CNT` | `INTEGER` | Number of indexes. |
| `INDEX_VAR_SLOT_CNT` | `INTEGER` | Number of index variable slots. |

#### 8.1.11. X$COLUMN

Internal fixed table describing table and view columns: table and column names, offset, length and type code.

| Column | Type | Description |
|---|---|---|
| `TABLENAME` | `VARCHAR(39)` | Table name. |
| `COLNAME` | `VARCHAR(39)` | Column name. |
| `OFFSET` | `INTEGER` | Offset. |
| `LENGTH` | `INTEGER` | Length. |
| `TYPE` | `SMALLINT` | Column type. |

#### 8.1.12. X$COND

Internal fixed table with condition variable state: name, status and associated mutex pointer.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(64)` | Condition name. |
| `STATUS` | `VARCHAR(64)` | Condition state. |
| `MUTEX_PTR` | `CHAR(16)` | Mutex pointer. |

#### 8.1.13. X$CPUCORE

Internal fixed table describing logical CPU cores: NUMA node and core identifiers, in-use flag and CPU model.

| Column | Type | Description |
|---|---|---|
| `LOGICAL_ID` | `INTEGER` | Logical identifier. |
| `NUMA_ID` | `INTEGER` | NUMA identifier. |
| `CORE_ID` | `INTEGER` | Core identifier. |
| `IN_USE` | `VARCHAR(4)` | Use. |
| `MODEL_NAME` | `VARCHAR(128)` | Model name. |

#### 8.1.14. X$DATAFILES

Internal fixed table describing tablespace data files: path, sizes, autoextend mode, creation LSN and current state; source of V$DATAFILES.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Data file identifier. |
| `NAME` | `VARCHAR(256)` | Data file name. |
| `SPACEID` | `INTEGER` | Space identifier. |
| `DISK_REDO_LSN_FILENO` | `INTEGER` | Disk REDO LSN file number. |
| `DISK_REDO_LSN_OFFSET` | `INTEGER` | Disk REDO LSN offset. |
| `CREATE_LSN_FILENO` | `INTEGER` | Create LSN file number. |
| `CREATE_LSN_OFFSET` | `INTEGER` | Create LSN offset. |
| `SM_VERSION` | `INTEGER` | SM version. |
| `NEXTSIZE` | `BIGINT` | Next extent size. |
| `MAXSIZE` | `BIGINT` | Maximum size. |
| `INITSIZE` | `BIGINT` | Initial extent size. |
| `CURRSIZE` | `BIGINT` | Current extent size. |
| `AUTOEXTEND` | `INTEGER` | Autoextend. |
| `IOCOUNT` | `INTEGER` | I/O count. |
| `OPENED` | `INTEGER` | Open. |
| `MODIFIED` | `INTEGER` | Modified. |
| `STATE` | `INTEGER` | Data file state. |
| `MAX_OPEN_FD_COUNT` | `INTEGER` | Number of maximum open FDs. |
| `CUR_OPEN_FD_COUNT` | `INTEGER` | Number of CUR open FDs. |
| `FREENESS_OF_GG` | `INTEGER` | Freeness GG. |

#### 8.1.15. X$DATAPORT

Internal fixed table with open DataPort layer handles: job name, type, format version, byte order, character sets and column count.

| Column | Type | Description |
|---|---|---|
| `JOBNAME` | `CHAR(40)` | Job name. |
| `TYPE` | `INTEGER` | Data port type. |
| `VERSION` | `INTEGER` | Version. |
| `BIG_ENDIAN` | `INTEGER` | Big endianness. |
| `COMPILE_BIT` | `INTEGER` | Compile bit. |
| `DB_CHARSET` | `VARCHAR(40)` | Database character set. |
| `NATIONAL_CHARSET` | `VARCHAR(40)` | National character set. |
| `PARTITION_COUNT` | `INTEGER` | Number of partitions. |
| `COLUMN_COUNT` | `INTEGER` | Number of columns. |
| `BASIC_COLUMN_COUNT` | `INTEGER` | Number of basic columns. |
| `LOB_COLUMN_COUNT` | `INTEGER` | Number of LOB columns. |

#### 8.1.16. X$DATAPORT_FILE_CURSOR

Internal fixed table with DataPort file read and write positions: file, block, offset and slot.

| Column | Type | Description |
|---|---|---|
| `BLOCK_SEQ_IN_MEMORY` | `INTEGER` | Block sequence memory. |
| `BLOCK_ID` | `INTEGER` | Block identifier. |
| `BLOCK_OFFSET` | `INTEGER` | Block offset. |
| `BLOCK_SLOT_SEQ` | `INTEGER` | Block slot sequence. |
| `FILE_IDX` | `INTEGER` | File IDX. |
| `FILE_OFFSET` | `BIGINT` | File offset. |

#### 8.1.17. X$DATAPORT_FILE_HEADER

Internal fixed table with DataPort file headers: header and block sizes, block and row counts and row sequence bounds.

| Column | Type | Description |
|---|---|---|
| `FILE_HEADERSIZE` | `INTEGER` | File header size. |
| `BLOCK_HEADERSIZE` | `INTEGER` | Block header size. |
| `BLOCK_SIZE` | `INTEGER` | Block size. |
| `BLOCK_INFO_COUNT` | `INTEGER` | Number of block informations. |
| `MAX_ROW_COUNT_IN_BLOCK` | `INTEGER` | Maximum row COUNT block. |
| `BLOCK_COUNT` | `INTEGER` | Number of blocks. |
| `ROW_COUNT` | `BIGINT` | Number of rows. |
| `FIRST_ROW_SEQ_IN_FILE` | `BIGINT` | First row sequence file. |
| `LAST_ROW_SEQ_IN_FILE` | `BIGINT` | Last row sequence file. |

#### 8.1.18. X$DATATYPE

Internal fixed table describing DBVM data types with SQL and ODBC codes, sizes and conversion details; source of V$DATATYPE.

| Column | Type | Description |
|---|---|---|
| `TYPE_NAME` | `VARCHAR(40)` | TYPE name. |
| `DATA_TYPE` | `SMALLINT` | Data type. |
| `ODBC_DATA_TYPE` | `SMALLINT` | ODBC data type. |
| `COLUMN_SIZE` | `INTEGER` | Column size. |
| `LITERAL_PREFIX` | `VARCHAR(4)` | Literal prefix. |
| `LITERAL_SUFFIX` | `VARCHAR(4)` | Literal suffix. |
| `CREATE_PARAM` | `VARCHAR(20)` | Create parameter. |
| `NULLABLE` | `SMALLINT` | Nullable. |
| `CASE_SENSITIVE` | `SMALLINT` | Case sensitive. |
| `SEARCHABLE` | `SMALLINT` | Searchable. |
| `UNSIGNED_ATTRIBUTE` | `SMALLINT` | Unsigned attribute. |
| `FIXED_PREC_SCALE` | `SMALLINT` | Fixed PREC scale. |
| `AUTO_UNIQUE_VALUE` | `SMALLINT` | Automatic unique value. |
| `LOCAL_TYPE_NAME` | `VARCHAR(40)` | Local TYPE name. |
| `MINIMUM_SCALE` | `SMALLINT` | Minimum scale. |
| `MAXIMUM_SCALE` | `SMALLINT` | Maximum scale. |
| `SQL_DATA_TYPE` | `SMALLINT` | SQL data type. |
| `ODBC_SQL_DATA_TYPE` | `SMALLINT` | ODBC SQL data type. |
| `SQL_DATETIME_SUB` | `SMALLINT` | SQL date and time subordinate. |
| `NUM_PREC_RADIX` | `INTEGER` | Number PREC radix. |
| `INTERVAL_PRECISION` | `SMALLINT` | Interval precision. |

#### 8.1.19. X$DBLINK_ALTILINKER_STATUS

Internal fixed table with AltiLinker process status: local and remote session counts, JVM memory use and start time; source of V$DBLINK_ALTILINKER_STATUS.

| Column | Type | Description |
|---|---|---|
| `STATUS` | `INTEGER` | AltiLinker state. |
| `SESSION_COUNT` | `INTEGER` | Number of sessions. |
| `REMOTE_SESSION_COUNT` | `INTEGER` | Number of remote sessions. |
| `JVM_MEMORY_POOL_MAX_SIZE` | `INTEGER` | JVM memory pool maximum size. |
| `JVM_MEMORY_USAGE` | `BIGINT` | JVM memory usage. |
| `START_TIME` | `VARCHAR(128)` | Start time. |

#### 8.1.20. X$DBLINK_DATABASE_LINK_INFO

Internal fixed table describing Database Link objects: identifier, state and reference count; source of V$DBLINK_DATABASE_LINK_INFO.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Database Link identifier. |
| `STATUS` | `INTEGER` | Object state. |
| `REFERENCE_COUNT` | `INTEGER` | Number of references. |

#### 8.1.21. X$DBLINK_GLOBAL_TRANSACTION_INFO

Internal fixed table describing Database Link global transactions: identifiers, state, session, remote branch count and transaction level; source of V$DBLINK_GLOBAL_TRANSACTION_INFO.

| Column | Type | Description |
|---|---|---|
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `STATUS` | `INTEGER` | Object state. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `REMOTE_TRANSACTION_COUNT` | `INTEGER` | Number of remote transactions. |
| `TRANSACTION_LEVEL` | `INTEGER` | Transaction level. |

#### 8.1.22. X$DBLINK_LINKER_CONTROL_SESSION_INFO

Internal fixed table describing AltiLinker control sessions: state and reference count; source of V$DBLINK_LINKER_CONTROL_SESSION_INFO.

| Column | Type | Description |
|---|---|---|
| `STATUS` | `INTEGER` | Object state. |
| `REFERENCE_COUNT` | `INTEGER` | Number of references. |

#### 8.1.23. X$DBLINK_LINKER_DATA_SESSION_INFO

Internal fixed table describing AltiLinker data sessions: identifier, state, local and global transactions; source of V$DBLINK_LINKER_DATA_SESSION_INFO.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Database Link data session identifier. |
| `STATUS` | `INTEGER` | Object state. |
| `LOCAL_TRANSACTION_ID` | `INTEGER` | Local transaction identifier. |
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |

#### 8.1.24. X$DBLINK_LINKER_SESSION_INFO

Internal fixed table describing AltiLinker sessions: identifier, state and session type; source of V$DBLINK_LINKER_SESSION_INFO.

| Column | Type | Description |
|---|---|---|
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `STATUS` | `INTEGER` | Object state. |
| `SESSION_TYPE` | `INTEGER` | Session type. |

#### 8.1.25. X$DBLINK_NOTIFIER_TRANSACTION_INFO

Internal fixed table describing Database Link notifier transactions: global and local identifiers, XID, result, target and parent XID; source of V$DBLINK_NOTIFIER_TRANSACTION_INFO.

| Column | Type | Description |
|---|---|---|
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `XID` | `VARCHAR(256)` | XID. |
| `TRANSACTION_RESULT` | `VARCHAR(10)` | Transaction result. |
| `TARGET_INFO` | `VARCHAR(40)` | Target information. |
| `PARENT_XID` | `VARCHAR(256)` | Parent XID. |

#### 8.1.26. X$DBLINK_REMOTE_STATEMENT_INFO

Internal fixed table describing Database Link remote SQL statements: transaction, statement identifier and query text; source of V$DBLINK_REMOTE_STATEMENT_INFO.

| Column | Type | Description |
|---|---|---|
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `REMOTE_TRANSACTION_ID` | `INTEGER` | Remote transaction identifier. |
| `STATEMENT_ID` | `BIGINT` | Statement identifier. |
| `QUERY` | `VARCHAR(32000)` | Query text. |

#### 8.1.27. X$DBLINK_REMOTE_TRANSACTION_INFO

Internal fixed table describing Database Link remote transaction branches: identifiers, XID, target and state; source of V$DBLINK_REMOTE_TRANSACTION_INFO.

| Column | Type | Description |
|---|---|---|
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `REMOTE_TRANSACTION_ID` | `INTEGER` | Remote transaction identifier. |
| `XID` | `VARCHAR(256)` | XID. |
| `TARGET_INFO` | `VARCHAR(40)` | Target information. |
| `STATUS` | `INTEGER` | Object state. |

#### 8.1.28. X$DBMS_STATS

Internal fixed table with optimizer statistics: row and page counts, distribution, read cost and object sizes; backs V$DBMS_STATS and V$USAGE.

| Column | Type | Description |
|---|---|---|
| `DATE` | `CHAR(48)` | Date. |
| `SAMPLE_SIZE` | `DOUBLE` | Sample size. |
| `NUM_ROW_CHANGE` | `BIGINT` | Number row change. |
| `TYPE` | `CHAR(1)` | Statistics type. |
| `SREAD_TIME` | `DOUBLE` | SREAD time. |
| `MREAD_TIME` | `DOUBLE` | MREAD time. |
| `MREAD_PAGE_COUNT` | `BIGINT` | Number of MREAD pages. |
| `HASH_TIME` | `DOUBLE` | Hash time. |
| `COMPARE_TIME` | `DOUBLE` | Comparison time. |
| `STORE_TIME` | `DOUBLE` | Store time. |
| `TARGET_ID` | `BIGINT` | Target identifier. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `NUM_ROW` | `BIGINT` | Number row. |
| `NUM_PAGE` | `BIGINT` | Number page. |
| `NUM_DIST` | `BIGINT` | Number distribution. |
| `NUM_NULL` | `BIGINT` | Number null. |
| `AVG_LEN` | `BIGINT` | Average length. |
| `ONE_ROW_READ_TIME` | `DOUBLE` | Time to read one row. |
| `AVG_SLOT_COUNT` | `BIGINT` | Average slot count. |
| `INDEX_HEIGHT` | `BIGINT` | Index height. |
| `CLUSTERING_FACTOR` | `BIGINT` | Clustering factor. |
| `MIN` | `CHAR(48)` | Minimum. |
| `MAX` | `CHAR(48)` | Maximum. |
| `META_SPACE` | `BIGINT` | Metadata space. |
| `USED_SPACE` | `BIGINT` | Used space. |
| `AGEABLE_SPACE` | `BIGINT` | Ageable space. |
| `FREE_SPACE` | `BIGINT` | Free space. |

#### 8.1.29. X$DB_PROTOCOL

Internal fixed table with incoming packet counters per protocol operation: operation name and code, packet count; source of V$DB_PROTOCOL.

| Column | Type | Description |
|---|---|---|
| `OP_NAME` | `VARCHAR(50)` | Operation name. |
| `OP_ID` | `INTEGER` | Operation identifier. |
| `COUNT` | `BIGINT` | Number of items. |

#### 8.1.30. X$DIRECT_PATH_INSERT

Internal fixed table accumulating direct-path load statistics: committed and aborted transactions, inserted rows, buffer allocation attempts and bulk I/O operations; source of V$DIRECT_PATH_INSERT.

| Column | Type | Description |
|---|---|---|
| `COMMIT_TX_COUNT` | `BIGINT` | Number of commit transactions. |
| `ABORT_TX_COUNT` | `BIGINT` | Number of abort transactions. |
| `INSERT_ROW_COUNT` | `BIGINT` | Number of insert rows. |
| `ALLOC_BUFFER_PAGE_TRY_COUNT` | `BIGINT` | Number of allocated buffer page tries. |
| `ALLOC_BUFFER_PAGE_FAIL_COUNT` | `BIGINT` | Number of allocated buffer page failures. |
| `BULK_IO_COUNT` | `BIGINT` | Number of bulk I/Os. |

#### 8.1.31. X$DISK_BTREE_HEADER

Internal fixed table with on-disk index B-tree headers: root, free nodes, SMO, extent settings and state; source of V$DISK_BTREE_HEADER.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_TBS_ID` | `INTEGER` | Index tablespace identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `SEG_HDR_PAGEID` | `INTEGER` | Segment header page identifier. |
| `ROOT_PAGEID` | `INTEGER` | Root page identifier. |
| `EMPTY_HEAD_PAGEID` | `INTEGER` | Empty head page identifier. |
| `EMPTY_TAIL_PAGEID` | `INTEGER` | Empty tail page identifier. |
| `SMO_NO` | `BIGINT` | SMO number. |
| `IS_UNIQUE` | `CHAR(1)` | Uniqueness flag. |
| `COLLENINFO_LIST` | `CHAR(64)` | Column length information list. |
| `MIN_PAGEID` | `INTEGER` | Minimum page identifier. |
| `MAX_PAGEID` | `INTEGER` | Maximum page identifier. |
| `FREE_NODE_HEAD` | `INTEGER` | Free node head. |
| `FREE_NODE_CNT` | `BIGINT` | Number of free nodes. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |
| `IS_CREATED_WITH_LOGGING` | `CHAR(1)` | Created with logging flag. |
| `IS_CREATED_WITH_FORCE` | `CHAR(1)` | Created with force flag. |
| `COMPLETION_LSN_FILE_NO` | `INTEGER` | Completion LSN file number. |
| `COMPLETION_LSN_FILE_OFFSET` | `INTEGER` | Completion LSN file offset. |
| `INIT_TRANS` | `SMALLINT` | Initial transaction count. |
| `MAX_TRANS` | `SMALLINT` | Maximum number of transactions. |
| `INITEXTENTS` | `INTEGER` | Initial extent count. |
| `NEXTEXTENTS` | `INTEGER` | Next extent count. |
| `MINEXTENTS` | `INTEGER` | Minimum extent count. |
| `MAXEXTENTS` | `INTEGER` | Maximum extent count. |

#### 8.1.32. X$DISK_BTREE_STAT

Internal fixed table with on-disk index B-tree counters: latches, key comparisons, node splits, page reads and key distribution.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `TREE_LATCH_READ_COUNT` | `BIGINT` | Number of tree latch reads. |
| `TREE_LATCH_WRITE_COUNT` | `BIGINT` | Number of tree latch writes. |
| `TREE_LATCH_READ_MISS_COUNT` | `BIGINT` | Number of tree latch read miss. |
| `TREE_LATCH_WRITE_MISS_COUNT` | `BIGINT` | Number of tree latch write miss. |
| `KEY_COUNT` | `BIGINT` | Number of keys. |
| `KEY_COMPARE_COUNT_BY_DML` | `BIGINT` | Key comparison COUNT DML. |
| `KEY_VALIDATION_COUNT_BY_DML` | `BIGINT` | Key validation COUNT DML. |
| `NODE_RETRY_COUNT_BY_DML` | `BIGINT` | Node retry COUNT DML. |
| `RETRAVERSE_COUNT_BY_DML` | `BIGINT` | Retraverse COUNT DML. |
| `OP_RETRY_COUNT_BY_DML` | `BIGINT` | Operation retry COUNT DML. |
| `PESSIMISTIC_COUNT_BY_DML` | `BIGINT` | Pessimistic COUNT DML. |
| `NODE_SPLIT_COUNT_BY_DML` | `BIGINT` | Node split COUNT DML. |
| `BACKWARD_SCAN_COUNT_BY_DML` | `BIGINT` | Backward scan COUNT DML. |
| `GET_INDEX_PAGE_COUNT_BY_DML` | `BIGINT` | Get index page COUNT DML. |
| `READ_INDEX_PAGE_COUNT_BY_DML` | `BIGINT` | Read index page COUNT DML. |
| `GET_META_PAGE_COUNT_BY_DML` | `BIGINT` | Get metadata page COUNT DML. |
| `READ_META_PAGE_COUNT_BY_DML` | `BIGINT` | Read metadata page COUNT DML. |
| `GET_INDEX_PAGE_COUNT_BY_QUERY` | `BIGINT` | Get index page COUNT query. |
| `READ_INDEX_PAGE_COUNT_BY_QUERY` | `BIGINT` | Read index page COUNT query. |
| `NUMDIST` | `BIGINT` | Distribution count. |
| `MIN_VALUE` | `CHAR(40)` | Minimum value. |
| `MAX_VALUE` | `CHAR(40)` | Maximum value. |

#### 8.1.33. X$DISK_LOB_STATISTICS

Internal fixed table with on-disk LOB operation counters: opens, reads, writes, erases, trims and prepare-to-write.

| Column | Type | Description |
|---|---|---|
| `OPEN_COUNT` | `BIGINT` | Number of opens. |
| `READ_COUNT` | `BIGINT` | Number of reads. |
| `WRITE_COUNT` | `BIGINT` | Number of writes. |
| `ERASE_COUNT` | `BIGINT` | Number of erases. |
| `TRIM_COUNT` | `BIGINT` | Number of trims. |
| `PREPARE_FOR_WRITE_COUNT` | `BIGINT` | Number of prepare writes. |
| `FINISH_WRITE_COUNT` | `BIGINT` | Number of finish writes. |
| `GET_LOBINFO_COUNT` | `BIGINT` | Number of get LOB informations. |
| `CLOSE_COUNT` | `BIGINT` | Number of closes. |

#### 8.1.34. X$DISK_RTREE_HEADER

Internal fixed table with on-disk index R-tree headers: root, free nodes, MBR, extent settings and state; source of V$DISK_RTREE_HEADER.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `CHAR(40)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_TBS_ID` | `INTEGER` | Index tablespace identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `SEG_HDR_PAGEID` | `INTEGER` | Segment header page identifier. |
| `ROOT_PAGEID` | `INTEGER` | Root page identifier. |
| `EMPTY_HEAD_PAGEID` | `INTEGER` | Empty head page identifier. |
| `EMPTY_TAIL_PAGEID` | `INTEGER` | Empty tail page identifier. |
| `SMO_NO` | `BIGINT` | SMO number. |
| `FREE_NODE_HEAD` | `INTEGER` | Free node head. |
| `FREE_NODE_CNT` | `BIGINT` | Number of free nodes. |
| `FREE_NODE_SCN` | `CHAR(16)` | Free node SCN. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |
| `IS_CREATED_WITH_LOGGING` | `CHAR(1)` | Created with logging flag. |
| `IS_CREATED_WITH_FORCE` | `CHAR(1)` | Created with force flag. |
| `COMPLETION_LSN_FILE_NO` | `INTEGER` | Completion LSN file number. |
| `COMPLETION_LSN_FILE_OFFSET` | `INTEGER` | Completion LSN file offset. |
| `MIN_X` | `DOUBLE` | Minimum X coordinate. |
| `MIN_Y` | `DOUBLE` | Minimum Y coordinate. |
| `MAX_X` | `DOUBLE` | Maximum X coordinate. |
| `MAX_Y` | `DOUBLE` | Maximum Y coordinate. |
| `INIT_TRANS` | `SMALLINT` | Initial transaction count. |
| `MAX_TRANS` | `SMALLINT` | Maximum number of transactions. |
| `INITEXTENTS` | `INTEGER` | Initial extent count. |
| `NEXTEXTENTS` | `INTEGER` | Next extent count. |
| `MINEXTENTS` | `INTEGER` | Minimum extent count. |
| `MAXEXTENTS` | `INTEGER` | Maximum extent count. |

#### 8.1.35. X$DISK_RTREE_STAT

Internal fixed table with on-disk index R-tree counters: latches, key comparisons and propagation, node splits, page reads and tree MBR.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `CHAR(40)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `TREE_LATCH_READ_COUNT` | `BIGINT` | Number of tree latch reads. |
| `TREE_LATCH_WRITE_COUNT` | `BIGINT` | Number of tree latch writes. |
| `TREE_LATCH_READ_MISS_COUNT` | `BIGINT` | Number of tree latch read miss. |
| `TREE_LATCH_WRITE_MISS_COUNT` | `BIGINT` | Number of tree latch write miss. |
| `KEY_COUNT` | `BIGINT` | Number of keys. |
| `KEY_COMPARE_COUNT_BY_DML` | `BIGINT` | Key comparison COUNT DML. |
| `KEY_PROPAGATE_COUNT_BY_DML` | `BIGINT` | Key propagate COUNT DML. |
| `FOLLOW_RIGHT_LINK_COUNT_BY_DML` | `BIGINT` | Follow right link COUNT DML. |
| `OP_RETRY_COUNT_BY_DML` | `BIGINT` | Operation retry COUNT DML. |
| `NODE_SPLIT_COUNT_BY_DML` | `BIGINT` | Node split COUNT DML. |
| `GET_INDEX_PAGE_COUNT_BY_DML` | `BIGINT` | Get index page COUNT DML. |
| `READ_INDEX_PAGE_COUNT_BY_DML` | `BIGINT` | Read index page COUNT DML. |
| `GET_META_PAGE_COUNT_BY_DML` | `BIGINT` | Get metadata page COUNT DML. |
| `READ_META_PAGE_COUNT_BY_DML` | `BIGINT` | Read metadata page COUNT DML. |
| `KEY_RANGE_COUNT_BY_QUERY` | `BIGINT` | Key range COUNT query. |
| `ROW_FILTER_COUNT_BY_QUERY` | `BIGINT` | Row filter COUNT query. |
| `GET_INDEX_PAGE_COUNT_BY_QUERY` | `BIGINT` | Get index page COUNT query. |
| `READ_INDEX_PAGE_COUNT_BY_QUERY` | `BIGINT` | Read index page COUNT query. |
| `TREE_MBR_MIN_X` | `DOUBLE` | Tree MBR minimum X coordinate. |
| `TREE_MBR_MIN_Y` | `DOUBLE` | Tree MBR minimum Y coordinate. |
| `TREE_MBR_MAX_X` | `DOUBLE` | Tree MBR maximum X coordinate. |
| `TREE_MBR_MAX_Y` | `DOUBLE` | Tree MBR maximum Y coordinate. |

#### 8.1.36. X$DISK_TSS_RECORDS

Internal fixed table with on-disk TSS records: segment and page, offset and slot, TID, commit SCN and state.

| Column | Type | Description |
|---|---|---|
| `SEG_SEQ` | `INTEGER` | Segment sequence. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `OFFSET` | `SMALLINT` | Offset. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `TID` | `BIGINT` | Transaction identifier. |
| `CSCN` | `CHAR(16)` | Commit SCN. |
| `STATE` | `INTEGER` | Object state. |

#### 8.1.37. X$DISK_UNDO_EXTDIRHDR

Internal fixed table with on-disk undo extent directory headers: segment, extent count, next directory and SCN bounds.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `SEG_SPACEID` | `INTEGER` | Segment space identifier. |
| `SEG_PAGEID` | `INTEGER` | Segment page identifier. |
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `EXT_CNT` | `SMALLINT` | Number of EXTs. |
| `NEXT_EXT_DIR_PAGEID` | `INTEGER` | Next EXT directory page identifier. |
| `MAX_EXTENT_CNT` | `SMALLINT` | Number of maximum extents. |
| `LATEST_COMMIT_SCN` | `VARCHAR(29)` | Latest commit SCN. |
| `FST_DISK_VIEW_SCN` | `VARCHAR(29)` | FST disk view SCN. |

#### 8.1.38. X$DISK_UNDO_RECORDS

Internal fixed table with on-disk undo records: segment and page, slot, size, type, flags and table OID.

| Column | Type | Description |
|---|---|---|
| `SEG_SEQ` | `INTEGER` | Segment sequence. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `OFFSET` | `SMALLINT` | Offset. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `SIZE` | `INTEGER` | Size. |
| `TYPE` | `INTEGER` | Object type. |
| `FLAG` | `INTEGER` | Flag. |
| `TABLE_OID` | `BIGINT` | Table OID. |

#### 8.1.39. X$DISK_UNDO_SEGHDR

Internal fixed table with on-disk undo segment headers: state, extent counts by category and SCN bounds; source of V$DISK_UNDO_USAGE.

| Column | Type | Description |
|---|---|---|
| `PID` | `INTEGER` | PID. |
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `SEG_STATE` | `INTEGER` | Segment state. |
| `TX_EXT_CNT` | `INTEGER` | Number of transaction EXTs. |
| `IS_ONLINE` | `CHAR(1)` | Online flag. |
| `UNSTEAL_EXT_CNT` | `INTEGER` | Number of unsteal EXTs. |
| `EXPIRED_EXT_CNT` | `INTEGER` | Number of expired EXTs. |
| `UNEXPIRED_EXT_CNT` | `INTEGER` | Number of unexpired EXTs. |
| `TOT_EXT_CNT` | `INTEGER` | Number of total EXTs. |
| `LST_EXT_PID` | `INTEGER` | List EXT PID. |
| `TOT_EXTDIR_CNT` | `INTEGER` | Number of total extent directories. |
| `PAGE_CNT_IN_EXT` | `INTEGER` | Page CNT EXT. |
| `EXT_CNT_IN_PAGE` | `SMALLINT` | EXT CNT page. |
| `NXT_EXTDIR_PID` | `INTEGER` | Next extent directory PID. |
| `MAX_EXT_CNT` | `SMALLINT` | Number of maximum EXTs. |
| `MAP_OFFSET` | `SMALLINT` | Map offset. |
| `LST_COMMIT_SCN` | `VARCHAR(29)` | List commit SCN. |
| `FST_COMMIT_SCN` | `VARCHAR(29)` | FST commit SCN. |
| `SYS_MIN_DISK_VIEWSCN` | `VARCHAR(29)` | SYS minimum disk view SCN. |

#### 8.1.40. X$DIST_LOCK_WAIT

Internal fixed table with distributed lock waits: waiting transaction and the transaction it waits for.

| Column | Type | Description |
|---|---|---|
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `WAIT_FOR_TRANS_ID` | `BIGINT` | Wait transaction identifier. |

#### 8.1.41. X$DUAL

Internal fixed table with one row and the `DUMMY` column; used by queries that need a data-free source.

| Column | Type | Description |
|---|---|---|
| `DUMMY` | `VARCHAR(1)` | Dummy. |

#### 8.1.42. X$EXTPROC_AGENT

Internal fixed table describing external procedure agent processes: SID, PID, socket, creation and last exchange times and state; source of V$EXTPROC_AGENT.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `PID` | `INTEGER` | PID. |
| `SOCK_FILE` | `VARCHAR(64)` | Socket file. |
| `CREATED` | `INTEGER` | Creation time. |
| `LAST_RECEIVED` | `INTEGER` | Last received. |
| `LAST_SENT` | `INTEGER` | Last sent. |
| `STATE` | `INTEGER` | External procedure agent state. |

#### 8.1.43. X$FILESTAT

Internal fixed table with per-file I/O statistics: physical reads and writes, blocks and operation time; source of V$FILESTAT.

| Column | Type | Description |
|---|---|---|
| `SPACEID` | `INTEGER` | Space identifier. |
| `FILEID` | `INTEGER` | File identifier. |
| `PHYRDS` | `BIGINT` | Physical reads. |
| `PHYWRTS` | `BIGINT` | Physical writes. |
| `PHYBLKRD` | `BIGINT` | Physical block reads. |
| `PHYBLKWRT` | `BIGINT` | Physical block writes. |
| `SINGLEBLKRDS` | `BIGINT` | Single-block reads. |
| `READTIM` | `BIGINT` | Read time. |
| `WRITETIM` | `BIGINT` | Write time. |
| `SINGLEBLKRDTIM` | `BIGINT` | Single-block read time. |
| `AVGIOTIM` | `BIGINT` | Average I/O time. |
| `LSTIOTIM` | `BIGINT` | Last I/O time. |
| `MINIOTIM` | `BIGINT` | Minimum I/O time. |
| `MAXIORTM` | `BIGINT` | Maximum read time. |
| `MAXIOWTM` | `BIGINT` | Maximum write time. |

#### 8.1.44. X$FLUSHER

Internal fixed table describing disk flush tasks: current work, flush and skip counters, wait and write times; source of V$FLUSHER.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Flusher identifier. |
| `ALIVE` | `INTEGER` | Alive. |
| `CURRENT_JOB` | `INTEGER` | Current job. |
| `DOING_IO` | `INTEGER` | Doing I/O. |
| `INIOB_COUNT` | `INTEGER` | Number of INIOBs. |
| `REPLACE_FLUSH_JOBS` | `BIGINT` | Replace flush jobs. |
| `REPLACE_FLUSH_PAGES` | `BIGINT` | Replace flush pages. |
| `REPLACE_SKIP_PAGES` | `BIGINT` | Replace skip pages. |
| `REPLACE_ADD_DELAYED_PAGES` | `BIGINT` | Replace add delayed pages. |
| `REPLACE_SKIP_DELAYED_PAGES` | `BIGINT` | Replace skip delayed pages. |
| `REPLACE_OVERFLOW_DELAYED_PAGES` | `BIGINT` | Replace overflow delayed pages. |
| `CHECKPOINT_FLUSH_JOBS` | `BIGINT` | Checkpoint flush jobs. |
| `CHECKPOINT_FLUSH_PAGES` | `BIGINT` | Checkpoint flush pages. |
| `CHECKPOINT_SKIP_PAGES` | `BIGINT` | Checkpoint skip pages. |
| `OBJECT_FLUSH_JOBS` | `BIGINT` | Object flush jobs. |
| `OBJECT_FLUSH_PAGES` | `BIGINT` | Object flush pages. |
| `OBJECT_SKIP_PAGES` | `BIGINT` | Object skip pages. |
| `LAST_SLEEP_SEC` | `INTEGER` | Last sleep time (seconds). |
| `TIMEOUT` | `BIGINT` | Timeout. |
| `SIGNALED` | `BIGINT` | Signaled. |
| `TOTAL_SLEEP_SEC` | `BIGINT` | Total sleep time (seconds). |
| `TOTAL_FLUSH_PAGES` | `BIGINT` | Total flush pages. |
| `TOTAL_FLUSH_DELAYED_PAGES` | `BIGINT` | Total flush delayed pages. |
| `TOTAL_LOG_SYNC_USEC` | `BIGINT` | Total log synchronization time (microseconds). |
| `TOTAL_DW_USEC` | `BIGINT` | Total DW time (microseconds). |
| `TOTAL_WRITE_USEC` | `BIGINT` | Total write time (microseconds). |
| `TOTAL_SYNC_USEC` | `BIGINT` | Total synchronization time (microseconds). |
| `TOTAL_FLUSH_TEMP_PAGES` | `BIGINT` | Total flush temporary pages. |
| `TOTAL_TEMP_WRITE_USEC` | `BIGINT` | Total temporary write time (microseconds). |
| `TOTAL_CALC_CHECKSUM_USEC` | `BIGINT` | Total checksum calculation time (microseconds). |

#### 8.1.45. X$FLUSH_MGR

Internal fixed table describing the buffer flush manager: list thresholds, checkpoint flush count, fast-start target and request count; source of V$FLUSHINFO.

| Column | Type | Description |
|---|---|---|
| `LOW_FLUSH_LENGTH` | `INTEGER` | Low flush length. |
| `HIGH_FLUSH_LENGTH` | `INTEGER` | High flush length. |
| `LOW_PREPARE_LENGTH` | `INTEGER` | Low prepare length. |
| `CHECKPOINT_FLUSH_COUNT` | `BIGINT` | Number of checkpoint flushes. |
| `FAST_START_IO_TARGET` | `BIGINT` | Fast start I/O target. |
| `FAST_START_LOGFILE_TARGET` | `INTEGER` | Fast start log file target. |
| `REQ_JOB_COUNT` | `INTEGER` | Number of request jobs. |

#### 8.1.46. X$FRAME_DUMP

Internal fixed table dumping buffer frame contents: BCB, tablespace, page and hexadecimal dump.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Frame identifier. |
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `FRAME_DUMP` | `VARCHAR(16384)` | Frame dump. |

#### 8.1.47. X$INDEX

Internal fixed table describing database indexes: table OID, segment PID, index identifier and type; source of V$INDEX.

| Column | Type | Description |
|---|---|---|
| `TABLE_OID` | `BIGINT` | Table OID. |
| `INDEX_SEG_PID` | `INTEGER` | Index segment PID. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_TYPE` | `INTEGER` | Index type. |

#### 8.1.48. X$INSTANCE

Internal fixed table about instance startup and operation: startup phase, start time and uptime; source of V$INSTANCE.

| Column | Type | Description |
|---|---|---|
| `STARTUP_PHASE` | `BIGINT` | Startup phase. |
| `STARTUP_TIME_SEC` | `BIGINT` | Startup time (seconds). |
| `WORKING_TIME_SEC` | `BIGINT` | Working time (seconds). |

#### 8.1.49. X$INTERNAL_SESSION

Internal fixed table describing internal sessions created by DBMS_CONCURRENT_EXEC: settings, transaction, modes and timeouts; source of V$INTERNAL_SESSION.

| Column | Type | Description |
|---|---|---|
| `ID` | `BIGINT` | Internal session identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `QUERY_TIME_LIMIT` | `BIGINT` | Query time limit. |
| `DDL_TIME_LIMIT` | `BIGINT` | DDL time limit. |
| `FETCH_TIME_LIMIT` | `BIGINT` | Fetch time limit. |
| `UTRANS_TIME_LIMIT` | `BIGINT` | UTRANS time limit. |
| `IDLE_TIME_LIMIT` | `BIGINT` | Idle time limit. |
| `IDLE_START_TIME` | `INTEGER` | Idle start time. |
| `ACTIVE_FLAG` | `INTEGER` | Active flag. |
| `OPENED_STMT_COUNT` | `INTEGER` | Number of open statements. |
| `CLIENT_NLS` | `VARCHAR(40)` | Client NLS settings. |
| `DB_USERNAME` | `VARCHAR(128)` | Database user name. |
| `DB_USERID` | `INTEGER` | Database user identifier. |
| `DEFAULT_TBSID` | `BIGINT` | Default tablespace identifier. |
| `DEFAULT_TEMP_TBSID` | `BIGINT` | Default temporary tablespace identifier. |
| `SYSDBA_FLAG` | `INTEGER` | SYSDBA flag. |
| `AUTOCOMMIT_FLAG` | `INTEGER` | Autocommit flag. |
| `SESSION_STATE` | `INTEGER` | Session state. |
| `ISOLATION_LEVEL` | `INTEGER` | Isolation level. |
| `REPLICATION_MODE` | `INTEGER` | Replication mode. |
| `TRANSACTION_MODE` | `INTEGER` | Transaction mode. |
| `COMMIT_WRITE_WAIT_MODE` | `INTEGER` | Commit write wait mode. |
| `TRX_UPDATE_MAX_LOGSIZE` | `BIGINT` | Transaction update maximum log size. |
| `OPTIMIZER_MODE` | `INTEGER` | Optimizer mode. |
| `HEADER_DISPLAY_MODE` | `INTEGER` | Header display mode. |
| `CURRENT_STMT_ID` | `INTEGER` | Current statement identifier. |
| `STACK_SIZE` | `INTEGER` | Stack size. |
| `DEFAULT_DATE_FORMAT` | `VARCHAR(64)` | Default date format. |
| `PARALLEL_DML_MODE` | `INTEGER` | Parallel DML mode. |
| `LOGIN_TIME` | `INTEGER` | Login time. |
| `NLS_NCHAR_CONV_EXCP` | `INTEGER` | NLS NCHAR conversion exception. |
| `NLS_NCHAR_LITERAL_REPLACE` | `INTEGER` | NLS NCHAR literal replace. |
| `AUTO_REMOTE_EXEC` | `INTEGER` | Automatic remote execute. |
| `FAILOVER_SOURCE` | `VARCHAR(256)` | Failover source. |
| `NLS_TERRITORY` | `VARCHAR(40)` | NLS territory. |
| `NLS_ISO_CURRENCY` | `VARCHAR(40)` | NLS ISO currency. |
| `NLS_CURRENCY` | `VARCHAR(10)` | NLS currency. |
| `NLS_NUMERIC_CHARACTERS` | `VARCHAR(2)` | NLS numeric format characters. |
| `TIME_ZONE` | `VARCHAR(40)` | Time zone. |
| `LOB_CACHE_THRESHOLD` | `INTEGER` | LOB cache threshold. |
| `QUERY_REWRITE_ENABLE` | `INTEGER` | Query rewrite enablement. |

#### 8.1.50. X$LATCH

Internal fixed table with latch statistics: name and address, type and mode, gets, misses and spins, owner.

| Column | Type | Description |
|---|---|---|
| `LATCH_NAME` | `VARCHAR(64)` | Latch name. |
| `LATCH_PTR` | `CHAR(32)` | Latch pointer. |
| `LATCH_TYPE` | `CHAR(16)` | Latch type. |
| `LATCH_MODE` | `CHAR(16)` | Latch mode. |
| `GETREADCOUNT` | `BIGINT` | Getreadcount. |
| `GETWRITECOUNT` | `BIGINT` | Getwritecount. |
| `READMISSES` | `BIGINT` | Readmisses. |
| `WRITEMISSES` | `BIGINT` | Writemisses. |
| `SLEEPCOUNT` | `BIGINT` | Sleepcount. |
| `SPINCOUNT` | `INTEGER` | Spincount. |
| `OWNER` | `CHAR(32)` | Owner. |

#### 8.1.51. X$LEGACY_TRANSACTIONS

Internal fixed table describing transactions in the previous format: identifier, commit LSN and SCN, view SCN bounds and commit or rollback flag.

| Column | Type | Description |
|---|---|---|
| `TransID` | `BIGINT` | Transaction identifier. |
| `COMMIT_END_LSN_FILENO` | `INTEGER` | Commit end LSN file number. |
| `COMMIT_END_LSN_OFFSET` | `INTEGER` | Commit end LSN offset. |
| `COMMIT_SCN` | `VARCHAR(29)` | Commit SCN. |
| `MIN_MEM_VIEW_SCN` | `VARCHAR(29)` | Minimum memory view SCN. |
| `MIN_DISK_VIEW_SCN` | `VARCHAR(29)` | Minimum disk view SCN. |
| `FIRST_DISK_VIEW_SCN` | `VARCHAR(29)` | First disk view SCN. |
| `IS_MADE_BY_COMMIT/ROLLBACK` | `CHAR(1)` | Created by commit or rollback flag. |

#### 8.1.52. X$LFG

Internal fixed table about group commit: current log file and write offset, open and prepared file counts, waits and sync counters; source of V$LFG.

| Column | Type | Description |
|---|---|---|
| `CUR_WRITE_LF_NO` | `INTEGER` | CUR write LF number. |
| `CUR_WRITE_LF_OFFSET` | `INTEGER` | CUR write LF offset. |
| `LF_OPEN_COUNT` | `INTEGER` | Number of LF opens. |
| `LF_PREPARE_COUNT` | `INTEGER` | Number of LF prepares. |
| `LF_PREPARE_WAIT_COUNT` | `INTEGER` | Number of LF prepare waits. |
| `LST_PREPARE_LF_NO` | `INTEGER` | List prepare LF number. |
| `END_LSN_FILE_NO` | `INTEGER` | End LSN file number. |
| `END_LSN_OFFSET` | `INTEGER` | End LSN offset. |
| `FIRST_DELETED_LOGFILE` | `INTEGER` | First deleted log file. |
| `LAST_DELETED_LOGFILE` | `INTEGER` | Last deleted log file. |
| `RESET_LSN_FILE_NO` | `INTEGER` | Reset LSN file number. |
| `RESET_LSN_OFFSET` | `INTEGER` | Reset LSN offset. |
| `UPDATE_TX_COUNT` | `INTEGER` | Number of update transactions. |
| `GC_WAIT_COUNT` | `INTEGER` | Number of GC waits. |
| `GC_ALREADY_SYNC_COUNT` | `INTEGER` | Number of already synchronized GC. |
| `GC_REAL_SYNC_COUNT` | `INTEGER` | Number of GC real synchronizations. |

#### 8.1.53. X$LIBRARY

Internal fixed table describing loaded C/C++ libraries: path, reference count, size, creation and open times; source of V$LIBRARY.

| Column | Type | Description |
|---|---|---|
| `FILE_SPEC` | `CHAR(4000)` | File specification. |
| `REFERENCE_COUNT` | `INTEGER` | Number of references. |
| `FILE_SIZE` | `INTEGER` | File size. |
| `CREATE_TIME` | `VARCHAR(48)` | Create time. |
| `OPEN_TIME` | `VARCHAR(48)` | Open time. |

#### 8.1.54. X$LOCK

Internal fixed table describing table lock entries: object type, identifiers, transaction, mode, hold count and granted flag; source of V$LOCK.

| Column | Type | Description |
|---|---|---|
| `LOCK_ITEM_TYPE` | `INTEGER` | Lock item type. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `LOCK_MODE` | `BIGINT` | Lock mode. |
| `LOCK_CNT` | `INTEGER` | Number of locks. |
| `IS_GRANT` | `BIGINT` | Grant flag. |
| `USE_LOCK_ITEM` | `INTEGER` | Use lock item. |

#### 8.1.55. X$LOCK_MODE

Internal fixed table mapping lock mode codes to descriptions.

| Column | Type | Description |
|---|---|---|
| `LOCK_MODE` | `BIGINT` | Lock mode. |
| `LOCK_DESC` | `VARCHAR(32)` | Lock description. |

#### 8.1.56. X$LOCK_RECORD

Internal fixed table with record lock waits: waiting transaction and the transaction holding the record.

| Column | Type | Description |
|---|---|---|
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `WAIT_FOR_TRANS_ID` | `BIGINT` | Wait transaction identifier. |

#### 8.1.57. X$LOCK_TABLESPACE

Internal fixed table describing tablespace object locks: object type, TBS and file, transaction, mode and granted flag.

| Column | Type | Description |
|---|---|---|
| `LOCK_ITEM_TYPE` | `INTEGER` | Lock item type. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `DBF_ID` | `BIGINT` | Database file identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `LOCK_MODE` | `BIGINT` | Lock mode. |
| `LOCK_CNT` | `INTEGER` | Number of locks. |
| `IS_GRANT` | `BIGINT` | Grant flag. |
| `USE_LOCK_ITEM` | `INTEGER` | Use lock item. |

#### 8.1.58. X$LOCK_WAIT

Internal fixed table with waits between transactions: who waits and for whom; source of V$LOCK_WAIT.

| Column | Type | Description |
|---|---|---|
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `WAIT_FOR_TRANS_ID` | `BIGINT` | Wait transaction identifier. |

#### 8.1.59. X$LOG

Internal fixed table about log state: checkpoints, oldest and current files, archive mode and transaction segment count; source of V$LOG.

| Column | Type | Description |
|---|---|---|
| `BEGIN_CHKPT_FILE_NO` | `INTEGER` | Begin checkpoint file number. |
| `BEGIN_CHKPT_FILE_OFFSET` | `INTEGER` | Begin checkpoint file offset. |
| `END_CHKPT_FILE_NO` | `INTEGER` | End checkpoint file number. |
| `END_CHKPT_FILE_OFFSET` | `INTEGER` | End checkpoint file offset. |
| `SERVER_STATUS` | `BIGINT` | Server state. |
| `OLDEST_LOGFILE_NO` | `INTEGER` | Oldest object log file number. |
| `OLDEST_LOGFILE_OFFSET` | `INTEGER` | Oldest object log file offset. |
| `ARCHIVE_MODE` | `BIGINT` | Archive mode. |
| `TRANSACTION_SEGMENT_COUNT` | `INTEGER` | Number of transaction segments. |
| `NEW_TABLESPACE_ID` | `INTEGER` | New tablespace identifier. |

#### 8.1.60. X$MEMALLOC

Internal fixed table tracking memory pools: allocator name and type, used and total size; source of V$MEMALLOC.

| Column | Type | Description |
|---|---|---|
| `INSTANCE` | `CHAR(64)` | Instance. |
| `ALLOC_NAME` | `CHAR(64)` | Allocated name. |
| `ALLOC_TYPE` | `CHAR(64)` | Allocated type. |
| `USED_SIZE` | `BIGINT` | Used size. |
| `POOL_SIZE` | `BIGINT` | Pool size. |

#### 8.1.61. X$MEMBASE

Internal fixed table with in-memory database settings: database name and labels, version, log size, page count and system SCN; used by V$DATABASE and V$MEM_TABLESPACES.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `DB_NAME` | `VARCHAR(128)` | Database name. |
| `PRODUCT_SIGNATURE` | `VARCHAR(512)` | Product signature. |
| `DB_SIGNATURE` | `VARCHAR(512)` | Database signature. |
| `VERSION_ID` | `INTEGER` | Version identifier. |
| `COMPILE_BIT` | `INTEGER` | Compile bit. |
| `ENDIAN` | `BIGINT` | Endianness. |
| `LOGFILE_SIZE` | `BIGINT` | Log file size. |
| `MEM_DBFILE_PAGE_COUNT` | `BIGINT` | Number of memory database file pages. |
| `TX_TBL_SIZE` | `INTEGER` | Transaction table size. |
| `MEM_DBFILE_COUNT_0` | `INTEGER` | Count 0. |
| `MEM_DBFILE_COUNT_1` | `INTEGER` | Count 1. |
| `MEM_TIMESTAMP` | `VARCHAR(64)` | Memory timestamp. |
| `MEM_ALLOC_PAGE_COUNT` | `BIGINT` | Number of memory allocated pages. |
| `DURABLE_SYSTEM_SCN` | `VARCHAR(29)` | Durable system SCN. |
| `NLS_CHARACTERSET` | `VARCHAR(40)` | NLS character set. |
| `NLS_NCHAR_CHARACTERSET` | `VARCHAR(40)` | NLS NCHAR character set. |

#### 8.1.62. X$MEMBASEMGR

Internal fixed table describing the in-memory tablespace manager: current database, last system SCN, upper page bound, page and file sizes; used by V$DATABASE and V$MEM_TABLESPACES.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `RESTORE_TYPE` | `BIGINT` | Restore type. |
| `CURRENT_DB` | `INTEGER` | Current database. |
| `LAST_SYSTEM_SCN` | `VARCHAR(29)` | Last system SCN. |
| `HIGH_LIMIT_PAGE` | `BIGINT` | High limit page. |
| `PAGE_COUNT_PER_FILE` | `BIGINT` | Page COUNT file. |
| `PAGE_COUNT_IN_DISK` | `INTEGER` | Page COUNT disk. |
| `MAX_ACCESS_FILE_SIZE` | `INTEGER` | Maximum access file size. |
| `PAGE_SIZE` | `INTEGER` | Page size. |

#### 8.1.63. X$MEMGC_DELTHR

Internal fixed table describing in-memory garbage collector delete threads: SCN, OID queues and processing counters.

| Column | Type | Description |
|---|---|---|
| `GC_NAME` | `VARCHAR(128)` | GC name. |
| `CurrSystemViewSCN` | `VARCHAR(29)` | SCN of the current system view. |
| `minMemSCNInTxs` | `VARCHAR(29)` | Minimum in-memory SCN across transactions. |
| `oldestTx` | `BIGINT` | Oldest transaction. |
| `SCNOfTail` | `VARCHAR(29)` | SCN of the tail. |
| `IS_EMPTY_OIDLIST` | `BIGINT` | Empty OID list flag. |
| `ADD_OID_CNT` | `BIGINT` | Number of add OIDs. |
| `GC_OID_CNT` | `BIGINT` | Number of GC OIDs. |
| `AGING_REQUEST_OID_CNT` | `BIGINT` | Number of aging request OIDs. |
| `AGING_PROCESSED_OID_CNT` | `BIGINT` | Number of aging processed OIDs. |
| `SLEEP_COUNT_ON_AGING_CONDITION` | `BIGINT` | Number of sleeps on the aging condition. |
| `THREAD_COUNT` | `INTEGER` | Number of threads. |

#### 8.1.64. X$MEMGC_L_AGER

Internal fixed table describing the in-memory garbage collector: SCN, OID queues and processing counters; together with X$MEMGC_DELTHR it forms V$MEMGC.

| Column | Type | Description |
|---|---|---|
| `GC_NAME` | `VARCHAR(128)` | GC name. |
| `CurrSystemViewSCN` | `VARCHAR(29)` | SCN of the current system view. |
| `minMemSCNInTxs` | `VARCHAR(29)` | Minimum in-memory SCN across transactions. |
| `oldestTx` | `BIGINT` | Oldest transaction. |
| `SCNOfTail` | `VARCHAR(29)` | SCN of the tail. |
| `IS_EMPTY_OIDLIST` | `BIGINT` | Empty OID list flag. |
| `ADD_OID_CNT` | `BIGINT` | Number of add OIDs. |
| `GC_OID_CNT` | `BIGINT` | Number of GC OIDs. |
| `AGING_REQUEST_OID_CNT` | `BIGINT` | Number of aging request OIDs. |
| `AGING_PROCESSED_OID_CNT` | `BIGINT` | Number of aging processed OIDs. |
| `SLEEP_COUNT_ON_AGING_CONDITION` | `BIGINT` | Number of sleeps on the aging condition. |
| `THREAD_COUNT` | `INTEGER` | Number of threads. |

#### 8.1.65. X$MEMPOOL

Internal fixed table describing memory pools: name and module, list count, free, full and partial chunks, element sizes.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(45)` | Memory pool name. |
| `WHERE` | `INTEGER` | Condition. |
| `MEMLIST_COUNT` | `INTEGER` | Number of memory lists. |
| `FREE_CNT` | `BIGINT` | Number of frees. |
| `FULL_CNT` | `BIGINT` | Number of fulls. |
| `PARTIAL_CNT` | `BIGINT` | Number of partials. |
| `CHUNK_LIMIT` | `BIGINT` | Chunk limit. |
| `CHUNK_SIZE` | `BIGINT` | Chunk size. |
| `ELEM_CNT` | `BIGINT` | Number of elements. |
| `ELEM_SIZE` | `BIGINT` | Element size. |

#### 8.1.66. X$MEMSTAT

Internal fixed table with memory statistics per owner and module: size and allocation counts, maximum; source of V$MEMSTAT.

| Column | Type | Description |
|---|---|---|
| `OWNER` | `CHAR(64)` | Owner. |
| `MODULE` | `CHAR(64)` | Module. |
| `NAME` | `CHAR(64)` | Object name. |
| `ALLOC_SIZE` | `BIGINT` | Allocated size. |
| `ALLOC_COUNT` | `BIGINT` | Number of allocateds. |
| `MAX_TOTAL_SIZE` | `BIGINT` | Maximum total size. |

#### 8.1.67. X$MEM_BTREE_HEADER

Internal fixed table with in-memory index B-tree headers: used and prepared node counts, uniqueness, build type and consistency; source of V$MEM_BTREE_HEADER.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_TBS_ID` | `INTEGER` | Index tablespace identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `IS_UNIQUE` | `CHAR(1)` | Uniqueness flag. |
| `IS_NOT_NULL` | `CHAR(1)` | NOT NULL flag. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `PREPARE_NODE_COUNT` | `INTEGER` | Number of prepare nodes. |
| `BUILT_TYPE` | `CHAR(1)` | Build type. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |

#### 8.1.68. X$MEM_BTREE_NODEPOOL

Internal fixed table describing the in-memory B-tree node pool: pages and nodes, free and used, node size and request counters; source of V$MEM_BTREE_NODEPOOL.

| Column | Type | Description |
|---|---|---|
| `TOTAL_PAGE_COUNT` | `INTEGER` | Number of total pages. |
| `TOTAL_NODE_COUNT` | `INTEGER` | Number of total nodes. |
| `FREE_NODE_COUNT` | `INTEGER` | Number of free nodes. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `NODE_SIZE` | `INTEGER` | Node size. |
| `TOTAL_ALLOC_REQ` | `BIGINT` | Total allocated request. |
| `TOTAL_FREE_REQ` | `BIGINT` | Total free request. |
| `FREE_REQ_COUNT` | `INTEGER` | Number of free requests. |

#### 8.1.69. X$MEM_BTREE_STAT

Internal fixed table with in-memory index B-tree counters: latches, key comparisons and checks, node splits and deletions, distribution and node sizes.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `TREE_LATCH_TRY_COUNT` | `BIGINT` | Number of tree latch tries. |
| `TREE_LATCH_LOCK_COUNT` | `BIGINT` | Number of tree latch locks. |
| `TREE_LATCH_MISS_COUNT` | `BIGINT` | Number of tree latch miss. |
| `KEY_COUNT` | `BIGINT` | Number of keys. |
| `KEY_COMPARE_COUNT_BY_STMT` | `BIGINT` | Key comparison COUNT statement. |
| `KEY_VALIDATION_COUNT_BY_STMT` | `BIGINT` | Key validation COUNT statement. |
| `NODE_SPLIT_COUNT_BY_STMT` | `BIGINT` | Node split COUNT statement. |
| `NODE_DELETE_COUNT_BY_STMT` | `BIGINT` | Node delete COUNT statement. |
| `KEY_COMPARE_COUNT_BY_AGER` | `BIGINT` | Key comparison COUNT ager. |
| `KEY_VALIDATION_COUNT_BY_AGER` | `BIGINT` | Key validation COUNT ager. |
| `NODE_SPLIT_COUNT_BY_AGER` | `BIGINT` | Node split COUNT ager. |
| `NODE_DELETE_COUNT_BY_AGER` | `BIGINT` | Node delete COUNT ager. |
| `NUMDIST` | `BIGINT` | Distribution count. |
| `MIN_VALUE` | `CHAR(40)` | Minimum value. |
| `MAX_VALUE` | `CHAR(40)` | Maximum value. |
| `DIRECTKEY_SIZE` | `INTEGER` | Direct-key size. |
| `INTERNAL_NODE_MAX_SLOT_CNT` | `SMALLINT` | Number of internal structure node maximum slots. |
| `LEAF_NODE_MAX_SLOT_CNT` | `SMALLINT` | Number of leaf node maximum slots. |

#### 8.1.70. X$MEM_LOB_STATISTICS

Internal fixed table with in-memory LOB operation counters: opens, reads, writes, prepare and finish write.

| Column | Type | Description |
|---|---|---|
| `OPEN_COUNT` | `BIGINT` | Number of opens. |
| `READ_COUNT` | `BIGINT` | Number of reads. |
| `WRITE_COUNT` | `BIGINT` | Number of writes. |
| `PREPARE_FOR_WRITE_COUNT` | `BIGINT` | Number of prepare writes. |
| `FINISH_WRITE_COUNT` | `BIGINT` | Number of finish writes. |
| `GET_LOBINFO_COUNT` | `BIGINT` | Number of get LOB informations. |
| `CLOSE_COUNT` | `BIGINT` | Number of closes. |

#### 8.1.71. X$MEM_RTREE_HEADER

Internal fixed table with in-memory index R-tree headers: tree MBR, used and prepared node counts; source of V$MEM_RTREE_HEADER.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `CHAR(40)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `TREE_MBR_MIN_X` | `DOUBLE` | Tree MBR minimum X coordinate. |
| `TREE_MBR_MIN_Y` | `DOUBLE` | Tree MBR minimum Y coordinate. |
| `TREE_MBR_MAX_X` | `DOUBLE` | Tree MBR maximum X coordinate. |
| `TREE_MBR_MAX_Y` | `DOUBLE` | Tree MBR maximum Y coordinate. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `PREPARE_NODE_COUNT` | `INTEGER` | Number of prepare nodes. |

#### 8.1.72. X$MEM_RTREE_NODEPOOL

Internal fixed table describing the in-memory R-tree node pool: pages and nodes, free and used, node size and request counters; source of V$MEM_RTREE_NODEPOOL.

| Column | Type | Description |
|---|---|---|
| `TOTAL_PAGE_COUNT` | `INTEGER` | Number of total pages. |
| `TOTAL_NODE_COUNT` | `INTEGER` | Number of total nodes. |
| `FREE_NODE_COUNT` | `INTEGER` | Number of free nodes. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `NODE_SIZE` | `INTEGER` | Node size. |
| `TOTAL_ALLOC_REQ` | `BIGINT` | Total allocated request. |
| `TOTAL_FREE_REQ` | `BIGINT` | Total free request. |
| `FREE_REQ_COUNT` | `INTEGER` | Number of free requests. |

#### 8.1.73. X$MEM_RTREE_STAT

Internal fixed table with in-memory index R-tree counters: latches, key comparisons, node splits and deletions, MBR.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `CHAR(40)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `TREE_LATCH_TRY_COUNT` | `BIGINT` | Number of tree latch tries. |
| `TREE_LATCH_LOCK_COUNT` | `BIGINT` | Number of tree latch locks. |
| `TREE_LATCH_MISS_COUNT` | `BIGINT` | Number of tree latch miss. |
| `KEY_COUNT` | `BIGINT` | Number of keys. |
| `KEY_COMPARE_COUNT_BY_STMT` | `BIGINT` | Key comparison COUNT statement. |
| `KEY_VALIDATION_COUNT_BY_STMT` | `BIGINT` | Key validation COUNT statement. |
| `NODE_SPLIT_COUNT_BY_STMT` | `BIGINT` | Node split COUNT statement. |
| `NODE_DELETE_COUNT_BY_STMT` | `BIGINT` | Node delete COUNT statement. |
| `KEY_COMPARE_COUNT_BY_AGER` | `BIGINT` | Key comparison COUNT ager. |
| `KEY_VALIDATION_COUNT_BY_AGER` | `BIGINT` | Key validation COUNT ager. |
| `NODE_SPLIT_COUNT_BY_AGER` | `BIGINT` | Node split COUNT ager. |
| `NODE_DELETE_COUNT_BY_AGER` | `BIGINT` | Node delete COUNT ager. |
| `TREE_MBR_MIN_X` | `DOUBLE` | Tree MBR minimum X coordinate. |
| `TREE_MBR_MIN_Y` | `DOUBLE` | Tree MBR minimum Y coordinate. |
| `TREE_MBR_MAX_X` | `DOUBLE` | Tree MBR maximum X coordinate. |
| `TREE_MBR_MAX_Y` | `DOUBLE` | Tree MBR maximum Y coordinate. |

#### 8.1.74. X$MEM_TABLESPACE_CHECKPOINT_PATHS

Internal fixed table with paths to database image files where checkpoint writes changed pages, one row per tablespace. Source of V$MEM_TABLESPACE_CHECKPOINT_PATHS.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `CHECKPOINT_PATH` | `VARCHAR(512)` | Checkpoint path. |

#### 8.1.75. X$MEM_TABLESPACE_DESC

Internal fixed table describing in-memory tablespaces: name, state, shared memory key, mode and autoextend sizes; used by V$MEM_TABLESPACES.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `SPACE_NAME` | `VARCHAR(512)` | Space name. |
| `SPACE_STATUS` | `INTEGER` | Space state. |
| `SPACE_SHM_KEY` | `INTEGER` | Space shared memory key. |
| `AUTOEXTEND_MODE` | `INTEGER` | Autoextend mode. |
| `AUTOEXTEND_NEXTSIZE` | `BIGINT` | Autoextend next extent size. |
| `MAXSIZE` | `BIGINT` | Maximum size. |
| `CURRENT_SIZE` | `BIGINT` | Current size. |

#### 8.1.76. X$MEM_TABLESPACE_FREE_PAGE_LIST

Internal fixed table with in-memory tablespace free page lists: space, resource group, first page, free and reserved page counts; used by V$DATABASE, V$DB_FREEPAGELISTS and V$MEM_TABLESPACES.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `RESOURCE_GROUP_ID` | `INTEGER` | Resource group identifier. |
| `FIRST_FREE_PAGE_ID` | `INTEGER` | First free page identifier. |
| `FREE_PAGE_COUNT` | `BIGINT` | Number of free pages. |
| `RESERVED_PAGE_COUNT` | `INTEGER` | Number of reserved pages. |

#### 8.1.77. X$MEM_TABLESPACE_STATUS_DESC

Internal fixed table mapping in-memory tablespace state codes to descriptions; source of V$MEM_TABLESPACE_STATUS_DESC.

| Column | Type | Description |
|---|---|---|
| `STATUS` | `INTEGER` | Tablespace state. |
| `STATUS_DESC` | `VARCHAR(64)` | STATUS description. |

#### 8.1.78. X$MUTEX

Internal fixed table with mutex statistics: name and address, tries, acquires and misses, hold time and current thread; source of V$MUTEX.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(64)` | Mutex name. |
| `MUTEX_PTR` | `CHAR(16)` | Mutex pointer. |
| `TRY_COUNT` | `BIGINT` | Number of tries. |
| `LOCK_COUNT` | `BIGINT` | Number of locks. |
| `MISS_COUNT` | `BIGINT` | Number of miss. |
| `SPIN_VALUE` | `INTEGER` | Spin value. |
| `TOTAL_LOCK_TIME_US` | `BIGINT` | Total lock time microseconds. |
| `MAX_LOCK_TIME_US` | `BIGINT` | Maximum lock time microseconds. |
| `ACCUMULATED_LOCK_COUNT` | `INTEGER` | Number of accumulated locks. |
| `THREAD_ID` | `VARCHAR(64)` | Thread identifier. |
| `IDLE` | `INTEGER` | Idle. |

#### 8.1.79. X$NLS_TERRITORY

Internal fixed table listing territories available for database and session NLS settings; source of V$NLS_TERRITORY.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(40)` | NLS territory name. |

#### 8.1.80. X$NUMASTAT

Internal fixed table describing NUMA nodes and CPU sets: node identifier and CPU masks in text and hexadecimal form.

| Column | Type | Description |
|---|---|---|
| `NUMA_ID` | `INTEGER` | NUMA identifier. |
| `CPUSET` | `VARCHAR(128)` | CPU set. |
| `CPUSETHEX` | `VARCHAR(128)` | CPU set (hex). |

#### 8.1.81. X$OBSOLETE_BACKUP_INFO

Internal fixed table of incremental backups no longer needed: time, level, type, tablespace, file and tag; source of V$OBSOLETE_BACKUP_INFO. In the `X$COLUMN` registry and `DESC` output, every column appears twice because the descriptor is registered twice; `SELECT` returns a single set of columns.

| Column | Type | Description |
|---|---|---|
| `BEGIN_BACKUP_TIME` | `CHAR(24)` | Begin backup time. |
| `END_BACKUP_TIME` | `CHAR(24)` | End backup time. |
| `INCREMENTAL_BACKUP_CHUNK_COUNT` | `INTEGER` | Number of incremental backup chunks. |
| `BACKUP_TARGET` | `INTEGER` | Backup target. |
| `BACKUP_LEVEL` | `INTEGER` | Backup level. |
| `BACKUP_TYPE` | `INTEGER` | Backup type. |
| `TABLESPACE_ID` | `INTEGER` | Tablespace identifier. |
| `FILE_ID` | `INTEGER` | File identifier. |
| `BACKUP_TAG` | `CHAR(128)` | Backup tag. |
| `BACKUP_FILE` | `CHAR(512)` | Backup file. |

#### 8.1.82. X$PENDING_WAIT

Internal fixed table with sharding transaction waits: transaction, shard pin, awaited transaction, XID and pin; source of S$PENDING_WAIT.

| Column | Type | Description |
|---|---|---|
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `SHARD_PIN` | `VARCHAR(20)` | Shard PIN. |
| `WAIT_FOR_TRANS_ID` | `BIGINT` | Wait transaction identifier. |
| `WAIT_FOR_XID` | `VARCHAR(256)` | Wait XID. |
| `WAIT_FOR_SHARD_PIN` | `VARCHAR(20)` | Shard PIN wait. |

#### 8.1.83. X$PKGTEXT

Internal fixed table with package text by fragment: package OID, fragment number and text; source of V$PKGTEXT.

| Column | Type | Description |
|---|---|---|
| `PACKAGE_OID` | `BIGINT` | Package OID. |
| `PIECE` | `INTEGER` | Piece. |
| `TEXT` | `VARCHAR(64)` | Text. |

#### 8.1.84. X$PLANTEXT

Internal fixed table with SQL execution plan text: session, statement identifier, fragment number and text; source of V$PLANTEXT.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `STMT_ID` | `INTEGER` | Statement identifier. |
| `PIECE` | `INTEGER` | Piece. |
| `TEXT` | `VARCHAR(64)` | Text. |

#### 8.1.85. X$PROCINFO

Internal fixed table describing stored procedures: OID, change count, state, session, type and sharding method; source of V$PROCINFO.

| Column | Type | Description |
|---|---|---|
| `PROC_OID` | `BIGINT` | Procedure OID. |
| `MODIFY_COUNT` | `INTEGER` | Number of modifies. |
| `STATUS` | `INTEGER` | Process state. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `PROC_TYPE` | `INTEGER` | Procedure type. |
| `SHARD_SPLIT_METHOD` | `INTEGER` | Shard split method. |

#### 8.1.86. X$PROCTEXT

Internal fixed table with stored procedure text by fragment: procedure OID, fragment number and text; source of V$PROCTEXT.

| Column | Type | Description |
|---|---|---|
| `PROC_OID` | `BIGINT` | Procedure OID. |
| `PIECE` | `INTEGER` | Piece. |
| `TEXT` | `VARCHAR(64)` | Text. |

#### 8.1.87. X$PROPERTY

Internal fixed table describing internal DBVM properties: name, attributes, bounds and values from memory, environment and property files; source of V$PROPERTY and V$SPROPERTY.

| Column | Type | Description |
|---|---|---|
| `SID` | `VARCHAR(256)` | SID. |
| `NAME` | `VARCHAR(256)` | Property name. |
| `MEMORY_VALUE_COUNT` | `INTEGER` | Number of memory VALUEs. |
| `ATTR` | `BIGINT` | Attribute. |
| `MIN` | `VARCHAR(256)` | Minimum. |
| `MAX` | `VARCHAR(256)` | Maximum. |
| `MEMORY_VALUE1` | `VARCHAR(256)` | Value 1. |
| `MEMORY_VALUE2` | `VARCHAR(256)` | Value 2. |
| `MEMORY_VALUE3` | `VARCHAR(256)` | Value 3. |
| `MEMORY_VALUE4` | `VARCHAR(256)` | Value 4. |
| `MEMORY_VALUE5` | `VARCHAR(256)` | Value 5. |
| `MEMORY_VALUE6` | `VARCHAR(256)` | Value 6. |
| `MEMORY_VALUE7` | `VARCHAR(256)` | Value 7. |
| `MEMORY_VALUE8` | `VARCHAR(256)` | Value 8. |
| `DEFAULT_VALUE_COUNT` | `INTEGER` | Number of default VALUEs. |
| `DEFAULT_VALUE1` | `VARCHAR(256)` | Value 1. |
| `DEFAULT_VALUE2` | `VARCHAR(256)` | Value 2. |
| `DEFAULT_VALUE3` | `VARCHAR(256)` | Value 3. |
| `DEFAULT_VALUE4` | `VARCHAR(256)` | Value 4. |
| `DEFAULT_VALUE5` | `VARCHAR(256)` | Value 5. |
| `DEFAULT_VALUE6` | `VARCHAR(256)` | Value 6. |
| `DEFAULT_VALUE7` | `VARCHAR(256)` | Value 7. |
| `DEFAULT_VALUE8` | `VARCHAR(256)` | Value 8. |
| `ENV_VALUE_COUNT` | `INTEGER` | Number of environment VALUEs. |
| `ENV_VALUE1` | `VARCHAR(256)` | Value 1. |
| `ENV_VALUE2` | `VARCHAR(256)` | Value 2. |
| `ENV_VALUE3` | `VARCHAR(256)` | Value 3. |
| `ENV_VALUE4` | `VARCHAR(256)` | Value 4. |
| `ENV_VALUE5` | `VARCHAR(256)` | Value 5. |
| `ENV_VALUE6` | `VARCHAR(256)` | Value 6. |
| `ENV_VALUE7` | `VARCHAR(256)` | Value 7. |
| `ENV_VALUE8` | `VARCHAR(256)` | Value 8. |
| `PFILE_VALUE_COUNT` | `INTEGER` | Number of parameter file VALUEs. |
| `PFILE_VALUE1` | `VARCHAR(256)` | Value 1. |
| `PFILE_VALUE2` | `VARCHAR(256)` | Value 2. |
| `PFILE_VALUE3` | `VARCHAR(256)` | Value 3. |
| `PFILE_VALUE4` | `VARCHAR(256)` | Value 4. |
| `PFILE_VALUE5` | `VARCHAR(256)` | Value 5. |
| `PFILE_VALUE6` | `VARCHAR(256)` | Value 6. |
| `PFILE_VALUE7` | `VARCHAR(256)` | Value 7. |
| `PFILE_VALUE8` | `VARCHAR(256)` | Value 8. |
| `SPFILE_BY_ASTERISK_VALUE_COUNT` | `INTEGER` | Number of server parameter file asterisk VALUEs. |
| `SPFILE_BY_ASTERISK_VALUE1` | `VARCHAR(256)` | Value 1. |
| `SPFILE_BY_ASTERISK_VALUE2` | `VARCHAR(256)` | Value 2. |
| `SPFILE_BY_ASTERISK_VALUE3` | `VARCHAR(256)` | Value 3. |
| `SPFILE_BY_ASTERISK_VALUE4` | `VARCHAR(256)` | Value 4. |
| `SPFILE_BY_ASTERISK_VALUE5` | `VARCHAR(256)` | Value 5. |
| `SPFILE_BY_ASTERISK_VALUE6` | `VARCHAR(256)` | Value 6. |
| `SPFILE_BY_ASTERISK_VALUE7` | `VARCHAR(256)` | Value 7. |
| `SPFILE_BY_ASTERISK_VALUE8` | `VARCHAR(256)` | Value 8. |
| `SPFILE_BY_SID_VALUE_COUNT` | `INTEGER` | Number of server parameter file SID VALUEs. |
| `SPFILE_BY_SID_VALUE1` | `VARCHAR(256)` | Value 1. |
| `SPFILE_BY_SID_VALUE2` | `VARCHAR(256)` | Value 2. |
| `SPFILE_BY_SID_VALUE3` | `VARCHAR(256)` | Value 3. |
| `SPFILE_BY_SID_VALUE4` | `VARCHAR(256)` | Value 4. |
| `SPFILE_BY_SID_VALUE5` | `VARCHAR(256)` | Value 5. |
| `SPFILE_BY_SID_VALUE6` | `VARCHAR(256)` | Value 6. |
| `SPFILE_BY_SID_VALUE7` | `VARCHAR(256)` | Value 7. |
| `SPFILE_BY_SID_VALUE8` | `VARCHAR(256)` | Value 8. |

#### 8.1.88. X$RBHASH

Internal fixed table describing the resource manager hash table: name, bucket, key length, node count, lookups and insert moves.

| Column | Type | Description |
|---|---|---|
| `NAME` | `CHAR(32)` | Object name. |
| `BUCKET_NO` | `INTEGER` | Bucket number. |
| `KEY_LENGTH` | `BIGINT` | Key length. |
| `NODE_COUNT` | `BIGINT` | Number of nodes. |
| `SEARCH_COUNT` | `BIGINT` | Number of searches. |
| `INSERT_LEFT_MOVE` | `BIGINT` | Insert left move. |
| `INSERT_RIGHT_MOVE` | `BIGINT` | Insert right move. |

#### 8.1.89. X$RECOVERY_FAIL_OBJ

Internal fixed table of objects that could not be recovered at startup: type, cause and two diagnostic values.

| Column | Type | Description |
|---|---|---|
| `TYPE` | `VARCHAR(9)` | Object type. |
| `CAUSE` | `VARCHAR(9)` | Cause. |
| `DATA1` | `BIGINT` | Data 1. |
| `DATA2` | `BIGINT` | Data 2. |

#### 8.1.90. X$REPEXEC

Internal fixed table with replication executor settings: port, maximum sender and receiver counts; source of V$REPEXEC.

| Column | Type | Description |
|---|---|---|
| `PORT` | `INTEGER` | Port. |
| `MAX_SENDER_COUNT` | `INTEGER` | Number of maximum senders. |
| `MAX_RECEIVER_COUNT` | `INTEGER` | Number of maximum receivers. |

#### 8.1.91. X$REPGAP

Internal fixed table about replication lag: last SN and gap, file and offset being read, gap size; source of V$REPGAP and V$REPGAP_PARALLEL.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `CURRENT_TYPE` | `BIGINT` | Current type. |
| `REP_LAST_SN` | `BIGINT` | REP last sequence number. |
| `REP_SN` | `BIGINT` | REP sequence number. |
| `REP_GAP` | `BIGINT` | REP gap. |
| `READ_LFG_ID` | `INTEGER` | Read LFG identifier. |
| `READ_FILE_NO` | `INTEGER` | Read file number. |
| `READ_OFFSET` | `INTEGER` | Read offset. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `REP_GAP_SIZE` | `BIGINT` | REP gap size. |

#### 8.1.92. X$REPLICATED_TRANS_GROUP

Internal fixed table describing replicated transaction groups: group identifier, SN bounds, operation and transaction.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `GROUP_TRANS_ID` | `BIGINT` | Group transaction identifier. |
| `GROUP_TRANS_BEGIN_SN` | `BIGINT` | Group transaction begin sequence number. |
| `GROUP_TRANS_END_SN` | `BIGINT` | Group transaction end sequence number. |
| `OPERATION` | `INTEGER` | Operation. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `BEGIN_SN` | `BIGINT` | Begin sequence number. |
| `END_SN` | `BIGINT` | End sequence number. |

#### 8.1.93. X$REPLICATED_TRANS_SLOT

Internal fixed table describing replicated transaction group slots: replication, group, slot index and next group.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `GROUP_TRANS_ID` | `BIGINT` | Group transaction identifier. |
| `TRANS_SLOT_INDEX` | `BIGINT` | Transaction slot index. |
| `NEXT_GROUP_TRANS_ID` | `BIGINT` | Next group transaction identifier. |

#### 8.1.94. X$REPLOGBUFFER

Internal fixed table about the replication log buffer: SN bounds, read SN and maximum SN; source of V$REPLOGBUFFER.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `BUFFER_MIN_SN` | `BIGINT` | Buffer minimum sequence number. |
| `READ_SN` | `BIGINT` | Read sequence number. |
| `BUFFER_MAX_SN` | `BIGINT` | Buffer maximum sequence number. |

#### 8.1.95. X$REPOFFLINE_STATUS

Internal fixed table about switching replication offline: name, status and time of the last successful switch; source of V$REPOFFLINE_STATUS.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `STATUS` | `BIGINT` | Replication offline state. |
| `SUCCESS_TIME` | `INTEGER` | Success time. |

#### 8.1.96. X$REPRECEIVER

Internal fixed table about replication receiver state: addresses and ports, applied XSN, operation and error counters, received data volume; source of V$REPRECEIVER and V$REPRECEIVER_PARALLEL.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `MY_IP` | `VARCHAR(64)` | Own IP. |
| `MY_PORT` | `INTEGER` | Own port. |
| `PEER_IP` | `VARCHAR(64)` | Peer IP. |
| `PEER_PORT` | `INTEGER` | Peer port. |
| `APPLY_XSN` | `BIGINT` | Apply XSN. |
| `INSERT_SUCCESS_COUNT` | `BIGINT` | Number of insert success. |
| `INSERT_FAILURE_COUNT` | `BIGINT` | Number of insert failures. |
| `UPDATE_SUCCESS_COUNT` | `BIGINT` | Number of update success. |
| `UPDATE_FAILURE_COUNT` | `BIGINT` | Number of update failures. |
| `DELETE_SUCCESS_COUNT` | `BIGINT` | Number of delete success. |
| `DELETE_FAILURE_COUNT` | `BIGINT` | Number of delete failures. |
| `COMMIT_COUNT` | `BIGINT` | Number of commits. |
| `ROLLBACK_COUNT` | `BIGINT` | Number of rollbacks. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `ERROR_STOP_COUNT` | `INTEGER` | Number of error stops. |
| `SQL_APPLY_TABLE_COUNT` | `INTEGER` | Number of SQL apply tables. |
| `APPLIER_INIT_BUFFER_USAGE` | `BIGINT` | Applier initial buffer usage. |
| `RECEIVE_DATA_SIZE` | `BIGINT` | Receive data size. |
| `RECEIVE_DATA_COUNT` | `BIGINT` | Number of receive datas. |

#### 8.1.97. X$REPRECEIVER_COLUMN

Internal fixed table describing columns applied by the replication receiver: replication, table, section, column and apply mode.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `PARTITION_NAME` | `VARCHAR(128)` | Partition name. |
| `COLUMN_NAME` | `VARCHAR(128)` | Column name. |
| `APPLY_MODE` | `INTEGER` | Apply mode. |

#### 8.1.98. X$REPRECEIVER_PARALLEL_APPLY

Internal fixed table about parallel apply on the receiver: apply index, XSN, operation counters and state; source of V$REPRECEIVER_PARALLEL_APPLY.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `PARALLEL_APPLIER_INDEX` | `INTEGER` | Parallel applier index. |
| `APPLY_XSN` | `BIGINT` | Apply XSN. |
| `INSERT_SUCCESS_COUNT` | `BIGINT` | Number of insert success. |
| `INSERT_FAILURE_COUNT` | `BIGINT` | Number of insert failures. |
| `UPDATE_SUCCESS_COUNT` | `BIGINT` | Number of update success. |
| `UPDATE_FAILURE_COUNT` | `BIGINT` | Number of update failures. |
| `DELETE_SUCCESS_COUNT` | `BIGINT` | Number of delete success. |
| `DELETE_FAILURE_COUNT` | `BIGINT` | Number of delete failures. |
| `COMMIT_COUNT` | `BIGINT` | Number of commits. |
| `ROLLBACK_COUNT` | `BIGINT` | Number of rollbacks. |
| `STATUS` | `INTEGER` | Parallel replication apply state. |

#### 8.1.99. X$REPRECEIVER_STATISTICS

Internal fixed table with receiver stage counters: XLOG receive, conversion, transaction, row and LOB work, image comparison and acknowledgements; source of V$REPRECEIVER_STATISTICS.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `RECV_XLOG` | `BIGINT` | Receive transaction log. |
| `CONVERT_ENDIAN` | `BIGINT` | Convert endianness. |
| `BEGIN_TRANSACTION` | `BIGINT` | Begin transaction. |
| `COMMIT_TRANSACTION` | `BIGINT` | Commit transaction. |
| `ABORT_TRANSACTION` | `BIGINT` | Abort transaction. |
| `OPEN_TABLE_CURSOR` | `BIGINT` | Open table cursor. |
| `CLOSE_TABLE_CURSOR` | `BIGINT` | Close table cursor. |
| `INSERT_ROW` | `BIGINT` | Insert row. |
| `UPDATE_ROW` | `BIGINT` | Update row. |
| `DELETE_ROW` | `BIGINT` | Delete row. |
| `OPEN_LOB_CURSOR` | `BIGINT` | Open LOB cursor. |
| `PREPARE_LOB_WRITING` | `BIGINT` | Prepare LOB writing. |
| `WRITE_LOB_PIECE` | `BIGINT` | Write LOB piece. |
| `FINISH_LOB_WRITE` | `BIGINT` | Finish LOB write. |
| `TRIM_LOB` | `BIGINT` | Trim LOB. |
| `CLOSE_LOB_CURSOR` | `BIGINT` | Close LOB cursor. |
| `COMPARE_IMAGE` | `BIGINT` | Comparison image. |
| `SEND_ACK` | `BIGINT` | Send acknowledgement. |

#### 8.1.100. X$REPRECEIVER_TRANSTBL

Internal fixed table describing replication receiver transactions: local and remote transactions, begin flag, SN and parallel apply index; source of V$REPRECEIVER_TRANSTBL and V$REPRECEIVER_TRANSTBL_PARALLEL.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `LOCAL_TRANS_ID` | `BIGINT` | Local transaction identifier. |
| `REMOTE_TRANS_ID` | `BIGINT` | Remote transaction identifier. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `BEGIN_SN` | `BIGINT` | Begin sequence number. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `PARALLEL_APPLIER_INDEX` | `INTEGER` | Parallel applier index. |

#### 8.1.101. X$REPRECOVERY

Internal fixed table about replication recovery: state, start, current and end XSN, sender and receiver addresses; source of V$REPRECOVERY.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `STATUS` | `INTEGER` | Replication recovery state. |
| `START_XSN` | `BIGINT` | Start XSN. |
| `XSN` | `BIGINT` | XSN. |
| `END_XSN` | `BIGINT` | End XSN. |
| `RECOVERY_SENDER_IP` | `VARCHAR(64)` | Recovery sender IP. |
| `PEER_IP` | `VARCHAR(64)` | Peer IP. |
| `RECOVERY_SENDER_PORT` | `INTEGER` | Recovery sender port. |
| `PEER_PORT` | `INTEGER` | Peer port. |

#### 8.1.102. X$REPSENDER

Internal fixed table about replication sender state: XSN, status, addresses and ports, logs read and sent, mode and data volume; source of V$REPSENDER and V$REPSENDER_PARALLEL.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `CURRENT_TYPE` | `BIGINT` | Current type. |
| `NET_ERROR_FLAG` | `BIGINT` | Network error flag. |
| `XSN` | `BIGINT` | XSN. |
| `COMMIT_XSN` | `BIGINT` | Commit XSN. |
| `STATUS` | `BIGINT` | Replication sender state. |
| `SENDER_IP` | `VARCHAR(64)` | Sender IP. |
| `PEER_IP` | `VARCHAR(64)` | Peer IP. |
| `SENDER_PORT` | `INTEGER` | Sender port. |
| `PEER_PORT` | `INTEGER` | Peer port. |
| `READ_LOG_COUNT` | `BIGINT` | Number of read logs. |
| `SEND_LOG_COUNT` | `BIGINT` | Number of send logs. |
| `REPL_MODE` | `INTEGER` | Replication mode. |
| `ACT_REPL_MODE` | `INTEGER` | Action replication mode. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `CURRENT_FILE_NO` | `INTEGER` | Current file number. |
| `THROUGHPUT` | `BIGINT` | Throughput. |
| `SEND_DATA_SIZE` | `BIGINT` | Send data size. |
| `SEND_DATA_COUNT` | `BIGINT` | Number of send datas. |

#### 8.1.103. X$REPSENDER_COLUMN

Internal fixed table describing columns sent by the replication sender: replication, table, section and column, one row per participating column.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `USER_NAME` | `VARCHAR(128)` | User name. |
| `TABLE_NAME` | `VARCHAR(128)` | Table name. |
| `PARTITION_NAME` | `VARCHAR(128)` | Partition name. |
| `COLUMN_NAME` | `VARCHAR(128)` | Column name. |

#### 8.1.104. X$REPSENDER_SENT_LOG_COUNT

Internal fixed table with sent log counters per table: inserts, deletes, updates and LOBs; source of V$REPSENDER_SENT_LOG_COUNT and V$REPSENDER_SENT_LOG_COUNT_PARALLEL.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `CURRENT_TYPE` | `BIGINT` | Current type. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `INSERT_LOG_COUNT` | `INTEGER` | Number of insert logs. |
| `DELETE_LOG_COUNT` | `INTEGER` | Number of delete logs. |
| `UPDATE_LOG_COUNT` | `INTEGER` | Number of update logs. |
| `LOB_LOG_COUNT` | `INTEGER` | Number of LOB logs. |

#### 8.1.105. X$REPSENDER_STATISTICS

Internal fixed table with sender stage counters: log wait, buffer or file read, analysis, XLOG send and acknowledgement handling; source of V$REPSENDER_STATISTICS.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |
| `WAIT_NEW_LOG` | `BIGINT` | Wait new log. |
| `READ_LOG_FROM_REPLBUFFER` | `BIGINT` | Read log replication buffer. |
| `READ_LOG_FROM_FILE` | `BIGINT` | Log file from which reading starts. |
| `CHECK_USEFUL_LOG` | `BIGINT` | Check useful log. |
| `ANALYZE_LOG` | `BIGINT` | Analyze log. |
| `SEND_XLOG` | `BIGINT` | Send transaction log. |
| `RECV_ACK` | `BIGINT` | Receive acknowledgement. |
| `SET_ACKEDVALUE` | `BIGINT` | Set acknowledged value. |

#### 8.1.106. X$REPSENDER_TRANSTBL

Internal fixed table describing replication sender transactions: local and remote transactions, begin flag, SN and parallel apply index; source of V$REPSENDER_TRANSTBL and V$REPSENDER_TRANSTBL_PARALLEL.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `CURRENT_TYPE` | `BIGINT` | Current type. |
| `LOCAL_TRANS_ID` | `BIGINT` | Local transaction identifier. |
| `REMOTE_TRANS_ID` | `BIGINT` | Remote transaction identifier. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `BEGIN_SN` | `BIGINT` | Begin sequence number. |
| `PARALLEL_ID` | `INTEGER` | Parallel worker identifier. |

#### 8.1.107. X$REPSYNC

Internal fixed table about replication synchronization: table, section, synchronized row count and SN; source of V$REPSYNC.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `SYNC_TABLE` | `VARCHAR(128)` | Synchronization table. |
| `SYNC_PARTITION` | `VARCHAR(128)` | Synchronization partition. |
| `SYNC_RECORD_COUNT` | `BIGINT` | Number of synchronization records. |
| `SYNC_SN` | `BIGINT` | Synchronization sequence number. |

#### 8.1.108. X$RESERVED_WORDS

Internal fixed table describing SQL reserved words: keyword, length and type; source of V$RESERVED_WORDS.

| Column | Type | Description |
|---|---|---|
| `KEYWORD` | `VARCHAR(40)` | Keyword. |
| `LENGTH` | `INTEGER` | Length. |
| `RESERVED_TYPE` | `INTEGER` | Reserved type. |

#### 8.1.109. X$SBCB

Internal fixed table describing shared buffer control blocks: page, state, bucket and list, mutex and LSN.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | SBCB identifier. |
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `STATE` | `INTEGER` | SBCB state. |
| `HASH_BUCKET_NO` | `INTEGER` | Hash bucket number. |
| `CPLIST_NO` | `INTEGER` | CP list number. |
| `BCB_MUTEX` | `INTEGER` | BCB mutex. |
| `RECV_LSN_FILENO` | `INTEGER` | Receive LSN file number. |
| `RECV_LSN_OFFSET` | `INTEGER` | Receive LSN offset. |

#### 8.1.110. X$SBUFFER_FILE

Internal fixed table describing secondary buffer pool files: name, LSN, version, page count and state.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(256)` | Object name. |
| `REDO_LSN_FILENO` | `INTEGER` | REDO LSN file number. |
| `REDO_LSN_OFFSET` | `INTEGER` | REDO LSN offset. |
| `CREATE_LSN_FILENO` | `INTEGER` | Create LSN file number. |
| `CREATE_LSN_OFFSET` | `INTEGER` | Create LSN offset. |
| `SM_VERSION` | `INTEGER` | SM version. |
| `PAGE_COUNT` | `BIGINT` | Number of pages. |
| `OPENED` | `INTEGER` | Open. |
| `STATE` | `INTEGER` | Buffer file state. |

#### 8.1.111. X$SBUFFER_FLUSHER

Internal fixed table describing secondary buffer flush tasks: current work, flush and skip counters, wait and write times; source of V$SFLUSHER.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Flusher identifier. |
| `ALIVE` | `INTEGER` | Alive. |
| `CURRENT_JOB` | `INTEGER` | Current job. |
| `DOING_IO` | `INTEGER` | Doing I/O. |
| `INIOB_COUNT` | `INTEGER` | Number of INIOBs. |
| `REPLACE_FLUSH_JOBS` | `BIGINT` | Replace flush jobs. |
| `REPLACE_FLUSH_PAGES` | `BIGINT` | Replace flush pages. |
| `REPLACE_SKIP_PAGES` | `BIGINT` | Replace skip pages. |
| `CHECKPOINT_FLUSH_JOBS` | `BIGINT` | Checkpoint flush jobs. |
| `CHECKPOINT_FLUSH_PAGES` | `BIGINT` | Checkpoint flush pages. |
| `CHECKPOINT_SKIP_PAGES` | `BIGINT` | Checkpoint skip pages. |
| `OBJECT_FLUSH_JOBS` | `BIGINT` | Object flush jobs. |
| `OBJECT_FLUSH_PAGES` | `BIGINT` | Object flush pages. |
| `OBJECT_SKIP_PAGES` | `BIGINT` | Object skip pages. |
| `LAST_SLEEP_SEC` | `INTEGER` | Last sleep time (seconds). |
| `TIMEOUT` | `BIGINT` | Timeout. |
| `SIGNALED` | `BIGINT` | Signaled. |
| `TOTAL_SLEEP_SEC` | `BIGINT` | Total sleep time (seconds). |
| `TOTAL_FLUSH_PAGES` | `BIGINT` | Total flush pages. |
| `TOTAL_DW_USEC` | `BIGINT` | Total DW time (microseconds). |
| `TOTAL_WRITE_USEC` | `BIGINT` | Total write time (microseconds). |
| `TOTAL_SYNC_USEC` | `BIGINT` | Total synchronization time (microseconds). |
| `TOTAL_FLUSH_TEMP_PAGES` | `BIGINT` | Total flush temporary pages. |
| `TOTAL_TEMP_WRITE_USEC` | `BIGINT` | Total temporary write time (microseconds). |

#### 8.1.112. X$SBUFFER_FLUSH_MGR

Internal fixed table describing the secondary buffer flush manager: flusher count, checkpoint list, requests and BCB bounds; source of V$SFLUSHINFO.

| Column | Type | Description |
|---|---|---|
| `FLUSHER_COUNT` | `INTEGER` | Number of flushers. |
| `CHECKPOINT_LIST_COUNT` | `INTEGER` | Number of checkpoint lists. |
| `REQ_JOB_COUNT` | `INTEGER` | Number of request jobs. |
| `REPLACE_PAGES` | `INTEGER` | Replace pages. |
| `CHECKPOINT_PAGES` | `INTEGER` | Checkpoint pages. |
| `MIN_BCB_ID` | `INTEGER` | Minimum BCB identifier. |
| `MIN_SPACEID` | `INTEGER` | Minimum space identifier. |
| `MIN_PAGEID` | `INTEGER` | Minimum page identifier. |

#### 8.1.113. X$SBUFFER_STAT

Internal fixed table with secondary buffer statistics: pages, buckets, lists, moves, flushes, reads, writes and hits; source of V$SBUFFER_STAT.

| Column | Type | Description |
|---|---|---|
| `BUFFER_PAGES` | `INTEGER` | Buffer pages. |
| `HASH_BUCKET_COUNT` | `INTEGER` | Number of hash buckets. |
| `HASH_CHAIN_LATCH_COUNT` | `INTEGER` | Number of hash chain latches. |
| `CHECKPOINT_LIST_COUNT` | `INTEGER` | Number of checkpoint lists. |
| `HASH_PAGES` | `INTEGER` | Hash pages. |
| `MOVEDOWN_ING_PAGES` | `INTEGER` | Pages being moved down. |
| `MOVEDOWN_DONE_PAGES` | `INTEGER` | Move down DONE pages. |
| `FLUSH_ING_PAGES` | `INTEGER` | Pages being flushed. |
| `FLUSH_DONE_PAGES` | `INTEGER` | Flush DONE pages. |
| `CHECKPOINT_LIST_PAGES` | `INTEGER` | Checkpoint list pages. |
| `GET_PAGES` | `BIGINT` | Get pages. |
| `READ_PAGES` | `BIGINT` | Read pages. |
| `WRITE_PAGES` | `BIGINT` | Write pages. |
| `HIT_RATIO` | `DOUBLE` | Hit ratio. |
| `SINGLE_PAGE_READ_USEC` | `BIGINT` | Single page read time (microseconds). |
| `SINGLE_PAGE_WRITE_USEC` | `BIGINT` | Single page write time (microseconds). |
| `MPR_READ_USEC` | `BIGINT` | MPR read time (microseconds). |
| `MPR_READ_PAGES` | `BIGINT` | MPR read pages. |

#### 8.1.114. X$SEGMENT

Internal fixed table describing on-disk table and index segments: space, table and object OIDs, PID, type, state, extent count and used size; source of V$SEGMENT.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `OBJECT_ID` | `BIGINT` | Object identifier. |
| `SEGMENT_PID` | `INTEGER` | Segment PID. |
| `SEGMENT_TYPE` | `INTEGER` | Segment type. |
| `SEGMENT_STATE` | `INTEGER` | Segment state. |
| `TOTAL_EXTENT_COUNT` | `BIGINT` | Number of total extents. |
| `TOTAL_USED_SIZE` | `BIGINT` | Total used size. |

#### 8.1.115. X$SEQ

Internal fixed table describing sequences: OID, current, initial and last synchronized values, increment, bounds and flags; source of V$SEQ.

| Column | Type | Description |
|---|---|---|
| `SEQ_OID` | `BIGINT` | Sequence OID. |
| `CURRENT_SEQ` | `BIGINT` | Current sequence. |
| `START_SEQ` | `BIGINT` | Start sequence. |
| `INCREMENT_SEQ` | `BIGINT` | Increment sequence. |
| `SYNC_INTERVAL` | `BIGINT` | Synchronization interval. |
| `MAX_SEQ` | `BIGINT` | Maximum sequence. |
| `MIN_SEQ` | `BIGINT` | Minimum sequence. |
| `LAST_SYNC_SEQ` | `BIGINT` | Last synchronization sequence. |
| `FLAG` | `INTEGER` | Flag. |

#### 8.1.116. X$SERVICE_THREAD

Internal fixed table describing service threads: type, state, mode, session and statement, times, task counters and thread identifier; source of V$SERVICE_THREAD.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Service thread identifier. |
| `TYPE` | `BIGINT` | Service thread type. |
| `STATE` | `BIGINT` | Service thread state. |
| `RUN_MODE` | `BIGINT` | Run mode. |
| `SESSION_ID` | `BIGINT` | Session identifier. |
| `STATEMENT_ID` | `INTEGER` | Statement identifier. |
| `START_TIME` | `INTEGER` | Start time. |
| `EXECUTE_TIME` | `BIGINT` | Execute time. |
| `TASK_COUNT` | `INTEGER` | Number of tasks. |
| `READY_TASK_COUNT` | `INTEGER` | Number of ready tasks. |
| `IN_TASK_COUNT_FROM_IDLE` | `INTEGER` | Task COUNT idle. |
| `IN_TASK_COUNT_FROM_BUSY` | `INTEGER` | Task COUNT busy. |
| `OUT_TASK_COUNT_IN_IDLE_STATE` | `INTEGER` | Output task COUNT idle state. |
| `OUT_TASK_COUNT_IN_BUSY_STATE` | `INTEGER` | Output task COUNT busy state. |
| `BUSY_EXPERIECENCE_CNT` | `INTEGER` | Number of busy experiecences. |
| `LIFE_SPAN` | `INTEGER` | Lifetime span. |
| `THREAD_ID` | `BIGINT` | Thread identifier. |

#### 8.1.117. X$SERVICE_THREAD_MGR

Internal fixed table describing the service thread manager: added and removed thread counts; source of V$SERVICE_THREAD_MGR.

| Column | Type | Description |
|---|---|---|
| `ADD_THR_COUNT` | `INTEGER` | Number of add threads. |
| `REMOVE_THR_COUNT` | `INTEGER` | Number of remove threads. |

#### 8.1.118. X$SESSION

Internal fixed table describing a client session: settings, transaction, client details, NLS, modes and timeouts; basis of V$SESSION, V$NLS_PARAMETERS and V$SESSION_WAIT.

| Column | Type | Description |
|---|---|---|
| `ID` | `BIGINT` | Session identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `TASK_STATE` | `INTEGER` | Task state. |
| `EVENTFLAG` | `BIGINT` | Event flag. |
| `COMM_NAME` | `VARCHAR(64)` | Communication name. |
| `XA_SESSION_FLAG` | `INTEGER` | XA session flag. |
| `XA_ASSOCIATE_FLAG` | `INTEGER` | XA associate flag. |
| `QUERY_TIME_LIMIT` | `BIGINT` | Query time limit. |
| `DDL_TIME_LIMIT` | `BIGINT` | DDL time limit. |
| `FETCH_TIME_LIMIT` | `BIGINT` | Fetch time limit. |
| `UTRANS_TIME_LIMIT` | `BIGINT` | UTRANS time limit. |
| `IDLE_TIME_LIMIT` | `BIGINT` | Idle time limit. |
| `IDLE_START_TIME` | `INTEGER` | Idle start time. |
| `ACTIVE_FLAG` | `INTEGER` | Active flag. |
| `OPENED_STMT_COUNT` | `INTEGER` | Number of open statements. |
| `CLIENT_PACKAGE_VERSION` | `VARCHAR(40)` | Client package version. |
| `CLIENT_PROTOCOL_VERSION` | `VARCHAR(40)` | Client protocol version. |
| `CLIENT_PID` | `BIGINT` | Client PID. |
| `CLIENT_TYPE` | `VARCHAR(40)` | Client type. |
| `CLIENT_APP_INFO` | `VARCHAR(128)` | Client application information. |
| `MODULE` | `VARCHAR(128)` | Module. |
| `ACTION` | `VARCHAR(128)` | Action. |
| `CLIENT_NLS` | `VARCHAR(40)` | Client NLS settings. |
| `DB_USERNAME` | `VARCHAR(128)` | Database user name. |
| `DB_USERID` | `INTEGER` | Database user identifier. |
| `DEFAULT_TBSID` | `BIGINT` | Default tablespace identifier. |
| `DEFAULT_TEMP_TBSID` | `BIGINT` | Default temporary tablespace identifier. |
| `SYSDBA_FLAG` | `INTEGER` | SYSDBA flag. |
| `AUTOCOMMIT_FLAG` | `INTEGER` | Autocommit flag. |
| `SESSION_STATE` | `INTEGER` | Session state. |
| `ISOLATION_LEVEL` | `INTEGER` | Isolation level. |
| `REPLICATION_MODE` | `INTEGER` | Replication mode. |
| `TRANSACTION_MODE` | `INTEGER` | Transaction mode. |
| `COMMIT_WRITE_WAIT_MODE` | `INTEGER` | Commit write wait mode. |
| `TRX_UPDATE_MAX_LOGSIZE` | `BIGINT` | Transaction update maximum log size. |
| `OPTIMIZER_MODE` | `INTEGER` | Optimizer mode. |
| `HEADER_DISPLAY_MODE` | `INTEGER` | Header display mode. |
| `CURRENT_STMT_ID` | `INTEGER` | Current statement identifier. |
| `STACK_SIZE` | `INTEGER` | Stack size. |
| `DEFAULT_DATE_FORMAT` | `VARCHAR(64)` | Default date format. |
| `PARALLEL_DML_MODE` | `INTEGER` | Parallel DML mode. |
| `LOGIN_TIME` | `INTEGER` | Login time. |
| `NLS_NCHAR_CONV_EXCP` | `INTEGER` | NLS NCHAR conversion exception. |
| `NLS_NCHAR_LITERAL_REPLACE` | `INTEGER` | NLS NCHAR literal replace. |
| `AUTO_REMOTE_EXEC` | `INTEGER` | Automatic remote execute. |
| `FAILOVER_SOURCE` | `VARCHAR(256)` | Failover source. |
| `NLS_TERRITORY` | `VARCHAR(40)` | NLS territory. |
| `NLS_ISO_CURRENCY` | `VARCHAR(40)` | NLS ISO currency. |
| `NLS_CURRENCY` | `VARCHAR(10)` | NLS currency. |
| `NLS_NUMERIC_CHARACTERS` | `VARCHAR(2)` | NLS numeric format characters. |
| `TIME_ZONE` | `VARCHAR(40)` | Time zone. |
| `LOB_CACHE_THRESHOLD` | `INTEGER` | LOB cache threshold. |
| `QUERY_REWRITE_ENABLE` | `INTEGER` | Query rewrite enablement. |
| `DBLINK_GLOBAL_TRANSACTION_LEVEL` | `INTEGER` | Database link global transaction level. |
| `DBLINK_REMOTE_STATEMENT_AUTOCOMMIT` | `INTEGER` | Database link remote statement autocommit. |
| `MAX_STATEMENTS_PER_SESSION` | `INTEGER` | Maximum statements per session. |
| `SSL_CIPHER` | `VARCHAR(256)` | SSL cipher. |
| `SSL_CERTIFICATE_SUBJECT` | `VARCHAR(256)` | SSL certificate subject. |
| `SSL_CERTIFICATE_ISSUER` | `VARCHAR(256)` | SSL certificate issuer. |
| `REPLICATION_DDL_SYNC` | `INTEGER` | Replication DDL synchronization. |
| `REPLICATION_DDL_SYNC_TIMELIMIT` | `BIGINT` | Replication DDL synchronization time limit. |
| `SHARD_PIN` | `VARCHAR(20)` | Shard PIN. |
| `SHARD_META_NUMBER` | `BIGINT` | Shard metadata number. |
| `SHARD_CLIENT` | `INTEGER` | Shard client. |
| `SHARD_SESSION_TYPE` | `INTEGER` | Shard session type. |
| `MESSAGE_CALLBACK` | `INTEGER` | Message callback. |
| `GLOBAL_TRANSACTION_LEVEL` | `INTEGER` | Global transaction level. |
| `ALLOC_TRANSACTION_RETRY_COUNT` | `BIGINT` | Number of allocated transaction retries. |
| `NORMALFORM_MAXIMUM` | `INTEGER` | Maximum normal form. |
| `__OPTIMIZER_DEFAULT_TEMP_TBS_TYPE` | `INTEGER` | Optimizer default temporary tablespace type. |
| `SHARD_INTERNAL_LOCAL_OPERATION` | `INTEGER` | Shard internal structure local operation. |
| `ST_OBJECT_BUFFER_SIZE` | `INTEGER` | ST object buffer size. |
| `TRCLOG_DETAIL_PREDICATE` | `INTEGER` | Trace log detail predicate. |
| `OPTIMIZER_DISK_INDEX_COST_ADJ` | `INTEGER` | Optimizer disk index cost adjustment. |
| `OPTIMIZER_MEMORY_INDEX_COST_ADJ` | `INTEGER` | Optimizer memory index cost adjustment. |
| `RECYCLEBIN_ENABLE` | `INTEGER` | Recycle bin enable. |
| `__USE_OLD_SORT` | `INTEGER` | Use the old sort type. |
| `ARITHMETIC_OPERATION_MODE` | `INTEGER` | Arithmetic operation mode. |
| `RESULT_CACHE_ENABLE` | `INTEGER` | Result cache enable. |
| `TOP_RESULT_CACHE_MODE` | `INTEGER` | Top result cache mode. |
| `OPTIMIZER_AUTO_STATS` | `INTEGER` | Optimizer automatic statistics. |
| `__OPTIMIZER_TRANSITIVITY_OLD_RULE` | `INTEGER` | Optimizer transitivity old rule. |
| `OPTIMIZER_PERFORMANCE_VIEW` | `INTEGER` | Optimizer performance view. |
| `__PRINT_OUT_ENABLE` | `INTEGER` | Print output enable. |
| `TRCLOG_DETAIL_SHARD` | `INTEGER` | Trace log shard detail. |
| `SERIAL_EXECUTE_MODE` | `INTEGER` | Serial execute mode. |
| `TRCLOG_DETAIL_INFORMATION` | `INTEGER` | Trace log detail information. |
| `__REDUCE_PARTITION_PREPARE_MEMORY` | `INTEGER` | Reduce partition prepare memory. |
| `TRANSACTIONAL_DDL` | `INTEGER` | Transactional DDL. |
| `GLOBAL_DDL` | `INTEGER` | Global DDL. |
| `GCTX_COORD_SCN` | `BIGINT` | GC context coordinate SCN. |
| `GCTX_PREPARE_SCN` | `BIGINT` | GC context prepare SCN. |
| `GCTX_GLOBAL_COMMIT_SCN` | `BIGINT` | GC context global commit SCN. |
| `GCTX_LAST_SYSTEM_SCN` | `BIGINT` | GC context last system SCN. |
| `SHARD_STATEMENT_RETRY` | `INTEGER` | Shard statement retry. |
| `INDOUBT_FETCH_TIMEOUT` | `INTEGER` | In-doubt fetch timeout. |
| `INDOUBT_FETCH_METHOD` | `INTEGER` | In-doubt fetch method. |
| `SHARD_DDL_LOCK_TIMEOUT` | `INTEGER` | Shard DDL lock timeout. |
| `SHARD_DDL_LOCK_TRY_COUNT` | `INTEGER` | Shard DDL lock attempt count. |
| `DDL_LOCK_TIMEOUT` | `INTEGER` | DDL lock timeout. |
| `__OPTIMIZER_PLAN_HASH_OR_SORT_METHOD` | `INTEGER` | Optimizer plan hash or sort method. |
| `__OPTIMIZER_BUCKET_COUNT_MAX` | `INTEGER` | Maximum optimizer bucket count. |
| `__OPTIMIZER_ELIMINATE_COMMON_SUBEXPRESS` | `INTEGER` | Optimizer eliminated common subexpression. |
| `LAST_SHARD_META_NUMBER` | `BIGINT` | Last shard metadata number. |
| `RECEIVED_SHARD_META_NUMBER` | `BIGINT` | Received shard metadata number. |
| `SHARD_STMT_EXEC_SEQ` | `INTEGER` | Shard statement execute sequence. |

#### 8.1.119. X$SESSIONMGR

Internal fixed table with session manager statistics: counts of login, idle, query, DDL and fetch tasks and timeouts, and termination count; source of V$SESSIONMGR.

| Column | Type | Description |
|---|---|---|
| `TASK_COUNT` | `INTEGER` | Number of tasks. |
| `BASE_TIME` | `INTEGER` | Base time. |
| `LOGIN_TIMEOUT_COUNT` | `INTEGER` | Login timeout count. |
| `IDLE_TIMEOUT_COUNT` | `INTEGER` | Number of idle timeouts. |
| `QUERY_TIMEOUT_COUNT` | `INTEGER` | Number of query timeouts. |
| `DDL_TIMEOUT_COUNT` | `INTEGER` | Number of DDL timeouts. |
| `FETCH_TIMEOUT_COUNT` | `INTEGER` | Number of fetch timeouts. |
| `UTRANS_TIMEOUT_COUNT` | `INTEGER` | Number of UTRANS timeouts. |
| `SESSION_TERMINATE_COUNT` | `INTEGER` | Number of session terminates. |

#### 8.1.120. X$SESSION_EVENT

Internal fixed table with accumulated wait statistics per session: event, wait and timeout counts, total, average and maximum time; used by V$SESSION_EVENT and V$SESSION_WAIT_CLASS.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `EVENT_ID` | `INTEGER` | Event identifier. |
| `TOTAL_WAITS` | `BIGINT` | Total waits. |
| `TOTAL_TIMEOUTS` | `BIGINT` | Total timeouts. |
| `TIME_WAITED` | `BIGINT` | Time waited. |
| `AVERAGE_WAIT` | `BIGINT` | Average wait time. |
| `MAX_WAIT` | `BIGINT` | Maximum wait. |
| `TIME_WAITED_MICRO` | `BIGINT` | Time waited (microseconds). |

#### 8.1.121. X$SESSTAT

Internal fixed table with system statistic values for a session: SID, statistic number and value; together with X$STATNAME it forms V$SESSTAT.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `SEQNUM` | `INTEGER` | Sequence number. |
| `VALUE` | `BIGINT` | Metric value. |

#### 8.1.122. X$SHARD_CONNECTION_INFO

Internal fixed table about sharding node connections: node identifier and name, channel, access count and failure flag; basis of S$CONNECTION_INFO.

| Column | Type | Description |
|---|---|---|
| `NODE_ID` | `INTEGER` | Node identifier. |
| `NODE_NAME` | `VARCHAR(40)` | Node name. |
| `COMM_NAME` | `VARCHAR(64)` | Communication name. |
| `TOUCH_COUNT` | `INTEGER` | Number of touches. |
| `LINK_FAILURE` | `INTEGER` | Link failure. |

#### 8.1.123. X$SHARD_DATA_NODE_INFO

Internal fixed table about sharding data node state: meta node and status.

| Column | Type | Description |
|---|---|---|
| `SMN` | `BIGINT` | SMN. |
| `SHARD_STATUS` | `INTEGER` | Shard state. |

#### 8.1.124. X$SHARD_META_NODE_INFO

Internal fixed table listing sharding metadata nodes: SMN identifier.

| Column | Type | Description |
|---|---|---|
| `SMN` | `BIGINT` | SMN. |

#### 8.1.125. X$SHARD_NOTIFIER_TRANSACTION_INFO

Internal fixed table describing sharding notifier transactions: global and local identifiers, XID, statement, result, target, parent XID, state and commit SCN; source of V$SHARD_NOTIFIER_TRANSACTION_INFO.

| Column | Type | Description |
|---|---|---|
| `GLOBAL_TRANSACTION_ID` | `INTEGER` | Global transaction identifier. |
| `TRANSACTION_ID` | `INTEGER` | Transaction identifier. |
| `GLOBAL_XID` | `VARCHAR(256)` | Global XID. |
| `XID` | `VARCHAR(256)` | XID. |
| `REQUEST_TRANSACTION` | `INTEGER` | Request transaction. |
| `TRANSACTION_RESULT` | `VARCHAR(10)` | Transaction result. |
| `TARGET_INFO` | `VARCHAR(40)` | Target information. |
| `PARENT_XID` | `VARCHAR(256)` | Parent XID. |
| `TRANSACTION_STATE` | `INTEGER` | Transaction state. |
| `COMMIT_SCN` | `BIGINT` | Commit SCN. |

#### 8.1.126. X$SNAPSHOT

Internal fixed table about snapshot export settings: SCN, time and memory and undo use at the start and now; source of V$SNAPSHOT.

| Column | Type | Description |
|---|---|---|
| `SCN` | `BIGINT` | SCN. |
| `BEGIN_TIME` | `BIGINT` | Begin time. |
| `BEGIN_MEM_USAGE` | `INTEGER` | Begin memory usage. |
| `BEGIN_DISK_UNDO_USAGE` | `INTEGER` | Begin disk rollback usage. |
| `CURRENT_TIME` | `BIGINT` | Current time. |
| `CURRENT_MEM_USAGE` | `INTEGER` | Current memory usage. |
| `CURRENT_DISK_UNDO_USAGE` | `INTEGER` | Current disk rollback usage. |

#### 8.1.127. X$SQLTEXT

Internal fixed table with current SQL text by fragment: session, statement identifier, fragment number and text; source of V$SQLTEXT.

| Column | Type | Description |
|---|---|---|
| `SID` | `INTEGER` | SID. |
| `STMT_ID` | `INTEGER` | Statement identifier. |
| `PIECE` | `INTEGER` | Piece. |
| `TEXT` | `VARCHAR(64)` | Text. |

#### 8.1.128. X$SQL_PLAN_CACHE

Internal fixed table about SQL plan cache state: hits, misses, inserts and evictions, current size and hot and cold LRU sizes; source of V$SQL_PLAN_CACHE.

| Column | Type | Description |
|---|---|---|
| `CACHE_HIT_COUNT` | `BIGINT` | Number of cache hits. |
| `CACHE_MISS_COUNT` | `BIGINT` | Number of cache miss. |
| `CACHE_IN_FAIL_COUNT` | `BIGINT` | Number of cache failures. |
| `CACHE_OUT_COUNT` | `BIGINT` | Number of cache outputs. |
| `CACHE_INSERTED_COUNT` | `BIGINT` | Number of cache inserteds. |
| `CURRENT_CACHE_OBJ_CNT` | `INTEGER` | Number of current cache objects. |
| `NONE_CACHE_SQL_TRY_COUNT` | `BIGINT` | Number of none cache SQL tries. |
| `CURRENT_CACHE_SIZE` | `BIGINT` | Current cache size. |
| `MAX_CACHE_SIZE` | `BIGINT` | Maximum cache size. |
| `CURRENT_HOT_LRU_SIZE` | `BIGINT` | Current hot LRU size. |
| `CURRENT_COLD_LRU_SIZE` | `BIGINT` | Current cold LRU size. |

#### 8.1.129. X$SQL_PLAN_CACHE_PCO

Internal fixed table describing PCO entries in the plan cache: text and plan identifiers, creation reason, hits, rebuilds, state, LRU region and size; source of V$SQL_PLAN_CACHE_PCO.

| Column | Type | Description |
|---|---|---|
| `SQL_TEXT_ID` | `VARCHAR(64)` | SQL text identifier. |
| `PCO_ID` | `INTEGER` | PCO identifier. |
| `CREATE_REASON` | `INTEGER` | Create reason. |
| `HIT_COUNT` | `INTEGER` | Number of hits. |
| `REBUILD_COUNT` | `INTEGER` | Number of rebuilds. |
| `PLAN_STATE` | `INTEGER` | Plan state. |
| `LRU_REGION` | `INTEGER` | LRU region. |
| `PLAN_SIZE` | `INTEGER` | Plan size. |
| `FIX_COUNT` | `INTEGER` | Number of fixes. |
| `PLAN_CACHE_KEEP` | `INTEGER` | Plan cache keep. |

#### 8.1.130. X$SQL_PLAN_CACHE_SQLTEXT

Internal fixed table describing SQL text in the plan cache: identifier, text, child PCO count and pin flag; source of V$SQL_PLAN_CACHE_SQLTEXT.

| Column | Type | Description |
|---|---|---|
| `SQL_TEXT_ID` | `VARCHAR(64)` | SQL text identifier. |
| `SQL_TEXT` | `VARCHAR(16384)` | SQL statement text. |
| `CHILD_PCO_COUNT` | `INTEGER` | Number of child PCOs. |
| `CHILD_PCO_CREATE_COUNT` | `INTEGER` | Number of child PCO creates. |
| `PLAN_CACHE_KEEP` | `INTEGER` | Plan cache keep. |

#### 8.1.131. X$STABLE_MEM_DATAFILES

Internal fixed table describing stable memory data files: space identifier and full file path; source of V$STABLE_MEM_DATAFILES.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `MEM_DATA_FILE` | `VARCHAR(4096)` | Memory data file. |

#### 8.1.132. X$STATEMENT

Internal fixed table describing session statements: identifiers, text, execution time, row and page counters, wait and plan statistics; basis of V$STATEMENT and V$LOCK_STATEMENT.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Object identifier. |
| `PARENT_ID` | `INTEGER` | Parent identifier. |
| `CURSOR_TYPE` | `INTEGER` | Cursor type. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `TX_ID` | `BIGINT` | Transaction identifier. |
| `QUERY` | `VARCHAR(16384)` | Query text. |
| `LAST_QUERY_START_TIME` | `INTEGER` | Last query start time. |
| `QUERY_START_TIME` | `INTEGER` | Query start time. |
| `FETCH_START_TIME` | `INTEGER` | Fetch start time. |
| `STATE` | `INTEGER` | Statement state. |
| `FETCH_STATE` | `INTEGER` | Fetch state. |
| `ARRAY_FLAG` | `INTEGER` | Array flag. |
| `ROW_NUMBER` | `INTEGER` | Row number. |
| `TOTAL_ROW_NUMBER` | `INTEGER` | Total row number. |
| `EXECUTE_FLAG` | `INTEGER` | Execute flag. |
| `BEGIN_FLAG` | `INTEGER` | Begin flag. |
| `TOTAL_TIME` | `BIGINT` | Total time. |
| `SOFT_PREPARE_TIME` | `BIGINT` | Soft prepare time. |
| `PARSE_TIME` | `BIGINT` | Parse text time. |
| `VALIDATE_TIME` | `BIGINT` | Validation time. |
| `OPTIMIZE_TIME` | `BIGINT` | Optimize time. |
| `EXECUTE_TIME` | `BIGINT` | Execute time. |
| `FETCH_TIME` | `BIGINT` | Fetch time. |
| `SQL_CACHE_TEXT_ID` | `VARCHAR(64)` | SQL cache text identifier. |
| `SQL_CACHE_PCO_ID` | `INTEGER` | SQL cache PCO identifier. |
| `DRDB_DML_ANALYZE_TIME` | `BIGINT` | DRDB DML analyze time. |
| `DRDB_DML_RECORD_LOCK_VALIDATE_TIME` | `BIGINT` | DRDB DML record lock validation time. |
| `DRDB_DML_ALLOCATE_SLOT_TIME` | `BIGINT` | DRDB DML allocate slot time. |
| `DRDB_DML_WRITE_UNDO_RECORD_TIME` | `BIGINT` | DRDB DML write rollback record time. |
| `DRDB_DML_ALLOCATE_TSS_TIME` | `BIGINT` | DRDB DML allocate TSS time. |
| `DRDB_DML_ALLOCATE_UNDO_PAGE_TIME` | `BIGINT` | DRDB DML allocate rollback page time. |
| `DRDB_DML_INDEX_OPER_TIME` | `BIGINT` | DRDB DML index operation time. |
| `DRDB_TRANS_LOGICAL_AGING_TIME` | `BIGINT` | DRDB transaction logical aging time. |
| `DRDB_TRANS_PHYSICAL_AGING_TIME` | `BIGINT` | DRDB transaction physical aging time. |
| `PLAN_CACHE_REPLACE_TIME` | `BIGINT` | Plan cache replace time. |
| `PLAN_CACHE_VICTIM_FREE_IN_REPLACE_TIME` | `BIGINT` | Plan cache victim free replace time. |
| `OPTIMIZER` | `BIGINT` | Optimizer. |
| `COST` | `BIGINT` | Cost. |
| `USED_MEMORY` | `BIGINT` | Used memory. |
| `READ_PAGE` | `BIGINT` | Read page. |
| `WRITE_PAGE` | `BIGINT` | Write page. |
| `GET_PAGE` | `BIGINT` | Get page. |
| `CREATE_PAGE` | `BIGINT` | Create page. |
| `UNDO_READ_PAGE` | `BIGINT` | Rollback read page. |
| `UNDO_WRITE_PAGE` | `BIGINT` | Rollback write page. |
| `UNDO_GET_PAGE` | `BIGINT` | Rollback get page. |
| `UNDO_CREATE_PAGE` | `BIGINT` | Rollback create page. |
| `MEM_CURSOR_FULL_SCAN` | `BIGINT` | Memory cursor full scan. |
| `MEM_CURSOR_INDEX_SCAN` | `BIGINT` | Memory cursor index scan. |
| `DISK_CURSOR_FULL_SCAN` | `BIGINT` | Disk cursor full scan. |
| `DISK_CURSOR_INDEX_SCAN` | `BIGINT` | Disk cursor index scan. |
| `EXECUTE_SUCCESS` | `BIGINT` | Execute success. |
| `EXECUTE_FAILURE` | `BIGINT` | Execute failure. |
| `FETCH_SUCCESS` | `BIGINT` | Fetch success. |
| `FETCH_FAILURE` | `BIGINT` | Fetch failure. |
| `PROCESS_ROW` | `BIGINT` | Process row. |
| `MEMORY_TABLE_ACCESS_COUNT` | `BIGINT` | Number of memory table access. |
| `SEQNUM` | `INTEGER` | Sequence number. |
| `P1` | `BIGINT` | Parameter 1. |
| `P2` | `BIGINT` | Parameter 2. |
| `P3` | `BIGINT` | Parameter 3. |
| `WAIT_TIME` | `BIGINT` | Wait time. |
| `SECOND_IN_TIME` | `BIGINT` | Second time. |
| `SIMPLE_QUERY` | `INTEGER` | Simple query. |
| `SHARD_PIN` | `VARCHAR(20)` | Shard PIN. |
| `SHARD_SESSION_TYPE` | `INTEGER` | Shard session type. |
| `SHARD_QUERY_TYPE` | `INTEGER` | Shard query type. |
| `MATHEMATICS_TEMP_MEMORY` | `BIGINT` | Mathematics temporary memory. |
| `GCTX_REQUEST_SCN` | `BIGINT` | GC context request SCN. |
| `DISTRIBUTION_FIRST_STMT_SCN` | `BIGINT` | Distribution first statement SCN. |
| `DISTRIBUTION_FIRST_STMT_TIME` | `BIGINT` | Distribution first statement time. |
| `DISTRIBUTION_LEVEL` | `INTEGER` | Distribution level. |
| `REBUILD_COUNT` | `INTEGER` | Number of rebuilds. |
| `SHARD_PARTIAL_EXEC_TYPE` | `INTEGER` | Shard partial execute type. |

#### 8.1.133. X$STATNAME

Internal fixed table mapping system statistic numbers to names; basis of V$STATNAME, V$SYSSTAT and V$SESSTAT.

| Column | Type | Description |
|---|---|---|
| `SEQNUM` | `INTEGER` | Sequence number. |
| `NAME` | `VARCHAR(128)` | Statistic name. |

#### 8.1.134. X$SYSSTAT

Internal fixed table with accumulated system statistic values: number and value; together with X$STATNAME it forms V$SYSSTAT.

| Column | Type | Description |
|---|---|---|
| `SEQNUM` | `INTEGER` | Sequence number. |
| `VALUE` | `BIGINT` | Metric value. |

#### 8.1.135. X$SYSTEM_CONFLICT_PAGE

Internal fixed table about page latch conflicts by type: miss count and total wait time; source of V$SYSTEM_CONFLICT_PAGE.

| Column | Type | Description |
|---|---|---|
| `PAGE_TYPE` | `INTEGER` | Page type. |
| `LATCH_MISS_CNT` | `BIGINT` | Number of latch miss. |
| `LATCH_MISS_TIME` | `BIGINT` | Latch miss time. |

#### 8.1.136. X$SYSTEM_EVENT

Internal fixed table with accumulated system wait statistics: event, wait and timeout counts, total, average and maximum time; used by V$SYSTEM_EVENT and V$SYSTEM_WAIT_CLASS.

| Column | Type | Description |
|---|---|---|
| `EVENT_ID` | `INTEGER` | Event identifier. |
| `TOTAL_WAITS` | `BIGINT` | Total waits. |
| `TOTAL_TIMEOUTS` | `BIGINT` | Total timeouts. |
| `TIME_WAITED` | `BIGINT` | Time waited. |
| `AVERAGE_WAIT` | `BIGINT` | Average wait time. |
| `TIME_WAITED_MICRO` | `BIGINT` | Time waited (microseconds). |
| `MAX_WAIT` | `BIGINT` | Maximum wait. |

#### 8.1.137. X$TABLE

Internal fixed table cataloging tables and views: name, slot size and column count; basis of V$TABLE and V$ALLCOLUMN.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(39)` | Object name. |
| `SLOTSIZE` | `INTEGER` | Slot size. |
| `COLUMNCOUNT` | `SMALLINT` | Column count. |

#### 8.1.138. X$TABLESPACES

Internal fixed table describing tablespaces: identifier, extent and segment management, file and page counts, page size and free extent cache; source of V$TABLESPACES and V$VOL_TABLESPACES.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Tablespace identifier. |
| `NEXT_FILE_ID` | `INTEGER` | Next file identifier. |
| `EXTENT_MANAGEMENT` | `VARCHAR(20)` | Extent management. |
| `SEGMENT_MANAGEMENT` | `VARCHAR(20)` | Segment management. |
| `DATAFILE_COUNT` | `INTEGER` | Number of data files. |
| `TOTAL_PAGE_COUNT` | `BIGINT` | Number of total pages. |
| `ALLOCATED_PAGE_COUNT` | `BIGINT` | Number of allocated pages. |
| `EXTENT_PAGE_COUNT` | `INTEGER` | Number of extent pages. |
| `PAGE_SIZE` | `INTEGER` | Page size. |
| `CACHED_FREE_EXTENT_COUNT` | `BIGINT` | Number of cached free extents. |

#### 8.1.139. X$TABLESPACES_HEADER

Internal fixed table with tablespace headers: name, type, state, state bits and log compression flag.

| Column | Type | Description |
|---|---|---|
| `ID` | `INTEGER` | Tablespace header identifier. |
| `NAME` | `VARCHAR(40)` | Tablespace name. |
| `TYPE` | `INTEGER` | Object type. |
| `STATE` | `VARCHAR(25)` | Object state. |
| `STATE_BITSET` | `INTEGER` | STATE bit set. |
| `ATTR_LOG_COMPRESS` | `INTEGER` | Attribute log compression. |

#### 8.1.140. X$TABLE_INFO

Internal fixed table describing in-memory, on-disk and temporary tables: type, OID, pages and slots, sizes, segment settings and conflict counters; basis of V$MEMTBL_INFO, V$DISKTBL_INFO and V$QUEUE_DELETE_OFF.

| Column | Type | Description |
|---|---|---|
| `TABLESPACE_ID` | `SMALLINT` | Tablespace identifier. |
| `TABLE_TYPE` | `INTEGER` | Table type. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `MEM_PAGE_CNT` | `BIGINT` | Number of memory pages. |
| `MEM_VAR_PAGE_CNT` | `BIGINT` | Number of memory variable pages. |
| `MEM_SLOT_CNT` | `INTEGER` | Number of memory slots. |
| `MEM_SLOT_SIZE` | `BIGINT` | Memory slot size. |
| `FIXED_USED_MEM` | `BIGINT` | Fixed used memory. |
| `VAR_USED_MEM` | `BIGINT` | Variable used memory. |
| `MEM_FIRST_PAGEID` | `BIGINT` | Memory first page identifier. |
| `DISK_TOTAL_PAGE_CNT` | `BIGINT` | Number of disk total pages. |
| `DISK_PAGE_CNT` | `BIGINT` | Number of disk pages. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `META_PAGE` | `INTEGER` | Metadata page. |
| `FST_EXTRID` | `BIGINT` | FST extent RID. |
| `LST_EXTRID` | `BIGINT` | List extent RID. |
| `PCTFREE` | `SMALLINT` | Free space percentage. |
| `PCTUSED` | `SMALLINT` | Used space threshold. |
| `INIT_TRANS` | `SMALLINT` | Initial transaction count. |
| `MAX_TRANS` | `SMALLINT` | Maximum number of transactions. |
| `INITEXTENTS` | `INTEGER` | Initial extent count. |
| `NEXTEXTENTS` | `INTEGER` | Next extent count. |
| `MINEXTENTS` | `INTEGER` | Minimum extent count. |
| `MAXEXTENTS` | `INTEGER` | Maximum extent count. |
| `OLD_VERSION_COUNT` | `BIGINT` | Number of old versions. |
| `STATEMENT_REBUILD_COUNT` | `BIGINT` | Number of statement rebuilds. |
| `UNIQUE_VIOLATION_COUNT` | `BIGINT` | Number of unique violations. |
| `UPDATE_RETRY_COUNT` | `BIGINT` | Number of update retries. |
| `DELETE_RETRY_COUNT` | `BIGINT` | Number of delete retries. |
| `COMPRESSED_LOGGING` | `INTEGER` | Compressed logging. |
| `IS_CONSISTENT` | `INTEGER` | Consistency flag. |
| `DELETE_ON` | `INTEGER` | Delete. |
| `FIXED_RECORD_CNT` | `BIGINT` | Number of fixed records. |

#### 8.1.141. X$TEMPINFO

Internal fixed table with summary disk temporary table usage: name, value and unit; source of V$DISK_TEMP_INFO.

| Column | Type | Description |
|---|---|---|
| `NAME` | `CHAR(36)` | Temporary information name. |
| `VALUE` | `CHAR(36)` | Metric value. |
| `UNIT` | `CHAR(36)` | Unit. |

#### 8.1.142. X$TEMPTABLE_STATS

Internal fixed table about current use of each disk temporary table: SQL, time, I/O operations, work area sizes and statistics; source of V$DISK_TEMP_STAT.

| Column | Type | Description |
|---|---|---|
| `SLOT_IDX` | `INTEGER` | Slot IDX. |
| `SQL_TEXT` | `CHAR(16384)` | SQL statement text. |
| `CREATE_TIME` | `CHAR(36)` | Create time. |
| `DROP_TIME` | `CHAR(36)` | Drop time. |
| `CONSUME_TIME` | `INTEGER` | Consume time. |
| `TBS_ID` | `INTEGER` | Tablespace identifier. |
| `TRANSACTION_ID` | `BIGINT` | Transaction identifier. |
| `STATE` | `CHAR(36)` | Temporary table statistics state. |
| `IO_PASS_NUMBER` | `INTEGER` | I/O pass number. |
| `ESTIMATED_OPTIMAL_SIZE` | `BIGINT` | Estimated optimal size. |
| `ESTIMATED_SUB_OPTIMAL_SIZE` | `BIGINT` | Estimated subordinate optimal size. |
| `READ_COUNT` | `BIGINT` | Number of reads. |
| `WRITE_COUNT` | `BIGINT` | Number of writes. |
| `WRITE_PAGE_COUNT` | `BIGINT` | Number of write pages. |
| `OVER_ALLOC_COUNT` | `BIGINT` | Number of over-allocations. |
| `ALLOC_WAIT_COUNT` | `BIGINT` | Number of allocated waits. |
| `WORK_AREA_SIZE` | `BIGINT` | Work area size. |
| `MAX_WORK_AREA_SIZE` | `BIGINT` | Maximum work area size. |
| `NORMAL_AREA_SIZE` | `BIGINT` | Normal area size. |
| `RUNTIME_MAP_SIZE` | `BIGINT` | Runtime map size. |
| `RECORD_COUNT` | `BIGINT` | Number of records. |
| `RECORD_LENGTH` | `INTEGER` | Record length. |
| `MERGE_RUN_COUNT` | `INTEGER` | Number of merge runs. |
| `HEIGHT` | `INTEGER` | Height. |
| `LAST_OPERATION` | `CHAR(36)` | Last operation. |
| `EXTRA_STAT1` | `BIGINT` | Statistics 1. |
| `EXTRA_STAT2` | `BIGINT` | Statistics 2. |

#### 8.1.143. X$TEMP_BTREE_HEADER

Internal fixed table with temporary index B-tree headers: used and prepared node counts, uniqueness, build type and consistency.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_TBS_ID` | `INTEGER` | Index tablespace identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `IS_UNIQUE` | `CHAR(1)` | Uniqueness flag. |
| `IS_NOT_NULL` | `CHAR(1)` | NOT NULL flag. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `PREPARE_NODE_COUNT` | `INTEGER` | Number of prepare nodes. |
| `BUILT_TYPE` | `CHAR(1)` | Build type. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |

#### 8.1.144. X$TEMP_BTREE_STAT

Internal fixed table with temporary B-tree counters: latches, key comparisons and checks, node splits and deletions, key distribution.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `TREE_LATCH_TRY_COUNT` | `BIGINT` | Number of tree latch tries. |
| `TREE_LATCH_LOCK_COUNT` | `BIGINT` | Number of tree latch locks. |
| `TREE_LATCH_MISS_COUNT` | `BIGINT` | Number of tree latch miss. |
| `KEY_COUNT` | `BIGINT` | Number of keys. |
| `KEY_COMPARE_COUNT_BY_STMT` | `BIGINT` | Key comparison COUNT statement. |
| `KEY_VALIDATION_COUNT_BY_STMT` | `BIGINT` | Key validation COUNT statement. |
| `NODE_SPLIT_COUNT_BY_STMT` | `BIGINT` | Node split COUNT statement. |
| `NODE_DELETE_COUNT_BY_STMT` | `BIGINT` | Node delete COUNT statement. |
| `KEY_COMPARE_COUNT_BY_AGER` | `BIGINT` | Key comparison COUNT ager. |
| `KEY_VALIDATION_COUNT_BY_AGER` | `BIGINT` | Key validation COUNT ager. |
| `NODE_SPLIT_COUNT_BY_AGER` | `BIGINT` | Node split COUNT ager. |
| `NODE_DELETE_COUNT_BY_AGER` | `BIGINT` | Node delete COUNT ager. |
| `NUMDIST` | `BIGINT` | Distribution count. |
| `MIN_VALUE` | `CHAR(40)` | Minimum value. |
| `MAX_VALUE` | `CHAR(40)` | Maximum value. |

#### 8.1.145. X$TEMP_CATALOG

Internal fixed table cataloging temporary tables: OID, column and index counts, slot sizes.

| Column | Type | Description |
|---|---|---|
| `TABLE_OID` | `BIGINT` | Table OID. |
| `COLUMN_CNT` | `INTEGER` | Number of columns. |
| `COLUMN_VAR_SLOT_CNT` | `INTEGER` | Number of column variable slots. |
| `INDEX_CNT` | `INTEGER` | Number of indexes. |
| `INDEX_VAR_SLOT_CNT` | `INTEGER` | Number of index variable slots. |

#### 8.1.146. X$TEMP_TABLE_INFO

Internal fixed table describing temporary tables: type, OID, pages and slots, segment settings and conflict counters.

| Column | Type | Description |
|---|---|---|
| `TABLESPACE_ID` | `SMALLINT` | Tablespace identifier. |
| `TABLE_TYPE` | `INTEGER` | Table type. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `MEM_PAGE_CNT` | `BIGINT` | Number of memory pages. |
| `MEM_VAR_PAGE_CNT` | `BIGINT` | Number of memory variable pages. |
| `MEM_SLOT_CNT` | `INTEGER` | Number of memory slots. |
| `MEM_SLOT_SIZE` | `BIGINT` | Memory slot size. |
| `FIXED_USED_MEM` | `BIGINT` | Fixed used memory. |
| `VAR_USED_MEM` | `BIGINT` | Variable used memory. |
| `MEM_FIRST_PAGEID` | `BIGINT` | Memory first page identifier. |
| `DISK_TOTAL_PAGE_CNT` | `BIGINT` | Number of disk total pages. |
| `DISK_PAGE_CNT` | `BIGINT` | Number of disk pages. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `META_PAGE` | `INTEGER` | Metadata page. |
| `FST_EXTRID` | `BIGINT` | FST extent RID. |
| `LST_EXTRID` | `BIGINT` | List extent RID. |
| `PCTFREE` | `SMALLINT` | Free space percentage. |
| `PCTUSED` | `SMALLINT` | Used space threshold. |
| `INIT_TRANS` | `SMALLINT` | Initial transaction count. |
| `MAX_TRANS` | `SMALLINT` | Maximum number of transactions. |
| `INITEXTENTS` | `INTEGER` | Initial extent count. |
| `NEXTEXTENTS` | `INTEGER` | Next extent count. |
| `MINEXTENTS` | `INTEGER` | Minimum extent count. |
| `MAXEXTENTS` | `INTEGER` | Maximum extent count. |
| `OLD_VERSION_COUNT` | `BIGINT` | Number of old versions. |
| `STATEMENT_REBUILD_COUNT` | `BIGINT` | Number of statement rebuilds. |
| `UNIQUE_VIOLATION_COUNT` | `BIGINT` | Number of unique violations. |
| `UPDATE_RETRY_COUNT` | `BIGINT` | Number of update retries. |
| `DELETE_RETRY_COUNT` | `BIGINT` | Number of delete retries. |
| `COMPRESSED_LOGGING` | `INTEGER` | Compressed logging. |
| `IS_CONSISTENT` | `INTEGER` | Consistency flag. |

#### 8.1.147. X$THREADS

Internal fixed table describing service threads: numbers and identifiers, parent thread, object, state and CPU affinity.

| Column | Type | Description |
|---|---|---|
| `THREAD_NO` | `INTEGER` | Thread number. |
| `PARENT_NO` | `INTEGER` | Parent number. |
| `THREAD_ID` | `CHAR(16)` | Thread identifier. |
| `PARENT_ID` | `CHAR(16)` | Parent identifier. |
| `THREAD_OBJECT` | `CHAR(16)` | Thread object. |
| `STATUS` | `CHAR(16)` | Thread state. |
| `AFFINITY` | `CHAR(128)` | Affinity. |

#### 8.1.148. X$TIME_SCN

Internal fixed table mapping time to system SCN: timestamp, SCN and base; source of S$TIME_SCN.

| Column | Type | Description |
|---|---|---|
| `TIME` | `VARCHAR(32)` | Time. |
| `SYSTEM_SCN` | `VARCHAR(29)` | System SCN. |
| `BASE` | `CHAR(1)` | Base. |

#### 8.1.149. X$TIME_ZONE_NAMES

Internal fixed table describing time zones: name, UTC offset and additional offset in seconds; source of V$TIME_ZONE_NAMES.

| Column | Type | Description |
|---|---|---|
| `NAME` | `VARCHAR(40)` | Time zone name. |
| `UTC_OFFSET` | `VARCHAR(6)` | UTC offset. |
| `SECOND_OFFSET` | `BIGINT` | Additional offset in seconds. |

#### 8.1.150. X$TMS_TABLE_CACHE

Internal fixed table with cached table TMS segments: locations of the VT, RT, IT and LF bitmaps for slots and pages.

| Column | Type | Description |
|---|---|---|
| `TBS_ID` | `SMALLINT` | Tablespace identifier. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `SLOT_POSVT_PAGEID` | `INTEGER` | Slot POSVT page identifier. |
| `SLOT_RTBMP_IDX` | `SMALLINT` | Slot RTREE bitmap IDX. |
| `SLOT_POSRT_PAGEID` | `INTEGER` | Slot POSRT page identifier. |
| `SLOT_ITBMP_IDX` | `SMALLINT` | Slot ITREE bitmap IDX. |
| `SLOT_POSIT_PAGEID` | `INTEGER` | Slot position page identifier. |
| `SLOT_LFBMP_IDX` | `SMALLINT` | Slot LFBMP IDX. |
| `SLOT_ITHINT_RSFLAG` | `INTEGER` | Slot ITHINT RS flag. |
| `SLOT_ITHINT_STFLAG` | `INTEGER` | Slot ITHINT ST flag. |
| `PAGE_POSVT_PAGEID` | `INTEGER` | Page POSVT page identifier. |
| `PAGE_RTBMP_IDX` | `SMALLINT` | Page RTREE bitmap IDX. |
| `PAGE_POSRT_PAGEID` | `INTEGER` | Page POSRT page identifier. |
| `PAGE_ITBMP_IDX` | `SMALLINT` | Page ITREE bitmap IDX. |
| `PAGE_POSIT_PAGEID` | `INTEGER` | Page position page identifier. |
| `PAGE_LFBMP_IDX` | `SMALLINT` | Page LFBMP IDX. |
| `PAGE_ITHINT_RSFLAG` | `INTEGER` | Page ITHINT RS flag. |
| `PAGE_ITHINT_STFLAG` | `INTEGER` | Page ITHINT ST flag. |

#### 8.1.151. X$TRACELOG

Internal fixed table with trace settings: module, level, flags, threshold and description; source of V$TRACELOG.

| Column | Type | Description |
|---|---|---|
| `MODULE_NAME` | `VARCHAR(16)` | Module name. |
| `TRCLEVEL` | `INTEGER` | Trace level. |
| `FLAG` | `VARCHAR(8)` | Flag. |
| `POWLEVEL` | `BIGINT` | Power level. |
| `DESCRIPTION` | `VARCHAR(64)` | Description. |

#### 8.1.152. X$TRANSACTIONS

Internal fixed table describing transaction objects: SCN, status, undo, log counters, isolation level and distributed transaction settings; source of V$TRANSACTION.

| Column | Type | Description |
|---|---|---|
| `ID` | `BIGINT` | Transaction identifier. |
| `SESSION_ID` | `INTEGER` | Session identifier. |
| `MIN_MEM_VIEW_SCN` | `VARCHAR(29)` | Minimum memory view SCN. |
| `MIN_MEM_VIEW_SCN_FOR_LOB` | `VARCHAR(29)` | Minimum memory view SCN LOB. |
| `MIN_DISK_VIEW_SCN` | `VARCHAR(29)` | Minimum disk view SCN. |
| `MIN_DISK_VIEW_SCN_FOR_LOB` | `VARCHAR(29)` | Minimum disk view SCN LOB. |
| `FIRST_MIN_DISK_VIEW_SCN` | `VARCHAR(29)` | First minimum disk view SCN. |
| `LAST_REQUEST_VIEW_SCN` | `VARCHAR(29)` | Last request view SCN. |
| `PREPARE_SCN` | `VARCHAR(29)` | Prepare SCN. |
| `COMMIT_SCN` | `VARCHAR(29)` | Commit SCN. |
| `STATUS` | `BIGINT` | Transaction state. |
| `UPDATE_STATUS` | `BIGINT` | Update state. |
| `LOG_TYPE` | `INTEGER` | Log type. |
| `XA_COMMIT_STATUS` | `BIGINT` | XA commit state. |
| `XA_PREPARED_TIME` | `VARCHAR(64)` | XA prepare time. |
| `FIRST_UNDO_NEXT_LSN_FILENO` | `INTEGER` | First rollback next LSN file number. |
| `FIRST_UNDO_NEXT_LSN_OFFSET` | `INTEGER` | First rollback next LSN offset. |
| `CURRENT_UNDO_NEXT_SN` | `BIGINT` | Next current-undo sequence number. |
| `CURRENT_UNDO_NEXT_LSN_FILENO` | `INTEGER` | Current rollback next LSN file number. |
| `CURRENT_UNDO_NEXT_LSN_OFFSET` | `INTEGER` | Current rollback next LSN offset. |
| `LAST_UNDO_NEXT_LSN_FILENO` | `INTEGER` | Last rollback next LSN file number. |
| `LAST_UNDO_NEXT_LSN_OFFSET` | `INTEGER` | Last rollback next LSN offset. |
| `LAST_UNDO_NEXT_SN` | `BIGINT` | Next last-undo sequence number. |
| `SLOT_NO` | `INTEGER` | Slot number. |
| `UPDATE_SIZE` | `BIGINT` | Update size. |
| `ENABLE_ROLLBACK` | `BIGINT` | Rollback enablement. |
| `FIRST_UPDATE_TIME` | `INTEGER` | First update time. |
| `PROCESSED_UNDO_TIME` | `INTEGER` | Undo processing time. |
| `ESTIMATED_TOTAL_UNDO_TIME` | `INTEGER` | Estimated total rollback time. |
| `TOTAL_LOG_COUNT` | `BIGINT` | Number of total logs. |
| `PROCESSED_UNDO_LOG_COUNT` | `BIGINT` | Processed undo log count. |
| `LOG_BUF_SIZE` | `INTEGER` | Log buffer size. |
| `LOG_OFFSET` | `INTEGER` | Log offset. |
| `SKIP_CHECK_FLAG` | `BIGINT` | Check-skip flag. |
| `SKIP_CHECK_SCN_FLAG` | `BIGINT` | SCN check-skip flag. |
| `DDL_FLAG` | `BIGINT` | DDL flag. |
| `TSS_RID` | `BIGINT` | TSS segment RID. |
| `RESOURCE_GROUP_ID` | `INTEGER` | Resource group identifier. |
| `MEM_LOB_CURSOR_COUNT` | `INTEGER` | Number of memory LOB cursors. |
| `DISK_LOB_CURSOR_COUNT` | `INTEGER` | Number of disk LOB cursors. |
| `LEGACY_TRANS_COUNT` | `INTEGER` | Number of legacy transactions. |
| `ISOLATION_LEVEL` | `INTEGER` | Isolation level. |
| `GLOBAL_CONSISTENCY` | `INTEGER` | Global consistency. |
| `SHARD_PIN` | `VARCHAR(20)` | Shard PIN. |
| `DISTRIBUTION_FIRST_STMT_TIME` | `VARCHAR(64)` | Distribution first statement time. |
| `DISTRIBUTION_FIRST_STMT_VIEW_SCN` | `VARCHAR(29)` | Distribution first statement view SCN. |
| `DISTRIBUTION_LEVEL` | `INTEGER` | Distribution level. |
| `DISTRIBUTION_DEADLOCK_DETECTION` | `VARCHAR(64)` | Distribution deadlock detection. |
| `DISTRIBUTION_DEADLOCK_WAIT_TIME` | `BIGINT` | Distribution deadlock wait time. |
| `DISTRIBUTION_DEADLOCK_ELAPSED_TIME` | `BIGINT` | Distribution deadlock elapsed time. |

#### 8.1.153. X$TRANSACTION_MANAGER

Internal fixed table about the transaction manager: total and free slot counts, active transactions, minimum SCN and reuse counters; source of V$TRANSACTION_MGR.

| Column | Type | Description |
|---|---|---|
| `TOTAL_COUNT` | `INTEGER` | Number of totals. |
| `FREE_LIST_COUNT` | `INTEGER` | Number of free lists. |
| `BEGIN_ENABLE` | `BIGINT` | Begin enable. |
| `ACTIVE_COUNT` | `INTEGER` | Number of actives. |
| `SYS_MIN_DISK_VIEWSCN` | `VARCHAR(29)` | SYS minimum disk view SCN. |
| `ALLOC_TRANSACTION_RETRY_COUNT` | `BIGINT` | Number of allocated transaction retries. |
| `ALLOC_RETRY_TRANSACTION_COUNT` | `BIGINT` | Number of allocated retry transactions. |

#### 8.1.154. X$TSSEGS

Internal fixed table describing TSS segments in the rollback tablespace: space, PID, type, state, TXSEG link and extents; source of V$TSSEGS and V$SEGMENT.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `TYPE` | `INTEGER` | Object type. |
| `STATE` | `INTEGER` | Tablespace segment state. |
| `TXSEG_ENTRY_ID` | `INTEGER` | Transaction segment entry identifier. |
| `CUR_ALLOC_EXTENT_RID` | `BIGINT` | CUR allocated extent RID. |
| `CUR_ALLOC_PAGE_ID` | `INTEGER` | CUR allocated page identifier. |
| `TOTAL_EXTENT_COUNT` | `BIGINT` | Number of total extents. |
| `TOTAL_EXTDIR_COUNT` | `BIGINT` | Number of total extent directories. |
| `PAGE_COUNT_IN_EXTENT` | `INTEGER` | Page COUNT extent. |

#### 8.1.155. X$TXPENDING

Internal fixed table about distributed transaction branches in an in-doubt state: local identifier and global XID; source of V$DBA_2PC_PENDING.

| Column | Type | Description |
|---|---|---|
| `LOCAL_TRAN_ID` | `BIGINT` | Local transaction identifier. |
| `GLOBAL_TX_ID` | `VARCHAR(256)` | Global transaction identifier. |

#### 8.1.156. X$UDSEGS

Internal fixed table describing UNDO segments in the rollback tablespace: space, PID, type, state, TXSEG link and extents; source of V$UDSEGS and V$SEGMENT.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `TYPE` | `SMALLINT` | Object type. |
| `STATE` | `SMALLINT` | Undo segment state. |
| `TXSEG_ENTRY_ID` | `INTEGER` | Transaction segment entry identifier. |
| `CUR_ALLOC_EXTENT_RID` | `BIGINT` | CUR allocated extent RID. |
| `CUR_ALLOC_PAGE_ID` | `INTEGER` | CUR allocated page identifier. |
| `TOTAL_EXTENT_COUNT` | `BIGINT` | Number of total extents. |
| `TOTAL_EXTDIR_COUNT` | `BIGINT` | Number of total extent directories. |
| `PAGE_COUNT_IN_EXTENT` | `INTEGER` | Page COUNT extent. |

#### 8.1.157. X$VERSION

Internal fixed table with product, metadata, protocol and replication versions; source of V$VERSION.

| Column | Type | Description |
|---|---|---|
| `PRODUCT_VERSION` | `VARCHAR(128)` | Product version. |
| `PKG_BUILD_PLATFORM_INFO` | `VARCHAR(128)` | Package build platform information. |
| `PRODUCT_TIME` | `VARCHAR(128)` | Product time. |
| `SM_VERSION` | `VARCHAR(128)` | SM version. |
| `META_VERSION` | `VARCHAR(128)` | Metadata version. |
| `PROTOCOL_VERSION` | `VARCHAR(128)` | Protocol version. |
| `REPL_PROTOCOL_VERSION` | `VARCHAR(128)` | Replication protocol version. |

#### 8.1.158. X$VOL_BTREE_HEADER

Internal fixed table with volatile index B-tree headers: used and prepared node counts, uniqueness, build type and consistency.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `INDEX_TBS_ID` | `INTEGER` | Index tablespace identifier. |
| `TABLE_TBS_ID` | `INTEGER` | Table tablespace identifier. |
| `IS_UNIQUE` | `CHAR(1)` | Uniqueness flag. |
| `IS_NOT_NULL` | `CHAR(1)` | NOT NULL flag. |
| `USED_NODE_COUNT` | `INTEGER` | Number of used nodes. |
| `PREPARE_NODE_COUNT` | `INTEGER` | Number of prepare nodes. |
| `BUILT_TYPE` | `CHAR(1)` | Build type. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |

#### 8.1.159. X$VOL_BTREE_STAT

Internal fixed table with volatile index B-tree counters: latches, key comparisons and checks, node splits and deletions, key distribution.

| Column | Type | Description |
|---|---|---|
| `INDEX_NAME` | `VARCHAR(128)` | Index name. |
| `INDEX_ID` | `INTEGER` | Index identifier. |
| `TREE_LATCH_TRY_COUNT` | `BIGINT` | Number of tree latch tries. |
| `TREE_LATCH_LOCK_COUNT` | `BIGINT` | Number of tree latch locks. |
| `TREE_LATCH_MISS_COUNT` | `BIGINT` | Number of tree latch miss. |
| `KEY_COUNT` | `BIGINT` | Number of keys. |
| `KEY_COMPARE_COUNT_BY_STMT` | `BIGINT` | Key comparison COUNT statement. |
| `KEY_VALIDATION_COUNT_BY_STMT` | `BIGINT` | Key validation COUNT statement. |
| `NODE_SPLIT_COUNT_BY_STMT` | `BIGINT` | Node split COUNT statement. |
| `NODE_DELETE_COUNT_BY_STMT` | `BIGINT` | Node delete COUNT statement. |
| `KEY_COMPARE_COUNT_BY_AGER` | `BIGINT` | Key comparison COUNT ager. |
| `KEY_VALIDATION_COUNT_BY_AGER` | `BIGINT` | Key validation COUNT ager. |
| `NODE_SPLIT_COUNT_BY_AGER` | `BIGINT` | Node split COUNT ager. |
| `NODE_DELETE_COUNT_BY_AGER` | `BIGINT` | Node delete COUNT ager. |
| `NUMDIST` | `BIGINT` | Distribution count. |
| `MIN_VALUE` | `CHAR(40)` | Minimum value. |
| `MAX_VALUE` | `CHAR(40)` | Maximum value. |

#### 8.1.160. X$VOL_TABLESPACE_DESC

Internal fixed table describing volatile tablespaces: name, state, initial size, autoextend and current size; used by V$VOL_TABLESPACES.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `SPACE_NAME` | `VARCHAR(512)` | Space name. |
| `SPACE_STATUS` | `INTEGER` | Space state. |
| `INIT_SIZE` | `BIGINT` | Initial size. |
| `AUTOEXTEND_MODE` | `INTEGER` | Autoextend mode. |
| `NEXT_SIZE` | `BIGINT` | Next size. |
| `MAX_SIZE` | `BIGINT` | Maximum size. |
| `CURRENT_SIZE` | `BIGINT` | Current size. |

#### 8.1.161. X$VOL_TABLESPACE_FREE_PAGE_LIST

Internal fixed table with volatile tablespace free page lists: space, resource group, first page, free and reserved page counts; used by V$VOL_TABLESPACES.

| Column | Type | Description |
|---|---|---|
| `SPACE_ID` | `INTEGER` | Space identifier. |
| `RESOURCE_GROUP_ID` | `INTEGER` | Resource group identifier. |
| `FIRST_FREE_PAGE_ID` | `INTEGER` | First free page identifier. |
| `FREE_PAGE_COUNT` | `BIGINT` | Number of free pages. |
| `RESERVED_PAGE_COUNT` | `INTEGER` | Number of reserved pages. |

#### 8.1.162. X$WAIT_CLASS_NAME

Internal fixed table describing wait classes: identifier and name; used to group events in V$WAIT_CLASS_NAME, V$SYSTEM_WAIT_CLASS and V$SESSION_WAIT_CLASS.

| Column | Type | Description |
|---|---|---|
| `WAIT_CLASS_ID` | `INTEGER` | Wait class identifier. |
| `WAIT_CLASS` | `VARCHAR(128)` | Wait class. |

#### 8.1.163. X$WAIT_EVENT_NAME

Internal fixed table describing wait events: identifier, name and class; used by V$EVENT_NAME, V$SYSTEM_EVENT and V$SESSION_EVENT.

| Column | Type | Description |
|---|---|---|
| `EVENT_ID` | `INTEGER` | Event identifier. |
| `EVENT` | `VARCHAR(128)` | Event. |
| `WAIT_CLASS_ID` | `INTEGER` | Wait class identifier. |

#### 8.1.164. X$XID

Internal fixed table describing distributed transaction identifiers: XID value, related session and transaction, state, duration and reference count; source of V$XID.

| Column | Type | Description |
|---|---|---|
| `XID_VALUE` | `VARCHAR(256)` | XID value. |
| `ASSOC_SESSION_ID` | `INTEGER` | Association session identifier. |
| `TRANS_ID` | `BIGINT` | Transaction identifier. |
| `STATE` | `INTEGER` | XID state. |
| `STATE_START_TIME` | `INTEGER` | STATE start time. |
| `STATE_DURATION` | `BIGINT` | STATE duration. |
| `TX_BEGIN_FLAG` | `INTEGER` | Transaction begin flag. |
| `REF_COUNT` | `INTEGER` | Number of REFs. |

#### 8.1.165. X$XLOGFILE_MANAGER

Internal fixed table about the replication XLOG file manager: read and write positions, prepared file count and last created file number.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `READ_XLOGFILE_NUMBER` | `INTEGER` | Read transaction log file number. |
| `READ_XLOGFILE_OFFSET` | `INTEGER` | Read transaction log file offset. |
| `WRITE_XLOGFILE_NUMBER` | `INTEGER` | Write transaction log file number. |
| `WRITE_XLOGFILE_OFFSET` | `INTEGER` | Write transaction log file offset. |
| `PREPARE_XLOGFILE_COUNT` | `INTEGER` | Number of prepare transaction log files. |
| `LAST_CREATED_FILE_NUMBER` | `INTEGER` | Last creation file number. |

#### 8.1.166. X$XLOG_TRANSFER

Internal fixed table about XLOG transfer between replication nodes: status, last TID and XSN, write position and network resource state.

| Column | Type | Description |
|---|---|---|
| `REP_NAME` | `VARCHAR(40)` | Replication name. |
| `STATUS` | `BIGINT` | Transaction log transfer state. |
| `LAST_COMMIT_TID` | `BIGINT` | Last commit transaction identifier. |
| `LAST_COMMIT_XSN` | `BIGINT` | Last commit XSN. |
| `RESTART_SN` | `BIGINT` | Restart sequence number. |
| `LAST_WRITTEN_XSN` | `BIGINT` | Last written XSN. |
| `LAST_WRITTEN_FILE_NO` | `INTEGER` | Last written file number. |
| `LAST_WRITTEN_FILE_OFFSET` | `INTEGER` | Last written file offset. |
| `NETWORK_RESOURCE_STATUS` | `INTEGER` | Network resource state. |

#### 8.1.167. X$ZOOKEEPER_DATA_INFO

Internal fixed table with data read from ZooKeeper for sharding: path and value.

| Column | Type | Description |
|---|---|---|
| `ZOOKEEPER_PATH` | `VARCHAR(128)` | ZooKeeper path. |
| `ZOOKEEPER_DATA` | `VARCHAR(40)` | ZooKeeper data. |

## 9. Dump tables (D$)

### 9.1. D$ catalog

`D$` are internal dump tables that expose physical storage structures: pages, records, index nodes and tablespace headers. They are read-only, and their composition and columns depend on the version. The current build has 47 tables. Use them for diagnostics. Pass the dump object in parentheses after the table name, for example `SELECT * FROM D$DISK_TABLE_RECORD (t1);`; page dumps take a tablespace and a PID. A query without a dump object fails with `ERR-3124D`.

#### 9.1.1. D$DISK_DB_PAGE

Internal dump table with a hexadecimal dump of one on-disk tablespace page; set the dump object to the space name and PID.

| Column | Type | Description |
|---|---|---|
| `TBSID` | `SMALLINT` | Tablespace identifier. |
| `PID` | `INTEGER` | PID. |
| `PAGE_DUMP` | `VARCHAR(16392)` | Page dump. |

#### 9.1.2. D$DISK_DB_PHYPAGEHDR

Internal dump table with the parsed physical header of an on-disk page: LSN, SMO, free space, type and state, links and table OID.

| Column | Type | Description |
|---|---|---|
| `CHECK_SUM` | `INTEGER` | Check sum. |
| `PAGE_LSN_FILE_NO` | `INTEGER` | Page LSN file number. |
| `PAGE_LSN_OFFSET` | `INTEGER` | Page LSN offset. |
| `INDEX_SMO_NO` | `BIGINT` | Index SMO number. |
| `SPACE_ID` | `SMALLINT` | Space identifier. |
| `TOTAL_FREE_SIZE` | `SMALLINT` | Total free size. |
| `AVAILABLE_FREE_SIZE` | `SMALLINT` | Available free size. |
| `LOGICAL_HEADER_SIZE` | `SMALLINT` | Logical header size. |
| `SIZE_OF_CTL` | `SMALLINT` | Size of control structures. |
| `FREE_SPACE_BEGIN_OFFSET` | `SMALLINT` | Free space begin offset. |
| `FREE_SPACE_END_OFFSET` | `SMALLINT` | Free space end offset. |
| `PAGE_TYPE` | `SMALLINT` | Page type. |
| `PAGE_STATE` | `SMALLINT` | Page state. |
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |
| `LINK_STATE` | `SMALLINT` | Link state. |
| `PARENT_PID` | `INTEGER` | Parent PID. |
| `IDX_IN_PARENT` | `SMALLINT` | IDX parent. |
| `PREV_PID` | `INTEGER` | Previous PID. |
| `NEXT_PID` | `INTEGER` | Next PID. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `INDEX_ID` | `INTEGER` | Index identifier. |

#### 9.1.3. D$DISK_INDEX_BTREE_CTS

Internal dump table with CTS entries of on-disk index B-tree pages: commit SCN, state, TSS and undo links, reference counts.

| Column | Type | Description |
|---|---|---|
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `PAGE_SEQ` | `BIGINT` | Page sequence. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `COMMIT_SCN` | `CHAR(16)` | Commit SCN. |
| `NEXT_COMMIT_SCN` | `CHAR(16)` | Next commit SCN. |
| `STATE` | `CHAR(1)` | Object state. |
| `CHAINED` | `CHAR(1)` | Chained. |
| `TSS_PAGEID` | `INTEGER` | TSS page identifier. |
| `TSS_SLOTNUM` | `SMALLINT` | TSS slot number. |
| `UNDO_PAGEID` | `INTEGER` | Rollback page identifier. |
| `UNDO_SLOTNUM` | `SMALLINT` | Rollback slot number. |
| `REF_CNT` | `SMALLINT` | Number of REFs. |
| `REF_KEY1` | `SMALLINT` | Key 1. |
| `REF_KEY2` | `SMALLINT` | Key 2. |
| `REF_KEY3` | `SMALLINT` | Key 3. |

#### 9.1.4. D$DISK_INDEX_BTREE_KEY

Internal dump table with on-disk index B-tree keys and pointers: level, slot, key value or child page, row reference, state and SCN bounds.

| Column | Type | Description |
|---|---|---|
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `PAGE_SEQ` | `BIGINT` | Page sequence. |
| `DEPTH` | `SMALLINT` | Depth. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `PARENT_PAGEID` | `INTEGER` | Parent page identifier. |
| `NTH_SIBLING` | `SMALLINT` | N-th sibling. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `NTH_COLUMN` | `SMALLINT` | N-th column number. |
| `COLUMN_LENGTH` | `SMALLINT` | Column length. |
| `VALUE24B` | `CHAR(24)` | 24-byte value. |
| `CHILD_PAGEID` | `INTEGER` | Child page identifier. |
| `ROW_PAGEID` | `INTEGER` | Row page identifier. |
| `ROW_SLOTNUM` | `INTEGER` | Row slot number. |
| `STATE` | `CHAR(1)` | Object state. |
| `DUPLICATED` | `CHAR(1)` | Duplicated. |
| `CREATE_CTS_NO` | `SMALLINT` | Create CTS number. |
| `CREATE_CHAINED` | `CHAR(1)` | Create chained. |
| `LIMIT_CTS_NO` | `SMALLINT` | Limit CTS number. |
| `LIMIT_CHAINED` | `CHAR(1)` | Limit chained. |
| `TB_TYPE` | `CHAR(1)` | TB type. |
| `CREATE_TSS_SID` | `BIGINT` | Create TSS SID. |
| `LIMIT_TSS_SID` | `BIGINT` | Limit TSS SID. |
| `CREATE_COMMIT_SCN` | `CHAR(16)` | Create commit SCN. |
| `LIMIT_COMMIT_SCN` | `CHAR(16)` | Limit commit SCN. |

#### 9.1.5. D$DISK_INDEX_BTREE_STRUCTURE

Internal dump table with on-disk index B-tree page structure: level, slots, free space, sibling and child pages, SMO and state.

| Column | Type | Description |
|---|---|---|
| `DEPTH` | `SMALLINT` | Depth. |
| `HEIGHT` | `SMALLINT` | Height. |
| `NTH_SIBLING` | `SMALLINT` | N-th sibling. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `NEXT_PAGEID` | `INTEGER` | Next page identifier. |
| `PREV_PAGEID` | `INTEGER` | Previous page identifier. |
| `PAGE_SEQ` | `BIGINT` | Page sequence. |
| `SLOT_CNT` | `SMALLINT` | Number of slots. |
| `SMO_NO` | `BIGINT` | SMO number. |
| `TOTAL_FREE_SIZE` | `SMALLINT` | Total free size. |
| `PARENT_PAGEID` | `INTEGER` | Parent page identifier. |
| `LMOST_CHILD_PAGEID` | `INTEGER` | LMOST child page identifier. |
| `UNLIMITED_KEY_COUNT` | `SMALLINT` | Number of unlimited keys. |
| `TOTAL_DEAD_KEY_SIZE` | `SMALLINT` | Total dead key size. |
| `TBK_COUNT` | `SMALLINT` | Number of TBKs. |
| `PAGE_STATE` | `CHAR(1)` | Page state. |
| `CTL_SIZE` | `SMALLINT` | Control structure size. |
| `CTS_USED_COUNT` | `SMALLINT` | Number of CTS useds. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |

#### 9.1.6. D$DISK_INDEX_RTREE_CTS

Internal dump table with CTS entries of on-disk index R-tree pages: commit SCN, state, TSS and undo links, reference counts.

| Column | Type | Description |
|---|---|---|
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `PAGE_SEQ` | `BIGINT` | Page sequence. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `COMMIT_SCN` | `CHAR(16)` | Commit SCN. |
| `NEXT_COMMIT_SCN` | `CHAR(16)` | Next commit SCN. |
| `STATE` | `CHAR(1)` | Object state. |
| `CHAINED` | `CHAR(1)` | Chained. |
| `TSS_PAGEID` | `INTEGER` | TSS page identifier. |
| `TSS_SLOTNUM` | `SMALLINT` | TSS slot number. |
| `UNDO_PAGEID` | `INTEGER` | Rollback page identifier. |
| `UNDO_SLOTNUM` | `SMALLINT` | Rollback slot number. |
| `REF_CNT` | `SMALLINT` | Number of REFs. |
| `REF_KEY1` | `SMALLINT` | Key 1. |
| `REF_KEY2` | `SMALLINT` | Key 2. |
| `REF_KEY3` | `SMALLINT` | Key 3. |

#### 9.1.7. D$DISK_INDEX_RTREE_KEY

Internal dump table with on-disk index R-tree keys: MBR, level, slot, child page and row references, state and SCN bounds.

| Column | Type | Description |
|---|---|---|
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `PAGE_SEQ` | `BIGINT` | Page sequence. |
| `HEIGHT` | `SMALLINT` | Height. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `COLUMN_LENGTH` | `SMALLINT` | Column length. |
| `VALUE24B` | `CHAR(24)` | 24-byte value. |
| `MIN_X` | `DOUBLE` | Minimum X coordinate. |
| `MIN_Y` | `DOUBLE` | Minimum Y coordinate. |
| `MAX_X` | `DOUBLE` | Maximum X coordinate. |
| `MAX_Y` | `DOUBLE` | Maximum Y coordinate. |
| `CHILD_PAGEID` | `INTEGER` | Child page identifier. |
| `ROW_PAGEID` | `INTEGER` | Row page identifier. |
| `ROW_SLOTNUM` | `INTEGER` | Row slot number. |
| `STATE` | `CHAR(1)` | Object state. |
| `CREATE_CTS_NO` | `SMALLINT` | Create CTS number. |
| `CREATE_CHAINED` | `CHAR(1)` | Create chained. |
| `LIMIT_CTS_NO` | `SMALLINT` | Limit CTS number. |
| `LIMIT_CHAINED` | `CHAR(1)` | Limit chained. |
| `TB_TYPE` | `CHAR(1)` | TB type. |
| `CREATE_TSS_SID` | `BIGINT` | Create TSS SID. |
| `LIMIT_TSS_SID` | `BIGINT` | Limit TSS SID. |
| `CREATE_COMMIT_SCN` | `CHAR(16)` | Create commit SCN. |
| `LIMIT_COMMIT_SCN` | `CHAR(16)` | Limit commit SCN. |
| `CREATE_SCN` | `CHAR(16)` | Create SCN. |
| `LIMIT_SCN` | `CHAR(16)` | Limit SCN. |

#### 9.1.8. D$DISK_INDEX_RTREE_STRUCTURE

Internal dump table with on-disk index R-tree page structure: height, MBR, slots, free space, sibling pages, SMO and state.

| Column | Type | Description |
|---|---|---|
| `HEIGHT` | `SMALLINT` | Height. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `NEXT_PAGEID` | `INTEGER` | Next page identifier. |
| `PAGE_SEQ` | `BIGINT` | Page sequence. |
| `SLOT_CNT` | `SMALLINT` | Number of slots. |
| `SMO_NO` | `BIGINT` | SMO number. |
| `NODE_MBR` | `CHAR(24)` | Node MBR. |
| `MIN_X` | `DOUBLE` | Minimum X coordinate. |
| `MIN_Y` | `DOUBLE` | Minimum Y coordinate. |
| `MAX_X` | `DOUBLE` | Maximum X coordinate. |
| `MAX_Y` | `DOUBLE` | Maximum Y coordinate. |
| `TOTAL_FREE_SIZE` | `SMALLINT` | Total free size. |
| `UNLIMITED_KEY_COUNT` | `SMALLINT` | Number of unlimited keys. |
| `TOTAL_DEAD_KEY_SIZE` | `SMALLINT` | Total dead key size. |
| `TBK_COUNT` | `SMALLINT` | Number of TBKs. |
| `PAGE_STATE` | `CHAR(1)` | Page state. |
| `CTL_SIZE` | `SMALLINT` | Control structure size. |
| `CTS_USED_COUNT` | `SMALLINT` | Number of CTS useds. |
| `IS_CONSISTENT` | `CHAR(1)` | Consistency flag. |

#### 9.1.9. D$DISK_TABLE_CTL

Internal dump table with the on-disk table segment control block: CTS count, linked and deleted rows, SCN and aging candidates.

| Column | Type | Description |
|---|---|---|
| `PID` | `INTEGER` | PID. |
| `TOTAL_CTS_COUNT` | `INTEGER` | Number of total CTSs. |
| `BIND_CTS_COUNT` | `INTEGER` | Number of bind CTSs. |
| `DELETE_ROW_COUNT` | `INTEGER` | Number of delete rows. |
| `SCN_FOR_AGING` | `VARCHAR(29)` | SCN aging. |
| `CANDIDATE_AGING_COUNT` | `INTEGER` | Number of candidate agings. |

#### 9.1.10. D$DISK_TABLE_CTS

Internal dump table with table segment CTS entries: TSS, SCN, state, credit and slot references.

| Column | Type | Description |
|---|---|---|
| `PID` | `INTEGER` | PID. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `TSS_PAGEID` | `INTEGER` | TSS page identifier. |
| `TSS_SLOTNUM` | `SMALLINT` | TSS slot number. |
| `FSCN_OR_CSCN` | `VARCHAR(29)` | FSCN or CSCN. |
| `STATE` | `CHAR(1)` | Object state. |
| `FSCREDIT` | `SMALLINT` | Fscredit. |
| `REF_CNT` | `SMALLINT` | Number of REFs. |
| `REF_SLOTNUM1` | `SMALLINT` | Slot number 1. |
| `REF_SLOTNUM2` | `SMALLINT` | Slot number 2. |

#### 9.1.11. D$DISK_TABLE_EXTLIST

Internal dump table with the on-disk segment extent list: identifier, position, first PID and size.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `EXTRID` | `BIGINT` | Extent RID. |
| `PID` | `INTEGER` | PID. |
| `Offset` | `SMALLINT` | Offset. |
| `FstPID` | `INTEGER` | FST PID. |
| `FstDataPID` | `INTEGER` | FST data PID. |
| `ExtSize` | `INTEGER` | EXT size. |

#### 9.1.12. D$DISK_TABLE_FMS_FREEPIDLIST

Internal dump table with the FMS free page list of an on-disk segment: PID, entry count, free size, type and state.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `PID` | `INTEGER` | PID. |
| `RECORD_COUNT` | `INTEGER` | Number of records. |
| `FREE_SIZE` | `INTEGER` | Free size. |
| `PAGE_TYPE` | `INTEGER` | Page type. |
| `STATE` | `INTEGER` | Object state. |

#### 9.1.13. D$DISK_TABLE_FMS_PVTPIDLIST

Internal dump table with the FMS private page list of an on-disk segment: segment type and PID.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `PID` | `INTEGER` | PID. |

#### 9.1.14. D$DISK_TABLE_FMS_SEGHDR

Internal dump table with the FMS segment header: state, extent size, heads and tails of free, private and unformatted page lists, HWM.

| Column | Type | Description |
|---|---|---|
| `SEGHDRPID` | `INTEGER` | Seghdrpid. |
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `STATE` | `SMALLINT` | Object state. |
| `EXTSIZE` | `INTEGER` | Extent size. |
| `PVTLIST_HEAD_PID` | `INTEGER` | PID of the PVTLIST head. |
| `PVTLIST_TAIL_PID` | `INTEGER` | PID of the PVTLIST tail. |
| `PVTLIST_PID_CNT` | `BIGINT` | Number of PIDs in PVTLIST. |
| `UFMTLIST_HEAD_PID` | `INTEGER` | PID of the UFMTLIST head. |
| `UFMTLIST_TAIL_PID` | `INTEGER` | PID of the UFMTLIST tail. |
| `UFMTLIST_PID_CNT` | `BIGINT` | Number of PIDs in UFMTLIST. |
| `FREELIST_HEAD_PID` | `INTEGER` | PID of the FREELIST head. |
| `FREELIST_TAIL_PID` | `INTEGER` | PID of the FREELIST tail. |
| `FREELIST_PID_CNT` | `BIGINT` | Number of PIDs in FREELIST. |
| `ALLOC_EXT_RID` | `BIGINT` | Allocated EXT RID. |
| `FMT_PAGE_CNT` | `BIGINT` | Number of format pages. |
| `HWM_PID` | `INTEGER` | HWM PID. |

#### 9.1.15. D$DISK_TABLE_FMS_UFMTPIDLIST

Internal dump table with the FMS unformatted page list of an on-disk segment: segment type and PID.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `PID` | `INTEGER` | PID. |

#### 9.1.16. D$DISK_TABLE_LOBINFO

Internal dump table with a row LOB column header: first part location, length, mode, LOB tree root and direct references.

| Column | Type | Description |
|---|---|---|
| `HEAD_ROW_PIECE_PAGE_ID` | `INTEGER` | Head row piece page identifier. |
| `HEAD_ROW_PIECE_SLOT_NUM` | `SMALLINT` | Head row piece slot number. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `COLUMN_PIECE_SIZE` | `INTEGER` | Column piece size. |
| `LENGTH` | `BIGINT` | Length. |
| `IS_NULL` | `CHAR(1)` | NULL flag. |
| `IN_OUT_MODE` | `VARCHAR(24)` | Output mode. |
| `LOB_DESC_FLAG` | `INTEGER` | LOB description flag. |
| `LAST_PAGE_SIZE` | `INTEGER` | Last page size. |
| `LAST_PAGE_SEQ` | `INTEGER` | Last page sequence. |
| `LOB_VERSION` | `BIGINT` | LOB version. |
| `ROOT_NODE_PID` | `INTEGER` | Root node PID. |
| `DIRECT_CNT` | `INTEGER` | Number of DIRECTs. |
| `DIRECT_00` | `INTEGER` | Direct 00. |
| `DIRECT_01` | `INTEGER` | Direct 01. |
| `DIRECT_02` | `INTEGER` | Direct 02. |
| `DIRECT_03` | `INTEGER` | Direct 03. |

#### 9.1.17. D$DISK_TABLE_LOB_AGINGLIST

Internal dump table with the aging list of on-disk LOB pages: column, page, type, height, key count, size, version, TSS and links.

| Column | Type | Description |
|---|---|---|
| `COLUMN_IDX` | `INTEGER` | Column IDX. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `PAGE_TYPE` | `INTEGER` | Page type. |
| `HEIGHT` | `INTEGER` | Height. |
| `KEY_CNT` | `INTEGER` | Number of keys. |
| `STORE_SIZE` | `INTEGER` | Store size. |
| `NODE_SEQ` | `INTEGER` | Node sequence. |
| `LOB_PAGE_STATE` | `INTEGER` | LOB page state. |
| `LOB_VERSION` | `BIGINT` | LOB version. |
| `TSS_SID` | `BIGINT` | TSS SID. |
| `FST_DSK_VIEWSCN` | `VARCHAR(29)` | FST disk view SCN. |
| `PREV_PID` | `INTEGER` | Previous PID. |
| `NEXT_PID` | `INTEGER` | Next PID. |

#### 9.1.18. D$DISK_TABLE_LOB_META

Internal dump table with LOB segment metadata: column, segment PID, logging and buffering flags, node count and links.

| Column | Type | Description |
|---|---|---|
| `COLUMN_IDX` | `INTEGER` | Column IDX. |
| `SEG_PID` | `INTEGER` | Segment PID. |
| `LOGGING` | `CHAR(1)` | Logging. |
| `BUFFER` | `CHAR(1)` | Buffer. |
| `COLUMN_ID` | `INTEGER` | Column identifier. |
| `NODE_CNT` | `BIGINT` | Number of nodes. |
| `PREV_PID` | `INTEGER` | Previous PID. |
| `NEXT_PID` | `INTEGER` | Next PID. |

#### 9.1.19. D$DISK_TABLE_PIDLIST

Internal dump table with the on-disk segment page list: page type and state, header and CTL sizes, free space offsets and sequence.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `PAGE_TYPE` | `SMALLINT` | Page type. |
| `PAGE_STATE` | `SMALLINT` | Page state. |
| `LOGICAL_HDR_SIZE` | `SMALLINT` | Logical header size. |
| `CTL_SIZE` | `SMALLINT` | Control structure size. |
| `TOFS` | `SMALLINT` | TOFS. |
| `AVSP` | `SMALLINT` | AVSP. |
| `FSBO` | `SMALLINT` | FSBO. |
| `FSEO` | `SMALLINT` | FSEO. |
| `SEQNO` | `BIGINT` | Sequence number. |

#### 9.1.20. D$DISK_TABLE_RECORD

Internal dump table with on-disk table rows: page and slot, CTS, SCN, undo, column count, flags and values or continuation references.

| Column | Type | Description |
|---|---|---|
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `SLOT_NUM` | `SMALLINT` | Slot number. |
| `SLOT_OFFSET` | `SMALLINT` | Slot offset. |
| `NTH_CTS` | `SMALLINT` | N-th CTS. |
| `INFINITE_SCN` | `VARCHAR(29)` | Infinite SCN. |
| `UNDO_PAGEID` | `INTEGER` | Rollback page identifier. |
| `UNDO_SLOTNUM` | `SMALLINT` | Rollback slot number. |
| `COLUMN_COUNT` | `SMALLINT` | Number of columns. |
| `ROW_FLAG` | `SMALLINT` | Row flag. |
| `NEXT_PIECE_PAGE_ID` | `INTEGER` | Next piece page identifier. |
| `NEXT_PIECE_SLOT_NUM` | `SMALLINT` | Next piece slot number. |
| `COLUMN_SEQ_IN_ROWPIECE` | `SMALLINT` | Column sequence row piece. |
| `COLUMN_LEN_IN_ROWPIECE` | `SMALLINT` | Column length row piece. |
| `COLUMN_VAL_IN_ROWPIECE` | `CHAR(24)` | Column VAL row piece. |
| `TSS_PAGEID` | `INTEGER` | TSS page identifier. |
| `TSS_SLOTNUM` | `SMALLINT` | TSS slot number. |
| `FSCREDIT` | `SMALLINT` | Fscredit. |
| `FSCN_OR_CSCN` | `VARCHAR(29)` | FSCN or CSCN. |

#### 9.1.21. D$DISK_TABLE_SLOT

Internal dump table with on-disk table page slots: slot count, free list head, number, free flag and offset.

| Column | Type | Description |
|---|---|---|
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `SLOT_ENTRY_CNT` | `SMALLINT` | Number of slot entries. |
| `UNUSED_LIST_HEAD` | `SMALLINT` | Unused list head. |
| `SLOT_NUM` | `SMALLINT` | Slot number. |
| `IS_UNUSED` | `VARCHAR(1)` | Unused flag. |
| `OFFSET` | `SMALLINT` | Offset. |

#### 9.1.22. D$DISK_TABLE_TMS_BMPSTRUCTURE

Internal dump table with TMS bitmap locations for a segment: root PID, internal and leaf bitmaps, free count.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `RTBMP_PID` | `INTEGER` | RTREE bitmap PID. |
| `ITBMP_PID` | `INTEGER` | ITREE bitmap PID. |
| `LFBMP_PID` | `INTEGER` | LFBMP PID. |
| `LFBMP_MFNL` | `VARCHAR(4)` | LFBMP MFNL. |

#### 9.1.23. D$DISK_TABLE_TMS_ITBMPBODY

Internal dump table with the TMS internal bitmap body: PID, leaf bitmap and free count.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `ITBMP_PID` | `INTEGER` | ITREE bitmap PID. |
| `LFBMP_PID` | `INTEGER` | LFBMP PID. |
| `MFNL` | `VARCHAR(4)` | MFNL. |

#### 9.1.24. D$DISK_TABLE_TMS_ITBMPHDR

Internal dump table with the TMS internal bitmap header: type, slots, free slots, first free, MFNL and counters.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `TYPE` | `VARCHAR(4)` | Object type. |
| `SLOT_CNT` | `SMALLINT` | Number of slots. |
| `FREE_SLOT_CNT` | `SMALLINT` | Number of free slots. |
| `MAX_SLOT_CNT` | `SMALLINT` | Number of maximum slots. |
| `FST_FREE_SLOTNO` | `SMALLINT` | FST free slot number. |
| `MFNL` | `VARCHAR(4)` | MFNL. |
| `SLOT_MFNL_FUL_CNT` | `SMALLINT` | Number of slot MFNL FULs. |
| `SLOT_MFNL_INS_CNT` | `SMALLINT` | Number of slot MFNL inserts. |
| `SLOT_MFNL_FMT_CNT` | `SMALLINT` | Number of slot MFNL formats. |

#### 9.1.25. D$DISK_TABLE_TMS_LFBMPHDR

Internal dump table with the TMS leaf bitmap header: type, slots, free slots, first free, MFNL and counters.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `TYPE` | `VARCHAR(4)` | Object type. |
| `SLOT_CNT` | `SMALLINT` | Number of slots. |
| `FREE_SLOT_CNT` | `SMALLINT` | Number of free slots. |
| `MAX_SLOT_CNT` | `SMALLINT` | Number of maximum slots. |
| `FST_FREE_SLOTNO` | `SMALLINT` | FST free slot number. |
| `MFNL` | `VARCHAR(4)` | MFNL. |
| `SLOT_MFNL_FUL_CNT` | `SMALLINT` | Number of slot MFNL FULs. |
| `SLOT_MFNL_INS_CNT` | `SMALLINT` | Number of slot MFNL inserts. |
| `SLOT_MFNL_FMT_CNT` | `SMALLINT` | Number of slot MFNL formats. |

#### 9.1.26. D$DISK_TABLE_TMS_LFBMPPBSTBL

Internal dump table with the TMS leaf bitmap PBS table: PID and page-to-bitmap mapping.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `LFBMP_PID` | `INTEGER` | LFBMP PID. |
| `PBS_TABLE` | `VARCHAR(3072)` | PBS table. |

#### 9.1.27. D$DISK_TABLE_TMS_LFBMPRANGESLOT

Internal dump table with TMS leaf bitmap range slots: first PID, length, PBS number and extent directory reference.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `LFBMP_PID` | `INTEGER` | LFBMP PID. |
| `RANGESLOT_NO` | `SMALLINT` | Range slot number. |
| `FST_PID` | `INTEGER` | FST PID. |
| `LENGTH` | `SMALLINT` | Length. |
| `FST_PBSNO` | `SMALLINT` | FST PBSNO. |
| `EXTDIR_PID` | `INTEGER` | Extent directory PID. |
| `EXTDIR_SLOTNO` | `SMALLINT` | Extent directory slot number. |

#### 9.1.28. D$DISK_TABLE_TMS_RTBMPBODY

Internal dump table with the TMS root bitmap body: PID, internal bitmap and free count.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `RTBMP_PID` | `INTEGER` | RTREE bitmap PID. |
| `ITBMP_PID` | `INTEGER` | ITREE bitmap PID. |
| `MFNL` | `VARCHAR(4)` | MFNL. |

#### 9.1.29. D$DISK_TABLE_TMS_RTBMPHDR

Internal dump table with the TMS root bitmap header: type, slots, free slots, MFNL, counters and next root bitmap.

| Column | Type | Description |
|---|---|---|
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `TYPE` | `VARCHAR(4)` | Object type. |
| `SLOT_CNT` | `SMALLINT` | Number of slots. |
| `FREE_SLOT_CNT` | `SMALLINT` | Number of free slots. |
| `MAX_SLOT_CNT` | `SMALLINT` | Number of maximum slots. |
| `FST_FREE_SLOTNO` | `SMALLINT` | FST free slot number. |
| `MFNL` | `VARCHAR(4)` | MFNL. |
| `SLOT_MFNL_FUL_CNT` | `SMALLINT` | Number of slot MFNL FULs. |
| `SLOT_MFNL_INS_CNT` | `SMALLINT` | Number of slot MFNL inserts. |
| `SLOT_MFNL_FMT_CNT` | `SMALLINT` | Number of slot MFNL formats. |
| `NEXT_RTBMP_PID` | `INTEGER` | Next RTREE bitmap PID. |

#### 9.1.30. D$DISK_TABLE_TMS_SEGCACHE

Internal dump table with the cached table TMS segment: PID and segment type, temporary head and tail, size, table OID, formatted page count and last allocated page.

| Column | Type | Description |
|---|---|---|
| `SEGPID` | `INTEGER` | Segment PID. |
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `TEMP_SEG_HEAD_PID` | `INTEGER` | Temporary segment head PID. |
| `TEMP_SEG_TAIL_PID` | `INTEGER` | Temporary segment tail PID. |
| `SIZE` | `BIGINT` | Size. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `FORMAT_PAGE_COUNT` | `BIGINT` | Number of format pages. |
| `USE_LAST_ALLOC_PAGE_HINT` | `CHAR(1)` | Use last allocated page hint. |
| `LAST_ALLOC_PID` | `INTEGER` | Last allocated PID. |
| `LAST_ALLOC_SEQNO` | `BIGINT` | Last allocated sequence number. |

#### 9.1.31. D$DISK_TABLE_TMS_SEGHDR

Internal dump table with the TMS segment header: extent, page and formatted page counts, free list heads, HWM and last bitmap PIDs.

| Column | Type | Description |
|---|---|---|
| `SEGPID` | `INTEGER` | Segment PID. |
| `SEGTYPE` | `CHAR(1)` | Segment type. |
| `STATE` | `INTEGER` | Object state. |
| `TOT_EXT_CNT` | `INTEGER` | Number of total EXTs. |
| `TOT_PAGE_CNT` | `BIGINT` | Number of total pages. |
| `FMT_PAGE_CNT` | `BIGINT` | Number of format pages. |
| `FREE_INDEX_PAGE_CNT` | `BIGINT` | Number of free index pages. |
| `TOT_EXTDIR_CNT` | `BIGINT` | Number of total extent directories. |
| `TOT_RTBMP_CNT` | `INTEGER` | Number of total RTREE bitmaps. |
| `LAST_EXTDIR_PID` | `INTEGER` | Last extent directory PID. |
| `LAST_RTBMP_PID` | `INTEGER` | Last RTREE bitmap PID. |
| `LAST_ITBMP_PID` | `INTEGER` | Last ITREE bitmap PID. |
| `LAST_LFBMP_PID` | `INTEGER` | Last LFBMP PID. |
| `LAST_SEQNO` | `BIGINT` | Last sequence number. |
| `HWM_PID` | `INTEGER` | HWM PID. |
| `HWM_EXTDIR_PID` | `INTEGER` | HWM extent directory PID. |
| `HWM_EXTDESC_SLOTNO` | `SMALLINT` | HWM extent descriptor slot number. |
| `HWM_VTBMP_PID` | `INTEGER` | HWM VTBMP PID. |
| `HWM_VTBMP_SLOTNO` | `SMALLINT` | HWM VTBMP slot number. |
| `HWM_RTBMP_PID` | `INTEGER` | HWM RTREE bitmap PID. |
| `HWM_RTBMP_SLOTNO` | `SMALLINT` | HWM RTREE bitmap slot number. |
| `HWM_ITBMP_PID` | `INTEGER` | HWM ITREE bitmap PID. |
| `HWM_ITBMP_SLOTNO` | `SMALLINT` | HWM ITREE bitmap slot number. |
| `HWM_LFBMP_PID` | `INTEGER` | HWM LFBMP PID. |
| `HWM_LFBMP_PBSNO` | `SMALLINT` | HWM LFBMP PBSNO. |

#### 9.1.32. D$DISK_TBS_FREEEXTLIST

Internal dump table with the tablespace free extent list: identifier, position, first PID and size.

| Column | Type | Description |
|---|---|---|
| `EXTRID` | `BIGINT` | Extent RID. |
| `PID` | `INTEGER` | PID. |
| `Offset` | `SMALLINT` | Offset. |
| `FstPID` | `INTEGER` | FST PID. |
| `ExtSize` | `INTEGER` | EXT size. |

#### 9.1.33. D$MEM_DB_PAGE

Internal dump table with a dump of an in-memory tablespace page split into four parts; set the dump object to the space and PID.

| Column | Type | Description |
|---|---|---|
| `TBSID` | `SMALLINT` | Tablespace identifier. |
| `PID` | `INTEGER` | PID. |
| `PAGE_DUMP1` | `VARCHAR(16392)` | Dump 1. |
| `PAGE_DUMP2` | `VARCHAR(16392)` | Dump 2. |
| `PAGE_DUMP3` | `VARCHAR(16392)` | Dump 3. |
| `PAGE_DUMP4` | `VARCHAR(16392)` | Dump 4. |

#### 9.1.34. D$MEM_DB_PERSPAGEHDR

Internal dump table with an in-memory persistent page header: self and sibling links, type, table OID and placement list.

| Column | Type | Description |
|---|---|---|
| `SELF` | `INTEGER` | Self. |
| `PREV` | `INTEGER` | Previous. |
| `NEXT` | `INTEGER` | Next. |
| `TYPE` | `INTEGER` | Object type. |
| `TABLE_OID` | `BIGINT` | Table OID. |
| `ALLOC_LIST_ID` | `INTEGER` | Allocated list identifier. |

#### 9.1.35. D$MEM_INDEX_BTREE_KEY

Internal dump table with in-memory index B-tree keys: level, slot, key value or child page pointer, row pointer.

| Column | Type | Description |
|---|---|---|
| `MY_PAGE_PTR` | `CHAR(16)` | Own page pointer. |
| `DEPTH` | `SMALLINT` | Depth. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `PARENT_PAGE_PTR` | `CHAR(16)` | Parent page pointer. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `NTH_COLUMN` | `SMALLINT` | N-th column number. |
| `VALUE24B` | `CHAR(24)` | 24-byte value. |
| `CHILD_PAGE_PTR` | `CHAR(16)` | Child page pointer. |
| `ROW_PTR` | `CHAR(16)` | Row pointer. |

#### 9.1.36. D$MEM_INDEX_BTREE_STRUCTURE

Internal dump table with in-memory B-tree page structure: level, slot count, self, parent and leaf pointers.

| Column | Type | Description |
|---|---|---|
| `DEPTH` | `SMALLINT` | Depth. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `MY_PAGE_PTR` | `CHAR(16)` | Own page pointer. |
| `SLOT_CNT` | `SMALLINT` | Number of slots. |
| `PARENT_PAGE_PTR` | `CHAR(16)` | Parent page pointer. |

#### 9.1.37. D$MEM_INDEX_RTREE_KEY

Internal dump table with in-memory index R-tree keys: MBR, level, slot, child page and row pointers.

| Column | Type | Description |
|---|---|---|
| `MY_PAGE_PTR` | `CHAR(16)` | Own page pointer. |
| `DEPTH` | `SMALLINT` | Depth. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `PARENT_PAGE_PTR` | `CHAR(16)` | Parent page pointer. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `MIN_X` | `DOUBLE` | Minimum X coordinate. |
| `MIN_Y` | `DOUBLE` | Minimum Y coordinate. |
| `MAX_X` | `DOUBLE` | Maximum X coordinate. |
| `MAX_Y` | `DOUBLE` | Maximum Y coordinate. |
| `CHILD_PAGE_PTR` | `CHAR(16)` | Child page pointer. |
| `ROW_PTR` | `CHAR(16)` | Row pointer. |

#### 9.1.38. D$MEM_INDEX_RTREE_STRUCTURE

Internal dump table with in-memory R-tree page structure: level, slot count, self, parent and leaf pointers.

| Column | Type | Description |
|---|---|---|
| `DEPTH` | `SMALLINT` | Depth. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `MY_PAGE_PTR` | `CHAR(16)` | Own page pointer. |
| `SLOT_CNT` | `SMALLINT` | Number of slots. |
| `PARENT_PAGE_PTR` | `CHAR(16)` | Parent page pointer. |

#### 9.1.39. D$MEM_TABLE_RECORD

Internal dump table with in-memory table rows: page and offset, creation and deletion SCN, TID, flags, slot number and column value.

| Column | Type | Description |
|---|---|---|
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `OFFSET` | `SMALLINT` | Record offset on the page. |
| `CREATE_TID` | `INTEGER` | Creating transaction identifier. |
| `CREATE_SCN` | `CHAR(16)` | Record creation SCN. |
| `LIMIT_TID` | `INTEGER` | Visibility-limit transaction identifier. |
| `LIMIT_SCN` | `CHAR(16)` | Visibility-limit SCN. |
| `NEXT_OID` | `CHAR(16)` | Next record OID. |
| `FLAG` | `SMALLINT` | Record service flags. |
| `USED_FLAG` | `CHAR(1)` | Slot-used flag. |
| `DROP_FLAG` | `CHAR(1)` | Record-drop flag. |
| `SKIP_REFINE_FLAG` | `CHAR(1)` | Skip-refinement flag. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `NTH_COLUMN` | `SMALLINT` | N-th column number. |
| `VALUE24B` | `CHAR(24)` | 24-byte record value. |

#### 9.1.40. D$MEM_TBS_PCH

Internal dump table with in-memory tablespace page cache headers: page, dirty and dirty-stat flags, traversal links and change sequence.

| Column | Type | Description |
|---|---|---|
| `SPACEID` | `SMALLINT` | Space identifier. |
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `PAGE` | `BIGINT` | Page. |
| `DIRTY` | `CHAR(1)` | Dirty. |
| `DIRTY_STAT` | `INTEGER` | Dirty statistics. |
| `NEXT_SCAN_PID` | `INTEGER` | Next scan PID. |
| `PREV_SCAN_PID` | `INTEGER` | Previous scan PID. |
| `MODIFYSEQ_FOR_SCAN` | `BIGINT` | Modification sequence scan. |

#### 9.1.41. D$VOL_DB_PAGE

Internal dump table with a dump of a volatile tablespace page split into four parts; set the dump object to the space and PID.

| Column | Type | Description |
|---|---|---|
| `TBSID` | `SMALLINT` | Tablespace identifier. |
| `PID` | `INTEGER` | PID. |
| `PAGE_DUMP1` | `VARCHAR(16392)` | Dump 1. |
| `PAGE_DUMP2` | `VARCHAR(16392)` | Dump 2. |
| `PAGE_DUMP3` | `VARCHAR(16392)` | Dump 3. |
| `PAGE_DUMP4` | `VARCHAR(16392)` | Dump 4. |

#### 9.1.42. D$VOL_INDEX_BTREE_KEY

Internal dump table with volatile index B-tree keys: level, slot, key value or child page pointer, row pointer.

| Column | Type | Description |
|---|---|---|
| `MY_PAGE_PTR` | `CHAR(16)` | Own page pointer. |
| `DEPTH` | `SMALLINT` | Depth. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `PARENT_PAGE_PTR` | `CHAR(16)` | Parent page pointer. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `NTH_COLUMN` | `SMALLINT` | N-th column number. |
| `VALUE24B` | `CHAR(24)` | 24-byte value. |
| `CHILD_PAGE_PTR` | `CHAR(16)` | Child page pointer. |
| `ROW_PTR` | `CHAR(16)` | Row pointer. |

#### 9.1.43. D$VOL_INDEX_BTREE_STRUCTURE

Internal dump table with volatile index B-tree page structure: level, slot count, self, parent and leaf pointers.

| Column | Type | Description |
|---|---|---|
| `DEPTH` | `SMALLINT` | Depth. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `MY_PAGE_PTR` | `CHAR(16)` | Own page pointer. |
| `SLOT_CNT` | `SMALLINT` | Number of slots. |
| `PARENT_PAGE_PTR` | `CHAR(16)` | Parent page pointer. |

#### 9.1.44. D$VOL_INDEX_RTREE_KEY

Internal dump table with volatile index R-tree keys: MBR, level, slot, child page and row pointers.

| Column | Type | Description |
|---|---|---|
| `MY_PAGE_PTR` | `CHAR(16)` | Own page pointer. |
| `DEPTH` | `SMALLINT` | Depth. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `PARENT_PAGE_PTR` | `CHAR(16)` | Parent page pointer. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `MIN_X` | `DOUBLE` | Minimum X coordinate. |
| `MIN_Y` | `DOUBLE` | Minimum Y coordinate. |
| `MAX_X` | `DOUBLE` | Maximum X coordinate. |
| `MAX_Y` | `DOUBLE` | Maximum Y coordinate. |
| `CHILD_PAGE_PTR` | `CHAR(16)` | Child page pointer. |
| `ROW_PTR` | `CHAR(16)` | Row pointer. |

#### 9.1.45. D$VOL_INDEX_RTREE_STRUCTURE

Internal dump table with volatile index R-tree page structure: level, slot count, self, parent and leaf pointers.

| Column | Type | Description |
|---|---|---|
| `DEPTH` | `SMALLINT` | Depth. |
| `IS_LEAF` | `CHAR(1)` | Leaf-node flag. |
| `MY_PAGE_PTR` | `CHAR(16)` | Own page pointer. |
| `SLOT_CNT` | `SMALLINT` | Number of slots. |
| `PARENT_PAGE_PTR` | `CHAR(16)` | Parent page pointer. |

#### 9.1.46. D$VOL_TABLE_RECORD

Internal dump table with volatile table rows: page and offset, creation and deletion SCN, TID, flags, slot number and column value.

| Column | Type | Description |
|---|---|---|
| `PAGE_ID` | `INTEGER` | Page identifier. |
| `OFFSET` | `SMALLINT` | Offset. |
| `CREATE_TID` | `INTEGER` | Create transaction identifier. |
| `CREATE_SCN` | `CHAR(16)` | Create SCN. |
| `LIMIT_TID` | `INTEGER` | Limit transaction identifier. |
| `LIMIT_SCN` | `CHAR(16)` | Limit SCN. |
| `NEXT_OID` | `CHAR(16)` | Next OID. |
| `FLAG` | `SMALLINT` | Flag. |
| `USED_FLAG` | `CHAR(1)` | Used flag. |
| `DROP_FLAG` | `CHAR(1)` | Drop flag. |
| `SKIP_REFINE_FLAG` | `CHAR(1)` | Skip refinement flag. |
| `NTH_SLOT` | `SMALLINT` | N-th slot number. |
| `NTH_COLUMN` | `SMALLINT` | N-th column number. |
| `VALUE24B` | `CHAR(24)` | 24-byte value. |

#### 9.1.47. D$VOL_TBS_PCH

Internal dump table with volatile tablespace page cache headers: page, traversal links and change sequence.

| Column | Type | Description |
|---|---|---|
| `SPACEID` | `SMALLINT` | Space identifier. |
| `MY_PAGEID` | `INTEGER` | Own page identifier. |
| `PAGE` | `BIGINT` | Page. |
| `NEXT_SCAN_PID` | `INTEGER` | Next scan PID. |
| `PREV_SCAN_PID` | `INTEGER` | Previous scan PID. |
| `MODIFYSEQ_FOR_SCAN` | `BIGINT` | Modification sequence scan. |

## Appendix A. Alphabetical index

The index covers all dictionary objects: meta tables, meta views, internal sequences, `SYS_SHARD` meta tables, `V$` and `S$` performance views, and internal `X$` and `D$` objects.

- [D$DISK_DB_PAGE](#911-ddisk_db_page)
- [D$DISK_DB_PHYPAGEHDR](#912-ddisk_db_phypagehdr)
- [D$DISK_INDEX_BTREE_CTS](#913-ddisk_index_btree_cts)
- [D$DISK_INDEX_BTREE_KEY](#914-ddisk_index_btree_key)
- [D$DISK_INDEX_BTREE_STRUCTURE](#915-ddisk_index_btree_structure)
- [D$DISK_INDEX_RTREE_CTS](#916-ddisk_index_rtree_cts)
- [D$DISK_INDEX_RTREE_KEY](#917-ddisk_index_rtree_key)
- [D$DISK_INDEX_RTREE_STRUCTURE](#918-ddisk_index_rtree_structure)
- [D$DISK_TABLE_CTL](#919-ddisk_table_ctl)
- [D$DISK_TABLE_CTS](#9110-ddisk_table_cts)
- [D$DISK_TABLE_EXTLIST](#9111-ddisk_table_extlist)
- [D$DISK_TABLE_FMS_FREEPIDLIST](#9112-ddisk_table_fms_freepidlist)
- [D$DISK_TABLE_FMS_PVTPIDLIST](#9113-ddisk_table_fms_pvtpidlist)
- [D$DISK_TABLE_FMS_SEGHDR](#9114-ddisk_table_fms_seghdr)
- [D$DISK_TABLE_FMS_UFMTPIDLIST](#9115-ddisk_table_fms_ufmtpidlist)
- [D$DISK_TABLE_LOBINFO](#9116-ddisk_table_lobinfo)
- [D$DISK_TABLE_LOB_AGINGLIST](#9117-ddisk_table_lob_aginglist)
- [D$DISK_TABLE_LOB_META](#9118-ddisk_table_lob_meta)
- [D$DISK_TABLE_PIDLIST](#9119-ddisk_table_pidlist)
- [D$DISK_TABLE_RECORD](#9120-ddisk_table_record)
- [D$DISK_TABLE_SLOT](#9121-ddisk_table_slot)
- [D$DISK_TABLE_TMS_BMPSTRUCTURE](#9122-ddisk_table_tms_bmpstructure)
- [D$DISK_TABLE_TMS_ITBMPBODY](#9123-ddisk_table_tms_itbmpbody)
- [D$DISK_TABLE_TMS_ITBMPHDR](#9124-ddisk_table_tms_itbmphdr)
- [D$DISK_TABLE_TMS_LFBMPHDR](#9125-ddisk_table_tms_lfbmphdr)
- [D$DISK_TABLE_TMS_LFBMPPBSTBL](#9126-ddisk_table_tms_lfbmppbstbl)
- [D$DISK_TABLE_TMS_LFBMPRANGESLOT](#9127-ddisk_table_tms_lfbmprangeslot)
- [D$DISK_TABLE_TMS_RTBMPBODY](#9128-ddisk_table_tms_rtbmpbody)
- [D$DISK_TABLE_TMS_RTBMPHDR](#9129-ddisk_table_tms_rtbmphdr)
- [D$DISK_TABLE_TMS_SEGCACHE](#9130-ddisk_table_tms_segcache)
- [D$DISK_TABLE_TMS_SEGHDR](#9131-ddisk_table_tms_seghdr)
- [D$DISK_TBS_FREEEXTLIST](#9132-ddisk_tbs_freeextlist)
- [D$MEM_DB_PAGE](#9133-dmem_db_page)
- [D$MEM_DB_PERSPAGEHDR](#9134-dmem_db_perspagehdr)
- [D$MEM_INDEX_BTREE_KEY](#9135-dmem_index_btree_key)
- [D$MEM_INDEX_BTREE_STRUCTURE](#9136-dmem_index_btree_structure)
- [D$MEM_INDEX_RTREE_KEY](#9137-dmem_index_rtree_key)
- [D$MEM_INDEX_RTREE_STRUCTURE](#9138-dmem_index_rtree_structure)
- [D$MEM_TABLE_RECORD](#9139-dmem_table_record)
- [D$MEM_TBS_PCH](#9140-dmem_tbs_pch)
- [D$VOL_DB_PAGE](#9141-dvol_db_page)
- [D$VOL_INDEX_BTREE_KEY](#9142-dvol_index_btree_key)
- [D$VOL_INDEX_BTREE_STRUCTURE](#9143-dvol_index_btree_structure)
- [D$VOL_INDEX_RTREE_KEY](#9144-dvol_index_rtree_key)
- [D$VOL_INDEX_RTREE_STRUCTURE](#9145-dvol_index_rtree_structure)
- [D$VOL_TABLE_RECORD](#9146-dvol_table_record)
- [D$VOL_TBS_PCH](#9147-dvol_tbs_pch)
- [DBA_USERS_](#422-dba_users_)
- [NEXT_CONSTRAINT_ID](#4127-next_constraint_id)
- [NEXT_DATABASE_LINK_ID](#4128-next_database_link_id)
- [NEXT_DICTIONARY_ID](#4129-next_dictionary_id)
- [NEXT_DIRECTORY_ID](#41210-next_directory_id)
- [NEXT_INDEX_ID](#41211-next_index_id)
- [NEXT_INDEX_PARTITION_ID](#41212-next_index_partition_id)
- [NEXT_JOB_ID](#41213-next_job_id)
- [NEXT_LIBRARY_ID](#41214-next_library_id)
- [NEXT_MATERIALIZED_VIEW_ID](#41215-next_materialized_view_id)
- [NEXT_REPL_HOST_NO](#41216-next_repl_host_no)
- [NEXT_TABLE_ID](#41217-next_table_id)
- [NEXT_TABLE_PARTITION_ID](#41218-next_table_partition_id)
- [NEXT_USER_ID](#41219-next_user_id)
- [S$CONNECTION_INFO](#711-sconnection_info)
- [S$DIST_LOCK_WAIT](#712-sdist_lock_wait)
- [S$LOCK_WAIT](#713-slock_wait)
- [S$PENDING_WAIT](#714-spending_wait)
- [S$PROPERTY](#715-sproperty)
- [S$SESSION](#716-ssession)
- [S$STATEMENT](#717-sstatement)
- [S$TIME_SCN](#718-stime_scn)
- [S$TRANSACTION](#719-stransaction)
- [SYS_AUDIT_](#4101-sys_audit_)
- [SYS_AUDIT_ALL_OPTS_](#4121-sys_audit_all_opts_)
- [SYS_AUDIT_OPTS_](#4102-sys_audit_opts_)
- [SYS_COLUMNS_](#442-sys_columns_)
- [SYS_COMMENTS_](#443-sys_comments_)
- [SYS_COMPRESSION_TABLES_](#445-sys_compression_tables_)
- [SYS_CONSTRAINTS_](#456-sys_constraints_)
- [SYS_CONSTRAINT_COLUMNS_](#457-sys_constraint_columns_)
- [SYS_CONSTRAINT_RELATED_](#458-sys_constraint_related_)
- [SYS_DATABASE_](#411-sys_database_)
- [SYS_DATABASE_LINKS_](#4913-sys_database_links_)
- [SYS_DIRECTORIES_](#4715-sys_directories_)
- [SYS_DN_USERS_](#4122-sys_dn_users_)
- [SYS_DUMMY_](#4123-sys_dummy_)
- [SYS_ENCRYPTED_COLUMNS_](#4103-sys_encrypted_columns_)
- [SYS_GEOMETRIES_](#4111-sys_geometries_)
- [SYS_GEOMETRY_COLUMNS_](#4112-sys_geometry_columns_)
- [SYS_GRANT_OBJECT_](#425-sys_grant_object_)
- [SYS_GRANT_SYSTEM_](#426-sys_grant_system_)
- [SYS_INDEX_COLUMNS_](#452-sys_index_columns_)
- [SYS_INDEX_PARTITIONS_](#453-sys_index_partitions_)
- [SYS_INDEX_RELATED_](#454-sys_index_related_)
- [SYS_INDICES_](#451-sys_indices_)
- [SYS_JOBS_](#479-sys_jobs_)
- [SYS_LIBRARIES_](#4714-sys_libraries_)
- [SYS_LOBS_](#444-sys_lobs_)
- [SYS_MATERIALIZED_VIEWS_](#464-sys_materialized_views_)
- [SYS_PACKAGES_](#475-sys_packages_)
- [SYS_PACKAGE_PARAS_](#476-sys_package_paras_)
- [SYS_PACKAGE_PARSE_](#477-sys_package_parse_)
- [SYS_PACKAGE_RELATED_](#478-sys_package_related_)
- [SYS_PART_INDICES_](#455-sys_part_indices_)
- [SYS_PART_KEY_COLUMNS_](#447-sys_part_key_columns_)
- [SYS_PART_LOBS_](#448-sys_part_lobs_)
- [SYS_PART_TABLES_](#446-sys_part_tables_)
- [SYS_PASSWORD_HISTORY_](#427-sys_password_history_)
- [SYS_PASSWORD_LIMITS_](#428-sys_password_limits_)
- [SYS_PRIVILEGES_](#424-sys_privileges_)
- [SYS_PROCEDURES_](#471-sys_procedures_)
- [SYS_PROC_PARAS_](#472-sys_proc_paras_)
- [SYS_PROC_PARSE_](#473-sys_proc_parse_)
- [SYS_PROC_RELATED_](#474-sys_proc_related_)
- [SYS_RECYCLEBIN_](#4411-sys_recyclebin_)
- [SYS_REPLICATIONS_](#491-sys_replications_)
- [SYS_REPL_HOSTS_](#492-sys_repl_hosts_)
- [SYS_REPL_ITEMS_](#493-sys_repl_items_)
- [SYS_REPL_ITEMS_HISTORY_](#4124-sys_repl_items_history_)
- [SYS_REPL_ITEM_REPLACE_HISTORY_](#4125-sys_repl_item_replace_history_)
- [SYS_REPL_OFFLINE_DIR_](#494-sys_repl_offline_dir_)
- [SYS_REPL_OLD_CHECKS_](#495-sys_repl_old_checks_)
- [SYS_REPL_OLD_CHECK_COLUMNS_](#496-sys_repl_old_check_columns_)
- [SYS_REPL_OLD_COLUMNS_](#497-sys_repl_old_columns_)
- [SYS_REPL_OLD_INDEX_COLUMNS_](#498-sys_repl_old_index_columns_)
- [SYS_REPL_OLD_INDICES_](#499-sys_repl_old_indices_)
- [SYS_REPL_OLD_ITEMS_](#4910-sys_repl_old_items_)
- [SYS_REPL_RECEIVER_](#4126-sys_repl_receiver_)
- [SYS_REPL_RECOVERY_INFOS_](#4912-sys_repl_recovery_infos_)
- [SYS_REPL_TABLE_OID_IN_USE_](#4911-sys_repl_table_oid_in_use_)
- [SYS_SECURITY_](#4104-sys_security_)
- [SYS_SYNONYMS_](#481-sys_synonyms_)
- [SYS_TABLES_](#441-sys_tables_)
- [SYS_TABLE_PARTITIONS_](#449-sys_table_partitions_)
- [SYS_TABLE_SIZE_](#4410-sys_table_size_)
- [SYS_TBS_USERS_](#431-sys_tbs_users_)
- [SYS_TRIGGERS_](#4710-sys_triggers_)
- [SYS_TRIGGER_DML_TABLES_](#4711-sys_trigger_dml_tables_)
- [SYS_TRIGGER_STRINGS_](#4712-sys_trigger_strings_)
- [SYS_TRIGGER_UPDATE_COLUMNS_](#4713-sys_trigger_update_columns_)
- [SYS_USERS_](#421-sys_users_)
- [SYS_USER_ROLES_](#423-sys_user_roles_)
- [SYS_VIEWS_](#461-sys_views_)
- [SYS_VIEW_PARSE_](#462-sys_view_parse_)
- [SYS_VIEW_RELATED_](#463-sys_view_related_)
- [SYS_XA_HEURISTIC_TRANS_](#4105-sys_xa_heuristic_trans_)
- [SYS_SHARD.CLONES_](#4139-sys_shardclones_)
- [SYS_SHARD.FAILOVER_HISTORY_](#4136-sys_shardfailover_history_)
- [SYS_SHARD.GLOBAL_META_INFO_](#4133-sys_shardglobal_meta_info_)
- [SYS_SHARD.LOCAL_META_INFO_](#4132-sys_shardlocal_meta_info_)
- [SYS_SHARD.NEXT_NODE_ID](#41312-sys_shardnext_node_id)
- [SYS_SHARD.NEXT_SHARD_ID](#41313-sys_shardnext_shard_id)
- [SYS_SHARD.NODES_](#4134-sys_shardnodes_)
- [SYS_SHARD.OBJECTS_](#4137-sys_shardobjects_)
- [SYS_SHARD.RANGES_](#4138-sys_shardranges_)
- [SYS_SHARD.REBUILD_STATE_](#41311-sys_shardrebuild_state_)
- [SYS_SHARD.REPLICA_SETS_](#4135-sys_shardreplica_sets_)
- [SYS_SHARD.SOLOS_](#41310-sys_shardsolos_)
- [SYS_SHARD.VERSION_](#4131-sys_shardversion_)
- [USER_SRS_](#4113-user_srs_)
- [V$ACCESS_LIST](#6111-vaccess_list)
- [V$ALLCOLUMN](#6116-vallcolumn)
- [V$ARCHIVE](#6112-varchive)
- [V$BACKUP_INFO](#6113-vbackup_info)
- [V$BUFFPAGEINFO](#679-vbuffpageinfo)
- [V$BUFFPOOL_STAT](#6710-vbuffpool_stat)
- [V$CATALOG](#6115-vcatalog)
- [V$DATABASE](#613-vdatabase)
- [V$DATAFILES](#684-vdatafiles)
- [V$DATATYPE](#619-vdatatype)
- [V$DBA_2PC_PENDING](#6312-vdba_2pc_pending)
- [V$DBLINK_ALTILINKER_STATUS](#6101-vdblink_altilinker_status)
- [V$DBLINK_DATABASE_LINK_INFO](#6102-vdblink_database_link_info)
- [V$DBLINK_GLOBAL_TRANSACTION_INFO](#6103-vdblink_global_transaction_info)
- [V$DBLINK_LINKER_CONTROL_SESSION_INFO](#6104-vdblink_linker_control_session_info)
- [V$DBLINK_LINKER_DATA_SESSION_INFO](#6105-vdblink_linker_data_session_info)
- [V$DBLINK_LINKER_SESSION_INFO](#6106-vdblink_linker_session_info)
- [V$DBLINK_NOTIFIER_TRANSACTION_INFO](#6107-vdblink_notifier_transaction_info)
- [V$DBLINK_REMOTE_STATEMENT_INFO](#6108-vdblink_remote_statement_info)
- [V$DBLINK_REMOTE_TRANSACTION_INFO](#6109-vdblink_remote_transaction_info)
- [V$DBMS_STATS](#61112-vdbms_stats)
- [V$DB_FREEPAGELISTS](#6716-vdb_freepagelists)
- [V$DB_PROTOCOL](#6110-vdb_protocol)
- [V$DIRECT_PATH_INSERT](#61113-vdirect_path_insert)
- [V$DISKTBL_INFO](#687-vdisktbl_info)
- [V$DISK_BTREE_HEADER](#688-vdisk_btree_header)
- [V$DISK_RTREE_HEADER](#689-vdisk_rtree_header)
- [V$DISK_TEMP_INFO](#6810-vdisk_temp_info)
- [V$DISK_TEMP_STAT](#6811-vdisk_temp_stat)
- [V$DISK_UNDO_USAGE](#6310-vdisk_undo_usage)
- [V$EVENT_NAME](#641-vevent_name)
- [V$EXTPROC_AGENT](#61114-vextproc_agent)
- [V$FILESTAT](#686-vfilestat)
- [V$FLUSHER](#6714-vflusher)
- [V$FLUSHINFO](#6715-vflushinfo)
- [V$INDEX](#6118-vindex)
- [V$INSTANCE](#611-vinstance)
- [V$INTERNAL_SESSION](#6211-vinternal_session)
- [V$LATCH](#664-vlatch)
- [V$LFG](#634-vlfg)
- [V$LIBRARY](#61110-vlibrary)
- [V$LOCK](#661-vlock)
- [V$LOCK_STATEMENT](#662-vlock_statement)
- [V$LOCK_WAIT](#663-vlock_wait)
- [V$LOG](#633-vlog)
- [V$MEMALLOC](#672-vmemalloc)
- [V$MEMGC](#673-vmemgc)
- [V$MEMSTAT](#671-vmemstat)
- [V$MEMTBL_INFO](#674-vmemtbl_info)
- [V$MEM_BTREE_HEADER](#675-vmem_btree_header)
- [V$MEM_BTREE_NODEPOOL](#676-vmem_btree_nodepool)
- [V$MEM_RTREE_HEADER](#677-vmem_rtree_header)
- [V$MEM_RTREE_NODEPOOL](#678-vmem_rtree_nodepool)
- [V$MEM_TABLESPACES](#682-vmem_tablespaces)
- [V$MEM_TABLESPACE_CHECKPOINT_PATHS](#6814-vmem_tablespace_checkpoint_paths)
- [V$MEM_TABLESPACE_STATUS_DESC](#6815-vmem_tablespace_status_desc)
- [V$MUTEX](#665-vmutex)
- [V$NLS_PARAMETERS](#614-vnls_parameters)
- [V$NLS_TERRITORY](#615-vnls_territory)
- [V$OBSOLETE_BACKUP_INFO](#6114-vobsolete_backup_info)
- [V$PKGTEXT](#655-vpkgtext)
- [V$PLANTEXT](#654-vplantext)
- [V$PROCINFO](#657-vprocinfo)
- [V$PROCTEXT](#656-vproctext)
- [V$PROPERTY](#617-vproperty)
- [V$QUEUE_DELETE_OFF](#61115-vqueue_delete_off)
- [V$REPEXEC](#691-vrepexec)
- [V$REPGAP](#692-vrepgap)
- [V$REPGAP_PARALLEL](#693-vrepgap_parallel)
- [V$REPLOGBUFFER](#694-vreplogbuffer)
- [V$REPOFFLINE_STATUS](#695-vrepoffline_status)
- [V$REPRECEIVER](#696-vrepreceiver)
- [V$REPRECEIVER_COLUMN](#697-vrepreceiver_column)
- [V$REPRECEIVER_PARALLEL](#698-vrepreceiver_parallel)
- [V$REPRECEIVER_PARALLEL_APPLY](#699-vrepreceiver_parallel_apply)
- [V$REPRECEIVER_STATISTICS](#6910-vrepreceiver_statistics)
- [V$REPRECEIVER_TRANSTBL](#6911-vrepreceiver_transtbl)
- [V$REPRECEIVER_TRANSTBL_PARALLEL](#6912-vrepreceiver_transtbl_parallel)
- [V$REPRECOVERY](#6913-vreprecovery)
- [V$REPSENDER](#6914-vrepsender)
- [V$REPSENDER_PARALLEL](#6915-vrepsender_parallel)
- [V$REPSENDER_SENT_LOG_COUNT](#6916-vrepsender_sent_log_count)
- [V$REPSENDER_SENT_LOG_COUNT_PARALLEL](#6917-vrepsender_sent_log_count_parallel)
- [V$REPSENDER_STATISTICS](#6918-vrepsender_statistics)
- [V$REPSENDER_TRANSTBL](#6919-vrepsender_transtbl)
- [V$REPSENDER_TRANSTBL_PARALLEL](#6920-vrepsender_transtbl_parallel)
- [V$REPSYNC](#6921-vrepsync)
- [V$RESERVED_WORDS](#618-vreserved_words)
- [V$SBUFFER_STAT](#6711-vsbuffer_stat)
- [V$SEGMENT](#6812-vsegment)
- [V$SEQ](#6119-vseq)
- [V$SERVICE_THREAD](#629-vservice_thread)
- [V$SERVICE_THREAD_MGR](#6210-vservice_thread_mgr)
- [V$SESSION](#621-vsession)
- [V$SESSIONMGR](#625-vsessionmgr)
- [V$SESSION_EVENT](#622-vsession_event)
- [V$SESSION_WAIT](#623-vsession_wait)
- [V$SESSION_WAIT_CLASS](#624-vsession_wait_class)
- [V$SESSTAT](#626-vsesstat)
- [V$SFLUSHER](#6712-vsflusher)
- [V$SFLUSHINFO](#6713-vsflushinfo)
- [V$SHARD_NOTIFIER_TRANSACTION_INFO](#61010-vshard_notifier_transaction_info)
- [V$SNAPSHOT](#635-vsnapshot)
- [V$SPROPERTY](#61011-vsproperty)
- [V$SQLTEXT](#628-vsqltext)
- [V$SQL_PLAN_CACHE](#651-vsql_plan_cache)
- [V$SQL_PLAN_CACHE_PCO](#652-vsql_plan_cache_pco)
- [V$SQL_PLAN_CACHE_SQLTEXT](#653-vsql_plan_cache_sqltext)
- [V$STABLE_MEM_DATAFILES](#685-vstable_mem_datafiles)
- [V$STATEMENT](#627-vstatement)
- [V$STATNAME](#61116-vstatname)
- [V$SYSSTAT](#61117-vsysstat)
- [V$SYSTEM_CONFLICT_PAGE](#645-vsystem_conflict_page)
- [V$SYSTEM_EVENT](#642-vsystem_event)
- [V$SYSTEM_WAIT_CLASS](#643-vsystem_wait_class)
- [V$TABLE](#6117-vtable)
- [V$TABLESPACES](#681-vtablespaces)
- [V$TIME_ZONE_NAMES](#616-vtime_zone_names)
- [V$TRACELOG](#61111-vtracelog)
- [V$TRANSACTION](#631-vtransaction)
- [V$TRANSACTION_MGR](#632-vtransaction_mgr)
- [V$TSSEGS](#636-vtssegs)
- [V$TXSEGS](#637-vtxsegs)
- [V$UDSEGS](#638-vudsegs)
- [V$UNDO_BUFF_STAT](#639-vundo_buff_stat)
- [V$USAGE](#6813-vusage)
- [V$VERSION](#612-vversion)
- [V$VOL_TABLESPACES](#683-vvol_tablespaces)
- [V$WAIT_CLASS_NAME](#644-vwait_class_name)
- [V$XID](#6311-vxid)
- [X$ACCESS_LIST](#811-xaccess_list)
- [X$ACTIVE_TXSEGS](#812-xactive_txsegs)
- [X$AHEAD_ANALYZER_INFO](#813-xahead_analyzer_info)
- [X$ARCHIVE](#814-xarchive)
- [X$BACKUP_INFO](#815-xbackup_info)
- [X$BCB](#816-xbcb)
- [X$BCB_LIST](#817-xbcb_list)
- [X$BUFFER_PAGE_INFO](#818-xbuffer_page_info)
- [X$BUFFER_POOL_STAT](#819-xbuffer_pool_stat)
- [X$CATALOG](#8110-xcatalog)
- [X$COLUMN](#8111-xcolumn)
- [X$COND](#8112-xcond)
- [X$CPUCORE](#8113-xcpucore)
- [X$DATAFILES](#8114-xdatafiles)
- [X$DATAPORT](#8115-xdataport)
- [X$DATAPORT_FILE_CURSOR](#8116-xdataport_file_cursor)
- [X$DATAPORT_FILE_HEADER](#8117-xdataport_file_header)
- [X$DATATYPE](#8118-xdatatype)
- [X$DBLINK_ALTILINKER_STATUS](#8119-xdblink_altilinker_status)
- [X$DBLINK_DATABASE_LINK_INFO](#8120-xdblink_database_link_info)
- [X$DBLINK_GLOBAL_TRANSACTION_INFO](#8121-xdblink_global_transaction_info)
- [X$DBLINK_LINKER_CONTROL_SESSION_INFO](#8122-xdblink_linker_control_session_info)
- [X$DBLINK_LINKER_DATA_SESSION_INFO](#8123-xdblink_linker_data_session_info)
- [X$DBLINK_LINKER_SESSION_INFO](#8124-xdblink_linker_session_info)
- [X$DBLINK_NOTIFIER_TRANSACTION_INFO](#8125-xdblink_notifier_transaction_info)
- [X$DBLINK_REMOTE_STATEMENT_INFO](#8126-xdblink_remote_statement_info)
- [X$DBLINK_REMOTE_TRANSACTION_INFO](#8127-xdblink_remote_transaction_info)
- [X$DBMS_STATS](#8128-xdbms_stats)
- [X$DB_PROTOCOL](#8129-xdb_protocol)
- [X$DIRECT_PATH_INSERT](#8130-xdirect_path_insert)
- [X$DISK_BTREE_HEADER](#8131-xdisk_btree_header)
- [X$DISK_BTREE_STAT](#8132-xdisk_btree_stat)
- [X$DISK_LOB_STATISTICS](#8133-xdisk_lob_statistics)
- [X$DISK_RTREE_HEADER](#8134-xdisk_rtree_header)
- [X$DISK_RTREE_STAT](#8135-xdisk_rtree_stat)
- [X$DISK_TSS_RECORDS](#8136-xdisk_tss_records)
- [X$DISK_UNDO_EXTDIRHDR](#8137-xdisk_undo_extdirhdr)
- [X$DISK_UNDO_RECORDS](#8138-xdisk_undo_records)
- [X$DISK_UNDO_SEGHDR](#8139-xdisk_undo_seghdr)
- [X$DIST_LOCK_WAIT](#8140-xdist_lock_wait)
- [X$DUAL](#8141-xdual)
- [X$EXTPROC_AGENT](#8142-xextproc_agent)
- [X$FILESTAT](#8143-xfilestat)
- [X$FLUSHER](#8144-xflusher)
- [X$FLUSH_MGR](#8145-xflush_mgr)
- [X$FRAME_DUMP](#8146-xframe_dump)
- [X$INDEX](#8147-xindex)
- [X$INSTANCE](#8148-xinstance)
- [X$INTERNAL_SESSION](#8149-xinternal_session)
- [X$LATCH](#8150-xlatch)
- [X$LEGACY_TRANSACTIONS](#8151-xlegacy_transactions)
- [X$LFG](#8152-xlfg)
- [X$LIBRARY](#8153-xlibrary)
- [X$LOCK](#8154-xlock)
- [X$LOCK_MODE](#8155-xlock_mode)
- [X$LOCK_RECORD](#8156-xlock_record)
- [X$LOCK_TABLESPACE](#8157-xlock_tablespace)
- [X$LOCK_WAIT](#8158-xlock_wait)
- [X$LOG](#8159-xlog)
- [X$MEMALLOC](#8160-xmemalloc)
- [X$MEMBASE](#8161-xmembase)
- [X$MEMBASEMGR](#8162-xmembasemgr)
- [X$MEMGC_DELTHR](#8163-xmemgc_delthr)
- [X$MEMGC_L_AGER](#8164-xmemgc_l_ager)
- [X$MEMPOOL](#8165-xmempool)
- [X$MEMSTAT](#8166-xmemstat)
- [X$MEM_BTREE_HEADER](#8167-xmem_btree_header)
- [X$MEM_BTREE_NODEPOOL](#8168-xmem_btree_nodepool)
- [X$MEM_BTREE_STAT](#8169-xmem_btree_stat)
- [X$MEM_LOB_STATISTICS](#8170-xmem_lob_statistics)
- [X$MEM_RTREE_HEADER](#8171-xmem_rtree_header)
- [X$MEM_RTREE_NODEPOOL](#8172-xmem_rtree_nodepool)
- [X$MEM_RTREE_STAT](#8173-xmem_rtree_stat)
- [X$MEM_TABLESPACE_CHECKPOINT_PATHS](#8174-xmem_tablespace_checkpoint_paths)
- [X$MEM_TABLESPACE_DESC](#8175-xmem_tablespace_desc)
- [X$MEM_TABLESPACE_FREE_PAGE_LIST](#8176-xmem_tablespace_free_page_list)
- [X$MEM_TABLESPACE_STATUS_DESC](#8177-xmem_tablespace_status_desc)
- [X$MUTEX](#8178-xmutex)
- [X$NLS_TERRITORY](#8179-xnls_territory)
- [X$NUMASTAT](#8180-xnumastat)
- [X$OBSOLETE_BACKUP_INFO](#8181-xobsolete_backup_info)
- [X$PENDING_WAIT](#8182-xpending_wait)
- [X$PKGTEXT](#8183-xpkgtext)
- [X$PLANTEXT](#8184-xplantext)
- [X$PROCINFO](#8185-xprocinfo)
- [X$PROCTEXT](#8186-xproctext)
- [X$PROPERTY](#8187-xproperty)
- [X$RBHASH](#8188-xrbhash)
- [X$RECOVERY_FAIL_OBJ](#8189-xrecovery_fail_obj)
- [X$REPEXEC](#8190-xrepexec)
- [X$REPGAP](#8191-xrepgap)
- [X$REPLICATED_TRANS_GROUP](#8192-xreplicated_trans_group)
- [X$REPLICATED_TRANS_SLOT](#8193-xreplicated_trans_slot)
- [X$REPLOGBUFFER](#8194-xreplogbuffer)
- [X$REPOFFLINE_STATUS](#8195-xrepoffline_status)
- [X$REPRECEIVER](#8196-xrepreceiver)
- [X$REPRECEIVER_COLUMN](#8197-xrepreceiver_column)
- [X$REPRECEIVER_PARALLEL_APPLY](#8198-xrepreceiver_parallel_apply)
- [X$REPRECEIVER_STATISTICS](#8199-xrepreceiver_statistics)
- [X$REPRECEIVER_TRANSTBL](#81100-xrepreceiver_transtbl)
- [X$REPRECOVERY](#81101-xreprecovery)
- [X$REPSENDER](#81102-xrepsender)
- [X$REPSENDER_COLUMN](#81103-xrepsender_column)
- [X$REPSENDER_SENT_LOG_COUNT](#81104-xrepsender_sent_log_count)
- [X$REPSENDER_STATISTICS](#81105-xrepsender_statistics)
- [X$REPSENDER_TRANSTBL](#81106-xrepsender_transtbl)
- [X$REPSYNC](#81107-xrepsync)
- [X$RESERVED_WORDS](#81108-xreserved_words)
- [X$SBCB](#81109-xsbcb)
- [X$SBUFFER_FILE](#81110-xsbuffer_file)
- [X$SBUFFER_FLUSHER](#81111-xsbuffer_flusher)
- [X$SBUFFER_FLUSH_MGR](#81112-xsbuffer_flush_mgr)
- [X$SBUFFER_STAT](#81113-xsbuffer_stat)
- [X$SEGMENT](#81114-xsegment)
- [X$SEQ](#81115-xseq)
- [X$SERVICE_THREAD](#81116-xservice_thread)
- [X$SERVICE_THREAD_MGR](#81117-xservice_thread_mgr)
- [X$SESSION](#81118-xsession)
- [X$SESSIONMGR](#81119-xsessionmgr)
- [X$SESSION_EVENT](#81120-xsession_event)
- [X$SESSTAT](#81121-xsesstat)
- [X$SHARD_CONNECTION_INFO](#81122-xshard_connection_info)
- [X$SHARD_DATA_NODE_INFO](#81123-xshard_data_node_info)
- [X$SHARD_META_NODE_INFO](#81124-xshard_meta_node_info)
- [X$SHARD_NOTIFIER_TRANSACTION_INFO](#81125-xshard_notifier_transaction_info)
- [X$SNAPSHOT](#81126-xsnapshot)
- [X$SQLTEXT](#81127-xsqltext)
- [X$SQL_PLAN_CACHE](#81128-xsql_plan_cache)
- [X$SQL_PLAN_CACHE_PCO](#81129-xsql_plan_cache_pco)
- [X$SQL_PLAN_CACHE_SQLTEXT](#81130-xsql_plan_cache_sqltext)
- [X$STABLE_MEM_DATAFILES](#81131-xstable_mem_datafiles)
- [X$STATEMENT](#81132-xstatement)
- [X$STATNAME](#81133-xstatname)
- [X$SYSSTAT](#81134-xsysstat)
- [X$SYSTEM_CONFLICT_PAGE](#81135-xsystem_conflict_page)
- [X$SYSTEM_EVENT](#81136-xsystem_event)
- [X$TABLE](#81137-xtable)
- [X$TABLESPACES](#81138-xtablespaces)
- [X$TABLESPACES_HEADER](#81139-xtablespaces_header)
- [X$TABLE_INFO](#81140-xtable_info)
- [X$TEMPINFO](#81141-xtempinfo)
- [X$TEMPTABLE_STATS](#81142-xtemptable_stats)
- [X$TEMP_BTREE_HEADER](#81143-xtemp_btree_header)
- [X$TEMP_BTREE_STAT](#81144-xtemp_btree_stat)
- [X$TEMP_CATALOG](#81145-xtemp_catalog)
- [X$TEMP_TABLE_INFO](#81146-xtemp_table_info)
- [X$THREADS](#81147-xthreads)
- [X$TIME_SCN](#81148-xtime_scn)
- [X$TIME_ZONE_NAMES](#81149-xtime_zone_names)
- [X$TMS_TABLE_CACHE](#81150-xtms_table_cache)
- [X$TRACELOG](#81151-xtracelog)
- [X$TRANSACTIONS](#81152-xtransactions)
- [X$TRANSACTION_MANAGER](#81153-xtransaction_manager)
- [X$TSSEGS](#81154-xtssegs)
- [X$TXPENDING](#81155-xtxpending)
- [X$UDSEGS](#81156-xudsegs)
- [X$VERSION](#81157-xversion)
- [X$VOL_BTREE_HEADER](#81158-xvol_btree_header)
- [X$VOL_BTREE_STAT](#81159-xvol_btree_stat)
- [X$VOL_TABLESPACE_DESC](#81160-xvol_tablespace_desc)
- [X$VOL_TABLESPACE_FREE_PAGE_LIST](#81161-xvol_tablespace_free_page_list)
- [X$WAIT_CLASS_NAME](#81162-xwait_class_name)
- [X$WAIT_EVENT_NAME](#81163-xwait_event_name)
- [X$XID](#81164-xxid)
- [X$XLOGFILE_MANAGER](#81165-xxlogfile_manager)
- [X$XLOG_TRANSFER](#81166-xxlog_transfer)
- [X$ZOOKEEPER_DATA_INFO](#81167-xzookeeper_data_info)

[Back to section](README.md) · [Home](../README.md)
