[Back to section](README.md) · [Home](../README.md)

# Configuration

Reference for DBVM configuration parameters: files, environment variables,
server and client settings.


## Contents

- [1. Purpose and scope](#1-purpose-and-scope)
- [2. Configuration files](#2-configuration-files)
    - [2.1. File locations](#21-file-locations)
    - [2.2. Properties file format](#22-properties-file-format)
    - [2.3. Substitutions and paths](#23-substitutions-and-paths)
    - [2.4. When settings take effect](#24-when-settings-take-effect)
- [3. Environment variables](#3-environment-variables)
    - [3.1. Server environment variables](#31-server-environment-variables)
    - [3.2. Client environment variables](#32-client-environment-variables)
    - [3.3. Utility environment variables](#33-utility-environment-variables)
- [4. Server parameters](#4-server-parameters)
    - [4.1. General and fixed parameters](#41-general-and-fixed-parameters)
    - [4.2. Memory, processes, and threads](#42-memory-processes-and-threads)
    - [4.3. Storage, files, and tablespaces](#43-storage-files-and-tablespaces)
    - [4.4. Logs, buffers, and checkpoints](#44-logs-buffers-and-checkpoints)
    - [4.5. Transactions, locks, and sessions](#45-transactions-locks-and-sessions)
    - [4.6. Network, protocol, and connections](#46-network-protocol-and-connections)
    - [4.7. Replication and Database Link](#47-replication-and-database-link)
    - [4.8. SQL, optimizer, and plans](#48-sql-optimizer-and-plans)
    - [4.9. Security, auditing, and SSL/TLS](#49-security-auditing-and-ssltls)
    - [4.10. Diagnostics, tracing, and profiling](#410-diagnostics-tracing-and-profiling)
    - [4.11. Sharding](#411-sharding)
    - [4.12. Spatial data](#412-spatial-data)
- [5. Client parameters](#5-client-parameters)
    - [5.1. Connection parameters](#51-connection-parameters)
    - [5.2. Drivers and interfaces](#52-drivers-and-interfaces)
    - [5.3. Utilities and precompiler](#53-utilities-and-precompiler)
- [6. Managing configuration](#6-managing-configuration)
    - [6.1. Changing parameters](#61-changing-parameters)
    - [6.2. Verification and application](#62-verification-and-application)
    - [6.3. Backup and restore](#63-backup-and-restore)
    - [6.4. Common configuration errors](#64-common-configuration-errors)
- [Appendix A. Parameter reference](#appendix-a-parameter-reference)
    - [A.1. Types](#a1-types)
    - [A.2. Sets](#a2-sets)
    - [A.3. Parameters in alphabetical order](#a3-parameters-in-alphabetical-order)
    - [A.4. Set composition](#a4-set-composition)

## 1. Purpose and scope

This document describes DBVM server, client library, and utility settings:
where parameters are located, which values are valid, and when changes to them
take effect.

Parameters fall into two groups:

- fixed — set before the database is created; they cannot be changed later;
- changeable — set in the configuration file; some of them can be changed while
  the server is running.

## 2. Configuration files

### 2.1. File locations

| File | Purpose |
|---|---|
| `$ALTIBASE_HOME/conf/altibase.properties` | Main server parameters. |
| `$ALTIBASE_HOME/conf/altibase_cli.ini` | Client connection profiles; the template is `altibase_cli.ini.sample`. |
| `$ALTIBASE_HOME/conf/dblink.conf` | Database Link and altilinker settings; the template is `dblink.conf.sample`. |
| `$ALTIBASE_HOME/conf/aexport.properties` | aexport utility parameters; the template is `aexport.properties.sample`. |
| `$ALTIBASE_HOME/conf/gpkiapi.conf` | GPKI integration settings. |

The `conf` directory also contains the `altibase.properties.sample`, `.release`,
`.community`, `.org`, and `.shard` variants and templates. Their parameter sets
differ; the consolidated list is provided in Appendix A.3.

### 2.2. Properties file format

`altibase.properties` is a text file. Each setting uses the
`NAME = value` form:

```ini
# comment
PORT_NO = 20300
MEM_MAX_DB_SIZE = 2G
```

Parameter names are case-insensitive. Lines starting with `#` are comments,
and blank lines are ignored. Sizes can be specified as integers or with the
`K`, `M`, and `G` suffixes.

### 2.3. Substitutions and paths

In path parameters, `?` is replaced with `$ALTIBASE_HOME`. For example:

```ini
MEM_DB_DIR = ?/dbs
LOG_DIR = ?/logs
SERVER_MSGLOG_DIR = ?/trc
```

After substitution, these values point to directories inside the DBVM
installation directory. Substitution applies only to parameters whose type is
a path.

### 2.4. When settings take effect

The server reads `altibase.properties` at startup. Parameters that can be
changed while the server is running can be set with the `ALTER SYSTEM SET`
command; other changes take effect after a server restart. Client profiles and
environment variables are applied when a connection is established.

## 3. Environment variables

### 3.1. Server environment variables

| Variable | Purpose |
|---|---|
| `ALTIBASE_HOME` | DBVM installation directory; the `conf`, `dbs`, `logs`, and `trc` paths are derived from it. |

### 3.2. Client environment variables

| Variable | Purpose |
|---|---|
| `ALTIBASE_PORT_NO` | Default port when none is specified in the connection profile. |
| `ALTIBASE_SSL_PORT_NO` | SSL connection port. |
| `ALTIBASE_IB_PORT_NO` | InfiniBand connection port. |
| `ALTIBASE_NLS_USE` | Client character set. |
| `ALTIBASE_DATE_FORMAT` | Default date format. |
| `ALTIBASE_TIME_ZONE` | Session time zone. |
| `ALTIBASE_EDITOR` | Editor used by client utilities. |

### 3.3. Utility environment variables

| Variable | Purpose |
|---|---|
| `ISQL_CONNECTION` | iSQL connection protocol: `TCP`, `UNIX`, `IPC`, `IPCDA`, `SSL`, or `IB`. |
| `ISQL_BUFFER_SIZE` | iSQL input buffer size. |
| `ISQL_EDITOR` | Editor used by the iSQL `EDIT` command. |
| `ISQL_HIST_FILE` | iSQL command history file (when iSQL is built with readline). |
| `ISQL_STARTUP_CONNECT_RETRY_MAX` | Number of connection attempts at iSQL startup. |
| `ISQL_FILE_PERMISSION` | Permissions for files created by iSQL. |
| `ILO_DATEFORM` | Date format in iloader. |
| `AEXPORT_FILE_PERMISSION` | Permissions for files created by aexport. |

## 4. Server parameters

Server parameters are grouped by purpose. The tables list all parameters in each
group with their purpose, type, default value, range, and whether they can be
changed with `ALTER SYSTEM`. Parameter types are given in Appendix A.1. The
configuration sets are listed in table A.3.

### 4.1. General and fixed parameters

The `Fixed Properties` block in the shipped `altibase.properties` contains
`DB_NAME`, `MEM_DB_DIR`, `DEFAULT_DISK_DB_DIR`, `LOGANCHOR_DIR`, `LOG_DIR`,
`XLOGFILE_DIR`, `ARCHIVE_DIR`, `SERVER_MSGLOG_DIR`, `QUERY_PROF_LOG_DIR`, and
`UNIXDOMAIN_FILEPATH`. Most of them are set before the database is created and
cannot be changed later; `QUERY_PROF_LOG_DIR` can be reset with
`ALTER SYSTEM SET`. The table below lists both fixed and general parameters.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `ADMIN_MODE` | Administrator-only access mode. | `UInt` | 0 | 0…1 | yes |
| `ARCHIVE_DIR` | Archive log directory. | `String` | — | 0…1024 | no |
| `COERCE_HOST_VAR_IN_SELECT_LIST_TO_VARCHAR` | Coerce host variables in SELECT lists to VARCHAR. | `UInt` | 0 | 0…32000 | no |
| `DB_NAME` | Database name. | `String` | — | 0…127 | no |
| `DEFAULT_DATE_FORMAT` | Default date format. | `String` | `DD-MON-RRRR` | 0…1024 | no |
| `DEFAULT_DISK_DB_DIR` | Disk database file directory. | `String` | `?/dbs` | 0…1024 | no |
| `GROUP_CONCAT_PRECISION` | VARCHAR size returned by GROUP_CONCAT. | `UInt` | 4000 | 1…32000 | yes |
| `LOGANCHOR_DIR` | Log anchor directories. | `String` | — | 0…1024 | no |
| `LOG_DIR` | Log file directory. | `String` | — | 0…1024 | no |
| `MEM_DB_DIR` | Memory database file directories; multiple paths can be specified. | `String` | — | 0…1024 | no |
| `NLS_COMP` | NLS linguistic comparison mode. | `UInt` | 0 | 0…1 | no |
| `NLS_NCHAR_CONV_EXCP` | Raise an error on NCHAR conversion loss. | `UInt` | 0 | 0…1 | yes |
| `NLS_TERRITORY` | Territory for date, number, and currency formats. | `String` | `KOREA` | 0…1024 | yes |
| `NUMBER_CONVERSION_MODE` | Numeric type conversion mode. | `UInt` | 1 | 0…1 | no |
| `QUERY_PROF_LOG_DIR` | Query profiling directory. | `String` | `?/trc` | 0…1024 | yes |
| `SELECT_HEADER_DISPLAY` | Show table names in iSQL SELECT headers. | `UInt` | 1 | 0…1 | yes |
| `SERVER_MSGLOG_DIR` | Server message log directory. | `String` | `?/trc` | 0…1024 | no |
| `SYS_CONNECT_BY_PATH_PRECISION` | VARCHAR size returned by SYS_CONNECT_BY_PATH. | `UInt` | 4000 | 1…32000 | yes |
| `TYPE_NULL` | NULL handling mode for data types. | `UInt` | 0 | 0…1 | no |
| `UNIXDOMAIN_FILEPATH` | Unix domain socket path. | `String` | `?/trc/cm-unix` | 0…1024 | no |
| `XLOGFILE_DIR` | xlog file directory. | `String` | — | 0…1024 | no |

### 4.2. Memory, processes, and threads

This group defines memory area and cache sizes and thread settings. Memory area
and cache sizes are generally specified in bytes.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `BUFFER_AREA_SIZE` | Buffer area size. | `ULong` | 134217728 | 81920…18446744073709551615 | yes |
| `BUFFER_FLUSHER_CNT` | Number of buffer pool flusher threads. | `UInt` | 2 | 1…16 | no |
| `DEDICATED_THREAD_CHECK_INTERVAL` | Dedicated thread check interval. | `UInt` | 3600 | 0…4294967295 | no |
| `DEDICATED_THREAD_INIT_COUNT` | Initial number of dedicated threads. | `UInt` | 4 | 1…65535 | no |
| `DEDICATED_THREAD_MAX_COUNT` | Maximum number of dedicated threads. | `UInt` | 1000 | 1…65535 | no |
| `DEDICATED_THREAD_MODE` | Dedicated thread mode. | `UInt` | 0 | 0…1 | no |
| `EXECUTE_STMT_MEMORY_MAXIMUM` | Memory limit per executing statement. | `ULong` | 2147483648 | 1048576…18446744073709551615 | yes |
| `HASH_AREA_SIZE` | Hash area size. | `ULong` | 4194304 | 3145728…18446744073709551615 | yes |
| `JOB_SCHEDULER_ENABLE` | Enable the job scheduler. | `UInt` | 0 | 0…1 | yes |
| `JOB_THREAD_COUNT` | Number of job scheduler threads. | `UInt` | 0 | 0…128 | no |
| `JOB_THREAD_QUEUE_SIZE` | Job thread queue size. | `UInt` | 64 | 4…1024 | no |
| `LOB_CACHE_THRESHOLD` | LOB caching threshold. | `UInt` | 8192 | 0…524288 | yes |
| `LOB_OBJECT_BUFFER_SIZE` | LOB object buffer size. | `UInt` | 32000 | 32000…104857600 | no |
| `MEMORY_ALLOCATOR_AUTO_SHRINK` | Automatic memory allocator shrink. | `UInt` | 1 | 0…1 | no |
| `MEMORY_ALLOCATOR_DEFAULT_SPINLOCK_COUNT` | Default allocator spinlock count. | `SInt` | 1024 | -1…2147483647 | no |
| `MEMORY_ALLOCATOR_POOLSIZE` | Memory allocator pool size. | `ULong` | 16777216 | 262144…1073741824 | no |
| `MEMORY_ALLOCATOR_POOLSIZE_PRIVATE` | Private allocator pool size. | `ULong` | 262144 | 262144…1048576 | no |
| `MEMORY_ALLOCATOR_TYPE` | Memory allocator type. | `UInt` | 0 | 0…1 | no |
| `MEMORY_ALLOCATOR_USE_PRIVATE` | Use a private allocator pool. | `UInt` | 0 | 0…1 | no |
| `MEMORY_LOB_COLUMN_IN_ROW_SIZE` | Maximum in-row LOB size for memory tables. | `UInt` | 64 | 0…4000 | no |
| `MEMORY_VARIABLE_COLUMN_IN_ROW_SIZE` | Maximum in-row size of a variable column. | `UInt` | 32 | 0…4000 | no |
| `MEM_MAX_DB_SIZE` | Maximum memory database size. | `ULong` | 2147483648 | 2097152…18446744073709551615 | no |
| `MIN_TASK_COUNT_FOR_THREAD_LIVE` | Minimum clients to keep a service thread alive. | `UInt` | 1 | 1…1024 | yes |
| `PARALLEL_QUERY_QUEUE_SIZE` | Parallel query queue size. | `UInt` | 1024 | 4…1048576 | yes |
| `PARALLEL_QUERY_QUEUE_SLEEP_MAX` | Maximum parallel query queue sleep. | `UInt` | 500000 | 200…1000000 | yes |
| `PREPARE_STMT_MEMORY_MAXIMUM` | Memory limit per prepared statement. | `ULong` | 209715200 | 1048576…18446744073709551615 | yes |
| `QP_MEMORY_CHUNK_SIZE` | QP memory chunk size. | `ULong` | 65536 | 1024…18446744073709551615 | no |
| `REDUCE_TEMP_MEMORY_ENABLE` | Reduce temporary memory usage. | `UInt` | 0 | 0…1 | yes |
| `RESULT_CACHE_ENABLE` | Query result caching. | `UInt` | 0 | 0…1 | yes |
| `RESULT_CACHE_MEMORY_MAXIMUM` | Result cache memory limit. | `ULong` | 10485760 | 4096…18446744073709551615 | yes |
| `SERVICE_THREAD_INITIAL_LIFESPAN` | Initial service thread lifespan. | `UInt` | 6000 | 30…4294967295 | yes |
| `SORT_AREA_SIZE` | Sort area size. | `ULong` | 1048576 | 524288…18446744073709551615 | yes |
| `THREAD_CPU_AFFINITY` | Thread CPU affinity. | `UInt` | 0 | 0…1 | no |
| `THREAD_REUSE_ENABLE` | Thread reuse. | `UInt` | 1 | 0…1 | no |
| `TOTAL_WA_SIZE` | Memory limit for sort and hash operations. | `ULong` | 134217728 | 0…18446744073709551615 | yes |
| `__REDUCE_PARTITION_PREPARE_MEMORY` | Reduce partition prepare memory. | `UInt` | 1 | 0…3 | yes |
| `__USE_OLD_SORT` | Use the old sort implementation. | `UInt` | 0 | 0…1 | yes |

### 4.3. Storage, files, and tablespaces

This group controls file placement, extent and file sizes, and segment and
tablespace behavior.


Similar `*_TBS_EXTENT_SIZE`, `*_FILE_INIT_SIZE`, `*_FILE_MAX_SIZE`, and
`*_FILE_NEXT_SIZE` parameters are defined for `SYS_TEMP`, `SYS_UNDO`,
`USER_DATA`, and `USER_TEMP`.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `BULKIO_PAGE_COUNT_FOR_DIRECT_PATH_INSERT` | Bulk I/O page count for direct-path INSERT. | `UInt` | 128 | 128…12800 | yes |
| `DATABASE_IO_TYPE` | Database I/O type. | `UInt` | 0 | 0…1 | no |
| `DB_FILE_MULTIPAGE_READ_COUNT` | Pages per multipage database file read. | `UInt` | 8 | 1…128 | yes |
| `DEFAULT_MEM_DB_FILE_SIZE` | Default memory database file size. | `ULong` | 1073741824 | 4194304…18446744073709551615 | no |
| `DEFAULT_SEGMENT_MANAGEMENT_TYPE` | Segment management mode: manual or automatic. | `UInt` | 1 | 0…1 | no |
| `DEFAULT_SEGMENT_STORAGE_INITEXTENTS` | Default initial segment extents. | `UInt` | 1 | 1…4294967295 | no |
| `DEFAULT_SEGMENT_STORAGE_MAXEXTENTS` | Default maximum segment extents. | `UInt` | 4294967295 | 1…4294967295 | no |
| `DEFAULT_SEGMENT_STORAGE_MINEXTENTS` | Default minimum segment extents. | `UInt` | 1 | 1…4294967295 | no |
| `DEFAULT_SEGMENT_STORAGE_NEXTEXTENTS` | Default segment extent increment. | `UInt` | 1 | 1…4294967295 | no |
| `DIRECT_IO_ENABLED` | Direct I/O. | `UInt` | 1 | 0…1 | no |
| `DIRECT_PATH_BUFFER_PAGE_COUNT` | Direct-path INSERT buffer page count. | `UInt` | 1024 | 1024…4294967295 | yes |
| `DISK_INDEX_BUILD_MERGE_PAGE_COUNT` | Merge pages for disk index builds. | `UInt` | 128 | 2…4294967295 | yes |
| `DISK_INDEX_UNBALANCED_SPLIT_RATE` | Disk index unbalanced split rate. | `UInt` | 90 | 50…99 | yes |
| `DOUBLE_WRITE_DIRECTORY` | Double write buffer directory. | `String` | — | 0…1024 | no |
| `DOUBLE_WRITE_DIRECTORY_COUNT` | Number of double write directories. | `UInt` | 2 | 1…16 | no |
| `DRDB_FD_MAX_COUNT_PER_DATAFILE` | Maximum file descriptors per data file. | `UInt` | 8 | 1…1024 | yes |
| `EXPAND_CHUNK_PAGE_COUNT` | Number of pages added on expansion. | `UInt` | 128 | 64…4294967295 | no |
| `INDEX_REBUILD_AT_STARTUP` | Rebuild indexes at startup. | `UInt` | 1 | 0…1 | no |
| `MIN_PAGES_ON_DB_FREE_LIST` | Minimum pages on the database free list. | `UInt` | 16 | 1…4294967295 | no |
| `MIN_PAGES_ON_TABLE_FREE_LIST` | Minimum pages on the table free list. | `UInt` | 1 | 1…4294967295 | yes |
| `PCTFREE` | Reserved free space per table page. | `UInt` | 10 | 0…99 | no |
| `PCTUSED` | Page fill threshold for reinsertion. | `UInt` | 40 | 0…99 | no |
| `SYS_DATA_FILE_INIT_SIZE` | Initial size of the system data file. | `ULong` | 104857600 | 65536…34359738368 | no |
| `SYS_DATA_FILE_MAX_SIZE` | Maximum size of the system data file. | `ULong` | 2147483647 | 65536…34359738368 | no |
| `SYS_DATA_FILE_NEXT_SIZE` | System data file increment. | `ULong` | 1048576 | 65536…34359738368 | no |
| `SYS_DATA_TBS_EXTENT_SIZE` | Extent size of the system data tablespace. | `ULong` | 524288 | 40960…18446744073709551615 | no |
| `SYS_TEMP_FILE_INIT_SIZE` | Initial SYS_TEMP file size. | `ULong` | 104857600 | 65536…34359738368 | no |
| `SYS_TEMP_FILE_MAX_SIZE` | Maximum SYS_TEMP file size. | `ULong` | 2147483647 | 65536…34359738368 | no |
| `SYS_TEMP_FILE_NEXT_SIZE` | SYS_TEMP file growth size. | `ULong` | 1048576 | 65536…34359738368 | no |
| `SYS_TEMP_TBS_EXTENT_SIZE` | SYS_TEMP tablespace extent size. | `ULong` | 524288 | 40960…18446744073709551615 | no |
| `SYS_UNDO_FILE_INIT_SIZE` | Initial SYS_UNDO file size. | `ULong` | 104857600 | 262144…34359738368 | no |
| `SYS_UNDO_FILE_MAX_SIZE` | Maximum SYS_UNDO file size. | `ULong` | 2147483647 | 262144…34359738368 | no |
| `SYS_UNDO_FILE_NEXT_SIZE` | SYS_UNDO file growth size. | `ULong` | 1048576 | 65536…34359738368 | no |
| `SYS_UNDO_TBS_EXTENT_SIZE` | SYS_UNDO tablespace extent size. | `ULong` | 262144 | 40960…18446744073709551615 | no |
| `TEMP_PAGE_CHUNK_COUNT` | Number of temp pages per chunk. | `UInt` | 128 | 1…4294967295 | no |
| `USER_DATA_FILE_INIT_SIZE` | Initial USER_DATA file size. | `ULong` | 104857600 | 65536…34359738368 | no |
| `USER_DATA_FILE_MAX_SIZE` | Maximum USER_DATA file size. | `ULong` | 2147483647 | 65536…34359738368 | no |
| `USER_DATA_FILE_NEXT_SIZE` | USER_DATA file growth size. | `ULong` | 1048576 | 65536…34359738368 | no |
| `USER_DATA_TBS_EXTENT_SIZE` | USER_DATA tablespace extent size. | `ULong` | 524288 | 40960…18446744073709551615 | no |
| `USER_TEMP_FILE_INIT_SIZE` | Initial USER_TEMP file size. | `ULong` | 104857600 | 65536…34359738368 | no |
| `USER_TEMP_FILE_MAX_SIZE` | Maximum USER_TEMP file size. | `ULong` | 2147483647 | 65536…34359738368 | no |
| `USER_TEMP_FILE_NEXT_SIZE` | USER_TEMP file growth size. | `ULong` | 1048576 | 65536…34359738368 | no |
| `USER_TEMP_TBS_EXTENT_SIZE` | USER_TEMP tablespace extent size. | `ULong` | 524288 | 40960…18446744073709551615 | no |
| `VALIDATE_BUFFER` | Page buffer validation (org build). | `UInt` | 1 | 0…1 | no |

### 4.4. Logs, buffers, and checkpoints

This group defines log and buffer sizes, checkpoint frequency, and archiving
settings.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `ARCHIVE_FULL_ACTION` | Action when the archive log directory is full. | `UInt` | 0 | 0…1 | no |
| `ARCHIVE_THREAD_AUTOSTART` | Automatic archiver thread startup. | `UInt` | 1 | 0…1 | no |
| `CHECKPOINT_BULK_SYNC_PAGE_COUNT` | Pages per bulk synchronization. | `UInt` | 3200 | 0…4294967295 | yes |
| `CHECKPOINT_BULK_WRITE_PAGE_COUNT` | Pages per bulk write at a checkpoint. | `UInt` | 0 | 0…4294967295 | yes |
| `CHECKPOINT_BULK_WRITE_SLEEP_SEC` | Sleep after bulk dirty-page writes, seconds. | `UInt` | 0 | 0…2592000 | yes |
| `CHECKPOINT_BULK_WRITE_SLEEP_USEC` | Sleep after bulk dirty-page writes, microseconds. | `UInt` | 0 | 0…60000000 | yes |
| `CHECKPOINT_INTERVAL_IN_LOG` | Checkpoint interval in log records. | `UInt` | 100 | 1…4294967295 | yes |
| `CHECKPOINT_INTERVAL_IN_SEC` | Checkpoint interval in seconds. | `UInt` | 6000 | 3…2592000 | yes |
| `LOG_BUFFER_TYPE` | Log buffer type. | `UInt` | 0 | 0…1 | no |
| `LOG_FILE_SIZE` | Log file size. | `ULong` | 10485760 | 65536…18446744073709551615 | no |
| `LOG_IO_TYPE` | Log I/O method. | `UInt` | 1 | 0…1 | no |
| `MIN_LOG_RECORD_SIZE_FOR_COMPRESS` | Minimum log record size for compression. | `UInt` | 512 | 0…4294967295 | yes |
| `PREPARE_LOG_FILE_COUNT` | Number of pre-created log files. | `UInt` | 5 | 0…4294967295 | no |

### 4.5. Transactions, locks, and sessions

This group controls the transaction table, undo segments, locks, timeouts, and
session limits.


Timeouts are specified in seconds; a value of `0` usually disables the limit.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `AUTO_COMMIT` | Automatic transaction commit. | `UInt` | 1 | 0…1 | yes |
| `COMMIT_WRITE_WAIT_MODE` | Wait mode for the log write on commit. | `UInt` | 0 | 0…1 | yes |
| `DDL_LOCK_TIMEOUT` | DDL table lock wait timeout. | `SInt` | 0 | -1…65535 | yes |
| `DDL_MEM_USAGE_THRESHOLD` | Memory usage threshold for DDL. | `UInt` | 100 | 50…100 | yes |
| `DDL_TBS_USAGE_THRESHOLD` | Tablespace usage threshold for DDL. | `UInt` | 100 | 50…100 | yes |
| `DDL_TIMEOUT` | DDL execution timeout. | `UInt` | 0 | 0…4294967295 | yes |
| `FAST_UNLOCK_LOG_ALLOC_MUTEX` | Fast unlock of the log allocator mutex. | `UInt` | 0 | 0…1 | no |
| `FETCH_TIMEOUT` | Row fetch timeout. | `UInt` | 60 | 0…4294967295 | yes |
| `IDLE_TIMEOUT` | Idle session timeout. | `UInt` | 0 | 0…4294967295 | yes |
| `LOCK_ESCALATION_MEMORY_SIZE` | Memory threshold for lock escalation. | `UInt` | 104857600 | 0…1048576000 | yes |
| `MAX_STATEMENTS_PER_SESSION` | Maximum prepared statements per session. | `UInt` | 1024 | 1…65536 | yes |
| `QUERY_TIMEOUT` | Query execution timeout. | `UInt` | 600 | 0…4294967295 | yes |
| `SHUTDOWN_IMMEDIATE_TIMEOUT` | Rollback wait for IMMEDIATE shutdown. | `UInt` | 60 | 0…4294967295 | yes |
| `TABLE_LOCK_MODE` | Table lock mode. | `UInt` | 0 | 0…1 | no |
| `TRANSACTION_SEGMENT_COUNT` | Number of undo segments. | `UInt` | 256 | 1…900 | no |
| `TRANSACTION_TABLE_SIZE` | Number of slots in the transaction table. | `UInt` | 1024 | 16…16384 | no |
| `TRX_UPDATE_MAX_LOGSIZE` | Maximum log size per UPDATE transaction. | `ULong` | 10485760 | 0…18446744073709551615 | yes |
| `USER_LOCK_POOL_INIT_SIZE` | Initial user lock pool size. | `UInt` | 128 | 128…100000 | no |
| `USER_LOCK_REQUEST_CHECK_INTERVAL` | User lock request check interval. | `UInt` | 10000 | 10…999999 | yes |
| `USER_LOCK_REQUEST_LIMIT` | User lock request limit. | `UInt` | 10 | 0…10000 | yes |
| `USER_LOCK_REQUEST_TIMEOUT` | User lock request timeout. | `UInt` | 10 | 0…4294967295 | yes |
| `UTRANS_TIMEOUT` | Uncommitted transaction timeout. | `UInt` | 3600 | 0…4294967295 | yes |
| `VERSIONING_MIN_TIME` | Minimum row version retention time. | `ULong` | 0 | 0…100000 | yes |
| `XA_HEURISTIC_COMPLETE` | XA heuristic completion. | `UInt` | 0 | 0…2 | no |
| `XA_INDOUBT_TX_TIMEOUT` | In-doubt XA transaction timeout. | `UInt` | 60 | 0…4294967295 | no |

### 4.6. Network, protocol, and connections

This group defines ports, protocols, channel counts, disconnect detection, and
external procedure agent settings.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `CM_DISCONN_DETECT_TIME` | Disconnect detection interval. | `UInt` | 3 | 1…4294967295 | no |
| `EXTPROC_AGENT_CALL_RETRY_COUNT` | External procedure agent connection retries. | `UInt` | 1 | 1…10 | yes |
| `EXTPROC_AGENT_CONNECT_TIMEOUT` | External procedure agent connect timeout. | `UInt` | 60 | 5…4294967295 | no |
| `EXTPROC_AGENT_IDLE_TIMEOUT` | External procedure agent idle timeout. | `UInt` | 300 | 5…4294967295 | no |
| `EXTPROC_AGENT_SOCKET_FILEPATH` | External procedure agent socket path. | `String` | `?/trc/` | 0…1024 | no |
| `IB_ENABLE` | Enable InfiniBand connections. | `UInt` | 0 | 0…1 | no |
| `IPCDA_CHANNEL_COUNT` | Number of IPCDA channels. | `UInt` | 0 | 0…65535 | no |
| `IPCDA_FILEPATH` | IPC-DA file path. | `String` | `?/trc/cm-ipcda` | 0…1024 | no |
| `IPC_CHANNEL_COUNT` | Number of IPC channels. | `UInt` | 0 | 0…65535 | no |
| `IPC_FILEPATH` | IPC file path. | `String` | `?/trc/cm-ipc` | 0…1024 | no |
| `MAX_CLIENT` | Maximum number of client connections. | `UInt` | 1000 | 1…65535 | no |
| `MAX_LISTEN` | Incoming connection queue size. | `UInt` | 128 | 0…16384 | no |
| `NET_CONN_IP_STACK` | IP stack selection. | `UInt` | 0 | 0…2 | no |
| `PORT_NO` | TCP port for client connections. | `UInt` | 20300 | 1024…65535 | no |
| `TCP_ENABLE` | Enable TCP connections. | `UInt` | 1 | 0…1 | no |

### 4.7. Replication and Database Link

This group defines replication ports and timeouts, sender and receiver
settings, and Database Link and altilinker parameters.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `DBLINK_ALTILINKER_CONNECT_TIMEOUT` | altilinker connection timeout. | `UInt` | 100 | 0…4294967295 | no |
| `DBLINK_DATA_BUFFER_ALLOC_RATIO` | Database Link data buffer allocation ratio. | `UInt` | 50 | 0…100 | no |
| `DBLINK_DATA_BUFFER_BLOCK_COUNT` | Number of Database Link data buffer blocks. | `UInt` | 128 | 0…4294967295 | no |
| `DBLINK_DATA_BUFFER_BLOCK_SIZE` | Database Link data buffer block size. | `UInt` | 2 | 0…4294967295 | no |
| `DBLINK_ENABLE` | Enable Database Link. | `UInt` | 0 | 0…1 | no |
| `DBLINK_GLOBAL_TRANSACTION_LEVEL` | Database Link global transaction level. | `UInt` | 1 | 0…2 | yes |
| `DBLINK_REMOTE_STATEMENT_AUTOCOMMIT` | Autocommit for remote Database Link statements. | `UInt` | 0 | 0…1 | yes |
| `DBLINK_REMOTE_TABLE_BUFFER_SIZE` | Database Link remote table buffer size. | `UInt` | 50 | 1…4294967295 | yes |
| `GLOBAL_TRANSACTION_LEVEL` | Global transaction level. | `UInt` | 1 | 0…3 | yes |
| `REPLICATION_ACK_XLOG_COUNT` | Receiver ACK frequency by XLog count. | `UInt` | 100 | 0…4294967295 | yes |
| `REPLICATION_ALLOW_DUPLICATE_HOSTS` | Allow duplicate remote host addresses. | `SInt` | 0 | 0…1 | yes |
| `REPLICATION_BEFORE_IMAGE_LOG_ENABLE` | Log before images for replication. | `UInt` | 0 | 0…1 | yes |
| `REPLICATION_COMMIT_WRITE_WAIT_MODE` | Wait for XLog disk writes on commit. | `UInt` | 0 | 0…1 | yes |
| `REPLICATION_CONNECT_TIMEOUT` | Replication peer connection timeout. | `UInt` | 10 | 1…4294967295 | yes |
| `REPLICATION_DDL_ENABLE` | Allow DDL on replicated tables. | `UInt` | 0 | 0…1 | yes |
| `REPLICATION_DDL_ENABLE_LEVEL` | Replication DDL support level. | `UInt` | 0 | 0…2 | yes |
| `REPLICATION_FAILBACK_INCREMENTAL_SYNC` | Incremental sync on failback. | `UInt` | 1 | 0…1 | no |
| `REPLICATION_HBT_DETECT_HIGHWATER_MARK` | Heartbeat failure threshold. | `UInt` | 5 | 0…4294967295 | yes |
| `REPLICATION_HBT_DETECT_TIME` | Replication heartbeat interval. | `UInt` | 6 | 0…2592000 | yes |
| `REPLICATION_IB_LATENCY` | Replication InfiniBand latency. | `UInt` | 0 | 0…1 | no |
| `REPLICATION_IB_PORT_NO` | Replication InfiniBand port. | `UInt` | 0 | 0…65535 | no |
| `REPLICATION_INSERT_REPLACE` | Replace data on INSERT conflict. | `UInt` | 0 | 0…1 | yes |
| `REPLICATION_KEEP_ALIVE_CNT` | Replication keepalive count. | `UInt` | 600 | 0…4294967295 | no |
| `REPLICATION_LOCK_TIMEOUT` | Replication receiver lock timeout. | `UInt` | 5 | 0…3600 | yes |
| `REPLICATION_LOG_BUFFER_SIZE` | Replication log buffer size. | `UInt` | 0 | 0…4095 | no |
| `REPLICATION_MAX_LISTEN` | Maximum incoming replication connections. | `UInt` | 32 | 1…512 | no |
| `REPLICATION_MAX_LOGFILE` | Maximum log files retained for replication. | `SInt` | 0 | 0…65535 | yes |
| `REPLICATION_POOL_ELEMENT_COUNT` | Sender pool element count. | `UInt` | 10 | 1…1024 | yes |
| `REPLICATION_POOL_ELEMENT_SIZE` | Sender pool element size. | `UInt` | 256 | 128…65536 | yes |
| `REPLICATION_PORT_NO` | Replication port. | `UInt` | 0 | 0…65535 | no |
| `REPLICATION_PREFETCH_LOGFILE_COUNT` | Number of prefetched log files. | `UInt` | 3 | 0…1024 | yes |
| `REPLICATION_RECEIVE_TIMEOUT` | Replication data receive timeout. | `UInt` | 7200 | 1…4294967295 | yes |
| `REPLICATION_RECONNECT_MAX_COUNT` | Maximum reconnection attempts. | `UInt` | 0 | 0…4294967295 | yes |
| `REPLICATION_RECOVERY_MAX_LOGFILE` | Maximum log files for replication recovery. | `UInt` | 0 | 0…4294967295 | no |
| `REPLICATION_RECOVERY_MAX_TIME` | Maximum replication recovery time. | `UInt` | 4294967295 | 0…4294967295 | no |
| `REPLICATION_SENDER_COMPRESS_XLOG` | Compress sender XLog. | `SInt` | 0 | 0…1 | yes |
| `REPLICATION_SENDER_ENCRYPT_XLOG` | Encrypt sender XLog. | `SInt` | 0 | 0…1 | yes |
| `REPLICATION_SENDER_SLEEP_TIME` | Sender pause when no data is available. | `UInt` | 10000 | 0…4294967295 | yes |
| `REPLICATION_SENDER_SLEEP_TIMEOUT` | Sender retry sleep, seconds. | `UInt` | 60 | 0…2592000 | yes |
| `REPLICATION_SENDER_START_AFTER_GIVING_UP` | Sender behavior after giving up. | `UInt` | 1 | 0…1 | yes |
| `REPLICATION_SERVER_FAILBACK_MAX_TIME` | Maximum server failback time. | `UInt` | 4294967295 | 0…4294967295 | no |
| `REPLICATION_SERVICE_WAIT_MAX_LIMIT` | Maximum replication service wait. | `UInt` | 50000 | 0…4294967295 | no |
| `REPLICATION_SQL_APPLY_ENABLE` | Apply SQL on the replication target. | `UInt` | 0 | 0…1 | yes |
| `REPLICATION_SYNC_LOG` | Synchronous replication log write. | `UInt` | 0 | 0…1 | no |
| `REPLICATION_TIMESTAMP_RESOLUTION` | Conflict resolution by `TIMESTAMP` value. | `UInt` | 1 | 0…1 | yes |
| `REPLICATION_UPDATE_REPLACE` | Replace data on UPDATE conflict. | `UInt` | 0 | 0…1 | yes |
| `__REPLICATION_RECOVERY_REQUEST_TIMEOUT` | Replication recovery request timeout. | `UInt` | 5 | 0…10 | no |
| `__REPLICATION_TX_VICTIM_TIMEOUT` | Replication transaction victim timeout. | `UInt` | 10 | 0…3600 | yes |

### 4.8. SQL, optimizer, and plans

This group controls the optimizer, query rewriting, plan caches, parallel
execution, and PSM handling.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `ANALYZE_USAGE_MIN_ROWCOUNT` | Minimum row count for ANALYZE statistics. | `UInt` | 1000 | 1000…4294967295 | yes |
| `ARITHMETIC_OPERATION_MODE` | Arithmetic operation mode. | `UInt` | 1 | 0…3 | yes |
| `EXECUTION_PLAN_MEMORY_CHECK` | Execution plan memory check. | `UInt` | 0 | 0…1 | no |
| `EXECUTOR_FAST_SIMPLE_QUERY` | Fast execution of simple queries. | `UInt` | 2 | 0…2 | yes |
| `EXEC_DDL_DISABLE` | Disable DDL execution. | `UInt` | 0 | 0…1 | yes |
| `HASH_JOIN_MEM_TEMP_AUTO_BUCKET_COUNT_DISABLE` | Disable automatic hash join bucket count. | `UInt` | 0 | 0…1 | yes |
| `HASH_JOIN_MEM_TEMP_PARTITIONING_DISABLE` | Disable hash join temp partitioning. | `UInt` | 0 | 0…1 | yes |
| `NORMALFORM_MAXIMUM` | Predicate normalization limit. | `UInt` | 2048 | 0…4294967295 | yes |
| `OPTIMIZER_ANSI_JOIN_ORDERING` | ANSI join ordering. | `SInt` | 0 | 0…1 | yes |
| `OPTIMIZER_AUTO_STATS` | Automatic statistics collection level. | `UInt` | 0 | 0…10 | yes |
| `OPTIMIZER_DELAYED_EXECUTION` | Optimizer delayed execution. | `UInt` | 0 | 0…1 | yes |
| `OPTIMIZER_DISK_INDEX_COST_ADJ` | Disk index cost adjustment. | `SInt` | 100 | 1…10000 | yes |
| `OPTIMIZER_HASH_JOIN_COST_ADJ` | Hash join cost adjustment. | `UInt` | 100 | 1…10000 | yes |
| `OPTIMIZER_MODE` | Optimizer mode. | `UInt` | 0 | 0…1 | yes |
| `OPTIMIZER_PARTIAL_NORMALIZE` | Partial predicate normalization. | `SInt` | 0 | 0…1 | yes |
| `OPTIMIZER_PERFORMANCE_VIEW` | Optimizer performance view. | `UInt` | 1 | 0…1 | yes |
| `OPTIMIZER_REFINE_PREPARE_MEMORY` | Refine prepare memory. | `SInt` | 1 | 0…1 | yes |
| `OPTIMIZER_SUBQUERY_OPTIMIZE_METHOD` | Subquery optimization method. | `UInt` | 1 | 0…2 | yes |
| `OUTER_JOIN_OPERATOR_TRANSFORM_ENABLE` | Outer join operator transformation. | `UInt` | 1 | 0…1 | no |
| `PLAN_REBUILD_ENABLE` | Enable plan rebuild. | `UInt` | 0 | 0…1 | yes |
| `PSM_IGNORE_NO_DATA_FOUND_ERROR` | Ignore `NO_DATA_FOUND` in PSM. | `UInt` | 0 | 0…1 | yes |
| `QUERY_REWRITE_ENABLE` | Query rewriting. | `UInt` | 0 | 0…1 | yes |
| `QUERY_STACK_SIZE` | Query execution stack size. | `UInt` | 1024 | 8…65536 | yes |
| `RECURSION_LEVEL_MAXIMUM` | Maximum recursion depth. | `UInt` | 1000 | 1…4294967295 | yes |
| `SERIAL_EXECUTE_MODE` | Serial execution mode. | `UInt` | 1 | 0…1 | yes |
| `SQL_PLAN_CACHE_HOT_REGION_LRU_RATIO` | SQL plan cache hot-region LRU ratio. | `UInt` | 50 | 10…100 | yes |
| `SQL_PLAN_CACHE_PREPARED_EXECUTION_CONTEXT_CNT` | Prepared execution contexts per plan cache. | `UInt` | 1 | 0…1024 | yes |
| `SQL_PLAN_CACHE_SIZE` | Plan cache size. | `ULong` | 67108864 | 0…18446744073709551615 | yes |
| `STATEMENT_LIST_PARTIAL_SCAN_COUNT` | Statement list partial scan count. | `UInt` | 0 | 0…4294967295 | yes |
| `TOP_RESULT_CACHE_MODE` | Top result cache mode. | `UInt` | 0 | 0…3 | yes |
| `__AUTONOMOUS_TRANSACTION_PRAGMA_DISABLE` | Disable autonomous transaction pragma. | `UInt` | 0 | 0…1 | no |
| `__BIND_PARAM_DEFAULT_PRECISION` | Default bind parameter precision. | `UInt` | 32000 | 1…32000 | yes |
| `__FORCE_AUTONOMOUS_TRANSACTION_PRAGMA` | Force autonomous transaction pragma. | `UInt` | 0 | 0…1 | yes |
| `__FORCE_COMPRESSION_COLUMN` | Force column compression. | `SInt` | 0 | 0…1 | yes |
| `__FORCE_PARALLEL_DEGREE` | Force parallel degree. | `UInt` | 1 | 1…65535 | yes |
| `__FORCE_SUBQUERY_CACHE_DISABLE` | Force disable subquery cache. | `UInt` | 0 | 0…1 | yes |
| `__INTERMEDIATE_TUPLE_LOB_OBJECT_LIMIT` | Intermediate tuple LOB object limit. | `UInt` | 33554432 | 33554432…1073741824 | yes |
| `__LEFT_OUTER_SKIP_RIGHT_ENABLE` | Skip right table in LEFT OUTER JOIN. | `UInt` | 1 | 0…1 | yes |
| `__LIKE_OP_USE_OLD_MODULE` | Use the old LIKE module. | `UInt` | 0 | 0…1 | no |
| `__MAX_SET_OP_RECURSION_DEPTH` | Maximum set operation recursion depth. | `SInt` | 1024 | 128…16384 | yes |
| `__OPTIMIZER_AVG_TRANSFORM_ENABLE` | Enable AVG transformation. | `UInt` | 1 | 0…1 | yes |
| `__OPTIMIZER_CONSTANT_FILTER_SUBSUMPTION` | Constant filter subsumption. | `UInt` | 1 | 0…1 | yes |
| `__OPTIMIZER_DEFAULT_TEMP_TBS_TYPE` | Default temporary tablespace type. | `UInt` | 0 | 0…2 | yes |
| `__OPTIMIZER_DNF_DISABLE` | Disable DNF normalization. | `UInt` | 0 | 0…1 | yes |
| `__OPTIMIZER_ELIMINATE_COMMON_SUBEXPRESSION` | Eliminate common subexpressions. | `UInt` | 1 | 0…2 | yes |
| `__OPTIMIZER_FIXED_GROUP_MEMORY_TEMP` | Fixed group memory for temp. | `UInt` | 0 | 0…1 | yes |
| `__OPTIMIZER_LIKE_INDEX_SCAN_WITH_OUTER_COLUMN_DISABLE` | Disable LIKE index scan with outer column. | `UInt` | 0 | 0…1 | yes |
| `__OPTIMIZER_LIST_TRANSFORMATION` | Optimizer list transformation. | `UInt` | 1 | 0…1 | yes |
| `__OPTIMIZER_ORDER_BY_ELIMINATION_ENABLE` | Enable ORDER BY elimination. | `UInt` | 3 | 0…3 | yes |
| `__OPTIMIZER_SEMI_JOIN_TRANSITIVITY_DISABLE` | Disable semi-join transitivity. | `UInt` | 1 | 0…1 | no |
| `__OPTIMIZER_SIMPLE_VIEW_MERGING_DISABLE` | Disable simple view merging. | `UInt` | 0 | 0…1 | yes |
| `__OPTIMIZER_TARGET_SUBQUERY_REMOVAL_DISABLE` | Disable target subquery removal. | `UInt` | 0 | 0…1 | yes |
| `__OPTIMIZER_TARGET_SUBQUERY_UNNEST_DISABLE` | Disable target subquery unnesting. | `UInt` | 0 | 0…1 | yes |
| `__OPTIMIZER_TRANSITIVITY_DISABLE` | Disable predicate transitivity. | `UInt` | 0 | 0…1 | no |
| `__OPTIMIZER_UNNEST_COMPATIBILITY` | Subquery unnesting compatibility. | `UInt` | 0 | 0…3 | yes |
| `__PSM_STATEMENT_LIST_COUNT` | PSM statement list count. | `UInt` | 128 | 0…4096 | yes |
| `__PSM_STATEMENT_POOL_COUNT` | PSM statement pool count. | `UInt` | 128 | 32…4096 | yes |
| `__QUERY_EXECUTION_CACHE_BUCKET_COUNT` | Query execution cache bucket count. | `UInt` | 61 | 0…512 | yes |
| `__QUERY_EXECUTION_CACHE_MAX_COUNT` | Query execution cache maximum count. | `UInt` | 65536 | 0…65536 | yes |
| `__QUERY_EXECUTION_CACHE_MAX_SIZE` | Query execution cache maximum size. | `UInt` | 65536 | 0…10485760 | yes |

### 4.9. Security, auditing, and SSL/TLS

This group defines auditing, password verification, SSL/TLS, and remote
administration settings.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `AUDIT_BUFFER_FLUSH_SIZE` | Audit buffer flush threshold. | `UInt` | 32768 | 512…4294967295 | yes |
| `AUDIT_BUFFER_FULL_SKIP` | Skip writes when the audit buffer is full. | `UInt` | 1 | 0…1 | yes |
| `AUDIT_BUFFER_SIZE` | Audit buffer size. | `UInt` | 1048576 | 32768…4294967295 | yes |
| `AUDIT_FILE_SIZE` | Maximum audit file size. | `UInt` | 104857600 | 0…4294967295 | yes |
| `AUDIT_LOG_DIR` | Audit log directory. | `String` | `?/trc` | 0…1024 | yes |
| `CASE_SENSITIVE_PASSWORD` | Case-sensitive passwords. | `UInt` | 0 | 0…1 | yes |
| `REMOTE_SYSDBA_ENABLE` | Enable remote SYSDBA login. | `UInt` | 1 | 0…1 | yes |
| `SSL_ENABLE` | Enable SSL/TLS connections. | `UInt` | 0 | 0…1 | no |

### 4.10. Diagnostics, tracing, and profiling

This group controls message logs, query profiling, diagnostic counters, and SNMP
monitoring.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `JOB_MSGLOG_FLAG` | Job scheduler message output. | `UInt` | 1 | 0…4294967295 | yes |
| `LB_MSGLOG_FLAG` | Load balancer message log flag. | `UInt` | 1 | 0…4294967295 | yes |
| `NETWORK_ERROR_LOG` | Network error logging. | `UInt` | 1 | 0…1 | yes |
| `QP_MSGLOG_FLAG` | QP subsystem message output. | `UInt` | 2 | 0…4294967295 | yes |
| `SHOW_MUTEX_LEAK_LIST` | Show the mutex leak list. | `UInt` | 1 | 0…1 | yes |
| `SNMP_ALARM_FETCH_TIMEOUT` | SNMP fetch timeout alarm. | `UInt` | 1 | 0…1 | no |
| `SNMP_ALARM_QUERY_TIMEOUT` | SNMP query timeout alarm. | `UInt` | 1 | 0…1 | no |
| `SNMP_ALARM_SESSION_FAILURE_COUNT` | SNMP session failure alarm. | `UInt` | 3 | 0…4294967295 | no |
| `SNMP_ALARM_UTRANS_TIMEOUT` | SNMP U-transaction timeout alarm. | `UInt` | 1 | 0…1 | no |
| `SNMP_ENABLE` | Enable the SNMP agent. | `UInt` | 0 | 0…1 | no |
| `SNMP_MSGLOG_FLAG` | SNMP message log flag. | `UInt` | 3 | 0…4294967295 | yes |
| `SNMP_PORT_NO` | SNMP agent port. | `UInt` | 20400 | 1024…65535 | no |
| `SNMP_RECV_TIMEOUT` | SNMP receive timeout. | `UInt` | 1000 | 1…4294967295 | no |
| `SNMP_SEND_TIMEOUT` | SNMP send timeout. | `UInt` | 100 | 1…4294967295 | no |
| `SNMP_TRAP_PORT_NO` | SNMP trap port. | `UInt` | 20500 | 1024…65535 | no |
| `SQL_ERROR_INFO_SIZE` | SQL error diagnostic information size. | `UInt` | 10240 | 1024…10485760 | yes |
| `TIMED_STATISTICS` | Timed statistics collection. | `UInt` | 0 | 0…1 | yes |
| `__SHOW_ERROR_STACK` | Show error stack. | `UInt` | 0 | 0…1 | yes |

### 4.11. Sharding

This group defines sharding, internal replication, in-doubt transaction
handling, and Zookeeper interaction settings.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `INDOUBT_FETCH_METHOD` | In-doubt transaction handling: skip or error. | `UInt` | 1 | 0…1 | yes |
| `INDOUBT_FETCH_TIMEOUT` | In-doubt transaction handling timeout. | `UInt` | 10 | 0…86400 | yes |
| `SHARD_DDL_LOCK_TIMEOUT` | Shard DDL lock timeout. | `UInt` | 3 | 0…65535 | yes |
| `SHARD_DDL_LOCK_TRY_COUNT` | Number of DDL lock acquisition attempts. | `UInt` | 200 | 1…4294967295 | yes |
| `SHARD_ENABLE` | Enable sharding. | `UInt` | 0 | 0…1 | no |
| `SHARD_INTERNAL_REPLICATION_PARALLEL_COUNT` | Internal replication parallelism. | `UInt` | 1 | 1…512 | yes |
| `SHARD_STATEMENT_RETRY` | Statement retry count. | `UInt` | 1 | 0…65535 | yes |
| `SHARED_TRANS_HASH_BUCKET_COUNT` | Number of shared transaction hash buckets. | `UInt` | 1024 | 16…16384 | no |
| `ZOOKEEPER_LOCK_WAIT_TIMEOUT` | Zookeeper lock wait timeout. | `UInt` | 3600 | 10…36000 | yes |
| `__SHARD_ZOOKEEPER_TEST` | Sharding Zookeeper test mode. | `UInt` | 1 | 0…1 | no |

### 4.12. Spatial data

This group defines geometry validation, clipping tolerance, and the spatial
object buffer size.

| Parameter | Purpose | Type | Default | Range | ALTER SYSTEM |
|---|---|---|---|---|---|
| `ST_CLIP_TOLERANCE` | Geometry clipping tolerance. | `UInt` | 3 | 0…8 | yes |
| `ST_GEOMETRY_VALIDATION_ENABLE` | Enable geometry validation. | `UInt` | 1 | 0…1 | yes |
| `ST_OBJECT_BUFFER_SIZE` | Spatial object buffer size. | `UInt` | 32000 | 32000…104857600 | yes |
| `ST_USE_CLIPPER_LIBRARY` | Use the Clipper library. | `UInt` | 0 | 0…1 | no |

## 5. Client parameters

### 5.1. Connection parameters

Client profiles are stored in `altibase_cli.ini`. A profile describes one data
source:

| Parameter | Purpose |
|---|---|
| `Server` | Server name or address. |
| `Port` | Server port. |
| `User` | User name. |
| `Password` | Password. |
| `DatabaseName` | Database name. |
| `AlternateServers` | List of alternate servers. |
| `LoadBalance` | Connection load balancing across servers. |
| `ConnectionRetryCount` | Number of connection attempts. |
| `ConnectionRetryDelay` | Delay between attempts. |
| `SessionFailover` | Session failover. |

### 5.2. Drivers and interfaces

JDBC, ODBC, CLI, and C Interface use the client profiles and environment
variables described above. Interface-specific details are provided in the
[Drivers](drivers/README.md) section.

### 5.3. Utilities and precompiler

aexport reads `aexport.properties`, Database Link reads `dblink.conf`, and the
APRE precompiler uses client environment variables and compilation parameters.
Utility parameters are described in the [Utilities](utilities/README.md)
section.

## 6. Managing configuration

### 6.1. Changing parameters

Server parameters are changed in `altibase.properties`. Fixed parameters are
set before the database is created. Parameters that support online changes (the
"ALTER SYSTEM" column in table A.3) are changed with the `ALTER SYSTEM SET`
command; this requires a user with the appropriate privileges.

### 6.2. Verification and application

After changing the file, verify the parameter value and the startup logs. If
the parameter cannot be changed while the server is running, restart it. For
client settings, re-establish the connection.

### 6.3. Backup and restore

Before changing anything, save copies of `altibase.properties` and the client
configuration files. To restore, put the files back before starting the server
or before establishing a client connection.

### 6.4. Common configuration errors

| Error | Cause | Action |
|---|---|---|
| Parameter not found | The parameter name is misspelled. | Check the name in table A.3. |
| Value rejected | The value is outside the valid range or has the wrong type. | Check the parameter type and range. |
| Directory unavailable | The path is wrong or permissions are insufficient. | Check the path and access permissions. |
| Change not applied | The parameter is fixed or requires a restart. | Restart the server or change the parameter before creating the database. |

## Appendix A. Parameter reference

### A.1. Types

Table A.3 lists each parameter name, its type, default value, valid range,
and the configuration sets where it appears.

Types:

- `UInt` — 32-bit unsigned integer;
- `ULong` — 64-bit unsigned integer;
- `SInt` — 32-bit signed integer;
- `SLong` — 64-bit signed integer;
- `String` — string; its bounds specify the allowed length.

### A.2. Sets

Set designations:

- `base` — `altibase.properties`;
- `community` — `altibase.properties.community`;
- `org` — `altibase.properties.org`;
- `release` — `altibase.properties.release`;
- `sample` — `altibase.properties.sample`;
- `shard` — `altibase.properties.shard`.

### A.3. Parameters in alphabetical order

Defaults and bounds are given in the parameter's own units. A dash in the
"Default" column means an empty string.

The "ALTER SYSTEM" column shows whether the parameter can be changed while the
server is running. A "no" means the parameter is changed in the file and takes
effect after a server restart, where applicable.

| Parameter | Type | Default | Range | ALTER SYSTEM | Sets |
|---|---|---|---|---|---|
| `ADMIN_MODE` | `UInt` | 0 | 0…1 | yes | all |
| `ANALYZE_USAGE_MIN_ROWCOUNT` | `UInt` | 1000 | 1000…4294967295 | yes | org |
| `ARCHIVE_DIR` | `String` | — | 0…1024 | no | all |
| `ARCHIVE_FULL_ACTION` | `UInt` | 0 | 0…1 | no | all |
| `ARCHIVE_THREAD_AUTOSTART` | `UInt` | 1 | 0…1 | no | base, community, release, sample, shard |
| `ARITHMETIC_OPERATION_MODE` | `UInt` | 1 | 0…3 | yes | org |
| `AUDIT_BUFFER_FLUSH_SIZE` | `UInt` | 32768 | 512…4294967295 | yes | org |
| `AUDIT_BUFFER_FULL_SKIP` | `UInt` | 1 | 0…1 | yes | org |
| `AUDIT_BUFFER_SIZE` | `UInt` | 1048576 | 32768…4294967295 | yes | org |
| `AUDIT_FILE_SIZE` | `UInt` | 104857600 | 0…4294967295 | yes | all |
| `AUDIT_LOG_DIR` | `String` | `?/trc` | 0…1024 | yes | all |
| `AUTO_COMMIT` | `UInt` | 1 | 0…1 | yes | all |
| `BUFFER_AREA_SIZE` | `ULong` | 134217728 | 81920…18446744073709551615 | yes | all |
| `BUFFER_FLUSHER_CNT` | `UInt` | 2 | 1…16 | no | all |
| `BULKIO_PAGE_COUNT_FOR_DIRECT_PATH_INSERT` | `UInt` | 128 | 128…12800 | yes | all |
| `CASE_SENSITIVE_PASSWORD` | `UInt` | 0 | 0…1 | yes | all |
| `CHECKPOINT_BULK_SYNC_PAGE_COUNT` | `UInt` | 3200 | 0…4294967295 | yes | all |
| `CHECKPOINT_BULK_WRITE_PAGE_COUNT` | `UInt` | 0 | 0…4294967295 | yes | all |
| `CHECKPOINT_BULK_WRITE_SLEEP_SEC` | `UInt` | 0 | 0…2592000 | yes | all |
| `CHECKPOINT_BULK_WRITE_SLEEP_USEC` | `UInt` | 0 | 0…60000000 | yes | all |
| `CHECKPOINT_INTERVAL_IN_LOG` | `UInt` | 100 | 1…4294967295 | yes | all |
| `CHECKPOINT_INTERVAL_IN_SEC` | `UInt` | 6000 | 3…2592000 | yes | all |
| `CM_DISCONN_DETECT_TIME` | `UInt` | 3 | 1…4294967295 | no | all |
| `COERCE_HOST_VAR_IN_SELECT_LIST_TO_VARCHAR` | `UInt` | 0 | 0…32000 | no | all |
| `COMMIT_WRITE_WAIT_MODE` | `UInt` | 0 | 0…1 | yes | base, community, release, sample, shard |
| `DATABASE_IO_TYPE` | `UInt` | 0 | 0…1 | no | all |
| `DBLINK_ALTILINKER_CONNECT_TIMEOUT` | `UInt` | 100 | 0…4294967295 | no | all |
| `DBLINK_DATA_BUFFER_ALLOC_RATIO` | `UInt` | 50 | 0…100 | no | all |
| `DBLINK_DATA_BUFFER_BLOCK_COUNT` | `UInt` | 128 | 0…4294967295 | no | all |
| `DBLINK_DATA_BUFFER_BLOCK_SIZE` | `UInt` | 2 | 0…4294967295 | no | all |
| `DBLINK_ENABLE` | `UInt` | 0 | 0…1 | no | all |
| `DBLINK_GLOBAL_TRANSACTION_LEVEL` | `UInt` | 1 | 0…2 | yes | all |
| `DBLINK_REMOTE_STATEMENT_AUTOCOMMIT` | `UInt` | 0 | 0…1 | yes | all |
| `DBLINK_REMOTE_TABLE_BUFFER_SIZE` | `UInt` | 50 | 1…4294967295 | yes | all |
| `DB_FILE_MULTIPAGE_READ_COUNT` | `UInt` | 8 | 1…128 | yes | all |
| `DB_NAME` | `String` | — | 0…127 | no | all |
| `DDL_LOCK_TIMEOUT` | `SInt` | 0 | -1…65535 | yes | all |
| `DDL_MEM_USAGE_THRESHOLD` | `UInt` | 100 | 50…100 | yes | org |
| `DDL_TBS_USAGE_THRESHOLD` | `UInt` | 100 | 50…100 | yes | org |
| `DDL_TIMEOUT` | `UInt` | 0 | 0…4294967295 | yes | base, community, release, sample, shard |
| `DEDICATED_THREAD_CHECK_INTERVAL` | `UInt` | 3600 | 0…4294967295 | no | all |
| `DEDICATED_THREAD_INIT_COUNT` | `UInt` | 4 | 1…65535 | no | all |
| `DEDICATED_THREAD_MAX_COUNT` | `UInt` | 1000 | 1…65535 | no | all |
| `DEDICATED_THREAD_MODE` | `UInt` | 0 | 0…1 | no | all |
| `DEFAULT_DATE_FORMAT` | `String` | `DD-MON-RRRR` | 0…1024 | no | all |
| `DEFAULT_DISK_DB_DIR` | `String` | `?/dbs` | 0…1024 | no | all |
| `DEFAULT_MEM_DB_FILE_SIZE` | `ULong` | 1073741824 | 4194304…18446744073709551615 | no | base, community, release, sample, shard |
| `DEFAULT_SEGMENT_MANAGEMENT_TYPE` | `UInt` | 1 | 0…1 | no | all |
| `DEFAULT_SEGMENT_STORAGE_INITEXTENTS` | `UInt` | 1 | 1…4294967295 | no | base, community, release, sample, shard |
| `DEFAULT_SEGMENT_STORAGE_MAXEXTENTS` | `UInt` | 4294967295 | 1…4294967295 | no | base, community, release, sample, shard |
| `DEFAULT_SEGMENT_STORAGE_MINEXTENTS` | `UInt` | 1 | 1…4294967295 | no | base, community, release, sample, shard |
| `DEFAULT_SEGMENT_STORAGE_NEXTEXTENTS` | `UInt` | 1 | 1…4294967295 | no | base, community, release, sample, shard |
| `DIRECT_IO_ENABLED` | `UInt` | 1 | 0…1 | no | all |
| `DIRECT_PATH_BUFFER_PAGE_COUNT` | `UInt` | 1024 | 1024…4294967295 | yes | all |
| `DISK_INDEX_BUILD_MERGE_PAGE_COUNT` | `UInt` | 128 | 2…4294967295 | yes | all |
| `DISK_INDEX_UNBALANCED_SPLIT_RATE` | `UInt` | 90 | 50…99 | yes | all |
| `DOUBLE_WRITE_DIRECTORY` | `String` | — | 0…1024 | no | all |
| `DOUBLE_WRITE_DIRECTORY_COUNT` | `UInt` | 2 | 1…16 | no | all |
| `DRDB_FD_MAX_COUNT_PER_DATAFILE` | `UInt` | 8 | 1…1024 | yes | all |
| `EXECUTE_STMT_MEMORY_MAXIMUM` | `ULong` | 2147483648 | 1048576…18446744073709551615 | yes | all |
| `EXECUTION_PLAN_MEMORY_CHECK` | `UInt` | 0 | 0…1 | no | org |
| `EXECUTOR_FAST_SIMPLE_QUERY` | `UInt` | 2 | 0…2 | yes | all |
| `EXEC_DDL_DISABLE` | `UInt` | 0 | 0…1 | yes | all |
| `EXPAND_CHUNK_PAGE_COUNT` | `UInt` | 128 | 64…4294967295 | no | all |
| `EXTPROC_AGENT_CALL_RETRY_COUNT` | `UInt` | 1 | 1…10 | yes | all |
| `EXTPROC_AGENT_CONNECT_TIMEOUT` | `UInt` | 60 | 5…4294967295 | no | all |
| `EXTPROC_AGENT_IDLE_TIMEOUT` | `UInt` | 300 | 5…4294967295 | no | all |
| `EXTPROC_AGENT_SOCKET_FILEPATH` | `String` | `?/trc/` | 0…1024 | no | base, org, release, sample, shard |
| `FAST_UNLOCK_LOG_ALLOC_MUTEX` | `UInt` | 0 | 0…1 | no | org |
| `FETCH_TIMEOUT` | `UInt` | 60 | 0…4294967295 | yes | base, community, release, sample, shard |
| `GLOBAL_TRANSACTION_LEVEL` | `UInt` | 1 | 0…3 | yes | all |
| `GROUP_CONCAT_PRECISION` | `UInt` | 4000 | 1…32000 | yes | org |
| `HASH_AREA_SIZE` | `ULong` | 4194304 | 3145728…18446744073709551615 | yes | all |
| `HASH_JOIN_MEM_TEMP_AUTO_BUCKET_COUNT_DISABLE` | `UInt` | 0 | 0…1 | yes | org |
| `HASH_JOIN_MEM_TEMP_PARTITIONING_DISABLE` | `UInt` | 0 | 0…1 | yes | org |
| `IB_ENABLE` | `UInt` | 0 | 0…1 | no | all |
| `IDLE_TIMEOUT` | `UInt` | 0 | 0…4294967295 | yes | base, community, release, sample, shard |
| `INDEX_REBUILD_AT_STARTUP` | `UInt` | 1 | 0…1 | no | org |
| `INDOUBT_FETCH_METHOD` | `UInt` | 1 | 0…1 | yes | all |
| `INDOUBT_FETCH_TIMEOUT` | `UInt` | 10 | 0…86400 | yes | all |
| `IPCDA_CHANNEL_COUNT` | `UInt` | 0 | 0…65535 | no | all |
| `IPCDA_FILEPATH` | `String` | `?/trc/cm-ipcda` | 0…1024 | no | all |
| `IPC_CHANNEL_COUNT` | `UInt` | 0 | 0…65535 | no | all |
| `IPC_FILEPATH` | `String` | `?/trc/cm-ipc` | 0…1024 | no | all |
| `JOB_MSGLOG_FLAG` | `UInt` | 1 | 0…4294967295 | yes | base, community, org, release, sample |
| `JOB_SCHEDULER_ENABLE` | `UInt` | 0 | 0…1 | yes | all |
| `JOB_THREAD_COUNT` | `UInt` | 0 | 0…128 | no | all |
| `JOB_THREAD_QUEUE_SIZE` | `UInt` | 64 | 4…1024 | no | all |
| `LB_MSGLOG_FLAG` | `UInt` | 1 | 0…4294967295 | yes | all |
| `LOB_CACHE_THRESHOLD` | `UInt` | 8192 | 0…524288 | yes | all |
| `LOB_OBJECT_BUFFER_SIZE` | `UInt` | 32000 | 32000…104857600 | no | all |
| `LOCK_ESCALATION_MEMORY_SIZE` | `UInt` | 104857600 | 0…1048576000 | yes | all |
| `LOGANCHOR_DIR` | `String` | — | 0…1024 | no | all |
| `LOG_BUFFER_TYPE` | `UInt` | 0 | 0…1 | no | base, community, release, sample, shard |
| `LOG_DIR` | `String` | — | 0…1024 | no | all |
| `LOG_FILE_SIZE` | `ULong` | 10485760 | 65536…18446744073709551615 | no | all |
| `LOG_IO_TYPE` | `UInt` | 1 | 0…1 | no | all |
| `MAX_CLIENT` | `UInt` | 1000 | 1…65535 | no | all |
| `MAX_LISTEN` | `UInt` | 128 | 0…16384 | no | all |
| `MAX_STATEMENTS_PER_SESSION` | `UInt` | 1024 | 1…65536 | yes | all |
| `MEMORY_ALLOCATOR_AUTO_SHRINK` | `UInt` | 1 | 0…1 | no | org |
| `MEMORY_ALLOCATOR_DEFAULT_SPINLOCK_COUNT` | `SInt` | 1024 | -1…2147483647 | no | org |
| `MEMORY_ALLOCATOR_POOLSIZE` | `ULong` | 16777216 | 262144…1073741824 | no | org |
| `MEMORY_ALLOCATOR_POOLSIZE_PRIVATE` | `ULong` | 262144 | 262144…1048576 | no | org |
| `MEMORY_ALLOCATOR_TYPE` | `UInt` | 0 | 0…1 | no | org |
| `MEMORY_ALLOCATOR_USE_PRIVATE` | `UInt` | 0 | 0…1 | no | org |
| `MEMORY_LOB_COLUMN_IN_ROW_SIZE` | `UInt` | 64 | 0…4000 | no | all |
| `MEMORY_VARIABLE_COLUMN_IN_ROW_SIZE` | `UInt` | 32 | 0…4000 | no | all |
| `MEM_DB_DIR` | `String` | — | 0…1024 | no | all |
| `MEM_MAX_DB_SIZE` | `ULong` | 2147483648 | 2097152…18446744073709551615 | no | base, release, sample, shard |
| `MIN_LOG_RECORD_SIZE_FOR_COMPRESS` | `UInt` | 512 | 0…4294967295 | yes | all |
| `MIN_PAGES_ON_DB_FREE_LIST` | `UInt` | 16 | 1…4294967295 | no | all |
| `MIN_PAGES_ON_TABLE_FREE_LIST` | `UInt` | 1 | 1…4294967295 | yes | all |
| `MIN_TASK_COUNT_FOR_THREAD_LIVE` | `UInt` | 1 | 1…1024 | yes | all |
| `NETWORK_ERROR_LOG` | `UInt` | 1 | 0…1 | yes | org |
| `NET_CONN_IP_STACK` | `UInt` | 0 | 0…2 | no | all |
| `NLS_COMP` | `UInt` | 0 | 0…1 | no | all |
| `NLS_NCHAR_CONV_EXCP` | `UInt` | 0 | 0…1 | yes | all |
| `NLS_TERRITORY` | `String` | `KOREA` | 0…1024 | yes | all |
| `NORMALFORM_MAXIMUM` | `UInt` | 2048 | 0…4294967295 | yes | all |
| `NUMBER_CONVERSION_MODE` | `UInt` | 1 | 0…1 | no | org |
| `OPTIMIZER_ANSI_JOIN_ORDERING` | `SInt` | 0 | 0…1 | yes | org |
| `OPTIMIZER_AUTO_STATS` | `UInt` | 0 | 0…10 | yes | all |
| `OPTIMIZER_DELAYED_EXECUTION` | `UInt` | 0 | 0…1 | yes | org |
| `OPTIMIZER_DISK_INDEX_COST_ADJ` | `SInt` | 100 | 1…10000 | yes | org |
| `OPTIMIZER_HASH_JOIN_COST_ADJ` | `UInt` | 100 | 1…10000 | yes | org |
| `OPTIMIZER_MODE` | `UInt` | 0 | 0…1 | yes | all |
| `OPTIMIZER_PARTIAL_NORMALIZE` | `SInt` | 0 | 0…1 | yes | org |
| `OPTIMIZER_PERFORMANCE_VIEW` | `UInt` | 1 | 0…1 | yes | all |
| `OPTIMIZER_REFINE_PREPARE_MEMORY` | `SInt` | 1 | 0…1 | yes | org |
| `OPTIMIZER_SUBQUERY_OPTIMIZE_METHOD` | `UInt` | 1 | 0…2 | yes | org |
| `OUTER_JOIN_OPERATOR_TRANSFORM_ENABLE` | `UInt` | 1 | 0…1 | no | org |
| `PARALLEL_QUERY_QUEUE_SIZE` | `UInt` | 1024 | 4…1048576 | yes | all |
| `PARALLEL_QUERY_QUEUE_SLEEP_MAX` | `UInt` | 500000 | 200…1000000 | yes | org |
| `PCTFREE` | `UInt` | 10 | 0…99 | no | base, community, release, sample, shard |
| `PCTUSED` | `UInt` | 40 | 0…99 | no | base, community, release, sample, shard |
| `PLAN_REBUILD_ENABLE` | `UInt` | 0 | 0…1 | yes | org |
| `PORT_NO` | `UInt` | 20300 | 1024…65535 | no | all |
| `PREPARE_LOG_FILE_COUNT` | `UInt` | 5 | 0…4294967295 | no | all |
| `PREPARE_STMT_MEMORY_MAXIMUM` | `ULong` | 209715200 | 1048576…18446744073709551615 | yes | all |
| `PSM_IGNORE_NO_DATA_FOUND_ERROR` | `UInt` | 0 | 0…1 | yes | all |
| `QP_MEMORY_CHUNK_SIZE` | `ULong` | 65536 | 1024…18446744073709551615 | no | all |
| `QP_MSGLOG_FLAG` | `UInt` | 2 | 0…4294967295 | yes | all |
| `QUERY_PROF_LOG_DIR` | `String` | `?/trc` | 0…1024 | yes | all |
| `QUERY_REWRITE_ENABLE` | `UInt` | 0 | 0…1 | yes | all |
| `QUERY_STACK_SIZE` | `UInt` | 1024 | 8…65536 | yes | all |
| `QUERY_TIMEOUT` | `UInt` | 600 | 0…4294967295 | yes | base, community, release, sample, shard |
| `RECURSION_LEVEL_MAXIMUM` | `UInt` | 1000 | 1…4294967295 | yes | all |
| `REDUCE_TEMP_MEMORY_ENABLE` | `UInt` | 0 | 0…1 | yes | all |
| `REMOTE_SYSDBA_ENABLE` | `UInt` | 1 | 0…1 | yes | all |
| `REPLICATION_ACK_XLOG_COUNT` | `UInt` | 100 | 0…4294967295 | yes | all |
| `REPLICATION_ALLOW_DUPLICATE_HOSTS` | `SInt` | 0 | 0…1 | yes | all |
| `REPLICATION_BEFORE_IMAGE_LOG_ENABLE` | `UInt` | 0 | 0…1 | yes | all |
| `REPLICATION_COMMIT_WRITE_WAIT_MODE` | `UInt` | 0 | 0…1 | yes | all |
| `REPLICATION_CONNECT_TIMEOUT` | `UInt` | 10 | 1…4294967295 | yes | all |
| `REPLICATION_DDL_ENABLE` | `UInt` | 0 | 0…1 | yes | shard |
| `REPLICATION_DDL_ENABLE_LEVEL` | `UInt` | 0 | 0…2 | yes | shard |
| `REPLICATION_FAILBACK_INCREMENTAL_SYNC` | `UInt` | 1 | 0…1 | no | all |
| `REPLICATION_HBT_DETECT_HIGHWATER_MARK` | `UInt` | 5 | 0…4294967295 | yes | all |
| `REPLICATION_HBT_DETECT_TIME` | `UInt` | 6 | 0…2592000 | yes | all |
| `REPLICATION_IB_LATENCY` | `UInt` | 0 | 0…1 | no | base, release, sample, shard |
| `REPLICATION_IB_PORT_NO` | `UInt` | 0 | 0…65535 | no | base, release, sample, shard |
| `REPLICATION_INSERT_REPLACE` | `UInt` | 0 | 0…1 | yes | all |
| `REPLICATION_KEEP_ALIVE_CNT` | `UInt` | 600 | 0…4294967295 | no | all |
| `REPLICATION_LOCK_TIMEOUT` | `UInt` | 5 | 0…3600 | yes | all |
| `REPLICATION_LOG_BUFFER_SIZE` | `UInt` | 0 | 0…4095 | no | all |
| `REPLICATION_MAX_LISTEN` | `UInt` | 32 | 1…512 | no | all |
| `REPLICATION_MAX_LOGFILE` | `SInt` | 0 | 0…65535 | yes | all |
| `REPLICATION_POOL_ELEMENT_COUNT` | `UInt` | 10 | 1…1024 | yes | all |
| `REPLICATION_POOL_ELEMENT_SIZE` | `UInt` | 256 | 128…65536 | yes | all |
| `REPLICATION_PORT_NO` | `UInt` | 0 | 0…65535 | no | all |
| `REPLICATION_PREFETCH_LOGFILE_COUNT` | `UInt` | 3 | 0…1024 | yes | all |
| `REPLICATION_RECEIVE_TIMEOUT` | `UInt` | 7200 | 1…4294967295 | yes | all |
| `REPLICATION_RECONNECT_MAX_COUNT` | `UInt` | 0 | 0…4294967295 | yes | org |
| `REPLICATION_RECOVERY_MAX_LOGFILE` | `UInt` | 0 | 0…4294967295 | no | all |
| `REPLICATION_RECOVERY_MAX_TIME` | `UInt` | 4294967295 | 0…4294967295 | no | all |
| `REPLICATION_SENDER_COMPRESS_XLOG` | `SInt` | 0 | 0…1 | yes | all |
| `REPLICATION_SENDER_ENCRYPT_XLOG` | `SInt` | 0 | 0…1 | yes | all |
| `REPLICATION_SENDER_SLEEP_TIME` | `UInt` | 10000 | 0…4294967295 | yes | all |
| `REPLICATION_SENDER_SLEEP_TIMEOUT` | `UInt` | 60 | 0…2592000 | yes | base |
| `REPLICATION_SENDER_START_AFTER_GIVING_UP` | `UInt` | 1 | 0…1 | yes | all |
| `REPLICATION_SERVER_FAILBACK_MAX_TIME` | `UInt` | 4294967295 | 0…4294967295 | no | all |
| `REPLICATION_SERVICE_WAIT_MAX_LIMIT` | `UInt` | 50000 | 0…4294967295 | no | all |
| `REPLICATION_SQL_APPLY_ENABLE` | `UInt` | 0 | 0…1 | yes | shard |
| `REPLICATION_SYNC_LOG` | `UInt` | 0 | 0…1 | no | all |
| `REPLICATION_TIMESTAMP_RESOLUTION` | `UInt` | 1 | 0…1 | yes | none (not in any set) |
| `REPLICATION_UPDATE_REPLACE` | `UInt` | 0 | 0…1 | yes | all |
| `RESULT_CACHE_ENABLE` | `UInt` | 0 | 0…1 | yes | all |
| `RESULT_CACHE_MEMORY_MAXIMUM` | `ULong` | 10485760 | 4096…18446744073709551615 | yes | all |
| `SELECT_HEADER_DISPLAY` | `UInt` | 1 | 0…1 | yes | all |
| `SERIAL_EXECUTE_MODE` | `UInt` | 1 | 0…1 | yes | all |
| `SERVER_MSGLOG_DIR` | `String` | `?/trc` | 0…1024 | no | all |
| `SERVICE_THREAD_INITIAL_LIFESPAN` | `UInt` | 6000 | 30…4294967295 | yes | all |
| `SHARD_DDL_LOCK_TIMEOUT` | `UInt` | 3 | 0…65535 | yes | shard |
| `SHARD_DDL_LOCK_TRY_COUNT` | `UInt` | 200 | 1…4294967295 | yes | shard |
| `SHARD_ENABLE` | `UInt` | 0 | 0…1 | no | all |
| `SHARD_INTERNAL_REPLICATION_PARALLEL_COUNT` | `UInt` | 1 | 1…512 | yes | shard |
| `SHARD_STATEMENT_RETRY` | `UInt` | 1 | 0…65535 | yes | all |
| `SHARED_TRANS_HASH_BUCKET_COUNT` | `UInt` | 1024 | 16…16384 | no | all |
| `SHOW_MUTEX_LEAK_LIST` | `UInt` | 1 | 0…1 | yes | org |
| `SHUTDOWN_IMMEDIATE_TIMEOUT` | `UInt` | 60 | 0…4294967295 | yes | base, community, release, sample, shard |
| `SNMP_ALARM_FETCH_TIMEOUT` | `UInt` | 1 | 0…1 | no | all |
| `SNMP_ALARM_QUERY_TIMEOUT` | `UInt` | 1 | 0…1 | no | all |
| `SNMP_ALARM_SESSION_FAILURE_COUNT` | `UInt` | 3 | 0…4294967295 | no | all |
| `SNMP_ALARM_UTRANS_TIMEOUT` | `UInt` | 1 | 0…1 | no | all |
| `SNMP_ENABLE` | `UInt` | 0 | 0…1 | no | all |
| `SNMP_MSGLOG_FLAG` | `UInt` | 3 | 0…4294967295 | yes | all |
| `SNMP_PORT_NO` | `UInt` | 20400 | 1024…65535 | no | all |
| `SNMP_RECV_TIMEOUT` | `UInt` | 1000 | 1…4294967295 | no | all |
| `SNMP_SEND_TIMEOUT` | `UInt` | 100 | 1…4294967295 | no | all |
| `SNMP_TRAP_PORT_NO` | `UInt` | 20500 | 1024…65535 | no | all |
| `SORT_AREA_SIZE` | `ULong` | 1048576 | 524288…18446744073709551615 | yes | all |
| `SQL_ERROR_INFO_SIZE` | `UInt` | 10240 | 1024…10485760 | yes | org |
| `SQL_PLAN_CACHE_HOT_REGION_LRU_RATIO` | `UInt` | 50 | 10…100 | yes | all |
| `SQL_PLAN_CACHE_PREPARED_EXECUTION_CONTEXT_CNT` | `UInt` | 1 | 0…1024 | yes | all |
| `SQL_PLAN_CACHE_SIZE` | `ULong` | 67108864 | 0…18446744073709551615 | yes | all |
| `SSL_ENABLE` | `UInt` | 0 | 0…1 | no | all |
| `STATEMENT_LIST_PARTIAL_SCAN_COUNT` | `UInt` | 0 | 0…4294967295 | yes | all |
| `ST_CLIP_TOLERANCE` | `UInt` | 3 | 0…8 | yes | org |
| `ST_GEOMETRY_VALIDATION_ENABLE` | `UInt` | 1 | 0…1 | yes | org |
| `ST_OBJECT_BUFFER_SIZE` | `UInt` | 32000 | 32000…104857600 | yes | all |
| `ST_USE_CLIPPER_LIBRARY` | `UInt` | 0 | 0…1 | no | org |
| `SYS_CONNECT_BY_PATH_PRECISION` | `UInt` | 4000 | 1…32000 | yes | org |
| `SYS_DATA_FILE_INIT_SIZE` | `ULong` | 104857600 | 65536…34359738368 | no | base, community, release, sample, shard |
| `SYS_DATA_FILE_MAX_SIZE` | `ULong` | 2147483647 | 65536…34359738368 | no | base, community, release, sample, shard |
| `SYS_DATA_FILE_NEXT_SIZE` | `ULong` | 1048576 | 65536…34359738368 | no | base, community, release, sample, shard |
| `SYS_DATA_TBS_EXTENT_SIZE` | `ULong` | 524288 | 40960…18446744073709551615 | no | base, community, release, sample, shard |
| `SYS_TEMP_FILE_INIT_SIZE` | `ULong` | 104857600 | 65536…34359738368 | no | base, community, release, sample, shard |
| `SYS_TEMP_FILE_MAX_SIZE` | `ULong` | 2147483647 | 65536…34359738368 | no | base, community, release, sample, shard |
| `SYS_TEMP_FILE_NEXT_SIZE` | `ULong` | 1048576 | 65536…34359738368 | no | base, community, release, sample, shard |
| `SYS_TEMP_TBS_EXTENT_SIZE` | `ULong` | 524288 | 40960…18446744073709551615 | no | base, community, release, sample, shard |
| `SYS_UNDO_FILE_INIT_SIZE` | `ULong` | 104857600 | 262144…34359738368 | no | base, community, release, sample, shard |
| `SYS_UNDO_FILE_MAX_SIZE` | `ULong` | 2147483647 | 262144…34359738368 | no | base, community, release, sample, shard |
| `SYS_UNDO_FILE_NEXT_SIZE` | `ULong` | 1048576 | 65536…34359738368 | no | base, community, release, sample, shard |
| `SYS_UNDO_TBS_EXTENT_SIZE` | `ULong` | 262144 | 40960…18446744073709551615 | no | base, community, release, sample, shard |
| `TABLE_LOCK_MODE` | `UInt` | 0 | 0…1 | no | all |
| `TCP_ENABLE` | `UInt` | 1 | 0…1 | no | all |
| `TEMP_PAGE_CHUNK_COUNT` | `UInt` | 128 | 1…4294967295 | no | all |
| `THREAD_CPU_AFFINITY` | `UInt` | 0 | 0…1 | no | all |
| `THREAD_REUSE_ENABLE` | `UInt` | 1 | 0…1 | no | base, release, sample, shard |
| `TIMED_STATISTICS` | `UInt` | 0 | 0…1 | yes | all |
| `TOP_RESULT_CACHE_MODE` | `UInt` | 0 | 0…3 | yes | all |
| `TOTAL_WA_SIZE` | `ULong` | 134217728 | 0…18446744073709551615 | yes | all |
| `TRANSACTION_SEGMENT_COUNT` | `UInt` | 256 | 1…900 | no | all |
| `TRANSACTION_TABLE_SIZE` | `UInt` | 1024 | 16…16384 | no | all |
| `TRX_UPDATE_MAX_LOGSIZE` | `ULong` | 10485760 | 0…18446744073709551615 | yes | all |
| `TYPE_NULL` | `UInt` | 0 | 0…1 | no | org |
| `UNIXDOMAIN_FILEPATH` | `String` | `?/trc/cm-unix` | 0…1024 | no | all |
| `USER_DATA_FILE_INIT_SIZE` | `ULong` | 104857600 | 65536…34359738368 | no | base, community, release, sample, shard |
| `USER_DATA_FILE_MAX_SIZE` | `ULong` | 2147483647 | 65536…34359738368 | no | base, community, release, sample, shard |
| `USER_DATA_FILE_NEXT_SIZE` | `ULong` | 1048576 | 65536…34359738368 | no | base, community, release, sample, shard |
| `USER_DATA_TBS_EXTENT_SIZE` | `ULong` | 524288 | 40960…18446744073709551615 | no | base, community, release, sample, shard |
| `USER_LOCK_POOL_INIT_SIZE` | `UInt` | 128 | 128…100000 | no | all |
| `USER_LOCK_REQUEST_CHECK_INTERVAL` | `UInt` | 10000 | 10…999999 | yes | all |
| `USER_LOCK_REQUEST_LIMIT` | `UInt` | 10 | 0…10000 | yes | all |
| `USER_LOCK_REQUEST_TIMEOUT` | `UInt` | 10 | 0…4294967295 | yes | all |
| `USER_TEMP_FILE_INIT_SIZE` | `ULong` | 104857600 | 65536…34359738368 | no | base, community, release, sample, shard |
| `USER_TEMP_FILE_MAX_SIZE` | `ULong` | 2147483647 | 65536…34359738368 | no | base, community, release, sample, shard |
| `USER_TEMP_FILE_NEXT_SIZE` | `ULong` | 1048576 | 65536…34359738368 | no | base, community, release, sample, shard |
| `USER_TEMP_TBS_EXTENT_SIZE` | `ULong` | 524288 | 40960…18446744073709551615 | no | base, community, release, sample, shard |
| `UTRANS_TIMEOUT` | `UInt` | 3600 | 0…4294967295 | yes | base, community, release, sample, shard |
| `VALIDATE_BUFFER` | `UInt` | 1 | 0…1 | no | org |
| `VERSIONING_MIN_TIME` | `ULong` | 0 | 0…100000 | yes | all |
| `XA_HEURISTIC_COMPLETE` | `UInt` | 0 | 0…2 | no | all |
| `XA_INDOUBT_TX_TIMEOUT` | `UInt` | 60 | 0…4294967295 | no | all |
| `XLOGFILE_DIR` | `String` | — | 0…1024 | no | all |
| `ZOOKEEPER_LOCK_WAIT_TIMEOUT` | `UInt` | 3600 | 10…36000 | yes | shard |
| `__AUTONOMOUS_TRANSACTION_PRAGMA_DISABLE` | `UInt` | 0 | 0…1 | no | org |
| `__BIND_PARAM_DEFAULT_PRECISION` | `UInt` | 32000 | 1…32000 | yes | org |
| `__FORCE_AUTONOMOUS_TRANSACTION_PRAGMA` | `UInt` | 0 | 0…1 | yes | org |
| `__FORCE_COMPRESSION_COLUMN` | `SInt` | 0 | 0…1 | yes | org |
| `__FORCE_PARALLEL_DEGREE` | `UInt` | 1 | 1…65535 | yes | org |
| `__FORCE_SUBQUERY_CACHE_DISABLE` | `UInt` | 0 | 0…1 | yes | org |
| `__INTERMEDIATE_TUPLE_LOB_OBJECT_LIMIT` | `UInt` | 33554432 | 33554432…1073741824 | yes | org |
| `__LEFT_OUTER_SKIP_RIGHT_ENABLE` | `UInt` | 1 | 0…1 | yes | org |
| `__LIKE_OP_USE_OLD_MODULE` | `UInt` | 0 | 0…1 | no | org |
| `__MAX_SET_OP_RECURSION_DEPTH` | `SInt` | 1024 | 128…16384 | yes | org |
| `__OPTIMIZER_AVG_TRANSFORM_ENABLE` | `UInt` | 1 | 0…1 | yes | org |
| `__OPTIMIZER_CONSTANT_FILTER_SUBSUMPTION` | `UInt` | 1 | 0…1 | yes | org |
| `__OPTIMIZER_DEFAULT_TEMP_TBS_TYPE` | `UInt` | 0 | 0…2 | yes | org |
| `__OPTIMIZER_DNF_DISABLE` | `UInt` | 0 | 0…1 | yes | org |
| `__OPTIMIZER_ELIMINATE_COMMON_SUBEXPRESSION` | `UInt` | 1 | 0…2 | yes | org |
| `__OPTIMIZER_FIXED_GROUP_MEMORY_TEMP` | `UInt` | 0 | 0…1 | yes | org |
| `__OPTIMIZER_LIKE_INDEX_SCAN_WITH_OUTER_COLUMN_DISABLE` | `UInt` | 0 | 0…1 | yes | org |
| `__OPTIMIZER_LIST_TRANSFORMATION` | `UInt` | 1 | 0…1 | yes | org |
| `__OPTIMIZER_ORDER_BY_ELIMINATION_ENABLE` | `UInt` | 3 | 0…3 | yes | org |
| `__OPTIMIZER_SEMI_JOIN_TRANSITIVITY_DISABLE` | `UInt` | 1 | 0…1 | no | org |
| `__OPTIMIZER_SIMPLE_VIEW_MERGING_DISABLE` | `UInt` | 0 | 0…1 | yes | org |
| `__OPTIMIZER_TARGET_SUBQUERY_REMOVAL_DISABLE` | `UInt` | 0 | 0…1 | yes | org |
| `__OPTIMIZER_TARGET_SUBQUERY_UNNEST_DISABLE` | `UInt` | 0 | 0…1 | yes | org |
| `__OPTIMIZER_TRANSITIVITY_DISABLE` | `UInt` | 0 | 0…1 | no | org |
| `__OPTIMIZER_UNNEST_COMPATIBILITY` | `UInt` | 0 | 0…3 | yes | org |
| `__PSM_STATEMENT_LIST_COUNT` | `UInt` | 128 | 0…4096 | yes | org |
| `__PSM_STATEMENT_POOL_COUNT` | `UInt` | 128 | 32…4096 | yes | org |
| `__QUERY_EXECUTION_CACHE_BUCKET_COUNT` | `UInt` | 61 | 0…512 | yes | org |
| `__QUERY_EXECUTION_CACHE_MAX_COUNT` | `UInt` | 65536 | 0…65536 | yes | org |
| `__QUERY_EXECUTION_CACHE_MAX_SIZE` | `UInt` | 65536 | 0…10485760 | yes | org |
| `__REDUCE_PARTITION_PREPARE_MEMORY` | `UInt` | 1 | 0…3 | yes | org |
| `__REPLICATION_RECOVERY_REQUEST_TIMEOUT` | `UInt` | 5 | 0…10 | no | org |
| `__REPLICATION_TX_VICTIM_TIMEOUT` | `UInt` | 10 | 0…3600 | yes | org |
| `__SHARD_ZOOKEEPER_TEST` | `UInt` | 1 | 0…1 | no | base |
| `__SHOW_ERROR_STACK` | `UInt` | 0 | 0…1 | yes | org |
| `__USE_OLD_SORT` | `UInt` | 0 | 0…1 | yes | org |

`VALIDATE_BUFFER` is present in the `.org` template but is not used in a standard build.

### A.4. Set composition

| Set | File | Parameters |
|---|---|---|
| base | `altibase.properties` | 220 |
| community | `altibase.properties.community` | 213 |
| org | `altibase.properties.org` | 253 |
| release | `altibase.properties.release` | 218 |
| sample | `altibase.properties.sample` | 218 |
| shard | `altibase.properties.shard` | 224 |

The six sets together contain 302 parameters; 176 of them are present in every
set. In addition, A.3 lists `REPLICATION_TIMESTAMP_RESOLUTION`, which is not
present in any set.

[Back to section](README.md) · [Home](../README.md)
