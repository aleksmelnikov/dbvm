[Back to section](README.md) · [Home](../README.md)

# Error codes

DBVM error codes describe the causes of errors and warnings produced by the server, client libraries, and utilities. Each code entry includes the symbolic name, the full 32-bit code, and a brief description; for the UL module, SQLSTATE is also shown.


## Contents

- [1. Purpose and composition](#1-purpose-and-composition)
- [2. Error code format](#2-error-code-format)
    - [2.1. User-facing code](#21-user-facing-code)
    - [2.2. 32-bit layout](#22-32-bit-layout)
    - [2.3. Actions](#23-actions)
    - [2.4. SQLSTATE](#24-sqlstate)
- [3. How to read a message](#3-how-to-read-a-message)
    - [3.1. Entry structure](#31-entry-structure)
    - [3.2. Placeholders](#32-placeholders)
    - [3.3. Where to find the code](#33-where-to-find-the-code)
- [4. Code catalog by subsystem](#4-code-catalog-by-subsystem)
    - [4.1. ID](#41-id)
    - [4.2. SM](#42-sm)
    - [4.3. MT](#43-mt)
    - [4.4. QP](#44-qp)
    - [4.5. MM](#45-mm)
    - [4.6. UL](#46-ul)
    - [4.7. LA](#47-la)
    - [4.8. LP](#48-lp)
    - [4.9. RP](#49-rp)
    - [4.10. CM](#410-cm)
    - [4.11. UT](#411-ut)
    - [4.12. ST](#412-st)
    - [4.13. DK](#413-dk)
    - [4.14. SD](#414-sd)

## 1. Purpose and composition

This document is a reference for the error codes returned by the DBVM server, client libraries, and utilities. The codes are grouped by the subsystem that produces them. Each code has a symbolic name and a brief description.

| Module | Code | Purpose |
|---|---|---|
| ID | `0x0` | Infrastructure: files, sockets, shared memory, properties, and character sets. |
| SM | `0x1` | Data storage: shared memory, pages, database files, and tablespaces. |
| MT | `0x2` | Data types, conversions, date and time, and calculations. |
| QP | `0x3` | SQL processing: parsing, optimization, execution, PSM, and the plan cache. |
| MM | `0x4` | Main module: server startup, connections, sessions, protocol, and shared resources. |
| UL | `0x5` | Client library: connection, data transfer, LOBs, memory, and SQLSTATE. |
| LA | `0x5` | Log Analyzer: reading and parsing logs and converting data. |
| LP | `0x5` | APRE: embedded SQL precompiler. |
| RP | `0x6` | Replication: sender, receiver, metadata, and communication with a remote node. |
| CM | `0x7` | Network protocol and communication channels: sockets, sessions, and dispatching. |
| UT | `0x9` | Utilities: iSQL and service programs. |
| ST | `0xA` | Service types, mathematical functions, and calculations. |
| DK | `0xC` | Database Link: connections to external DBMSs and data exchange. |
| SD | `0xE` | Sharding: metadata, nodes, ranges, replicas, and failover. |

The table lists the modules for which DBVM has a message catalog. One module code can cover several code families: for example, `0x5` covers `UL`, `LA`, and `LP`.

## 2. Error code format

### 2.1. User-facing code

Messages and logs show the code as `ERR-XXXXX`: five hexadecimal digits after the prefix. It corresponds to the upper 20 bits of the 32-bit code and includes the module, action, and error number. The lower 12 bits are an internal index and are not part of the user-facing code.

For example, `ERR-311BF` belongs to the QP module (`0x3`). Leading zeros are preserved: an ID module code is written as `ERR-00012`, not `ERR-12`.

For module `0x5`, the user-facing code is not unique: the same `ERR-XXXXX` can
appear in UL, LA, and LP. Such entries are distinguished by their symbolic name
and full 32-bit code.

### 2.2. 32-bit layout

A server error code is a 32-bit integer:

| Bits | Mask | Field |
|---|---|---|
| 31–28 | `0xF0000000` | Module |
| 27–24 | `0x0F000000` | Action |
| 23–12 | `0x00FFF000` | Error number |
| 11–0 | `0x00000FFF` | Internal index |

The user-facing code is obtained by shifting the value 12 bits to the right: `ERR-XXXXX = code >> 12`. The internal index can change between builds and must not be used to compare errors.

### 2.3. Actions

The action determines how the subsystem handles the error:

| Action | Code | Meaning |
|---|---|---|
| FATAL | `0x0` | Fatal error. |
| ABORT | `0x1` | The operation was aborted. |
| IGNORE | `0x2` | The error is ignored; this is a warning. |
| RETRY | `0x3` | The operation can be retried. |
| REBUILD | `0x4` | An object or metadata must be rebuilt. |

### 2.4. SQLSTATE

Client libraries and utilities may also return an SQLSTATE. SQLSTATE does not replace the `ERR-XXXXX` code: it is used by ODBC, JDBC, and CLI for standard error handling. The UL section shows SQLSTATE in a separate column. Two UL entries use the abbreviated value `IH` in the message catalog; the documentation preserves it as-is.

## 3. How to read a message

### 3.1. Entry structure

Each catalog entry contains:

| Field | Content |
|---|---|
| Code | User-facing code `ERR-XXXXX`. |
| Full code | 32-bit code, including the internal index. |
| Name | Symbolic error name in the source notation. |
| SQLSTATE | Standard SQLSTATE; shown for modules where it is defined (currently UL). Other sections omit this column. |
| Description | Brief description of the error condition; for most entries, the server message text. |
| Cause | Error cause; shown as a separate field in card sections. |
| Action | Recommended resolution; shown as a separate field in card sections. |

Descriptions are based on the server message catalog and are adapted for DBVM. In sections formatted as cards, entries also include Cause and Action fields.

### 3.2. Placeholders

Message text may contain placeholders such as `<0%s>`, `<1%d>`, and `<0%x>`. The number is the argument index, and the specifier after `%` is the output format. When the message is generated, the placeholder is replaced with a value from the error context. The catalog may retain placeholders in message descriptions.

### 3.3. Where to find the code

The error code is available in client output, iSQL messages, server logs, and through the client library API. Determine the module from the first hexadecimal digit of the code and find the entry in section 4.

Server logs are located in `$ALTIBASE_HOME/trc`: `altibase_error.log` contains errors, and `altibase_boot.log` contains startup and shutdown events.

## 4. Code catalog by subsystem

The codes are grouped by module in hexadecimal prefix order. Within a module, entries are ordered by ascending code.

### 4.1. ID

Infrastructure errors: files, sockets, shared memory, properties, and character sets. Module codes start with `0x0`.

**`ERR-00012`** · `0x00012012` · `idERR_FATAL_idc_SHM_ATTACH` · [Back to contents](#contents)

- **Description:** Unable to attach shared memory.
- **Cause:** Failed to invoke the shmat() function.
- **Action:** Verify that you have permission to access shared memory. Check the error number from the trace log and contact DBVM support.

**`ERR-00013`** · `0x00013013` · `idERR_FATAL_idc_SHM_CTL` · [Back to contents](#contents)

- **Description:** Unable to delete shared memory.
- **Cause:** Failed to invoke the shmctl() function.
- **Action:** Verify that you have permission to access shared memory. Check the error number from the trace log and contact DBVM support.

**`ERR-00014`** · `0x00014014` · `idERR_FATAL_idc_SEM_CTL` · [Back to contents](#contents)

- **Description:** Unable to delete a semaphore.
- **Cause:** Failed to invoke the semctl() function.
- **Action:** Verify that you have permission to access the semaphore. Check the error number from the trace log and contact DBVM support.

**`ERR-00015`** · `0x00015015` · `idERR_FATAL_idc_SEM_OP` · [Back to contents](#contents)

- **Description:** Unable to execute operations on a semaphore.
- **Cause:** Failed to invoke the semop() function.
- **Action:** Check the error number from altibase_boot.log and verify that the semaphore group exists.

**`ERR-00017`** · `0x00017017` · `idERR_FATAL_idc_CHANNEL_NOT_CREATED` · [Back to contents](#contents)

- **Description:** Unable to delete the communication channel.
- **Cause:** The system tried to delete an invalid communication channel.
- **Action:** Please send a bug report to the vendor.

**`ERR-00018`** · `0x00018018` · `idERR_FATAL_idc_INVALID_CHANNEL_TYPE` · [Back to contents](#contents)

- **Description:** Unsupported communication channel.
- **Cause:** The system tried to use an unsupported communication channel.
- **Action:** Please send a bug report to the vendor.

**`ERR-00019`** · `0x00019019` · `idERR_FATAL_idc_MUTEX_LOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_lock() system function.
- **Cause:** Failed to invoke the mutex_lock() system function.
- **Action:** Please send a bug report to the vendor.

**`ERR-0001A`** · `0x0001a01a` · `idERR_FATAL_idc_MUTEX_UNLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_unlock() system function.
- **Cause:** Failed to invoke the mutex_unlock() system function.
- **Action:** Please send a bug report to the vendor.

**`ERR-0001B`** · `0x0001b01b` · `idERR_FATAL_idc_CLOSE_FAILED` · [Back to contents](#contents)

- **Description:** Unable to close the communication channel.
- **Cause:** Failed to invoke the close() system function.
- **Action:** Please send a bug report to the vendor.

**`ERR-0001C`** · `0x0001c01c` · `idERR_FATAL_idc_SOCKET_SHUTDOWN_FAILED` · [Back to contents](#contents)

- **Description:** Unable to shut down the communication channel.
- **Cause:** Failed to invoke the shutdown() system function.
- **Action:** Please send a bug report to the vendor.

**`ERR-0001D`** · `0x0001d01d` · `idERR_FATAL_idc_INET_SOCKET_CREATE_FAILED` · [Back to contents](#contents)

- **Description:** Unable to create an INET socket.
- **Cause:** Failed to invoke the socket() function on an INET socket.
- **Action:** Please send a bug report to the vendor.

**`ERR-0001E`** · `0x0001e01e` · `idERR_FATAL_idc_UNIX_SOCKET_CREATE_FAILED` · [Back to contents](#contents)

- **Description:** Unable to create a UNIX domain socket.
- **Cause:** Failed to invoke the socket() function on a UNIX domain socket.
- **Action:** Please send a bug report to the vendor.

**`ERR-0001F`** · `0x0001f01f` · `idERR_FATAL_idc_SVC_INET_BIND_ERROR` · [Back to contents](#contents)

- **Description:** Unable to bind the INET socket.(&lt;0%d&gt;).
- **Cause:** Failed to invoke the bind() function on the INET socket because the port was already in use by another process.
- **Action:** Verify that the port is not being used by another process. If it is, close that process or select a different port.

**`ERR-00020`** · `0x00020020` · `idERR_FATAL_idc_SVC_UNIX_BIND_ERROR` · [Back to contents](#contents)

- **Description:** Unable to bind the UNIX domain socket.
- **Cause:** Failed to invoke the bind() function on a UNIX domain socket. The port was in use by another process.
- **Action:** Verify that the port is not being used by another process. If it is, close that process or select a different port.

**`ERR-00021`** · `0x00021021` · `idERR_FATAL_idc_SVC_INET_LISTEN_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the listen() system function.
- **Cause:** Failed to invoke the listen() function on the INET socket.
- **Action:** Please send a bug report to the vendor.

**`ERR-00022`** · `0x00022022` · `idERR_FATAL_idc_SVC_UNIX_LISTEN_ERROR` · [Back to contents](#contents)

- **Description:** Unable to invoke the listen() function on the UNIX domain socket.
- **Cause:** Failed to invoke the listen() function on the UNIX domain socket.
- **Action:** Please send a bug report to the vendor.

**`ERR-00023`** · `0x00023023` · `idERR_FATAL_idc_FD_NONBLOCK_FAILED` · [Back to contents](#contents)

- **Description:** Unable to set the socket to non-blocking mode.
- **Cause:** Failed to invoke the fcntl() function to set non-blocking mode on a file descriptor.
- **Action:** Please send a bug report to the vendor.

**`ERR-00024`** · `0x00024024` · `idERR_FATAL_idc_SYS_ACCEPT_FAILED` · [Back to contents](#contents)

- **Description:** Unable to accept the socket.
- **Cause:** Failed to invoke the accept() system function.
- **Action:** Please send a bug report to the vendor.

**`ERR-00029`** · `0x00029029` · `idERR_FATAL_idc_SYS_SELECT_FAILED` · [Back to contents](#contents)

- **Description:** Failed to invoke the select() system function.
- **Cause:** Failed to invoke the select() system function.
- **Action:** Please send a bug report to the vendor.

**`ERR-0002A`** · `0x0002a02a` · `idERR_FATAL_WRITELINE_ERROR` · [Back to contents](#contents)

- **Description:** Unable to communicate with the db admin.
- **Cause:** Failed to invoke the timed_writeline() system function.
- **Action:** Please send a bug report to the vendor.

**`ERR-0002B`** · `0x0002b02b` · `idERR_FATAL_SIGMASK_ERROR` · [Back to contents](#contents)

- **Description:** Unable to mask the signal.
- **Cause:** Failed to invoke the pthread_sigmask() system function.
- **Action:** Please send a bug report to the vendor.

**`ERR-0002C`** · `0x0002c02c` · `idERR_FATAL_FILE_OPEN` · [Back to contents](#contents)

- **Description:** Unable to open a file [&lt;0%s&gt;].
- **Cause:** The path of the file is invalid or the storage manager does not have permission to open the file.
- **Action:** Verify that the path and file name are correct and that you have read/write permission for the file.

**`ERR-0002D`** · `0x0002d02d` · `idERR_FATAL_THR_NOT_CREATED_BUT_USED` · [Back to contents](#contents)

- **Description:** No thread object was used.
- **Cause:** Internal Bug.
- **Action:** Please send a bug report to the vendor.

**`ERR-0002F`** · `0x0002f02f` · `idERR_FATAL_THR_NOT_STARTED` · [Back to contents](#contents)

- **Description:** Thread object did not start after &lt;0%u&gt; seconds.
- **Cause:** Internal Bug.
- **Action:** Please send a bug report to the vendor.

**`ERR-00032`** · `0x00032032` · `idERR_FATAL_IDU_MEMORY_ALLOCATION` · [Back to contents](#contents)

- **Description:** Memory allocation failed.
- **Cause:** Insufficient memory.
- **Action:** Verify that the system has enough available memory.

**`ERR-00033`** · `0x00033033` · `idERR_FATAL_ThrMutexInit` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_init() system function.
- **Cause:** The system failed to initialize a mutex.
- **Action:** Please send a bug report to the vendor.

**`ERR-00034`** · `0x00034034` · `idERR_FATAL_ThrMutexDestroy` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_destroy() system function.
- **Cause:** The system failed to destroy a mutex.
- **Action:** Please send a bug report to the vendor.

**`ERR-00035`** · `0x00035035` · `idERR_FATAL_ThrMutexLock` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_lock() system function.
- **Cause:** The system failed to lock a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-00036`** · `0x00036036` · `idERR_FATAL_ThrMutexUnlock` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_unlock() system function.
- **Cause:** The system failed to unlock a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-00037`** · `0x00037037` · `idERR_FATAL_ThrCondInit` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_init() system function.
- **Cause:** The system failed to invoke the cond_init() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-00038`** · `0x00038038` · `idERR_FATAL_ThrCondSignal` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_signal() system function.
- **Cause:** The system failed to invoke the cond_signal() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-00039`** · `0x00039039` · `idERR_FATAL_ThrMutexTrylock` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_trylock() system function.
- **Cause:** Another thread has already locked the mutex.
- **Action:** Please send a bug report to the vendor.

**`ERR-0003A`** · `0x0003a03a` · `idERR_FATAL_ThrCondDestroy` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_destroy() system function.
- **Cause:** The system failed to remove a condition variable.
- **Action:** Please send a bug report to the vendor.

**`ERR-0003B`** · `0x0003b03b` · `idERR_FATAL_LongFileName` · [Back to contents](#contents)

- **Description:** Filename too long.
- **Cause:** The file name is too long.
- **Action:** Shorten the file name.

**`ERR-0003D`** · `0x0003d03d` · `idERR_FATAL_SysOpen` · [Back to contents](#contents)

- **Description:** Unable to invoke the open() function on [&lt;0%s&gt;].
- **Cause:** The system failed to open the file.
- **Action:** Verify that the file exists and that the operating system has not already opened the maximum possible number of files.

**`ERR-0003E`** · `0x0003e03e` · `idERR_FATAL_SysClose` · [Back to contents](#contents)

- **Description:** Unable to invoke the close() function on [&lt;0%s&gt;].
- **Cause:** The system failed to close the file.
- **Action:** Please send a bug report to the vendor.

**`ERR-0003F`** · `0x0003f03f` · `idERR_FATAL_SysRead` · [Back to contents](#contents)

- **Description:** Unable to invoke the read() function on [&lt;0%s&gt;].
- **Cause:** The system failed to read the file because the disk is physically damaged or a bad sector has occurred.
- **Action:** Execute the fsck command to troubleshoot and fix any filesystem errors.

**`ERR-00041`** · `0x00041041` · `idERR_FATAL_Sysfstat` · [Back to contents](#contents)

- **Description:** Unable to invoke the fstat() function on [&lt;0%s&gt;].
- **Cause:** The system failed to call the fstat() function.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-00042`** · `0x00042042` · `idERR_FATAL_SyncError` · [Back to contents](#contents)

- **Description:** Failed to sync a file for [&lt;0%s&gt;].
- **Cause:** Failed to invoke the sync() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-00045`** · `0x00045045` · `idERR_FATAL_idm_Sort_Table_Shortage` · [Back to contents](#contents)

- **Description:** Sort table shortage.
- **Cause:** Too many children in idmModule.
- **Action:** Please send a bug report to the vendor.

**`ERR-00046`** · `0x00046046` · `idERR_FATAL_idm_Invalid_idmModule` · [Back to contents](#contents)

- **Description:** Invalid idmModule.
- **Cause:** An invalid idmModule exists.
- **Action:** Please send a bug report to the vendor.

**`ERR-0004A`** · `0x0004a04a` · `idERR_FATAL_SysDirectIO` · [Back to contents](#contents)

- **Description:** Unable to invoke the directio() function on [&lt;0%s&gt;].
- **Cause:** The system failed to invoke the directio() function on the file.
- **Action:** Please send a bug report to the vendor.

**`ERR-00064`** · `0x00064064` · `idERR_FATAL_ThrCondWait` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_wait() system function.
- **Cause:** The system failed to invoke the cond_wait() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-00065`** · `0x00065065` · `idERR_FATAL_idc_UNIX_PATH_TRUNCATED` · [Back to contents](#contents)

- **Description:** Unix domain socket path truncated.
- **Cause:** A Unix domain socket path has been truncated.
- **Action:** The DBVM socket path is too long. Shorten it.

**`ERR-0006D`** · `0x0006d06d` · `idERR_FATAL_FILE_CLOSE` · [Back to contents](#contents)

- **Description:** Unable to close a file.
- **Cause:** An invalid File Handle was specified.
- **Action:** Please send a bug report to the vendor.

**`ERR-00070`** · `0x00070070` · `idERR_FATAL_DirectIO_Invalid_Argument` · [Back to contents](#contents)

- **Description:** Invalid argument for direct I/O write or read operation on file &lt;0%s&gt; (arguments: offset:&lt;1%lu&gt; buffer:&lt;2%lu&gt; size:&lt;3%lu&gt;).
- **Cause:** An argument for the direct I/O write or read operation was invalid.
- **Action:** Verify that the arguments for the direct I/O read or write operation are valid.

**`ERR-00071`** · `0x00071071` · `idERR_FATAL_WrongDirectIOPageSize` · [Back to contents](#contents)

- **Description:** The page size for Direct I/O should be exactly 512, 1024, 2048, 4096, or 8192.
- **Cause:** The DIRECT_IO_PAGE_SIZE property is not set to an acceptable value.
- **Action:** Set the DIRECT_IO_PAGE_SIZE property to one of 512, 1024(1K), 2048(2K), 4096(4K), or 8192(8K).

**`ERR-00072`** · `0x00072072` · `idERR_FATAL_SysSeek` · [Back to contents](#contents)

- **Description:** Unable to invoke the seek() function on [&lt;0%s&gt;].
- **Cause:** The system failed to change the access position in the file because the disk is physically damaged or a bad sector has occurred.
- **Action:** Execute the fsck command to troubleshoot and fix any filesystem errors.

**`ERR-0008C`** · `0x0008c08c` · `idERR_FATAL_MmapFail` · [Back to contents](#contents)

- **Description:** Failed to invoke the mmap() system function.
- **Cause:** The system failed to map the log file.
- **Action:** Please send a bug report to the vendor.

**`ERR-000AD`** · `0x000ad0ad` · `idERR_FATAL_THREAD_JOINERROR` · [Back to contents](#contents)

- **Description:** System error while joining.
- **Cause:** The system failed to join a mutex.
- **Action:** Check the error number from the altibase_boot.log file and take appropriate action.

**`ERR-000B0`** · `0x000b00b0` · `idERR_FATAL_SysShmDt` · [Back to contents](#contents)

- **Description:** Failed to invoke the shmdt() system function.
- **Cause:** The system failed to detach a shared memory region from a process.
- **Action:** Please send a bug report to the vendor.

**`ERR-000B1`** · `0x000b10b1` · `idERR_FATAL_Shm_No_Permission` · [Back to contents](#contents)

- **Description:** No permission for the shared memory database.
- **Cause:** A shared memory region has already been created with the same key but a different UID.
- **Action:** Please remove the shared memory region, or create a shared memory region with another key.

**`ERR-000B5`** · `0x000b50b5` · `idERR_FATAL_PROCESS_CHECK_ALIVE` · [Back to contents](#contents)

- **Description:** Unable to check if a process is alive.
- **Cause:** Failed to invoke the semctl() function.
- **Action:** Please verify that you have permission to access the semaphore and send a bug report to the vendor.

**`ERR-000B6`** · `0x000b60b6` · `idERR_FATAL_SEM_DELETE` · [Back to contents](#contents)

- **Description:** Unable to delete the semaphore.
- **Cause:** Failed to invoke the semctl() function.
- **Action:** Please verify that you have permission to access the semaphore and send a bug report to the vendor.

**`ERR-000B7`** · `0x000b70b7` · `idERR_FATAL_SEM_GET` · [Back to contents](#contents)

- **Description:** Unable to create or get a semaphore.
- **Cause:** Failed to invoke the semop() function.
- **Action:** Please verify the error number and make sure that the semaphore group exists.

**`ERR-000B8`** · `0x000b80b8` · `idERR_FATAL_Systhrjoin` · [Back to contents](#contents)

- **Description:** Failed to invoke the thr_join() system function.
- **Cause:** The system failed to join threads.
- **Action:** Please send a bug report to the vendor.

**`ERR-000B9`** · `0x000b90b9` · `idERR_FATAL_SYSTEM_PROCESS_ALREADY_STARTED` · [Back to contents](#contents)

- **Description:** [0%s] Process has been already started.
- **Cause:** System process which is one of Deamon or WServer has been started before this operation.
- **Action:** Check the other system process is alive or started.

**`ERR-000BA`** · `0x000ba0ba` · `idERR_FATAL_UNDO_THREAD_BY_WATCH_DOG` · [Back to contents](#contents)

- **Description:** The undo operation of a thread in a dead process is failed.
- **Cause:** There is an unexpected error while doing an undo operation of a thread.
- **Action:** Please send a bug report to the vendor.

**`ERR-000BB`** · `0x000bb0bb` · `idERR_FATAL_WATCHDOG_THEAD_ABNORMAL_EXIT` · [Back to contents](#contents)

- **Description:** The watchdog thread faced an unexpected error.
- **Cause:** There is an unexpected error in the watchdog thread.
- **Action:** Please send a bug report to the vendor.

**`ERR-000BC`** · `0x000bc0bc` · `idERR_FATAL_UNCOMPATIBLE_SHARED_MEMORY` · [Back to contents](#contents)

- **Description:** The version of the shared memory is not compatible with the version of the shared memory manager. Shared Memory Version =&gt; [ Version ID = &lt;0%s&gt; ] Shared Memory Manager=&gt;[ Version ID = &lt;1%s&gt; ].
- **Cause:** The shared memory created before is no compatitle with the current shared memory manager.
- **Action:** Please remove shared memory created by DBVM and restart DBVM.

**`ERR-000BD`** · `0x000bd0bd` · `idERR_FATAL_UNDO_PROCESS_BY_WATCH_DOG` · [Back to contents](#contents)

- **Description:** The undo operation for a dead process is failed.
- **Cause:** There is an unexpected error in the watchdog undo thread for a dead process.
- **Action:** Please send a bug report to the vendor.

**`ERR-000BE`** · `0x000be0be` · `idERR_FATAL_ATTACH_SHARED_MEMORY_MGR` · [Back to contents](#contents)

- **Description:** The attach operation for a shared memory is failed.
- **Cause:** There is an unexpected error while doing a attach operation of a shared memory.
- **Action:** Please send a bug report to the vendor.

**`ERR-000BF`** · `0x000bf0bf` · `idERR_FATAL_INVALID_SHARED_MEMORY_BLOCK_SIZE` · [Back to contents](#contents)

- **Description:** The shared memory block size[0%u] is invalid.
- **Cause:** The shared memory block size is invalid.
- **Action:** Please send a bug report to the vendor.

**`ERR-000C2`** · `0x000c20c2` · `idERR_FATAL_INVALID_SHM_SEGCOUNT` · [Back to contents](#contents)

- **Description:** The max number of shared memory segments is invalid.
- **Cause:** The maximum of the segment count is 0.
- **Action:** Check SHM_MAX_SIZE and SHM_CHUNK_SIZE since the number of the max shared memory segments is calculated by SHM_MAX_SIZE / SHM_CHUNK_SIZE.

**`ERR-000C3`** · `0x000c30c3` · `idERR_FATAL_INVALID_ELEMENT_SIZE` · [Back to contents](#contents)

- **Description:** The number of elements in a chunk of a mempool is invalid.
- **Cause:** The number of elements in a chunk of a mempool is 0.
- **Action:** Please send a bug report to the vendor.

**`ERR-000C5`** · `0x000c50c5` · `idERR_FATAL_REGISTER_NEW_PROCESS_DISABLED` · [Back to contents](#contents)

- **Description:** A process can not access a database in a shared memory.
- **Cause:** Database is a invalid state to be accessed by a process.
- **Action:** Check the system process is shutting down or the state of a shared memory area.

**`ERR-000C7`** · `0x000c70c7` · `idERR_FATAL_REMOVE_SYSTEM_SHARED_MEMORY_SEGMENT` · [Back to contents](#contents)

- **Description:** The remove operation of a system shared memory segment is failed.
- **Cause:** There is a process to attach a system shared memory segment.
- **Action:** Check if there is a process to attach a system shared memory segment.

**`ERR-000C8`** · `0x000c80c8` · `idERR_FATAL_Invalid_SHM_DB_KEY` · [Back to contents](#contents)

- **Description:** When the SHM_DB_KEY value is 0, a shared memory database cannot be used. Set the SHM_DB_KEY property.
- **Cause:** SHM_DB_KEY value is 0.
- **Action:** Please set the SHM_DB_KEY property.

**`ERR-000CB`** · `0x000cb0cb` · `idERR_FATAL_NOT_OWNER_OF_SHARED_MEMORY` · [Back to contents](#contents)

- **Description:** Try to access a shared memory chunk which is not owned: SHMKEY is &lt;0%d&gt;.
- **Cause:** Try to access a shared memory chunk which is not owned.
- **Action:** Please check if there is already created shared memory associated with SHM_DB_KEY.

**`ERR-000CC`** · `0x000cc0cc` · `idERR_FATAL_CREATE_SYSTEM_SEGMENT` · [Back to contents](#contents)

- **Description:** Cannot create the system segment.
- **Cause:** Unavailable system resource.
- **Action:** Please check your system.

**`ERR-000D2`** · `0x000d20d2` · `idERR_FATAL_CHANGE_OWNER_OF_SHARED_MEMORY_SEGMENT` · [Back to contents](#contents)

- **Description:** Cannot change the owner of the shared memory segment.
- **Cause:** Failed to invoke the shmctl() function.
- **Action:** Verify that you have permission to access shared memory. Check the error number from the trace log and contact DBVM support.

**`ERR-01001`** · `0x01001001` · `idERR_ABORT_idnCharacterSetNotFound` · [Back to contents](#contents)

- **Description:** No character set was found.
- **Cause:** No character set was found.
- **Action:** Specify a valid value for the NLS_USE property.

**`ERR-01002`** · `0x01002002` · `idERR_ABORT_idnInvalidCharacter` · [Back to contents](#contents)

- **Description:** Invalid character in use.
- **Cause:** An invalid character is being used.
- **Action:** Verify that every character in the input string is a valid character.

**`ERR-01003`** · `0x01003003` · `idERR_ABORT_idnReachEnd` · [Back to contents](#contents)

- **Description:** Unexpected end of string.
- **Cause:** Unexpected end of string.
- **Action:** Verify that the form of the string is legal.

**`ERR-01004`** · `0x01004004` · `idERR_ABORT_idnNotFound` · [Back to contents](#contents)

- **Description:** Unable to find a string to search.
- **Cause:** The system failed to find a string to search.
- **Action:** Please send a bug report to the vendor.

**`ERR-01005`** · `0x01005005` · `idERR_ABORT_idnTooLarge` · [Back to contents](#contents)

- **Description:** The input string is too long.
- **Cause:** Internal server error. The input string is too long.
- **Action:** Please send a bug report to the vendor.

**`ERR-01006`** · `0x01006006` · `idERR_ABORT_idnLikeEscape` · [Back to contents](#contents)

- **Description:** Invalid use of escape characters in LIKE predicate.
- **Cause:** The server has detected the invalid use of escape characters in a LIKE predicate.
- **Action:** Verify that the use of escape characters in the LIKE predicate is syntactically correct.

**`ERR-01007`** · `0x01007007` · `idERR_ABORT_idaNullValue` · [Back to contents](#contents)

- **Description:** A NULL value is not allowed for this data type.
- **Cause:** This data type cannot have a NULL value.
- **Action:** Verify that there is no NULL value in the field.

**`ERR-01008`** · `0x01008008` · `idERR_ABORT_idaInvalidNumeric` · [Back to contents](#contents)

- **Description:** Unable to cast the string to the INTEGER type.
- **Cause:** It is impossible to cast the string to the INTEGER type.
- **Action:** Change the string appropriately.

**`ERR-01009`** · `0x01009009` · `idERR_ABORT_idaInvalidNibble` · [Back to contents](#contents)

- **Description:** Unable to cast the string to the NIBBLE type.
- **Cause:** It is impossible to cast the string to the NIBBLE type.
- **Action:** Change the string appropriately.

**`ERR-0100A`** · `0x0100a00a` · `idERR_ABORT_idaInvalidBytes` · [Back to contents](#contents)

- **Description:** Unable to cast the string to the BYTE type.
- **Cause:** It is impossible to cast the string to the BYTE type.
- **Action:** Change the string appropriately.

**`ERR-0100B`** · `0x0100b00b` · `idERR_ABORT_idaOverflow` · [Back to contents](#contents)

- **Description:** Value exceeds range supported by type.
- **Cause:** The value is out of the range supported by the type.
- **Action:** Change the input value so that it falls within the range of values supported by the given type.

**`ERR-0100C`** · `0x0100c00c` · `idERR_ABORT_idaDivideByZero` · [Back to contents](#contents)

- **Description:** Division by zero.
- **Cause:** An attempt is being made to divide a value by zero.
- **Action:** Verify that the value is not being divided by zero.

**`ERR-0100D`** · `0x0100d00d` · `idERR_ABORT_idaLengthOutbound` · [Back to contents](#contents)

- **Description:** Length exceeded.
- **Cause:** The data type length has been exceeded.
- **Action:** Verify that the length of the data type is correct.

**`ERR-0100E`** · `0x0100e00e` · `idERR_ABORT_idaPrecisionOutbound` · [Back to contents](#contents)

- **Description:** Precision exceeded.
- **Cause:** The precision of the data type has been exceeded.
- **Action:** Verify that the precision of the data type is correct.

**`ERR-0100F`** · `0x0100f00f` · `idERR_ABORT_idaScaleOutbound` · [Back to contents](#contents)

- **Description:** Scale exceeded.
- **Cause:** The scale of the data type has been exceeded.
- **Action:** Verify that the scale of the data type is correct.

**`ERR-01010`** · `0x01010010` · `idERR_ABORT_idaLargerThanPrecision` · [Back to contents](#contents)

- **Description:** Precision exceeded.
- **Cause:** The precision of the data type has been exceeded.
- **Action:** Verify that the precision of the data type is correct.

**`ERR-01011`** · `0x01011011` · `idERR_ABORT_idaInvalidParameter` · [Back to contents](#contents)

- **Description:** Invalid Argument.
- **Cause:** Invalid argument.
- **Action:** Verify that the arguments are valid in context.

**`ERR-01025`** · `0x01025025` · `idERR_ABORT_idc_MARSHAL_BUFFER_FULL` · [Back to contents](#contents)

- **Description:** Insufficient communication buffer.
- **Cause:** The communication buffer is not large enough.
- **Action:** Verify that the communication buffer size specified in the property file is greater than 64kB.

**`ERR-01026`** · `0x01026026` · `idERR_ABORT_idc_SOCKET_CLOSED` · [Back to contents](#contents)

- **Description:** Socket communication error.
- **Cause:** The socket of the client has already been closed.
- **Action:** Debug the client program.

**`ERR-01027`** · `0x01027027` · `idERR_ABORT_idc_ERR_FULL_IPC_CHANNEL` · [Back to contents](#contents)

- **Description:** No remaining IPC channels (MAX=&lt;0%d&gt;, USED=&lt;1%d&gt;, BUFSIZE=&lt;2%d&gt;).
- **Cause:** All IPC channels have been allocated to clients.
- **Action:** Use the INET/UNIX Domain channel or create more IPC channels.

**`ERR-01028`** · `0x01028028` · `idERR_ABORT_idc_SEM_INIT_OP` · [Back to contents](#contents)

- **Description:** Unable to invoke the semop() function as described by system semaphore properties.
- **Cause:** The semaphore might have been deleted.
- **Action:** Verify that the semaphore exists.

**`ERR-0102E`** · `0x0102e02e` · `idERR_ABORT_THR_CREATE_FAILED` · [Back to contents](#contents)

- **Description:** Failed to create a thread object.
- **Cause:** Internal Bug.
- **Action:** Please send a bug report to the vendor.

**`ERR-01030`** · `0x01030030` · `idERR_ABORT_idc_MARSHAL_FIND_FAIL` · [Back to contents](#contents)

- **Description:** Unable to find the specified unique marshal id.
- **Cause:** Internal Bug.
- **Action:** Please send a bug report to the vendor.

**`ERR-01031`** · `0x01031031` · `idERR_ABORT_IDU_MEMORY_INVALID_STATUS` · [Back to contents](#contents)

- **Description:** An error has been detected in the memory manager.
- **Cause:** Internal memory manager error.
- **Action:** Set the MEMORY_ALLOCATOR_USE_PRIVATE property to 0 and restart the server. For further information about this property, refer to the General Reference.

**`ERR-0103C`** · `0x0103c03c` · `idERR_ABORT_SysCreat` · [Back to contents](#contents)

- **Description:** Unable to invoke the create() function on [&lt;0%s&gt;].
- **Cause:** The system failed to create the file.
- **Action:** Verify that the storage manager has sufficient permission for the directory in which the file is created.

**`ERR-01040`** · `0x01040040` · `idERR_ABORT_SysWrite` · [Back to contents](#contents)

- **Description:** Unable to invoke the write() function on [&lt;0%s&gt;].
- **Cause:** The system failed to write data to the file due to a physical disk failure or a full disk.
- **Action:** Execute the fsck command to troubleshoot and fix any filesystem errors.

**`ERR-01043`** · `0x01043043` · `idERR_ABORT_Session_Closed` · [Back to contents](#contents)

- **Description:** The session has been closed by the server.
- **Cause:** The session has been closed by the server. This could be the result of a session timeout.
- **Action:** Check the altibase_boot.log file or other log files. Check the properties related to session timeout.

**`ERR-01044`** · `0x01044044` · `idERR_ABORT_Query_Timeout` · [Back to contents](#contents)

- **Description:** Client's query exceeded the execution time limit.
- **Cause:** The query ran for too long.
- **Action:** Check any properties related to session timeouts, and increase if necessary. Check the status of the system if the properties are set appropriately.

**`ERR-01047`** · `0x01047047` · `idERR_ABORT_idm_Id_Not_Found` · [Back to contents](#contents)

- **Description:** ID not found.
- **Cause:** The ID was not found.
- **Action:** Verify that the ID is valid.

**`ERR-01048`** · `0x01048048` · `idERR_ABORT_idm_Unable_To_Get_Attribute` · [Back to contents](#contents)

- **Description:** Unable to get idm attributes.
- **Cause:** Unable to get idm attributes.
- **Action:** Verify the id and attributes.

**`ERR-01049`** · `0x01049049` · `idERR_ABORT_idm_Unable_To_Set_Attribute` · [Back to contents](#contents)

- **Description:** Unable to set idm attributes.
- **Cause:** Unable to set idm attributes.
- **Action:** Verify the id and attributes.

**`ERR-0104B`** · `0x0104b04b` · `idERR_ABORT_idp_NameNotFound` · [Back to contents](#contents)

- **Description:** Unable to find the property name [&lt;0%s&gt;].
- **Cause:** The specified property name is not registered in the system.
- **Action:** Check the property name.

**`ERR-0104C`** · `0x0104c04c` · `idERR_ABORT_idp_RangeOverflow` · [Back to contents](#contents)

- **Description:** Property value overflow [&lt;0%s&gt;].
- **Cause:** The specified property value exceeded the allowable range.
- **Action:** Refer to the General Reference, and enter a property value that falls within the range.

**`ERR-0104D`** · `0x0104d04d` · `idERR_ABORT_idp_NoSuchEntry` · [Back to contents](#contents)

- **Description:** The entry [&lt;1%d&gt;] of the property [&lt;0%s&gt;] does not exist.
- **Cause:** The specified property entry does not exist.
- **Action:** Check whether the property entry exists.

**`ERR-0104E`** · `0x0104e04e` · `idERR_ABORT_idp_ReadOnlyEntry` · [Back to contents](#contents)

- **Description:** The property [&lt;0%s&gt;] is read-only.
- **Cause:** The specified property entry cannot be modified.
- **Action:** Refer to the specification of the property.

**`ERR-0104F`** · `0x0104f04f` · `idERR_ABORT_idp_NotReadOnly` · [Back to contents](#contents)

- **Description:** The property [&lt;0%s&gt;] is not read-only.
- **Cause:** Internal Error.
- **Action:** Please send a bug report to the vendor.

**`ERR-01050`** · `0x01050050` · `idERR_ABORT_idu_NotFoundLicenseFile` · [Back to contents](#contents)

- **Description:** License File does not exist.
- **Cause:** License file does not exist.
- **Action:** Install a valid license.

**`ERR-01051`** · `0x01051051` · `idERR_ABORT_IDU_MEMORY_ALLOCATION` · [Back to contents](#contents)

- **Description:** Memory [&lt;0%s&gt;] failed.
- **Cause:** Insufficient memory.
- **Action:** Verify that the system has enough memory.

**`ERR-01052`** · `0x01052052` · `idERR_ABORT_SysOpen` · [Back to contents](#contents)

- **Description:** Unable to invoke the open() function on [&lt;0%s&gt;].
- **Cause:** The system failed to open the file.
- **Action:** Verify that the file exists and that the operating system has not already opened the maximum possible number of files.

**`ERR-01053`** · `0x01053053` · `idERR_ABORT_SyncError` · [Back to contents](#contents)

- **Description:** Failed to sync a file for [&lt;0%s&gt;].
- **Cause:** Failed to invoke the sync() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-01054`** · `0x01054054` · `idERR_ABORT_ASYNC_IO_FAILED` · [Back to contents](#contents)

- **Description:** AIO operation failed [&lt;0%d&gt;].
- **Cause:** The asynchronous I/O operation timed out.
- **Action:** Please check the files on which operation was to occur.

**`ERR-01055`** · `0x01055055` · `idERR_ABORT_ASYNC_IO_READ_FAILED` · [Back to contents](#contents)

- **Description:** AIO read operation failed [&lt;0%d&gt;].
- **Cause:** The asynchronous I/O read operation failed.
- **Action:** Please check the files to be read.

**`ERR-01056`** · `0x01056056` · `idERR_ABORT_ASYNC_IO_WRITE_FAILED` · [Back to contents](#contents)

- **Description:** AIO write operation failed [&lt;0%d&gt;].
- **Cause:** The asynchronous I/O write operation failed.
- **Action:** Please check the files which could not be written to.

**`ERR-01057`** · `0x01057057` · `idERR_ABORT_ASYNC_IO_RETURN_FAILED` · [Back to contents](#contents)

- **Description:** AIO return operation failed [&lt;0%d&gt;].
- **Cause:** The asynchronous I/O aio_return() operation failed.
- **Action:** Please check the files on which operation was to occur.

**`ERR-01058`** · `0x01058058` · `idERR_ABORT_DISK_SPACE_EXHAUSTED` · [Back to contents](#contents)

- **Description:** Failed to create, extend or sync a file (Name : &lt;0%s&gt;, Start Offset : &lt;1%d&gt;, Write Size : &lt;2%d&gt; ).
- **Cause:** The disk space or the user's disk quota has been exhausted.
- **Action:** Increase the disk space or the user's quota for the log file, memory db file, or disk tablespace datafile.

**`ERR-01059`** · `0x01059059` · `idERR_ABORT_EXCEED_FILE_SIZE_LIMIT` · [Back to contents](#contents)

- **Description:** Failed to increase size of file ( Name : &lt;0%s&gt;, Start Offset : &lt;1%d&gt;, Write Size : &lt;2%d&gt; ).
- **Cause:** An attempt to increase the data file size exceeded the file size limit of the process or the maximum file size allowed by the operating system.
- **Action:** Change the system file size limit.

**`ERR-0105A`** · `0x0105a05a` · `idERR_ABORT_EXCEED_OPEN_FILE_LIMIT` · [Back to contents](#contents)

- **Description:** Failed to create file( Name : &lt;0%s&gt;, Start Offset : &lt;1%d&gt;, Write size : &lt;2%d&gt; ).
- **Cause:** The limit on the total number of open files for the system or the maximum number of file descriptors has been reached.
- **Action:** Close open files that are not in use or change system properties.

**`ERR-0105B`** · `0x0105b05b` · `idERR_ABORT_IDU_FILE_INVALID_PATH` · [Back to contents](#contents)

- **Description:** Invalid directory path.
- **Cause:** A corresponding directory object does not exist.
- **Action:** Correct the directory object parameter or create a corresponding directory object with the CREATE DIRECTORY command.

**`ERR-0105C`** · `0x0105c05c` · `idERR_ABORT_IDU_FILE_INVALID_FILEHANDLE` · [Back to contents](#contents)

- **Description:** Invalid file handle.
- **Cause:** A file handle was specified for which no corresponding open file exists.
- **Action:** Verify that the file handle is a value returned from a call to FOPEN.

**`ERR-0105D`** · `0x0105d05d` · `idERR_ABORT_IDU_FILE_INVALID_OPERATION` · [Back to contents](#contents)

- **Description:** Invalid file operation.
- **Cause:** An attempt was made to read from a file or directory that does not exist, or file or directory access was denied by the operating system.
- **Action:** Verify the file and directory access privileges on the file system, and, if reading, verify that the file exists.

**`ERR-0105E`** · `0x0105e05e` · `idERR_ABORT_IDU_FILE_DELETE_FAILED` · [Back to contents](#contents)

- **Description:** File remove operation failed.
- **Cause:** An attempt to delete a file was refused by the operating system.
- **Action:** Verify that the file exists and that delete privileges have been granted for the directory and the file.

**`ERR-0105F`** · `0x0105f05f` · `idERR_ABORT_IDU_FILE_RENAME_FAILED` · [Back to contents](#contents)

- **Description:** File rename operation failed.
- **Cause:** A file rename attempt was refused by the operating system, either because the source or destination directory does not exist or is inaccessible, the source file isn't accessible, or a file with that name already exists.
- **Action:** Verify that the source file, source directory, and destination directory exist and are accessible, and that no file with the desired name already exists.

**`ERR-01060`** · `0x01060060` · `idERR_ABORT_IDU_FILE_NO_DATA_FOUND` · [Back to contents](#contents)

- **Description:** No data found in file.
- **Cause:** Cannot read any data from the file.
- **Action:** Check whether the file is empty or the position has reached end-of-file.

**`ERR-01061`** · `0x01061061` · `idERR_ABORT_IDU_FILE_READ_ERROR` · [Back to contents](#contents)

- **Description:** File read error.
- **Cause:** An attempt to read from a file failed.
- **Action:** Verify that the file exists, that it is accessible, and that it is open in read mode.

**`ERR-01062`** · `0x01062062` · `idERR_ABORT_IDU_FILE_WRITE_ERROR` · [Back to contents](#contents)

- **Description:** File write error.
- **Cause:** Failed to write to a file.
- **Action:** Verify that the file exists, that it is accessible, and that it is open in write or append mode.

**`ERR-01063`** · `0x01063063` · `idERR_ABORT_MESSAGE_OVERFLOW` · [Back to contents](#contents)

- **Description:** Message too long.
- **Cause:** The message to be processed is too long.
- **Action:** Make the message length shorter than 2^61.

**`ERR-01066`** · `0x01066066` · `idERR_ABORT_idp_Value_Convert_Error` · [Back to contents](#contents)

- **Description:** The property [&lt;0%s&gt;] value [&lt;1%s&gt;] cannot be converted.
- **Cause:** The data format is invalid.
- **Action:** Enter a valid data format.

**`ERR-01067`** · `0x01067067` · `idERR_ABORT_MAX_MEM_SIZE_EXCEED` · [Back to contents](#contents)

- **Description:** The memory size allocated for the statement has exceeded the maximum limit ( Name : &lt;0%s&gt;, Wanted Memory Size : &lt;1%lu&gt;, Max size : &lt;2%lu&gt; ).
- **Cause:** The memory size allocated for the statement has exceeded the maximum limit.
- **Action:** Increase the XXXXXXX_STMT_MEMORY_MAXIMUM property value.

**`ERR-01068`** · `0x01068068` · `idERR_ABORT_QUEUE_EMPTY` · [Back to contents](#contents)

- **Description:** Queue empty.
- **Cause:** Queue empty.
- **Action:** Internal error.

**`ERR-01069`** · `0x01069069` · `idERR_ABORT_QUEUE_FULL` · [Back to contents](#contents)

- **Description:** Queue full.
- **Cause:** Queue full.
- **Action:** Internal error.

**`ERR-0106A`** · `0x0106a06a` · `idERR_ABORT_Query_Canceled` · [Back to contents](#contents)

- **Description:** Query canceled by client.
- **Cause:** The query has been canceled by the client.
- **Action:** No action is necessary.

**`ERR-0106B`** · `0x0106b06b` · `idERR_ABORT_Session_Disconnected` · [Back to contents](#contents)

- **Description:** The session has been disconnected by the client.
- **Cause:** The session has been disconnected by the client.
- **Action:** No action is necessary.

**`ERR-0106C`** · `0x0106c06c` · `idERR_ABORT_Invalid_Profile_State` · [Back to contents](#contents)

- **Description:** The query profile has already been activated. Turn it off first.
- **Cause:** The query profile has already been activated.
- **Action:** Query profiling is already enabled so no further action is required. However, if the value of the QUERY_PROF_FLAG property must be changed, first set the value to 0 and then set it to the desired value.

**`ERR-0106F`** · `0x0106f06f` · `idERR_ABORT_BY_RECOVERY_TEST` · [Back to contents](#contents)

- **Description:** Recovery Test Abort Error.
- **Cause:** The recovery test resulted in an abort error.
- **Action:** Internal error.

**`ERR-01073`** · `0x01073073` · `idERR_ABORT_GPKI_API_Init` · [Back to contents](#contents)

- **Description:** GPKI_API_Init error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01074`** · `0x01074074` · `idERR_ABORT_GPKI_API_GetVersion` · [Back to contents](#contents)

- **Description:** GPKI_API_GetVersion error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01075`** · `0x01075075` · `idERR_ABORT_GPKI_API_Finish` · [Back to contents](#contents)

- **Description:** GPKI_API_Finish error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01076`** · `0x01076076` · `idERR_ABORT_GPKI_STORAGE_ReadCert` · [Back to contents](#contents)

- **Description:** GPKI_STORAGE_ReadCert error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01077`** · `0x01077077` · `idERR_ABORT_GPKI_STORAGE_ReadPriKey` · [Back to contents](#contents)

- **Description:** GPKI_STORAGE_ReadPriKey error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01078`** · `0x01078078` · `idERR_ABORT_GPKI_PRIKEY_CheckKeyPair` · [Back to contents](#contents)

- **Description:** GPKI_PRIKEY_CheckKeyPair error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01079`** · `0x01079079` · `idERR_ABORT_GPKI_CRYPT_GenRandom` · [Back to contents](#contents)

- **Description:** GPKI_CRYPT_GenRandom error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-0107A`** · `0x0107a07a` · `idERR_ABORT_GPKI_VersionMismatched` · [Back to contents](#contents)

- **Description:** Version mismatch error.
- **Cause:** The GPKI module version is different from that of the client.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-0107B`** · `0x0107b07b` · `idERR_ABORT_GPKI_BINSTR_SetData` · [Back to contents](#contents)

- **Description:** GPKI_BINSTR_SetData error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-0107C`** · `0x0107c07c` · `idERR_ABORT_GPKI_CMS_MakeSignedAndEnvData` · [Back to contents](#contents)

- **Description:** GPKI_CMS_MakeSignedAndEnvData error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-0107D`** · `0x0107d07d` · `idERR_ABORT_GPKI_CRYPT_GetKeyAndIV` · [Back to contents](#contents)

- **Description:** GPKI_CRYPT_GetKeyAndIV error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-0107E`** · `0x0107e07e` · `idERR_ABORT_GPKI_CMS_ProcessSignedAndEnvData` · [Back to contents](#contents)

- **Description:** GPKI_CMS_ProcessSignedAndEnvData error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-0107F`** · `0x0107f07f` · `idERR_ABORT_GPKI_CERT_Verify` · [Back to contents](#contents)

- **Description:** GPKI_CERT_Verify error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01080`** · `0x01080080` · `idERR_ABORT_GPKI_CERT_Load` · [Back to contents](#contents)

- **Description:** GPKI_CERT_Load error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01081`** · `0x01081081` · `idERR_ABORT_GPKI_CERT_GetSubjectName` · [Back to contents](#contents)

- **Description:** GPKI_CERT_GetSubjectName error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01082`** · `0x01082082` · `idERR_ABORT_GPKI_CERT_Unload` · [Back to contents](#contents)

- **Description:** GPKI_CERT_Unload error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01083`** · `0x01083083` · `idERR_ABORT_GPKI_ValueMismatched` · [Back to contents](#contents)

- **Description:** Value mismatch error.
- **Cause:** The random value is different from that of the client.
- **Action:** Check the GPKI module version.

**`ERR-01084`** · `0x01084084` · `idERR_ABORT_GPKI_CRYPT_Encrypt` · [Back to contents](#contents)

- **Description:** GPKI_CRYPT_Encrypt error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01085`** · `0x01085085` · `idERR_ABORT_GPKI_CypherTextTooLong` · [Back to contents](#contents)

- **Description:** CypherTextTooLong error.
- **Cause:** The cyphertext is too long.
- **Action:** Please send a bug report to the vendor.

**`ERR-01086`** · `0x01086086` · `idERR_ABORT_GPKI_CRYPT_Decrypt` · [Back to contents](#contents)

- **Description:** GPKI_CRYPT_Decrypt error: [&lt;0%d&gt;].
- **Cause:** The GPKI module failed to call the function.
- **Action:** Check the error number from the altibase_boot.log file and refer to the GPKI Manual.

**`ERR-01087`** · `0x01087087` · `idERR_ABORT_GPKI_PlainTextTooLong` · [Back to contents](#contents)

- **Description:** PlainTextTooLong error.
- **Cause:** The plaintext is too long.
- **Action:** Please send a bug report to the vendor.

**`ERR-01088`** · `0x01088088` · `idERR_ABORT_GPKI_dlopen` · [Back to contents](#contents)

- **Description:** dlopen error [&lt;0%s&gt;].
- **Cause:** dlopen error.
- **Action:** Check the shared library.

**`ERR-01089`** · `0x01089089` · `idERR_ABORT_GPKI_dlsym` · [Back to contents](#contents)

- **Description:** dlsym error.
- **Cause:** dlsym error.
- **Action:** Check the shared library.

**`ERR-0108A`** · `0x0108a08a` · `idERR_ABORT_GPKI_dlclose` · [Back to contents](#contents)

- **Description:** dlclose error.
- **Cause:** dlclose error.
- **Action:** Check the shared library.

**`ERR-0108B`** · `0x0108b08b` · `idERR_ABORT_CannotShrinkFile` · [Back to contents](#contents)

- **Description:** The data file size cannot be shrunk.
- **Cause:** The data file size cannot be shrunk.
- **Action:** Change the desired data file size setting.

**`ERR-0108D`** · `0x0108d08d` · `idERR_ABORT_idu_InvalidLicense` · [Back to contents](#contents)

- **Description:** License invalid or expired.
- **Cause:** The license is invalid or has expired.
- **Action:** Install a valid license.

**`ERR-0108E`** · `0x0108e08e` · `idERR_ABORT_idu_UNLOAD_ERROR` · [Back to contents](#contents)

- **Description:** [&lt;0%s&gt;] module unload error.
- **Cause:** Dlclose error.
- **Action:** Check the error number from the altibase_boot.log file and take appropriate action.

**`ERR-0108F`** · `0x0108f08f` · `idERR_ABORT_MODULE_IS_NOT_LOADED` · [Back to contents](#contents)

- **Description:** [&lt;0%s&gt;] module not loaded.
- **Cause:** A module is not loaded.
- **Action:** Check the error number from the altibase_boot.log file and take appropriate action.

**`ERR-01090`** · `0x01090090` · `idERR_ABORT_FINALIZE_ERROR` · [Back to contents](#contents)

- **Description:** [&lt;0%s&gt;] : cannot finalize module.
- **Cause:** Failed to finalize.
- **Action:** Check the error number from the altibase_boot.log file and take appropriate action.

**`ERR-01091`** · `0x01091091` · `idERR_ABORT_CannotOpenDir` · [Back to contents](#contents)

- **Description:** The system failed to open the directory.
- **Cause:** The system failed to open the directory.
- **Action:** Check the error number from the altibase_boot.log file and take appropriate action.

**`ERR-01092`** · `0x01092092` · `idERR_ABORT_INVALID_CHARACTER` · [Back to contents](#contents)

- **Description:** character conversion error.
- **Cause:** The source data abnormally terminated in the middle of a multibyte character.
- **Action:** Use a complete multibyte character.

**`ERR-01093`** · `0x01093093` · `idERR_ABORT_PARTIAL_MULTIBYTE_CHARACTER` · [Back to contents](#contents)

- **Description:** partial multibyte character.
- **Cause:** A partial multibyte character was found at the end of the input.
- **Action:** Use a complete multibyte character.

**`ERR-01094`** · `0x01094094` · `idERR_ABORT_BUFFER_SIZE_TOO_SMALL` · [Back to contents](#contents)

- **Description:** buffer too small to hold the converted characters.
- **Cause:** The buffer is not large enough to hold the value.
- **Action:** Please send a bug report to the vendor.

**`ERR-01095`** · `0x01095095` · `idERR_ABORT_DATA_LOSS_IN_CONVERSION` · [Back to contents](#contents)

- **Description:** Character data loss in conversion from NCHAR to CHAR.
- **Cause:** When character set conversion happens between CHAR and NCHAR either implicitly or explicitly, some characters are lost due to unmapped characters in the destination character set.
- **Action:** Verify that all characters can be mapped to the destination character set, or set NLS_NCHAR_CONV_EXCP to false.

**`ERR-01096`** · `0x01096096` · `idERR_ABORT_FILE_OPEN` · [Back to contents](#contents)

- **Description:** Unable to open a file [&lt;0%s&gt;].
- **Cause:** The path or filename is invalid, or the storage manager does not have permission to open the file.
- **Action:** Verify that the path and filename are correct and that you have read/write permission for the file.

**`ERR-01097`** · `0x01097097` · `idERR_ABORT_FILE_CLOSE` · [Back to contents](#contents)

- **Description:** Unable to close file.
- **Cause:** An invalid file handle was specified.
- **Action:** Please send a bug report to the vendor.

**`ERR-01098`** · `0x01098098` · `idERR_ABORT_idp_Property_NotFound` · [Back to contents](#contents)

- **Description:** Unable to find the property [SID=&lt;0%s&gt;, Name=&lt;%1s&gt;].
- **Cause:** The specified property is not registered in the system.
- **Action:** Verify that the specified property is registered in the system.

**`ERR-01099`** · `0x01099099` · `idERR_ABORT_idp_Value_Accept_Error` · [Back to contents](#contents)

- **Description:** The property [&lt;0%s&gt;] value [&lt;1%s&gt;] is not acceptable.
- **Cause:** The data format is invalid.
- **Action:** Enter a valid data format.

**`ERR-0109A`** · `0x0109a09a` · `idERR_ABORT_idp_Initialize_Error` · [Back to contents](#contents)

- **Description:** Property initialization failed.
- **Cause:** A property is set to an invalid value.
- **Action:** Identify and correct the mis-configured property.

**`ERR-0109B`** · `0x0109b09b` · `idERR_ABORT_SysSeek` · [Back to contents](#contents)

- **Description:** Unable to invoke the seek() function on [&lt;0%s&gt;].
- **Cause:** The system failed to write data to the file due to a physical disk failure or a full disk.
- **Action:** Execute the fsck command to troubleshoot and fix any filesystem errors.

**`ERR-0109C`** · `0x0109c09c` · `idERR_ABORT_ART` · [Back to contents](#contents)

- **Description:** Error generated by Automatic Recovery Test(ART).
- **Cause:** Automatic recovery test generated an abort error.
- **Action:** You may safely ignore this error.

**`ERR-0109D`** · `0x0109d09d` · `idERR_ABORT_InsufficientMemory` · [Back to contents](#contents)

- **Description:** Insufficient memory.
- **Cause:** Insufficient memory.
- **Action:** Verify that the system has enough available memory.

**`ERR-0109E`** · `0x0109e09e` · `idERR_ABORT_InternalServerError` · [Back to contents](#contents)

- **Description:** Internal server error.
- **Cause:** An unexpected internal server error has occurred.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-0109F`** · `0x0109f09f` · `idERR_ABORT_IDX_LIBRARY_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Library file for external procedure/function not found : &lt;0%s&gt;&lt;1%s&gt;&lt;2%s&gt;.
- **Cause:** The library file for the external procedure/function was not found.
- **Action:** Verify that the specified library file exists in the library path.

**`ERR-010A0`** · `0x010a00a0` · `idERR_ABORT_IDX_FUNCTION_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Function for external procedure/function not found.
- **Cause:** A user-defined function for the external procedure/function was not found in the library.
- **Action:** Verify that the specified function exists in the library file.

**`ERR-010A1`** · `0x010a10a1` · `idERR_ABORT_IDX_ENTRY_FUNCTION_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Entry function for external procedure/function not found.
- **Cause:** An entry function for the external procedure/function was not found in the library.
- **Action:** Add the entry function to the library file.

**`ERR-010A2`** · `0x010a20a2` · `idERR_ABORT_IDX_INVALID_PROPERTY_MANIPULATION` · [Back to contents](#contents)

- **Description:** Invalid manipulation on a parameter property value of a parameter.
- **Cause:** There was an invalid manipulation of a parameter��s property value.
- **Action:** Check the function in the library.

**`ERR-010A3`** · `0x010a30a3` · `idERR_ABORT_IDX_AGENT_PROCESS_FAILURE` · [Back to contents](#contents)

- **Description:** Failed to start an agent process.
- **Cause:** Failed to create or start an agent.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-010A4`** · `0x010a40a4` · `idERR_ABORT_IDX_CALL_PROCEDURE_FAILURE` · [Back to contents](#contents)

- **Description:** Failed to call external procedure/function.
- **Cause:** Failed to call the specified external procedure/function.
- **Action:** Check the external procedure definition.

**`ERR-010A5`** · `0x010a50a5` · `idERR_ABORT_IDX_AGENT_CONNECTION_FAILURE` · [Back to contents](#contents)

- **Description:** Failed to connect to the agent : &lt;0%s&gt;.
- **Cause:** Failed to connect to the agent.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-010A6`** · `0x010a60a6` · `idERR_ABORT_IDX_AGENT_CONNECTION_LOST` · [Back to contents](#contents)

- **Description:** Connection to the agent has been lost.
- **Cause:** Connection to the agent has been lost.
- **Action:** Check the trace logs of the agent.

**`ERR-010A9`** · `0x010a90a9` · `idERR_ABORT_DOUBLEFREE` · [Back to contents](#contents)

- **Description:** Tried to free a memory block already freed.
- **Cause:** Thread count has reached the limit.
- **Action:** Increase the MAX_THREAD_COUNT property.

**`ERR-010AA`** · `0x010aa0aa` · `idERR_ABORT_DISK_OR_DEVICE_BUSY` · [Back to contents](#contents)

- **Description:** Disk or device busy ( Name : &lt;0%s&gt;, Start Offset : &lt;1%d&gt;, Write Size : &lt;2%d&gt; ).
- **Cause:** The disk space or the user's disk quota has been exhausted.
- **Action:** Increase the disk space or the user's quota for the log file, memory db file, or disk tablespace datafile.

**`ERR-010AE`** · `0x010ae0ae` · `idERR_ABORT_already_created` · [Back to contents](#contents)

- **Description:** The shared memory region is already in use.
- **Cause:** The shared memory region is already in use.
- **Action:** Please change the shared memory key value to a different value.

**`ERR-010AF`** · `0x010af0af` · `idERR_ABORT_SysShmGet` · [Back to contents](#contents)

- **Description:** Failed to invoke the shmget() system function.
- **Cause:** The system failed to allocate a new shared memory region due to the lack of resources on the system.
- **Action:** Please adjust parameters in order to obtain sufficient shared memory resources.

**`ERR-010B2`** · `0x010b20b2` · `idERR_ABORT_No_More_Shm_Key` · [Back to contents](#contents)

- **Description:** Unable to find an available shared memory key.
- **Cause:** No more shared memory keys are available.
- **Action:** Please remove all of the shared memory regions and try again.

**`ERR-010B3`** · `0x010b30b3` · `idERR_ABORT_NoMore_SHM_Page` · [Back to contents](#contents)

- **Description:** Insufficient memory for database.
- **Cause:** The system failed to increase the amount of memory because the database was created in a shared memory region.
- **Action:** Please shut down the database and make sure that the system has sufficient memory using xdbshmutil.

**`ERR-010B4`** · `0x010b40b4` · `idERR_ABORT_Shm_Max_Size` · [Back to contents](#contents)

- **Description:** A shared memory size consumed excceds the size than expected.
- **Cause:** The shared memory size property value is less than the size which the process needs.
- **Action:** Please increase the size of the shared memory property.

**`ERR-010C0`** · `0x010c00c0` · `idERR_ABORT_REQUEST_PROCESS_FAILURE` · [Back to contents](#contents)

- **Description:** The process to deal with a request asked by the current process is dead.
- **Cause:** The process to deal with a request is dead.
- **Action:** Please send a bug report to the vendor.

**`ERR-010C1`** · `0x010c10c1` · `idERR_ABORT_LATCH_TIMEOUT` · [Back to contents](#contents)

- **Description:** Timeout happens while trying to do latch.
- **Cause:** There is a thread or process acquiring a latch for long time.
- **Action:** Check which a process or thread get a latch for a long time.

**`ERR-010C9`** · `0x010c90c9` · `idERR_ABORT_Invalid_Process_ID` · [Back to contents](#contents)

- **Description:** The process ID is invalid.
- **Cause:** There is no process in XDB processes.
- **Action:** Please check if the process ID is valid.

**`ERR-010CA`** · `0x010ca0ca` · `idERR_ABORT_Invalid_Thread_ID` · [Back to contents](#contents)

- **Description:** The thread ID is invalid.
- **Cause:** There is no thread in XDB processes.
- **Action:** Please check if the thread ID is valid.

**`ERR-010CD`** · `0x010cd0cd` · `idERR_ABORT_SET_LATCH_STACK_OVERFLOW` · [Back to contents](#contents)

- **Description:** Set latch stack overflow happens while trying to lock table.
- **Cause:** There are too many table locks acquired in a transaction.
- **Action:** Reduce a table count referenced in a transaction (Maximum table count in a transaction is 128 in LOCK_MGR_TYPE=1).

**`ERR-010CE`** · `0x010ce0ce` · `idERR_ABORT_IDU_MEMORY_DEALLOCATION` · [Back to contents](#contents)

- **Description:** Memory deallocation failed.
- **Cause:** System call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-010CF`** · `0x010cf0cf` · `idERR_ABORT_IDX_AGENT_CONNECTION_LOST_WHILE_RECV` · [Back to contents](#contents)

- **Description:** Connection to the agent has been lost while receiving (step : &lt;0%d&gt;).
- **Cause:** Connection to the agent has been lost while receiving.
- **Action:** Check the trace logs of the agent.

**`ERR-010D0`** · `0x010d00d0` · `idERR_ABORT_IDX_AGENT_CONNECTION_LOST_WHILE_SEND` · [Back to contents](#contents)

- **Description:** Connection to the agent has been lost while sending (step : &lt;0%d&gt;).
- **Cause:** Connection to the agent has been lost while sending.
- **Action:** Check the trace logs of the agent.

**`ERR-010D1`** · `0x010d10d1` · `idERR_ABORT_IDX_AGENT_CONNECTION_LOST_BY_PEER` · [Back to contents](#contents)

- **Description:** Connection to the agent has been lost by peer (step : &lt;0%d&gt;, Read Count : &lt;1%d&gt;, Buffer Size : &lt;2%d&gt;).
- **Cause:** Connection to the agent has been lost by peer.
- **Action:** Check the trace logs of the agent.

**`ERR-010D3`** · `0x010d30d3` · `idERR_ABORT_IDU_SHM_INCOMPATIBLE_CONFIG` · [Back to contents](#contents)

- **Description:** Incompatible changes to the shared memory configuration have been detected.  Previously =&gt; [ SHM Chunk Size = &lt;0%u&gt;, SHM Max Chunk Count = &lt;1%lu&gt; ]  Now =&gt; [ SHM Chunk Size = &lt;2%u&gt;, SHM Max Chunk Count = &lt;3%lu&gt; ].
- **Cause:** Some of the shared memory configuration have been changed and the changes require the database to be reloaded into the shared memory.
- **Action:** Clear the shared memory by issuing xdbshmutil -e command and start the server again.

**`ERR-010D4`** · `0x010d40d4` · `idERR_ABORT_INVALID_ENCRYPTED_TEXT` · [Back to contents](#contents)

- **Description:** Malformed or corrupted wrapped unit.
- **Cause:** The format of the wrapped unit being compiled is not understood by the compiler. This may be because the unit was edited or modified after it was wrapped.
- **Action:** Rewrap the unit.

**`ERR-010D5`** · `0x010d50d5` · `idERR_ABORT_PERSSYS_CREATE_FAILED` · [Back to contents](#contents)

- **Description:** Could not create persistent system chunk.
- **Cause:** System chunk of persistent memory manager could not be created.
- **Action:** Cleanup shared memory and try again, or change system chunk key.

**`ERR-010D6`** · `0x010d60d6` · `idERR_ABORT_PERSSYS_MAP_FAILED` · [Back to contents](#contents)

- **Description:** Could not map persistent system chunk.
- **Cause:** System chunk of persistent memory manager could not be mapped.
- **Action:** Cleanup shared memory and try again, or change system chunk key.

**`ERR-010D7`** · `0x010d70d7` · `idERR_ABORT_PERS_SHM_FULL` · [Back to contents](#contents)

- **Description:** Amount of shared memory reached system limit.
- **Cause:** Amount of shared memory reached system limit.
- **Action:** Cleanup shared memory, or modify kernel parameters to increase shared memory limit.

**`ERR-010D8`** · `0x010d80d8` · `idERR_ABORT_PERS_CLEANUP_FAILED` · [Back to contents](#contents)

- **Description:** Could not cleanup shared memory chunks.
- **Cause:** Shared memory cleanup failed.
- **Action:** Remove persistent system chunk manually.

**`ERR-010D9`** · `0x010d90d9` · `idERR_ABORT_PERS_ATTACH_FAILED` · [Back to contents](#contents)

- **Description:** Could not attach shared memory chunk &lt;0%d&gt;(&lt;1%d&gt;,&lt;2%d&gt;) : &lt;3%d&gt;.
- **Cause:** Shared memory attach data chunk failed.
- **Action:** Remove persistent system chunk and try again.

**`ERR-010DA`** · `0x010da0da` · `idERR_ABORT_PERS_INVALID_CHUNK` · [Back to contents](#contents)

- **Description:** Chunk &lt;0%d&gt; is invalid.
- **Cause:** Shared memory attach data chunk failed.
- **Action:** Remove persistent system chunk and try again.

**`ERR-010DB`** · `0x010db0db` · `idERR_ABORT_PERS_INVALID_ADDRESS` · [Back to contents](#contents)

- **Description:** Could not access [&lt;0%d&gt;][&lt;1%x&gt;], which is not in [&lt;2%d&gt;][&lt;3%x&gt;].
- **Cause:** Invalid access of memory.
- **Action:** Remove persistent system chunk and try again.

**`ERR-010DC`** · `0x010dc0dc` · `idERR_ABORT_PERSSYS_NOT_MINE` · [Back to contents](#contents)

- **Description:** System chunk was created by other user.
- **Cause:** Other user has created a chunk with SHM_PERS_KEY.
- **Action:** Change the property SHM_PERS_KEY and try again.

**`ERR-010DD`** · `0x010dd0dd` · `idERR_ABORT_FILENAME_TOO_LONG` · [Back to contents](#contents)

- **Description:** The filename is too long [&lt;0%s&gt;].
- **Cause:** The filename is too long.
- **Action:** Shorten the filename.

**`ERR-010DE`** · `0x010de0de` · `idERR_ABORT_FILE_ALREADY_EXIST` · [Back to contents](#contents)

- **Description:** The file already exists [&lt;0%s&gt;].
- **Cause:** The file already exists.
- **Action:** Try another filename.

**`ERR-010DF`** · `0x010df0df` · `idERR_ABORT_INVALID_ACCESS` · [Back to contents](#contents)

- **Description:** Access denied [&lt;0%s&gt;].
- **Cause:** The file cannot be accessed.
- **Action:** Verify the permission of the file, or the parent directory.

**`ERR-010E0`** · `0x010e00e0` · `idERR_ABORT_NO_SUCH_FILE` · [Back to contents](#contents)

- **Description:** No such file exists [&lt;0%s&gt;].
- **Cause:** The file does not exist.
- **Action:** Verify that the path and the filename are correct.

**`ERR-010E1`** · `0x010e10e1` · `idERR_ABORT_WRONG_Profile_Flag` · [Back to contents](#contents)

- **Description:** The value of QUERY_PROF_FLAG property exceeds the maximum value(&lt;0%d&gt;).
- **Cause:** The current value of QUERY_PROF_FLAG property exceeds the maximum value 63.
- **Action:** Modify the value of QUERY_PROF_FLAG property to be less than or equal to 63.

**`ERR-010EB`** · `0x010eb0eb` · `idERR_ABORT_NOT_SUPPORT_FALLOCATE` · [Back to contents](#contents)

- **Description:** The operation is not supported by the filesystem(or kernel) (&lt;0%s&gt;).
- **Cause:** The filesystem(or kernel) containing the file does not support this operation.
- **Action:** Set the LOG_CREATE_METHOD property value to 0 and restart the server.

**`ERR-010EC`** · `0x010ec0ec` · `idERR_ABORT_Sysfallocate` · [Back to contents](#contents)

- **Description:** Unable to invoke the fallocate() function on [&lt;0%s&gt;].
- **Cause:** The system failed to call the fallocate() function.
- **Action:** Set the LOG_CREATE_METHOD property value to 0 and restart the server.

**`ERR-010ED`** · `0x010ed0ed` · `idERR_ABORT_InternalServerErrorWithString` · [Back to contents](#contents)

- **Description:** Internal server error ( &lt;0%s&gt; ).
- **Cause:** An unexpected internal server error has occurred.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-010EE`** · `0x010ee0ee` · `idERR_ABORT_IDU_MEMORY_INVALID_SET_STATUS` · [Back to contents](#contents)

- **Description:** An error has been detected in the memory manager. [&lt;0%s&gt;].
- **Cause:** Internal memory manager error.
- **Action:** Set the MEMORY_ALLOCATOR_USE_PRIVATE property to 0 and restart the server. Check the error number from the trace log and contact DBVM support.

**`ERR-02000`** · `0x02000000` · `idERR_IGNORE_NoError` · [Back to contents](#contents)

- **Description:** No ID module error.
- **Cause:** This is not an error.
- **Action:** You may safely ignore this message.

**`ERR-02016`** · `0x02016016` · `idERR_IGNORE_idc_CHANNEL_OPEN_FAILED` · [Back to contents](#contents)

- **Description:** Unable to open a communication channel because none has been created.
- **Cause:** Failed to open a communication channel because no communication channel has been created yet.
- **Action:** Check kernel properties.

**`ERR-0206E`** · `0x0206e06e` · `idERR_IGNORE_VAR_STRING_APPEND_FORMAT_TOO_LONG` · [Back to contents](#contents)

- **Description:** VarString appendFormat too long.
- **Cause:** VarString appendFormat too long.
- **Action:** Internal error.

**`ERR-020A7`** · `0x020a70a7` · `idERR_IGNORE_THREAD_CREATEFAIL` · [Back to contents](#contents)

- **Description:** Thread object cannot be created.
- **Cause:** A thread object cannot be created.
- **Action:** Check kernel properties.

**`ERR-020A8`** · `0x020a80a8` · `idERR_IGNORE_THREADCOUNT_EXCEEDED` · [Back to contents](#contents)

- **Description:** The number of Threads has reached to maximum count : &lt;0%d&gt;.
- **Cause:** Thread count has reached the limit.
- **Action:** Increase the MAX_THREAD_COUNT property.

**`ERR-020AB`** · `0x020ab0ab` · `idERR_IGNORE_THREAD_NOTSTARTED` · [Back to contents](#contents)

- **Description:** Joining a thread that is not started.
- **Cause:** Trying to join a thread that is not started.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-020AC`** · `0x020ac0ac` · `idERR_IGNORE_THREAD_UNBOUND` · [Back to contents](#contents)

- **Description:** Joining a detached thread.
- **Cause:** Trying to join a thread that is not joinable.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-020C4`** · `0x020c40c4` · `idERR_IGNORE_FAIL_OPEN_ISQL_PTY_FILE` · [Back to contents](#contents)

- **Description:** can not to open a file that includes the path of pty.
- **Cause:** Failed to can not to open a file that includes the path of xdbisql pty.
- **Action:** This error does not originate with DBVM.

**`ERR-020C6`** · `0x020c60c6` · `idERR_IGNORE_FAIL_COMMIT_TRANS_DUE_TO_MAX_ROW` · [Back to contents](#contents)

- **Description:** Transaction faces a error while committing.
- **Cause:** The table has more rows than the max row limitation.
- **Action:** Check the table's max rows.

**`ERR-020E2`** · `0x020e20e2` · `idERR_IGNORE_NO_SUCH_CPUINFO` · [Back to contents](#contents)

- **Description:** Unable to retrieve CPU information (errno:&lt;0%d&gt;).
- **Cause:** CPU affinity configuration is not found.
- **Action:** Verify the error number in the trace log and contact DBVM support.

**`ERR-020E3`** · `0x020e30e3` · `idERR_IGNORE_EXCEED_NUMA_NODE` · [Back to contents](#contents)

- **Description:** The NUMA node number [&lt;0%d&gt;] exceeds the maximum value [&lt;1%d&gt;].
- **Cause:** The NUMA node number exceeds the maximum value.
- **Action:** Verify the NUMA node number and valid range in the trace log and contact DBVM Support Center. .

**`ERR-020E4`** · `0x020e40e4` · `idERR_IGNORE_EXCEED_CPUNO` · [Back to contents](#contents)

- **Description:** The CPU number [&lt;0%d&gt;]/[&lt;1%d&gt;] exceeded the supported maximum value [&lt;2%d&gt;]/[&lt;3%d&gt;].
- **Cause:** The CPU number exceeds the maximum value.
- **Action:** Verify the CPU number and valid range in the trace log and contact DBVM Support Center. .

**`ERR-020E5`** · `0x020e50e5` · `idERR_IGNORE_INVALID_CPUNO` · [Back to contents](#contents)

- **Description:** Invalid CPU number [&lt;0%d&gt;].  The Valid range is 0 to &lt;1%d&gt;.
- **Cause:** The CPU number is invalid.
- **Action:** Verify the CPU number and valid range in the trace log and contact DBVM support.

**`ERR-020E6`** · `0x020e60e6` · `idERR_IGNORE_INVALID_NUMA_NODE_NO` · [Back to contents](#contents)

- **Description:** Invalid NUMA node number [&lt;0%d&gt;]. The Valid range is 0 to &lt;1%d&gt;.
- **Cause:** The NUMA node number is invalid.
- **Action:** Verify the NUMA node number and valid range in the trace log and contact DBVM support.

**`ERR-020E7`** · `0x020e70e7` · `idERR_IGNORE_BINDTHREAD_FAILED` · [Back to contents](#contents)

- **Description:** Unable to set CPU affinity (errno:&lt;0%d&gt;).
- **Cause:** The system function failed to bind cpusets on a thread.
- **Action:** Verify the error number in the trace log and contact DBVM support.

**`ERR-020E8`** · `0x020e80e8` · `idERR_IGNORE_BIND_PROCESS_FAILED` · [Back to contents](#contents)

- **Description:** Failed to set CPU affinity on a process (errno:&lt;0%d&gt;).
- **Cause:** The system function failed to bind cpusets on a process.
- **Action:** Verify the error number in the trace log and contact DBVM support.

**`ERR-020E9`** · `0x020e90e9` · `idERR_IGNORE_UNBINDTHREAD_FAILED` · [Back to contents](#contents)

- **Description:** Failed to unset CPU affinity on a thread.
- **Cause:** The CPU number is invalid.
- **Action:** This message can be disregarded.

**`ERR-020EA`** · `0x020ea0ea` · `idERR_IGNORE_UNBIND_PROCESS_FAILED` · [Back to contents](#contents)

- **Description:** Failed to unset CPU affinity on a process.
- **Cause:** The CPU number is invalid.
- **Action:** This message can be disregarded.

### 4.2. SM

Data storage: shared memory, pages, database files, and tablespaces. Module codes start with `0x1`.

**`ERR-10002`** · `0x10002002` · `smERR_FATAL_FileDelete` · [Back to contents](#contents)

- **Description:** Unable to delete &lt;0%s&gt; file.
- **Cause:** The system failed to unlink the file.
- **Action:** Terminate unnecessary processes.

**`ERR-10006`** · `0x10006004` · `smERR_FATAL_MunmapFail` · [Back to contents](#contents)

- **Description:** Failed to invoke the unmap() system function.
- **Cause:** Insufficient system resources.
- **Action:** Verify that there are enough system resources. Check the error number from the trace log and contact DBVM support.

**`ERR-1000A`** · `0x1000a008` · `smERR_FATAL_SysShmDt` · [Back to contents](#contents)

- **Description:** Failed to invoke the shmdt() system function.
- **Cause:** The system failed to detach a shared memory region from a process.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1000B`** · `0x1000b009` · `smERR_FATAL_SysShmCtl` · [Back to contents](#contents)

- **Description:** Failed to invoke the shmctl() system function.
- **Cause:** The system failed to remove shared memory.
- **Action:** Change kernel parameters related to shared memory.

**`ERR-1000C`** · `0x1000c00a` · `smERR_FATAL_Systhrjoin` · [Back to contents](#contents)

- **Description:** Failed to invoke the thr_join() system function.
- **Cause:** The system failed to join threads.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1000D`** · `0x1000d00b` · `smERR_FATAL_ThrMutexInit` · [Back to contents](#contents)

- **Description:** Unable to initialize a mutex.
- **Cause:** The system failed to initialize a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1000E`** · `0x1000e00c` · `smERR_FATAL_ThrMutexDestroy` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_destroy() system function.
- **Cause:** The system failed to remove a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1000F`** · `0x1000f00d` · `smERR_FATAL_ThrMutexLock` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_lock() system function.
- **Cause:** The system failed to lock a mutex.
- **Action:** Contact DBVM support.

**`ERR-10010`** · `0x1001000e` · `smERR_FATAL_ThrMutexUnlock` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_unlock() system function.
- **Cause:** The system failed to unlock a mutex.
- **Action:** Contact DBVM support.

**`ERR-10011`** · `0x1001100f` · `smERR_FATAL_ThrCondInit` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_init() system function.
- **Cause:** The system failed to initialize a condition variable.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-10012`** · `0x10012010` · `smERR_FATAL_ThrCondSignal` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_signal() system function.
- **Cause:** The system failed to signal using a condition variable.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-10013`** · `0x10013011` · `smERR_FATAL_ThrCondDestroy` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_destroy() system function.
- **Cause:** The system failed to remove a condition variable.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-10014`** · `0x10014012` · `smERR_FATAL_ThrCondWait` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_wait() system function.
- **Cause:** Invalid condition value or invalid mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-10019`** · `0x10019015` · `smERR_FATAL_SysRead` · [Back to contents](#contents)

- **Description:** Failed to invoke the read() system function.
- **Cause:** The system failed to read from the file.
- **Action:** Check the file system.

**`ERR-1001C`** · `0x1001c016` · `smERR_FATAL_PageCorrupted` · [Back to contents](#contents)

- **Description:** A page is corrupt. ( Current Space ID : &lt;0%d&gt;, Current Page ID : &lt;1%d&gt;, The corresponding page has been dumped to "$ALTIBASE_HOME/trc/altibase_dump.log". ).
- **Cause:** The page was not completely written.
- **Action:** Recover the tablespace that contains the corrupt page using backup and recovery utilities.

**`ERR-10043`** · `0x1004302e` · `smERR_FATAL_WrongLogFileSize` · [Back to contents](#contents)

- **Description:** The size of the log file is wrong &lt;0%s&gt;.
- **Cause:** The file system has a problem.
- **Action:** Check the file system.

**`ERR-10048`** · `0x10048033` · `smERR_FATAL_TooLongDBName` · [Back to contents](#contents)

- **Description:** Database filename too long ( A database file name must be shorter than &lt;0%d&gt; characters. ).
- **Cause:** The database file name is too long.
- **Action:** Use a database file name whose length does not exceed the limit.

**`ERR-1004B`** · `0x1004b036` · `smERR_FATAL_Shm_No_Permission` · [Back to contents](#contents)

- **Description:** No permission for the shared memory database.
- **Cause:** A shared memory region has already been created with the same key, but with a different UID.
- **Action:** Remove the shared memory region, or create a shared memory region with another key.

**`ERR-10050`** · `0x1005003b` · `smERR_FATAL_smnNotSupportedIndex` · [Back to contents](#contents)

- **Description:** The index type is not supported.
- **Cause:** The index type is not supported.
- **Action:** Refer to the list of supported index types.

**`ERR-10052`** · `0x1005203d` · `smERR_FATAL_smiCursorNotOpened` · [Back to contents](#contents)

- **Description:** The cursor has not been opened yet.
- **Cause:** The cursor has not been opened yet.
- **Action:** Open the cursor before using it.

**`ERR-10054`** · `0x1005403f` · `smERR_FATAL_smiNoSelectedRow` · [Back to contents](#contents)

- **Description:** No rows were selected.
- **Cause:** No rows were selected.
- **Action:** Select a row to update or delete.

**`ERR-10057`** · `0x10057041` · `smERR_FATAL_Uncommitted_Row_Found` · [Back to contents](#contents)

- **Description:** An uncommitted row was found.
- **Cause:** An uncommitted row was found.
- **Action:** Commit or roll back the uncommitted transaction.

**`ERR-1005E`** · `0x1005e048` · `smERR_FATAL_smiChildStatementExist` · [Back to contents](#contents)

- **Description:** One or more child statements exists.
- **Cause:** A cursor cannot be opened when a child statement exists.
- **Action:** Do not open a cursor when a child statement exists.

**`ERR-10063`** · `0x1006304d` · `smERR_FATAL_Overflow_DB_Size` · [Back to contents](#contents)

- **Description:** The database size is larger than specified in the property. (Specified Page Limit=&lt;0%lu&gt; : Allocated Page Size=&lt;1%vu&gt;).
- **Cause:** The database page count is too low.
- **Action:** Increase the MEM_MAX_DB_SIZE property value.

**`ERR-10068`** · `0x10068052` · `smERR_FATAL_smnColumnNotFound` · [Back to contents](#contents)

- **Description:** Column not found.
- **Cause:** Unable to find the column.
- **Action:** Verify that the column you are looking for is valid.

**`ERR-1006A`** · `0x1006a054` · `smERR_FATAL_Shm_Link_Not_Exist` · [Back to contents](#contents)

- **Description:** A shared memory link has been disconnected. Please remove it and try again.
- **Cause:** One or more shared memory links are not connected.
- **Action:** Remove the shared memory regions and try again.

**`ERR-1006B`** · `0x1006b055` · `smERR_FATAL_Shm_Link_Invalid_State` · [Back to contents](#contents)

- **Description:** Invalid shared memory link found. Remove it and try again.(key = &lt;0%d&gt;).
- **Cause:** The system failed to link a shared memory region.
- **Action:** Remove all of the shared memory regions, and try again.

**`ERR-1006C`** · `0x1006c056` · `smERR_FATAL_Shm_Link_Invalid_Version` · [Back to contents](#contents)

- **Description:** Invalid shared memory link version. Remove it and try again (key = &lt;0%d&gt;).
- **Cause:** One or more shared memory links has an invalid version.
- **Action:** Remove all shared memory regions, and try again.

**`ERR-1006E`** · `0x1006e058` · `smERR_FATAL_smiCantExecuteDDL` · [Back to contents](#contents)

- **Description:** Unable to execute a DDL.
- **Cause:** Either another statement already exists or a cursor is already open.
- **Action:** Verify that no other statement currently exists. Ensure that cursors are opened only once.

**`ERR-1006F`** · `0x1006f059` · `smERR_FATAL_smiCantOpenUpdateCursor` · [Back to contents](#contents)

- **Description:** Unable to open an update cursor.
- **Cause:** A read-only statement is not allowed to open an update cursor.
- **Action:** Verify that an update cursor is not opened in a read-only statement.

**`ERR-10070`** · `0x1007005a` · `smERR_FATAL_smiCantRestartUpdateCursor` · [Back to contents](#contents)

- **Description:** Unable to restart an update cursor.
- **Cause:** An update cursor cannot be restarted.
- **Action:** Verify that no attempt to restart an update cursor is being made.

**`ERR-1007A`** · `0x1007a062` · `smERR_FATAL_smiCantEndStatement_too_many` · [Back to contents](#contents)

- **Description:** Unable to end the statement because it has child statements (The number of child statements is [&lt;0%d&gt;].).
- **Cause:** The statement has child statements.
- **Action:** End all of the child statements.

**`ERR-1007B`** · `0x1007b063` · `smERR_FATAL_smiCantEndStatement_not_closed` · [Back to contents](#contents)

- **Description:** Unable to end the statement because it has open cursors.
- **Cause:** The statement has open cursors.
- **Action:** Close all of the open cursors.

**`ERR-1007F`** · `0x1007f065` · `smERR_FATAL_ShmDB_Signature_Mismatch` · [Back to contents](#contents)

- **Description:** The DB signature in the shared memory region and the backup database file are different. (Backup DB : &lt;0%s&gt;, Shared DB : &lt;1%s&gt;).
- **Cause:** The shared memory region and the backup database file have different timestamps.
- **Action:** Remove all of the shared memory regions and try again.

**`ERR-10082`** · `0x10082066` · `smERR_FATAL_DISABLED_ABORT_IN_LOGGING_LEVEL_0` · [Back to contents](#contents)

- **Description:** ABORT is disabled.
- **Cause:** There is no log when LOGGING_LEVEL is set to 0.
- **Action:** Check the value of the LOGGING_LEVEL and whether a transaction was aborted.

**`ERR-10085`** · `0x10085068` · `smERR_FATAL_CannotOpenDir` · [Back to contents](#contents)

- **Description:** The system failed to open the directory. ( Directory Name : &lt;0%s&gt; ).
- **Cause:** The system failed to invoke the opendir() system function.
- **Action:** Check the altibase_error.log file for details.

**`ERR-10086`** · `0x10086069` · `smERR_FATAL_CannotReadDir` · [Back to contents](#contents)

- **Description:** The system failed to read the directory. ( Directory Name : &lt;0%s&gt; ).
- **Cause:** The system failed to invoke the readdir_r() system function.
- **Action:** Check the altibase_error.log file for details.

**`ERR-1008A`** · `0x1008a06d` · `smERR_FATAL_MEMBASE_INVALID` · [Back to contents](#contents)

- **Description:** The database is inconsistent.
- **Cause:** The database is inconsistent.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1008D`** · `0x1008d06f` · `smERR_FATAL_NotFoundDataFile` · [Back to contents](#contents)

- **Description:** The data file containing page [&lt;0%d&gt;] does not exist. ( Tablespace - ID : &lt;1%d&gt;, Type : &lt;2%d&gt; ).
- **Cause:** The data file does not exist.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1009C`** · `0x1009c07b` · `smERR_FATAL_INVALID_SHARED_MEMORY_DATABASE` · [Back to contents](#contents)

- **Description:** When the TRANSACTION_DURABILITY_LEVEL value is not 3, a shared memory database cannot be used. Set the SHM_DB_KEY property to 0.
- **Cause:** An attempt was made to use a shared memory database when the TRANSACTION_DURABILITY_LEVEL value was not 3.
- **Action:** Please set the TRANSACTION_DURABILITY_LEVEL value to 3, or set the SHM_DB_KEY value to 0.

**`ERR-100BA`** · `0x100ba08e` · `smERR_FATAL_MISMATCHED_FILENO_IN_LOGFILE` · [Back to contents](#contents)

- **Description:** Mismatched log file NO. The number of the log file(&lt;0%s&gt;) was originally #&lt;1%d&gt;, which is different from the one indicated by its name, #&lt;2%d&gt;.
- **Cause:** The log file has been renamed.
- **Action:** Check if the logfile has been renamed, and rename it to its original name.

**`ERR-100C3`** · `0x100c3092` · `smERR_FATAL_INVALID_MEM_MAX_DB_SIZE` · [Back to contents](#contents)

- **Description:** MEM_MAX_DB_SIZE(&lt;0%d&gt;) is less than EXPAND_CHUNK_PAGE_COUNT(&lt;1%d&gt;) * PAGE_SIZE.
- **Cause:** The MEM_MAX_DB_SIZE property value is invalid.
- **Action:** Use a larger value for the MEM_MAX_DB_SIZE property.

**`ERR-100D4`** · `0x100d409f` · `smERR_FATAL_TooLongTBSName` · [Back to contents](#contents)

- **Description:** Tablespace file name too long. (A tablespace file name must be shorter than &lt;0%d&gt; characters.).
- **Cause:** The tablespace file name is too long.
- **Action:** Verify that the tablespace file name does not exceed the limit.

**`ERR-100D5`** · `0x100d50a0` · `smERR_FATAL_Shm_Link_Invalid_TBSID` · [Back to contents](#contents)

- **Description:** Invalid shared memory linkage tablespace ID. Please remove it and try again (Tablespace ID on Shared Memory Chunk= &lt;0%d&gt;, Expected Tablespace ID on Shared Memory Chunk= &lt;1%d&gt;).
- **Cause:** The tablespace ID and the tablespace ID stored in the tablespace header in shared memory are different.
- **Action:** Remove all shared memory regions and restart the server.

**`ERR-100D6`** · `0x100d60a1` · `smERR_FATAL_INVALID_SHARED_MEMORY_DATABASE_TRIAL_TO_DIFFERENT_RESTORE_MODE` · [Back to contents](#contents)

- **Description:** Invalid Shared Memory. An attempt was made to restore a tablespace in a different mode. Please remove all shared memory regions and restart DBVM.
- **Cause:** A shared memory region is invalid.
- **Action:** Remove all shared memory regions and try again.

**`ERR-1010C`** · `0x1010c0d4` · `smERR_FATAL_ALLOC_NEW_EXPAND_CHUNK` · [Back to contents](#contents)

- **Description:** Fatal error during alloc new expand chunk.
- **Cause:** Insufficient available memory.
- **Action:** Verify that there is enough available memory and disk space.

**`ERR-1013A`** · `0x1013a0f4` · `smERR_FATAL_ErrNeedMoreLog` · [Back to contents](#contents)

- **Description:** There are insufficient logfiles, or invalid logfiles at '&lt;0%s&gt;'.
- **Cause:** There are insufficient or invalid logfiles.
- **Action:** Check the logfiles.

**`ERR-10191`** · `0x10191141` · `smERR_FATAL_PageFlushStopped` · [Back to contents](#contents)

- **Description:** Failed to flush pages. [err:%d].
- **Cause:** The secondary flusher has stopped due to an unexpected problem.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-10192`** · `0x10192142` · `smERR_FATAL_PageReadStopped` · [Back to contents](#contents)

- **Description:** Failed to read a page.
- **Cause:** Cannot read page from the secondary buffer.
- **Action:** Check the secondary buffer path.

**`ERR-101AF`** · `0x101af15a` · `smERR_FATAL_InvalidLSNOffset` · [Back to contents](#contents)

- **Description:** Invalid LSN Offset (File No=&lt;0%u&gt;, Offset=&lt;1%u&gt;).
- **Cause:** LSN Offset is invalid.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-11000`** · `0x11000000` · `smERR_ABORT_already_created` · [Back to contents](#contents)

- **Description:** The shared memory region is already in use.
- **Cause:** The shared memory region is already in use.
- **Action:** Change the shared memory key value to a different value.

**`ERR-11001`** · `0x11001001` · `smERR_ABORT_NoMore_SHM_Page` · [Back to contents](#contents)

- **Description:** Insufficient memory for database.
- **Cause:** The system failed to increase the amount of memory because the database was created in a shared memory region.
- **Action:** Shut down the database and verify that the system has sufficient memory using shmutil.

**`ERR-11003`** · `0x11003003` · `smERR_ABORT_FileDelete` · [Back to contents](#contents)

- **Description:** Unable to delete &lt;0%s&gt; file.
- **Cause:** The system failed to unlink the file.
- **Action:** Terminate unnecessary processes.

**`ERR-11008`** · `0x11008006` · `smERR_ABORT_SysShmGet` · [Back to contents](#contents)

- **Description:** Failed to invoke the shmget() system function.
- **Cause:** The system failed to allocate a new shared memory region due to the lack of resources on the system.
- **Action:** Adjust parameters in order to obtain sufficient shared memory resources.

**`ERR-11009`** · `0x11009007` · `smERR_ABORT_SysShmAt` · [Back to contents](#contents)

- **Description:** Failed to invoke the shmat() system function.
- **Cause:** The system failed to attach a shared memory region to a process.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-11016`** · `0x11016013` · `smERR_ABORT_NotFoundSavepoint` · [Back to contents](#contents)

- **Description:** Savepoint not found.
- **Cause:** There is no such savepoint in the transaction.
- **Action:** Verify that the use of the savepoint is correct.

**`ERR-11018`** · `0x11018014` · `smERR_ABORT_BACKUP_DISK_INVALID` · [Back to contents](#contents)

- **Description:** The version of data file for backup is not compatible with the version of storage manager. Backup DB =&gt; [ Version ID = &lt;0%s&gt;,  Bit = &lt;1%d&gt;, Endian = &lt;2%s&gt; LogSize = &lt;3%lu&gt;  Transaction Table Size = &lt;4%d&gt; ]  Server=&gt;[ Version ID = &lt;5%s&gt;,  Bit = &lt;6%d&gt;, Endian = &lt;7%s&gt; LogSize = &lt;8%lu&gt; Transaction Table Size = &lt;9%d&gt; ].
- **Cause:** Database data files are not backwards compatible.
- **Action:** Import or export the database, or use a previous version of the storage manager that is compatible with the data file.

**`ERR-1101F`** · `0x1101f017` · `smERR_ABORT_InvalidAutoExtFileSize` · [Back to contents](#contents)

- **Description:** The MAXSIZE of the data file cannot be less than its current size. ( Request Max Size : &lt;0%lu&gt; pages, Current Size : &lt;1%lu&gt; pages ).
- **Cause:** The MAXSIZE of the data file is less than the current size of the data file.
- **Action:** Set the MAXSIZE of the data file appropriately.

**`ERR-11020`** · `0x11020018` · `smERR_ABORT_InitExceedMaxFileSize` · [Back to contents](#contents)

- **Description:** The INITSIZE of the data file exceeds the maximum file size. ( Request Init Size : &lt;0%lu&gt; pages, Maximum File Size : &lt;1%lu&gt; pages ).
- **Cause:** The INITSIZE of the data file exceeds the maximum file size.
- **Action:** Set the INITSIZE of the data file correctly.

**`ERR-11022`** · `0x11022019` · `smERR_ABORT_MaxExceedMaxFileSize` · [Back to contents](#contents)

- **Description:** The MAXSIZE of the data file exceeds the maximum file size. ( Request Max Size : &lt;0%lu&gt; pages, Maximum File Size : &lt;1%lu&gt; pages ).
- **Cause:** The MAXSIZE of the data file exceeds the maximum file size.
- **Action:** Set the MAXSIZE of the data file correctly.

**`ERR-11023`** · `0x1102301a` · `smERR_ABORT_InvalidFilePathABS` · [Back to contents](#contents)

- **Description:** The data file path is not an absolute path.
- **Cause:** The data file path must be an absolute path.
- **Action:** Check the environment variable ALTIBASE_HOME for this account.

**`ERR-11024`** · `0x1102401b` · `smERR_ABORT_InvalidFilePathKeyWord` · [Back to contents](#contents)

- **Description:** The data file path contains special keywords or reserved system keywords.
- **Cause:** The data file path contains special keywords or reserved system keywords.
- **Action:** Verify that the data file path does not contain special keywords or reserved system keywords.

**`ERR-11025`** · `0x1102501c` · `smERR_ABORT_AlreadyExistFile` · [Back to contents](#contents)

- **Description:** The data file already exists ( File Name : &lt;0%s&gt; ).
- **Cause:** The data file already exists.
- **Action:** Add the 'REUSE' clause to the CREATE statement, or remove the existing datafile.

**`ERR-11027`** · `0x1102701d` · `smERR_ABORT_NotExistFile` · [Back to contents](#contents)

- **Description:** The data file does not exist.
- **Cause:** The data file does not exist.
- **Action:** Verify that the data file exists.

**`ERR-11028`** · `0x1102801e` · `smERR_ABORT_NoReadPermFile` · [Back to contents](#contents)

- **Description:** The path[ &lt;0%s&gt; ] does not pass the test for read permission.
- **Cause:** The path does not pass the test for read permission.
- **Action:** Grant read permission for the path.

**`ERR-11029`** · `0x1102901f` · `smERR_ABORT_NoWritePermFile` · [Back to contents](#contents)

- **Description:** The path[ &lt;0%s&gt; ] does not pass the test for write permission.
- **Cause:** The path does not pass the test for write permission.
- **Action:** Grant write permission for the path.

**`ERR-1102A`** · `0x1102a020` · `smERR_ABORT_NotFoundTableSpaceNodeByName` · [Back to contents](#contents)

- **Description:** Tablespace node not found ( Name : &lt;0%s&gt; ).
- **Cause:** The tablespace was not found.
- **Action:** Verify that the desired tablespace exists.

**`ERR-1102B`** · `0x1102b021` · `smERR_ABORT_NotFoundTableSpaceNode` · [Back to contents](#contents)

- **Description:** Tablespace node not found ( ID : &lt;0%d&gt; ).
- **Cause:** The tablespace was not found.
- **Action:** Verify that the desired tablespace exists.

**`ERR-1102C`** · `0x1102c022` · `smERR_ABORT_MustBeDataFileOnlineMode` · [Back to contents](#contents)

- **Description:** The data file node must be in online mode (FID:&lt;0%d&gt;).
- **Cause:** The data file node must be in online mode.
- **Action:** Change the data file node to online mode and try again.

**`ERR-11030`** · `0x11030023` · `smERR_ABORT_InvalidExtendFileSize` · [Back to contents](#contents)

- **Description:** The data file cannot be increased in size because the requested size is bigger than the maximum size. ( Request Size : &lt;0%lu&gt; pages, Maximum File size : &lt;1%lu&gt; pages ).
- **Cause:** The datafile cannot be resized to a value that exceeds its maximum size.
- **Action:** Resize the datafile to a size that does not exceed its maximum limit.

**`ERR-11031`** · `0x11031024` · `smERR_ABORT_NotEnoughTableSpaceID` · [Back to contents](#contents)

- **Description:** Unable to create tablespace. (current greatest tablespace ID : &lt;0%d&gt;).
- **Cause:** The number of tablespaces has reached the maximum.
- **Action:** Use an existing tablespace or rebuild the database.

**`ERR-11032`** · `0x11032025` · `smERR_ABORT_AlreadySetAutoExtendMode` · [Back to contents](#contents)

- **Description:** The attribute of AUTOEXTEND mode has already been set. (FID :&lt;0%d&gt;).
- **Cause:** The AUTOEXTEND mode has already been set.
- **Action:** No action is necessary.

**`ERR-11033`** · `0x11033026` · `smERR_ABORT_forbiddenOpWhileBackup` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; cannot operate while a tablespace is in the process of being backed up.
- **Cause:** A tablespace is currently being backed up.
- **Action:** Wait until the tablespace backup process finishes.

**`ERR-11034`** · `0x11034027` · `smERR_ABORT_NotFoundDataFileNode` · [Back to contents](#contents)

- **Description:** Data file node not found ( &lt;0%s&gt; ).
- **Cause:** The data file node was not found.
- **Action:** Verify that the data file exists.

**`ERR-11035`** · `0x11035028` · `smERR_ABORT_NotEnoughFreeSpace` · [Back to contents](#contents)

- **Description:** The tablespace does not have enough free space ( TBS Name :&lt;0%s&gt;, Type : &lt;1%d&gt;, Used Page Limit : &lt;2%d&gt; ).
- **Cause:** The tablespace does not have enough free space.
- **Action:** Add a new data file.

**`ERR-11036`** · `0x11036029` · `smERR_ABORT_CannotRemoveDataFileNode` · [Back to contents](#contents)

- **Description:** The data file is in use.
- **Cause:** The data file is in use.
- **Action:** No action is necessary.

**`ERR-11037`** · `0x1103702a` · `smERR_ABORT_CannotDropTableSpace` · [Back to contents](#contents)

- **Description:** Unable to drop system-related tablespaces.
- **Cause:** SYSTEM, UNDO, and SYSTEM TEMP tablespaces cannot be dropped.
- **Action:** Verify that the tablespace is not a system tablespace.

**`ERR-11039`** · `0x1103902b` · `smERR_ABORT_InvalidLogAnchorFile` · [Back to contents](#contents)

- **Description:** The log anchor file does not exist or is not valid.
- **Cause:** The loganchor file does not exist or is invalid.
- **Action:** Specify the loganchor file directory for the LOGANCHOR_DIR property.

**`ERR-1103E`** · `0x1103e02c` · `smERR_ABORT_MediaRecoDataFile` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; is only allowed during the control phase.
- **Cause:** The user tried to execute ALTER DATABASE CREATE data file, or tried to rename a file, during the service phase.
- **Action:** Shut down and start up in the control phase.

**`ERR-11041`** · `0x1104102d` · `smERR_ABORT_Aborted` · [Back to contents](#contents)

- **Description:** A deadlock situation has been detected.
- **Cause:** A deadlock victim transaction has been stopped and terminated due to the deadlock resolution scheme.
- **Action:** The transaction was rolled back. Re-execute the transaction.

**`ERR-11044`** · `0x1104402f` · `smERR_ABORT_SequenceReachMaxValue` · [Back to contents](#contents)

- **Description:** Sequence upper bound exceeded.
- **Cause:** Sequence upper bound exceeded.
- **Action:** Reinitialize the sequence.

**`ERR-11045`** · `0x11045030` · `smERR_ABORT_SequenceReachMinValue` · [Back to contents](#contents)

- **Description:** Sequence lower bound exceeded.
- **Cause:** Sequence lower bound exceeded.
- **Action:** Reinitialize the sequence.

**`ERR-11046`** · `0x11046031` · `smERR_ABORT_SequenceNotInitialized` · [Back to contents](#contents)

- **Description:** The sequence has not been initialized yet.
- **Cause:** An attempt was made to use a sequence that has not been initialized yet.
- **Action:** Reinitialize the sequence first.

**`ERR-11047`** · `0x11047032` · `smERR_ABORT_NotDir` · [Back to contents](#contents)

- **Description:** Not a directory.
- **Cause:** The specified path is not a directory.
- **Action:** Specify a valid directory name.

**`ERR-11049`** · `0x11049034` · `smERR_ABORT_TooManyPage` · [Back to contents](#contents)

- **Description:** Too many pages were allocated ( Maximum Number of Pages=&lt;0%ld&gt; ).
- **Cause:** The number of pages has exceeded the maximum limit.
- **Action:** The system failed to increase the size of the database. Refer to the SQL manual.

**`ERR-1104A`** · `0x1104a035` · `smERR_ABORT_smiTraverseNotApplicable` · [Back to contents](#contents)

- **Description:** Unable to traverse.
- **Cause:** Failed to next-traverse a cursor because the cursor was not used in the proper order.
- **Action:** Traverse the cursor in the correct order.

**`ERR-1104D`** · `0x1104d038` · `smERR_ABORT_smiUpdateStatementExist` · [Back to contents](#contents)

- **Description:** An update statement already exists.
- **Cause:** An UPDATE statement already exists.
- **Action:** Do not use the savepoint operation when an UPDATE statement exists on one of the parent statements.

**`ERR-1104E`** · `0x1104e039` · `smERR_ABORT_smiStatementExist` · [Back to contents](#contents)

- **Description:** One or more statements exist.
- **Cause:** One or more statements exist.
- **Action:** A transaction operation can be used only when no statements exist.

**`ERR-1104F`** · `0x1104f03a` · `smERR_ABORT_smiUpdateOverflow` · [Back to contents](#contents)

- **Description:** Too many update cursors on a transaction.
- **Cause:** The number of update cursors on a transaction exceeds the limitation.
- **Action:** Roll back the work of the transaction.

**`ERR-11051`** · `0x1105103c` · `smERR_ABORT_smiCursorOpened` · [Back to contents](#contents)

- **Description:** The cursor has already been opened.
- **Cause:** The cursor has already been opened.
- **Action:** Open another cursor, or do not open the same cursor twice.

**`ERR-11053`** · `0x1105303e` · `smERR_ABORT_smiWriteNotApplicable` · [Back to contents](#contents)

- **Description:** The function is not allowed to be used in read-only mode.
- **Cause:** This function cannot be used in read-only mode.
- **Action:** Verify that the function can be used in read-only mode.

**`ERR-11058`** · `0x11058042` · `smERR_ABORT_smnUniqueViolation` · [Back to contents](#contents)

- **Description:** The row already exists in a unique index.
- **Cause:** A duplicate key was inserted or updated.
- **Action:** Do not insert or update a duplicate key, or drop the unique constraint.

**`ERR-11059`** · `0x11059043` · `smERR_ABORT_smnNotFoundByIndexName` · [Back to contents](#contents)

- **Description:** Index type name not found.
- **Cause:** It is impossible to find the index type name.
- **Action:** Select an appropriate index.

**`ERR-1105A`** · `0x1105a044` · `smERR_ABORT_smcFixedPageSizeError` · [Back to contents](#contents)

- **Description:** The fixed record size exceeds the size of one page.
- **Cause:** A table could not be created because the record size exceeds the size of one page.
- **Action:** Create a table for which the record size is less than the size of one page.

**`ERR-1105B`** · `0x1105b045` · `smERR_ABORT_smcVarColumnSizeError` · [Back to contents](#contents)

- **Description:** A variable column size exceeds the maximum size for a variable column.
- **Cause:** A variable column that is larger than a page cannot be created.
- **Action:** Reduce the size of the variable column so that it is less than the size of one page.

**`ERR-1105C`** · `0x1105c046` · `smERR_ABORT_Too_Long_Var_Data` · [Back to contents](#contents)

- **Description:** A variable data size exceeds the maximum size of a variable item.
- **Cause:** A variable data size exceeds the maximum size of a variable item.
- **Action:** Change the variable data's length so that it does not exceed 32KB.

**`ERR-1105D`** · `0x1105d047` · `smERR_ABORT_smiCantBeginUpdateStatement` · [Back to contents](#contents)

- **Description:** Unable to begin a new update statement.
- **Cause:** Either the statement is read-only, or more than one UPDATE child statement has been requested.
- **Action:** Verify that the request to begin a new UPDATE statement is valid.

**`ERR-1105F`** · `0x1105f049` · `smERR_ABORT_smiUpdateSameTable` · [Back to contents](#contents)

- **Description:** No more than one update cursor can be used on a table.
- **Cause:** Only one update cursor can be used on a table.
- **Action:** Do not use more than one update cursor on a table.

**`ERR-11060`** · `0x1106004a` · `smERR_ABORT_Already_Locked` · [Back to contents](#contents)

- **Description:** A lock has already been acquired by another transaction.
- **Cause:** A lock has already been acquired by another transaction.
- **Action:** This situation occurs when a user executes a DDL, and a locked item has already been modified by another transaction.

**`ERR-11061`** · `0x1106104b` · `smERR_ABORT_Column_Mismatch` · [Back to contents](#contents)

- **Description:** Unable to alter the table because the information does not correspond to the definition of the column.
- **Cause:** Table information (e.g. a constraint) cannot be modified because it is not in the specified column.
- **Action:** Try again with the correct column and modification information.

**`ERR-11062`** · `0x1106204c` · `smERR_ABORT_Index_Not_Found` · [Back to contents](#contents)

- **Description:** The index was not found on the database.
- **Cause:** The index was not found in the database.
- **Action:** Verify that the index is correct.

**`ERR-11064`** · `0x1106404e` · `smERR_ABORT_Table_Not_Found` · [Back to contents](#contents)

- **Description:** The table was not found in the database.
- **Cause:** The specified table was not found in the database.
- **Action:** Verify that the specified table exists in the database.

**`ERR-11065`** · `0x1106504f` · `smERR_ABORT_Maximum_Index_Count` · [Back to contents](#contents)

- **Description:** The number of indices in the table exceeds the limit(&lt;0%d&gt;).
- **Cause:** The number of indices in the table exceeds the limit.
- **Action:** Do not create more than the allowed number of indices for a table.

**`ERR-11066`** · `0x11066050` · `smERR_ABORT_Invalid_ID_Value` · [Back to contents](#contents)

- **Description:** Invalid column ID.
- **Cause:** The column IDs in the column list do not increment sequentially.
- **Action:** Verify that the column ID is correct and create the table again.

**`ERR-11067`** · `0x11067051` · `smERR_ABORT_Maximum_Column_count` · [Back to contents](#contents)

- **Description:** Too many columns in a table.
- **Cause:** Too many columns were specified in the CREATE/ALTER TABLE statement.
- **Action:** Reduce the number of columns to 1024 or less.

**`ERR-11069`** · `0x11069053` · `smERR_ABORT_INTERNAL_ARG` · [Back to contents](#contents)

- **Description:** Internal server error in the storage manager (&lt;0%s&gt;).
- **Cause:** Internal server error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1106D`** · `0x1106d057` · `smERR_ABORT_No_More_Shm_Key` · [Back to contents](#contents)

- **Description:** Unable to find an available shared memory key.
- **Cause:** No more shared memory keys are available.
- **Action:** Remove all of the shared memory regions and try again.

**`ERR-11071`** · `0x1107105b` · `smERR_ABORT_smiNotRootStatement` · [Back to contents](#contents)

- **Description:** Statement must be the root of the statement.
- **Cause:** The statement is not the root of the statement.
- **Action:** Abort the transaction.

**`ERR-11072`** · `0x1107205c` · `smERR_ABORT_smiInvalidCursorOpen` · [Back to contents](#contents)

- **Description:** Invalid cursor open.
- **Cause:** Invalid cursor open.
- **Action:** Abort the transaction.

**`ERR-11074`** · `0x1107405d` · `smERR_ABORT_InvalidBackupFile` · [Back to contents](#contents)

- **Description:** [&lt;0%s&gt;] is an invalid backup file for the table.
- **Cause:** The table backup file is invalid.
- **Action:** Check the database version or backup file.

**`ERR-11075`** · `0x1107505e` · `smERR_ABORT_smcExceedLockTimeWait` · [Back to contents](#contents)

- **Description:** The transaction has exceeded the lock timeout specified by the user.
- **Cause:** The transaction failed to lock the object.
- **Action:** Increase the transaction's lock timeout value or check whether the data has a transaction with a long-term lock.

**`ERR-11076`** · `0x1107605f` · `smERR_ABORT_NoExistFile` · [Back to contents](#contents)

- **Description:** File not found (&lt;0%s&gt;).
- **Cause:** The db file or log file does not exist.
- **Action:** Verify that the path and filename are correct.

**`ERR-11077`** · `0x11077060` · `smERR_ABORT_NoExistPath` · [Back to contents](#contents)

- **Description:** Directory path not found (&lt;0%s&gt;).
- **Cause:** The directory path does not exist.
- **Action:** Create the directory path or specify a valid directory.

**`ERR-11079`** · `0x11079061` · `smERR_ABORT_BackupWrite` · [Back to contents](#contents)

- **Description:** Disk full.
- **Cause:** The disk is full.
- **Action:** Provide additional disk space.

**`ERR-1107C`** · `0x1107c064` · `smERR_ABORT_droped_Sequence` · [Back to contents](#contents)

- **Description:** The sequence has already been dropped.
- **Cause:** The sequence has already been dropped.
- **Action:** Check whether the sequence exists.

**`ERR-11084`** · `0x11084067` · `smERR_ABORT_DISABLED_INDEX` · [Back to contents](#contents)

- **Description:** The Index is disabled.
- **Cause:** The Index with the table is disabled.
- **Action:** Enable the index associated with the table.

**`ERR-11087`** · `0x1108706a` · `smERR_ABORT_ExceedMaxRows` · [Back to contents](#contents)

- **Description:** The record count has reached the maximum limit.
- **Cause:** The number of records has reached or exceeded the maximum limit.
- **Action:** Increase the values of MAXROWS for the table.

**`ERR-11088`** · `0x1108806b` · `smERR_ABORT_INVALID_ROW_SCN` · [Back to contents](#contents)

- **Description:** Invalid row SCN.
- **Cause:** Invalid row SCN.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-11089`** · `0x1108906c` · `smERR_ABORT_INVALID_COLUMN_SIZE` · [Back to contents](#contents)

- **Description:** Invalid column size.
- **Cause:** The size of the column is invalid.
- **Action:** Check the altibase_error.log file for details.

**`ERR-1108C`** · `0x1108c06e` · `smERR_ABORT_Invalid_MaxRows` · [Back to contents](#contents)

- **Description:** Invalid MAXROWS value.
- **Cause:** The values of MAXROWS is less than the number of records.
- **Action:** Increase the values of MAXROWS.

**`ERR-1108E`** · `0x1108e070` · `smERR_ABORT_NotFoundDataFileNodeByID` · [Back to contents](#contents)

- **Description:** Data file node not found (ID : &lt;0%d&gt;).
- **Cause:** The data file node does not exist.
- **Action:** Check the data file.

**`ERR-1108F`** · `0x1108f071` · `smERR_ABORT_CanStartARCH` · [Back to contents](#contents)

- **Description:** Archive thread cannot be started in NO ARCHIVE mode.
- **Cause:** The user tried to start an archive thread in NO ARCHIVE mode.
- **Action:** Shut down, start up to the control phase and then execute the ALTER DATABASE ARCHIVELOG statement.

**`ERR-11090`** · `0x11090072` · `smERR_ABORT_BackupDatafile` · [Back to contents](#contents)

- **Description:** The system failed to back up &lt;0%s&gt; &lt;1%s&gt; file.
- **Cause:** An error occurred while copying a memory region or a data file of a disk tablespace.
- **Action:** Check the disk.

**`ERR-11091`** · `0x11091073` · `smERR_ABORT_DontNeedBackupTempTBS` · [Back to contents](#contents)

- **Description:** TEMP tablespace backup not required.
- **Cause:** The user tried to back up the TEMP tablespace.
- **Action:** Do not back up the TEMP tablespace. It is unnecessary because the TEMP tablespace is initialized whenever the server starts.

**`ERR-11093`** · `0x11093074` · `smERR_ABORT_WrongStartupPhase` · [Back to contents](#contents)

- **Description:** Wrong startup phase. Please proceed to the correct startup phase.
- **Cause:** Wrong startup phase. Proceed to the correct startup phase.
- **Action:** Proceed to the correct startup phase.

**`ERR-11094`** · `0x11094075` · `smERR_ABORT_ErrArchiveLogMode` · [Back to contents](#contents)

- **Description:** Execution impossible in NO ARCHIVE mode.
- **Cause:** Restart recovery cannot be performed in noarchivelog mode.
- **Action:** To execute restart recovery, switch to archivelog mode.

**`ERR-11095`** · `0x11095076` · `smERR_ABORT_NeedMediaRecovery` · [Back to contents](#contents)

- **Description:** Please start up in the CONTROL phase and then execute a complete media recovery.
- **Cause:** The data file does not exist or is not valid.
- **Action:** Run a complete media recovery in the CONTROL phase.

**`ERR-11098`** · `0x11098077` · `smERR_ABORT_BackupLogMode` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; cannot be executed in no archive log mode.
- **Cause:** Restart recovery cannot be performed in noarchivelog mode.
- **Action:** To execute restart recovery, switch to archivelog mode.

**`ERR-11099`** · `0x11099078` · `smERR_ABORT_UseFileInOtherTBS` · [Back to contents](#contents)

- **Description:** The file name [&lt;0%s&gt;] is in use by another tablespace.
- **Cause:** The file name is in use by another tablespace.
- **Action:** Select another name for the destination file.

**`ERR-1109A`** · `0x1109a079` · `smERR_ABORT_SelfCopy` · [Back to contents](#contents)

- **Description:** Unable to copy the file because the source and destination are the same.
- **Cause:** The source and the destination path and filename are the same.
- **Action:** Choose another destination path.

**`ERR-1109B`** · `0x1109b07a` · `smERR_ABORT_NotSupport` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; is not supported yet.
- **Cause:** An attempt was made to execute an unsupported command.
- **Action:** No action is necessary.

**`ERR-110A1`** · `0x110a107c` · `smERR_ABORT_InvalidFileHdr` · [Back to contents](#contents)

- **Description:** Invalid data file header {SID:&lt;0%d&gt; - FID:&lt;1%d&gt;}.
- **Cause:** Invalid data file header.
- **Action:** Copy a valid data file to [MEM_DB_DIR].

**`ERR-110A2`** · `0x110a207d` · `smERR_ABORT_NeedResetLogs` · [Back to contents](#contents)

- **Description:** Incomplete media recovery. Resetlogs required.
- **Cause:** The media recovery attempt was incomplete because the resetlogs are needed.
- **Action:** Start up in the meta phase using the RESETLOGS option.

**`ERR-110A4`** · `0x110a407e` · `smERR_ABORT_BACKUP_GOING` · [Back to contents](#contents)

- **Description:** Backup in progress. Please wait until the current backup is completed.
- **Cause:** It is impossible to switch logfiles while a backup is in progress.
- **Action:** Wait until the current backup process is completed.

**`ERR-110A5`** · `0x110a507f` · `smERR_ABORT_NotBeginBackup` · [Back to contents](#contents)

- **Description:** Tablespace : &lt;0%d&gt; BACKUP is not in progress.
- **Cause:** The tablespace backup has not yet begun.
- **Action:** Execute the following statement first: ALTER TABLESPACE tablespacename BEGIN BACKUP.

**`ERR-110A6`** · `0x110a6080` · `smERR_ABORT_NoActiveBeginBackup` · [Back to contents](#contents)

- **Description:** The backup process is not currently underway.
- **Cause:** The backup process is not currently underway.
- **Action:** Execute the following statement first: ALTER TABLESPACE tablespacename BEGIN BACKUP.

**`ERR-110A8`** · `0x110a8081` · `smERR_ABORT_NoExecutePermFile` · [Back to contents](#contents)

- **Description:** No execution permission for the path [ &lt;0%s&gt; ].
- **Cause:** File execution is not permitted for this path.
- **Action:** Add file execution permission for this path.

**`ERR-110A9`** · `0x110a9082` · `smERR_ABORT_AlreadyBeginBackup` · [Back to contents](#contents)

- **Description:** The tablespace &lt;0%d&gt; backup is in the BEGIN state.
- **Cause:** The tablespace backup has already begun.
- **Action:** Alter the previously completed backup of the tablespace.

**`ERR-110AA`** · `0x110aa083` · `smERR_ABORT_AlreadyExistTableSpaceName` · [Back to contents](#contents)

- **Description:** Duplicate tablespace names [ &lt;0%s&gt; ].
- **Cause:** Duplicate tablespace names.
- **Action:** Check the tablespace names.

**`ERR-110AC`** · `0x110ac084` · `smERR_ABORT_TableLockUse` · [Back to contents](#contents)

- **Description:** X or S table lock is not allowed while the TABLE_LOCK_ENABLE property is 0.
- **Cause:** The user tried to execute a DDL command when the TABLE_LOCK_ENABLE property was 0.
- **Action:** Change the TABLE_LOCK_ENABLE value to 1.

**`ERR-110AD`** · `0x110ad085` · `smERR_ABORT_ActiveTransExits` · [Back to contents](#contents)

- **Description:** The alter system TABLE_LOCK_ENABLE can't be executed when an active transaction exists.
- **Cause:** A transaction is still active.
- **Action:** End all active transactions and try again.

**`ERR-110AF`** · `0x110af086` · `smERR_ABORT_OSFileSizeLimit_ERROR` · [Back to contents](#contents)

- **Description:** The maximum file size of the OS is less than the database file size that was specified in the CREATE DATABASE statement ( &lt;0%lu&gt; MB ).
- **Cause:** The maximum file size of the OS is less than that specified in the property.
- **Action:** Increase the maximum file size of the OS.

**`ERR-110B0`** · `0x110b0087` · `smERR_ABORT_GETLIMIT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the getrlimit() system function.
- **Cause:** The system failed to map the log file.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-110B1`** · `0x110b1088` · `smERR_ABORT_CantAllocTrans` · [Back to contents](#contents)

- **Description:** Unable to allocate a nested transaction object.
- **Cause:** There is no free transaction object available.
- **Action:** Wait until there is room for a free transaction object.

**`ERR-110B2`** · `0x110b2089` · `smERR_ABORT_InvalidDB` · [Back to contents](#contents)

- **Description:** Database information is invalid.
- **Cause:** Database information is invalid.
- **Action:** Check the error number from altibase_sm.log and contact DBVM support.

**`ERR-110B3`** · `0x110b308a` · `smERR_ABORT_DIFFERENT_DB_FREE_PAGE_LIST_COUNT` · [Back to contents](#contents)

- **Description:** Different Page List Count. The value of the PAGE_LIST_GROUP_COUNT property is different from the one used when createdb was executed. ( current PAGE_LIST_GROUP_COUNT:&lt;0%d&gt;, createdb's PAGE_LIST_GROUP_COUNT &lt;1%d&gt; ).
- **Cause:** The value of the PAGE_LIST_GROUP_COUNT property is different from the one used when createdb was executed.
- **Action:** Set the PAGE_LIST_GROUP_COUNT value to exactly the same value specified when the database was created.

**`ERR-110B4`** · `0x110b408b` · `smERR_ABORT_DIFFERENT_DB_EXPAND_CHUNK_PAGE_COUNT` · [Back to contents](#contents)

- **Description:** Different Expand Chunk Page Count. The value of the EXPAND_CHUNK_PAGE_COUNT property is different from the one used when createdb was executed. ( current EXPAND_CHUNK_PAGE_COUNT:&lt;0%d&gt;, createdb EXPAND_CHUNK_PAGE_COUNT &lt;1%d&gt; ).
- **Cause:** The value of the EXPAND_CHUNK_PAGE_COUNT property is different from the one used when createdb was executed.
- **Action:** Set the EXPAND_CHUNK_PAGE_COUNT to exactly the same value specified when the database was created.

**`ERR-110B5`** · `0x110b508c` · `smERR_ABORT_TOO_MANY_PER_LIST_PAGE_COUNT_ERROR` · [Back to contents](#contents)

- **Description:** Too many pages in per list page count. ( Please change property values to meet the condition EXPAND_CHUNK_PAGE_COUNT(&lt;0%lu&gt;) is greater than or equal to 2 * PER_LIST_DIST_PAGE_COUNT(&lt;1%lu&gt;) * PAGE_LIST_GROUP_COUNT(&lt;2%lu&gt;). ).
- **Cause:** An expand chunk must have enough pages to be distributed to all database free page list at least twice. The user has specified property values that does not satisfy this condition, EXPAND_CHUNK_PAGE_COUNT &lt;= 2 * PER_LIST_DIST_PAGE_COUNT * PAGE_LIST_GROUP_COUNT.
- **Action:** Change EXPAND_CHUNK_PAGE_COUNT or PER_LIST_DIST_PAGE_COUNT to meet the condition EXPAND_CHUNK_PAGE_COUNT &lt;= 2 * PER_LIST_DIST_PAGE_COUNT * PAGE_LIST_GROUP_COUNT.

**`ERR-110B7`** · `0x110b708d` · `smERR_ABORT_InvalidUseResetLog` · [Back to contents](#contents)

- **Description:** There is no need to use resetlog.
- **Cause:** There is no need to use resetlog.
- **Action:** Do not use resetlog when not necessary.

**`ERR-110BC`** · `0x110bc08f` · `smERR_ABORT_WaitLogFileOpen` · [Back to contents](#contents)

- **Description:** Unable to open log file&lt;%s&gt;.
- **Cause:** The system failed to open the log file.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-110C1`** · `0x110c1090` · `smERR_ABORT_NotFoundDataFile` · [Back to contents](#contents)

- **Description:** The data file containing page [&lt;0%u&gt;] does not exist. ( Tablespace - ID : &lt;1%d&gt;, Type : &lt;2%d&gt; ).
- **Cause:** The data file does not exist.
- **Action:** Verify that the data file exists.

**`ERR-110C2`** · `0x110c2091` · `smERR_ABORT_ART` · [Back to contents](#contents)

- **Description:** Error generated by Automatic Recovery Test(ART).
- **Cause:** This error was generated by Automatic Recovery Test(ART).
- **Action:** You may safely ignore this error.

**`ERR-110C4`** · `0x110c4093` · `smERR_ABORT_CannotSpanTransByLobLocator` · [Back to contents](#contents)

- **Description:** LobLocator cannot span the transaction &lt;0%d&gt;.
- **Cause:** The transaction pointed to by Loblocator has ended.
- **Action:** No action is necessary.

**`ERR-110C5`** · `0x110c5094` · `smERR_ABORT_LobCursorClosed` · [Back to contents](#contents)

- **Description:** LobCursor  already closed &lt;0%d&gt; ,&lt;1%d&gt;.
- **Cause:** An attempt was made to use a lob cursor that was already closed.
- **Action:** No action is necessary.

**`ERR-110C6`** · `0x110c6095` · `smERR_ABORT_CanNotModifyLob` · [Back to contents](#contents)

- **Description:** Cannot modify a lob using a read-only LobCursor.
- **Cause:** An attempt was made to modify a lob using a read-only lob cursor.
- **Action:** No action is necessary.

**`ERR-110C7`** · `0x110c7096` · `smERR_ABORT_MissMatchedLobTransID` · [Back to contents](#contents)

- **Description:** While copying a lob, mismatched source lob &lt;0%d&gt; and destination lob &lt;1%d&gt; transaction ID were found.
- **Cause:** An attempt was made to modify a lob using a read-only lob cursor.
- **Action:** No action is necessary.

**`ERR-110C8`** · `0x110c8097` · `smERR_ABORT_overflowLobCursorID` · [Back to contents](#contents)

- **Description:** Lob cursor ID overflow.
- **Cause:** Too many lob cursors have been opened.
- **Action:** Close the lob cursor.

**`ERR-110C9`** · `0x110c9098` · `smERR_ABORT_PrePareWriteProtocol` · [Back to contents](#contents)

- **Description:** Lob write preparation protocol error.
- **Cause:** Before writing was completed, another attempt to write to the lob was made.
- **Action:** No action is necessary.

**`ERR-110CA`** · `0x110ca099` · `smERR_ABORT_FinishWriteProtocol` · [Back to contents](#contents)

- **Description:** Lob write finish protocol error.
- **Cause:** The lob could not be written to before writing was completed.
- **Action:** No action is necessary.

**`ERR-110CB`** · `0x110cb09a` · `smERR_ABORT_RangeError` · [Back to contents](#contents)

- **Description:** The lob operation range (&lt;0%d&gt; ~ &lt;1%d&gt;) is not in the target range (&lt;2%d&gt; ~ &lt;3%d&gt;).
- **Cause:** Lob write range error.
- **Action:** No action is necessary.

**`ERR-110CC`** · `0x110cc09b` · `smERR_ABORT_LobCursorTooOld` · [Back to contents](#contents)

- **Description:** The lob cursor is too old.
- **Cause:** Because another statement updated the same row, this lob cursor became too old.
- **Action:** Reopen the lob cursor.

**`ERR-110CD`** · `0x110cd09c` · `smERR_ABORT_InvalidLobStartOffset` · [Back to contents](#contents)

- **Description:** Lob operation start offset [&lt;0%d&gt;] &gt; current lob length [&lt;1%d&gt;].
- **Cause:** While preparing for writing, the operation start offset was found to be greater than the current length of the lob.
- **Action:** No action is necessary.

**`ERR-110D0`** · `0x110d009d` · `smERR_ABORT_MaxLobErrorSize` · [Back to contents](#contents)

- **Description:** The lob size is bigger than the maximum lob size.
- **Cause:** The lob size is bigger than the maximum lob size.
- **Action:** Ensure that the lob size is correct.

**`ERR-110D1`** · `0x110d109e` · `smERR_ABORT_INVALIDE_LOB_CURSOR_MODE` · [Back to contents](#contents)

- **Description:** If the table cursor is read-only, the lob cursor must also be read-only.
- **Cause:** The LOB cursor must be read-only if the table cursor is read-only.
- **Action:** Verify that the LOB cursor is read-only.

**`ERR-110D7`** · `0x110d70a2` · `smERR_ABORT_INVALID_STARTUP_PHASE_NOT_CONTROL` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; is only allowed during the control phase.
- **Cause:** The user tried to execute a statement which may only be executed in the CONTROL phase.
- **Action:** Shut down, start up to the CONTROL phase and try again.

**`ERR-110D8`** · `0x110d80a3` · `smERR_ABORT_CPATH_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The checkpoint path '&lt;0%s&gt;' does not exist.
- **Cause:** The user tried to use a checkpoint path that does not exist.
- **Action:** Verify that the checkpoint path exists.

**`ERR-110D9`** · `0x110d90a4` · `smERR_ABORT_CPATH_NO_READ_PERMISSION` · [Back to contents](#contents)

- **Description:** The checkpoint path '&lt;0%s&gt;' does not have READ permission.
- **Cause:** The user tried to use a checkpoint path that does not have READ permission.
- **Action:** Verify that the checkpoint path has READ permission.

**`ERR-110DA`** · `0x110da0a5` · `smERR_ABORT_CPATH_NO_WRITE_PERMISSION` · [Back to contents](#contents)

- **Description:** The checkpoint path '&lt;0%s&gt;' does not have WRITE permission.
- **Cause:** The user tried to use a checkpoint path that does not have WRITE permission.
- **Action:** Verify that the checkpoint path has WRITE permission.

**`ERR-110DB`** · `0x110db0a6` · `smERR_ABORT_CPATH_NO_EXEC_PERMISSION` · [Back to contents](#contents)

- **Description:** The checkpoint path '&lt;0%s&gt;' does not have EXECUTE permission.
- **Cause:** The user tried to use a checkpoint path that does not have EXECUTE permission.
- **Action:** Verify that the checkpoint path has EXECUTE permission.

**`ERR-110DC`** · `0x110dc0a7` · `smERR_ABORT_CPATH_NOT_A_DIRECTORY` · [Back to contents](#contents)

- **Description:** The checkpoint path '&lt;0%s&gt;' is not a directory.
- **Cause:** The user tried to use a checkpoint path that is not a directory.
- **Action:** Verify that the checkpoint path is a directory.

**`ERR-110DD`** · `0x110dd0a8` · `smERR_ABORT_CPATH_NODE_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The checkpoint path node '&lt;0%s&gt;' does not exist.
- **Cause:** The user tried to rename or drop a checkpoint path that does not exist.
- **Action:** Verify that the checkpoint path exists.

**`ERR-110DE`** · `0x110de0a9` · `smERR_ABORT_UNABLE_TO_DROP_LAST_CPATH` · [Back to contents](#contents)

- **Description:** A tablespace needs at least one checkpoint path. Unable to drop the checkpoint path '&lt;0%s&gt;'.
- **Cause:** The user tried to drop the only checkpoint path in the tablespace.
- **Action:** Rename the checkpoint path instead of dropping it.

**`ERR-110DF`** · `0x110df0aa` · `smERR_ABORT_CPATH_ALREADY_EXISTS` · [Back to contents](#contents)

- **Description:** The checkpoint path node '&lt;0%s&gt;' already exists.
- **Cause:** The user tried to add a checkpoint path that already exists.
- **Action:** Do not try to add a checkpoint path that already exists.

**`ERR-110E0`** · `0x110e00ab` · `smERR_ABORT_ALTER_TBS_AUTOEXTEND_ALREADY_SET` · [Back to contents](#contents)

- **Description:** The attribute of AUTOEXTEND mode has already been set.
- **Cause:** The AUTOEXTEND mode has already been set.
- **Action:** No action is necessary.

**`ERR-110E1`** · `0x110e10ac` · `smERR_ABORT_ALTER_TBS_NEXTSIZE_NOT_ALIGNED_TO_CHUNK_SIZE` · [Back to contents](#contents)

- **Description:** The NEXT attribute must be a multiple of the expand chunk size ( &lt;0%lu&gt;K ).
- **Cause:** The NEXT attribute must be a multiple of the expand chunk size. The expand chunk size is calculated by EXPAND_CHUNK_PAGE_COUNT * PAGE_SIZE.
- **Action:** Verify that the NEXT size is aligned to EXPAND_CHUNK_PAGE_COUNT * PAGE_SIZE.

**`ERR-110E2`** · `0x110e20ad` · `smERR_ABORT_ALTER_TBS_MAXSIZE_LESSTHAN_CURRENT_SIZE` · [Back to contents](#contents)

- **Description:** The MAXSIZE attribute must be greater than or equal to the current size of the tablespace ( &lt;0%lu&gt;K ).
- **Cause:** The MAXSIZE attribute is less than the current size of the tablespace.
- **Action:** Verify that the MAXSIZE attribute is greater than or equal to the current size of the tablespace.

**`ERR-110E3`** · `0x110e30ae` · `smERR_ABORT_ALTER_TBS_AT_DROPPED_TBS` · [Back to contents](#contents)

- **Description:** Unable to alter a dropped tablespace.
- **Cause:** The tablespace was dropped.
- **Action:** Verify that the tablespace exists.

**`ERR-110E4`** · `0x110e40af` · `smERR_ABORT_ALTER_TBS_AT_OFFLINE_TBS` · [Back to contents](#contents)

- **Description:** Unable to alter an offline tablespace.
- **Cause:** The tablespace is offline.
- **Action:** Verify that the tablespace is online before attempting to alter it.

**`ERR-110E5`** · `0x110e50b0` · `smERR_ABORT_INVALID_CIMAGE_HEADER` · [Back to contents](#contents)

- **Description:** Invalid Checkpoint Image Header {SID:&lt;0%d&gt; - PPID:&lt;1%d&gt; - FID:&lt;2%d&gt;}.
- **Cause:** Invalid Checkpoint Image header.
- **Action:** Copy a valid Checkpoint Image to [MEM_DB_DIR].

**`ERR-110E6`** · `0x110e60b1` · `smERR_ABORT_DefaultDBFileSizeNotAlignedToChunkSize` · [Back to contents](#contents)

- **Description:** The value of the DEFAULT_MEM_DB_FILE_SIZE property must be a multiple of the expand chunk size ( EXPAND_CHUNK_PAGE_COUNT * PAGE_SIZE(32K) = &lt;0%lu&gt;K ).
- **Cause:** The value of DEFAULT_MEM_DB_FILE_SIZE property is not a multiple of the expand chunk size.
- **Action:** Verify that the value of DEFAULT_MEM_DB_FILE_SIZE property is a multiple of the expand chunk size.

**`ERR-110E7`** · `0x110e70b2` · `smERR_ABORT_CANNOT_ALTER_STATUS_OF_SYSTEM_TABLESPACE` · [Back to contents](#contents)

- **Description:** Unable to change the system tablespace status to OFFLINE or ONLINE.
- **Cause:** It is impossible to alter the status of a system tablespace whose type is SYSTEM, UNDO, or SYSTEM TEMP.
- **Action:** Verify that the tablespace is not a system tablespace.

**`ERR-110E8`** · `0x110e80b3` · `smERR_ABORT_CANNOT_ALTER_AUTOEXTEND_DICTIONARY_TABLESPACE` · [Back to contents](#contents)

- **Description:** Unable to alter the AUTOEXTEND mode of the dictionary tablespace.
- **Cause:** It is impossible to alter the AUTOEXTEND mode of the dictionary tablespace.
- **Action:** Verify that the tablespace is not the dictionary tablespace.

**`ERR-110E9`** · `0x110e90b4` · `smERR_ABORT_ALTER_TBS_ONOFF_ALLOWED_ONLY_AT_META_SERVICE_PHASE` · [Back to contents](#contents)

- **Description:** ALTER TABLESPACE ONLINE/OFFLINE execution is allowed only during the META/SERVICE phase.
- **Cause:** It is impossible to alter the status of a tablespace during the PROCESS or CONTROL phases.
- **Action:** Attempt this action during the META or SERVICE startup phases.

**`ERR-110EA`** · `0x110ea0b5` · `smERR_ABORT_SplitSizeNotAlignedToChunkSize` · [Back to contents](#contents)

- **Description:** The split size of the memory checkpoint image file must be a multiple of the expand chunk size ( EXPAND_CHUNK_PAGE_COUNT * PAGE_SIZE(32K) = &lt;0%lu&gt;K ).
- **Cause:** The split size of the memory checkpoint image file is not a multiple of the expand chunk size.
- **Action:** Verify that the split size of the memory checkpoint image file is a multiple of the expand chunk size.

**`ERR-110EB`** · `0x110eb0b6` · `smERR_ABORT_INVALID_CIMAGE_FILESPEC_FORMAT` · [Back to contents](#contents)

- **Description:** Invalid Checkpoint Image Filespec Format '&lt;0%s&gt;'.
- **Cause:** Invalid checkpoint image filespec format.
- **Action:** Check checkpoint image filespec format.

**`ERR-110EC`** · `0x110ec0b7` · `smERR_ABORT_INPUT_UNSTABLE_CIMAGE` · [Back to contents](#contents)

- **Description:** The checkpoint image '&lt;0%s&gt;' is not stable.
- **Cause:** The user tried to input a checkpoint image that is not stable.
- **Action:** Check the loganchor file and input a stable checkpoint image.

**`ERR-110ED`** · `0x110ed0b8` · `smERR_ABORT_ERROR_MEDIA_RECOVERY_TYPE` · [Back to contents](#contents)

- **Description:** Please execute incomplete media recovery in the CONTROL phase, or execute a restart recovery.
- **Cause:** Either media recovery is complete or unnecessary.
- **Action:** Restart normally.

**`ERR-110EE`** · `0x110ee0b9` · `smERR_ABORT_TBSInitSizeNotAlignedToChunkSize` · [Back to contents](#contents)

- **Description:** The initial size of the tablespace must be a multiple of the expand chunk size ( EXPAND_CHUNK_PAGE_COUNT * PAGE_SIZE(32K) = &lt;0%lu&gt;K ).
- **Cause:** The initial size of the tablespace is not a multiple of the expand chunk size.
- **Action:** Verify that the initial size of the tablespace is a multiple of the expand chunk size.

**`ERR-110EF`** · `0x110ef0ba` · `smERR_ABORT_UNABLE_TO_EXTEND_CHUNK_WHEN_AUTO_EXTEND_OFF` · [Back to contents](#contents)

- **Description:** Unable to extend the tablespace(&lt;0%s&gt;) when AUTOEXTEND mode is OFF.
- **Cause:** The user tried to extend the tablespace when the AUTOEXTEND mode of the tablespace was OFF.
- **Action:** Use the ALTER TABLESPACE AUTOEXTEND ON statement to set AUTOEXTEND mode to ON.

**`ERR-110F0`** · `0x110f00bb` · `smERR_ABORT_UNABLE_TO_EXTEND_CHUNK_MORE_THAN_MEM_MAX_DB_SIZE` · [Back to contents](#contents)

- **Description:** Unable to extend the tablespace (&lt;0%s&gt;) because the database would be larger than MEM_MAX_DB_SIZE(&lt;1%lu&gt;K).
- **Cause:** The user tried to extend the tablespace, but the size of the database would be larger than MEM_MAX_DB_SIZE.
- **Action:** Enlarge MEM_MAX_DB_SIZE or drop another tablespace.

**`ERR-110F1`** · `0x110f10bc` · `smERR_ABORT_UNABLE_TO_EXTEND_CHUNK_MORE_THAN_TBS_MAXSIZE` · [Back to contents](#contents)

- **Description:** Unable to extend the tablespace (&lt;0%s&gt;) because the current size of the tablespace (&lt;1%lu&gt;K) would be larger than MAXSIZE (&lt;2%lu&gt;K) of the tablespace.
- **Cause:** The user tried to extend the tablespace, but the size of the tablespace would exceed MAXSIZE for the tablespace.
- **Action:** Use the ALTER TABLESPACE AUTOEXTEND ON MAXSIZE statement to change the MAXSIZE for the tablespace.

**`ERR-110F3`** · `0x110f30bd` · `smERR_ABORT_PAGE_RANGE_ERROR` · [Back to contents](#contents)

- **Description:** Invalid Page Range. Valid Page Range = 1 ~ &lt;0%d&gt;.
- **Cause:** The page range is invalid.
- **Action:** Specify a valid page range.

**`ERR-110F4`** · `0x110f40be` · `smERR_ABORT_TABLESPACE_IS_ALREADY_ONLINE` · [Back to contents](#contents)

- **Description:** The tablespace is already in ONLINE mode.
- **Cause:** The user tried to execute ��ALTER TABLESPACE ONLINE�� on a tablespace that is already in ONLINE mode.
- **Action:** Verify that the table space is not in ONLINE mode before attempting this action.

**`ERR-110F5`** · `0x110f50bf` · `smERR_ABORT_TABLESPACE_IS_ALREADY_OFFLINE` · [Back to contents](#contents)

- **Description:** The tablespace is already in OFFLINE mode.
- **Cause:** The user tried to execute ��ALTER TABLESPACE OFFLINE�� on a tablespace that is already in OFFLINE mode.
- **Action:** Verify that the table space is not in OFFLINE mode before attempting this action.

**`ERR-110F6`** · `0x110f60c0` · `smERR_ABORT_DUMP_EMPTY_OBJECT` · [Back to contents](#contents)

- **Description:** Empty dump object.
- **Cause:** You did not specify a dump object for the dump table.
- **Action:** Verify that you have set a dump object for the dump table.

**`ERR-110F8`** · `0x110f80c1` · `smERR_ABORT_CannotDiscardTableSpace` · [Back to contents](#contents)

- **Description:** Unable to change the tablespace to discard mode.
- **Cause:** It is impossible to change the tablespace to discard mode because its type is SYSTEM, UNDO or SYSTEM_TEMP.
- **Action:** Verify that the tablespace is not a system tablespace.

**`ERR-110F9`** · `0x110f90c2` · `smERR_ABORT_MEDIA_RECOVERY_IS_NOT_SUPPORT_SHARED_MEMORY` · [Back to contents](#contents)

- **Description:** Media Recovery is not supported by the shared memory version.
- **Cause:** ALTER DATABASE RECOVER DATABASE is not supported for shared memory versions.
- **Action:** Verify that the SHM_DB_KEY property is set to zero.

**`ERR-110FA`** · `0x110fa0c3` · `smERR_ABORT_CannotAllocLogBufferMemory` · [Back to contents](#contents)

- **Description:** Cannot allocate memory for the volatile log buffer.
- **Cause:** Insufficient memory.
- **Action:** Retry this statement in autocommit mode.

**`ERR-110FB`** · `0x110fb0c4` · `smERR_ABORT_UNABLE_TO_USE_OFFLINE_TBS` · [Back to contents](#contents)

- **Description:** Unable to use an offline tablespace. (NAME=&lt;0%s&gt;).
- **Cause:** The user tried to use an offline tablespace.
- **Action:** Execute the ALTER TABLESPACE ONLINE statement and try again.

**`ERR-110FC`** · `0x110fc0c5` · `smERR_ABORT_UNABLE_TO_USE_DISCARDED_TBS` · [Back to contents](#contents)

- **Description:** Unable to use a discarded tablespace. (NAME=&lt;0%s&gt;).
- **Cause:** The user tried to use a discarded tablespace.
- **Action:** Execute the DROP TABLESPACE statement and recreate the tablespace.

**`ERR-110FD`** · `0x110fd0c6` · `smERR_ABORT_TBS_ALREADY_DISCARDED` · [Back to contents](#contents)

- **Description:** The tablespace has already been discarded.
- **Cause:** The user tried to discard a tablespace that has already been discarded.
- **Action:** Execute the DROP TABLESPACE statement and recreate the tablespace.

**`ERR-110FE`** · `0x110fe0c7` · `smERR_ABORT_AUTOEXT_ON_UNALLOWED_FOR_USED_UP_FILE` · [Back to contents](#contents)

- **Description:** The autoextend attribute of a data file that has been used up cannot be switched on.
- **Cause:** The user tried to turn on the autoextend attribute for a data file that has been used up.
- **Action:** Try again with a current or unused data file.

**`ERR-110FF`** · `0x110ff0c8` · `smERR_ABORT_StmtMaxDepthLevel` · [Back to contents](#contents)

- **Description:** The statement depth has reached the maximum level.
- **Cause:** The depth of the statement is greater than 255.
- **Action:** Investigate the reason for the statement depth.

**`ERR-11100`** · `0x111000c9` · `smERR_ABORT_UNABLE_TO_EXTEND_CHUNK_MORE_THAN_VOLATILE_MAX_DB_SIZE` · [Back to contents](#contents)

- **Description:** Unable to extend the tablespace (&lt;0%s&gt;) because the database would be larger than VOLATILE_MAX_DB_SIZE (&lt;1%lu&gt;K).
- **Cause:** The user tried to extend the tablespace, but the size of the database would be larger than VOLATILE_MAX_DB_SIZE.
- **Action:** Increase the VOLATILE_MAX_DB_SIZE value or drop another tablespace.

**`ERR-11101`** · `0x111010ca` · `smERR_ABORT_UNABLE_TO_BACKUP_FOR_VOLATILE_TABLESPACE` · [Back to contents](#contents)

- **Description:** Unable to back up a volatile tablespace.
- **Cause:** The user tried to back up a volatile tablespace.
- **Action:** It is not necessary to back up volatile tablespaces.

**`ERR-11102`** · `0x111020cb` · `smERR_ABORT_UNABLE_TO_ALTER_ONLINE_CUZ_MEM_MAX_DB_SIZE` · [Back to contents](#contents)

- **Description:** Unable to change the tablespace status (NAME=&lt;0%s&gt;, SIZE=&lt;1%lu&gt;K) to ONLINE because the database would be larger than MEM_MAX_DB_SIZE (&lt;2%lu&gt;K). ( Current Database Size = &lt;3%lu&gt;K ).
- **Cause:** The user tried to bring the tablespace online, but the size of the database would be larger than MEM_MAX_DB_SIZE.
- **Action:** Increase the MEM_MAX_DB_SIZE value or bring another tablespace offline, and try again.

**`ERR-11103`** · `0x111030cc` · `smERR_ABORT_UNABLE_TO_CREATE_CUZ_MEM_MAX_DB_SIZE` · [Back to contents](#contents)

- **Description:** Unable to create the tablespace (NAME=&lt;0%s&gt;, SIZE=&lt;1%lu&gt;K) because the database would be larger than MEM_MAX_DB_SIZE (&lt;2%lu&gt;K). ( Current Database Size = &lt;3%lu&gt;K ).
- **Cause:** The user tried to create a tablespace, but the size of the database would be larger than MEM_MAX_DB_SIZE.
- **Action:** Increase the MEM_MAX_DB_SIZE value or bring another tablespace offline.

**`ERR-11104`** · `0x111040cd` · `smERR_ABORT_FileNameIsNullString` · [Back to contents](#contents)

- **Description:** The length of the filename is zero.
- **Cause:** The filename is an empty string.
- **Action:** Enter a valid filename for the file to be created.

**`ERR-11105`** · `0x111050ce` · `smERR_ABORT_InvalidExtendFileSizeOSLimit` · [Back to contents](#contents)

- **Description:** The data file cannot be extended because the requested size is bigger than the OS file limit size. ( Request Size : &lt;0%lu&gt; pages, OS File Limit Size : &lt;1%lu&gt; pages ).
- **Cause:** The resize (extend) value is too big.
- **Action:** Use a suitable value for the resize action.

**`ERR-11107`** · `0x111070cf` · `smERR_ABORT_UNABLE_TO_CREATE_CUZ_VOL_MAX_DB_SIZE` · [Back to contents](#contents)

- **Description:** Unable to create the tablespace (NAME=&lt;0%s&gt;, SIZE=&lt;1%lu&gt;K) because the database would be larger than VOLATILE_MAX_DB_SIZE(&lt;2%lu&gt;K). ( Current Total Volatile Tablespace Size = &lt;3%lu&gt;K ).
- **Cause:** The user tried to create the tablespace, but the total size of the volatile tablespace would be larger than VOLATILE_MAX_DB_SIZE.
- **Action:** Increase the VOLATILE_MAX_DB_SIZE value or drop another volatile tablespace.

**`ERR-11108`** · `0x111080d0` · `smERR_ABORT_LogFileSizeNotAlignedToDirectIOPageSize` · [Back to contents](#contents)

- **Description:** The size of the logfile is not aligned to DIRECT_IO_PAGE_SIZE.
- **Cause:** The size of the logfile is not an exact multiple of DIRECT_IO_PAGE_SIZE.
- **Action:** Verify that the size of the logfile is an exact multiple of DIRECT_IO_PAGE_SIZE.

**`ERR-11109`** · `0x111090d1` · `smERR_ABORT_MAX_AGER_COUNT_LT_MIN_AGER_COUNT` · [Back to contents](#contents)

- **Description:** MAX_LOGICAL_AGER_COUNT property is less than MIN_LOGICAL_AGER_COUNT property. ( MAX_LOGICAL_AGER_COUNT=&lt;0%d&gt;, MIN_LOGICAL_AGER_COUNT=&lt;1%d&gt; ).
- **Cause:** The user has specified a maximum number of logical agers that is less than the minimum number of logical agers.
- **Action:** Verify that the MAX_LOGICAL_AGER_COUNT value is greater than or equal to the MIN_LOGICAL_AGER_COUNT value.

**`ERR-1110A`** · `0x1110a0d2` · `smERR_ABORT_AGER_COUNT_OUT_OF_MAX_COUNT` · [Back to contents](#contents)

- **Description:** The LOGICAL_AGER_COUNT property value is greater than the MAX_LOGICAL_AGER_COUNT property value. ( LOGICAL_AGER_COUNT=&lt;0%d&gt;, MAX_LOGICAL_AGER_COUNT=&lt;1%d&gt; ).
- **Cause:** The LOGICAL_AGER_COUNT property value is greater than the MAX_LOGICAL_AGER_COUNT property value.
- **Action:** Verify the LOGICAL_AGER_COUNT property value is less than or equal to the MAX_LOGICAL_AGER_COUNT property value.

**`ERR-1110B`** · `0x1110b0d3` · `smERR_ABORT_AGER_COUNT_OUT_OF_MIN_COUNT` · [Back to contents](#contents)

- **Description:** The LOGICAL_AGER_COUNT property value is less than the MIN_LOGICAL_AGER_COUNT property value. ( LOGICAL_AGER_COUNT=&lt;0%d&gt;, MIN_LOGICAL_AGER_COUNT=&lt;1%d&gt; ).
- **Cause:** The LOGICAL_AGER_COUNT property value is less than the MIN_LOGICAL_AGER_COUNT property value.
- **Action:** Verify the LOGICAL_AGER_COUNT property value is greater than or equal to the MIN_LOGICAL_AGER_COUNT property value.

**`ERR-1110D`** · `0x1110d0d5` · `smERR_ABORT_NOT_NULL_VIOLATION` · [Back to contents](#contents)

- **Description:** Unable to add NOT NULL constraint to the specified column because it already contains null values.
- **Cause:** The NOT NULL constraint cannot be added to the specified column because it already contains null values.
- **Action:** Remove all null values from the column prior to adding the NOT NULL constraint.

**`ERR-11110`** · `0x111100d6` · `smERR_ABORT_INCONSISTENT_INDEX` · [Back to contents](#contents)

- **Description:** The index is inconsistent.
- **Cause:** The index is inconsistent.
- **Action:** Check index consistency and rebuild the index.

**`ERR-11112`** · `0x111120d8` · `smERR_ABORT_Not_Support_MMap` · [Back to contents](#contents)

- **Description:** The OS does not support mmap.
- **Cause:** The OS does not support mmap.
- **Action:** Check LOG_BUFFER_TYPE.

**`ERR-11114`** · `0x111140d9` · `smERR_ABORT_INVALID_DUMP_OBJECT` · [Back to contents](#contents)

- **Description:** Invalid dump object.
- **Cause:** The object is not valid for a dump table.
- **Action:** Verify that a valid dump object has been used for the dump table.

**`ERR-11115`** · `0x111150da` · `smERR_ABORT_TBS_ATTR_FLAG_ALREADY_SET` · [Back to contents](#contents)

- **Description:** The tablespace attribute has already been set to the given value.
- **Cause:** The LOG COMPRESS attribute already corresponds to the given value.
- **Action:** No action is necessary.

**`ERR-11116`** · `0x111160db` · `smERR_ABORT_TABLE_ATTR_FLAG_ALREADY_SET` · [Back to contents](#contents)

- **Description:** The table attribute has already been set to the given value.
- **Cause:** The attribute is already the same as the given value.
- **Action:** No action is necessary.

**`ERR-11117`** · `0x111170dc` · `smERR_ABORT_UNABLE_TO_COMPRESS_VOLATILE_TBS_LOG` · [Back to contents](#contents)

- **Description:** Log compression is not supported for volatile tablespaces.
- **Cause:** The user tried to compress a volatile tablespace log.
- **Action:** No action is necessary.

**`ERR-11118`** · `0x111180dd` · `smERR_ABORT_TOO_MANY_UPDATE_LOG` · [Back to contents](#contents)

- **Description:** The update log size '&lt;0%lu&gt;' is bigger than TRX_UPDATE_MAX_LOGSIZE '&lt;1%lu&gt;'.
- **Cause:** The update log size '&lt;%lu&gt;' is bigger than TRX_UPDATE_MAX_LOGSIZE '&lt;%lu&gt;'.
- **Action:** TRX_UPDATE_MAX_LOGSIZE is too small.

**`ERR-1111A`** · `0x1111a0de` · `smERR_ABORT_Invalid_DataFile_Create_LSN` · [Back to contents](#contents)

- **Description:** The create LSN (&lt;0%u&gt;, &lt;1%u&gt;, &lt;2%u&gt;) of the data file (&lt;3%s&gt;) is bigger than the restart redo LSN (&lt;4%u&gt;, &lt;5%u&gt;, &lt;6%u&gt;).
- **Cause:** The data file is invalid.
- **Action:** Verify that the data file was backed up correctly.

**`ERR-1111F`** · `0x1111f0df` · `smERR_ABORT_PageCorrupted` · [Back to contents](#contents)

- **Description:** A page is corrupt. ( Current Space ID : &lt;0%d&gt;, Current Page ID : &lt;1%d&gt;, The corresponding page has been dumped to "$ALTIBASE_HOME/trc/altibase_dump.log". ).
- **Cause:** The page was not written completely.
- **Action:** Recover the tablespace that contains the corrupt page with backup and recovery utilities.

**`ERR-11120`** · `0x111200e0` · `smERR_ABORT_INCONSISTENT_TABLE` · [Back to contents](#contents)

- **Description:** The table is inconsistent.
- **Cause:** The table is inconsistent.
- **Action:** Recreate the table.

**`ERR-11121`** · `0x111210e1` · `smERR_ABORT_CANNOT_ADD_DataFile` · [Back to contents](#contents)

- **Description:** It is impossible to add any more data files.
- **Cause:** The number of files has reached the limit.
- **Action:** Refrain from attempting this action.

**`ERR-11122`** · `0x111220e2` · `smERR_ABORT_CANT_SHRINK_BELOW_HWM` · [Back to contents](#contents)

- **Description:** It is impossible to shrink this file. ( Request Size : &lt;0%lu&gt; pages, Used File Size : &lt;1%lu&gt; pages ).
- **Cause:** An attempt was made to shrink the file below HWM.
- **Action:** Refrain from attempting this action.

**`ERR-11123`** · `0x111230e3` · `smERR_ABORT_NOT_ENOUGH_SPACE` · [Back to contents](#contents)

- **Description:** The tablespace does not have enough free space ( TBS Name :&lt;0%s&gt; ).
- **Cause:** The tablespace does not have enough free space.
- **Action:** Add a new data file.

**`ERR-11124`** · `0x111240e4` · `smERR_ABORT_FILE_IS_TOO_SMALL` · [Back to contents](#contents)

- **Description:** Not even one extent can be created. ( Request Init Size : &lt;0%lu&gt; pages, Minimum File Size : &lt;1%lu&gt; pages ).
- **Cause:** The file is too small for even one extent.
- **Action:** Retry with a greater size.

**`ERR-11126`** · `0x111260e5` · `smERR_ABORT_SegmentExceedMaxExtents` · [Back to contents](#contents)

- **Description:** Max no. of extents reached for segment ( TBSID : &lt;0%u&gt;, SEGHDR_FID : &lt;1%u&gt;, SEGHDR_FPID : &lt;2%u&gt;, CurrExtCnt : &lt;3%u&gt;, MaxExtCnt : &lt;4%u&gt; ).
- **Cause:** The maximum number of extents has been reached for this segment.
- **Action:** Increase the MAXEXTENTS value for this segment.

**`ERR-11127`** · `0x111270e6` · `smERR_ABORT_NotExistSegment` · [Back to contents](#contents)

- **Description:** The segment does not exist or is not in a valid state.
- **Cause:** The segment does not exist or is not in a valid state.
- **Action:** Verify that the segment object is valid.

**`ERR-11128`** · `0x111280e7` · `smERR_ABORT_SHRINK_SIZE_IS_TOO_SMALL` · [Back to contents](#contents)

- **Description:** The requested size of the data file is less than the minimum file size. ( Request Size : &lt;0%lu&gt; pages, Minimum File Size : &lt;1%lu&gt; pages ).
- **Cause:** The file is too small for even one extent.
- **Action:** Increase the file size.

**`ERR-11129`** · `0x111290e8` · `smERR_ABORT_TOO_MANY_DATA_FILE` · [Back to contents](#contents)

- **Description:** The Tablespace has too many data files.
- **Cause:** An attempt was made to create the Tablespace with too many data files.
- **Action:** Reduce the number of data files in the Tablespace to 1024 or less.

**`ERR-1112D`** · `0x1112d0e9` · `smERR_ABORT_smiInvalidFlusherID` · [Back to contents](#contents)

- **Description:** The flusher ID [&lt;0%d&gt;] must be less than &lt;1%d&gt;.
- **Cause:** The flusher ID is invalid.
- **Action:** Check the flusher count.

**`ERR-1112E`** · `0x1112e0ea` · `smERR_ABORT_sdbFlusherNotStarted` · [Back to contents](#contents)

- **Description:** The flusher [&lt;0%d&gt;] was not started.
- **Cause:** The flusher was not started.
- **Action:** Check the flusher status.

**`ERR-1112F`** · `0x1112f0eb` · `smERR_ABORT_sdbFlusherRunning` · [Back to contents](#contents)

- **Description:** The flusher [&lt;0%d&gt;] is already running.
- **Cause:** The flusher cannot be started because it is already running.
- **Action:** Check the flusher status.

**`ERR-11130`** · `0x111300ec` · `smERR_ABORT_ILLEGAL_REQ_BUFFER_SIZE` · [Back to contents](#contents)

- **Description:** BUFFER_AREA_SIZE has to be larger than current BUFFER_AREA_SIZE.
- **Cause:** The current version of DBVM doesn't support decreasing the buffer area size.
- **Action:** If you want to decrease the buffer area size, first shut down DBVM and set a suitable value for the property. Then start DBVM again.

**`ERR-11132`** · `0x111320ed` · `smERR_ABORT_INVALID_BUFFER_EXPAND_SIZE` · [Back to contents](#contents)

- **Description:** |BUFFER_AREA_SIZE - current BUFFER_AREA_SIZE| must be larger than BUFFER_AREA_CHUNK_SIZE.
- **Cause:** |BUFFER_AREA_SIZE - current BUFFER_AREA_SIZE| is smaller than BUFFER_AREA_CHUNK_SIZE.
- **Action:** Enter another value for BUFFER_AREA_SIZE.

**`ERR-11134`** · `0x111340ee` · `smERR_ABORT_Not_Support_function` · [Back to contents](#contents)

- **Description:** DBVM doesn't support this function.
- **Cause:** DBVM doesn't support this function.
- **Action:** Check the manual.

**`ERR-11135`** · `0x111350ef` · `smERR_ABORT_AlreadyExistLogFile` · [Back to contents](#contents)

- **Description:** The Log file already exists.
- **Cause:** The Log file already exists.
- **Action:** Confirm that you have executed destroydb.

**`ERR-11136`** · `0x111360f0` · `smERR_ABORT_AlreadyExistLogAnchorFile` · [Back to contents](#contents)

- **Description:** The LogAnchor file already exists.
- **Cause:** The LogAnchor file already exists.
- **Action:** Confirm that you have executed destroydb.

**`ERR-11137`** · `0x111370f1` · `smERR_ABORT_UseFileInTheTBS` · [Back to contents](#contents)

- **Description:** The file name [&lt;0%s&gt;] is in use by the tablespace [&lt;1%s&gt;].
- **Cause:** The file name is in use by a tablespace.
- **Action:** Choose another destination file name.

**`ERR-11138`** · `0x111380f2` · `smERR_ABORT_BUFFER_MANAGER_BUSY` · [Back to contents](#contents)

- **Description:** The buffer area size cannot be changed because of transactions.
- **Cause:** There are currently executing transactions.
- **Action:** Try again when the system is not busy.

**`ERR-11139`** · `0x111390f3` · `smERR_ABORT_CannotCreateSegInUndoTBS` · [Back to contents](#contents)

- **Description:** Cannot create segments in an undo tablespace.
- **Cause:** Cannot create a table or index in an undo tablespace.
- **Action:** Use another tablespace.

**`ERR-1113B`** · `0x1113b0f5` · `smERR_ABORT_Datafile_Header_Read_Failure` · [Back to contents](#contents)

- **Description:** File header not read from database file '&lt;0%s&gt;'.
- **Cause:** The DBFile was not found, or the DBFileHdr value in the DBFile could not be read.
- **Action:** Check the DBFile.

**`ERR-1113C`** · `0x1113c0f6` · `smERR_ABORT_Datafile_Header_Write_Failure` · [Back to contents](#contents)

- **Description:** File header of database file '&lt;0%s&gt;' not written.
- **Cause:** The DBFile was not found, or the DBFileHdr was not written in the DBFile.
- **Action:** Check the DBFile.

**`ERR-1113D`** · `0x1113d0f7` · `smERR_ABORT_NotFoundDataFileByPath` · [Back to contents](#contents)

- **Description:** Data file not found  '&lt;0%s&gt;'.
- **Cause:** Data file not found.
- **Action:** Check the data file.

**`ERR-1113E`** · `0x1113e0f8` · `smERR_ABORT_EXTENT_SIZE_IS_TOO_SMALL` · [Back to contents](#contents)

- **Description:** An extent size for an auto segment space managed tablespace must have at least 5 blocks.
- **Cause:** The user tried to create a tablespace with an invalid (too small) extent size.
- **Action:** Create a tablespace with a valid (greater than PAGESIZE * 5) extent size.

**`ERR-11140`** · `0x111400f9` · `smERR_ABORT_LogSizeExceedLogFileSize` · [Back to contents](#contents)

- **Description:** The size of a log record exceeds the logfile size ( logfile size &lt;0%d&gt; bytes, log record size &lt;1%d&gt; bytes ).
- **Cause:** The size of a log record exceeds the logfile size.
- **Action:** Change the property to a suitable value and recreate the database.

**`ERR-11141`** · `0x111410fa` · `smERR_ABORT_Invalid_Mtx_LatchStack_Size` · [Back to contents](#contents)

- **Description:** The mini transaction's latchstack size is not 1.
- **Cause:** Internal mtx misuse.
- **Action:** Send a bug report to the vendor.

**`ERR-11145`** · `0x111450fb` · `smERR_ABORT_AllFlushersStopped` · [Back to contents](#contents)

- **Description:** You cannot run the DCL command because all flushers are stopped.
- **Cause:** All flushers are stopped.
- **Action:** Start some flushers.

**`ERR-11146`** · `0x111460fc` · `smERR_ABORT_DW_FILE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** There is no double write file.
- **Cause:** The DOUBLE_WRITE_DIRECTORY property has been modified.
- **Action:** Check your properties.

**`ERR-11147`** · `0x111470fd` · `smERR_ABORT_INVALID_LOGFILE` · [Back to contents](#contents)

- **Description:** Invalid logfile ( File Name : &lt;0%s&gt; ).
- **Cause:** The log file is invalid.
- **Action:** Check the logfile.

**`ERR-11149`** · `0x111490fe` · `smERR_ABORT_WrongVerifyDiskIndexCount` · [Back to contents](#contents)

- **Description:** The number of __SM_VERIFY_DISK_INDEX_NAME(&lt;0%d&gt;) is not __SM_VERIFY_DISK_INDEX_COUNT(&lt;1%d&gt;).
- **Cause:** The number of __SM_VERIFY_DISK_INDEX_NAME is different from __SM_VERIFY_DISK_INDEX_COUNT.
- **Action:** Check __SM_VERIFY_DISK_INDEX_COUNT and the number of __SM_VERIFY_DISK_INDEX_NAME.

**`ERR-1114A`** · `0x1114a0ff` · `smERR_ABORT_TX_ALLOC` · [Back to contents](#contents)

- **Description:** Failed to allocate a transaction.
- **Cause:** Allocating the transaction took too long.
- **Action:** Check the transaction table status.

**`ERR-1114C`** · `0x1114c101` · `smERR_ABORT_DROP_CPATH_NOT_YET_MOVED_CIMG_IN_CPATH` · [Back to contents](#contents)

- **Description:** The checkpoint image '&lt;0%s&gt;' has not yet been moved from the checkpoint path '&lt;1%s&gt;'.
- **Cause:** An attempt was made to drop a checkpoint path that contains a checkpoint image.
- **Action:** Move the checkpoint image to another checkpoint path.

**`ERR-1114D`** · `0x1114d102` · `smERR_ABORT_DML_AFTER_INSERT_APPEND` · [Back to contents](#contents)

- **Description:** This DML operation is not permitted.
- **Cause:** An attempt was made to execute DML operations during Direct-Path INSERT.
- **Action:** Execute DML operations after Direct-Path INSERT is Terminated.

**`ERR-1114E`** · `0x1114e103` · `smERR_ABORT_NOT_FOUND_LOGFILE` · [Back to contents](#contents)

- **Description:** No log files could be found in the '&lt;0%s&gt;' directory.
- **Cause:** The specified directory did not contain any log files.
- **Action:** Check the specified directory.

**`ERR-1114F`** · `0x1114f104` · `smERR_ABORT_EXIST_ACTIVE_TRANS_IN_RECOV` · [Back to contents](#contents)

- **Description:** Recovery failure. Active transactions exist.
- **Cause:** All transactions that were commenced during the startup phase must be completed before the recovery phase.
- **Action:** Check for and end all active transactions during the control phase.

**`ERR-11150`** · `0x11150105` · `smERR_ABORT_InitSizeExceedMaxSize` · [Back to contents](#contents)

- **Description:** The INITSIZE of the data file exceeds the MAXSIZE of the data file.
- **Cause:** The INITSIZE of the data file exceeds the MAXSIZE of the data file.
- **Action:** Check the INITSIZE and MAXSIZE of the data file.

**`ERR-11151`** · `0x11151106` · `smERR_ABORT_InitSizePropExceedMaxSizeProp` · [Back to contents](#contents)

- **Description:** The value of the &lt;0%s&gt; property exceeds the value of the &lt;1%s&gt; property.
- **Cause:** The value of the INITSIZE property exceeds the value of the MAXSIZE property.
- **Action:** Check the properties pertaining to the size of the data file.

**`ERR-11152`** · `0x11152107` · `smERR_ABORT_MaxSizePropExceedOSLimit` · [Back to contents](#contents)

- **Description:** The value of the &lt;0%s&gt; property exceeds the OS file size limit. ( Max Size Property : &lt;1%lu&gt;, OS file size limit : &lt;2%lu&gt; ).
- **Cause:** The MAXSIZE property of the data file exceeds the OS file size limit.
- **Action:** Set the MAXSIZE of the data file appropriately.

**`ERR-11153`** · `0x11153108` · `smERR_ABORT_InitSizeExceedOSLimit` · [Back to contents](#contents)

- **Description:** The INITSIZE of the data file exceeds the OS file size limit. ( Request Init Size : &lt;0%lu&gt; pages, OS file size limit : &lt;1%lu&gt; pages ).
- **Cause:** The MAXSIZE of the data file exceeds the OS file size limit.
- **Action:** Set the MAXSIZE of the data file appropriately.

**`ERR-11154`** · `0x11154109` · `smERR_ABORT_MaxSizeExceedOSLimit` · [Back to contents](#contents)

- **Description:** The MAXSIZE of the data file exceeds the OS file size limit. ( Request Max Size : &lt;0%lu&gt; pages, OS file size limit : &lt;1%lu&gt; pages ).
- **Cause:** The MAXSIZE of the data file exceeds the OS file size limit.
- **Action:** Set the MAXSIZE of the data file appropriately.

**`ERR-11155`** · `0x1115510a` · `smERR_ABORT_InvalidFileSizeOnLogAnchor` · [Back to contents](#contents)

- **Description:** The file size reported for the file &lt;0%s&gt; is invalid. ( Init Size : &lt;1%lu&gt; pages, Current Size : &lt;2%lu&gt; pages, Max Size : &lt;3%lu&gt; pages, Maximum File Size &lt;4%lu&gt; pages ).
- **Cause:** Invalid information about the size of a data file is stored in a loganchor file.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-11156`** · `0x1115610b` · `smERR_ABORT_InvalidExtendFileSizeMaxSize` · [Back to contents](#contents)

- **Description:** The requested size of the data file exceeds the MAXSIZE for the data file. ( Requested Size : &lt;0%lu&gt; pages, Max Size : &lt;1%lu&gt; pages ).
- **Cause:** The specified file size value is too big.
- **Action:** Set the value for the file size appropriately.

**`ERR-11157`** · `0x1115710c` · `smERR_ABORT_WRONG_ENTRY_ID` · [Back to contents](#contents)

- **Description:** __MANUAL_BINDING_TRANSACTION_SEGMENT_BY_ENTRY_ID '&lt;0%d&gt;' exceeds the total entry count '&lt;1%d&gt;'.
- **Cause:** The entry ID specified in __MANUAL_BINDING_TRANSACTION_SEGMENT_BY_ENTRY_ID is too high.
- **Action:** Set the value of __MANUAL_BINDING_TRANSACTION_SEGMENT_BY_ENTRY_ID property to a value less than the total entry count.

**`ERR-11158`** · `0x1115810d` · `smERR_ABORT_NOT_AVAILABLE_ENTRY` · [Back to contents](#contents)

- **Description:** __MANUAL_BINDING_TRANSACTION_SEGMENT_BY_ENTRY_ID '&lt;0%d&gt;' has already been bound in another transaction.
- **Cause:** The entry ID specified in __MANUAL_BINDING_TRANSACTION_SEGMENT_BY_ENTRY_ID has already been bound in another transaction.
- **Action:** Retry after a moment, or set the __MANUAL_BINDING_TRANSACTION_SEGMENT_BY_ENTRY_ID property to another value and try again.

**`ERR-11159`** · `0x1115910e` · `smERR_ABORT_DATA_PORT_INTERNAL_ERROR` · [Back to contents](#contents)

- **Description:** Internal import/export error.
- **Cause:** Unexpected internal error.
- **Action:** Notify DBVM technical support staff.

**`ERR-1115A`** · `0x1115a10f` · `smERR_ABORT_CORRUPTED_BLOCK` · [Back to contents](#contents)

- **Description:** A block is corrupt. ( BlockID  &lt;0%d&gt; ).
- **Cause:** A block appears to be corrupt.
- **Action:** Check the DataPort file.

**`ERR-1115B`** · `0x1115b110` · `smERR_ABORT_VERSION_NOT_SUPPORTED` · [Back to contents](#contents)

- **Description:** The DataPort file version is not supported. ( &lt;0%d&gt; &gt; &lt;1%d&gt;  ).
- **Cause:** The version of the DataPort file is too high.
- **Action:** Check the version of the database and the DataPort file.

**`ERR-1115C`** · `0x1115c111` · `smERR_ABORT_CANT_OPEN_FILE` · [Back to contents](#contents)

- **Description:** Cannot find the file. ( '&lt;0%s&gt;' ).
- **Cause:** The DataPort file does not exist.
- **Action:** Check the DataPort file name and try again.

**`ERR-1115D`** · `0x1115d112` · `smERR_ABORT_COLUMN_CHAINING_THRESHOLD_LAGER_THAN_BLOCK_SIZE` · [Back to contents](#contents)

- **Description:** The column-chaining threshold is greater than the maximum size(=BlockSize/2)( ColumnChainingThreshold:&lt;0%d&gt;, BlockSize:&lt;1%d&gt; ).
- **Cause:** The column-chaining threshold is greater than the maximum size(=BlockSize/2).
- **Action:** Set the column-chaining threshold to a value less than (BlockSize/2).

**`ERR-1115E`** · `0x1115e113` · `smERR_ABORT_CORRUPTED_HEADER` · [Back to contents](#contents)

- **Description:** The DataPort file header is corrupt.
- **Cause:** The Dataport file header appears to be corrupt.
- **Action:** Check the DataPort file.

**`ERR-1115F`** · `0x1115f114` · `smERR_ABORT_CheckpointPathIsNullString` · [Back to contents](#contents)

- **Description:** The length of the checkpoint path is zero.
- **Cause:** The value specified for the checkpoint path is a null string.
- **Action:** Provide a valid checkpoint path to be created.

**`ERR-11160`** · `0x11160115` · `smERR_ABORT_InvalidCheckpointPathABS` · [Back to contents](#contents)

- **Description:** The checkpoint path is not an absolute path.
- **Cause:** The checkpoint path is not an absolute path.
- **Action:** Check the ALTIBASE_HOME environment variable for this account.

**`ERR-11161`** · `0x11161116` · `smERR_ABORT_InvalidCheckpointPathKeyWord` · [Back to contents](#contents)

- **Description:** The checkpoint path contains special keywords or system reserved keywords.
- **Cause:** The checkpoint path contains special keywords or system reserved keywords.
- **Action:** Set the checkpoint path appropriately.

**`ERR-11162`** · `0x11162117` · `smERR_ABORT_TooLongCheckpointPath` · [Back to contents](#contents)

- **Description:** The checkpoint path is too long &lt;0%s&gt; &lt;1%s&gt;.
- **Cause:** The checkpoint path is too long.
- **Action:** Specify a checkpoint path that is within the allowable length for a checkpoint path.

**`ERR-11163`** · `0x11163118` · `smERR_ABORT_TooLongFilePath` · [Back to contents](#contents)

- **Description:** The total length of the file path and name is too long &lt;0%s&gt; &lt;1%s&gt;.
- **Cause:** The total length of the file path and name is too long.
- **Action:** Specify a file path and/or filename such that the total length of the file path and name is within the allowable length.

**`ERR-11164`** · `0x11164119` · `smERR_ABORT_AlreadyExistDBFiles` · [Back to contents](#contents)

- **Description:** The data file(s) already exists.
- **Cause:** The data file(s) already exists.
- **Action:** Ensure that you have executed destroydb and try again.

**`ERR-11165`** · `0x1116511a` · `smERR_ABORT_INTERNAL` · [Back to contents](#contents)

- **Description:** The storage manager experienced an internal server error.
- **Cause:** Internal server error.
- **Action:** Check the error number from the trace log and contact DBVM's Support Cente .

**`ERR-11166`** · `0x1116611b` · `smERR_ABORT_TRANSACTION_TABLE_SIZE_IS_NOT_POWER_OF_TWO` · [Back to contents](#contents)

- **Description:** TRANSACTION_TABLE_SIZE ['&lt;0%d&gt;'] is not a power of two.
- **Cause:** The value of the TRANSACTION_TABLE_SIZE property is not a power of two(=2^n).
- **Action:** Check the altibase.properties file and set the value of TRANSACTION_TABLE_SIZE to a power of two (2^n).

**`ERR-11167`** · `0x1116711c` · `smERR_ABORT_DB_FILE_SIZE_EXCEEDS_LIMIT` · [Back to contents](#contents)

- **Description:** The size of the DB file(&lt;0%s&gt;) exceeds the size specified in the MEM_MAX_DB_SIZE property.
- **Cause:** The MEM_MAX_DB_SIZE property is set to a value that is less than the current size of the DB file.
- **Action:** Check the altibase.properties file and increase the value of the MEM_MAX_DB_SIZE property.

**`ERR-11168`** · `0x1116811d` · `smERR_ABORT_LOG_FILE_MISSING` · [Back to contents](#contents)

- **Description:** Non-continuous log file numbers. ( &lt;0%s&gt; ).
- **Cause:** Either the server failed to remove an old log file, or a current log file has been lost for some unknown reason.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-11169`** · `0x1116911e` · `smERR_ABORT_FAILURE_DURABILITY_AT_STARTUP` · [Back to contents](#contents)

- **Description:** Restart recovery aborted to protect database durability.
- **Cause:** A log file has been lost. If restart recovery continues, DB durability and DB objects may be broken.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1116A`** · `0x1116a11f` · `smERR_ABORT_FAILURE_DRDB_WAL_AT_STARTUP` · [Back to contents](#contents)

- **Description:** Restart recovery aborted due to Write-Ahead-Logging failure.
- **Cause:** The server cannot find a log file that is necessary for restoring a DRDB object. If restart recovery continues, DB consistency may be broken.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1116B`** · `0x1116b120` · `smERR_ABORT_FAILURE_MRDB_WAL_AT_STARTUP` · [Back to contents](#contents)

- **Description:** Restart recovery aborted due to Write-Ahead-Logging failure.
- **Cause:** The server cannot find a log file that is necessary for restoring an MRDB object. If restart recovery continues, DB consistency may be broken.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1116C`** · `0x1116c121` · `smERR_ABORT_INCONSISTENT_DB` · [Back to contents](#contents)

- **Description:** Access blocked to prevent DB inconsistency from worsening.
- **Cause:** A SQL statement attempted to access a portion of the DB that is already inconsistent.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1116D`** · `0x1116d122` · `smERR_ABORT_INCONSISTENT_PAGE` · [Back to contents](#contents)

- **Description:** A page is inconsistent. ( Current Space ID : &lt;0%d&gt;, Current Page ID : &lt;1%d&gt; ).
- **Cause:** The page is not consistent.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-1116E`** · `0x1116e123` · `smERR_ABORT_ERR_INCONSISTENT_DB_AND_LOG_BUFFER_TYPE` · [Back to contents](#contents)

- **Description:** Could not perform emergency startup due to current LOG_BUFFER_TYPE setting.
- **Cause:** The current log buffer type setting (=0) forcefully records all logs, including emergency logs. However, emergency logs must not be recorded.
- **Action:** Set the value of the LOG_BUFFER_TYPE property to 1.

**`ERR-1116F`** · `0x1116f124` · `smERR_ABORT_LOGFILE_TOO_BIG_WITH_DIRECT_IO` · [Back to contents](#contents)

- **Description:** The logfile is too big. ( &lt;0%d&gt; &gt; &lt;1%d&gt; ).
- **Cause:** The size of the logfile exceeds the DIRECT I/O limitation.
- **Action:** Verify that the logfile is smaller than the DIRECT I/O limitation, or set the value of the LOG_IO_TYPE property to 0.

**`ERR-11171`** · `0x11171125` · `smERR_ABORT_InvalidChangeTrackingFile` · [Back to contents](#contents)

- **Description:** The change-tracking file is not valid. ( File Name :&lt;0%s&gt; ).
- **Cause:** The file was corrupted by an abnormal shutdown or some other unexpected activity.
- **Action:** Disable and re-enable the change-tracking manger.

**`ERR-11172`** · `0x11172126` · `smERR_ABORT_ChangeTrackingState` · [Back to contents](#contents)

- **Description:** Unexpected change-tracking manager state.
- **Cause:** The change-tracking manager is already enabled or disabled.
- **Action:** Check the state of the change-tracking manager.

**`ERR-11173`** · `0x11173127` · `smERR_ABORT_ErrUntilTag` · [Back to contents](#contents)

- **Description:** Can`t perform media recovery at point of backup tag. ( Backup Tag Name :&lt;0%s&gt; ).
- **Cause:** An attempt was made to restore the database using an invalid backup tag.
- **Action:** Restore the database using the correct backup tag.

**`ERR-11174`** · `0x11174128` · `smERR_ABORT_InvalidBackupInfoFile` · [Back to contents](#contents)

- **Description:** The backup information file is not valid. ( File Name :&lt;0%s&gt; ).
- **Cause:** The file was corrupted by an abnormal shutdown or some other unexpected activity.
- **Action:** Restore the backup information file from a recent backup.

**`ERR-11175`** · `0x11175129` · `smERR_ABORT_InvalidRestoreTime` · [Back to contents](#contents)

- **Description:** Can`t restore database to specified point of time.
- **Cause:** No backup file predating the specified time exists.
- **Action:** Restore the database to a more recent point in time.

**`ERR-11176`** · `0x1117612a` · `smERR_ABORT_NotDefinedIncrementalBackupPath` · [Back to contents](#contents)

- **Description:** No incremental backup path defined.
- **Cause:** No incremental backup path has been defined.
- **Action:** Specify an incremental backup directory.

**`ERR-11177`** · `0x1117712b` · `smERR_ABORT_AlreadyExistIncrementalBackupPath` · [Back to contents](#contents)

- **Description:** Incremental backup path already exists (Dir Name :&lt;0%s&gt; ).
- **Cause:** The incremental backup path already exists.
- **Action:** Change the incremental backup directory, or wait and try incremental backup again.

**`ERR-11178`** · `0x1117812c` · `smERR_ABORT_BackupInfoState` · [Back to contents](#contents)

- **Description:** Unexpected Backup Information Manager state.
- **Cause:** The Backup Information Manager is already enabled or disabled.
- **Action:** Check the state of the Backup Information Manager.

**`ERR-11179`** · `0x1117912d` · `smERR_ABORT_AlreadyExistPath` · [Back to contents](#contents)

- **Description:** Directory already exists (Dir Name :&lt;0%s&gt; ).
- **Cause:** The specified directory already exists.
- **Action:** Delete or rename the existing directory, or specify a different directory.

**`ERR-1117A`** · `0x1117a12e` · `smERR_ABORT_ThereIsNoDatabaseIncrementalBackup` · [Back to contents](#contents)

- **Description:** There is no incremental database backup.
- **Cause:** An incremental database backup has not been performed.
- **Action:** Perform an incremental database backup before restoring the database.

**`ERR-1117B`** · `0x1117b12f` · `smERR_ABORT_ThereIsNoIncrementalBackup` · [Back to contents](#contents)

- **Description:** There is no incremental backup.
- **Cause:** An incremental backup has not been performed.
- **Action:** Perform an incremental backup before restoring the database.

**`ERR-1117C`** · `0x1117c130` · `smERR_ABORT_FailToCreateDirectory` · [Back to contents](#contents)

- **Description:** Failed to create directory (Dir Name :&lt;0%s&gt; ).
- **Cause:** The specified directory could not be created.
- **Action:** Check the directory path or permission.

**`ERR-11180`** · `0x11180131` · `smERR_ABORT_DuplicateMultiplexDirPath` · [Back to contents](#contents)

- **Description:** A multiplex directory path (&lt;0%s&gt;) has been specified more than once.
- **Cause:** Duplicate multiplex directory path settings exist in LOG_MULTIPLEX_DIR and/or ARCHIVE_MULTIPLEX_DIR.
- **Action:** Check the LOG_MULTIPLEX_DIR and ARCHIVE_MULTIPLEX_DIR property settings and remove duplicate paths.

**`ERR-11181`** · `0x11181132` · `smERR_ABORT_WrongLogMultiplexDirCount` · [Back to contents](#contents)

- **Description:** Number of LOG_MULTIPLEX_DIR(&lt;0%d&gt;) directories not equal to LOG_MULTIPLEX_COUNT(&lt;1%d&gt;).
- **Cause:** The number of directories specified using the LOG_MULTIPLEX_DIR property is different from the value of LOG_MULTIPLEX_COUNT.
- **Action:** Set the value of LOG_MULTIPLEX_COUNT to the number of directories specified using LOG_MULTIPLEX_DIR.

**`ERR-11182`** · `0x11182133` · `smERR_ABORT_WrongArchMultiplexDirCount` · [Back to contents](#contents)

- **Description:** Number of ARCH_MULTIPLEX_DIR(&lt;0%d&gt;) directories not equal to ARCH_MULTIPLEX_COUNT(&lt;1%d&gt;).
- **Cause:** The number of directories specified using the ARCH_MULTIPLEX_DIR property is different from the value of ARCH_MULTIPLEX_COUNT.
- **Action:** Set the value of ARCH_MULTIPLEX_COUNT to the number of directories specified using ARCH_MULTIPLEX_DIR.

**`ERR-11184`** · `0x11184134` · `smERR_ABORT_NOT_ENOUGH_WORKAREA` · [Back to contents](#contents)

- **Description:** Insufficient free space in work area.
- **Cause:** There is not enough free space in the work area.
- **Action:** Increase the value of the TOTAL_WA_SIZE property.

**`ERR-11185`** · `0x11185135` · `smERR_ABORT_INVALID_SORTAREASIZE` · [Back to contents](#contents)

- **Description:** Insufficient sort area space.
- **Cause:** Cannot manage the page descriptor area due to the decrease in the sort area size.
- **Action:** Increase the value of the SORT_AREA_SIZE property.

**`ERR-11186`** · `0x11186136` · `smERR_ABORT_INVALID_HASHAREASIZE` · [Back to contents](#contents)

- **Description:** Insufficient hash area space.
- **Cause:** Cannot manage the page descriptor area due to the decrease in the hash area size.
- **Action:** Increase the value of the HASH_AREA_SIZE property.

**`ERR-11187`** · `0x11187137` · `smERR_ABORT_TEMP_FLUSHER_STOPPED` · [Back to contents](#contents)

- **Description:** Cannot sort or hash because all temp flushers are stopped.
- **Cause:** The temporary flushers have stopped due to some unexpected problem.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-11188`** · `0x11188138` · `smERR_ABORT_ALL_INDEX_DISABLED` · [Back to contents](#contents)

- **Description:** All Indexes are disabled.
- **Cause:** The requested action could not be performed because all of the indexes for the table are disabled.
- **Action:** Enable the index(es) and try again.

**`ERR-11189`** · `0x11189139` · `smERR_ABORT_PathIsNullString` · [Back to contents](#contents)

- **Description:** The length of the path is zero.
- **Cause:** The path is an empty string.
- **Action:** Provide a valid path to be created.

**`ERR-1118A`** · `0x1118a13a` · `smERR_ABORT_TablespaceLockUse` · [Back to contents](#contents)

- **Description:** X or S tablespace lock is not allowed while the TABLESPACE_LOCK_ENABLE property is 0.
- **Cause:** The user tried to execute a DDL command when the TABLESPACE_LOCK_ENABLE property was 0.
- **Action:** Change the TABLESPACE_LOCK_ENABLE value to 1.

**`ERR-1118C`** · `0x1118c13c` · `smERR_ABORT_sdsFlusherNotStarted` · [Back to contents](#contents)

- **Description:** The Secondary flusher [&lt;0%d&gt;] was not started.
- **Cause:** The flusher was not started.
- **Action:** Check the secondary flusher status.

**`ERR-1118D`** · `0x1118d13d` · `smERR_ABORT_sdsFlusherRunning` · [Back to contents](#contents)

- **Description:** The Secondary flusher [&lt;0%d&gt;] is already running.
- **Cause:** The flusher cannot be started because it is already running.
- **Action:** Check the secondary flusher status.

**`ERR-1118E`** · `0x1118e13e` · `smERR_ABORT_AllSecondaryFlushersStopped` · [Back to contents](#contents)

- **Description:** You cannot run the DCL command because all secondary flushers are stopped.
- **Cause:** All secondary flushers are stopped.
- **Action:** Start some secondary flushers.

**`ERR-1118F`** · `0x1118f13f` · `smERR_ABORT_PageMovedownStopped` · [Back to contents](#contents)

- **Description:** Failed to movedown pages.
- **Cause:** Cannot movedown page to the secondary buffer.
- **Action:** Check the secondary buffer.

**`ERR-11190`** · `0x11190140` · `smERR_ABORT_PageMoveUpStopped` · [Back to contents](#contents)

- **Description:** Failed to moveup a page.
- **Cause:** Cannot moveup page to the secondary buffer.
- **Action:** Check the secondary buffer.

**`ERR-11193`** · `0x11193143` · `smERR_ABORT_InvalidSecondaryBufferHdr` · [Back to contents](#contents)

- **Description:** Invalid Secondary Buffer File file header.
- **Cause:** Invalid Secondary Buffer File header.
- **Action:** Copy a valid file to [SECONDARY_BUFFER_FILE_DIRECTORY].

**`ERR-11194`** · `0x11194144` · `smERR_ABORT_invalid_secondary_buffer_propperty` · [Back to contents](#contents)

- **Description:** Invalid Secondary Buffer property. size=&lt;0%d&gt;, PATH = &lt;1%s&gt;.
- **Cause:** The SECONDARY_BUFFER_XXXX property value is invalid.
- **Action:** Check the environment variable SECONDARY_BUFFER_XXXX.

**`ERR-11195`** · `0x11195145` · `smERR_ABORT_service_secondary_buffer_in_recv` · [Back to contents](#contents)

- **Description:** Recovery failure. Secondary Buffer is serving.
- **Cause:** Secondary Buffer service cannot be served before the recovery phase.
- **Action:** Check the environment variable SECONDARY_BUFFER_XXXX.

**`ERR-11196`** · `0x11196146` · `smERR_ABORT_CannotCreateSecondaryBuffer` · [Back to contents](#contents)

- **Description:** Unable to create Secondary Buffer.
- **Cause:** A secondary file could not be created.
- **Action:** Check the environment variable SECONDARY_BUFFER_XXXX.

**`ERR-11199`** · `0x11199147` · `smERR_ABORT_Cannot_Perform_Level1_Backup` · [Back to contents](#contents)

- **Description:** Cannot perform level 1 backup.
- **Cause:** Level 0 backup does not exist.
- **Action:** Perform a level 0 backup prior to executing a level 1 backup.

**`ERR-1119A`** · `0x1119a148` · `smERR_ABORT_UnableToExecuteAlterTable` · [Back to contents](#contents)

- **Description:** Unable to execute ALTER TABLE on [ TableOID: &lt;0%lu&gt; ].
- **Cause:** Another transaction is performing an ALTER TABLE statement on the table.
- **Action:** Check whether another transaction is performing an ALTER TABLE statement on the table.

**`ERR-1119B`** · `0x1119b149` · `smERR_ABORT_TablespaceDoesNotExist` · [Back to contents](#contents)

- **Description:** Tablespace[ID: %d] does not exist.
- **Cause:** Tablespace which is written in the SCT_UPDATE_DRDB_CREATE_DBF log does not exist in the database.
- **Action:** Restore with a valid backup file.

**`ERR-1119E`** · `0x1119e14a` · `smERR_ABORT_SDMOpenFailed` · [Back to contents](#contents)

- **Description:** Unable to open SDM device.
- **Cause:** Device does not support Smart SSD features or the device path may be incorrectly specified.
- **Action:** Check whether the device specified in the configuration file supports Smart SSD features and is correct.

**`ERR-111A0`** · `0x111a014b` · `smERR_ABORT_Maximum_Column_count_in_temptable` · [Back to contents](#contents)

- **Description:** Too many columns in a temp table.
- **Cause:** Too many columns in a temptable.
- **Action:** Cannot use queries based on the disk temp table.

**`ERR-111A1`** · `0x111a114c` · `smERR_ABORT_TooManySlotIndiskTempTable` · [Back to contents](#contents)

- **Description:** Too many slot in disk temp table.
- **Cause:** Cannot manage the page descriptor area bacause value of the properties pertaining to the size of the disk temp table is incompatible.
- **Action:** Increase the value of the SORT_AREA_SIZE/HASH_AREA_SIZE property or decrease the value of the TEMP_MAX_PAGE_COUNT.

**`ERR-111A2`** · `0x111a214d` · `smERR_ABORT_NO_CALLBACK` · [Back to contents](#contents)

- **Description:** The database link is not initialized.
- **Cause:** No callback functions are registered for the remote table.
- **Action:** Please check that the database link is enabled.

**`ERR-111A3`** · `0x111a314e` · `smERR_ABORT_Invalid_slot` · [Back to contents](#contents)

- **Description:** Invalid slot access.
- **Cause:** Invalid slot access.
- **Action:** Refrain from attempting this action.

**`ERR-111A4`** · `0x111a414f` · `smERR_ABORT_TooSmallDirectKeySize` · [Back to contents](#contents)

- **Description:** Failed to create a direct key index because the column is larger than the available space in the index.
- **Cause:** The column on which the direct key index is to be created is bigger than the maximum size set for the direct key index.
- **Action:** Set a larger value for the MAXSIZE option of the direct key index.

**`ERR-111A5`** · `0x111a5150` · `smERR_ABORT_NonDirectKeyOption` · [Back to contents](#contents)

- **Description:** The DIRECTKEY option is only supported for memory B-Tree indexes.
- **Cause:** The DIRECTKEY option is only supported for memory B-Tree indexes.
- **Action:** Create a memory B-Tree index or do not use the DIRECTKEY option for this index.

**`ERR-111A6`** · `0x111a6151` · `smERR_ABORT_InvalidDirectKeyMaxSize` · [Back to contents](#contents)

- **Description:** The value of the MAXSIZE option exceeds the maximum limit.
- **Cause:** The maximum size of the direct key index exceeds the limit.
- **Action:** Check the maximum size of the direct key index and change it so that it is between 8 bytes and one-third of the memory B-Tree node.

**`ERR-111A7`** · `0x111a7152` · `smERR_ABORT_InvalidDataTypeInDirectKey` · [Back to contents](#contents)

- **Description:** Direct key indexes do not support this data type.
- **Cause:** The direct key index was used for an unsupported data type.
- **Action:** Create direct key indexes only on CHAR, VARCHAR, NCHAR, and NVARCHAR columns.

**`ERR-111A8`** · `0x111a8153` · `smERR_ABORT_NoCompressionInDirectKey` · [Back to contents](#contents)

- **Description:** Direct key indexes do not support compressed columns.
- **Cause:** An attempt was made to create a direct key index on a compressed column.
- **Action:** Either create a memory B-Tree index or do not use the DIRECTKEY option for this index.

**`ERR-111A9`** · `0x111a9154` · `smERR_ABORT_NoDirectKeyOnPartTable` · [Back to contents](#contents)

- **Description:** Direct key indexes do not support partitioned tables.
- **Cause:** An attempt was made to create a direct key index on a partitioned table.
- **Action:** Either create a memory B-Tree index or do not use the DIRECTKEY option for this index.

**`ERR-111AA`** · `0x111aa155` · `smERR_ABORT_ReorgFail` · [Back to contents](#contents)

- **Description:** A memory index is failed to reorganizate.
- **Cause:** The system failed to lock a mutex.
- **Action:** Retry the reorganization.

**`ERR-111AB`** · `0x111ab156` · `smERR_ABORT_TOO_MANY_TRAVERSAL` · [Back to contents](#contents)

- **Description:** It takes too long to retrieve the index. (TableOID: &lt;0%lu&gt;, IndexID: &lt;1%u&gt;).
- **Cause:** An index is corrupt.
- **Action:** Drop and rebuild the index.

**`ERR-111AC`** · `0x111ac157` · `smERR_ABORT_LogFileSizeIsZero` · [Back to contents](#contents)

- **Description:** OS return Log file size is zero. ( &lt;0%s&gt; ).
- **Cause:** The log file prepare thread has been failed during a creation of the log file or OS error.
- **Action:** Check the log files size. If the size of log file exists zero, remove its below.

**`ERR-111AD`** · `0x111ad158` · `smERR_ABORT_InvalidDatafileHeader` · [Back to contents](#contents)

- **Description:** The data file '&lt;0%s&gt;' has an invalid header. : DATABASE SID=&lt;1%u&gt;, FID=&lt;2%u&gt;, RedoLSN=control[&lt;3%u&gt;, &lt;4%u&gt;], [&lt;5%u&gt;, &lt;6%u&gt;], CreateLSN=control[&lt;7%u&gt;, &lt;8%u&gt;], [&lt;9%u&gt;, &lt;10%u&gt;], DBVer=&lt;11%u&gt;, CtrVer=&lt;12%u&gt;, FileVer=&lt;13%u&gt;.
- **Cause:** The data file creation LSN does not match one of the log anchor files.
- **Action:** Verify the data file.

**`ERR-111AE`** · `0x111ae159` · `smERR_ABORT_InvalidDataFileCreateLSN` · [Back to contents](#contents)

- **Description:** The create LSN (&lt;0%u&gt;, &lt;1%u&gt;) of the data file (&lt;2%s&gt;) is bigger than the restart redo LSN (&lt;3%u&gt;, &lt;4%u&gt;).
- **Cause:** The data file is invalid.
- **Action:** Verify that the data file was backed up correctly.

**`ERR-111B0`** · `0x111b015b` · `smERR_ABORT_NotFoundLog` · [Back to contents](#contents)

- **Description:** Cannot find the log record (LSN &gt;= &lt;0%u&gt;,&lt;1%u&gt; ) that is needed in the logfile (&lt;2%s&gt;).
- **Cause:** The log file is invalid.
- **Action:** Check the logfile.

**`ERR-111B1`** · `0x111b115c` · `smERR_ABORT_InvalidLog` · [Back to contents](#contents)

- **Description:** Invalid Log (FileNo:&lt;0%d&gt;,Offset:&lt;1%d&gt;).
- **Cause:** Invalid log.
- **Action:** Check the logfile.

**`ERR-111B2`** · `0x111b215d` · `smERR_ABORT_InvalidBCB` · [Back to contents](#contents)

- **Description:** The BCB does not exist or is not valid. ( SpaceID:&lt;0%u&gt;, PageID:&lt;1%u&gt; ).
- **Cause:** The BCB does not exist or is not valid.
- **Action:** Please shut down and restart to rebuild BCB List.

**`ERR-111B3`** · `0x111b315e` · `smERR_ABORT_smnUniqueViolationInReplTrans` · [Back to contents](#contents)

- **Description:** Unique violation caused conflict resolution in replication.
- **Cause:** Unique violation caused conflict resolution on replication.
- **Action:** Check the conflict message written on $ALTIBASE_HOME/trc/altibase_rp.log.

**`ERR-111B4`** · `0x111b415f` · `smERR_ABORT_NOT_SUPPORT_FALLOCATE` · [Back to contents](#contents)

- **Description:** The operation is not supported by the filesystem(or kernel).
- **Cause:** The filesystem(or kernel) containing the file does not support this operation.
- **Action:** Set the LOG_CREATE_METHOD property value to 0 and restart the server.

**`ERR-111B5`** · `0x111b5160` · `smERR_ABORT_ERR_LOG_CONSISTENCY` · [Back to contents](#contents)

- **Description:** Incomplete media recovery aborted due to log consistency failure. ( &lt;0%s&gt; ).
- **Cause:** A log file has been lost. If Incomplete media recovery continues, data may be lost.
- **Action:** Copy a valid log file to [LOG_DIR] or move log files that are not needed for recovery to another directory.

**`ERR-111B6`** · `0x111b6161` · `smERR_ABORT_ERR_NOT_USED_LOCK_MGR_TYPE_VALUE` · [Back to contents](#contents)

- **Description:** LOCK_MGR_TYPE 1 is deprecated.
- **Cause:** Spin lock mode is no longer used.
- **Action:** You must change LOCK_MGR_TYPE to 0 or 2.

**`ERR-111B7`** · `0x111b7162` · `smERR_ABORT_Distributed_Aborted` · [Back to contents](#contents)

- **Description:** A distributed deadlock situation has been detected. ( &lt;0%s&gt; ).
- **Cause:** A deadlock victim transaction has been stopped and terminated due to the deadlock resolution scheme.
- **Action:** Re-execute the transaction.

**`ERR-111B8`** · `0x111b8163` · `smERR_ABORT_StatementTooOld` · [Back to contents](#contents)

- **Description:** The records required for consistent reading are out of date. ( &lt;0%s&gt; ).
- **Cause:** The records required for consistent reading are out of date.
- **Action:** Re-execute the transaction.

**`ERR-111B9`** · `0x111b9164` · `smERR_ABORT_INVALID_SCN` · [Back to contents](#contents)

- **Description:** Invalid SCN(System Commit Number) : &lt;0%lu&gt;.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-111BB`** · `0x111bb165` · `smERR_ABORT_INDOUBT_FETCH_TIMEOUT` · [Back to contents](#contents)

- **Description:** The transaction has exceeded the in-doubt fetch timeout specified by the user due to a prepared transaction. (XID:&lt;0%s&gt;).
- **Cause:** The statement attempts to access a resource locked by a global consistent transaction in a prepare state.
- **Action:** Execute commit or abort command to finalize the global consistent transaction.

**`ERR-111BC`** · `0x111bc166` · `smERR_ABORT_TX_SEGMENT_ENTRY_ALLOC` · [Back to contents](#contents)

- **Description:** Failed to allocate transaction segment entry. (Entry count:&lt;0%d&gt;)  (TID:&lt;1%d&gt;).
- **Cause:** The number of transaction segments exceeds TRANSACTION_SEGMENT_COUNT.
- **Action:** Check TRANSACTION_SEGMENT_COUNT.

**`ERR-12007`** · `0x12007005` · `smERR_IGNORE_SyncFail` · [Back to contents](#contents)

- **Description:** Failed to invoke the msync() system function.
- **Cause:** The system failed to synchronize a file with mapped memory.
- **Action:** Ignore this error message.

**`ERR-1214B`** · `0x1214b100` · `smERR_IGNORE_CAN_NOT_USE_THIS_LOCATOR` · [Back to contents](#contents)

- **Description:** You can't use this LobLocator.
- **Cause:** A NULL LobLocator cannot be used.
- **Action:** Refrain from attempting this action.

**`ERR-1304C`** · `0x1304c037` · `smERR_RETRY_Already_Modified` · [Back to contents](#contents)

- **Description:** A record has already been updated.
- **Cause:** Another transaction has already updated the same record.
- **Action:** No action is necessary.

**`ERR-1318B`** · `0x1318b13b` · `smERR_RETRY_Row_Retry` · [Back to contents](#contents)

- **Description:** A record has already been updated.
- **Cause:** Another transaction has already updated the same record.
- **Action:** No action is necessary.

**`ERR-14055`** · `0x14055040` · `smERR_REBUILD_smiTableModified` · [Back to contents](#contents)

- **Description:** The table structure has been modified.
- **Cause:** The table structure has been modified.
- **Action:** Build the query again.

**`ERR-14111`** · `0x141110d7` · `smERR_REBUILD_smiTBSModified` · [Back to contents](#contents)

- **Description:** The tablespace structure has been modified.
- **Cause:** The tablespace has been dropped.
- **Action:** Build the query again.

### 4.3. MT

Data types, conversions, date and time, and calculations. Module codes start with `0x2`.

**`ERR-20001`** · `0x20001001` · `mtERR_FATAL_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Not applicable.
- **Cause:** This error occurs due to a logical programming error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-20003`** · `0x20003003` · `mtERR_FATAL_MEMORY_SHORTAGE` · [Back to contents](#contents)

- **Description:** Out of memory.
- **Cause:** Out of memory.
- **Action:** Verify that the system has sufficient memory.

**`ERR-20004`** · `0x20004004` · `mtERR_FATAL_CONVERSION_COLLISION` · [Back to contents](#contents)

- **Description:** Two or more conversions &lt;0%s&gt; are defined for two data types.
- **Cause:** This is a data type conversion error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-20005`** · `0x20005005` · `mtERR_FATAL_INCOMPATIBLE_TYPE` · [Back to contents](#contents)

- **Description:** Incompatible data type &lt;0%s&gt;.
- **Cause:** Incompatible data type.
- **Action:** Check the compatibility of the data types.

**`ERR-20006`** · `0x20006006` · `mtERR_FATAL_COLUMN_EXCEED` · [Back to contents](#contents)

- **Description:** Column exceed.
- **Cause:** The conversion path between MT data types exceeds the buffer size.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-20044`** · `0x20044045` · `mtERR_FATAL_THR_MUTEXINIT` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_init() system function.
- **Cause:** The system failed to initialize a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-20045`** · `0x20045046` · `mtERR_FATAL_THR_MUTEXLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_lock() system function.
- **Cause:** The system failed to lock a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-20046`** · `0x20046047` · `mtERR_FATAL_THR_MUTEXUNLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the muntex_unlock() system function.
- **Cause:** The system failed to unlock a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-21002`** · `0x21002002` · `mtERR_ABORT_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Not applicable.
- **Cause:** This error occurs due to a logical programming error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-21007`** · `0x21007007` · `mtERR_ABORT_LANGUAGE_MODULE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Language module &lt;0%s&gt; not found.
- **Cause:** The language module was not found.
- **Action:** Check the language.

**`ERR-21008`** · `0x21008008` · `mtERR_ABORT_DATATYPE_MODULE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Data type module &lt;0%s&gt; not found.
- **Cause:** The data type module was not found.
- **Action:** Check the data type.

**`ERR-21009`** · `0x21009009` · `mtERR_ABORT_CONVERSION_MODULE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Conversion module &lt;0%s&gt; not found.
- **Cause:** The conversion module was not found.
- **Action:** Check the compatibility of the data types.

**`ERR-2100A`** · `0x2100a00a` · `mtERR_ABORT_FUNCTION_MODULE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Function module &lt;0%s&gt; not found.
- **Cause:** The function module was not found.
- **Action:** Use the correct function name.

**`ERR-2100B`** · `0x2100b00b` · `mtERR_ABORT_INVALID_FUNCTION_ARGUMENT` · [Back to contents](#contents)

- **Description:** Invalid number of arguments for a function.
- **Cause:** The number of arguments for the function was invalid.
- **Action:** Check the number of arguments required by the function.

**`ERR-2100C`** · `0x2100c00c` · `mtERR_ABORT_CONVERSION_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Conversion not applicable.
- **Cause:** The conversion is not applicable.
- **Action:** Check the compatibility of the data types.

**`ERR-2100D`** · `0x2100d00d` · `mtERR_ABORT_INVALID_LENGTH` · [Back to contents](#contents)

- **Description:** Invalid data type length.
- **Cause:** The length of the data type was invalid.
- **Action:** Check the length of the data type.

**`ERR-2100E`** · `0x2100e00e` · `mtERR_ABORT_INVALID_PRECISION` · [Back to contents](#contents)

- **Description:** Invalid data type precision.
- **Cause:** The precision of the data type was invalid.
- **Action:** Check the precision of the data type.

**`ERR-2100F`** · `0x2100f00f` · `mtERR_ABORT_INVALID_SCALE` · [Back to contents](#contents)

- **Description:** Invalid data type scale.
- **Cause:** The scale of the data type was invalid.
- **Action:** Check the scale of the data type.

**`ERR-21010`** · `0x21010010` · `mtERR_ABORT_VALUE_OVERFLOW` · [Back to contents](#contents)

- **Description:** Value overflow.
- **Cause:** Value overflow.
- **Action:** Change the value or data type.

**`ERR-21011`** · `0x21011011` · `mtERR_ABORT_INVALID_LITERAL` · [Back to contents](#contents)

- **Description:** Invalid literal.
- **Cause:** Invalid literal.
- **Action:** Check the constant of the data type.

**`ERR-21013`** · `0x21013012` · `mtERR_ABORT_STACK_OVERFLOW` · [Back to contents](#contents)

- **Description:** Calculation stack overflow.
- **Cause:** Calculation stack overflow.
- **Action:** Alter the calculation stack size using the ALTER SESSION statement.

**`ERR-21014`** · `0x21014013` · `mtERR_ABORT_NOT_AGGREGATION` · [Back to contents](#contents)

- **Description:** The function is not an aggregate function.
- **Cause:** The function is not an aggregate function.
- **Action:** Remove the ALL or DISTINCT keyword.

**`ERR-21016`** · `0x21016014` · `mtERR_ABORT_DIVIDE_BY_ZERO` · [Back to contents](#contents)

- **Description:** Division by zero.
- **Cause:** An attempt was made to divide a number by zero.
- **Action:** Find and remove the attempt to divide a number by zero.

**`ERR-21017`** · `0x21017015` · `mtERR_ABORT_ARGUMENT_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** The argument is not applicable.
- **Cause:** The argument is not applicable to the function.
- **Action:** Verify that the argument falls within the valid range.

**`ERR-21018`** · `0x21018016` · `mtERR_ABORT_NOT_SUPPORTED_OBJECT_TYPE` · [Back to contents](#contents)

- **Description:** The specified object type is currently not supported.
- **Cause:** Unsupported object type.
- **Action:** For geometry types, only the POINT type is currently supported.

**`ERR-21019`** · `0x21019017` · `mtERR_ABORT_OBJECT_TYPE_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Inapplicable object type.
- **Cause:** The specified object type is not applicable to the function.
- **Action:** Check the type of the object.

**`ERR-2101A`** · `0x2101a018` · `mtERR_ABORT_INVALID_WKT` · [Back to contents](#contents)

- **Description:** Error parsing well-known-text.
- **Cause:** The specified well-known-text is not correct.
- **Action:** Check the well-known-text.

**`ERR-2101B`** · `0x2101b019` · `mtERR_ABORT_TO_CHAR_MAX_PRECISION` · [Back to contents](#contents)

- **Description:** The value exceeds the maximum precision ( &lt;0%d&gt; ) of the format.
- **Cause:** The maximum precision of the format has been exceeded.
- **Action:** Check the size of the format string.

**`ERR-2101C`** · `0x2101c01a` · `mtERR_ABORT_VALIDATE_INVALID_VALUE` · [Back to contents](#contents)

- **Description:** Invalid data value.
- **Cause:** The value of the data exceeds the logical value scope.
- **Action:** Check the data value.

**`ERR-2101D`** · `0x2101d01b` · `mtERR_ABORT_VALIDATE_INVALID_LENGTH` · [Back to contents](#contents)

- **Description:** Invalid data length.
- **Cause:** The length of the data exceeds the valid scope.
- **Action:** Check the length of the data.

**`ERR-2101E`** · `0x2101e01c` · `mtERR_ABORT_CODING_INVALID_FMT` · [Back to contents](#contents)

- **Description:** Invalid coding format.
- **Cause:** The compiled coding format is not valid.
- **Action:** Check the compiled format.

**`ERR-2101F`** · `0x2101f01d` · `mtERR_ABORT_CODING_DATA_FMT_MISMATCH` · [Back to contents](#contents)

- **Description:** Mismatched data and format.
- **Cause:** The data string mismatches the specified format.
- **Action:** Check the data string.

**`ERR-21020`** · `0x2102001e` · `mtERR_ABORT_INVALID_LITERAL_AFTER_ESCAPE` · [Back to contents](#contents)

- **Description:** Missing or invalid literal following the escape character.
- **Cause:** The escape character must be followed by either '%' or '_'.
- **Action:** Check the LIKE predicate.

**`ERR-21021`** · `0x2102101f` · `mtERR_ABORT_INVALID_ESCAPE` · [Back to contents](#contents)

- **Description:** Invalid escape literal.
- **Cause:** The length of the escape literal is greater than one. The escape literal is invalid.
- **Action:** Check the escape character of the LIKE predicate.

**`ERR-21022`** · `0x2102202d` · `mtERR_ABORT_INVALID_DATE` · [Back to contents](#contents)

- **Description:** Invalid date literal.
- **Cause:** The character to be converted to the date type is invalid.
- **Action:** Check the arguments in the date conversion function.

**`ERR-21023`** · `0x2102302e` · `mtERR_ABORT_INVALID_YEAR` · [Back to contents](#contents)

- **Description:** The year is invalid or out of range.
- **Cause:** The year part of the date literal is invalid or out of range.
- **Action:** Check the arguments in the date conversion function.

**`ERR-21024`** · `0x2102402f` · `mtERR_ABORT_INVALID_MONTH` · [Back to contents](#contents)

- **Description:** The month value must be from 1 to 12.
- **Cause:** The month part of the date literal is invalid or out of range.
- **Action:** Check the arguments in the date conversion function.

**`ERR-21025`** · `0x21025030` · `mtERR_ABORT_INVALID_DAY` · [Back to contents](#contents)

- **Description:** Invalid day of the month.
- **Cause:** The day part of the date literal is invalid or out of range.
- **Action:** Check the arguments in the date conversion function.

**`ERR-21026`** · `0x21026031` · `mtERR_ABORT_INVALID_HOUR` · [Back to contents](#contents)

- **Description:** The hour value must be between 1 and 12 inclusive.
- **Cause:** An invalid hour was specified for a date using the 12-hour time format.
- **Action:** Enter an hour value between 1 and 12.

**`ERR-21027`** · `0x21027032` · `mtERR_ABORT_INVALID_MINUTE` · [Back to contents](#contents)

- **Description:** The minutes value must be between 0 and 59 inclusive.
- **Cause:** The minutes part of the date literal is invalid or out of range.
- **Action:** Check the arguments in the date conversion function.

**`ERR-21028`** · `0x21028033` · `mtERR_ABORT_INVALID_SECOND` · [Back to contents](#contents)

- **Description:** The seconds value must be between 0 and 59 inclusive.
- **Cause:** The seconds part of the date literal is invalid or out of range.
- **Action:** Check the arguments in the date conversion function.

**`ERR-21029`** · `0x21029034` · `mtERR_ABORT_INVALID_MICROSECOND` · [Back to contents](#contents)

- **Description:** The microseconds value must be between 0 and 999999 inclusive.
- **Cause:** The microseconds part of the date literal is invalid or out of range.
- **Action:** Check the arguments in the date conversion function.

**`ERR-2102A`** · `0x2102a020` · `mtERR_ABORT_NOT_SUPPORTED_YET` · [Back to contents](#contents)

- **Description:** Not supported yet.
- **Cause:** The digest algorithm is not supported yet.
- **Action:** No action is necessary.

**`ERR-2102B`** · `0x2102b021` · `mtERR_ABORT_INVALID_DIGEST_ALGORITHM` · [Back to contents](#contents)

- **Description:** Invalid digest algorithm.
- **Cause:** The digest algorithm name is unknown.
- **Action:** Check the second argument of the digest function.

**`ERR-2102C`** · `0x2102c022` · `mtERR_ABORT_ARGUMENT_VALUE_OUT_OF_RANGE` · [Back to contents](#contents)

- **Description:** The argument '&lt;0%d&gt;' is out of range.
- **Cause:** The argument value is out of range.
- **Action:** Check the argument value.

**`ERR-2102D`** · `0x2102d023` · `mtERR_ABORT_DATEDIFF_OUT_OF_RANGE_IN_SECOND` · [Back to contents](#contents)

- **Description:** The interval between startdate and enddate exceeded 68 years.
- **Cause:** If the date field name is 'SECOND', the interval between startdate and enddate must be less than 68 years.
- **Action:** Check the startdate and enddate values.

**`ERR-2102E`** · `0x2102e024` · `mtERR_ABORT_DATEDIFF_OUT_OF_RANGE_IN_MICROSECOND` · [Back to contents](#contents)

- **Description:** The interval between startdate and enddate exceeded 30 days.
- **Cause:** If the date field name is 'MICROSECOND', the interval between startdate and enddate must be less than 30 days.
- **Action:** Check the startdate and enddate values.

**`ERR-2102F`** · `0x2102f025` · `mtERR_ABORT_INVALID_SIZE_OF_SECOND_AND_MICROSECOND` · [Back to contents](#contents)

- **Description:** The value of SSSSSSSS must be an eight-digit number.
- **Cause:** The value of SSSSSSSS has less than eight digits.
- **Action:** Check the value of SSSSSSSS.

**`ERR-21030`** · `0x21030026` · `mtERR_ABORT_INVALID_CHARACTER` · [Back to contents](#contents)

- **Description:** Invalid character use.
- **Cause:** An invalid character is being used.
- **Action:** Verify that every character in the input string is a valid character.

**`ERR-21031`** · `0x21031027` · `mtERR_ABORT_CONVERSION_DISABLE` · [Back to contents](#contents)

- **Description:** Unable to convert the data type.
- **Cause:** Unable to convert the data type.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-21032`** · `0x21032035` · `mtERR_ABORT_DATE_NOT_ENOUGH_INPUT` · [Back to contents](#contents)

- **Description:** The input literal is not long enough for the date format.
- **Cause:** The data to be converted to the date format was incomplete; the date format picture was longer than the input data.
- **Action:** Either add more input or shorten the date format picture, then retry the operation.

**`ERR-21033`** · `0x21033036` · `mtERR_ABORT_DATE_NOT_ENOUGH_FORMAT` · [Back to contents](#contents)

- **Description:** The date format picture ends before the entire input string was converted.
- **Cause:** The first part of the format picture was converted into a valid date, but the remaining data was not required.
- **Action:** Check the specifications for date format pictures and correct the statement.

**`ERR-21034`** · `0x21034037` · `mtERR_ABORT_DATE_INVALID_HOUR24` · [Back to contents](#contents)

- **Description:** Hours must be between 0 and 23 inclusive.
- **Cause:** An invalid hour value was specified for a date.
- **Action:** Enter an hour value between 0 and 23 inclusive.

**`ERR-21035`** · `0x21035038` · `mtERR_ABORT_DATE_INVALID_DAY_OF_YEAR` · [Back to contents](#contents)

- **Description:** The day of the year must be between 1 and 365 (366 for leap year) inclusive.
- **Cause:** An invalid day of the year was specified in a date. The day of the year (DDD) must be between 1 and 365 inclusive for a non-leap year or 1 and 366 inclusive for a leap year.
- **Action:** Enter a day of the year value between 1 and 365 (or 366) inclusive.

**`ERR-21036`** · `0x21036039` · `mtERR_ABORT_DATE_INVALID_SEC_IN_DAY` · [Back to contents](#contents)

- **Description:** The seconds value in the date must be between 0 and 86399 inclusive.
- **Cause:** An invalid value for the number of seconds was specified in a date.
- **Action:** Specify a seconds value between 0 and 86399 inclusive.

**`ERR-21037`** · `0x2103703a` · `mtERR_ABORT_DATE_CONFLICT_FORMAT` · [Back to contents](#contents)

- **Description:** The same (purpose) format element(s) is (are) used twice or more.
- **Cause:** The same (purpose) format element is listed more than once in a date specification.
- **Action:** Check the format code.

**`ERR-21038`** · `0x2103803b` · `mtERR_ABORT_DATE_LITERAL_MISMATCH` · [Back to contents](#contents)

- **Description:** Literals in the input do not match the format string.
- **Cause:** Literals in the input must be the same length as literals in the format string (with the exception of leading whitespaces). If the "FX" modifier has been toggled on, the literal must match exactly, with no extra whitespace.
- **Action:** Correct the format string to match the literal.

**`ERR-21039`** · `0x2103903c` · `mtERR_ABORT_DATE_NOT_RECOGNIZED_FORMAT` · [Back to contents](#contents)

- **Description:** The date format ( &lt;0%s&gt; ) was not recognized.
- **Cause:** A date specification contained an invalid format code.
- **Action:** Check that only valid date format codes are used.

**`ERR-2103A`** · `0x2103a03d` · `mtERR_ABORT_DATE_NON_NUMERIC_INPUT` · [Back to contents](#contents)

- **Description:** A non-numeric character was found where a numeric character was expected.
- **Cause:** The input data to be converted using the date format model was incorrect. The input data contained a non-number where a number was required by the format model.
- **Action:** Fix the input data or the date format model so that they match each other in number and type. Then retry the operation.

**`ERR-2103B`** · `0x2103b03e` · `mtERR_ABORT_DATE_SSSSS_CONFLICT_SS` · [Back to contents](#contents)

- **Description:** The seconds-of-minute value conflicts with the seconds-in-day value.
- **Cause:** A date specification contained both seconds of the minute and seconds in the day, but the values did not correspond. If both types of seconds are specified, the seconds of the minute value (SS) must correspond to the second portion of the seconds past midnight value (SSSSS).
- **Action:** Remove the seconds-of-minute value from the date specification or enter a value that corresponds to the given seconds-in-day value.

**`ERR-2103C`** · `0x2103c03f` · `mtERR_ABORT_DATE_SSSSS_CONFLICT_MI` · [Back to contents](#contents)

- **Description:** The minutes-of-hour value conflicts with the seconds-in-day value.
- **Cause:** A date specification contained both minutes of the hour and seconds in the day, but the values did not correspond. If both minutes in the hour (MI) and seconds past midnight (SSSSS) are specified, the minutes value must be the minute in which the seconds value falls.
- **Action:** Remove the minutes value from the date specification or enter the correct minute value for the specified seconds value.

**`ERR-2103D`** · `0x2103d040` · `mtERR_ABORT_DATE_SSSSS_CONFLICT_HH` · [Back to contents](#contents)

- **Description:** The hour value conflicts with the seconds-in-day value.
- **Cause:** A date specification contained both an hour value and a seconds in the day value, but the values did not correspond. If an hour is specified together with a seconds-past-midnight (SSSSS) value, it must be the hour in which the seconds value falls.
- **Action:** Remove the hour value from the date specification or specify the correct seconds-past-midnight value.

**`ERR-2103E`** · `0x2103e041` · `mtERR_ABORT_DATE_DDD_CONFLICT_DD` · [Back to contents](#contents)

- **Description:** Day of month conflicts with day of year.
- **Cause:** A date containing the day of the month was specified, but the day-of-the-month value did not correspond to the day-of-the-year value. If the day-of-the-month value is specified as part of a date, it must be the same day specified in the day-of-the-year value.
- **Action:** Remove the day-of-the-month value from the date specification or enter the correct day-of-the-year value.

**`ERR-2103F`** · `0x2103f042` · `mtERR_ABORT_DATE_DDD_CONFLICT_MM` · [Back to contents](#contents)

- **Description:** The month value conflicts with the day-of-year value.
- **Cause:** The wrong month was specified in a date. If a month is specified as part of a date, it must be the month in which the date occurs.
- **Action:** Remove the month value from the date specification or enter the correct date value.

**`ERR-21040`** · `0x21040043` · `mtERR_ABORT_DATE_DAY_CONFLICT` · [Back to contents](#contents)

- **Description:** A day-of-week value conflicts with a date value.
- **Cause:** A day-of-the-week value was specified as part of a date, but the day of the week did not correspond to the specified date value. If the day of the week is specified with a date, it must be the same day of the week as the date.
- **Action:** Remove the day-of-the-week value from the date specification or enter a date value corresponding to the correct day of the week.

**`ERR-21041`** · `0x21041028` · `mtERR_ABORT_ONLY_USE_DEC_OR_HEX_IN_DUMP_FUNC` · [Back to contents](#contents)

- **Description:** Only a decimal or hexadecimal number is allowed.
- **Cause:** Only a decimal or hexadecimal number is allowed.
- **Action:** Check the number.

**`ERR-21042`** · `0x21042029` · `mtERR_ABORT_INVALID_U_TYPE_STRING` · [Back to contents](#contents)

- **Description:** '\' must be followed by four hexadecimal characters.
- **Cause:** '\' must be followed by four hexadecimal characters.
- **Action:** Fix the string.

**`ERR-21043`** · `0x21043044` · `mtERR_ABORT_UNEXPECTED_ERROR` · [Back to contents](#contents)

- **Description:** Unexpected errors may have occurred: &lt;0%s&gt;: &lt;1%s&gt;.
- **Cause:** This error occurs due to a logical programming error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-21047`** · `0x21047048` · `mtERR_ABORT_NULL_VALUE` · [Back to contents](#contents)

- **Description:** No NULL value is allowed to be used as the data type.
- **Cause:** No NULL value is allowed to be used as the data type.
- **Action:** Verify that there is no NULL value in the field.

**`ERR-21048`** · `0x21048049` · `mtERR_ABORT_OVERFLOW` · [Back to contents](#contents)

- **Description:** Out of range of value supported by the type.
- **Cause:** Out of range of value supported by the type.
- **Action:** Change the input value to be in the range of value supported by the given type.

**`ERR-21049`** · `0x2104904a` · `mtERR_ABORT_INVALID_NUMERIC` · [Back to contents](#contents)

- **Description:** Unable to cast the string to INTEGER type.
- **Cause:** It is impossible to cast the string to the INTEGER type.
- **Action:** Change the string appropriately.

**`ERR-2104A`** · `0x2104a04b` · `mtERR_ABORT_REACH_END` · [Back to contents](#contents)

- **Description:** Unexpected end of string.
- **Cause:** Unexpected end of string.
- **Action:** Verify that the form of the string is legal.

**`ERR-2104B`** · `0x2104b02a` · `mtERR_ABORT_INVALID_STORED_DATA_LENGTH` · [Back to contents](#contents)

- **Description:** The data saved in the DBMS are not the expected length.
- **Cause:** The disk page is broken or the meta table has invalid data.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-2104C`** · `0x2104c02b` · `mtERR_ABORT_ART` · [Back to contents](#contents)

- **Description:** Error generated by Automatic Recovery Test(ART).
- **Cause:** Ignore.
- **Action:** Ignore.

**`ERR-2104D`** · `0x2104d04c` · `mtERR_ABORT_WRONG_PATTERN` · [Back to contents](#contents)

- **Description:** Invalid pattern string.
- **Cause:** A search attempt was made using an invalid pattern string.
- **Action:** Verify that the pattern string is valid.

**`ERR-2104E`** · `0x2104e04d` · `mtERR_ABORT_TZ_REGION_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Time zone region not found.
- **Cause:** The time zone region could not be found.
- **Action:** Check the time zone region in the V$TIME_ZONE_NAMES performance view.

**`ERR-2104F`** · `0x2104f04e` · `mtERR_ABORT_TZ_FMT_MISMATCH` · [Back to contents](#contents)

- **Description:** Time zone format string mismatch.
- **Cause:** The string literal does not match the format string.
- **Action:** Check the time zone format string.

**`ERR-21050`** · `0x2105004f` · `mtERR_ABORT_TZ_HOUR_OUT_OF_RANGE` · [Back to contents](#contents)

- **Description:** Time zone offset out of range.
- **Cause:** The time zone hour (offset) was less than -12 or greater than 14.
- **Action:** Set the time zone hour to a value between -12 and 14 (inclusive).

**`ERR-21051`** · `0x21051050` · `mtERR_ABORT_TZ_LENGTH_EXCEED` · [Back to contents](#contents)

- **Description:** Time zone string too long.
- **Cause:** The length of the TIME_ZONE value exceeds the maximum length.
- **Action:** Check the time zone string.

**`ERR-21052`** · `0x21052051` · `mtERR_ABORT_LONG_PATTERN` · [Back to contents](#contents)

- **Description:** Pattern string too long.
- **Cause:** A search attempt was made using an excessively long pattern string.
- **Action:** Verify that the size of the pattern string is less than 4KB.

**`ERR-21053`** · `0x21053052` · `mtERR_ABORT_REGEXP_REQUIRED_PAREN` · [Back to contents](#contents)

- **Description:** The pattern requires parentheses, brackets, or braces.
- **Cause:** The pattern requires parentheses, brackets, or braces.
- **Action:** Check whether the pattern contains a closing parenthesis.

**`ERR-21054`** · `0x21054053` · `mtERR_ABORT_REGEXP_CLASS_EMPTY` · [Back to contents](#contents)

- **Description:** The pattern contains an empty bracket.
- **Cause:** The pattern contains an empty bracket.
- **Action:** Check whether the pattern contains an empty bracket.

**`ERR-21055`** · `0x21055054` · `mtERR_ABORT_REGEXP_CONST_OVERFLOW` · [Back to contents](#contents)

- **Description:** The pattern exceeds the maximum supported numeric range(10 digits).
- **Cause:** The pattern exceeds the maximum supported numeric range(10 digits).
- **Action:** Check whether the pattern contains a number with more than 10 digits.

**`ERR-21056`** · `0x21056055` · `mtERR_ABORT_REGEXP_REQUIRED_NUMBER` · [Back to contents](#contents)

- **Description:** The pattern requires numbers({m} {m,} {m,n}: m and n must be numbers).
- **Cause:** The pattern requires numbers({m} {m,} {m,n}: m and n must be numbers).
- **Action:** Check whether valid numbers are input in the pattern format, {m} {m,} {m,n}.

**`ERR-21057`** · `0x21057056` · `mtERR_ABORT_REGEXP_REQUIRED_COMMA` · [Back to contents](#contents)

- **Description:** The pattern requires braces or commas.
- **Cause:** The pattern requires braces or commas.
- **Action:** Check whether the pattern contains braces or commas.

**`ERR-21058`** · `0x21058057` · `mtERR_ABORT_REGEXP_UNEXPECTED_CAHR` · [Back to contents](#contents)

- **Description:** The pattern contains an unexpected character.
- **Cause:** The pattern contains an unexpected character.
- **Action:** Verify that the pattern string is valid.

**`ERR-21059`** · `0x21059058` · `mtERR_ABORT_REGEXP_UNFINISHED_RANGE` · [Back to contents](#contents)

- **Description:** The pattern contains an unfinished range.
- **Cause:** The pattern contains an unfinished range.
- **Action:** Verify that the pattern string is valid.

**`ERR-2105A`** · `0x2105a059` · `mtERR_ABORT_REGEXP_INVALID_RANGE` · [Back to contents](#contents)

- **Description:** The pattern contains an invalid range.
- **Cause:** The pattern contains an invalid range.
- **Action:** Verify that the pattern format [A-Z] is valid.

**`ERR-2105B`** · `0x2105b05a` · `mtERR_ABORT_REGEXP_CLASS_INVALID_CHAR` · [Back to contents](#contents)

- **Description:** The pattern contains a predefined character class.
- **Cause:** The pattern contains a predefined character class.
- **Action:** Check whether the pattern contains a predefined character class.

**`ERR-2105C`** · `0x2105c05b` · `mtERR_ABORT_REGEXP_LONG_PATTERN` · [Back to contents](#contents)

- **Description:** The pattern's size exceeds 1024.
- **Cause:** The pattern's size exceeds 1024.
- **Action:** Verify that the size of the pattern string is less than 1KB.

**`ERR-2105D`** · `0x2105d05c` · `mtERR_ABORT_CRYPT_PADDING_UNEXPECTED_CAHR` · [Back to contents](#contents)

- **Description:** The padded text contains an unexpected padding character.
- **Cause:** The padded text contains an unexpected padding character.
- **Action:** Only a value returned by the PKCS7PAD16() function is valid for the PKCS7UNPAD() function.

**`ERR-21061`** · `0x2106105d` · `mtERR_ABORT_TOO_LONG_CONCATENATION` · [Back to contents](#contents)

- **Description:** result of string concatenation is too long.
- **Cause:** String concatenation result is more than the maximum size.
- **Action:** Make sure that the result is less than the maximum size.

**`ERR-21062`** · `0x2106205e` · `mtERR_ABORT_INVALID_PERCENTILE_VALUE` · [Back to contents](#contents)

- **Description:** The percentile value should be a number between 0 and 1.
- **Cause:** A percentile value for PERCENTILE_CONT or PERCENTILE_DISC function is specified out of range.
- **Action:** Specify a value from [0,1].

**`ERR-21063`** · `0x2106305f` · `mtERR_ABORT_WITHIN_GORUP_COLUMN_OVERFLOW` · [Back to contents](#contents)

- **Description:** The order by column of within group exceeds the maximum limit.
- **Cause:** The column of the path exceeds the maximum limit.
- **Action:** check order by column count.

**`ERR-21064`** · `0x21064060` · `mtERR_ABORT_MISSING_WITHIN_GROUP` · [Back to contents](#contents)

- **Description:** WITHIN keyword required for this function.
- **Cause:** The function requires the WITHIN keyword.
- **Action:** Add the proper WITHIN keyword for the function.

**`ERR-21065`** · `0x21065061` · `mtERR_ABORT_NOT_ALLOWED_WITHIN_GROUP` · [Back to contents](#contents)

- **Description:** A WITHIN keyword is not allowed here.
- **Cause:** A WITHIN keyword is not allowed here.
- **Action:** Remove the WITHIN keyword.

**`ERR-21066`** · `0x21066062` · `mtERR_ABORT_MEMORY_ALLOCATION` · [Back to contents](#contents)

- **Description:** Insufficient memory for the Mathematics Module.
- **Cause:** The memory manager could not allocate sufficient memory for the Mathematics Module.
- **Action:** Verify that the system has sufficient memory.

**`ERR-21067`** · `0x21067063` · `mtERR_ABORT_INVALID_ENCODED_STRING` · [Back to contents](#contents)

- **Description:** invalid encode string.
- **Cause:** An error occurred while decoding the input string.
- **Action:** Verify that source data is a valid encoded string.

**`ERR-21068`** · `0x21068064` · `mtERR_ABORT_SMTP_REPLY_ERROR` · [Back to contents](#contents)

- **Description:** SMTP Reply Error: &lt;0%s&gt;.
- **Cause:** The SMTP server reply an error message.
- **Action:** check an error message.

**`ERR-21069`** · `0x2106902c` · `mtERR_ABORT_INVALID_LENGTH_COLUMN` · [Back to contents](#contents)

- **Description:** Invalid data type length : &lt;0%s&gt;.
- **Cause:** The data length has been exceeded.
- **Action:** Verify that the length of the data is correct.

**`ERR-2106A`** · `0x2106a065` · `mtERR_ABORT_MAX_MEM_SIZE_EXCEED` · [Back to contents](#contents)

- **Description:** The memory size allocated for the statement has exceeded the maximum limit ( Name : &lt;0%s&gt;, Wanted Memory Size : &lt;1%lu&gt;, Max size : &lt;2%lu&gt; ).
- **Cause:** The memory size allocated for the statement has exceeded the maximum limit.
- **Action:** Increase the XXXXXXX_MEMORY_MAXIMUM property value...

**`ERR-22000`** · `0x22000000` · `mtERR_IGNORE_NOERROR` · [Back to contents](#contents)

- **Description:** Ignore this message.
- **Cause:** This is not an error.
- **Action:** Ignore this message.

**`ERR-2205E`** · `0x2205e066` · `mtERR_IGNORE_CDBC_NOT_SUPPORTED` · [Back to contents](#contents)

- **Description:** Unsupported data type.
- **Cause:** Unsupported data type.
- **Action:** Check your source code and use a valid data type.

**`ERR-2205F`** · `0x2205f067` · `mtERR_IGNORE_CDBC_SMALL_BUFFER` · [Back to contents](#contents)

- **Description:** Buffer is smaller than the minimum size.
- **Cause:** You allocated a buffer smaller than the minimum size.
- **Action:** Check your source code and allocate a buffer of an appropriate size.

**`ERR-22060`** · `0x22060068` · `mtERR_IGNORE_CDBC_NULL_SCOLUMN` · [Back to contents](#contents)

- **Description:** Argument value is null.
- **Cause:** The value of the function argument is null.
- **Action:** Check your source code and set a value for the function argument.
### 4.4. QP

SQL processing: parsing, optimization, execution, PSM, and the plan cache. Module codes start with `0x3`.

**`ERR-30016`** · `0x3001603b` · `qpERR_FATAL_QCM_REPL_META_CRASH` · [Back to contents](#contents)

- **Description:** A replication meta table crashed.
- **Cause:** A replication meta table crashed.
- **Action:** Please send a bug report to the vendor.

**`ERR-30082`** · `0x300821fc` · `qpERR_FATAL_QMO_INVALID_MEMORY_AREA` · [Back to contents](#contents)

- **Description:** Invalid memory area access.
- **Cause:** Invalid memory area access.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-3018E`** · `0x3018e1f7` · `qpERR_FATAL_QMN_HASH_INSERT` · [Back to contents](#contents)

- **Description:** Hash Insertion Failure.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-30191`** · `0x30191149` · `qpERR_FATAL_QDN_NOT_FOUND_FOREIGNKEY` · [Back to contents](#contents)

- **Description:** Foreign key not found.
- **Cause:** Foreign key not found.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-30203`** · `0x30203243` · `qpERR_FATAL_QCU_INVALID_INSERT_LIMIT_PROPERTY` · [Back to contents](#contents)

- **Description:** Invalid values for INSERT_LOW_LIMIT and INSERT_HIGH_LIMIT properties.
- **Cause:** The value of the INSERT_HIGH_LIMIT property must be greater than that for the INSERT_LOW_LIMIT property.
- **Action:** Check the INSERT_LOW_LIMIT and INSERT_HIGH_LIMIT properties.

**`ERR-302E7`** · `0x302e7244` · `qpERR_FATAL_QCU_INVALID_TTL_SIZE_PROPERTY` · [Back to contents](#contents)

- **Description:** Invalid values for INIT_TRANS and MAX_TRANS properties.
- **Cause:** The value of the MAX_TRANS property must be greater than that for the INIT_TRANS property.
- **Action:** Check the INIT_TRANS and MAX_TRANS properties.

**`ERR-303DB`** · `0x303db001` · `qpERR_FATAL_THREAD_ATTR_CREATE` · [Back to contents](#contents)

- **Description:** Failed to invoke the thread_attr_init() system function.
- **Cause:** The system failed to create a thread attribute.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303DC`** · `0x303dc002` · `qpERR_FATAL_THREAD_ATTR_SET_BOUND` · [Back to contents](#contents)

- **Description:** Failed to invoke the thread_attr_setscope() system function.
- **Cause:** The system failed to bind a thread attribute.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303DD`** · `0x303dd003` · `qpERR_FATAL_THREAD_ATTR_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to invoke the thread_attr_destroy() system function.
- **Cause:** The system failed to destroy a thread attribute.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303DF`** · `0x303df005` · `qpERR_FATAL_THREAD_JOIN` · [Back to contents](#contents)

- **Description:** Failed to invoke the thread_join() system function.
- **Cause:** The system failed to join a thread.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303E0`** · `0x303e0006` · `qpERR_FATAL_MUTEX_INIT` · [Back to contents](#contents)

- **Description:** Unable to initialize a mutex.
- **Cause:** The system failed to initialize a mutex.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303E1`** · `0x303e1007` · `qpERR_FATAL_MUTEX_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_destroy() system function.
- **Cause:** The system failed to destroy a mutex.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303E2`** · `0x303e2008` · `qpERR_FATAL_MUTEX_LOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_lock() system function.
- **Cause:** The system failed to lock a mutex.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303E3`** · `0x303e3009` · `qpERR_FATAL_MUTEX_UNLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_unlock() system function.
- **Cause:** The system failed to unlock a mutex.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303E4`** · `0x303e400a` · `qpERR_FATAL_COND_INIT` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_init() system function.
- **Cause:** The system failed to initialize a condition variable.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303E5`** · `0x303e500b` · `qpERR_FATAL_COND_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_destroy() system function.
- **Cause:** The system failed to destroy a condition variable.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303E6`** · `0x303e600c` · `qpERR_FATAL_COND_SIGNAL` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_signal() system function.
- **Cause:** The system failed to signal using a condition variable.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-303E7`** · `0x303e700d` · `qpERR_FATAL_COND_WAIT` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_wait() system function.
- **Cause:** Invalid condition value or invalid mutex.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-30425`** · `0x3042500f` · `qpERR_FATAL_MUTEX_TRYLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_trylock() system function.
- **Cause:** The system failed to lock a mutex.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-31001`** · `0x31001012` · `qpERR_ABORT_QCP_SYNTAX` · [Back to contents](#contents)

- **Description:** SQL syntax error &lt;0%s&gt;.
- **Cause:** The unusable reserved words or delimiter inapplicable was used. Or the reserved word cannot be used.
- **Action:** Refer to SQL Reference. Or verify the reserved words listed in SQL Reference.

**`ERR-31002`** · `0x3100222f` · `qpERR_ABORT_QTC_MULTIPLE_ROWS` · [Back to contents](#contents)

- **Description:** A single-row subquery has returned more than one row.
- **Cause:** A single-row subquery has returned more than one row.
- **Action:** Check the number of records returned by the subquery.

**`ERR-31003`** · `0x31003013` · `qpERR_ABORT_QCP_NOT_SUPPORTED_SYNTAX` · [Back to contents](#contents)

- **Description:** Unsupported syntax.
- **Cause:** The syntax is currently not supported.
- **Action:** Refer to the SQL manual.

**`ERR-31004`** · `0x31004014` · `qpERR_ABORT_QCP_CONFLICT_NULL_CONSTRAINT` · [Back to contents](#contents)

- **Description:** Duplicate or conflicting NULL and/or NOT NULL constraints.
- **Cause:** Duplicate or conflicting NULL and/or NOT NULL constraints.
- **Action:** Remove one of the duplicate or conflicting constraints.

**`ERR-31005`** · `0x31005015` · `qpERR_ABORT_QCP_NO_HAVE_DATATYPE_IN_CRT_TBL` · [Back to contents](#contents)

- **Description:** A column in a CREATE TABLE or ALTER TABLE ADD COLUMN statement must have a data type.
- **Cause:** A column in a CREATE TABLE or ALTER TABLE ADD COLUMN statement must have a data type.
- **Action:** Specify a data type for the column.

**`ERR-31006`** · `0x31006016` · `qpERR_ABORT_QCP_HAVE_DATATYPE_IN_CRT_TBL_AS_SELECT` · [Back to contents](#contents)

- **Description:** A column in a CREATE TABLE AS SELECT statement must not have a data type.
- **Cause:** A column in a CREATE TABLE AS SELECT statement must not have a data type.
- **Action:** Do not specify data types in the column definition clause.

**`ERR-31007`** · `0x31007017` · `qpERR_ABORT_QCP_DUPLICATE_COLUMN_NAME` · [Back to contents](#contents)

- **Description:** Duplicate column name &lt;0%s&gt;.
- **Cause:** Duplicate column name.
- **Action:** Verify that no duplicate column names are specified.

**`ERR-31008`** · `0x31008019` · `qpERR_ABORT_QCP_HAVE_NO_COLUMN` · [Back to contents](#contents)

- **Description:** This statement must have at least one column.
- **Cause:** A CREATE TABLE or ALTER TABLE ADD COLUMN statement must have at least one column.
- **Action:** Specify more than one column.

**`ERR-31009`** · `0x3100901a` · `qpERR_ABORT_QCP_LIMIT_VALUE` · [Back to contents](#contents)

- **Description:** The START or COUNT value in a SELECT LIMIT clause must be greater than 0.
- **Cause:** The START or COUNT value in a SELECT LIMIT clause must be greater than 0.
- **Action:** Specify a positive integer for the START or COUNT value.

**`ERR-3100D`** · `0x3100d032` · `qpERR_ABORT_QCM_INITDB` · [Back to contents](#contents)

- **Description:** Unable to initialize the meta database.
- **Cause:** The system failed to initialize the meta database due to a MEM_DIC tablespace error.
- **Action:** Recover the MEM_DIC tablespace or the database, or re-create the database.

**`ERR-3100E`** · `0x3100e033` · `qpERR_ABORT_QCM_META_ALEADY_EXIST` · [Back to contents](#contents)

- **Description:** The meta database already exists.
- **Cause:** The meta database already exists.
- **Action:** Verify that the database has been properly dropped.

**`ERR-31010`** · `0x31010034` · `qpERR_ABORT_QCM_NOT_EXIST_USER` · [Back to contents](#contents)

- **Description:** User not found.
- **Cause:** The user is not in the meta database.
- **Action:** Verify that you have entered a valid user name and that the user exists in the database.

**`ERR-31011`** · `0x31011035` · `qpERR_ABORT_QCM_NOT_EXIST_TABLE` · [Back to contents](#contents)

- **Description:** Table not found.
- **Cause:** The table is not in the meta database.
- **Action:** Verify that you have entered a valid table name and that the table exists in the database.

**`ERR-31012`** · `0x31012036` · `qpERR_ABORT_QCM_NOT_EXIST_COLUMN` · [Back to contents](#contents)

- **Description:** Column not found.
- **Cause:** The column is not in the meta database.
- **Action:** Verify that you have entered a valid column name and use the DESC command to check that the column exists in the table.

**`ERR-31013`** · `0x31013038` · `qpERR_ABORT_QCM_NOT_EXIST_SEQUENCE` · [Back to contents](#contents)

- **Description:** Sequence not found.
- **Cause:** The specified sequence name was not found in the database.
- **Action:** Verify that the sequence exists.

**`ERR-31014`** · `0x31014039` · `qpERR_ABORT_QCM_NOT_EXISTS_INDEX` · [Back to contents](#contents)

- **Description:** Index not found.
- **Cause:** The specified index name was not found in the database.
- **Action:** Verify that the index exists. Look up meta tables to verify that the index name is correct.

**`ERR-31015`** · `0x3101503a` · `qpERR_ABORT_QCM_META_CRASH` · [Back to contents](#contents)

- **Description:** The meta table crashed.
- **Cause:** The meta table crashed.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31017`** · `0x3101703c` · `qpERR_ABORT_QCM_REPL_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Replication not found.
- **Cause:** The specified replication has not been created yet.
- **Action:** Create the replication first. Verify that the replication name is valid.

**`ERR-31018`** · `0x3101803d` · `qpERR_ABORT_QCM_INTERNAL_ARG` · [Back to contents](#contents)

- **Description:** Internal server error in meta module (&lt;0%s&gt;).
- **Cause:** Program error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31019`** · `0x3101903e` · `qpERR_ABORT_QCM_NOT_ENOUGH_REPLICATION_ITEMS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few tables for replication.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-3101A`** · `0x3101a03f` · `qpERR_ABORT_QCM_TOO_MANY_REPLICATION_ITEMS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many tables for replication.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-3101B`** · `0x3101b040` · `qpERR_ABORT_QCM_MAX_REPLICATION` · [Back to contents](#contents)

- **Description:** Internal server error.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-31020`** · `0x3102007e` · `qpERR_ABORT_QDB_DDL_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** You cannot execute DDL on a replicated table.
- **Cause:** You cannot execute DDL on a replicated table.
- **Action:** Verify that the specified table is not replicated.

**`ERR-31022`** · `0x31022081` · `qpERR_ABORT_QDB_EXIST_OBJECT_NAME` · [Back to contents](#contents)

- **Description:** The name is already used by an existing object.
- **Cause:** An attempt was made to create a database object (such as a table, view or sequence) that already exists. A user's database objects must have distinct names.
- **Action:** Enter a unique name for the database object or modify or drop the existing object so it can be reused.

**`ERR-31023`** · `0x31023082` · `qpERR_ABORT_QDB_DUPLICATE_COLUMN` · [Back to contents](#contents)

- **Description:** Duplicate column name : &lt;0%s&gt;.
- **Cause:** Two or more identical column names were declared for a table.
- **Action:** Change one of the duplicate column names in the table.

**`ERR-31024`** · `0x31024085` · `qpERR_ABORT_QDB_NOT_EXISTS_ALIAS` · [Back to contents](#contents)

- **Description:** No alias is specified. The SELECT statement has a compound expression without an alias.
- **Cause:** The SELECT statement has a compound expression without an alias name, which is used as a column name for the new table.
- **Action:** Specify an alias to the compound expression in the target list of the SELECT statement.

**`ERR-31025`** · `0x31025086` · `qpERR_ABORT_QDB_MISMATCH_COL_COUNT` · [Back to contents](#contents)

- **Description:** The number of columns in the list and the number of values in the list do not match.
- **Cause:** When the user executes a CREATE TABLE AS SELECT statement, the number of defined columns must be equivalent to the number of specified expressions in the target list of the SELECT statement.
- **Action:** Verify that the number of columns is equivalent to the number of expressions in the target list of the SELECT statement.

**`ERR-31026`** · `0x31026087` · `qpERR_ABORT_QDB_INVALID_COLUMN_COUNT` · [Back to contents](#contents)

- **Description:** Too many or too few columns in a table.
- **Cause:** The number of columns in a table is either larger than the limit or zero as a result of adding or dropping a column.
- **Action:** If the number of columns becomes zero, drop the table. If the number of columns exceeds the limit, create a new table for the column.

**`ERR-31027`** · `0x31027088` · `qpERR_ABORT_QDB_NOT_EXISTS_DEFAULT` · [Back to contents](#contents)

- **Description:** Unable to find the DEFAULT specification to drop.
- **Cause:** Could not find a DEFAULT specification to drop.
- **Action:** Consult the meta tables to see if a DEFAULT value has been specified for the column.

**`ERR-31028`** · `0x31028089` · `qpERR_ABORT_QDB_CREATE_DISABLE_DATA_TYPE` · [Back to contents](#contents)

- **Description:** Unable to create a column with the specified data type.
- **Cause:** Unable to create a column with the specified data type.
- **Action:** Verify that it is permissible to create the specified data type.

**`ERR-31029`** · `0x3102908a` · `qpERR_ABORT_QDB_META_CRASH` · [Back to contents](#contents)

- **Description:** The meta database crashed.
- **Cause:** The meta database crashed.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-3102A`** · `0x3102a08b` · `qpERR_ABORT_QDB_REFERENTIAL_CONSTRAINT_EXIST` · [Back to contents](#contents)

- **Description:** A foreign key constraint depends on the table or column.
- **Cause:** There is a foreign key constraint that depends on the table or column.
- **Action:** Drop the related foreign key constraints first, and then retry this statement.

**`ERR-3102B`** · `0x3102b08c` · `qpERR_ABORT_QDB_NOT_EXIST_NOT_NULL` · [Back to contents](#contents)

- **Description:** Unable to alter the column to a nullable column because no NOT NULL constraint is specified for the column.
- **Cause:** There is no NULL constraint to drop.
- **Action:** Check the column specification.

**`ERR-3102C`** · `0x3102c08d` · `qpERR_ABORT_QDB_NOT_ALLOWED_DROP_NOT_NULL` · [Back to contents](#contents)

- **Description:** Unable to drop a NOT NULL constraint because a primary key constraint exists.
- **Cause:** A primary key constraint exists for this column.
- **Action:** Check the column specification.

**`ERR-3102D`** · `0x3102d08e` · `qpERR_ABORT_QDB_EXIST_NOT_NULL` · [Back to contents](#contents)

- **Description:** Unable to add a NOT NULL constraint to the specified column because it already has either a NOT NULL or PRIMARY KEY constraint.
- **Cause:** The column already has a NOT NULL constraint.
- **Action:** Check the column specification.

**`ERR-3102F`** · `0x3102f08f` · `qpERR_ABORT_QDB_NOTNULL_HAS_NULL` · [Back to contents](#contents)

- **Description:** Unable to add a NOT NULL constraint to the specified column because it already contains null values.
- **Cause:** One or more records in the specified column have null values.
- **Action:** Check the column specification.

**`ERR-31030`** · `0x31030119` · `qpERR_ABORT_QCV_NO_GRANT` · [Back to contents](#contents)

- **Description:** You do not have permission to execute the SQL statement.
- **Cause:** You do not have permission to execute the SQL statement. (The SYS user can access an arbitrary object in any SQL statement.).
- **Action:** Verify that the user has enough permission to execute the SQL statement.

**`ERR-31031`** · `0x3103111b` · `qpERR_ABORT_QCV_NOT_EXISTS_TABLE` · [Back to contents](#contents)

- **Description:** Table or view was not found : &lt;0%s&gt;.
- **Cause:** The name of the specified object was not found in the database.
- **Action:** Verify that the object exists in the database. Verify that there is no typo in the object name.

**`ERR-31032`** · `0x3103211c` · `qpERR_ABORT_QCV_NOT_ALLOWED_HOSTVAR` · [Back to contents](#contents)

- **Description:** Invalid use of host variables.
- **Cause:** A host variable was misused.
- **Action:** Verify the position of every host variable.

**`ERR-31033`** · `0x3103311d` · `qpERR_ABORT_QCV_UNSUPPORTED` · [Back to contents](#contents)

- **Description:** Unsupported function &lt;0%s&gt;.
- **Cause:** The function is not supported yet.
- **Action:** No Action.

**`ERR-31035`** · `0x31035120` · `qpERR_ABORT_QDS_DUPLICATE_SEQUENCE` · [Back to contents](#contents)

- **Description:** Duplicate sequence name.
- **Cause:** The sequence name already exists in the database.
- **Action:** Create a new sequence with a different name.

**`ERR-31036`** · `0x31036121` · `qpERR_ABORT_QDS_START_LESS_MIN` · [Back to contents](#contents)

- **Description:** START value cannot be less than MIN value.
- **Cause:** The START value cannot be less than the MIN value.
- **Action:** Check the START and MIN values.

**`ERR-31037`** · `0x31037122` · `qpERR_ABORT_QDS_START_MORE_MAX` · [Back to contents](#contents)

- **Description:** START value cannot be greater than MAX value.
- **Cause:** The START value cannot be greater than the MAX value.
- **Action:** Check the START and MAX values.

**`ERR-31038`** · `0x31038125` · `qpERR_ABORT_QDS_MIN_VALUE` · [Back to contents](#contents)

- **Description:** MIN value must be less than MAX value.
- **Cause:** The MIN value must be less than the MAX value.
- **Action:** Check the MIN and MAX values.

**`ERR-31039`** · `0x31039126` · `qpERR_ABORT_QDS_CACHE_VALUE` · [Back to contents](#contents)

- **Description:** CACHE value must be greater than 1.
- **Cause:** The CACHE value must be greater than 1.
- **Action:** Check the CACHE value.

**`ERR-3103A`** · `0x3103a127` · `qpERR_ABORT_QDS_INCREMENT_VALUE` · [Back to contents](#contents)

- **Description:** INCREMENT value must be a non-zero integer.
- **Cause:** The INCREMENT value must be a non-zero integer.
- **Action:** Check the INCREMENT value.

**`ERR-3103B`** · `0x3103b128` · `qpERR_ABORT_QDS_INVALID_INCREMENT_VALUE` · [Back to contents](#contents)

- **Description:** INCREMENT value must be less than the difference between MAX and MIN values.
- **Cause:** The INCREMENT value must be less than the difference between the MAX and MIN values.
- **Action:** Check the INCREMENT, MAX, and MIN values.

**`ERR-3103C`** · `0x3103c12d` · `qpERR_ABORT_QDR_NOT_EXISTS_USER` · [Back to contents](#contents)

- **Description:** Undefined user name. The user specified as the owner of a table or an object was not found in the database. &lt;0%s&gt;.
- **Cause:** The user specified as the owner of a table or an object was not found in the database.
- **Action:** Verify that a user name corresponding to the owner of an object is registered in the database.

**`ERR-3103D`** · `0x3103d12e` · `qpERR_ABORT_QDR_DUPLICATE_USER` · [Back to contents](#contents)

- **Description:** Duplicate user or role names. The user name already exists in the database.
- **Cause:** The user or role name to be created already exists in the database.
- **Action:** Use another user or role name.

**`ERR-3103F`** · `0x3103f133` · `qpERR_ABORT_QDD_DDL_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** No DDL statement may be executed on a replicated table.
- **Cause:** An attempt was made to execute a DDL statement on a replicated table.
- **Action:** Verify that the specified table is not replicated.

**`ERR-31040`** · `0x31040134` · `qpERR_ABORT_QDD_NO_DROP_SYS_USER` · [Back to contents](#contents)

- **Description:** It is forbidden to drop the SYS user.
- **Cause:** You cannot drop the SYS user.
- **Action:** Verify that the specified user name is not SYS.

**`ERR-31041`** · `0x31041135` · `qpERR_ABORT_QDD_EXIST_OWN_OBJECT` · [Back to contents](#contents)

- **Description:** The user cannot be dropped because the user still owns one or more objects.
- **Cause:** The user to be dropped owns at least one object.
- **Action:** Drop every object owned by the user being dropped.

**`ERR-31042`** · `0x3104213f` · `qpERR_ABORT_QDN_NOT_EXISTS_CONSTRAINT` · [Back to contents](#contents)

- **Description:** Constraint not found.
- **Cause:** The specified constraint name was not found in the database.
- **Action:** Verify that the constraint name exists in the SYS_CONSTRAINTS_ meta table.

**`ERR-31043`** · `0x31043140` · `qpERR_ABORT_QDN_NOT_EXISTS_UNIQUE_KEY` · [Back to contents](#contents)

- **Description:** UNIQUE KEY constraint not found in the table.
- **Cause:** The UNIQUE KEY constraint was not found in the table.
- **Action:** Check the UNIQUE KEY constraint in the meta tables.

**`ERR-31044`** · `0x31044141` · `qpERR_ABORT_QDN_NOT_EXISTS_PRIMARY_KEY` · [Back to contents](#contents)

- **Description:** PRIMARY KEY constraint not found in the table.
- **Cause:** The PRIMARY KEY constraint was not found in the table.
- **Action:** Check the PRIMARY KEY constraint in the meta tables.

**`ERR-31045`** · `0x31045142` · `qpERR_ABORT_QDN_DUPLICATE_PRIMARY_KEY` · [Back to contents](#contents)

- **Description:** A primary key already exists in the table.
- **Cause:** The table already has a primary key. A table can have only one primary key.
- **Action:** If a primary key already exists, drop the key before creating a new one.

**`ERR-31046`** · `0x31046143` · `qpERR_ABORT_QDN_DUPLICATE_CONSTRAINT` · [Back to contents](#contents)

- **Description:** Duplicate constraint name : &lt;0%s&gt;.
- **Cause:** The constraint name already exists in the database.
- **Action:** If a constraint with the same name already exists, create a constraint with a different name.

**`ERR-31047`** · `0x31047144` · `qpERR_ABORT_QDN_MAX_KEY_COLUMN_COUNT` · [Back to contents](#contents)

- **Description:** Too many key columns.
- **Cause:** Too many key columns.
- **Action:** Reduce the number of columns in the index.

**`ERR-31049`** · `0x31049145` · `qpERR_ABORT_QDN_REFERENCED_CONSTRAINT_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Unable to find referenced constraint.
- **Cause:** There is no primary key or unique constraint in the referenced column list.
- **Action:** Verify that a referenced constraint exists in the reference column list.

**`ERR-3104A`** · `0x3104a146` · `qpERR_ABORT_QDN_ADD_COL_NO_DEFAULT_NOTNULL` · [Back to contents](#contents)

- **Description:** Unable to add NOT NULL constraint to a column without a DEFAULT value.
- **Cause:** It is impossible to add a NOT NULL constraint to a column for which a DEFAULT value has not been specified.
- **Action:** Remove the NOT NULL constraint from the column specification, or specify a DEFAULT value for the column.

**`ERR-3104B`** · `0x3104b147` · `qpERR_ABORT_QDN_DUPLICATE_CONSTRAINT_SPEC` · [Back to contents](#contents)

- **Description:** Unable to create or add a constraint for the column because it already has the same constraint.
- **Cause:** There is at least one similar constraint for the column.
- **Action:** Check the constraint definition.

**`ERR-3104C`** · `0x3104c157` · `qpERR_ABORT_QDX_DUPLICATE_INDEX` · [Back to contents](#contents)

- **Description:** Duplicate index name.
- **Cause:** The specified index name already exists in the database.
- **Action:** Create a new index with a different name.

**`ERR-3104D`** · `0x3104d158` · `qpERR_ABORT_QDX_CRT_IDX_ON_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** It is forbidden to create an index in a replicated table.
- **Cause:** An index cannot be created on a replicated table.
- **Action:** Drop the replication.

**`ERR-3104F`** · `0x3104f159` · `qpERR_ABORT_QDX_INVALID_KEY_FIELD_COUNT` · [Back to contents](#contents)

- **Description:** Too many columns for a composite index.
- **Cause:** It is impossible to create an index having more columns than the maximum number of key columns in a composite index.
- **Action:** Check the number of key columns in the composite index.

**`ERR-31051`** · `0x3105115a` · `qpERR_ABORT_QDX_DUPLICATE_INDEX_COLS` · [Back to contents](#contents)

- **Description:** Duplicate key columns in an index.
- **Cause:** Duplicate columns exist in the description of an index.
- **Action:** Create a new index with a different description.

**`ERR-31053`** · `0x3105316f` · `qpERR_ABORT_QMV_NOT_ENOUGH_INSERT_VALUES` · [Back to contents](#contents)

- **Description:** Not enough insert values.
- **Cause:** The number of columns is not equal to the number of values.
- **Action:** Verify that the same number of columns and values are specified.

**`ERR-31054`** · `0x31054170` · `qpERR_ABORT_QMV_TOO_MANY_INSERT_VALUES` · [Back to contents](#contents)

- **Description:** Too many insert values.
- **Cause:** The number of columns is not equal to the number of values.
- **Action:** Verify that the same number of columns and values are specified.

**`ERR-31055`** · `0x31055171` · `qpERR_ABORT_QMV_NOT_ALLOW_PRIMARY_KEY_UPDATE` · [Back to contents](#contents)

- **Description:** The primary key of a table cannot be updated when the table is used for replication.
- **Cause:** The user tried to update the primary key of a table that was used for replication.
- **Action:** Verify that the table is not used for replication.

**`ERR-31056`** · `0x31056172` · `qpERR_ABORT_QMV_NOT_NULL_CONSTRAINT` · [Back to contents](#contents)

- **Description:** Unable to insert (or update) NULL into a NOT NULL column.
- **Cause:** It is impossible to insert or update a NULL value into a NOT NULL column.
- **Action:** Drop the NOT NULL constraint or verify that the values to be inserted or updated are not NULL values.

**`ERR-31057`** · `0x31057173` · `qpERR_ABORT_QMV_DML_ON_CLOSED_TABLE` · [Back to contents](#contents)

- **Description:** It is impossible to access the object. &lt;0%s&gt;.
- **Cause:** It is impossible to access the object.
- **Action:** Verify that the server status is in the service phase.

**`ERR-31058`** · `0x31058174` · `qpERR_ABORT_QMV_NOT_EXISTS_COLUMN` · [Back to contents](#contents)

- **Description:** Column not found &lt;0%s&gt;.
- **Cause:** The specified column was not found in the table.
- **Action:** Verify that the column name is correct.

**`ERR-31059`** · `0x31059175` · `qpERR_ABORT_QMV_COLUMN_AMBIGUOUS_DEF` · [Back to contents](#contents)

- **Description:** Ambiguous column name: &lt;0%s&gt;.
- **Cause:** Two or more tables to be selected have columns with the same name.
- **Action:** Specify column names explicitly, such as 'table_name.column_name'.

**`ERR-3105A`** · `0x3105a176` · `qpERR_ABORT_QMV_NOT_EXISTS_ALIAS` · [Back to contents](#contents)

- **Description:** The specified alias name was not found in the target list. &lt;0%s&gt;.
- **Cause:** The specified alias name was not found in the target list.
- **Action:** Check the alias names in the target list.

**`ERR-3105B`** · `0x3105b177` · `qpERR_ABORT_QMV_DUPLICATE_ALIAS` · [Back to contents](#contents)

- **Description:** Duplicate alias names were found in the target list. &lt;0%s&gt;.
- **Cause:** Duplicate alias names were found in the target list.
- **Action:** Check the alias names in the target list.

**`ERR-3105C`** · `0x3105c178` · `qpERR_ABORT_QMV_NO_GROUP_EXPRESSION` · [Back to contents](#contents)

- **Description:** Not a group expression in the target list.
- **Cause:** If the SELECT statement includes a GROUP BY clause, only group expressions can be used in the target list.
- **Action:** Verify only the expressions in the GROUP BY clause are used in the SELECT, WHERE, and ORDER BY clauses.

**`ERR-3105D`** · `0x3105d179` · `qpERR_ABORT_QMV_NO_SELECTED_EXPRESSION` · [Back to contents](#contents)

- **Description:** Only the expressions in the target list can appear in the ORDER BY clause.
- **Cause:** One or more expressions in the ORDER BY clause are not in the target list.
- **Action:** Verify that the target list has every expression used in the ORDER BY clause.

**`ERR-3105E`** · `0x3105e17a` · `qpERR_ABORT_QMV_INVALID_POSITION_IN_ORDERBY` · [Back to contents](#contents)

- **Description:** Invalid position value in ORDER BY clause.
- **Cause:** The position value is greater than the number of expressions in the target list.
- **Action:** Verify that the position value is less than or equal to the number of expressions in the target list.

**`ERR-3105F`** · `0x3105f17b` · `qpERR_ABORT_QMV_INVALID_ORDERBY_EXP_WITH_SET` · [Back to contents](#contents)

- **Description:** Invalid expression in ORDER BY clause. &lt;0%s&gt;.
- **Cause:** An invalid expression was found in the ORDER BY clause.
- **Action:** Check the ORDER BY clause.

**`ERR-31060`** · `0x3106017c` · `qpERR_ABORT_QMV_CANNOT_USE_AGG` · [Back to contents](#contents)

- **Description:** Invalid use of aggregate function. An aggregate function such as COUNT, MIN, MAX, SUM or AVG was used in a clause in which it is not allowed.
- **Cause:** An aggregate function takes another aggregate function as an argument. An aggregate function such as COUNT, MIN, MAX, SUM or AVG is used on a clause where it is forbidden.
- **Action:** Verify the positions of aggregate functions in the SQL statement. Verify that no aggregate function is used in a SQL statement that has no GROUP BY clause.

**`ERR-31061`** · `0x3106117d` · `qpERR_ABORT_QCV_NOT_ALLOWED_AGGREGATION` · [Back to contents](#contents)

- **Description:** An aggregate function is not allowed here. &lt;0%s&gt;.
- **Cause:** An aggregate function cannot be used here.
- **Action:** Check all aggregate functions.

**`ERR-31062`** · `0x3106217e` · `qpERR_ABORT_QMV_MISMATCH_TARGET_COUNT` · [Back to contents](#contents)

- **Description:** Mismatched number of expressions in the target lists of SELECT statements for a SET query.
- **Cause:** The number of expressions in target lists of SELECT statements for a SET differ from one another.
- **Action:** Count the number of expressions in each target list of SELECT statements in the SET query.

**`ERR-31063`** · `0x3106317f` · `qpERR_ABORT_QMV_INVALID_TABLE_NAME` · [Back to contents](#contents)

- **Description:** Invalid table name &lt;0%s&gt;.
- **Cause:** A table name that is not listed in the FROM clause was used.
- **Action:** Check the FROM clause.

**`ERR-31064`** · `0x31064180` · `qpERR_ABORT_QMV_GROUP_ON_FORUPDATE` · [Back to contents](#contents)

- **Description:** A GROUP BY or HAVING clause is not allowed in a SELECT FOR UPDATE statement.
- **Cause:** Violation of SELECT FOR UPDATE restrictions.
- **Action:** Do not use a GROUP BY or HAVING clause.

**`ERR-31065`** · `0x31065181` · `qpERR_ABORT_QMV_AGGREGATE_ON_FORUPDATE` · [Back to contents](#contents)

- **Description:** Aggregate functions are not allowed in SELECT FOR UPDATE statements.
- **Cause:** Violation of SELECT FOR UPDATE restrictions.
- **Action:** Do not use aggregate functions.

**`ERR-31066`** · `0x31066182` · `qpERR_ABORT_QMV_DISTINCT_SETFUNCTION_ON_FORUPDATE` · [Back to contents](#contents)

- **Description:** DISTINCT, UNION, UNION ALL, INTERSECT and MINUS are not allowed in SELECT FOR UPDATE statements.
- **Cause:** Violation of SELECT FOR UPDATE restrictions.
- **Action:** Do not use DISTINCT or set functions.

**`ERR-31067`** · `0x31067184` · `qpERR_ABORT_QMV_USE_SEQUENCE_WITH_ORDER_BY` · [Back to contents](#contents)

- **Description:** A sequence cannot be used in a SELECT statement with an ORDER BY clause. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used in a SELECT statement having an ORDER BY clause.
- **Action:** Remove the sequence or the ORDER BY clause.

**`ERR-31068`** · `0x31068185` · `qpERR_ABORT_QMV_USE_SEQUENCE_WITH_GROUP_BY` · [Back to contents](#contents)

- **Description:** A sequence cannot be used in a SELECT statement that has a GROUP BY or HAVING clause or aggregate functions. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used in a SELECT statement having a GROUP BY or HAVING clause or aggregate functions.
- **Action:** Remove the aggregate functions, the GROUP BY or HAVING clause, or the sequence.

**`ERR-31069`** · `0x31069186` · `qpERR_ABORT_QMV_USE_SEQUENCE_WITH_DISTINCT` · [Back to contents](#contents)

- **Description:** A sequence cannot be used in a SELECT statement that has a DISTINCT clause. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used in a SELECT statement having a DISTINCT clause.
- **Action:** Remove the sequences or the DISTINCT option.

**`ERR-3106A`** · `0x3106a187` · `qpERR_ABORT_QMV_USE_SEQUENCE_WITH_SET` · [Back to contents](#contents)

- **Description:** A sequence cannot be used in a SELECT statement that has a UNION, UNION ALL, INTERSECT, or MINUS operation. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used in SELECT statements that contain UNION, UNION ALL, INTERSECT, or MINUS operations.
- **Action:** Remove the sequences or SET operation.

**`ERR-3106B`** · `0x3106b188` · `qpERR_ABORT_QMV_USE_SEQUENCE_IN_VIEW` · [Back to contents](#contents)

- **Description:** A sequence cannot be used in a view. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used in a view.
- **Action:** Remove the sequences.

**`ERR-3106C`** · `0x3106c189` · `qpERR_ABORT_QMV_USE_SEQUENCE_IN_SUBQUERY` · [Back to contents](#contents)

- **Description:** A sequence cannot be used in a subquery. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used in a subquery.
- **Action:** Remove the sequences.

**`ERR-3106D`** · `0x3106d18a` · `qpERR_ABORT_QMV_USE_SEQUENCE_IN_WHERE` · [Back to contents](#contents)

- **Description:** A sequence cannot be used in a WHERE clause. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used in a WHERE clause.
- **Action:** Remove the sequences.

**`ERR-3106E`** · `0x3106e18b` · `qpERR_ABORT_QMV_USE_SEQUENCE_IN_DEFAULT` · [Back to contents](#contents)

- **Description:** A sequence cannot be used as a DEFAULT constraint in a CREATE or ALTER TABLE statement. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used as a DEFAULT constraint in a CREATE or ALTER TABLE statement.
- **Action:** Remove the sequences.

**`ERR-3106F`** · `0x3106f18c` · `qpERR_ABORT_QMV_NESTED_AGGR_WITHOUT_GROUP` · [Back to contents](#contents)

- **Description:** Unable to use a nested aggregate function without a GROUP BY clause.
- **Cause:** A nested aggregate function cannot be used without a GROUP by clause.
- **Action:** Use a GROUP BY clause with the nested aggregate function.

**`ERR-31070`** · `0x3107018d` · `qpERR_ABORT_QMV_TOO_DEEPLY_NESTED_AGGR` · [Back to contents](#contents)

- **Description:** Aggregate function nested too deeply.
- **Cause:** Aggregate function nested too deeply.
- **Action:** Nest an aggregate function to only one layer.

**`ERR-31071`** · `0x3107118f` · `qpERR_ABORT_QMV_TYPE_MISMATCH_IN_SET` · [Back to contents](#contents)

- **Description:** Type mismatch error in SET.
- **Cause:** One or more of the target types are incompatible with one another.
- **Action:** Verify that the type of every target in SET is correct.

**`ERR-31072`** · `0x31072190` · `qpERR_ABORT_QMV_DUP_COLUMN_IN_SET` · [Back to contents](#contents)

- **Description:** Duplicate columns specified in a SET clause.
- **Cause:** One column is specified more than once in a SET clause.
- **Action:** Verify that the target column name appears only once in a SET clause.

**`ERR-31073`** · `0x310731eb` · `qpERR_ABORT_QMX_SEQ_NOT_DEFINE_IN_SESSION` · [Back to contents](#contents)

- **Description:** The sequence is not defined in this session. &lt;0%s&gt;.
- **Cause:** The sequence is not defined in this session.
- **Action:** Define the sequence first.

**`ERR-31074`** · `0x310741ec` · `qpERR_ABORT_QMX_NOT_NULL_CONSTRAINT` · [Back to contents](#contents)

- **Description:** Unable to insert (or update) NULL into NOT NULL column.&lt;0%s&gt;&lt;1%s&gt;.
- **Cause:** The user tried to insert (or update) NULL into a column with a NOT NULL constraint.
- **Action:** Drop the NOT NULL constraint or Verify that the value to be inserted or used for update is not a NULL value.

**`ERR-31076`** · `0x310761ed` · `qpERR_ABORT_QMX_CHILD_EXIST` · [Back to contents](#contents)

- **Description:** Unable to modify records that have child records. Check the referential constraints. &lt;0%s&gt;.
- **Cause:** It is impossible to modify records that have child records. Check the referential constraints.
- **Action:** Check referential constraints that are related to the table.

**`ERR-31077`** · `0x310771ee` · `qpERR_ABORT_QMX_NOT_FOUND_PARENT_ROW` · [Back to contents](#contents)

- **Description:** The parent record was not found for &lt;0%s&gt;.
- **Cause:** The parent record was not found.
- **Action:** Check the referential constraints that are related to the table.

**`ERR-31084`** · `0x31084205` · `qpERR_ABORT_QRC_NO_GRANT` · [Back to contents](#contents)

- **Description:** The user has no permission to execute the SQL statement.
- **Cause:** The user does not have sufficient permissions to execute the SQL statement.
- **Action:** Verify that the user has sufficient permission to execute the SQL statement.

**`ERR-31085`** · `0x31085206` · `qpERR_ABORT_QRC_DUPLICATE_REPLICATION` · [Back to contents](#contents)

- **Description:** Duplicate replication names. The replication name already exists in the database.
- **Cause:** The replication name already exists in the database. The IP address and the port number must be unique.
- **Action:** Use another replication name. Consult the meta tables in order to find replications that use the same IP address and port number.

**`ERR-31086`** · `0x31086207` · `qpERR_ABORT_QRC_NOT_EXIST_REPLICATION` · [Back to contents](#contents)

- **Description:** Undefined replication name. The replication name was not found in the database.
- **Cause:** The replication name was not found in the database. The name is incorrect or the replication has not been created yet.
- **Action:** Verify that the replication name is typed correctly. Consult meta tables to see if the same replication name exists in the database.

**`ERR-31087`** · `0x31087208` · `qpERR_ABORT_QRC_MAX_REPLICATION_COUNT` · [Back to contents](#contents)

- **Description:** No more replications may be created. A database cannot have more than the maximum number of replications.
- **Cause:** A database cannot have more than the maximum number of replications.
- **Action:** Check whether the system already has the maximum number of replications.

**`ERR-31088`** · `0x31088209` · `qpERR_ABORT_QRC_NOT_EXISTS_PRIMARY_KEY` · [Back to contents](#contents)

- **Description:** A replicated table must have a primary key. (&lt;0%s&gt;.&lt;1%s&gt;).
- **Cause:** No primary key was found in the table to be replicated. For replication, specify a table having a primary key.
- **Action:** Create a primary key for the table to be replicated.

**`ERR-31089`** · `0x3108920a` · `qpERR_ABORT_QRC_REPLICATION_ALREADY_STARTED` · [Back to contents](#contents)

- **Description:** Replication has already started.
- **Cause:** Replication is currently underway.
- **Action:** Stop the current replication to start again.

**`ERR-3108A`** · `0x3108a20b` · `qpERR_ABORT_QRC_CANNOT_USE_META` · [Back to contents](#contents)

- **Description:** Replication is not allowed on meta tables.
- **Cause:** It is impossible to replicate a meta table.
- **Action:** Verify that the table to be replicated is not a meta table.

**`ERR-3108B`** · `0x3108b20c` · `qpERR_ABORT_QRC_REPLICATE_TABLE_WITH_REFERENCE` · [Back to contents](#contents)

- **Description:** Replication is not allowed on tables that have referential constraints. (&lt;0%s&gt;.&lt;1%s&gt;).
- **Cause:** The user tried to replicate a table that has referential constraints.
- **Action:** Verify that the table to be replicated does not have any referential constraints.

**`ERR-310C9`** · `0x310c9044` · `qpERR_ABORT_RESET_SENDER` · [Back to contents](#contents)

- **Description:** [REPL manager] Resetting &lt;0%s&gt; sender XSN (sender XSN = SN&lt;1%ld&gt;,current = SN&lt;2%ld&gt;).
- **Cause:** The system tried to reset the current log file specified by the REPLICATION_MAX_LOGFILE property.
- **Action:** N/A.

**`ERR-310CA`** · `0x310ca045` · `qpERR_ABORT_STOP_SENDER` · [Back to contents](#contents)

- **Description:** [REPL manager] Stopping &lt;0%s&gt; sender thread (sender read = SN&lt;1%ld&gt;,current = SN&lt;2%ld&gt;,SN = &lt;3%ld&gt;).
- **Cause:** The system tried to restart the sender thread with the current log file specified by the REPLICATION_MAX_LOGFILE property.
- **Action:** N/A.

**`ERR-3111D`** · `0x3111d22b` · `qpERR_ABORT_QTC_TUPLE_SHORTAGE` · [Back to contents](#contents)

- **Description:** There are too many DML statements in the stored procedure, or the SQL query is too long.
- **Cause:** The internal tuple set has been exhausted.
- **Action:** The query or stored procedure is too long. Split the stored procedure or query.

**`ERR-3111E`** · `0x3111e22c` · `qpERR_ABORT_QTC_INVALID_AGGREGATION` · [Back to contents](#contents)

- **Description:** Invalid aggregation.
- **Cause:** Invalid use of aggregation.
- **Action:** Change the SQL statement.

**`ERR-3111F`** · `0x3111f22d` · `qpERR_ABORT_QTC_INVALID_ARGUMENT_TYPE` · [Back to contents](#contents)

- **Description:** Invalid argument type. &lt;0%s&gt;.
- **Cause:** Invalid argument type.
- **Action:** Check the argument type.

**`ERR-31120`** · `0x3112022e` · `qpERR_ABORT_QTC_NO_HOSTVAR_ALLOWED` · [Back to contents](#contents)

- **Description:** No host variable is allowed here.
- **Cause:** No host variable is allowed here.
- **Action:** Check the argument.

**`ERR-31123`** · `0x31123240` · `qpERR_ABORT_QCU_RESOURCE_BUSY` · [Back to contents](#contents)

- **Description:** Resource busy. ( &lt;0%s&gt; ).
- **Cause:** The resource is busy.
- **Action:** Try again later.

**`ERR-31126`** · `0x31126251` · `qpERR_ABORT_QCI_INVALID_BINDING` · [Back to contents](#contents)

- **Description:** Invalid binding to host variables.
- **Cause:** Invalid binding to host variables has been detected.
- **Action:** Check the binding to host variables.

**`ERR-31127`** · `0x31127252` · `qpERR_ABORT_QCI_BUFFER_FULL` · [Back to contents](#contents)

- **Description:** Buffer full in QCI.
- **Cause:** Buffer full in QCI.
- **Action:** Buffer full in QCI.

**`ERR-31129`** · `0x3112925d` · `qpERR_ABORT_QSV_NOT_EXIST_PROC_SQLTEXT` · [Back to contents](#contents)

- **Description:** Procedure or function not found : &lt;0%s&gt;.
- **Cause:** The specified procedure or function name was not found in the database.
- **Action:** Verify that the procedure or function exists.

**`ERR-3112A`** · `0x3112a25e` · `qpERR_ABORT_QSV_DUPLICATED_PROC_NAME_SQLTEXT` · [Back to contents](#contents)

- **Description:** Duplicate procedure or function name &lt;0%s&gt;.
- **Cause:** A procedure or function with that name already exists in the database.
- **Action:** Give the procedure or function a different name.

**`ERR-3112D`** · `0x3112d25f` · `qpERR_ABORT_QSV_DUPLICATE_PARAMETER_SQLTEXT` · [Back to contents](#contents)

- **Description:** Duplicate parameter names. &lt;0%s&gt;.
- **Cause:** A parameter with the same name has already been defined.
- **Action:** Use a different name for the parameter.

**`ERR-3112E`** · `0x3112e260` · `qpERR_ABORT_QSV_PROC_HAVE_RETURN` · [Back to contents](#contents)

- **Description:** A procedure cannot have a RETURN type.
- **Cause:** The procedure has a RETURN type.
- **Action:** Remove the RETURN type specification from the procedure declaration.

**`ERR-3112F`** · `0x3112f261` · `qpERR_ABORT_QSV_PROC_NOT_SUPPORTED_DATATYPE_SQLTEXT` · [Back to contents](#contents)

- **Description:** Unsupported data type for parameter, RETURN, or local variable. &lt;0%s&gt;.
- **Cause:** A procedure must not use an unsupported data type for a parameter, RETURN, or local variable.
- **Action:** Verify the data type for the parameter, RETURN, or local variable.

**`ERR-31131`** · `0x31131262` · `qpERR_ABORT_QSV_PROC_HAVE_RETURN_VALUE_SQLTEXT` · [Back to contents](#contents)

- **Description:** A procedure cannot have a RETURN statement. &lt;0%s&gt;.
- **Cause:** A procedure cannot have a RETURN statement.
- **Action:** Remove the RETURN statement from the procedure declaration.

**`ERR-31132`** · `0x31132263` · `qpERR_ABORT_QSV_PROC_NOT_HAVE_RETURN_VALUE_SQLTEXT` · [Back to contents](#contents)

- **Description:** A function must return a value. &lt;0%s&gt;.
- **Cause:** A function must return a value.
- **Action:** Specify a return value in the RETURN statement.

**`ERR-31133`** · `0x31133264` · `qpERR_ABORT_QSV_PROC_NOT_HAVE_RETURN_STMT` · [Back to contents](#contents)

- **Description:** A function must have a RETURN statement.
- **Cause:** A function must have a RETURN statement.
- **Action:** Specify a RETURN statement.

**`ERR-31134`** · `0x31134265` · `qpERR_ABORT_QSV_PROC_MULTIPLE_REC_TARGET_SQLTEXT` · [Back to contents](#contents)

- **Description:** Multiple targets exist in an INTO clause. &lt;0%s&gt;.
- **Cause:** Multiple targets exist in an INTO clause.
- **Action:** Check the INTO clause.

**`ERR-31135`** · `0x31135266` · `qpERR_ABORT_QSV_PROC_SELF_TYPE_SQLTEXT` · [Back to contents](#contents)

- **Description:** Recursive type declaration using %TYPE, %ROWTYPE &lt;0%s&gt;.
- **Cause:** A recursive type declaration using %TYPE, %ROWTYPE has been detected.
- **Action:** Check local variable declarations.

**`ERR-31136`** · `0x31136267` · `qpERR_ABORT_QSV_PROC_NOT_EXIST_STMT_SQLTEXT` · [Back to contents](#contents)

- **Description:** The label statement must not be the last statement.&lt;0%s&gt;.
- **Cause:** The label statement must not be the last statement.
- **Action:** Specify another statement or a NULL statement after the label.

**`ERR-31137`** · `0x31137268` · `qpERR_ABORT_QSV_PROC_CANNOT_ASSIGN_SQLTEXT` · [Back to contents](#contents)

- **Description:** Mismatched number of fields in ROWTYPE expressions &lt;0%s&gt;.
- **Cause:** The number of fields in the L-value and R-value of a ROWTYPE assignment must be the same.
- **Action:** Check the number of fields in the ROWTYPE variables.

**`ERR-31138`** · `0x31138269` · `qpERR_ABORT_QSV_PROC_NOT_USE_IN_LOOP_SQLTEXT` · [Back to contents](#contents)

- **Description:** EXIT and CONTINUE statements must be used only in loops. &lt;0%s&gt;.
- **Cause:** An EXIT or CONTINUE statement was used outside of a loop.
- **Action:** Check the EXIT or CONTINUE statement.

**`ERR-31139`** · `0x3113926a` · `qpERR_ABORT_QSV_PROC_DUP_EXCEPTION_IN_HANDLER_SQLTEXT` · [Back to contents](#contents)

- **Description:** Duplicate exception handlers &lt;0%s&gt;.
- **Cause:** An exception handler with the same name already exists in the block.
- **Action:** Remove the duplicate exception handler from the block.

**`ERR-3113A`** · `0x3113a26b` · `qpERR_ABORT_QSV_PROC_NOT_EXIST_EXCEPTION_SQLTEXT` · [Back to contents](#contents)

- **Description:** Undefined exception name. &lt;0%s&gt;.
- **Cause:** Undefined exception name.
- **Action:** Create an exception handler with that name.

**`ERR-3113B`** · `0x3113b26c` · `qpERR_ABORT_QSV_PROC_NOT_ALLOW_DEFAULT_SQLTEXT` · [Back to contents](#contents)

- **Description:** OUT or IN OUT parameters cannot have default values. &lt;0%s&gt;.
- **Cause:** OUT or IN OUT parameters cannot have default values.
- **Action:** Remove the DEFAULT value specification from the OUT or IN OUT parameters.

**`ERR-3113C`** · `0x3113c26d` · `qpERR_ABORT_QSV_PROC_NOT_LOOP_LABEL_SQLTEXT` · [Back to contents](#contents)

- **Description:** A label name in an EXIT statement must point to a loop statement. &lt;0%s&gt;.
- **Cause:** A label name in an EXIT statement must be a label that indicates a LOOP statement.
- **Action:** Check the label name in the EXIT statement.

**`ERR-3113D`** · `0x3113d26e` · `qpERR_ABORT_QSV_PROC_MAX_PARA_NUM_INT_ARG1` · [Back to contents](#contents)

- **Description:** The number of parameters in a stored procedure or function exceeds the maximum limit (&lt;0%d&gt;).
- **Cause:** The number of parameters in a stored procedure or function exceeds the maximum limit.
- **Action:** Verify the maximum number of parameters.

**`ERR-3113F`** · `0x3113f26f` · `qpERR_ABORT_QSV_PROC_ASSIGN_LVALUE_NO_READONLY_VAR_SQLTEXT` · [Back to contents](#contents)

- **Description:** The L-value of the ASSIGN statement is either a CONSTANT variable or an IN parameter. &lt;0%s&gt;.
- **Cause:** The L-value of the ASSIGN statement is either a CONSTANT variable or an IN parameter.
- **Action:** Check the L-value of the ASSIGN statement.

**`ERR-31140`** · `0x31140270` · `qpERR_ABORT_QSV_NOT_ROWTYPE_EXPRESSION` · [Back to contents](#contents)

- **Description:** Not a ROWTYPE expression &lt;0%s&gt;.
- **Cause:** Not a ROWTYPE expression.
- **Action:** Check the expression.

**`ERR-31142`** · `0x31142271` · `qpERR_ABORT_QSV_PROC_SELECT_INTO_NO_READONLY_VAR_SQLTEXT` · [Back to contents](#contents)

- **Description:** The INTO clause of the SELECT statement references a CONSTANT variable or an IN parameter. &lt;0%s&gt;.
- **Cause:** The INTO clause of the SELECT statement references a CONSTANT variable or an IN parameter.
- **Action:** Check the INTO clause of the SELECT statement.

**`ERR-31143`** · `0x31143272` · `qpERR_ABORT_QSV_CURSOR_NAME_IS_SQL_SQLTEXT` · [Back to contents](#contents)

- **Description:** A cursor name must not be "SQL". &lt;0%s&gt;.
- **Cause:** A cursor is named "SQL".
- **Action:** Do not use "SQL" as a cursor name.

**`ERR-31144`** · `0x31144273` · `qpERR_ABORT_QSV_INSUFFICIENT_ARGUEMNT_SQLTEXT` · [Back to contents](#contents)

- **Description:** Insufficient arguments &lt;0%s&gt;.
- **Cause:** Insufficient arguments.
- **Action:** Verify that the number of arguments matches the number specified in the parameter declaration.

**`ERR-31145`** · `0x31145274` · `qpERR_ABORT_QSV_TOO_MANY_ARGUEMNT_SQLTEXT` · [Back to contents](#contents)

- **Description:** Too many arguments &lt;0%s&gt;.
- **Cause:** Too many arguments.
- **Action:** Verify that the number of arguments matches the number specified in the parameter declaration.

**`ERR-31146`** · `0x31146275` · `qpERR_ABORT_QSV_ROWTYPE_IN_EXPRESSION_SQLTEXT` · [Back to contents](#contents)

- **Description:** No ROWTYPE is allowed in this expression. &lt;0%s&gt;.
- **Cause:** No ROWTYPE is allowed in this expression.
- **Action:** Check the type of the local variable.

**`ERR-31147`** · `0x31147276` · `qpERR_ABORT_QSV_INVALID_OUT_ARGUEMNT_SQLTEXT` · [Back to contents](#contents)

- **Description:** Invalid argument in OUT parameter &lt;0%s&gt;.
- **Cause:** Invalid argument in the OUT parameter.
- **Action:** Verify that the argument is correct.

**`ERR-31148`** · `0x31148277` · `qpERR_ABORT_QSV_NOT_EXIST_VARIABLE_NAME_SQLTEXT` · [Back to contents](#contents)

- **Description:** Undefined identifier &lt;0%s&gt;.
- **Cause:** A variable, cursor, or exception name is undefined.
- **Action:** Check the names of variables, cursors, and exceptions.

**`ERR-31149`** · `0x31149278` · `qpERR_ABORT_QSV_DUPLICATE_VARIABLE_SQLTEXT` · [Back to contents](#contents)

- **Description:** Duplicate type or variable names : &lt;0%s&gt;.
- **Cause:** A parameter, type, variable, cursor, or exception with the same name has already been defined.
- **Action:** Use a different name.

**`ERR-3114A`** · `0x3114a279` · `qpERR_ABORT_QSV_PROC_NOT_CONSTANT_SQLTEXT` · [Back to contents](#contents)

- **Description:** A constant variable must have a DEFAULT value. &lt;0%s&gt;.
- **Cause:** A constant variable must have a DEFAULT value.
- **Action:** Specify a DEFAULT value for the constant local variable.

**`ERR-3114B`** · `0x3114b27a` · `qpERR_ABORT_QSV_PROC_WRONG_CONSTANT_SQLTEXT` · [Back to contents](#contents)

- **Description:** A non-primitive type variable cannot be defined as a CONSTANT variable. &lt;0%s&gt;.
- **Cause:** A non-primitive variable cannot be defined as a CONSTANT variable.
- **Action:** Check the variable declaration.

**`ERR-3114C`** · `0x3114c27b` · `qpERR_ABORT_QSV_INAPPROPRIATE_INTO_SQLTEXT` · [Back to contents](#contents)

- **Description:** Inappropriate INTO clause. The INTO clause must be specified immediately after the first target list of a SELECT statement. &lt;0%s&gt;.
- **Cause:** The INTO clause must be specified immediately after the first target list of a SELECT statement.
- **Action:** Verify that the INTO clause immediately follows the target list of the SELECT statement.

**`ERR-3114D`** · `0x3114d27c` · `qpERR_ABORT_QSV_NOT_HAVE_INTO_SQLTEXT` · [Back to contents](#contents)

- **Description:** A SELECT statement in a procedure or function must have an INTO clause. &lt;0%s&gt;.
- **Cause:** A SELECT statement in a procedure or function must have an INTO clause.
- **Action:** Verify that the SELECT statement has an INTO clause.

**`ERR-3114E`** · `0x3114e27d` · `qpERR_ABORT_QSV_PROC_WRONG_ROWTYPE_DEFINITION` · [Back to contents](#contents)

- **Description:** The declaration of the ROWTYPE attribute is invalid. &lt;0%s&gt;.
- **Cause:** The declaration of the ROWTYPE attribute is invalid.
- **Action:** Check the ROWTYPE attribute.

**`ERR-3114F`** · `0x3114f27e` · `qpERR_ABORT_QSV_MISMATCHED_INTO_LIST_SQLTEXT` · [Back to contents](#contents)

- **Description:** The number of columns in the target list does not match the number of variables in the INTO clause. &lt;0%s&gt;.
- **Cause:** The number of columns in the target list does not match the number of variables in the INTO clause.
- **Action:** Verify that the number of columns and the number of variables are exactly the same.

**`ERR-31150`** · `0x3115027f` · `qpERR_ABORT_QSV_USING_ATTR_IN_INAPPROPRIATE_CLAUSE` · [Back to contents](#contents)

- **Description:** A cursor, cursor attribute, SQLCODE, or SQLERRM is used in an inappropriate clause.&lt;0%s&gt;.
- **Cause:** A Cursor, cursor attribute, SQLCODE, or SQLERRM is used in an inappropriate clause.
- **Action:** Remove the cursor or the cursor attribute from the expression.

**`ERR-31151`** · `0x311512b2` · `qpERR_ABORT_QSX_INTERNAL_SERVER_ERROR_ARG` · [Back to contents](#contents)

- **Description:** [QSX] Internal server error (&lt;0%s&gt;).
- **Cause:** Program Error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31152`** · `0x3115201c` · `qpERR_ABORT_QSX_ROWTYPE_ON_RETURN_NOT_ALLOWED_ERROR_SQLTEXT` · [Back to contents](#contents)

- **Description:** ROWTYPE is not allowed for a RETURN clause. &lt;0%s&gt;.
- **Cause:** The RETURN type of a function is ROWTYPE.
- **Action:** —

**`ERR-31153`** · `0x311532b3` · `qpERR_ABORT_QSX_ROWTYPE_ON_PARAM_NOT_ALLOWED_ERROR_SQLTEXT` · [Back to contents](#contents)

- **Description:** ROWTYPE is not allowed for a parameter declaration. &lt;0%s&gt;.
- **Cause:** One or more parameters was declared using ROWTYPE.
- **Action:** Do not use ROWTYPE for parameter declarations.

**`ERR-31156`** · `0x311562b4` · `qpERR_ABORT_QSX_NOT_ENOUGH_MEMORY_ARG2` · [Back to contents](#contents)

- **Description:** Not enough memory to execute the stored procedure or function. &lt;0%s&gt; ( requested size : &lt;1%d&gt; ).
- **Cause:** There was not enough memory.
- **Action:** Install more memory in the system.

**`ERR-31157`** · `0x311572b5` · `qpERR_ABORT_QSX_UNHANDLED_EXCEPTION` · [Back to contents](#contents)

- **Description:** Unhandled exception : &lt;0%s&gt;.
- **Cause:** The exception is not handled.
- **Action:** Add an exception handler that corresponds to the raised exception.

**`ERR-31158`** · `0x311582b6` · `qpERR_ABORT_QSX_FUNCTION_WITH_NO_RETURN` · [Back to contents](#contents)

- **Description:** Not all controls of the &lt;0%s&gt; function return a value.
- **Cause:** Not all controls of the function return a value.
- **Action:** Use a RETURN statement to return a value.

**`ERR-31159`** · `0x311592b7` · `qpERR_ABORT_QSX_STEP_SIZE_LE_ZERO_SQLTEXT` · [Back to contents](#contents)

- **Description:** Step size must be greater than 0 &lt;0%s&gt;.
- **Cause:** The step size is less than 1.
- **Action:** Verify that the step size is greater than 0.

**`ERR-3115A`** · `0x3115a2b8` · `qpERR_ABORT_QSX_TOO_HIGH_CALL_DEPTH_ARG1` · [Back to contents](#contents)

- **Description:** The procedure or function call depth has exceeded &lt;0%d&gt;.
- **Cause:** Procedure or function calls are nested too deeply.
- **Action:** Verify that the conditions for the recursive call are valid.

**`ERR-3115B`** · `0x3115b2b9` · `qpERR_ABORT_QSX_COMMIT_USING_QCI` · [Back to contents](#contents)

- **Description:** A stored procedure or function failed to commit using the QCI interface.
- **Cause:** The stored procedure or function failed to commit. - This error is thrown only when DBVM is linked with QCI.
- **Action:** —

**`ERR-3115C`** · `0x3115c2ba` · `qpERR_ABORT_QSX_ROLLBACK_USING_QCI` · [Back to contents](#contents)

- **Description:** A stored procedure or function could not be rolled back using the QCI interface.
- **Cause:** The stored procedure or function could not be rolled back. - This error is thrown only when DBVM is linked with QCI.
- **Action:** —

**`ERR-3115E`** · `0x3115e2bb` · `qpERR_ABORT_QSX_SQLTEXT_WRAPPER` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; &lt;1%s&gt;.
- **Cause:** Internal use only.
- **Action:** —

**`ERR-31162`** · `0x311622bc` · `qpERR_ABORT_QSX_PLAN_DROPPED` · [Back to contents](#contents)

- **Description:** A procedure or function was dropped during execution.
- **Cause:** A procedure or function has been dropped.
- **Action:** Rewrite the required procedure or function.

**`ERR-31163`** · `0x311632bd` · `qpERR_ABORT_QSX_PLAN_CHANGED` · [Back to contents](#contents)

- **Description:** A procedure or function was changed during execution.
- **Cause:** A procedure or function has been changed.
- **Action:** Recompile the required procedure or function again.

**`ERR-31164`** · `0x311642be` · `qpERR_ABORT_QSX_PLAN_INVALID` · [Back to contents](#contents)

- **Description:** A procedure or function was invalidated during execution.
- **Cause:** A procedure or function has been invalidated.
- **Action:** Recompile the required procedure or function.

**`ERR-31165`** · `0x311652bf` · `qpERR_ABORT_QSX_CONNECTION_CLOSED` · [Back to contents](#contents)

- **Description:** The client connection is closed.
- **Cause:** The client connection is closed.
- **Action:** Check the network status or check whether the customer application has been terminated.

**`ERR-31166`** · `0x311662c0` · `qpERR_ABORT_QSX_CURSOR_ALREADY_OPEN` · [Back to contents](#contents)

- **Description:** The CURSOR is already open.
- **Cause:** The CURSOR_ALREADY_OPEN exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31167`** · `0x311672c1` · `qpERR_ABORT_QSX_DUP_VAL_ON_INDEX` · [Back to contents](#contents)

- **Description:** Duplicate values in an index.
- **Cause:** The DUP_VAL_ON_INDEX exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31168`** · `0x311682c2` · `qpERR_ABORT_QSX_INVALID_CURSOR` · [Back to contents](#contents)

- **Description:** Invalid CURSOR.
- **Cause:** The INVALID_CURSOR exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31169`** · `0x311692c3` · `qpERR_ABORT_QSX_INVALID_NUMBER` · [Back to contents](#contents)

- **Description:** Invalid number.
- **Cause:** The INVALID_NUMBER exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-3116A`** · `0x3116a2c4` · `qpERR_ABORT_QSX_NO_DATA_FOUND` · [Back to contents](#contents)

- **Description:** No data found.
- **Cause:** The NO_DATA_FOUND exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-3116B`** · `0x3116b2c5` · `qpERR_ABORT_QSX_PROGRAM_ERROR` · [Back to contents](#contents)

- **Description:** Program error.
- **Cause:** The PROGRAM_ERROR exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-3116C`** · `0x3116c2c6` · `qpERR_ABORT_QSX_STORAGE_ERROR` · [Back to contents](#contents)

- **Description:** Storage error.
- **Cause:** The STORAGE_ERROR exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-3116D`** · `0x3116d2c7` · `qpERR_ABORT_QSX_TIMEOUT_ON_RESOURCE` · [Back to contents](#contents)

- **Description:** Timeout on resource.
- **Cause:** The TIMEOUT_ON_RESOURCE exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-3116E`** · `0x3116e2c8` · `qpERR_ABORT_QSX_TOO_MANY_ROWS` · [Back to contents](#contents)

- **Description:** Too many rows.
- **Cause:** The TOO_MANY_ROWS exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-3116F`** · `0x3116f2c9` · `qpERR_ABORT_QSX_VALUE_ERROR` · [Back to contents](#contents)

- **Description:** Value error.
- **Cause:** The VALUE_ERROR exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31170`** · `0x311702ca` · `qpERR_ABORT_QSX_ZERO_DIVIDE` · [Back to contents](#contents)

- **Description:** Divide by zero.
- **Cause:** The ZERO_DIVIDE exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31171`** · `0x311712cb` · `qpERR_ABORT_QSX_NOT_ENOUGH_MEMORY_ARG_SQLTEXT` · [Back to contents](#contents)

- **Description:** There was not enough memory to execute the stored procedure or function. (Requested Size : &lt;0%d&gt;) &lt;1%s&gt;.
- **Cause:** Not enough memory.
- **Action:** Install more memory in the system.

**`ERR-31172`** · `0x311722cc` · `qpERR_ABORT_QSX_NOT_SUPPORTED_SQLTEXT` · [Back to contents](#contents)

- **Description:** Unsupported statement &lt;0%s&gt;.
- **Cause:** The statement is not supported.
- **Action:** Do not use unsupported statements.

**`ERR-31182`** · `0x31182090` · `qpERR_ABORT_QDB_DUPLICATE_COLUMN_NAME` · [Back to contents](#contents)

- **Description:** Duplicate column name.
- **Cause:** The same column name exists in the table specification.
- **Action:** Check the table specification.

**`ERR-31183`** · `0x31183091` · `qpERR_ABORT_QDB_NOT_ALLOWED_SUBQUERY` · [Back to contents](#contents)

- **Description:** A subquery is not allowed here. &lt;0%s&gt;.
- **Cause:** A subquery is not allowed here.
- **Action:** Remove the subquery.

**`ERR-31184`** · `0x311842cd` · `qpERR_ABORT_QSX_STACK_OVERFLOW` · [Back to contents](#contents)

- **Description:** Mathematic stack overflow.
- **Cause:** Stack overflow.
- **Action:** Use the ALTER SESSION SET STACK SIZE statement to increase the stack size.

**`ERR-31185`** · `0x31185280` · `qpERR_ABORT_QSV_NOT_ALLOWED_SUBQUERY_SQLTEXT` · [Back to contents](#contents)

- **Description:** A subquery is not allowed here. &lt;0%s&gt;.
- **Cause:** A subquery is not allowed here.
- **Action:** Remove the subquery.

**`ERR-31186`** · `0x3118601d` · `qpERR_ABORT_QCP_FUNC_NAME_NOT_MATCHED` · [Back to contents](#contents)

- **Description:** Mismatched function name &lt;0%s&gt;.
- **Cause:** The function name is mismatched.
- **Action:** Match the function names or remove the function name after the END keyword.

**`ERR-31187`** · `0x3118701e` · `qpERR_ABORT_QCP_FUNC_TOO_MANY_ARGU` · [Back to contents](#contents)

- **Description:** A procedure or function has too many parameters.
- **Cause:** A procedure or function has too many parameters.
- **Action:** Refer to the Stored Procedures Manual for the maximum possible number of parameters allowed for the procedure or function. Define a valid number of parameters.

**`ERR-31188`** · `0x31188281` · `qpERR_ABORT_QSV_NOT_CURSOR` · [Back to contents](#contents)

- **Description:** The argument of the CURSOR attribute is not a CURSOR. &lt;0%s&gt;.
- **Cause:** The argument of the CURSOR attribute is not a CURSOR.
- **Action:** Verify that the argument of the CURSOR attribute is a CURSOR.

**`ERR-31189`** · `0x3118911a` · `qpERR_ABORT_QCV_NOT_EXISTS_USER` · [Back to contents](#contents)

- **Description:** User not found : &lt;0%s&gt;.
- **Cause:** The name of the specified user was not found in the database.
- **Action:** Verify that the user exists in the database.

**`ERR-3118B`** · `0x3118b01b` · `qpERR_ABORT_QCP_MAX_NAME_LENGTH_OVERFLOW` · [Back to contents](#contents)

- **Description:** The length of the name exceeds the maximum limit. &lt;0%s&gt;.
- **Cause:** The length of the name exceeds the maximum limit.
- **Action:** Refer to the SQL Reference for the maximum possible length allowed for the object's name. Enter a name with a valid length.

**`ERR-3118C`** · `0x3118c242` · `qpERR_ABORT_QCU_NO_SUCH_LATCH_OBJECT` · [Back to contents](#contents)

- **Description:** Procedure or function not found.
- **Cause:** The procedure or function was not found in the database.
- **Action:** Verify that the name of the procedure or function is correct.

**`ERR-3118D`** · `0x3118d357` · `qpERR_ABORT_QSF_FUNCTION_NOT_ALLOWED` · [Back to contents](#contents)

- **Description:** This function is executable only in an execute procedure/function statement.
- **Cause:** The function was called in DML.
- **Action:** Use this function only in an EXECUTE statement.

**`ERR-31190`** · `0x31190148` · `qpERR_ABORT_QDN_NOT_COMPATIBLE_TYPE` · [Back to contents](#contents)

- **Description:** Incompatible data types.
- **Cause:** The data types are incompatible.
- **Action:** Check the data types.

**`ERR-31192`** · `0x31192041` · `qpERR_ABORT_QCM_LOCK_FAIL` · [Back to contents](#contents)

- **Description:** The table is locked by other transactions.
- **Cause:** Cannot obtain a lock on the specified table because it is already locked by other transactions.
- **Action:** Check other transactions.

**`ERR-31193`** · `0x31193191` · `qpERR_ABORT_QMV_NOT_APPLICABLE_TYPE_IN_TARGET` · [Back to contents](#contents)

- **Description:** Inapplicable data type in target list &lt;0%s&gt;.
- **Cause:** Inapplicable data type in target list.
- **Action:** Remove targets that are of the BOOLEAN or LIST data types.

**`ERR-31196`** · `0x3119620e` · `qpERR_ABORT_QRC_NOT_EXIST_REPL_ITEM` · [Back to contents](#contents)

- **Description:** No replication items found.
- **Cause:** No replication items were found.
- **Action:** Check the meta tables.

**`ERR-31199`** · `0x3119911e` · `qpERR_ABORT_QCV_DML_ON_SEQUENCE` · [Back to contents](#contents)

- **Description:** Unable to execute DML statements on a sequence. &lt;0%s&gt;.
- **Cause:** It is impossible to execute DML statements on a sequence.
- **Action:** Specify a table name on which to execute the DML statements.

**`ERR-3119B`** · `0x3119b123` · `qpERR_ABORT_QDS_CURR_LESS_MIN` · [Back to contents](#contents)

- **Description:** CURRENT value cannot be less than MIN value.
- **Cause:** The CURRENT value cannot be less than the MIN value.
- **Action:** Check the CURRENT and MIN values.

**`ERR-3119C`** · `0x3119c124` · `qpERR_ABORT_QDS_CURR_MORE_MAX` · [Back to contents](#contents)

- **Description:** CURRENT value cannot be greater than MAX value.
- **Cause:** The CURRENT value cannot be greater than the MAX value.
- **Action:** Check the CURRENT and MAX values.

**`ERR-3119E`** · `0x3119e136` · `qpERR_ABORT_QDD_DROP_SYSTEM_INDEX` · [Back to contents](#contents)

- **Description:** The primary key or unique key constraint cannot be dropped using the DROP INDEX statement. Use the ALTER TABLE statement.
- **Cause:** The primary key or unique key constraint cannot be dropped using the DROP INDEX statement.
- **Action:** Use the ALTER TABLE statement.

**`ERR-3119F`** · `0x3119f2e5` · `qpERR_ABORT_QCC_CANNOT_EXEC_DDL` · [Back to contents](#contents)

- **Description:** A DDL statement cannot be executed.  Check the EXEC_DDL_DISABLE property.
- **Cause:** A DDL statement cannot be executed.
- **Action:** Check the EXEC_DDL_DISABLE property.

**`ERR-311A0`** · `0x311a0192` · `qpERR_ABORT_QMV_HIERARCHICAL_WITH_JOIN` · [Back to contents](#contents)

- **Description:** A hierarchical query cannot have a join operation &lt;0%s&gt;.
- **Cause:** A hierarchical query cannot have a join operation.
- **Action:** Use the hierarchical query only on a base table.

**`ERR-311A1`** · `0x311a1193` · `qpERR_ABORT_QMV_HIERARCHICAL_WITH_VIEW` · [Back to contents](#contents)

- **Description:** Hierarchical queries are not allowed for created views or inline views &lt;0%s&gt;.
- **Cause:** A hierarchical query can be used only on a physical table.
- **Action:** Use a hierarchical query only on a physical table. Remove all inline views from hierarchical queries.

**`ERR-311A2`** · `0x311a2194` · `qpERR_ABORT_QMV_SUBQ_IN_CONNECTBY` · [Back to contents](#contents)

- **Description:** A CONNECT BY clause cannot include a subquery &lt;0%s&gt;.
- **Cause:** A CONNECT BY clause cannot include a subquery.
- **Action:** Remove the subquery from the CONNECT BY clause.

**`ERR-311A3`** · `0x311a3195` · `qpERR_ABORT_QMV_PRIOR_WITHOUT_CONNECTBY` · [Back to contents](#contents)

- **Description:** PRIOR cannot be specified without a CONNECT BY clause &lt;0%s&gt;.
- **Cause:** PRIOR cannot be specified without a CONNECT BY clause.
- **Action:** Specify a CONNECT BY clause.

**`ERR-311A4`** · `0x311a41f8` · `qpERR_ABORT_QMN_HIER_LOOP` · [Back to contents](#contents)

- **Description:** Loop in hierarchical query detected.
- **Cause:** A loop in a hierarchical query has been detected.
- **Action:** Check the records.

**`ERR-311A5`** · `0x311a5137` · `qpERR_ABORT_QDD_NO_DROP_META_TABLE` · [Back to contents](#contents)

- **Description:** It is forbidden to execute ALTER, DROP or TRUNCATE TABLE statements on a meta table.
- **Cause:** You cannot alter, drop or truncate meta tables.
- **Action:** Check the table name.

**`ERR-311A6`** · `0x311a6042` · `qpERR_ABORT_QCM_NOT_ENOUGH_REPLICATION_HOSTS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few hosts for replication.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-311A7`** · `0x311a7043` · `qpERR_ABORT_QCM_TOO_MANY_REPLICATION_HOSTS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many hosts for replication.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-311AF`** · `0x311af092` · `qpERR_ABORT_QDB_DDL_ON_CLOSED_TABLE` · [Back to contents](#contents)

- **Description:** This table is not in memory. &lt;0%s&gt;.
- **Cause:** This table is not in memory.
- **Action:** Execute ALTER TABLE OPEN.

**`ERR-311B0`** · `0x311b02f3` · `qpERR_ABORT_QDP_SELF_GRANT_OR_REVOKE` · [Back to contents](#contents)

- **Description:** A user cannot grant or revoke privileges to the same user.
- **Cause:** A user cannot grant or revoke privileges to the same user.
- **Action:** Connect as a user other than the grantee.

**`ERR-311B1`** · `0x311b12f4` · `qpERR_ABORT_QDP_INSUFFICIENT_PRIVILEGES` · [Back to contents](#contents)

- **Description:** The user must have &lt;0%s&gt; privilege(s) to execute this statement.
- **Cause:** The user must have sufficient privileges to execute this statement.
- **Action:** Check the user's privileges.

**`ERR-311B2`** · `0x311b22f5` · `qpERR_ABORT_QDP_REVOKE_PRIV_NOT_GRANTED` · [Back to contents](#contents)

- **Description:** Unable to revoke privileges because they have not been granted (Privilege ID = &lt;0%d&gt;).
- **Cause:** It is impossible to revoke privileges that have not been granted.
- **Action:** Check the granted privileges.

**`ERR-311B3`** · `0x311b32f6` · `qpERR_ABORT_QDP_DUPLICATE_GRANTEE` · [Back to contents](#contents)

- **Description:** Duplicate grantee names : &lt;0%s&gt;.
- **Cause:** Duplicate grantee names.
- **Action:** Check the specified grantee name.

**`ERR-311B4`** · `0x311b42f7` · `qpERR_ABORT_QDP_DUPLICATE_PRIVILEGE` · [Back to contents](#contents)

- **Description:** Duplicate privilege names : &lt;0%s&gt;.
- **Cause:** Duplicate privilege names.
- **Action:** Check the specified privilege name.

**`ERR-311B5`** · `0x311b52f8` · `qpERR_ABORT_QDP_WITHOUT_CASCADE_OPTION` · [Back to contents](#contents)

- **Description:** A user refers to the table.
- **Cause:** The CASCADE CONSTRAINTS option must be specified to perform this REVOKE statement.
- **Action:** Specify the CASCADE CONSTRAINTS option.

**`ERR-311B6`** · `0x311b62f9` · `qpERR_ABORT_QDP_NOT_ALLOWED_PRIV` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; privilege is not allowed for this object.
- **Cause:** This privilege is not allowed for this object.
- **Action:** Check the privileges.

**`ERR-311B7`** · `0x311b72fa` · `qpERR_ABORT_QDP_NOT_EXISTS_OBJECT` · [Back to contents](#contents)

- **Description:** Object not found. The name of the specified object was not found in the database. &lt;0%s&gt;.
- **Cause:** The name of the specified object was not found in the database.
- **Action:** Verify that the object exists in the database.

**`ERR-311B8`** · `0x311b8253` · `qpERR_ABORT_QCI_INVALID_HOST_DATA_SIZE` · [Back to contents](#contents)

- **Description:** Size of data to bind to host variable is invalid [ Param ID = &lt;0%d&gt;, Data Type = &lt;1%u&gt;, Data Size = &lt;2%d&gt;, Declared Size of Host Variable = &lt;3%d&gt; ].
- **Cause:** The size of the data and the size of the host variable differ from one another.
- **Action:** Check the size of the data to be bound to host variables.

**`ERR-311B9`** · `0x311b9282` · `qpERR_ABORT_QSV_NOT_ALLOWED_COUNTER_VAR_SQLTEXT` · [Back to contents](#contents)

- **Description:** A counter variable is not allowed here. &lt;0%s&gt;.
- **Cause:** A counter variable is not allowed here.
- **Action:** Use another variable.

**`ERR-311BA`** · `0x311ba2fb` · `qpERR_ABORT_QMO_TERM_TOOMANY` · [Back to contents](#contents)

- **Description:** Normalized term is too big.
- **Cause:** The normalized term is too large.
- **Action:** Tune the query string.

**`ERR-311BB`** · `0x311bb20d` · `qpERR_ABORT_QRC_REPLICATED_OBJECT_TYPE` · [Back to contents](#contents)

- **Description:** The replicated object type must be a table. &lt;0%s&gt;.
- **Cause:** Only a table may be replicated.
- **Action:** Check the object type.

**`ERR-311BC`** · `0x311bc309` · `qpERR_ABORT_QDV_ALIAS_NAME_IS_LEVEL` · [Back to contents](#contents)

- **Description:** "LEVEL" cannot be used as an alias name. &lt;0%s&gt;.
- **Cause:** "LEVEL" cannot be used as an alias name.
- **Action:** Specify another alias name.

**`ERR-311BD`** · `0x311bd30a` · `qpERR_ABORT_QCV_DML_ON_READ_ONLY_VIEW` · [Back to contents](#contents)

- **Description:** A DML statement cannot be executed on a read-only view. &lt;0%s&gt;.
- **Cause:** A DML statement cannot be executed on a read-only view.
- **Action:** Verify that the view is not read-only.

**`ERR-311BE`** · `0x311be30b` · `qpERR_ABORT_QDV_INVALID_VIEW` · [Back to contents](#contents)

- **Description:** The view is invalid. &lt;0%s&gt;.
- **Cause:** The view is invalid.
- **Action:** Recompile the view.

**`ERR-311BF`** · `0x311bf2fc` · `qpERR_ABORT_QDP_NO_GRANT_DML_PRIV_OF_META_TABLE` · [Back to contents](#contents)

- **Description:** Unable to insert, delete, or update meta tables.
- **Cause:** Meta tables cannot be inserted, deleted, or updated.
- **Action:** Check the name and type of the table.

**`ERR-311C1`** · `0x311c130c` · `qpERR_ABORT_QDV_NOT_EXISTS_VIEW` · [Back to contents](#contents)

- **Description:** View not found.
- **Cause:** The name of the specified view was not found in the database.
- **Action:** Verify that the view name is correct.

**`ERR-311C2`** · `0x311c230d` · `qpERR_ABORT_QDV_CIRCULAR_VIEW` · [Back to contents](#contents)

- **Description:** Circular view definition detected &lt;0%s&gt;.
- **Cause:** A circular view definition has been detected.
- **Action:** Remove the circular view definition.

**`ERR-311C3`** · `0x311c3083` · `qpERR_ABORT_QDB_DUPLICATE_TIMESTAMP_COLUMN` · [Back to contents](#contents)

- **Description:** A table can have only one TIMESTAMP column. &lt;0%s&gt;.
- **Cause:** A table can have only one TIMESTAMP column.
- **Action:** Specify only one timestamp column in the table description.

**`ERR-311C4`** · `0x311c4084` · `qpERR_ABORT_QDB_CANNOT_SET_TIMESTAMP_DEFAULT` · [Back to contents](#contents)

- **Description:** No default value can be specified for a TIMESTAMP column. &lt;0%s&gt;.
- **Cause:** No default value can be specified for a TIMESTAMP column.
- **Action:** Remove the default clause from the TIMESTAMP column.

**`ERR-311C5`** · `0x311c514a` · `qpERR_ABORT_QDN_CANNOT_DROP_TIMESTAMP` · [Back to contents](#contents)

- **Description:** Unable to drop a TIMESTAMP constraint.
- **Cause:** It is impossible to drop a TIMESTAMP constraint.
- **Action:** Execute the ALTER TABLE DROP COLUMN statement.

**`ERR-311C6`** · `0x311c61ef` · `qpERR_ABORT_QMX_CANNOT_SET_TIMESTAMP` · [Back to contents](#contents)

- **Description:** Unable to set the TIMESTAMP value.
- **Cause:** The system failed to set the TIMESTAMP value.
- **Action:** Please send a bug report to the vendor.

**`ERR-311D5`** · `0x311d5196` · `qpERR_ABORT_QMV_NOT_PREDICATE` · [Back to contents](#contents)

- **Description:** Not a predicate &lt;0%s&gt;.
- **Cause:** A predicate was not specified.
- **Action:** Specify a predicate.

**`ERR-311D6`** · `0x311d6000` · `qpERR_ABORT_MEMORY_ALLOCATION` · [Back to contents](#contents)

- **Description:** Insufficient memory for Query Processor.
- **Cause:** The memory manager could not allocate sufficient memory for the query processor.
- **Action:** Verify that the system has sufficient memory.

**`ERR-311D7`** · `0x311d7312` · `qpERR_ABORT_QDT_DUPLICATE_TBS_NAME` · [Back to contents](#contents)

- **Description:** Duplicate tablespace names.
- **Cause:** Duplicate tablespace names.
- **Action:** Check the specified tablespace name.

**`ERR-311D8`** · `0x311d8313` · `qpERR_ABORT_QDT_NOT_EXIST_TBS` · [Back to contents](#contents)

- **Description:** Tablespace not found. The name of the specified tablespace was not found in the database.
- **Cause:** The name of the specified tablespace was not found in the database.
- **Action:** Verify that the tablespace exists in the database. Verify that there is no typo in the tablespace name.

**`ERR-311D9`** · `0x311d9314` · `qpERR_ABORT_QDT_NOT_EXIST_FILE` · [Back to contents](#contents)

- **Description:** File not found. The name of the specified file was not found in the database.
- **Cause:** The name of the specified file was not found in the database.
- **Action:** Verify that the file exists in the database. Verify that there is no typo in the file name.

**`ERR-311DA`** · `0x311da315` · `qpERR_ABORT_QDT_MISMATCH_TBS_TYPE` · [Back to contents](#contents)

- **Description:** Mismatched tablespace type. The type of the tablespace and the type of the file are different.
- **Cause:** The type of the tablespace and the type of the file are different.
- **Action:** Provide a suitable type for the tablespace and file.

**`ERR-311DB`** · `0x311db316` · `qpERR_ABORT_QDT_NO_DROP_SYSTEM_TBS` · [Back to contents](#contents)

- **Description:** Unable to drop the SYSTEM tablespace.
- **Cause:** The SYSTEM tablespace cannot be dropped.
- **Action:** Check the tablespace name.

**`ERR-311DC`** · `0x311dc317` · `qpERR_ABORT_QDT_REFERENTIAL_CONSTRAINT_EXIST` · [Back to contents](#contents)

- **Description:** A dependent foreign key constraint was found in another tablespace.
- **Cause:** An object in another tablespace depends on an object in the specified tablespace via foreign key constraints.
- **Action:** Drop the dependent object first, and then try to execute this statement again.

**`ERR-311DD`** · `0x311dd318` · `qpERR_ABORT_QDT_OBJECT_EXIST` · [Back to contents](#contents)

- **Description:** The tablespace has objects.
- **Cause:** The tablespace has objects.
- **Action:** Check whether there are unnecessary objects in the tablespace. If so, delete them explicitly or use the DROP TABLESPACE ... INCLUDING CONTENTS statement.

**`ERR-311DE`** · `0x311de319` · `qpERR_ABORT_QDT_NO_CREATE_IN_SYSTEM_TBS` · [Back to contents](#contents)

- **Description:** It is forbidden to create objects in a DICTIONARY, UNDO or TEMP tablespace.
- **Cause:** The user tried to create objects in a DICTIONARY, UNDO or TEMP tablespace.
- **Action:** Do not create objects in a DICTIONARY, UNDO or TEMP tablespace. Create objects in other tablespaces.

**`ERR-311DF`** · `0x311df31a` · `qpERR_ABORT_QDT_NO_ACCESS_TBS` · [Back to contents](#contents)

- **Description:** You cannot access the tablespace.
- **Cause:** You cannot access the tablespace.
- **Action:** Get access privileges on the specified tablespace.

**`ERR-311E0`** · `0x311e031b` · `qpERR_ABORT_QDX_MAXIMUM_KEY_SIZE_EXCEED` · [Back to contents](#contents)

- **Description:** The estimated size of the index key exceeds the maximum limit.
- **Cause:** The estimated size of the index key exceeds the maximum limit.
- **Action:** Reduce the number of key columns.

**`ERR-311E1`** · `0x311e131c` · `qpERR_ABORT_QDB_INVALID_INSERT_HIGH_LIMIT` · [Back to contents](#contents)

- **Description:** Invalid INSERT HIGH LIMIT value.
- **Cause:** An INSERT HIGH LIMIT value must be between 0 and 100.
- **Action:** Check the INSERT HIGH LIMIT value.

**`ERR-311E2`** · `0x311e231d` · `qpERR_ABORT_QDB_INVALID_INSERT_LOW_LIMIT` · [Back to contents](#contents)

- **Description:** Invalid INSERT LOW LIMIT value.
- **Cause:** An INSERT LOW LIMIT value must be between 0 and 100.
- **Action:** Check the INSERT LOW LIMIT value.

**`ERR-311E3`** · `0x311e331e` · `qpERR_ABORT_QDT_ERR_INVALID_DATA_TBS` · [Back to contents](#contents)

- **Description:** Invalid data tablespace.
- **Cause:** The tablespace is not a data tablespace.
- **Action:** Check the tablespace name.

**`ERR-311E4`** · `0x311e431f` · `qpERR_ABORT_QDT_ERR_INVALID_TEMP_TBS` · [Back to contents](#contents)

- **Description:** Invalid temporary tablespace.
- **Cause:** The tablespace is not a temporary tablespace.
- **Action:** Check the tablespace name.

**`ERR-311E5`** · `0x311e5320` · `qpERR_ABORT_QDB_NO_MEMORY_OR_VOLATILE_TABLE` · [Back to contents](#contents)

- **Description:** The table is not a memory or volatile table.
- **Cause:** The table is not a memory or volatile table.
- **Action:** Check the table name.

**`ERR-311E6`** · `0x311e6323` · `qpERR_ABORT_QDX_UNSUPPORTED_INDEXTYPE` · [Back to contents](#contents)

- **Description:** Unsupported index type.
- **Cause:** R-tree is not supported for disk tablespaces.
- **Action:** Check the type of the index.

**`ERR-311E7`** · `0x311e7324` · `qpERR_ABORT_QDT_CANNOT_ONOFFLINE` · [Back to contents](#contents)

- **Description:** Unable to bring the specified tablespace online or offline.
- **Cause:** The specified tablespace is not a user or temp tablespace.
- **Action:** Check the specified tablespace.

**`ERR-311E8`** · `0x311e8325` · `qpERR_ABORT_QDT_INVALID_NEXT_SIZE` · [Back to contents](#contents)

- **Description:** Invalid NEXT SIZE value.
- **Cause:** The NEXT SIZE value should be more than EXTEND SIZE value when AUTOEXTEND is on.
- **Action:** Check the specified NEXT SIZE value.

**`ERR-311E9`** · `0x311e9326` · `qpERR_ABORT_QCV_NOT_ALLOWED_GROUPING_SET` · [Back to contents](#contents)

- **Description:** Grouping set is not allowed.
- **Cause:** A grouping set is not allowed.
- **Action:** Verify that no grouping set is used.

**`ERR-311EA`** · `0x311ea327` · `qpERR_ABORT_QDT_EXIST_FILE` · [Back to contents](#contents)

- **Description:** The specified file is already in use by another tablespace.
- **Cause:** The specified file is already in use by another tablespace.
- **Action:** Try again later.

**`ERR-311EC`** · `0x311ec328` · `qpERR_ABORT_QDX_INVALID_INDEX_MEDIA` · [Back to contents](#contents)

- **Description:** The type (memory/disk/volatile) of tablespace in which to create the index is not the same as the type of the table.
- **Cause:** The user tried to create an index in an invalid tablespace.
- **Action:** To create an index, use a memory tablespace for a memory table, a disk tablespace for a disk table, or a volatile tablespace for a volatile table.

**`ERR-311ED`** · `0x311ed329` · `qpERR_ABORT_QDN_NOT_ALLOWED_PRIMARY_AND_UNIQUE_KEY` · [Back to contents](#contents)

- **Description:** Unable to create a primary key or a unique key constraint for the data type (GEOMETRY,LOB). &lt;0%s&gt;.
- **Cause:** The user tried to create a primary key or a unique key constraint for the specified (GEOMETRY,LOB) data type.
- **Action:** Do not create a primary key or a unique key constraint for the specified (GEOMETRY,LOB) data type.

**`ERR-311EE`** · `0x311ee33d` · `qpERR_ABORT_TRIGGER_INVALID_REFERENCING_GRANULARITY` · [Back to contents](#contents)

- **Description:** A REFERENCING clause can be used only in a FOR EACH ROW context.
- **Cause:** A REFERENCING clause is used without a FOR EACH ROW option.
- **Action:** Use the FOR EACH ROW option.

**`ERR-311EF`** · `0x311ef33e` · `qpERR_ABORT_TRIGGER_UNSUPPORTED_EVENT_TIMING` · [Back to contents](#contents)

- **Description:** Unsuported trigger event timing. Event timing using the BEFORE trigger is not supported yet. Use AFTER trigger event timing instead.
- **Cause:** BEFORE trigger event timing was used.
- **Action:** Do not use BEFORE trigger event timing.

**`ERR-311F1`** · `0x311f133f` · `qpERR_ABORT_TRIGGER_DUPLICATED_NAME` · [Back to contents](#contents)

- **Description:** Duplicate trigger names &lt;0%s&gt;.
- **Cause:** The same trigger name already exists in the database.
- **Action:** Use another trigger name.

**`ERR-311F2`** · `0x311f2340` · `qpERR_ABORT_TRIGGER_NOT_EXIST` · [Back to contents](#contents)

- **Description:** Trigger not found &lt;0%s&gt;.
- **Cause:** The trigger does not exist.
- **Action:** Check the trigger name.

**`ERR-311F3`** · `0x311f3341` · `qpERR_ABORT_TRIGGER_INVALID_REFERENCING` · [Back to contents](#contents)

- **Description:** Invalid referencing keyword on DML event.
- **Cause:** The NEW[/OLD] referencing keyword cannot be used in a DELETE[/INSERT] statement.
- **Action:** In a DELETE statement, use the OLD referencing keyword. In an INSERT statement, use the NEW referencing keyword.

**`ERR-311F4`** · `0x311f4037` · `qpERR_ABORT_QCM_NOT_EXIST_COLUMN_NAME` · [Back to contents](#contents)

- **Description:** Invalid column name &lt;0%s&gt;.
- **Cause:** The column name does not exist.
- **Action:** Specify a valid column name.

**`ERR-311F5`** · `0x311f5342` · `qpERR_ABORT_TRIGGER_WHEN_SUBQUERY` · [Back to contents](#contents)

- **Description:** A subquery is not allowed as part of a WHEN condition &lt;0%s&gt;.
- **Cause:** The WHEN condition contains a subquery.
- **Action:** Do not use a subquery as part of the WHEN condition.

**`ERR-311F6`** · `0x311f6343` · `qpERR_ABORT_TRIGGER_PSM` · [Back to contents](#contents)

- **Description:** A trigger cannot invoke a stored procedure or function &lt;0%s&gt;.
- **Cause:** A trigger cannot invoke a stored procedure or function.
- **Action:** Do not reference a stored procedure or function in the trigger.

**`ERR-311F7`** · `0x311f7344` · `qpERR_ABORT_TRIGGER_INVALID_ACTION_STMT` · [Back to contents](#contents)

- **Description:** The action body of the trigger cannot contain a restricted statement. &lt;0%s&gt;.
- **Cause:** The action body of the trigger contains a transaction control statement or a call to a stored procedure or function.
- **Action:** Do not use a transaction control statement. Do not invoke a stored procedure or function.

**`ERR-311F8`** · `0x311f8345` · `qpERR_ABORT_TRIGGER_CYCLE_DETECTED` · [Back to contents](#contents)

- **Description:** The action body of the trigger cannot contain a cyclic modification.
- **Cause:** The action body of the trigger contains a cyclic modification.
- **Action:** Remove the cyclic modification from the action body of the trigger.

**`ERR-311F9`** · `0x311f9346` · `qpERR_ABORT_TRIGGER_RECOMPILE` · [Back to contents](#contents)

- **Description:** The attempt to recompile the trigger &lt;0%s&gt; was aborted because the creation statement was invalid. : &lt;1%s&gt; &lt;2%s&gt;.
- **Cause:** The attempt to recompile the trigger failed because the creation statement was invalid.
- **Action:** Check the trigger creation statement.

**`ERR-311FA`** · `0x311fa347` · `qpERR_ABORT_TRIGGER_UNSUPPORTED` · [Back to contents](#contents)

- **Description:** Unsupported trigger feature. &lt;0%s&gt;.
- **Cause:** Unsupported trigger feature (Ex&gt; BEFORE Event, TABLE Referencing ).
- **Action:** Do not use features that are not supported for triggers.

**`ERR-311FB`** · `0x311fb348` · `qpERR_ABORT_TRIGGER_WHEN_REFERENCING` · [Back to contents](#contents)

- **Description:** A WHEN condition requires a REFERENCING clause.
- **Cause:** A WHEN condition is used without a REFERENCING clause.
- **Action:** Use the WHEN condition with a REFERENCING clause.

**`ERR-311FC`** · `0x311fc349` · `qpERR_ABORT_TRIGGER_INVALID_TABLE_NAME` · [Back to contents](#contents)

- **Description:** Invalid trigger object. &lt;0%s&gt;.
- **Cause:** The user tried to create a trigger for a non-user table, for example: a sequence, a view, etc.
- **Action:** Attempt this action on a normal user table.

**`ERR-311FD`** · `0x311fd34a` · `qpERR_ABORT_NO_DDL_FOR_META` · [Back to contents](#contents)

- **Description:** No DDL (data definition language) statements can be executed on meta tables.
- **Cause:** DDL execution on meta tables is not allowed.
- **Action:** Do not execute DDL statements on meta tables.

**`ERR-311FF`** · `0x311ff093` · `qpERR_ABORT_QDB_HIGHLIMIT_LESS_LOWLIMIT` · [Back to contents](#contents)

- **Description:** INSERT HIGH LIMIT cannot be less than or equal to INSERT LOW LIMIT.
- **Cause:** INSERT HIGH LIMIT cannot be less than or equal to INSERT LOW LIMIT.
- **Action:** Check INSERT HIGH LIMIT and INSERT LOW LIMIT.

**`ERR-31200`** · `0x3120032a` · `qpERR_ABORT_QDT_INVALID_EXTENTSIZE` · [Back to contents](#contents)

- **Description:** The extent size EXTENTSIZE must be greater than PAGESIZE * 2.
- **Cause:** The user tried to create a tablespace with an invalid (too small) extent size.
- **Action:** Create a tablespace with a valid (greater than PAGESIZE * 2) extent size.

**`ERR-31201`** · `0x31201197` · `qpERR_ABORT_PSM_NOT_IN_SERVICE_PHASE` · [Back to contents](#contents)

- **Description:** A stored function or procedure can be invoked only in the SERVICE phase &lt;0%s&gt;.
- **Cause:** A stored function or procedure can be invoked only in the SERVICE phase.
- **Action:** Do not use stored functions or procedures in phases other than the SERVICE phase.

**`ERR-31202`** · `0x31202031` · `qpERR_ABORT_INVALID_LIMIT_VALUE_TYPE` · [Back to contents](#contents)

- **Description:** A limit value host variable was bound to an invalid type.
- **Cause:** The host variable type for the limit value must be one of INTEGER, BIGINT, or SMALLINT.
- **Action:** Bind the limit value host variable to one of the integer types.

**`ERR-31204`** · `0x3120401f` · `qpERR_ABORT_QCP_INVALID_INSERT_LIMIT_OPTION` · [Back to contents](#contents)

- **Description:** Invalid values for INSERT LOW LIMIT and INSERT HIGH LIMIT options.
- **Cause:** The value for the INSERT HIGH LIMIT option must be greater than the one for the INSERT LOW LIMIT option.
- **Action:** Check the INSERT LOW LIMIT and INSERT HIGH LIMIT options.

**`ERR-31205`** · `0x31205198` · `qpERR_ABORT_QMV_MOVE_SAME_TABLE` · [Back to contents](#contents)

- **Description:** It is forbidden to execute a MOVE statement on the same table.
- **Cause:** The user tried to execute a MOVE statement on the same table.
- **Action:** Do not execute a MOVE statement on the same table.

**`ERR-31206`** · `0x312062fd` · `qpERR_ABORT_QDP_EXISTS_PRIVILEGE` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; already has privileges (Privilege ID = &lt;1%d&gt;).
- **Cause:** You attempted to grant privileges to a grantee who already has those privileges.
- **Action:** Check the grantee's privileges.

**`ERR-31207`** · `0x31207353` · `qpERR_ABORT_NOT_FOUND_SYNONYM` · [Back to contents](#contents)

- **Description:** The specified synonym was not found.
- **Cause:** The synonym does not exist.
- **Action:** Check the statement.

**`ERR-31208`** · `0x31208354` · `qpERR_ABORT_SAME_SYNONYM` · [Back to contents](#contents)

- **Description:** Unable to create a synonym with the same name as the object.
- **Cause:** The synonym and target object are the same.
- **Action:** Check the statement.

**`ERR-31209`** · `0x31209230` · `qpERR_ABORT_QTC_TOO_MANY_TABLES` · [Back to contents](#contents)

- **Description:** Too many tables are referenced in a phrase.
- **Cause:** A phrase (FROM, WHERE, etc) references over 32 tables.
- **Action:** Check and modify the query so that it does not reference more than 32 tables.

**`ERR-3120A`** · `0x3120a046` · `qpERR_ABORT_DROP_LAST_TABLE` · [Back to contents](#contents)

- **Description:** You cannot drop the last table.
- **Cause:** You cannot drop the last table from a replication object.
- **Action:** Check the META information.

**`ERR-3120B`** · `0x3120b047` · `qpERR_ABORT_DROP_LAST_HOST` · [Back to contents](#contents)

- **Description:** You cannot drop the last host.
- **Cause:** You cannot drop the last host from a replication object.
- **Action:** Check the META information.

**`ERR-3120C`** · `0x3120c358` · `qpERR_ABORT_QSF_INVALID_FILEOPEN_MODE` · [Back to contents](#contents)

- **Description:** Invalid file open mode.
- **Cause:** An invalid value was specified for the file open mode.
- **Action:** Correct the mode so that it is one of the values: 'r', 'a', or 'w'.

**`ERR-3120D`** · `0x3120d359` · `qpERR_ABORT_QSF_DIRECTORY_ACCESS_DENIED` · [Back to contents](#contents)

- **Description:** Directory access denied.
- **Cause:** A directory object was specified for which access has not been granted.
- **Action:** Grant access to the directory object using the statement GRANT READ[WRITE] ON DIRECTORY [object] TO [username].

**`ERR-3120E`** · `0x3120e283` · `qpERR_ABORT_QSV_DUPLICATE_LABEL` · [Back to contents](#contents)

- **Description:** Duplicate label name in same block. &lt;0%s&gt;.
- **Cause:** The same label name exists in this block.
- **Action:** Check the label name.

**`ERR-3120F`** · `0x3120f284` · `qpERR_ABORT_QSV_ILLEGAL_GOTO` · [Back to contents](#contents)

- **Description:** Illegal GOTO statement. &lt;0%s&gt;.
- **Cause:** The label is not defined, or GOTO cannot pass control to the label.
- **Action:** Check the label.

**`ERR-31210`** · `0x312102ce` · `qpERR_ABORT_QSX_USER_DEFINED_EXCEPTION` · [Back to contents](#contents)

- **Description:** User-Defined Exception.
- **Cause:** User-defined exception raised.
- **Action:** No action is necessary.

**`ERR-31211`** · `0x3121135a` · `qpERR_ABORT_QSF_INVALID_ERROR_RANGE` · [Back to contents](#contents)

- **Description:** Error number argument to raise_application_error of &lt;0%d&gt; is out of range.
- **Cause:** An attempt was made to specify a number that does not fall within the allowed range.
- **Action:** Use an error number in the range of 990000 to 991000, inclusive.

**`ERR-31212`** · `0x31212285` · `qpERR_ABORT_QSV_PROC_NOT_USE_IN_EXCEPTION_HANDLER` · [Back to contents](#contents)

- **Description:** A RAISE statement with no exception name must be inside an exception handler. &lt;0%s&gt;.
- **Cause:** The program contains a RAISE statement that is not followed by an exception name: RAISE; and that statement is located outside of an exception handler.
- **Action:** Check the RAISE statement.

**`ERR-31213`** · `0x312132cf` · `qpERR_ABORT_QSX_INVALID_FILEOPEN_MODE` · [Back to contents](#contents)

- **Description:** Invalid file open mode.
- **Cause:** The INVALID_MODE exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31214`** · `0x312142d0` · `qpERR_ABORT_QSX_DIRECTORY_ACCESS_DENIED` · [Back to contents](#contents)

- **Description:** Directory access denied.
- **Cause:** The ACCESS_DENIED exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31215`** · `0x312152d1` · `qpERR_ABORT_QSX_FILE_INVALID_PATH` · [Back to contents](#contents)

- **Description:** Invalid directory path.
- **Cause:** The INVALID_PATH exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31216`** · `0x312162d2` · `qpERR_ABORT_QSX_FILE_INVALID_FILEHANDLE` · [Back to contents](#contents)

- **Description:** Invalid file handle.
- **Cause:** The INVALID_FILEHANDLE exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31217`** · `0x312172d3` · `qpERR_ABORT_QSX_FILE_INVALID_OPERATION` · [Back to contents](#contents)

- **Description:** Invalid file operation.
- **Cause:** The INVALID_OPERATION exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31218`** · `0x312182d4` · `qpERR_ABORT_QSX_FILE_DELETE_FAILED` · [Back to contents](#contents)

- **Description:** File remove operation failed.
- **Cause:** The DELETE_FAILED exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-31219`** · `0x312192d5` · `qpERR_ABORT_QSX_FILE_RENAME_FAILED` · [Back to contents](#contents)

- **Description:** File rename operation failed.
- **Cause:** The RENAME_FAILED exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-3121A`** · `0x3121a2d6` · `qpERR_ABORT_QSX_FILE_READ_ERROR` · [Back to contents](#contents)

- **Description:** File read error.
- **Cause:** The READ_ERROR exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-3121B`** · `0x3121b2d7` · `qpERR_ABORT_QSX_FILE_WRITE_ERROR` · [Back to contents](#contents)

- **Description:** File write error.
- **Cause:** The WRITE_ERROR exception is not handled in the stored procedure or function.
- **Action:** Create an exception handler or prevent this exception from being raised.

**`ERR-3121C`** · `0x3121c020` · `qpERR_ABORT_QCP_INVALID_LOGGING_OPTION` · [Back to contents](#contents)

- **Description:** Only one LOGGING or NOLOGGING clause may be specified.
- **Cause:** Duplicate LOGGING options.
- **Action:** Check the LOGGING options.

**`ERR-3121D`** · `0x3121d021` · `qpERR_ABORT_QCP_INVALID_PARALLEL_OPTION` · [Back to contents](#contents)

- **Description:** Only one PARALLEL or NOPARALLEL clause may be specified.
- **Cause:** Duplicate PARALLEL options.
- **Action:** Check the PARALLEL options.

**`ERR-3121E`** · `0x3121e022` · `qpERR_ABORT_QCP_INVALID_TABLESPACE_OPTION` · [Back to contents](#contents)

- **Description:** Duplicate tablespace name clause.
- **Cause:** Duplicate TABLE SPACE NAME options.
- **Action:** Check the TABLESPACE options.

**`ERR-3121F`** · `0x3121f364` · `qpERR_ABORT_QDQ_QUEUE_ALTER_DENIED` · [Back to contents](#contents)

- **Description:** Cannot alter queue table.
- **Cause:** A queue table cannot be altered.
- **Action:** Use drop queue / create queue.

**`ERR-31220`** · `0x31220365` · `qpERR_ABORT_QDQ_QUEUE_DML_DENIED` · [Back to contents](#contents)

- **Description:** Cannot execute DML statements on queue table.
- **Cause:** DML statements cannot be executed on queue tables.
- **Action:** Use enqueue or dequeue instead.

**`ERR-31221`** · `0x31221366` · `qpERR_ABORT_QDQ_TABLE_ENQUEUE_DENIED` · [Back to contents](#contents)

- **Description:** Cannot use an ENQUEUE statement on a normal table.
- **Cause:** An ENQUEUE statement cannot be used on a normal table.
- **Action:** Do not use the ENQUEUE statement on a normal table.

**`ERR-31222`** · `0x31222367` · `qpERR_ABORT_QDQ_TABLE_DEQUEUE_DENIED` · [Back to contents](#contents)

- **Description:** Cannot use a DEQUEUE statement on a normal table.
- **Cause:** A DEQUEUE statement cannot be used on a normal table.
- **Action:** Do not use the DEQUEUE statement on a normal table.

**`ERR-31223`** · `0x31223368` · `qpERR_ABORT_QDQ_TABLE_DROP_QUEUE_DENIED` · [Back to contents](#contents)

- **Description:** Cannot use a DROP QUEUE statement on a normal table.
- **Cause:** DROP QUEUE statements cannot be used on a normal table.
- **Action:** Do not use the DROP QUEUE statement on a normal table.

**`ERR-31224`** · `0x31224369` · `qpERR_ABORT_QDQ_QUEUE_DROP_TABLE_DENIED` · [Back to contents](#contents)

- **Description:** Cannot use a DROP TABLE statement on a queue table.
- **Cause:** DROP TABLE statements cannot be used on a queue table.
- **Action:** Do not use the DROP TABLE statement on a queue table.

**`ERR-31225`** · `0x3122536a` · `qpERR_ABORT_QDQ_QUEUE_NAME_TOO_LONG` · [Back to contents](#contents)

- **Description:** Queue name is too long.
- **Cause:** A queue with a name longer than 28 characters cannot be created.
- **Action:** Shorten the name of the queue.

**`ERR-31226`** · `0x3122636b` · `qpERR_ABORT_QDQ_QUEUE_DEQUEUE_SUBQ_EXIST` · [Back to contents](#contents)

- **Description:** Subquery exist in dequeue statement.
- **Cause:** Subqueries cannot be used in DEQUEUE statements.
- **Action:** Do not use subqueries with DEQUEUE statements.

**`ERR-31227`** · `0x3122735b` · `qpERR_ABORT_QSF_INVALID_IPADDRESS` · [Back to contents](#contents)

- **Description:** The Internet address is incorrectly formed or is nonexistent.
- **Cause:** The internet address is incorrectly formed or does not exist.
- **Action:** Enter the internet address in its correct form and retry.

**`ERR-31228`** · `0x3122835c` · `qpERR_ABORT_QSF_INVALID_PORT` · [Back to contents](#contents)

- **Description:** The port number is not valid.
- **Cause:** The port number is out of range.
- **Action:** Enter a valid port number (a positive integer value between 1025 and 65535) and retry.

**`ERR-31229`** · `0x3122935d` · `qpERR_ABORT_QSF_INVALID_TTL` · [Back to contents](#contents)

- **Description:** The ttl is not valid.
- **Cause:** The ttl is out of range.
- **Action:** Enter a valid ttl (positive integer value between 0 and 255) and retry.

**`ERR-3122A`** · `0x3122a35e` · `qpERR_ABORT_QSF_SOCKET_FAILED` · [Back to contents](#contents)

- **Description:** SENDMSG failed due to failure opening or setting the socket.
- **Cause:** The system failed to open or set the socket.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-3122B`** · `0x3122b35f` · `qpERR_ABORT_QSF_SENDMSG_FAILED` · [Back to contents](#contents)

- **Description:** SENDMSG failed due to an internal error while doing the actual send.
- **Cause:** The system failed to execute the SENDMSG command.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-3122C`** · `0x3122c30e` · `qpERR_ABORT_QDV_DDL_ON_VIEW` · [Back to contents](#contents)

- **Description:** A view is not appropriate here. &lt;0%s&gt;.
- **Cause:** A view is not appropriate here.
- **Action:** Verify that the specified table is not a view.

**`ERR-3122D`** · `0x3122d245` · `qpERR_ABORT_QCU_PSM_FILE_OPEN_LIMIT_EXCEED` · [Back to contents](#contents)

- **Description:** The number of opened file handles exceeds the maximum limit.
- **Cause:** The number of opened file handles exceeds the maximum limit.
- **Action:** Call the FCLOSE_ALL function or change the PSM_FILE_OPEN_LIMIT property value.

**`ERR-3122E`** · `0x3122e34b` · `qpERR_ABORT_INVALID_TRIGGER_TYPE` · [Back to contents](#contents)

- **Description:** Invalid trigger type.
- **Cause:** An invalid trigger type was used.
- **Action:** Specify either INSERT, UPDATE or DELETE.

**`ERR-3122F`** · `0x3122f2fe` · `qpERR_ABORT_QDP_NOT_EXIST_PRIVILEGE` · [Back to contents](#contents)

- **Description:** Privilege does not exist. &lt;0%s&gt;.
- **Cause:** This privilege does not exist in the database.
- **Action:** Verify that the name of the privilege is correct. Refer to the SQL User's Manual.

**`ERR-31230`** · `0x3123014b` · `qpERR_ABORT_QDN_SELF_REFERENCE_NOT_SUPPORTED` · [Back to contents](#contents)

- **Description:** Self referential constraints are not supported yet.
- **Cause:** Self referential constraints are not supported.
- **Action:** Check the SQL statement.

**`ERR-31231`** · `0x312312d8` · `qpERR_ABORT_QSX_UNSUPPORTED_ARRAY_INDEX_TYPE` · [Back to contents](#contents)

- **Description:** Unsupported array index type.
- **Cause:** In the INDEX BY clause of an array type declaration, a datatype other than INTEGER or VARCHAR was specified.
- **Action:** Use one of the supported key types (INTEGER or VARCHAR) in the INDEX BY clause.

**`ERR-31232`** · `0x312321fd` · `qpERR_ABORT_QMO_INVALID_MEMORY_AREA` · [Back to contents](#contents)

- **Description:** Invalid memory area access.
- **Cause:** Invalid memory area access.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31233`** · `0x31233094` · `qpERR_ABORT_QDB_FIXED_PAGE_SIZE_ERROR` · [Back to contents](#contents)

- **Description:** The fixed record size exceeds the page size.
- **Cause:** A table cannot be created because the size of a record exceeds the page size.
- **Action:** Create a table whose record size is less than a page size.

**`ERR-31234`** · `0x31234018` · `qpERR_ABORT_QCP_DUPLICATE_CONSTRAINT_NAME` · [Back to contents](#contents)

- **Description:** Duplicate constraint name &lt;0%s&gt;.
- **Cause:** Duplicate constraint name.
- **Action:** Verify that no duplicate constraint names are specified.

**`ERR-31235`** · `0x31235183` · `qpERR_ABORT_QMV_JOIN_ON_FORUPDATE` · [Back to contents](#contents)

- **Description:** JOIN is not allowed in SELECT FOR UPDATE statements.
- **Cause:** Violation of SELECT FOR UPDATE restrictions.
- **Action:** Do not use the JOIN operation.

**`ERR-31236`** · `0x31236095` · `qpERR_ABORT_QDB_IN_ROW_SIZE_ERROR` · [Back to contents](#contents)

- **Description:** IN ROW size exceeds the maximum limit.
- **Cause:** A column cannot be created because the IN ROW size exceeds the maximum limit.
- **Action:** Create a column whose IN ROW size is less than the maximum limit.

**`ERR-31237`** · `0x3123715c` · `qpERR_ABORT_QDX_CANNOT_CREATE_INDEX_DATATYPE` · [Back to contents](#contents)

- **Description:** cannot create index in the data type.
- **Cause:** The user tried to create an index in the specified data type.
- **Action:** Do not create an index in the specified data type.

**`ERR-31238`** · `0x3123814c` · `qpERR_ABORT_QDN_MISMATCHED_REFERENCING_COLUMN_COUNT` · [Back to contents](#contents)

- **Description:** Number of referencing columns must match number of referenced columns.
- **Cause:** The number of referencing columns that you listed did not match the primary key or unique key.
- **Action:** Check the referencing columns that you listed.

**`ERR-31239`** · `0x31239199` · `qpERR_ABORT_QMV_NOT_APPLICABLE_TYPE_IN_ORDER_BY` · [Back to contents](#contents)

- **Description:** Inapplicable data type in ORDER BY clause &lt;0%s&gt;.
- **Cause:** An inapplicable data type was specified in an ORDER BY clause.
- **Action:** Do not use BOOLEAN or LIST type data for ORDER BY clauses.

**`ERR-3123A`** · `0x3123a19a` · `qpERR_ABORT_QMV_NOT_APPLICABLE_TYPE_IN_GROUP_BY` · [Back to contents](#contents)

- **Description:** Inapplicable data type in GROUP BY clause &lt;0%s&gt;.
- **Cause:** An inapplicable data type was specified in a GROUP BY clause.
- **Action:** Do not use BOOLEAN or LIST type data for GROUP BY clauses.

**`ERR-3123B`** · `0x3123b19b` · `qpERR_ABORT_QMV_NOT_ALLOWED_HOSTVAR` · [Back to contents](#contents)

- **Description:** Invalid use of host variables &lt;0%s&gt;.
- **Cause:** A host variable was misused.
- **Action:** Set the specified data type using a CAST operator.

**`ERR-3123C`** · `0x3123c15b` · `qpERR_ABORT_QDX_INVALID_INDEX_COLS` · [Back to contents](#contents)

- **Description:** Invalid key columns in an index.
- **Cause:** Invalid key columns in an index.It is not permitted to create an unique or composite index if the type of a column is geometry.
- **Action:** Check the key columns.

**`ERR-3123D`** · `0x3123d19d` · `qpERR_ABORT_QMV_USE_INCOMPARABLE_DATA_TYPE_WITH_SET` · [Back to contents](#contents)

- **Description:** An incomparable data type (GEOMETRY,LOB) cannot be used in a SELECT statement that contains a UNION, INTERSECT, or MINUS operation. &lt;0%s&gt;.
- **Cause:** An incomparable data type (GEOMETRY,LOB) cannot be used in a SELECT statement that contains a UNION, INTERSECT, or MINUS operation.
- **Action:** Do not use incomparable data types (GEOMETRY,LOB) in SET operations.

**`ERR-3123E`** · `0x3123e19e` · `qpERR_ABORT_QMV_USE_INCOMPARABLE_DATA_TYPE_WITH_DISTINCT` · [Back to contents](#contents)

- **Description:** An incomparable data type (GEOMETRY,LOB) cannot be used in a SELECT statement that has a DISTINCT clause.
- **Cause:** An incomparable data type (GEOMETRY,LOB) cannot be used in a SELECT statement having a DISTINCT clause.
- **Action:** Do not use incomparable data types (GEOMETRY,LOB) with the DISTINCT option.

**`ERR-3123F`** · `0x3123f254` · `qpERR_ABORT_TOO_LONG_IDENTIFIER_NAME` · [Back to contents](#contents)

- **Description:** The identifier name is too long.
- **Cause:** The identifier name is too long.
- **Action:** Give the identifier a shorter name.

**`ERR-31240`** · `0x31240255` · `qpERR_ABORT_INVALID_STATEMENT_STATE_ERROR` · [Back to contents](#contents)

- **Description:** Invalid request to process SQL statement.
- **Cause:** A request was made to perform an operation on an SQL statement that has already been freed.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31241`** · `0x31241024` · `qpERR_ABORT_QCP_INVALID_SYSDBA_OPTION` · [Back to contents](#contents)

- **Description:** Invalid SYSDBA option.
- **Cause:** Invalid SYSDBA option.
- **Action:** Usage: CONNECT username/password [AS SYSDBA].

**`ERR-31242`** · `0x31242023` · `qpERR_ABORT_QCP_INVALID_BUFFER_OPTION` · [Back to contents](#contents)

- **Description:** Only one BUFFER or NOBUFFER clause may be specified.
- **Cause:** Duplicate BUFFER options.
- **Action:** Check the BUFFER options.

**`ERR-31243`** · `0x31243096` · `qpERR_ABORT_QDB_MISMATCHED_LOB_TYPE_COLUMN` · [Back to contents](#contents)

- **Description:** Mismatched LOB type column &lt;0%s&gt;.
- **Cause:** A LOB type column mismatch has occurred.
- **Action:** Check the column specification.

**`ERR-31244`** · `0x31244097` · `qpERR_ABORT_QDB_NOT_FOUND_LOB_TYPE_COLUMN` · [Back to contents](#contents)

- **Description:** LOB type column not found.
- **Cause:** The specified LOB type column was not found in the table.
- **Action:** Check the LOB type column specification.

**`ERR-31245`** · `0x3124532b` · `qpERR_ABORT_QDT_NO_CREATE_LOB_TYPE_IN_TBS` · [Back to contents](#contents)

- **Description:** Unable to create a LOB type column with the specified tablespace.
- **Cause:** Unable to create a LOB type column with the specified tablespace.
- **Action:** Check the specified tablespace.

**`ERR-31246`** · `0x3124619c` · `qpERR_ABORT_QMV_NOT_ALLOWED_INCOMPARABLE_DATA_TYPE` · [Back to contents](#contents)

- **Description:** Incomparable data types (GEOMETRY,LOB) cannot be used in ORDER BY, GROUP BY, HAVING and CONNECT BY clauses.
- **Cause:** Incomparable data types (GEOMETRY,LOB) cannot be used in ORDER BY, GROUP BY, HAVING and CONNECT BY clauses.
- **Action:** Do not use incomparable data types (GEOMETRY,LOB) in GROUP BY and CONNECT BY clauses.

**`ERR-31248`** · `0x31248257` · `qpERR_ABORT_BIND_COLUMN_COUNT_MISMATCH` · [Back to contents](#contents)

- **Description:** Mismatched bind column count.
- **Cause:** The number of host variables and the number of data items to bind to them are different.
- **Action:** Check client applications.

**`ERR-3124A`** · `0x3124a048` · `qpERR_ABORT_QCM_INVALID_DUMP_TABLE` · [Back to contents](#contents)

- **Description:** Invalid dump table.
- **Cause:** The table is not a dump table.
- **Action:** Use a dump table.

**`ERR-3124B`** · `0x3124b049` · `qpERR_ABORT_QCM_INVALID_DUMP_OBJECT` · [Back to contents](#contents)

- **Description:** Invalid dump object.
- **Cause:** The object is not valid for the dump table.
- **Action:** Use a valid dump object for the dump table.

**`ERR-3124C`** · `0x3124c04a` · `qpERR_ABORT_QCM_TOO_MANY_DUMP_OBJECT` · [Back to contents](#contents)

- **Description:** Too many dump objects.
- **Cause:** You are using too many dump objects.
- **Action:** Use a suitable number of dump objects for the dump table.

**`ERR-3124D`** · `0x3124d1fe` · `qpERR_ABORT_QMO_EMPTY_DUMP_OBJECT` · [Back to contents](#contents)

- **Description:** Empty dump object.
- **Cause:** You did not specify a dump object for the dump table.
- **Action:** Specify a dump object for the dump table.

**`ERR-3124E`** · `0x3124e19f` · `qpERR_ABORT_QMV_USE_SEQUENCE_IN_ON_JOIN_CONDITION` · [Back to contents](#contents)

- **Description:** A sequence cannot be used in an ON JOIN CONDITION clause. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used in an ON JOIN CONDITION clause.
- **Action:** Remove the sequences.

**`ERR-3124F`** · `0x3124f32c` · `qpERR_ABORT_QDT_DUPLICATE_CHECKPOINT_PATH` · [Back to contents](#contents)

- **Description:** Duplicate checkpoint path.
- **Cause:** Duplicate checkpoint path.
- **Action:** Check the specified checkpoint path.

**`ERR-31250`** · `0x3125032d` · `qpERR_ABORT_QDT_NO_MEM_TBS_SPLIT_FILE_SIZE` · [Back to contents](#contents)

- **Description:** No SPLIT EACH clause.
- **Cause:** There is no SPLIT EACH clause.
- **Action:** Specify a SPLIT EACH clause.

**`ERR-31251`** · `0x3125132e` · `qpERR_ABORT_QDT_INVALID_ALTER_ON_DISK_TBS` · [Back to contents](#contents)

- **Description:** Invalid ALTER DISK TABLESPACE Statement. The tablespace to alter is not a disk tablespace.
- **Cause:** The user has tried to use an ALTER DISK TBS statement that is not allowed for a non-disk tablespace.
- **Action:** Verify that the tablespace type and ALTER statement match.

**`ERR-31252`** · `0x3125232f` · `qpERR_ABORT_QDT_INVALID_ALTER_ON_MEM_TBS` · [Back to contents](#contents)

- **Description:** Invalid ALTER MEMORY TABLESPACE Statement. The tablespace to alter is not a memory tablespace.
- **Cause:** The user has tried to use an ALTER MEMORY TBS statement that is not allowed for a non-memory tablespace.
- **Action:** Verify that the tablespace type and ALTER statement match.

**`ERR-31253`** · `0x31253330` · `qpERR_ABORT_QDT_INVALID_ALTER_ON_VOLATILE_TBS` · [Back to contents](#contents)

- **Description:** Invalid ALTER VOLATILE TABLESPACE Statement. The tablespace to alter is not a volatile tablespace.
- **Cause:** The user has tried to use an ALTER VOLATILE TBS statement that is not allowed for a non-volatile tablespace.
- **Action:** Verify that the tablespace type and ALTER statement match.

**`ERR-31254`** · `0x31254331` · `qpERR_ABORT_QDT_INVALID_ALTER_ON_MEM_OR_VOL_TBS` · [Back to contents](#contents)

- **Description:** Invalid ALTER TABLESPACE Statement. The tablespace to alter is neither a volatile tablespace nor a memory tablespace.
- **Cause:** The user has tried to use an ALTER VOLATILE TBS statement that is not allowed for a non-volatile or non-memory tablespace.
- **Action:** Verify that the tablespace type and ALTER statement match.

**`ERR-31255`** · `0x31255332` · `qpERR_ABORT_QDT_CANNOT_DISCARD` · [Back to contents](#contents)

- **Description:** Unable to discard the specified tablespace.
- **Cause:** The specified tablespace is not a user or temp tablespace.
- **Action:** Check the specified tablespace.

**`ERR-31256`** · `0x31256333` · `qpERR_ABORT_QDT_CANNOT_ALTER_SYSTEM_TABLESPACE` · [Back to contents](#contents)

- **Description:** Unable to alter the system tablespace.
- **Cause:** The specified tablespace is not a user or temp tablespace.
- **Action:** Check the specified tablespace.

**`ERR-31257`** · `0x31257098` · `qpERR_ABORT_QDB_LOB_VIOLATION_ON_VOLATILE_TABLE` · [Back to contents](#contents)

- **Description:** A volatile table cannot have a LOB column.
- **Cause:** You tried to create or alter a table with a LOB column.
- **Action:** Retry this action without the LOB column specification.

**`ERR-31258`** · `0x31258231` · `qpERR_ABORT_QTC_NOT_EXISTS_COLUMN` · [Back to contents](#contents)

- **Description:** Column not found.
- **Cause:** The specified column was not found in the table.
- **Action:** Verify that the column name is correct.

**`ERR-31259`** · `0x31259286` · `qpERR_ABORT_QSV_TRIGGER_UNSUPPORTED_RESULT_SET` · [Back to contents](#contents)

- **Description:** Trigger does not support result set cursor. &lt;0%s&gt;.
- **Cause:** Trigger does not support result set cursors.
- **Action:** Do not use a result set cursor.

**`ERR-3125A`** · `0x3125a360` · `qpERR_ABORT_QSX_TABLE_MODIFIED` · [Back to contents](#contents)

- **Description:** The table structure has been modified.  &lt;0%s&gt;.
- **Cause:** The table structure has been modified.
- **Action:** Execute the query again.

**`ERR-3125B`** · `0x3125b04b` · `qpERR_ABORT_QCM_NOT_EXIST_TABLE_PARTITION` · [Back to contents](#contents)

- **Description:** The table partition does not exist. &lt;0%s&gt;.
- **Cause:** The table partition does not exist.
- **Action:** Check the table partition name.

**`ERR-3125C`** · `0x3125c04c` · `qpERR_ABORT_QCM_TOO_MANY_LIST_PARTITION_CONDITION_VALUE` · [Back to contents](#contents)

- **Description:** Too many partition condition values for the list partitioned table.
- **Cause:** There are too many partition condition values for the list partitioned table.
- **Action:** Check the total number of partition condition values.

**`ERR-3125D`** · `0x3125d099` · `qpERR_ABORT_QDB_DUPLICATE_PARTITION_NAME` · [Back to contents](#contents)

- **Description:** Duplicate partition name &lt;0%s&gt;.
- **Cause:** Duplicate partition name.
- **Action:** Verify that no duplicate partition names have been specified.

**`ERR-3125E`** · `0x3125e09a` · `qpERR_ABORT_QDB_TOO_MANY_PARTITION_CONDITION_LIST` · [Back to contents](#contents)

- **Description:** A partition condition list contains too many elements.
- **Cause:** Too many partition condition elements.
- **Action:** Verify that the number of partition condition elements is less than or equal to the number of partition key columns.

**`ERR-3125F`** · `0x3125f09b` · `qpERR_ABORT_QDB_DUPLICATE_PARTITION_KEY_COLUMN_NAME` · [Back to contents](#contents)

- **Description:** Duplicate partition key column name &lt;0%s&gt;.
- **Cause:** Duplicate partition key column name.
- **Action:** Verify that no duplicate partition key column names are specified.

**`ERR-31260`** · `0x3126009c` · `qpERR_ABORT_QDB_INVALID_PARTITION_KEY_COLUMN_TYPE` · [Back to contents](#contents)

- **Description:** Invalid partition key column type &lt;0%s&gt;.
- **Cause:** Invalid partition key column type.
- **Action:** Check the partition key column type.

**`ERR-31261`** · `0x3126109d` · `qpERR_ABORT_QDB_INVALID_PARTITION_KEY_COLUMN_NAME` · [Back to contents](#contents)

- **Description:** Invalid partition key column name &lt;0%s&gt;.
- **Cause:** A column which dose not belong to the partitioned table is used as a partition key.
- **Action:** Check the name of partition key column.

**`ERR-31262`** · `0x3126209e` · `qpERR_ABORT_QDB_MAX_PARTITION_KEY_COLUMN_COUNT` · [Back to contents](#contents)

- **Description:** Too many partition key columns.
- **Cause:** Only one partition key is allowed in a list partition.
- **Action:** Check the number of partition key columns.

**`ERR-31263`** · `0x3126309f` · `qpERR_ABORT_QDB_INVALID_DEFAULT_PARTITION_COUNT` · [Back to contents](#contents)

- **Description:** The number of default partitions must be one in a range or list partitioned table.
- **Cause:** Invalid default partition count in a range or list partitioned table.
- **Action:** Check the number of default partitions.

**`ERR-31264`** · `0x312640a0` · `qpERR_ABORT_QDB_NO_CREATE_PARTITION_IN_MEMORY_TBS` · [Back to contents](#contents)

- **Description:** Unable to create a partitioned table or partition in the memory tablespace.
- **Cause:** Unable to create a partitioned table or partition in the memory tablespace.
- **Action:** Check the specified tablespace.

**`ERR-31265`** · `0x312650a1` · `qpERR_ABORT_QDB_INVALID_PART_COND_VALUE` · [Back to contents](#contents)

- **Description:** Invalid partition key condition value : &lt;0%s&gt;.
- **Cause:** Partition key condition value is invalid.
- **Action:** Check the partition key condition value.

**`ERR-31266`** · `0x312660a2` · `qpERR_ABORT_QDB_DUPLICATE_PART_COND_VALUE` · [Back to contents](#contents)

- **Description:** Duplicate partition key condition value : &lt;0%s&gt;.
- **Cause:** Duplicate partition key condition value.
- **Action:** Check the partition key condition value.

**`ERR-31267`** · `0x312670a3` · `qpERR_ABORT_QDB_INVALID_DEFAULT_PART_COUNT_IN_HASH_PART_TABLE` · [Back to contents](#contents)

- **Description:** Hash partitioned table cannot have default partition.
- **Cause:** Invalid default partition count in hash partitioned table.
- **Action:** Check the number of default partitions.

**`ERR-31268`** · `0x312680a4` · `qpERR_ABORT_QDB_CANNOT_ALTER_TABLE_PARTITION_ON_NONE_PART_TABLE` · [Back to contents](#contents)

- **Description:** Unable to alter table partition on non-partitioned table.
- **Cause:** Unable to alter table partition on non-partitioned table.
- **Action:** Please check the table specification.

**`ERR-31269`** · `0x312690a5` · `qpERR_ABORT_QDB_INVALID_PART_TABLE_METHOD_FOR_SPLIT_PARTITION_AT` · [Back to contents](#contents)

- **Description:** Split partition AT must be used on range partitioned table.
- **Cause:** The table is not a range partitioned table.
- **Action:** Check the partitioning method.

**`ERR-3126A`** · `0x3126a0a6` · `qpERR_ABORT_QDB_INVALID_PART_TABLE_METHOD_FOR_SPLIT_PARTITION_VALUES` · [Back to contents](#contents)

- **Description:** Split partition VALUES must be used in list partitioned table.
- **Cause:** The table is not a list partitioned table.
- **Action:** Check the partitioning method.

**`ERR-3126B`** · `0x3126b0a7` · `qpERR_ABORT_QDB_TOO_MANY_SPLIT_CONDITION_VALUE` · [Back to contents](#contents)

- **Description:** Too many split condition values.
- **Cause:** The number of split condition values should be less than or equal to the number of partition key columns.
- **Action:** Check the split condition values.

**`ERR-3126C`** · `0x3126c0a8` · `qpERR_ABORT_QDB_CANNOT_SPLIT_HASH_PART_TABLE` · [Back to contents](#contents)

- **Description:** Cannot split partition in hash partitioned table.
- **Cause:** Unable to split a partition in a hash partitioned table.
- **Action:** Check the partitioning method.

**`ERR-3126D`** · `0x3126d0a9` · `qpERR_ABORT_QDB_SPLIT_CONDITION_VALUE_ON_RANGE_PARTITION` · [Back to contents](#contents)

- **Description:** Split condition value must be between PARTITION_MIN_VALUE and PARTITION_MAX_VALUE of the partition to be split.
- **Cause:** Split condition value is less than PARTITION_MIN_VALUE or more than PARTITION_MAX_VALUE.
- **Action:** Check the split condition value.

**`ERR-3126E`** · `0x3126e0aa` · `qpERR_ABORT_QDB_NOT_EXIST_SPLIT_CONDITION_VALUE_ON_LIST_PARTITION` · [Back to contents](#contents)

- **Description:** Split condition value does not exist for the partition to be split.
- **Cause:** The split condition value does not exist.
- **Action:** Check the split condition values.

**`ERR-3126F`** · `0x3126f0ab` · `qpERR_ABORT_QDB_ALREADY_EXIST_SPLIT_CONDITION_VALUE_ON_LIST_PARTITION` · [Back to contents](#contents)

- **Description:** Split condition value already exists in another partition.
- **Cause:** The split condition value already exists in another partition.
- **Action:** Check the split condition values.

**`ERR-31270`** · `0x312700ac` · `qpERR_ABORT_QDB_ALREADY_EXIST_PARTITION_NAME` · [Back to contents](#contents)

- **Description:** The partition name is already used by the partitioned table &lt;0%s&gt;.
- **Cause:** The partition name is already used by the partitioned table.
- **Action:** Check the partition name.

**`ERR-31271`** · `0x312710ad` · `qpERR_ABORT_QDB_DROP_PART_KEY` · [Back to contents](#contents)

- **Description:** Cannot drop partitioning key.
- **Cause:** Unable to drop a column that is related to the partitioning key.
- **Action:** No Action.

**`ERR-31272`** · `0x312720ae` · `qpERR_ABORT_QDB_MODIFY_MAXROWS_OF_PARTITION` · [Back to contents](#contents)

- **Description:** Cannot modify maxrows of the partitioned table.
- **Cause:** Unable to modify the maxrows value for the partitioned table.
- **Action:** No Action.

**`ERR-31273`** · `0x312730af` · `qpERR_ABORT_QDB_CANNOT_MERGE_HASH_PART_TABLE` · [Back to contents](#contents)

- **Description:** Cannot merge hash partitioned table.
- **Cause:** Unable to merge a hash partitioned table.
- **Action:** Check the partitioning method.

**`ERR-31274`** · `0x312740b0` · `qpERR_ABORT_QDB_CANNOT_MERGE_NOT_ADJ_PARTITIONS_IN_RANGE_PART_TABLE` · [Back to contents](#contents)

- **Description:** Partitions being merged are not adjacent.
- **Cause:** Nonadjacent partitions cannot be merged.
- **Action:** Check the position of the partitions being merged.

**`ERR-31275`** · `0x312750b1` · `qpERR_ABORT_QDB_CANNOT_DROP_PARTITION_ON_HASH_PART_TABLE` · [Back to contents](#contents)

- **Description:** Cannot drop partition from hash partitioned table.
- **Cause:** Unable to drop a partition from a hash partitioned table.
- **Action:** Check the partitioning method.

**`ERR-31276`** · `0x312760b2` · `qpERR_ABORT_QDB_CANNOT_DROP_THE_ONLY_PARTITION` · [Back to contents](#contents)

- **Description:** Cannot drop the only partition from a partitioned table.
- **Cause:** Cannot drop the only partition from a partitioned table.
- **Action:** Check the total partition count of the partitioned table.

**`ERR-31277`** · `0x312770b3` · `qpERR_ABORT_QDB_CANNOT_DROP_THE_DEFAULT_PARTITION` · [Back to contents](#contents)

- **Description:** Cannot drop the default partition.
- **Cause:** Cannot drop the default partition.
- **Action:** Check the partition value type.

**`ERR-31278`** · `0x312780b4` · `qpERR_ABORT_QDB_CANNOT_ADD_PARTITION_ON_NONE_HASH_PART_TABLE` · [Back to contents](#contents)

- **Description:** Cannot add a partition to a non-hash partitioned table.
- **Cause:** Unable to add a partition to a non-hash partitioned table.
- **Action:** Check the partitioning method.

**`ERR-31279`** · `0x312790b5` · `qpERR_ABORT_QDB_CANNOT_COALESCE_PARTITION_ON_NONE_HASH_PART_TABLE` · [Back to contents](#contents)

- **Description:** Cannot coalesce partitions in non-hash partitioned table.
- **Cause:** Unable to coalesce partitions in non-hash partitioned table.
- **Action:** Check the partitioning method.

**`ERR-3127A`** · `0x3127a0b6` · `qpERR_ABORT_QDB_CANNOT_COALESCE_THE_ONLY_PARTITION` · [Back to contents](#contents)

- **Description:** Cannot coalesce the only partition of a partitioned table.
- **Cause:** Cannot coalesce the only partition of a partitioned table.
- **Action:** Check the total partition count of a partitioned table.

**`ERR-3127B`** · `0x3127b0b7` · `qpERR_ABORT_QDB_TOO_LONG_PARTITION_CONDITION_VALUE` · [Back to contents](#contents)

- **Description:** The length of a partition condition value is too long.
- **Cause:** Partition condition value too long.
- **Action:** Check the length of all partition condition values.

**`ERR-3127C`** · `0x3127c0b8` · `qpERR_ABORT_DUP_SPLIT_COND_VALUE_ON_LIST_PARTITION` · [Back to contents](#contents)

- **Description:** Duplicate split condition value.
- **Cause:** Duplicate split condition value.
- **Action:** Check the split condition values for duplicates.

**`ERR-3127D`** · `0x3127d0b9` · `qpERR_ABORT_QDB_NOT_EXIST_PARTITIONED_INDEX` · [Back to contents](#contents)

- **Description:** The partitioned index was not found in the partitioned table : &lt;0%s&gt;.
- **Cause:** Partitioned index not found.
- **Action:** Check the partitioned index name.

**`ERR-3127E`** · `0x3127e0ba` · `qpERR_ABORT_QDB_DUP_PARTITIONED_INDEX_NAME` · [Back to contents](#contents)

- **Description:** Duplicate partitioned index name : &lt;0%s&gt;.
- **Cause:** Duplicate partitioned index name.
- **Action:** Check all partitioned index names for duplicates.

**`ERR-3127F`** · `0x3127f11f` · `qpERR_ABORT_QCV_NOT_PARTITIONED_TABLE` · [Back to contents](#contents)

- **Description:** Table is not partitioned : &lt;0%s&gt;.
- **Cause:** The table is not partitioned.
- **Action:** Verify that the specified table is partitioned.

**`ERR-31280`** · `0x31280138` · `qpERR_ABORT_QDD_PART_TABLE_BELONGS_TO_ANOTHER_USER` · [Back to contents](#contents)

- **Description:** Partitioned table belongs to another user.
- **Cause:** The partitioned table belongs to another user.
- **Action:** Drop the partitioned table first, and then retry this statement.

**`ERR-31281`** · `0x31281139` · `qpERR_ABORT_QDD_PART_INDEX_BELONGS_TO_ANOTHER_USER` · [Back to contents](#contents)

- **Description:** Partitioned index belongs to another user.
- **Cause:** The partitioned index belongs to another user.
- **Action:** Drop the partitioned index first, and then retry this statement.

**`ERR-31282`** · `0x3128214d` · `qpERR_ABORT_QDN_NOT_EXISTS_LOCAL_UNIQUE_KEY` · [Back to contents](#contents)

- **Description:** LOCAL UNIQUE KEY constraint not found in the table.
- **Cause:** The LOCAL UNIQUE KEY constraint was not found in the table.
- **Action:** Check the LOCAL UNIQUE KEY constraint in the meta tables.

**`ERR-31283`** · `0x3128315d` · `qpERR_ABORT_QDX_NOT_ALLOWED_PRIMARY_AND_UNIQUE_KEY_OF_NONE_PREFIXED_INDEX` · [Back to contents](#contents)

- **Description:** Unable to create a primary key or a unique key constraint in the local non-prefixed index.
- **Cause:** —
- **Action:** Do not create a primary key or a unique key constraint in the local non-prefixed index.

**`ERR-31284`** · `0x3128415e` · `qpERR_ABORT_QDX_CANNOT_SPECIFY_TBS_OF_LOCAL_PARTITIONED_INDEX` · [Back to contents](#contents)

- **Description:** cannot specify tablespace of partitioned index. &lt;0%s&gt;.
- **Cause:** The tablespace cannot be specified for a partitioned index.
- **Action:** Check the position of the tablespace.

**`ERR-31285`** · `0x3128515f` · `qpERR_ABORT_QDX_INVALID_INDEX_PARTITION_COUNT` · [Back to contents](#contents)

- **Description:** Too many index partitions.
- **Cause:** Too many index partitionsYou can create only the number of partitions less than or equal to that of the table partitions.
- **Action:** Check the number of index partitions.

**`ERR-31286`** · `0x31286160` · `qpERR_ABORT_QDX_CANNOT_CREATE_PART_INDEX_ON_NONE_PART_TABLE` · [Back to contents](#contents)

- **Description:** cannot create a partitioned index in a non-partitioned table.
- **Cause:** Partitioned indexes cannot be created on non partitioned tables.
- **Action:** Check the partitioning method of the table.

**`ERR-31287`** · `0x31287161` · `qpERR_ABORT_QDX_CANNOT_ALTER_INDEX_REBUILD_ON_NONE_PART_INDEX` · [Back to contents](#contents)

- **Description:** cannot alter the index rebuild for a non-partitioned index.
- **Cause:** The index rebuild cannot be altered for a non partitioned table.
- **Action:** Check the partitioning method of the table.

**`ERR-31288`** · `0x31288162` · `qpERR_ABORT_QDX_NOT_EXIST_INDEX_PARTITION` · [Back to contents](#contents)

- **Description:** The index partition does not exist.
- **Cause:** The index partition does not exist.
- **Action:** Check the name of the index partition.

**`ERR-31289`** · `0x31289163` · `qpERR_ABORT_QDX_CANNOT_CREATE_NONE_PART_INDEX_ON_PART_TABLE` · [Back to contents](#contents)

- **Description:** cannot create a non-partitioned index in a partitioned table.
- **Cause:** A non partitioned index cannot be created on a partitioned table.
- **Action:** Check the partitioning method of the table.

**`ERR-3128A`** · `0x3128a1a0` · `qpERR_ABORT_QMV_INVALID_PARTITION_KEY_INSERT` · [Back to contents](#contents)

- **Description:** Inserted partition key is not mapped to any partition.
- **Cause:** An attempt was made to insert a record into a Range or Composite Range object having a concatenated partition key that is beyond the concatenated partition bound list of the last partition -OR- An attempt was made to insert a record into a List object having a partition key that did not match the literal values specified for any of the partitions.
- **Action:** Do not insert the key. Alternatively, add a partition capable of accepting the key, or add values matching the key to a partition specification.

**`ERR-3128B`** · `0x3128b334` · `qpERR_ABORT_QDT_PART_TABLE_IN_DIFFERENT_TBS` · [Back to contents](#contents)

- **Description:** A partitioned table contains partitions in different tablespaces.
- **Cause:** A partitioned table contains partitions in different tablespaces.
- **Action:** Drop the partitioned table first, and then retry this statement.

**`ERR-3128C`** · `0x3128c335` · `qpERR_ABORT_QDT_PART_INDEX_IN_DIFFERENT_TBS` · [Back to contents](#contents)

- **Description:** A partitioned index contains partitions in different tablespaces.
- **Cause:** A partitioned index contains partitions in different tablespaces.
- **Action:** Drop the partitioned index first, and then retry this statement.

**`ERR-3128D`** · `0x3128d20f` · `qpERR_ABORT_QRC_ROLE_NOT_SUPPORT_SYNC` · [Back to contents](#contents)

- **Description:** Replication SYNC is not supported in this role.
- **Cause:** This role does not support SYNC.
- **Action:** Check the role of the replication.

**`ERR-3128E`** · `0x3128e210` · `qpERR_ABORT_QRC_ROLE_NOT_SUPPORT_UNIX_DOMAIN` · [Back to contents](#contents)

- **Description:** UNIX domain socket is not supported in this role.
- **Cause:** This role does not support UNIX_DOMAIN in the 'WITH' clause.
- **Action:** Check the role of the replication.

**`ERR-3128F`** · `0x3128f211` · `qpERR_ABORT_QRC_ROLE_SUPPORT_ONE_SOCKET_TYPE` · [Back to contents](#contents)

- **Description:** One socket type is supported in this role.
- **Cause:** This role supports one socket type.
- **Action:** Check the role of the replication.

**`ERR-31290`** · `0x31290212` · `qpERR_ABORT_QRC_ROLE_SUPPORT_ONE_UNIX_DOMAIN` · [Back to contents](#contents)

- **Description:** Only one UNIX domain socket is supported in this role.
- **Cause:** This role supports one UNIX domain socket.
- **Action:** Check the role of the replication.

**`ERR-31291`** · `0x3129114e` · `qpERR_ABORT_QDN_CANNOT_CREATE_LOCAL_UNIQUE_KEY_CONSTR_ON_NON_PART_TABLE` · [Back to contents](#contents)

- **Description:** Cannot create a local unique key constraint for a non-partitioned table.
- **Cause:** A local unique key constraint cannot be created on a non partitioned table.
- **Action:** Check the partitioning method of the table.

**`ERR-31292`** · `0x31292213` · `qpERR_ABORT_QRC_ROLE_NOT_SUPPORT_DEFAULT_REPL_MODE` · [Back to contents](#contents)

- **Description:** The default replication mode is not supported in this role.
- **Cause:** This role does not support the default replication mode.
- **Action:** Check the role of the replication.

**`ERR-31293`** · `0x31293214` · `qpERR_ABORT_QCI_NotPermittedUser` · [Back to contents](#contents)

- **Description:** Unauthorized user.
- **Cause:** The user does not have appropriate privileges.
- **Action:** Check the user��s privileges.

**`ERR-31294`** · `0x31294215` · `qpERR_ABORT_QCM_DNBufferOverflow` · [Back to contents](#contents)

- **Description:** The OwnerDN length has exceeded its range (overflow).
- **Cause:** OwnerDN length overflow.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31295`** · `0x31295336` · `qpERR_ABORT_QDT_ERR_INVALID_USER_DEFAULT_TEMP_TBS` · [Back to contents](#contents)

- **Description:** Invalid user default temporary tablespace ( ID : &lt;0%d&gt; ).
- **Cause:** The user default temporary tablespace is invalid.
- **Action:** Check the user default temporary tablespace.

**`ERR-31296`** · `0x312961a1` · `qpERR_ABORT_QMV_USE_ROWNUM_IN_DML` · [Back to contents](#contents)

- **Description:** ROWNUM pseudo column not supported in DML statements. &lt;0%s&gt;.
- **Cause:** The ROWNUM pseudo column is not supported in DML statements.
- **Action:** Remove the ROWNUM.

**`ERR-31297`** · `0x3129730f` · `qpERR_ABORT_QDV_ALIAS_NAME_IS_ROWNUM` · [Back to contents](#contents)

- **Description:** "ROWNUM" cannot be used as an alias name. &lt;0%s&gt;.
- **Cause:** ��ROWNUM" cannot be used as an alias name.
- **Action:** Specify another alias name.

**`ERR-31298`** · `0x312981a2` · `qpERR_ABORT_QMV_USE_ROWNUM_IN_START_WITH` · [Back to contents](#contents)

- **Description:** ROWNUM pseudo column not supported in START WITH clauses. &lt;0%s&gt;.
- **Cause:** The ROWNUM pseudo column is not supported in START WITH clauses.
- **Action:** Remove the ROWNUM.

**`ERR-31299`** · `0x312991a3` · `qpERR_ABORT_QMV_USE_ROWNUM_IN_CONNECT_BY` · [Back to contents](#contents)

- **Description:** ROWNUM pseudo column not supported in CONNECT BY clauses. &lt;0%s&gt;.
- **Cause:** The ROWNUM pseudo column is not supported in CONNECT BY clauses.
- **Action:** Remove the ROWNUM.

**`ERR-3129A`** · `0x3129a164` · `qpERR_ABORT_QDX_NON_DISK_INDEX_LOGGING_OPTION` · [Back to contents](#contents)

- **Description:** LOGGING and NOLOGGING options are only allowed for a disk B-Tree index.
- **Cause:** The LOGGING or NOLOGGING option was used for a non disk B-Tree index.
- **Action:** Create an index without using the LOGGING or NOLOGGING options.

**`ERR-3129B`** · `0x3129b025` · `qpERR_ABORT_QCP_DUPLICATE_SYNC_TABLE` · [Back to contents](#contents)

- **Description:** Duplicate table names.
- **Cause:** Duplicate table names exist.
- **Action:** Check table names for duplicates.

**`ERR-312A0`** · `0x312a0337` · `qpERR_ABORT_QDT_DUPLICATE_TBS_ATTRIBUTE` · [Back to contents](#contents)

- **Description:** Duplicate tablespace attribute.  &lt;0%s&gt;.
- **Cause:** The user tried to specify a duplicate attribute name in the list of tablespace attributes.
- **Action:** Check the list of tablespace attributes.

**`ERR-312A3`** · `0x312a3216` · `qpERR_ABORT_QRC_INVALID_HOST_IP_PORT` · [Back to contents](#contents)

- **Description:** The host IP address or port number is invalid.
- **Cause:** Invalid host IP address or port number.
- **Action:** Check the host IP address and port number.

**`ERR-312A4`** · `0x312a42d9` · `qpERR_ABORT_QSX_NOT_QUERY` · [Back to contents](#contents)

- **Description:** The target of OPEN must be a query.
- **Cause:** The program attempted to perform an OPEN cursor operation on a dynamic statement that was not a query.
- **Action:** Ensure that the OPEN cursor operation is performed on a dynamic query statement.

**`ERR-312A5`** · `0x312a5217` · `qpERR_ABORT_QRC_ALREADY_EXIST_REPL_HOST` · [Back to contents](#contents)

- **Description:** Replication hosts already exist.
- **Cause:** Replication hosts already exist.
- **Action:** Check the meta tables.

**`ERR-312A6`** · `0x312a6218` · `qpERR_ABORT_QRC_NOT_EXIST_REPL_HOST` · [Back to contents](#contents)

- **Description:** Replication hosts not found.
- **Cause:** No replication hosts were found.
- **Action:** Check the meta tables.

**`ERR-312A7`** · `0x312a70bb` · `qpERR_ABORT_QDB_DUPLICATE_TABLE_ATTRIBUTE` · [Back to contents](#contents)

- **Description:** Duplicate table attribute.  &lt;0%s&gt;.
- **Cause:** The user tried to specify a duplicate attribute name in the list of table attributes.
- **Action:** Check the list of table attributes.

**`ERR-312A8`** · `0x312a80bc` · `qpERR_ABORT_QDB_UNABLE_TO_COMPRESS_VOLATILE_TBS_LOG` · [Back to contents](#contents)

- **Description:** Log compression not supported for volatile tablespace.
- **Cause:** The user tried to compress a volatile tablespace log.
- **Action:** No action is necessary.

**`ERR-312A9`** · `0x312a9338` · `qpERR_ABORT_QDT_UNABLE_TO_COMPRESS_VOLATILE_TBS_LOG` · [Back to contents](#contents)

- **Description:** Log compression is not supported for volatile tablespaces.
- **Cause:** The user tried to compress a volatile tablespace log.
- **Action:** No action is necessary.

**`ERR-312AB`** · `0x312ab0bd` · `qpERR_ABORT_QDB_NOT_ALLOWED_PROC_IN_DEFAULT` · [Back to contents](#contents)

- **Description:** Procedure or function not allowed here. &lt;0%s&gt;.
- **Cause:** A procedure or function was specified in an inappropriate place in a statement.
- **Action:** Verify that the procedure or function name is correct and in the correct place, or remove it.

**`ERR-312AC`** · `0x312ac1a4` · `qpERR_ABORT_QMV_NOT_ALLOWED_DATABASE_OBJECTS` · [Back to contents](#contents)

- **Description:** Table, View or Sequence reference not allowed in this context. &lt;0%s&gt;.
- **Cause:** A reference to a database table, view, or sequence was found in an inappropriate context. Such references can appear only in SQL statements.
- **Action:** Remove or relocate the illegal reference.

**`ERR-312AD`** · `0x312ad36d` · `qpERR_ABORT_QDB_GEOMETRY_VIOLATION_ON_VOLATILE_TABLE` · [Back to contents](#contents)

- **Description:** A volatile table cannot have a geometry column.
- **Cause:** Volatile tables cannot have geometry columns.
- **Action:** Remove the geometry column specification.

**`ERR-312AE`** · `0x312ae36e` · `qpERR_ABORT_QCP_DUPLICATE_LOGGING_MODE` · [Back to contents](#contents)

- **Description:** Only one LOGGING or NOLOGGING clause must be specified.
- **Cause:** Duplicate logging clause.
- **Action:** Specify only one LOGGING or NOLOGGING clause.

**`ERR-312AF`** · `0x312af36f` · `qpERR_ABORT_QCP_INVALID_PARALLEL_DEGREE` · [Back to contents](#contents)

- **Description:** The value for PARALLEL DEGREE must be larger than 0 and less than 65536.
- **Cause:** Invalid parallel degree value.
- **Action:** Set PARALLEL DEGREE to a value between 0 ~65536.

**`ERR-312B0`** · `0x312b0026` · `qpERR_ABORT_QCP_DUPLICATE_REPL_OPTION` · [Back to contents](#contents)

- **Description:** Duplicate option names.
- **Cause:** Duplicate option names exist.
- **Action:** Check option names for duplicates.

**`ERR-312B1`** · `0x312b1027` · `qpERR_ABORT_QCP_NOT_SUPPORTED_REPL_OPTION` · [Back to contents](#contents)

- **Description:** Unsupported replication option name &lt;0%s&gt;.
- **Cause:** The option is currently not supported.
- **Action:** Refer to the Replication Manual for information about supported options. Select an available option.

**`ERR-312B2`** · `0x312b204d` · `qpERR_ABORT_QCM_ALREADY_SUPPORT_RECOVERY` · [Back to contents](#contents)

- **Description:** The table recovery is already supported by another replication &lt;0%s&gt;.
- **Cause:** The recovery of replication item is already supported.
- **Action:** Check the replication item.

**`ERR-312B3`** · `0x312b3219` · `qpERR_ABORT_QRC_REPL_RECOVERY_COUNT` · [Back to contents](#contents)

- **Description:** A table can recover only one replication.
- **Cause:** Table recovery already supported by another replication.
- **Action:** Check the replication recovery count.

**`ERR-312B4`** · `0x312b421a` · `qpERR_ABORT_QRC_ROLE_NOT_SUPPORT_REPL_RECOVERY` · [Back to contents](#contents)

- **Description:** Recovery option not supported in this role.
- **Cause:** This role does not support the recovery option.
- **Action:** Check the options or the role of the replication.

**`ERR-312B5`** · `0x312b521b` · `qpERR_ABORT_QRC_ALREADY_RECOVERY_SET` · [Back to contents](#contents)

- **Description:** Recovery option already set.
- **Cause:** The replication recovery option has already been set.
- **Action:** Check the replication options.

**`ERR-312B6`** · `0x312b621c` · `qpERR_ABORT_QRC_ALREADY_RECOVERY_UNSET` · [Back to contents](#contents)

- **Description:** The recovery option was already unset.
- **Cause:** The replication recovery option was already unset.
- **Action:** Check the replication options.

**`ERR-312B7`** · `0x312b721d` · `qpERR_ABORT_QRC_NOT_ALLOW_ADD_TABLE` · [Back to contents](#contents)

- **Description:** An ADD TABLE statement is not allowed in recovery support replication.
- **Cause:** An ADD TABLE statement is not allowed in a recovery support replication.
- **Action:** Check the replication options.

**`ERR-312B8`** · `0x312b821e` · `qpERR_ABORT_QRC_NOT_ALLOW_DROP_TABLE` · [Back to contents](#contents)

- **Description:** An DROP TABLE statement is not allowed in recovery support replication.
- **Cause:** A DROP TABLE statement is not allowed in recovery support replication.
- **Action:** Check the replication options.

**`ERR-312B9`** · `0x312b904e` · `qpERR_ABORT_QCM_MAXIMUM_OBJECT_NUMBER_EXCEED` · [Back to contents](#contents)

- **Description:** The number of elements &lt;0%s&gt; exceeds the maximum limit (&lt;1%ld&gt;).
- **Cause:** The specified number of elements exceeds the maximum limit.
- **Action:** Reduce the specified number of elements.

**`ERR-312BA`** · `0x312ba1a5` · `qpERR_ABORT_QMV_COLUMN_NOT_ALLOWED_HERE` · [Back to contents](#contents)

- **Description:** Column not allowed here: &lt;0%s&gt;.
- **Cause:** A column name was used in an expression in which it is not permitted, such as in the VALUES clause of an INSERT or ENQUEUE statement.
- **Action:** Check the syntax of the statement and use column names only where appropriate.

**`ERR-312BB`** · `0x312bb370` · `qpERR_ABORT_QCMLINK_NOT_INIT_REMOTE_TABLE_FUNC` · [Back to contents](#contents)

- **Description:** The database link module did not start.
- **Cause:** Failed to execute this statement because the dblink module did not start.
- **Action:** Check DBLINK_ENABLE , LINKER_PORT_NO property.

**`ERR-312BC`** · `0x312bc04f` · `qpERR_ABORT_QCM_NOT_ENOUGH_REPLICATION_OLD_ITEMS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few old item metas for replication. (&lt;0%s&gt;).
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312BD`** · `0x312bd050` · `qpERR_ABORT_QCM_TOO_MANY_REPLICATION_OLD_ITEMS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many old item metas for replication. (&lt;0%s&gt;).
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312BE`** · `0x312be051` · `qpERR_ABORT_QCM_NOT_ENOUGH_REPLICATION_OLD_COLUMNS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few old column metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;).
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312BF`** · `0x312bf052` · `qpERR_ABORT_QCM_TOO_MANY_REPLICATION_OLD_COLUMNS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many old column metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;).
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312C0`** · `0x312c0053` · `qpERR_ABORT_QCM_NOT_ENOUGH_REPLICATION_OLD_INDICES` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few old index metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;).
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312C1`** · `0x312c1054` · `qpERR_ABORT_QCM_TOO_MANY_REPLICATION_OLD_INDICES` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many old index metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;).
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312C2`** · `0x312c2055` · `qpERR_ABORT_QCM_NOT_ENOUGH_REPLICATION_OLD_INDEX_COLS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few old index column metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;, &lt;2%u&gt;).
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312C3`** · `0x312c3056` · `qpERR_ABORT_QCM_TOO_MANY_REPLICATION_OLD_INDEX_COLS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many old index column metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;, &lt;2%u&gt;).
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312C4`** · `0x312c40be` · `qpERR_ABORT_QDB_REPLICATION_DDL_DISABLED` · [Back to contents](#contents)

- **Description:** Cannot execute this DDL on a replicated table when the system property REPLICATION_DDL_ENABLE is 0.
- **Cause:** System property REPLICATION_DDL_ENABLE is 0.
- **Action:** Check the system property REPLICATION_DDL_ENABLE.

**`ERR-312C5`** · `0x312c50bf` · `qpERR_ABORT_QDB_CANNOT_DDL_WITH_RECOVERY` · [Back to contents](#contents)

- **Description:** Cannot execute this DDL with replication recovery.
- **Cause:** Replication recovery is set.
- **Action:** Check replication recovery.

**`ERR-312C6`** · `0x312c60c0` · `qpERR_ABORT_QDB_CANNOT_WRITE_REPL_INFO` · [Back to contents](#contents)

- **Description:** Cannot execute this DDL on a replicated table when the session property REPLICATION is NONE.
- **Cause:** Session property REPLICATION is set to NONE.
- **Action:** Check the session property REPLICATION.

**`ERR-312C7`** · `0x312c713a` · `qpERR_ABORT_QDD_DROP_COL_PRIMARY_KEY_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** It is forbidden to drop a primary key column from a replicated table.
- **Cause:** A primary key column cannot be dropped from a replicated table.
- **Action:** Drop the replication.

**`ERR-312C8`** · `0x312c814f` · `qpERR_ABORT_QDN_ADD_COL_FOREIGN_KEY_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** It is forbidden to add a foreign key column to a replicated table.
- **Cause:** A foreign key column cannot be added to a replicated table.
- **Action:** Drop the replication.

**`ERR-312C9`** · `0x312c9165` · `qpERR_ABORT_QDX_NON_MEMORY_INDEX_PERSISTENT_OPTION` · [Back to contents](#contents)

- **Description:** The PERSISTENT option is only allowed for a memory B-Tree index.
- **Cause:** The PERSISTENT option was used for a non memory B-Tree index.
- **Action:** Create an index without the PERSISTENT option.

**`ERR-312CA`** · `0x312ca028` · `qpERR_ABORT_QCP_INVALID_FUNCTION` · [Back to contents](#contents)

- **Description:** Functions or procedures other than TO_DATE function not allowed.
- **Cause:** Invalid function call.
- **Action:** Check the function name.

**`ERR-312CB`** · `0x312cb057` · `qpERR_ABORT_QCM_INVALID_REPL_CONDITION_MTCNAME` · [Back to contents](#contents)

- **Description:** There is an invalid operator or operand in a replication condition.
- **Cause:** The length of mtcName cannot be over 8.
- **Action:** Check the replication conditions.

**`ERR-312CC`** · `0x312cc058` · `qpERR_ABORT_QCM_INVALID_REPL_CONDITION` · [Back to contents](#contents)

- **Description:** Invalid replication condition.
- **Cause:** The condition's top node has only an argument node.
- **Action:** Check the replication conditions.

**`ERR-312CD`** · `0x312cd059` · `qpERR_ABORT_QCM_INVALID_REPL_CONDITION_DATATYPE` · [Back to contents](#contents)

- **Description:** Data type not permitted in replication condition.
- **Cause:** The data type is not permitted.
- **Action:** Check the data type of the operand for the replication condition.

**`ERR-312CE`** · `0x312ce05a` · `qpERR_ABORT_QCM_INVALID_REPL_CONDITION_OPERAND` · [Back to contents](#contents)

- **Description:** If one operand is a column, the other operand has to be a value.
- **Cause:** A pair of operands must always consist of a column and a value.
- **Action:** Check the operands for the replication condition.

**`ERR-312CF`** · `0x312cf05b` · `qpERR_ABORT_QCM_DIFF_REPL_CONDITION_OPERANDS` · [Back to contents](#contents)

- **Description:** A Pair of operands has to have the same data type.
- **Cause:** The data types of a pair of operands are different from each other.
- **Action:** Check the data types of the operands for the replication condition.

**`ERR-312D0`** · `0x312d005c` · `qpERR_ABORT_QCM_COLUMN_VALUE_MISMATCH` · [Back to contents](#contents)

- **Description:** Invalid update column list.
- **Cause:** The number of values and the number of columns in an update column list are not the same.
- **Action:** Check the update column list.

**`ERR-312D1`** · `0x312d105d` · `qpERR_ABORT_QCM_INVALID_REPL_CONDITION_VALUE` · [Back to contents](#contents)

- **Description:** Sysdate is not allowed as a replication condition value.
- **Cause:** Sysdate was specified as a replication condition value.
- **Action:** Do not use SYSDATE as a replication condition value.

**`ERR-312D2`** · `0x312d221f` · `qpERR_ABORT_QRC_REPL_MAKE_CONDITION` · [Back to contents](#contents)

- **Description:** The attempt to make replication conditions failed.
- **Cause:** The WHERE clause is invalid.
- **Action:** Check the WHERE clause.

**`ERR-312D4`** · `0x312d4371` · `qpERR_ABORT_QDB_NO_SUPP_LOGGING_ON_VOLATILE_TABLE` · [Back to contents](#contents)

- **Description:** Supplemental logging is not supported for volatile tables.
- **Cause:** The user tried to alter a volatile table in order to perform supplemental logging.
- **Action:** Ensure that the table is not a volatile table.

**`ERR-312D5`** · `0x312d5372` · `qpERR_ABORT_QDB_NO_SUPP_LOGGING_WITHOUT_PK` · [Back to contents](#contents)

- **Description:** Supplemental logging is not supported without a primary key.
- **Cause:** The user tried to perform supplemental logging without a primary key.
- **Action:** Ensure that the table has a primary key.

**`ERR-312D6`** · `0x312d60c1` · `qpERR_ABORT_QDB_ADD_COL_UNIQUE_KEY_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** It is forbidden to add a unique key column to a replicated table.
- **Cause:** A unique key column cannot be added to a replicated table.
- **Action:** Drop the replication.

**`ERR-312D7`** · `0x312d713b` · `qpERR_ABORT_QDD_DROP_COL_UNIQUE_KEY_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** It is forbidden to drop a unique key column from a replicated table.
- **Cause:** A unique key cannot be dropped from a replicated table.
- **Action:** Drop the replication.

**`ERR-312D8`** · `0x312d80c2` · `qpERR_ABORT_QDB_ADD_COL_NOT_NULL_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** It is forbidden to add a not null column to a replicated table.
- **Cause:** A NOT NULL column cannot be added to a replicated table.
- **Action:** Drop the replication.

**`ERR-312D9`** · `0x312d90c3` · `qpERR_ABORT_QDB_DROP_COL_NOT_NULL_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** It is forbidden to drop a not null column from a replicated table.
- **Cause:** A NOT NULL column cannot be dropped from a replicated table.
- **Action:** Drop the replication.

**`ERR-312DA`** · `0x312da13c` · `qpERR_ABORT_QDD_INVALID_STORAGE_OPTION_VALUE` · [Back to contents](#contents)

- **Description:** invalid &lt;0%s&gt; storage option value.
- **Cause:** Invalid STORAGE clause option value.
- **Action:** Specify a valid option value.

**`ERR-312DB`** · `0x312db0c4` · `qpERR_ABORT_QDB_DROP_COL_HAS_REPL_CONDITION` · [Back to contents](#contents)

- **Description:** It is forbidden to drop a column for which a replication condition exists.
- **Cause:** A column with a replication condition cannot be dropped.
- **Action:** Remove the replication condition.

**`ERR-312DC`** · `0x312dc232` · `qpERR_ABORT_QTC_HOST_VAR_LIMIT_EXCEED` · [Back to contents](#contents)

- **Description:** The number of host variables exceed the maximum limit (&lt;0%d&gt;).
- **Cause:** The number of host variables exceeds the maximum limit.
- **Action:** Verify the number of host variables.

**`ERR-312DD`** · `0x312dd029` · `qpERR_ABORT_QCP_INVALID_DATABASE_CHARSET` · [Back to contents](#contents)

- **Description:** A database character set must be specified.
- **Cause:** Database character set is not specified.
- **Action:** Specify a database character set.

**`ERR-312DE`** · `0x312de02a` · `qpERR_ABORT_QCP_INVALID_NATIONAL_CHARSET` · [Back to contents](#contents)

- **Description:** A national character set must be specified.
- **Cause:** A national character set is not specified.
- **Action:** Specify a national character set.

**`ERR-312DF`** · `0x312df2ff` · `qpERR_ABORT_QDP_INVALID_DB_CHAR_SET` · [Back to contents](#contents)

- **Description:** An invalid database character set was specified.
- **Cause:** UTF16 cannot be used as the database character set.
- **Action:** Ensure that the specified national character set is valid.

**`ERR-312E0`** · `0x312e0300` · `qpERR_ABORT_QDP_INVALID_NATIONAL_CHAR_SET` · [Back to contents](#contents)

- **Description:** An invalid national character set was specified [Only UTF8 and UTF16].
- **Cause:** Only UTF8 and UTF16 can be used as the national character set.
- **Action:** Ensure that the specified national character set is valid.

**`ERR-312E1`** · `0x312e1339` · `qpERR_ABORT_QDT_NON_ASCII_TBS_NAME` · [Back to contents](#contents)

- **Description:** Invalid tablespace name character set.
- **Cause:** Invalid tablespace name character set.
- **Action:** Use the ASCII character set for tablespace names.

**`ERR-312E2`** · `0x312e2220` · `qpERR_ABORT_QRC_TOO_LONG_REPL_CONDITION_VALUE` · [Back to contents](#contents)

- **Description:** Replication condition value too long.
- **Cause:** A replication condition value is too long.
- **Action:** Check the length of replication condition values.

**`ERR-312E3`** · `0x312e3233` · `qpERR_ABORT_QTC_INVALID_WINDOW_FUNCTION` · [Back to contents](#contents)

- **Description:** Window functions are not allowed here. &lt;0%s&gt;.
- **Cause:** Window functions are not allowed here.
- **Action:** Specify a valid option value.

**`ERR-312E4`** · `0x312e4234` · `qpERR_ABORT_QTC_UNSUPPORTED_FUNCTION` · [Back to contents](#contents)

- **Description:** Unsupported function in window functions. &lt;0%s&gt;.
- **Cause:** This function is not supported yet.
- **Action:** Specify a valid option value.

**`ERR-312E5`** · `0x312e536c` · `qpERR_ABORT_QDQ_NOT_FOUND_QUEUE` · [Back to contents](#contents)

- **Description:** Queue not found.
- **Cause:** The queue is not in the meta database.
- **Action:** Verify that the queue exists.

**`ERR-312E6`** · `0x312e633a` · `qpERR_ABORT_QDT_CANNOT_RENAME_SYS_TBS` · [Back to contents](#contents)

- **Description:** The system tablespace cannot be renameed.
- **Cause:** Renaming system tablespace is not allowed.
- **Action:** Check if the specified tablespace is the system tablespace.

**`ERR-312E8`** · `0x312e80c5` · `qpERR_ABORT_QDB_INVALID_INIT_TRANS` · [Back to contents](#contents)

- **Description:** The INITRANS value must be between &lt;0%d&gt; and &lt;1%d&gt;.
- **Cause:** Invalid INITRANS value.
- **Action:** Check the INITRANS value.

**`ERR-312E9`** · `0x312e90c6` · `qpERR_ABORT_QDB_INVALID_MAX_TRANS` · [Back to contents](#contents)

- **Description:** The MAXTRANS value must be between &lt;0%d&gt; and &lt;1%d&gt;.
- **Cause:** Invalid MAXTRANS value.
- **Action:** Check the MAXTRANS value.

**`ERR-312EA`** · `0x312ea0c7` · `qpERR_ABORT_QDB_MAXTRANS_LESS_INITTRANS` · [Back to contents](#contents)

- **Description:** MAXTRANS cannot be less than INITRANS.
- **Cause:** The MAXTRANS value cannot be less than the INITRANS value.
- **Action:** Check the INITRANS and MAXTRANS values.

**`ERR-312EB`** · `0x312eb321` · `qpERR_ABORT_QDB_NO_DISK_TABLE` · [Back to contents](#contents)

- **Description:** The table is not a disk table.
- **Cause:** The table is not a disk table.
- **Action:** Check the table name.

**`ERR-312EC`** · `0x312ec322` · `qpERR_ABORT_QDB_NO_DISK_INDEX` · [Back to contents](#contents)

- **Description:** The index is not a disk index.
- **Cause:** The index is not a disk index.
- **Action:** Check the index name.

**`ERR-312ED`** · `0x312ed0c8` · `qpERR_ABORT_QDB_INVALID_MODIFICATION` · [Back to contents](#contents)

- **Description:** Invalid modification of column &lt;0%s&gt;.
- **Cause:** —
- **Action:** Check modification of the column.

**`ERR-312EE`** · `0x312ee0c9` · `qpERR_ABORT_QDB_INVALID_LENGTH` · [Back to contents](#contents)

- **Description:** Invalid length for the data type &lt;0%s&gt;.
- **Cause:** The data type length was invalid.
- **Action:** Check the length of the data type.

**`ERR-312EF`** · `0x312ef0ca` · `qpERR_ABORT_QDB_INVALID_NULL_VALUE` · [Back to contents](#contents)

- **Description:** Unable to add NOT NULL constraint to the specified column because it already contains null values &lt;0%s&gt;.
- **Cause:** One or more records in the specified column has a null value.
- **Action:** Check the column specification.

**`ERR-312F0`** · `0x312f034d` · `qpERR_ABORT_TRIGGER_INVALID_TABLE_OWNER_NAME` · [Back to contents](#contents)

- **Description:** The table owner's name is required when the trigger owner's name is specified. &lt;0%s&gt;.
- **Cause:** The table owner's name was not specified but the trigger owner's name was specified.
- **Action:** Specify the table owner's name.

**`ERR-312F1`** · `0x312f1373` · `qpERR_ABORT_QDB_INVALID_PCTFREE_VALUE` · [Back to contents](#contents)

- **Description:** Invalid PCTFREE value.
- **Cause:** A PCTFREE value must be between 0 and 99.
- **Action:** Check the PCTFREE value.

**`ERR-312F2`** · `0x312f2374` · `qpERR_ABORT_QDB_INVALID_PCTUSED_VALUE` · [Back to contents](#contents)

- **Description:** Invalid PCTUSED value.
- **Cause:** A PCTUSED value must be between 0 and 99.
- **Action:** Check the PCTUSED value.

**`ERR-312F3`** · `0x312f3375` · `qpERR_ABORT_QDB_INVALID_PCTFREE_PCTUSED_VALUE` · [Back to contents](#contents)

- **Description:** the sum of PCTUSED and PCTFREE cannot exceed 100.
- **Cause:** The sum of PCTUSED and PCTFREE cannot exceed 100.
- **Action:** Check the PCTFREE and PCTUSED values.

**`ERR-312F4`** · `0x312f405e` · `qpERR_ABORT_QCM_TOO_MANY_REPLICATION_OFFLINE_DIR_PATH` · [Back to contents](#contents)

- **Description:** Internal server error. Too many offline log dir paths for replication.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312F5`** · `0x312f505f` · `qpERR_ABORT_QCM_NOT_ENOUGH_REPLICATION_OFFLINE_DIR_PATH` · [Back to contents](#contents)

- **Description:** Internal server error. Too few offline log dir paths for replication.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-312F6`** · `0x312f6060` · `qpERR_ABORT_QRC_NOT_EXIST_REPL_OFFLINE_DIR_PATH` · [Back to contents](#contents)

- **Description:** Replication offline log dir not found.
- **Cause:** No replication offline log dir path was found.
- **Action:** Check the meta tables.

**`ERR-312F7`** · `0x312f7061` · `qpERR_ABORT_QRC_ROLE_NOT_SUPPORT_REPL_OFFLINE` · [Back to contents](#contents)

- **Description:** Offline option not supported in this role.
- **Cause:** This role does not support the offline option.
- **Action:** Check the options or the role of the replication.

**`ERR-312F8`** · `0x312f8062` · `qpERR_ABORT_QCP_MAX_PATH_LENGTH_OVERFLOW` · [Back to contents](#contents)

- **Description:** The length of the path exceeds the maximum limit. &lt;0%s&gt;.
- **Cause:** The length of the path exceeds the maximum limit.
- **Action:** Refer to the SQL Reference for the maximum possible length allowed for the path. Enter a path with a valid length.

**`ERR-312F9`** · `0x312f9063` · `qpERR_ABORT_QRC_NOT_SUPPORT_REPL_OFFLINE_AND_RECOVERY` · [Back to contents](#contents)

- **Description:** Offline option is not supported with recovery option.
- **Cause:** The offline option is not supported with the recovery option.
- **Action:** Check the replication options.

**`ERR-312FA`** · `0x312fa064` · `qpERR_ABORT_QRC_ALREADY_OFFLINE_SET` · [Back to contents](#contents)

- **Description:** Offline option already set.
- **Cause:** The replication offline option was already set.
- **Action:** Check the replication options.

**`ERR-312FB`** · `0x312fb065` · `qpERR_ABORT_QRC_ALREADY_OFFLINE_UNSET` · [Back to contents](#contents)

- **Description:** Offline option already unset.
- **Cause:** The replication offline option was already unset.
- **Action:** Check the replication options.

**`ERR-312FC`** · `0x312fc0cb` · `qpERR_ABORT_QDB_COMMENT_TOO_LONG` · [Back to contents](#contents)

- **Description:** Comment string is too long.
- **Cause:** The comment string is too long. It must not exceed 4000 bytes.
- **Action:** Check the length of the comment string.

**`ERR-312FD`** · `0x312fd0cc` · `qpERR_ABORT_QDB_COMMENT_NOT_SUPPORT_SEQUENCE` · [Back to contents](#contents)

- **Description:** COMMENT ON statements are not supported for sequences.&lt;0%s&gt;.
- **Cause:** COMMENT ON statements are not supported for sequences.
- **Action:** Check the object type.

**`ERR-312FE`** · `0x312fe0cd` · `qpERR_ABORT_QDB_COMMENT_NOT_SUPPORT_PSM` · [Back to contents](#contents)

- **Description:** COMMENT ON statements are not supported for PSMs. &lt;0%s&gt;.
- **Cause:** COMMENT ON statements are not supported for PSMs.
- **Action:** Check the object type.

**`ERR-312FF`** · `0x312ff0ce` · `qpERR_ABORT_QDB_COMMENT_NOT_SUPPORT_OBJ` · [Back to contents](#contents)

- **Description:** COMMENT ON statements are not supported for this Object. &lt;0%s&gt;.
- **Cause:** COMMENT ON statements are only supported for user tables and views.
- **Action:** Check the object type.

**`ERR-31300`** · `0x3130006e` · `qpERR_ABORT_DLOPEN` · [Back to contents](#contents)

- **Description:** dlopen error: [&lt;0%s&gt;].
- **Cause:** dlopen error.
- **Action:** Check the shared library.

**`ERR-31301`** · `0x3130106f` · `qpERR_ABORT_DLSYM` · [Back to contents](#contents)

- **Description:** dlsym error.
- **Cause:** dlsym error.
- **Action:** Check the shared library.

**`ERR-31302`** · `0x31302070` · `qpERR_ABORT_DLCLOSE` · [Back to contents](#contents)

- **Description:** dlclose error: [&lt;0%s&gt;].
- **Cause:** dlclose error.
- **Action:** Check the shared library.

**`ERR-31303`** · `0x31303071` · `qpERR_ABORT_FUNC_CALL` · [Back to contents](#contents)

- **Description:** Function call error: [&lt;0%s&gt; : &lt;1%s&gt;].
- **Cause:** Function call error.
- **Action:** Check the shared library.

**`ERR-31304`** · `0x31304072` · `qpERR_ABORT_INVALID_MODULE` · [Back to contents](#contents)

- **Description:** Invalid security module.
- **Cause:** Invalid security module.
- **Action:** Check the security module.

**`ERR-31305`** · `0x31305073` · `qpERR_ABORT_FAIL_TO_VERIFY_MODULE` · [Back to contents](#contents)

- **Description:** Failed to verify security module: [&lt;0%s&gt;].
- **Cause:** Failed to verify the security module.
- **Action:** Check the security module.

**`ERR-31306`** · `0x31306074` · `qpERR_ABORT_NOT_EXIST_POLICY` · [Back to contents](#contents)

- **Description:** Policy does not exist: [&lt;0%s&gt;].
- **Cause:** The policy does not exist.
- **Action:** Check the security module.

**`ERR-31307`** · `0x31307075` · `qpERR_ABORT_INVALID_POLICY` · [Back to contents](#contents)

- **Description:** Policy is not valid: [&lt;0%s&gt;].
- **Cause:** The policy is not valid.
- **Action:** Check the security module.

**`ERR-31308`** · `0x31308076` · `qpERR_ABORT_NOT_EXIST_ECC_POLICY` · [Back to contents](#contents)

- **Description:** ECC policy does not exist: [&lt;0%s&gt;].
- **Cause:** The ECC policy does not exist.
- **Action:** Check the security module.

**`ERR-31309`** · `0x31309077` · `qpERR_ABORT_INVALID_ECC_POLICY` · [Back to contents](#contents)

- **Description:** ECC policy is not valid: [&lt;0%s&gt;].
- **Cause:** The ECC policy is not valid.
- **Action:** Check the security module.

**`ERR-3130A`** · `0x3130a236` · `qpERR_ABORT_QTC_INVALID_ENCRYPTED_COLUMN` · [Back to contents](#contents)

- **Description:** Invalid encrypted column.
- **Cause:** The column is not valid for encryption.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-3130B`** · `0x3130b237` · `qpERR_ABORT_QTC_INVALID_ENCRYPTION_DATATYPE` · [Back to contents](#contents)

- **Description:** Invalid encryption datatype.
- **Cause:** Invalid encryption datatype.
- **Action:** Check the encryption datatype.

**`ERR-3130C`** · `0x3130c238` · `qpERR_ABORT_QTC_TOO_LONG_POLICY_NAME` · [Back to contents](#contents)

- **Description:** Policy name is too long. &lt;0%s&gt;.
- **Cause:** A policy name is too long.
- **Action:** Check the length of the policy name.

**`ERR-3130D`** · `0x3130d078` · `qpERR_ABORT_FAIL_TO_OPEN_SECURITY_MODULE` · [Back to contents](#contents)

- **Description:** Failed to open security module.
- **Cause:** Failed to open the security module.
- **Action:** Check the SECURITY_MODULE property.

**`ERR-3130E`** · `0x3130e079` · `qpERR_ABORT_SECURITY_MODULE_ALREADY_STARTED` · [Back to contents](#contents)

- **Description:** Security has already been started.
- **Cause:** Security has already been started.
- **Action:** Stop SECURITY_MODULE to start again.

**`ERR-3130F`** · `0x3130f07a` · `qpERR_ABORT_MISMATCH_SECURITY_MODULE` · [Back to contents](#contents)

- **Description:** Mismatched security module [&lt;0%s&gt;], [&lt;1%s&gt;], [&lt;2%s&gt;].
- **Cause:** Mismatched security module.
- **Action:** Check the security module.

**`ERR-31310`** · `0x3131007b` · `qpERR_ABORT_EXIST_ENCRYPTED_COLUMN` · [Back to contents](#contents)

- **Description:** Encrypted column exists.
- **Cause:** An encrypted column exists.
- **Action:** Check the encrypted column.

**`ERR-31311`** · `0x3131107c` · `qpERR_ABORT_INVALID_SECURITY_MODULE_VERSION` · [Back to contents](#contents)

- **Description:** Security module version is not valid.
- **Cause:** Security module version is not valid.
- **Action:** Check the security module.

**`ERR-31312`** · `0x3131207d` · `qpERR_ABORT_POLICY_BLOCK_SIZE_TOO_BIG` · [Back to contents](#contents)

- **Description:** Policy block size is too big: [&lt;0%s&gt;].
- **Cause:** The policy block size is too big.
- **Action:** Check the security module.

**`ERR-31313`** · `0x31313221` · `qpERR_ABORT_QRC_NOT_APPLICABLE_POLICY` · [Back to contents](#contents)

- **Description:** This column policy is not compatible with replication. [&lt;0%s&gt;].
- **Cause:** This column policy is not compatible with replication.
- **Action:** Check the column policy.

**`ERR-31314`** · `0x31314246` · `qpERR_ABORT_QCU_TOO_LONG_MODULE_NAME` · [Back to contents](#contents)

- **Description:** A security module name is too long.
- **Cause:** A security module name is too long.
- **Action:** Check the length of the security module name.

**`ERR-31315`** · `0x31315247` · `qpERR_ABORT_QCU_TOO_LONG_LIBRARY_NAME` · [Back to contents](#contents)

- **Description:** A security library name is too long.
- **Cause:** A security library name is too long.
- **Action:** Check the length of the security library name.

**`ERR-31316`** · `0x313162e6` · `qpERR_ABORT_QDC_TOO_LONG_PROPERTY` · [Back to contents](#contents)

- **Description:** The length of a property name or value is too long.
- **Cause:** The length of a property name or value is too long.
- **Action:** Check the property name or value.

**`ERR-31317`** · `0x31317222` · `qpERR_ABORT_QRC_CANNOT_USE_VOLATILE_TABLE` · [Back to contents](#contents)

- **Description:** Replication not allowed on volatile tables.
- **Cause:** A volatile table cannot be replicated.
- **Action:** Verify that the table to be replicated is not a volatile table.

**`ERR-31318`** · `0x31318011` · `qpERR_ABORT_QMC_UNEXPECTED_ERROR` · [Back to contents](#contents)

- **Description:** Unexpected errors may have occurred: &lt;0%s&gt;: &lt;1%s&gt;.
- **Cause:** Unexpected errors may have occurred.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31319`** · `0x31319355` · `qpERR_ABORT_CIRCULAR_SYNONYM` · [Back to contents](#contents)

- **Description:** Circular synonym definition detected. &lt;0%s&gt;.
- **Cause:** The synonym forms a circular loop.
- **Action:** Check the synonym definition.

**`ERR-3131A`** · `0x3131a0cf` · `qpERR_ABORT_QDB_NOT_ALLOWED_ENCRYPTED_COLUMN_ACCESS` · [Back to contents](#contents)

- **Description:** Encrypted column access is not permitted due to the security module.
- **Cause:** Encrypted column access is not permitted due to the security module.
- **Action:** Check the security module.

**`ERR-3131B`** · `0x3131b356` · `qpERR_ABORT_SYNONYM_RESOLVE_OVERFLOW` · [Back to contents](#contents)

- **Description:** Over &lt;0%s&gt; consecutive synonyms cannot be resolved. &lt;1%s&gt;.
- **Cause:** A large number of consecutive synonyms cannot be resolved.
- **Action:** Check the statement.

**`ERR-3131C`** · `0x3131c129` · `qpERR_ABORT_QDS_OVERFLOW_MAXVALUE` · [Back to contents](#contents)

- **Description:** MAXVALUE is greater than internal sequence maximum value (&lt;0%s&gt;).
- **Cause:** The MAXVALUE specified for a query was greater than the maximum value allowed for the server.
- **Action:** Change the value so that it is less than the maximum and repeat the query.

**`ERR-3131D`** · `0x3131d12a` · `qpERR_ABORT_QDS_OVERFLOW_MINVALUE` · [Back to contents](#contents)

- **Description:** MINVALUE is less than internal sequence minimum value (&lt;0%s&gt;).
- **Cause:** The MINVALUE specified for a query was less than the minimum value allowed for the server.
- **Action:** Change the value so that it is greater than the minimum and repeat the query.

**`ERR-3131E`** · `0x3131e376` · `qpERR_ABORT_QDB_CANNOT_SET_NULL_DEFAULT_VALUE` · [Back to contents](#contents)

- **Description:** Unable to add PRIMARY KEY or NOT NULL constraint on a column with a NULL default value.
- **Cause:** Unable to add a NOT NULL or PRIMARY KEY constraint on a column with a NULL default value.
- **Action:** Remove the NULL default value.

**`ERR-3131F`** · `0x3131f0d0` · `qpERR_ABORT_QDB_ALREADY_EXIST_INDEX_PARTITION_NAME` · [Back to contents](#contents)

- **Description:** The index name for a new partition must differ from those of existing index partitions. &lt;0%s&gt;.
- **Cause:** Index names of new partitions must differ from existing index partition names.
- **Action:** Ensure that the new index partition name is different from the name of any existing partition (including the one being renamed) of a given table or index.

**`ERR-31320`** · `0x313200d1` · `qpERR_ABORT_QDB_INVALID_INDEX_PARTITION_NAME` · [Back to contents](#contents)

- **Description:** The specified index partition name did not match the name of an existing index partition. &lt;0%s&gt;.
- **Cause:** The specified index partition name did not match an existing index partition.
- **Action:** Ensure that the index partition name exists.

**`ERR-31321`** · `0x313210d2` · `qpERR_ABORT_QDB_DROP_MULTI_COLUMN_CONSTRAINT_EXIST` · [Back to contents](#contents)

- **Description:** It is forbidden to drop a column that has multi-column constraints.
- **Cause:** A column with multi column constraints cannot be dropped.
- **Action:** Drop all multi-column constraints related to the dropped column first, and then retry this statement.

**`ERR-31322`** · `0x313222e7` · `qpERR_ABORT_QDC_SECURITY_NOT_IN_SERVICE_PHASE` · [Back to contents](#contents)

- **Description:** A security module can be invoked only in the SERVICE phase.
- **Cause:** A security module can be invoked only in the SERVICE phase.
- **Action:** Do not use the security module in phases other than the SERVICE phase.

**`ERR-31323`** · `0x31323150` · `qpERR_ABORT_QDN_NOT_SUPPORTED_CONSTR_STATE` · [Back to contents](#contents)

- **Description:** This kind of constraint does not permit this constraint state. &lt;0%s&gt;.
- **Cause:** A constraint does not allow this constraint state.
- **Action:** Specify a constraint state that is permissible for this constraint.

**`ERR-31324`** · `0x31324223` · `qpERR_ABORT_QDB_REPLICATION_DDL_EAGER_MODE` · [Back to contents](#contents)

- **Description:** Cannot execute DDL statements on a replicated table while replication is running in eager mode.
- **Cause:** DDL statements cannot be executed on a replicated table running in eager mode.
- **Action:** Check the replication mode.

**`ERR-31325`** · `0x31325224` · `qpERR_ABORT_QRC_SELECTION_AND_EAGER` · [Back to contents](#contents)

- **Description:** The attempt to create a replication failed because conditions and eager mode were both specified.
- **Cause:** A replication object with conditions cannot run in eager mode.
- **Action:** Change the replication mode or remove the conditions.

**`ERR-31326`** · `0x31326225` · `qpERR_ABORT_QRC_NOT_SUPPORT_REPL_OFFLINE_AND_EAGER` · [Back to contents](#contents)

- **Description:** The offline option is not supported with eager mode.
- **Cause:** Simultaneous use of eager mode and the offline option is not supported.
- **Action:** Change the option or mode of the replication.

**`ERR-31327`** · `0x31327226` · `qpERR_ABORT_QRC_NOT_SUPPORT_REPLICATION_DDL` · [Back to contents](#contents)

- **Description:** This replication DDL is no longer supported.
- **Cause:** An attempt to use a deprecated DDL statement was made.
- **Action:** This DDL statement cannot be run on a replicated table.

**`ERR-31328`** · `0x31328227` · `qpERR_ABORT_QRC_NOT_SUPPORT_MAX_ROWS_AND_EAGER` · [Back to contents](#contents)

- **Description:** Replication in eager mode is not supported with the MAX ROWS table option.
- **Cause:** An attempt was made to use replication in eager mode on a table for which the MAX ROWS option was specified.
- **Action:** Check mode of the replication.

**`ERR-31339`** · `0x31339301` · `qpERR_ABORT_QDP_GRANT_NOT_SUPPORT_OBJ` · [Back to contents](#contents)

- **Description:** This object is not allowed in a GRANT statement. &lt;0%s&gt;.
- **Cause:** The GRANT statement can only be executed on user tables.
- **Action:** Check the object type.

**`ERR-3133A`** · `0x3133a0d3` · `qpERR_ABORT_QDB_INVALID_TBS_FOR_PCTFREE_PCTUSED` · [Back to contents](#contents)

- **Description:** PCTFREE and PCTUSED can only be used with disk tablespaces.
- **Cause:** PCTFREE and PCTUSED can only be used with disk tablespaces.
- **Action:** Check the tablespace type.

**`ERR-3133B`** · `0x3133b0d4` · `qpERR_ABORT_QDB_RESERVED_WORD_IN_OBJECT_NAME` · [Back to contents](#contents)

- **Description:** Invalid object name : &lt;0%s&gt;.
- **Cause:** Object names cannot start with reserved words.
- **Action:** Change the object name.

**`ERR-3133C`** · `0x3133c1a6` · `qpERR_ABORT_REACHED_MAX_SET_OP_RECURSION_DEPTH` · [Back to contents](#contents)

- **Description:** Too many consecutive set operations.
- **Cause:** The query could not be validated because there were too many consecutive set operations (union, intersect, minus, ... ).
- **Action:** Try to group set operations using parentheses.

**`ERR-3133D`** · `0x3133d228` · `qpERR_ABORT_QRC_NOT_SUPPORT_RETRY_AND_EAGER` · [Back to contents](#contents)

- **Description:** The retry option is not supported when replication is running in eager mode.
- **Cause:** The retry option is not supported in eager mode.
- **Action:** Either remove the retry option or change the replication mode.

**`ERR-31340`** · `0x31340377` · `qpERR_ABORT_QDB_CANNOT_SET_DEFAULT_VALUE_WITH_ENCRYPT` · [Back to contents](#contents)

- **Description:** An encrypted column with a default value other than NULL cannot be added.
- **Cause:** An encrypted column with a default value other than NULL cannot be added.
- **Action:** Remove the default value or set null value.

**`ERR-31341`** · `0x313411a7` · `qpERR_ABORT_MISMATCHED_VALUE_TYPE` · [Back to contents](#contents)

- **Description:** The column type and the value type are mismatched.
- **Cause:** The column type and the value type are mismatched.
- **Action:** Check the column specification.

**`ERR-31342`** · `0x313421a8` · `qpERR_ABORT_QMV_NOT_PIVOT_AGGREGATION` · [Back to contents](#contents)

- **Description:** Non-aggregate functions used in pivot operation.
- **Cause:** Something other than an aggregate function was specified in the PIVOT clause.
- **Action:** Ensure that only aggregate functions are specified in the PIVOT clause.

**`ERR-31343`** · `0x313431a9` · `qpERR_ABORT_QMV_AMBIGOUS_PIVOT_COLUMN` · [Back to contents](#contents)

- **Description:** Duplicate column names.
- **Cause:** The pivot operation resulted in multiple columns having the same name.
- **Action:** Specify aliases in the PIVOT clause to prevent the generation of duplicate column names.

**`ERR-31344`** · `0x313441aa` · `qpERR_ABORT_QMV_INVALID_PIVOT_FOR_IN_COUNT` · [Back to contents](#contents)

- **Description:** Mismatched number of PIVOT FOR elements and PIVOT IN subelements.
- **Cause:** The number of elements in the PIVOT FOR clause is not the same as the number of subelements in each element in the PIVOT IN clause.
- **Action:** Ensure that the number of PIVOT FOR elements is the same as the number of PIVOT IN subelements.

**`ERR-31345`** · `0x313451ad` · `qpERR_ABORT_QMV_CANNOT_USE_DEFAULT_IN_VIEW` · [Back to contents](#contents)

- **Description:** The view creation attempt failed because a default column value was specified.
- **Cause:** An attempt was made to specify a default column value when creating or replacing a view.
- **Action:** Do not use the DEFAULT clause in view creation statements.

**`ERR-31346`** · `0x3134634e` · `qpERR_ABORT_TRIGGER_UNSUPPORTED_INSTEAD_OF_EACH_STMT` · [Back to contents](#contents)

- **Description:** The FOR EACH STATEMENT clause is not supported for use with INSTEAD OF triggers.
- **Cause:** The FOR EACH STATEMENT clause was specified in an INSTEAD OF trigger creation statement.
- **Action:** Do not use the FOR EACH STATEMENT clause with an INSTEAD OF trigger.

**`ERR-31347`** · `0x3134734f` · `qpERR_ABORT_TRIGGER_UNSUPPORTED_INSTEAD_OF_WHEN_COND` · [Back to contents](#contents)

- **Description:** WHEN conditions are not supported for use with INSTEAD OF triggers.
- **Cause:** A WHEN condition was specified in an INSTEAD OF trigger creation statement.
- **Action:** Do not use a WHEN condition with an INSTEAD OF trigger.

**`ERR-31348`** · `0x31348350` · `qpERR_ABORT_TRIGGER_UNSUPPORTED_INSTEAD_OF_COLUMN_LIST` · [Back to contents](#contents)

- **Description:** UPDATE OF trigger events are not supported for use with INSTEAD OF triggers.
- **Cause:** An UPDATE OF trigger event was specified in an INSTEAD OF trigger creation statement.
- **Action:** Do not specify an UPDATE OF trigger event with an INSTEAD OF trigger.

**`ERR-31349`** · `0x31349351` · `qpERR_ABORT_TRIGGER_INSTEAD_OF_NOT_VIEW` · [Back to contents](#contents)

- **Description:** INSTEAD OF triggers can only be used with views.
- **Cause:** An attempt was made to define an INSTEAD OF trigger based on an object other than a view.
- **Action:** Specify a view in the ON clause of an INSTEAD OF trigger.

**`ERR-3134A`** · `0x3134a352` · `qpERR_ABORT_TRIGGER_BEFORE_AFTER_VIEW` · [Back to contents](#contents)

- **Description:** BEFORE and AFTER triggers are not supported for use with views.
- **Cause:** An attempt was made to define a BEFORE or AFTER trigger based on a view.
- **Action:** Specify a user table in the ON clause of a BEFORE or AFTER trigger.

**`ERR-3134B`** · `0x3134b1b9` · `qpERR_ABORT_QMV_NOT_SUPPORT_SUBQUERY` · [Back to contents](#contents)

- **Description:** Unsupported use of subquery in RETURNING INTO clause.
- **Cause:** A subquery was used in a RETURNING INTO clause.
- **Action:** Remove the subquery from the RETURNING INTO clause.

**`ERR-3134C`** · `0x3134c1ba` · `qpERR_ABORT_QMV_NOT_SUPPORT_LOB_COLUMN` · [Back to contents](#contents)

- **Description:** Unsupported use of LOB column in RETURNING INTO clause.
- **Cause:** One or more LOB columns were referenced in a RETURNING INTO clause.
- **Action:** Remove the LOB column(s) from the RETURNING INTO clause.

**`ERR-3134D`** · `0x3134d1bb` · `qpERR_ABORT_QMV_NOT_RETURN_ALLOWED_HOSTVAR` · [Back to contents](#contents)

- **Description:** Invalid use of host variable.
- **Cause:** One or more host variables were referenced after the RETURNING keyword.
- **Action:** Use host variables only after the INTO keyword.

**`ERR-3134E`** · `0x3134e1bc` · `qpERR_ABORT_QMV_NOT_SAME_COLUMN_RETURN_INTO` · [Back to contents](#contents)

- **Description:** Mismatched number of RETURNING expressions and host variables.
- **Cause:** The number of expressions after the RETURNING keyword did not match the number of host variables.
- **Action:** Ensure that the number of expressions after the RETURNING keyword matches the number of host variables.

**`ERR-3134F`** · `0x3134f1bd` · `qpERR_ABORT_QMV_SEQUENCE_NOT_ALLOWED` · [Back to contents](#contents)

- **Description:** Invalid use of sequence.
- **Cause:** One or more sequences were referenced in a RETURNING INTO clause.
- **Action:** Remove the sequence(s) from the RETURNING INTO clause.

**`ERR-31350`** · `0x31350287` · `qpERR_ABORT_QSV_RECORD_WRONG` · [Back to contents](#contents)

- **Description:** Wrong number of columns in record type. &lt;0%s&gt;.
- **Cause:** The record type did not contain any columns.
- **Action:** Check the record type definition.

**`ERR-31351`** · `0x31351288` · `qpERR_ABORT_QSV_ONLY_ASSOCIATIVE` · [Back to contents](#contents)

- **Description:** An associative array must be used. &lt;0%s&gt;.
- **Cause:** An associative array was expected.
- **Action:** Check the host variables in the INTO clause.

**`ERR-31352`** · `0x31352289` · `qpERR_ABORT_QSV_BULK_ASSOCIATIVE` · [Back to contents](#contents)

- **Description:** Use the BULK COLLECT INTO statement to return multiple rows. &lt;0%s&gt;.
- **Cause:** Multiple targets exist in an INTO clause.
- **Action:** Use BULK COLLECT.

**`ERR-31353`** · `0x313531ae` · `qpERR_ABORT_QMV_NOT_APPLICABLE_OPERATOR_IN_TARGET` · [Back to contents](#contents)

- **Description:** Invalid operator in SELECT list. &lt;0%s&gt;.
- **Cause:** The SELECT list contains an operator that cannot be used in the SELECT list.
- **Action:** Remove operators such as the outer join operator from the SELECT list.

**`ERR-31354`** · `0x313541af` · `qpERR_ABORT_QMV_OUTER_JOINED_TO_SUBQUERY` · [Back to contents](#contents)

- **Description:** A column cannot be outer-joined to a subquery. &lt;0%s&gt;.
- **Cause:** A column was outer-joined to a subquery.
- **Action:** Rewrite the query to avoid outer-joining a column to a subquery.

**`ERR-31355`** · `0x313551b0` · `qpERR_ABORT_QMV_NOT_ALLOWED_IN_OPERAND_OR` · [Back to contents](#contents)

- **Description:** Outer join operator not allowed in OR or IN condition. &lt;0%s&gt;.
- **Cause:** The outer join operator was used in an operand of an OR or IN condition.
- **Action:** Avoid using the outer join operator in OR and IN conditions.

**`ERR-31356`** · `0x313561b1` · `qpERR_ABORT_QMV_NOT_ALLOWED_WITH_ANSI_JOIN` · [Back to contents](#contents)

- **Description:** The outer join operator cannot be used with ANSI joins. &lt;0%s&gt;.
- **Cause:** The outer join operator was used with an ANSI join.
- **Action:** Avoid using the outer join operator with ANSI joins.

**`ERR-31357`** · `0x313571b2` · `qpERR_ABORT_QMV_TOO_MANY_REFERENCE_OUTER_JOINED_TABLE` · [Back to contents](#contents)

- **Description:** A predicate may reference only one outer-joined table. &lt;0%s&gt;.
- **Cause:** The outer join operator was used with more than one table in a predicate.
- **Action:** Use the outer join operator with only one table in a predicate.

**`ERR-31358`** · `0x313581b3` · `qpERR_ABORT_QMV_NOT_ALLOW_JOIN_OPER_WITH_NON_COLUMN` · [Back to contents](#contents)

- **Description:** The outer join operator can only be used with columns. &lt;0%s&gt;.
- **Cause:** An attempt was made to use the outer join operator with something other than a column.
- **Action:** Verify that the outer join operator is used only with columns.

**`ERR-31359`** · `0x313591b4` · `qpERR_ABORT_QMV_NOT_ALLOW_OUTER_JOIN_EACH_OTHER` · [Back to contents](#contents)

- **Description:** A table cannot be outer-joined to itself. &lt;0%s&gt;.
- **Cause:** The outer join operator was used in a WHERE clause in which a table is compared with itself.
- **Action:** Avoid using the outer join operator in a predicate in which a table is compared with itself.

**`ERR-3135A`** · `0x3135a1b5` · `qpERR_ABORT_QMV_INVALID_OPERATION_WITH_LISTS` · [Back to contents](#contents)

- **Description:** The outer join operator can't be used in a list. &lt;0%s&gt;.
- **Cause:** The outer join operator was used in a list that was compared with a list in an IN(ANY,ALL) condition.
- **Action:** When comparing a list that includes an outer join with an IN(ANY,ALL) condition, the IN(ANY,ALL) condition can contain only one member.

**`ERR-3135B`** · `0x3135b1b6` · `qpERR_ABORT_QMV_NOT_ALLOW_OUTER_JOIN_INAPPROPRIATE_TABLE` · [Back to contents](#contents)

- **Description:** Invalid table used with outer join operator in subquery. &lt;0%s&gt;.
- **Cause:** The outer join operator was used in a subquery predicate with a main query select list table.
- **Action:** Avoid using the outer join operator in a subquery predicate with a main query select list table.

**`ERR-3135C`** · `0x3135c1b7` · `qpERR_ABORT_QMV_MAYBE_OUTER_JOINED_TO_AT_MOST_ONE_OTHER_TABLE` · [Back to contents](#contents)

- **Description:** A table can be outer joined to at most one other table. &lt;0%s&gt;.
- **Cause:** A table is outer joined to more than one other table.
- **Action:** Avoid outer joining a table to more than one other table.

**`ERR-3135D`** · `0x3135d1b8` · `qpERR_ABORT_QMV_OUTER_JOIN_OPERATOR_NOT_ALLOW_NOCNF` · [Back to contents](#contents)

- **Description:** The outer join operator can only be used with CNF (Conjunctive Normal Form).
- **Cause:** The outer join operator was not used with CNF (Conjunctive Normal Form).
- **Action:** Change the NORMALFORM_MAXIMUM property to a larger value using the ALTER SESSION command.

**`ERR-3135E`** · `0x3135e0d5` · `qpERR_ABORT_QDB_INVALID_TABLE_OPTION` · [Back to contents](#contents)

- **Description:** Invalid table option &lt;0%s&gt;.
- **Cause:** A table option was missing or invalid.
- **Action:** Check the table options.

**`ERR-3135F`** · `0x3135f0d6` · `qpERR_ABORT_QDB_CANNOT_CREATE_TEMPORARY_TABLE_IN_NONVOLATILE_TBS` · [Back to contents](#contents)

- **Description:** Temporary tables cannot be created in non-volatile tablespaces.
- **Cause:** An attempt was made to create a temporary table in a tablespace other than a volatile tablespace.
- **Action:** Create the temporary table in a volatile tablespace.

**`ERR-31360`** · `0x313600d7` · `qpERR_ABORT_QDB_NOT_SUPPORTED_TEMPORARY_TABLE_FEATURE` · [Back to contents](#contents)

- **Description:** Unsupported temporary table feature.
- **Cause:** One of the table features specified in the temporary table creation statement is not supported.
- **Action:** Avoid specifying unsupported features when creating temporary tables.

**`ERR-31361`** · `0x31361151` · `qpERR_ABORT_QDN_CANNOT_CREATE_FOREIGN_KEY_ON_TEMPORARY_TABLE` · [Back to contents](#contents)

- **Description:** Cannot create a referential constraint for a temporary table.
- **Cause:** A foreign key was specified in a temporary table creation statement.
- **Action:** Do not attempt to specify a foreign key when creating a temporary table.

**`ERR-31362`** · `0x31362229` · `qpERR_ABORT_QRC_CANNOT_USE_TEMPORARY_TABLE` · [Back to contents](#contents)

- **Description:** Temporary tables cannot be replicated.
- **Cause:** An attempt was made to add a temporary table to a replication object.
- **Action:** Verify that none of the tables to be replicated are temporary tables.

**`ERR-31363`** · `0x313630d8` · `qpERR_ABORT_QDB_TEMPORARY_TABLE_DDL_DISABLE` · [Back to contents](#contents)

- **Description:** Cannot execute DDL when a temporary table is in use.
- **Cause:** The DDL could not be executed because there are one or more temporary tables based on the table.
- **Action:** Truncate all temporary tables based on the table and try again.

**`ERR-31364`** · `0x31364166` · `qpERR_ABORT_QDX_TEMPORARY_INDEX_NOT_ALLOW_TBS_NAME` · [Back to contents](#contents)

- **Description:** Cannot specify tablespace when creating a temporary table index.
- **Cause:** An attempt was made to specify a tablespace when creating a temporary table index.
- **Action:** Do not attempt to specify a tablespace when creating a temporary table index.

**`ERR-31365`** · `0x3136533b` · `qpERR_ABORT_QDT_DROP_TBS_DISABLE_BECAUSE_TEMP_TABLE` · [Back to contents](#contents)

- **Description:** Could not drop volatile tablespace.
- **Cause:** The volatile tablespace could not be dropped because it contains one or more temporary tables.
- **Action:** Truncate all temporary tables in the volatile tablespace and try again.

**`ERR-31366`** · `0x3136613d` · `qpERR_ABORT_QDD_DROP_USER_DISABLE_BECAUSE_TEMP_TABLE` · [Back to contents](#contents)

- **Description:** Could not drop user because temporary table in use.
- **Cause:** The user could not be dropped because there are one or more temporary tables based on tables in the user schema.
- **Action:** Truncate all temporary tables based on tables in the user schema and try again.

**`ERR-31367`** · `0x31367235` · `qpERR_ABORT_QTC_MISSING_ORDER_IN_WINDOW_FUNCTION` · [Back to contents](#contents)

- **Description:** An ORDER BY expression is required in the window function. &lt;0%s&gt;.
- **Cause:** A ranking function requires an ORDER BY expression in the OVER clause.
- **Action:** Specify an ORDER BY expression.

**`ERR-31368`** · `0x31368066` · `qpERR_ABORT_QCM_REUSE_COUNT` · [Back to contents](#contents)

- **Description:** The password cannot be reused.
- **Cause:** The password has been reused more than the allowable number of times.
- **Action:** Enter a new password.

**`ERR-31369`** · `0x31369067` · `qpERR_ABORT_QCM_USER_DEFINED_ERROR` · [Back to contents](#contents)

- **Description:** user defined error: &lt;0%s&gt;.
- **Cause:** A user-defined callback function returned an error.
- **Action:** Respond to the error raised by the user-defined callback function.

**`ERR-3136A`** · `0x3136a068` · `qpERR_ABORT_QCM_MESSAGE_TOO_LONG` · [Back to contents](#contents)

- **Description:** Callback function message too long.
- **Cause:** The error message returned by a callback function was too long.
- **Action:** Reduce the length of the callback function error message.

**`ERR-3136B`** · `0x3136b069` · `qpERR_ABORT_QCM_VERIFY_FUNCTION_SELECT_ERROR` · [Back to contents](#contents)

- **Description:** Invalid user-defined function 'PASSWORD_VERIFY_FUNCTION'.
- **Cause:** A user-defined function is invalid, or was not called properly.
- **Action:** Check the validity of the user-defined function and verify that it was called correctly.

**`ERR-3136C`** · `0x3136c12f` · `qpERR_ABORT_QDR_INVALID_RESOURCE_LIMIT` · [Back to contents](#contents)

- **Description:** Internal resource limit exceeded.
- **Cause:** A specified value exceeded an internal server limitation.
- **Action:** Specify a lower value.

**`ERR-3136D`** · `0x3136d130` · `qpERR_ABORT_QDR_PASSWORD_POLICY_SYSDBA` · [Back to contents](#contents)

- **Description:** Only SYS user can change password policy.
- **Cause:** Only the SYS user can change password options.
- **Action:** Log in as the SYS user and try again.

**`ERR-3136E`** · `0x3136e131` · `qpERR_ABORT_QDR_NOT_ALLOWED_LOCK` · [Back to contents](#contents)

- **Description:** Only SYS user can lock users.
- **Cause:** Only the SYS user can explicitly lock other users.
- **Action:** Log in as the SYS user and try again.

**`ERR-3136F`** · `0x3136f132` · `qpERR_ABORT_QDR_COUNT_LIMIT` · [Back to contents](#contents)

- **Description:** Internal count limit exceeded.
- **Cause:** A specified count value exceeded the internal server limitation of 1000.
- **Action:** Specify a count limit less than 1000.

**`ERR-31370`** · `0x31370259` · `qpERR_ABORT_QCI_ACCOUNT_STATUS_LOCKED` · [Back to contents](#contents)

- **Description:** The account is locked.
- **Cause:** The user has exceeded the allowed number of incorrect password attempts, or the DBA has locked the account.
- **Action:** Wait until the lock is lifted.

**`ERR-31371`** · `0x3137125a` · `qpERR_ABORT_QCI_ACCOUNT_STATUS_EXPIRED` · [Back to contents](#contents)

- **Description:** The password has expired.
- **Cause:** The user's account has expired and the password needs to be changed.
- **Action:** Change the password.

**`ERR-31372`** · `0x3137225b` · `qpERR_ABORT_QCI_INVALID_PASSWORD_ERROR` · [Back to contents](#contents)

- **Description:** Invalid password.
- **Cause:** The password is incorrect.
- **Action:** Enter the correct password for the user.

**`ERR-31373`** · `0x3137306a` · `qpERR_ABORT_QCM_NOT_EXIST_MVIEW` · [Back to contents](#contents)

- **Description:** Materialized view not found.
- **Cause:** The materialized view is not in the meta database.
- **Action:** Verify that you have entered a valid materialized view name and that the materialized view exists in the database.

**`ERR-31374`** · `0x3137413e` · `qpERR_ABORT_QDD_NOT_EXIST_MVIEW` · [Back to contents](#contents)

- **Description:** Materialized view not found : &lt;0%s&gt;.
- **Cause:** The name of the specified materialized view was not found in the database.
- **Action:** Verify that the materialized view exists in the database. Verify that the name of the materialized view was entered correctly.

**`ERR-31375`** · `0x313751be` · `qpERR_ABORT_QMV_NO_GRANT_DML_PRIV_OF_MVIEW_TABLE` · [Back to contents](#contents)

- **Description:** Cannot perform INSERT, DELETE, or UPDATE on materialized views.
- **Cause:** An attempt was made to execute an INSERT, DELETE, or UPDATE statement on a materialized view.
- **Action:** Check the name and type of the table on which to execute the statement.

**`ERR-31376`** · `0x313762ef` · `qpERR_ABORT_QDM_NOT_SUPPORTED_REFRESH_OPTION` · [Back to contents](#contents)

- **Description:** Refresh option not supported.
- **Cause:** The refresh option is not supported.
- **Action:** Check the SQL statement.

**`ERR-31377`** · `0x313772f0` · `qpERR_ABORT_QDM_RENAME_NOT_SUPPORT_MVIEW` · [Back to contents](#contents)

- **Description:** Cannot rename materialized views.
- **Cause:** An attempt was made to rename a materialized view.
- **Action:** Check the name and type of the table to be renamed.

**`ERR-31378`** · `0x313781bf` · `qpERR_ABORT_QMV_CONNECT_BY_NOT_ALLOW_NOCNF` · [Back to contents](#contents)

- **Description:** The CONNECT BY clause can only be used with CNF (Conjunctive Normal Form).
- **Cause:** The connect by clause was not used with CNF (Conjunctive Normal Form).
- **Action:** Change the NORMALFORM_MAXIMUM property to a larger value using the ALTER SESSION command.

**`ERR-31379`** · `0x313791c0` · `qpERR_ABORT_QMV_USE_ISLEAF_IN_START_WITH` · [Back to contents](#contents)

- **Description:** CONNECT_BY_ISLEAF pseudocolumn not supported in START WITH clauses &lt;0%s&gt;.
- **Cause:** An attempt was made to use the CONNECT_BY_ISLEAF pseudocolumn in a START WITH clause.
- **Action:** Remove the CONNECT_BY_ISLEAF pseudocolumn from the START WITH clause.

**`ERR-3137A`** · `0x3137a1c1` · `qpERR_ABORT_QMV_USE_ISLEAF_IN_CONNECT_BY` · [Back to contents](#contents)

- **Description:** CONNECT_BY_ISLEAF pseudocolumn not supported in CONNECT BY clauses &lt;0%s&gt;.
- **Cause:** An attempt was made to use the CONNECT_BY_ISLEAF pseudocolumn within a CONNECT BY clause.
- **Action:** Remove the CONNECT_BY_ISLEAF pseudocolumn from the CONNECT BY clause.

**`ERR-3137B`** · `0x3137b1c2` · `qpERR_ABORT_QMV_ISLEAF_NEED_CONNECT_BY` · [Back to contents](#contents)

- **Description:** CONNECT_BY_ISLEAF pseudocolumn used without CONNECT BY clauses.
- **Cause:** An attempt was made to use the CONNECT_BY_ISLEAF pseudocolumn without a CONNECT BY clause.
- **Action:** Use a CONNECT BY clause or remove the CONNECT_BY_ISLEAF pseudocolumn.

**`ERR-3137C`** · `0x3137c1c3` · `qpERR_ABORT_QMV_CONNECT_BY_ROOT_NEED_CONNECT_BY` · [Back to contents](#contents)

- **Description:** CONNECT_BY_ROOT used without CONNECT BY clause.
- **Cause:** An attempt was made to use the CONNECT_BY_ROOT operator without a CONNECT BY clause.
- **Action:** Use a CONNECT BY clause or remove the CONNECT_BY_ROOT operator.

**`ERR-3137D`** · `0x3137d1c4` · `qpERR_ABORT_QMV_NOT_ALLOW_CONNECT_BY_ROOT` · [Back to contents](#contents)

- **Description:** CONNECT_BY_ROOT not supported in START WITH or CONNECT BY clause.
- **Cause:** The CONNECT_BY_ROOT operator was used in a START WITH or CONNECT BY clause.
- **Action:** Remove the CONNECT_BY_ROOT operator from the START WITH or CONNECT BY clause.

**`ERR-3137E`** · `0x3137e1c5` · `qpERR_ABORT_QMV_NOT_ALLOW_SYS_CONNECT_BY_PATH` · [Back to contents](#contents)

- **Description:** SYS_CONNECT_BY_PATH not supported in START WITH or CONNECT BY clause.
- **Cause:** The SYS_CONNECT_BY_PATH function was used in a START WITH or CONNECT BY clause.
- **Action:** Remove the SYS_CONNECT_BY_PATH function from the START WITH or CONNECT BY clause.

**`ERR-3137F`** · `0x3137f1c6` · `qpERR_ABORT_QMV_SYS_CONNECT_BY_PATH_NEED_CONNECT_BY` · [Back to contents](#contents)

- **Description:** SYS_CONNECT_BY_PATH used without CONNECT BY clauses.
- **Cause:** An attempt was made to use the SYS_CONNECT_BY_PATH function without a CONNECT BY clause.
- **Action:** Use a CONNECT BY clause or remove the SYS_CONNECT_BY_PATH function.

**`ERR-31380`** · `0x313801c7` · `qpERR_ABORT_UNSUPPORTED_PSEUDO_COLUMN_IN_ORDER_SIBLINGS_BY` · [Back to contents](#contents)

- **Description:** Unsupported use of pseudocolumn in ORDER SIBLINGS BY clause &lt;0%s&gt;.
- **Cause:** An unsupported pseudocolumn was specified in an ORDER SIBLINGS BY clause.
- **Action:** Specify only table column names in the ORDER SIBLINGS BY clause.

**`ERR-31381`** · `0x313811c8` · `qpERR_ABORT_QMV_NOT_ALLOW_ORDER_SIBLINGS_BY` · [Back to contents](#contents)

- **Description:** ORDER SIBLINGS BY clause not allowed here.
- **Cause:** An attempt was made to use the ORDER SIBLINGS BY clause in an unsupported manner.
- **Action:** Remove the ORDER SIBLINGS BY clause from the query.

**`ERR-31382`** · `0x313821c9` · `qpERR_ABORT_QMV_NOT_ALLOW_PRIOR_LOB` · [Back to contents](#contents)

- **Description:** PRIOR not supported with LOB type columns.
- **Cause:** A LOB type column was specified after the PRIOR operator.
- **Action:** Specify a non-LOB type column after the PRIOR operator.

**`ERR-31383`** · `0x3138322a` · `qpERR_ABORT_QRC_NOT_SUPPORT_AT_SN_CLAUSE` · [Back to contents](#contents)

- **Description:** Replication cannot start from a specific SN unless it is used with the Log Analyzer.
- **Cause:** The AT SN clause was specified, but the role of the replication object is not "Log Analyzer".
- **Action:** Either specify the FOR ANALYSIS clause in the CREATE REPLICATION statement, or do not use the AT SN clause in the ALTER REPLICATION statement.

**`ERR-31384`** · `0x313841ca` · `qpERR_ABORT_QMV_CANNOT_SELECT_PROWID` · [Back to contents](#contents)

- **Description:** Cannot select _PROWID from a view or multiple tables. &lt;0%s&gt;.
- **Cause:** Cannot select _PROWID from a view or multiple tables.
- **Action:** Use a single table in FROM clause.

**`ERR-31385`** · `0x313851cb` · `qpERR_ABORT_QMV_PROWID_NOT_SUPPORTED` · [Back to contents](#contents)

- **Description:** _PROWID is not supported.
- **Cause:** PROWID is not supported.
- **Action:** Do not use _PROWID.

**`ERR-31386`** · `0x313862da` · `qpERR_ABORT_QSX_PSM_INSIDE_QUERY` · [Back to contents](#contents)

- **Description:** Cannot perform a DML, commit, or rollback inside a query.
- **Cause:** The program attempted to perform a DML, commit, or rollback inside a query.
- **Action:** Do not use a DML, COMMIT, or ROLLBACK statement inside a query.

**`ERR-31387`** · `0x313871cc` · `qpERR_ABORT_QMV_MERGE_REFERENCED_COLUMNS_CANNOT_BE_UPDATED` · [Back to contents](#contents)

- **Description:** Cannot update columns in the ON Clause. &lt;0%s&gt;.
- **Cause:** An attempt was made to update one or more columns referenced in the ON Clause of a MERGE statement.
- **Action:** Remove the columns referenced in the ON Clause from the update column list.

**`ERR-31388`** · `0x3138802b` · `qpERR_ABORT_QCP_COLUMN_CHECK_CONSTRAINT_REFERENCE_OTHER_COLUMN` · [Back to contents](#contents)

- **Description:** A column check constraint cannot reference other columns.
- **Cause:** A column check constraint references other columns.
- **Action:** Check and revise the column check constraint.

**`ERR-31389`** · `0x3138902c` · `qpERR_ABORT_QCP_SET_USER_NAME_OR_TABLE_NAME_TO_CONSTRAINT_COLUMN` · [Back to contents](#contents)

- **Description:** Cannot specify user name or table name in column constraint &lt;0%s&gt;.
- **Cause:** A user name or table name was specified in a column constraint definition.
- **Action:** Remove the user name or table name from the column constraint definition.

**`ERR-3138A`** · `0x3138a0d9` · `qpERR_ABORT_QDB_ADD_COL_CHECK_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** It is forbidden to add a column having check constraint to a replicated table.
- **Cause:** A column with a check constraint cannot be added to a replicated table.
- **Action:** Drop the replication.

**`ERR-3138B`** · `0x3138b0da` · `qpERR_ABORT_QDB_DROP_COL_CHECK_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** It is forbidden to drop a column having check constraint from a replicated table.
- **Cause:** A column with a check constraint cannot be dropped from a replicated table.
- **Action:** Drop the replication.

**`ERR-3138C`** · `0x3138c0db` · `qpERR_ABORT_QDB_USE_SEQUENCE_IN_CHECK_CONSTRAINT` · [Back to contents](#contents)

- **Description:** A sequence cannot be used as a CHECK constraint in a CREATE or ALTER TABLE statement. &lt;0%s&gt;.
- **Cause:** A sequence cannot be used as a CHECK constraint in a CREATE or ALTER TABLE statement.
- **Action:** Remove the sequences.

**`ERR-3138D`** · `0x3138d0dc` · `qpERR_ABORT_QDB_USE_VARIABLE_IN_CHECK_CONSTRAINT` · [Back to contents](#contents)

- **Description:** A variable cannot be used as a CHECK constraint in a CREATE or ALTER TABLE statement. &lt;0%s&gt;.
- **Cause:** A variable cannot be used as a CHECK constraint in a CREATE or ALTER TABLE statement.
- **Action:** Remove the variables.

**`ERR-3138E`** · `0x3138e0dd` · `qpERR_ABORT_QDB_NOT_ALLOWED_CHECK_CONSTRAINT` · [Back to contents](#contents)

- **Description:** A check constraint is not allowed here. &lt;0%s&gt;.
- **Cause:** A check constraint cannot be used here.
- **Action:** Remove the check constraints.

**`ERR-3138F`** · `0x3138f0de` · `qpERR_ABORT_QDB_NOT_ALLOWED_COLUMN_HAVING_CHECK_CONSTRAINT` · [Back to contents](#contents)

- **Description:** A column having check constraint is not allowed here. &lt;0%s&gt;.
- **Cause:** A column with a check constraint cannot be used here.
- **Action:** Remove the check constraints.

**`ERR-31390`** · `0x31390152` · `qpERR_ABORT_QDN_NOT_SUPPORT_LOB_COLUMN_IN_CHECK_CONSTRAINT` · [Back to contents](#contents)

- **Description:** Unsupported use of LOB column in a CHECK constraint &lt;0%s&gt;.
- **Cause:** One or more LOB columns were referenced in a CHECK constraint.
- **Action:** Remove the LOB column(s) from the CHECK constraint.

**`ERR-31391`** · `0x31391153` · `qpERR_ABORT_QDN_INVALID_CHECK_CONSTRAINT_EXPRESSION` · [Back to contents](#contents)

- **Description:** Invalid check constraint &lt;0%s&gt; expression.
- **Cause:** The check constraint expression is incorrect.
- **Action:** Check the check constraint expression.

**`ERR-31392`** · `0x31392154` · `qpERR_ABORT_QDN_VIOLATE_CHECK_CONSTRAINT` · [Back to contents](#contents)

- **Description:** Check constraint &lt;0%s&gt; violated.
- **Cause:** Some rows do not conform to the check constraint's requirements.
- **Action:** Check all rows that are related to the check constraint.

**`ERR-31393`** · `0x313931cd` · `qpERR_ABORT_QMV_NEED_GROUP_BY` · [Back to contents](#contents)

- **Description:** GROUPING function used without GROUP BY ROLLUP or GROUP BY CUBE or GROUP BY GROUPING SETS clause.
- **Cause:** An attempt was made to use the GROUPING function without the GROUP BY ROLLUP or GROUP BY CUBE or GROUP BY GROUPING SETS clause.
- **Action:** Add the GROUP BY ROLLUP or GROUP BY CUBE or GROUP BY GROUPING SETS or remove the GROUPING function clause from the statement.

**`ERR-31394`** · `0x313941ce` · `qpERR_ABORT_QMV_NOT_SUPPORT_COMPLICATE_GROUP_EXT` · [Back to contents](#contents)

- **Description:** GROUP BY ROLLUP or GROUP BY CUBE or GROUP BY GROUPING SETS clause used multiple times.
- **Cause:** An attempt was made to use the GROUP BY ROLLUP and/or GROUP BY CUBE and/or GROUP BY GROUPING SETS clause more than once.
- **Action:** Use the GROUP BY ROLLUP and/or GROUP BY CUBE and/or GROUP BY GROUPING SETS clause only once.

**`ERR-31395`** · `0x313951cf` · `qpERR_ABORT_QMV_NOT_SUPPORT_GROUPING_SETS` · [Back to contents](#contents)

- **Description:** GROUPING SETS expression not supported.
- **Cause:** An attempt was made to use the GROUPING SETS expression.
- **Action:** Remove the GROUPING SETS expression from the statement.

**`ERR-31396`** · `0x313961d0` · `qpERR_ABORT_QMV_MAX_CUBE_COUNT` · [Back to contents](#contents)

- **Description:** Too many expressions used in CUBE expression.
- **Cause:** Too many expressions or columns were specified in the CUBE expression.
- **Action:** Use a maximum of 15 expressions in the CUBE expression.

**`ERR-31397`** · `0x313971d1` · `qpERR_ABORT_QMV_NOT_APPLICABLE_TYPE_IN_RETURN` · [Back to contents](#contents)

- **Description:** Inapplicable data type in the RETURNING expression &lt;0%s&gt;.
- **Cause:** Inapplicable data type in the RETURNING expression.
- **Action:** Remove the column from the RETURNING expression.

**`ERR-31398`** · `0x31398167` · `qpERR_ABORT_QDX_CANNOT_SPECIFY_INDEX_PARTITION` · [Back to contents](#contents)

- **Description:** Cannot specify local index partition for non-partitioned index.
- **Cause:** Cannot specify a local index partition for non-partitioned index.
- **Action:** Remove the local index partition reference.

**`ERR-31399`** · `0x313990df` · `qpERR_ABORT_QDB_INVALID_DEFAULT_EXPRESSION` · [Back to contents](#contents)

- **Description:** Invalid default expression : &lt;0%s&gt;.
- **Cause:** The default expression is incorrect.
- **Action:** Check the default expression.

**`ERR-3139A`** · `0x3139a02d` · `qpERR_ABORT_QCP_CANNOT_SPECIFY_USER_NAME_OR_TABLE_NAME` · [Back to contents](#contents)

- **Description:** Cannot specify user name or table name in function-based index column &lt;0%s&gt;.
- **Cause:** A user name or table name was specified in the function-based index column definition.
- **Action:** Remove the user name or table name from the function-based index column definition.

**`ERR-3139B`** · `0x3139b168` · `qpERR_ABORT_QDX_NOT_SUPPORT_LOB_COLUMN` · [Back to contents](#contents)

- **Description:** LOB column is not supported for a function-based index. &lt;0%s&gt;.
- **Cause:** LOB columns are not supported for a function-based index.
- **Action:** Remove any LOB column expression.

**`ERR-3139C`** · `0x3139c169` · `qpERR_ABORT_QDX_NOT_SUPPORT_ENCRYPTED_COLUMN` · [Back to contents](#contents)

- **Description:** Encrypted column is not supported for a function-based index. &lt;0%s&gt;.
- **Cause:** Encrypted columns are not supported for a function-based index.
- **Action:** Remove any encrypted column expression.

**`ERR-3139D`** · `0x3139d0e0` · `qpERR_ABORT_QDB_CANNOT_USE_HIDDEN_COLUMN` · [Back to contents](#contents)

- **Description:** Cannot use columns generated by a function-based index &lt;0%s&gt;.
- **Cause:** Cannot use columns generated by a function-based index.
- **Action:** Remove the columns.

**`ERR-3139E`** · `0x3139e0e1` · `qpERR_ABORT_QDB_CANNOT_ALTER_HIDDEN_COLUMN` · [Back to contents](#contents)

- **Description:** Cannot alter hidden columns &lt;0%s&gt;.
- **Cause:** Cannot alter hidden columns.
- **Action:** Check the column type.

**`ERR-3139F`** · `0x3139f02e` · `qpERR_ABORT_QCP_REQUIRE_OWNER_NAME_IN_DEFAULT_EXPR` · [Back to contents](#contents)

- **Description:** Name of stored function owner is required in function-based index definition. &lt;0%s&gt;.
- **Cause:** The name of the stored function's owner is required in function-based index definition.
- **Action:** Specify the name of the stored function's owner in the function-based index definition.

**`ERR-313A0`** · `0x313a002f` · `qpERR_ABORT_QCP_REQUIRE_OWNER_NAME_IN_CHECK_EXPR` · [Back to contents](#contents)

- **Description:** Name of stored function owner is required in check constraint expression. &lt;0%s&gt;.
- **Cause:** The name of the stored function's owner is required in check constraint expression.
- **Action:** Specify the name of the stored function's owner in the check constraint expression.

**`ERR-313A1`** · `0x313a11d2` · `qpERR_ABORT_QMV_WINDOW_INVALID_AGGREGATION` · [Back to contents](#contents)

- **Description:** Invalid window aggregation group for window frame.
- **Cause:** The window aggregation group specified in the window frame is invalid.
- **Action:** Use a valid window aggregation group in the window frame.

**`ERR-313A2`** · `0x313a21d3` · `qpERR_ABORT_QMV_NOT_WINDOW_CLAUSE_FUNC` · [Back to contents](#contents)

- **Description:** Not supported aggregation function for window frame &lt;0%s&gt;.
- **Cause:** The aggregation function specified does not support window frames.
- **Action:** Choose the right function for window frames.

**`ERR-313A3`** · `0x313a3239` · `qpERR_ABORT_QTC_MISSING_OVER_IN_WINDOW_FUNCTION` · [Back to contents](#contents)

- **Description:** OVER clause required for this function. &lt;0%s&gt;.
- **Cause:** The windowing function requires the OVER clause.
- **Action:** Add the proper OVER clause for the windowing function.

**`ERR-313A4`** · `0x313a41d4` · `qpERR_ABORT_QMV_NOT_KEY_PRESERVED_TABLE` · [Back to contents](#contents)

- **Description:** Cannot modify a column for a non key-preserved table.
- **Cause:** Only key-preserved tables allow INSERT, UPDATE and DELETTE operations.
- **Action:** Please alter the base table to key-preserved table.

**`ERR-313A5`** · `0x313a51d5` · `qpERR_ABORT_QMV_NOT_ONE_BASE_TABLE` · [Back to contents](#contents)

- **Description:** Cannot modify multiple tables through a join view.
- **Cause:** UPDATE, DELETE, INSERT operations on a join view is allowed only if there is one base table.
- **Action:** Check if the target of the UPDATE, DELETE or INSERT operation is a table.

**`ERR-313A6`** · `0x313a61d6` · `qpERR_ABORT_QMV_TABLE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Table not found.
- **Cause:** Cannot find the table for UPDATE, DELETE, or INSERT operations.
- **Action:** Check the base table before UPDATE, DELETE or INSERT operations.

**`ERR-313A7`** · `0x313a728a` · `qpERR_ABORT_QSV_NOT_EXIST_LIBRARY_SQLTEXT` · [Back to contents](#contents)

- **Description:** Library not found : &lt;0%s&gt;.
- **Cause:** The specified library was not found in the database.
- **Action:** Verify that the library exists.

**`ERR-313A8`** · `0x313a828b` · `qpERR_ABORT_QSV_FORMAL_PARAMETER_MISSING` · [Back to contents](#contents)

- **Description:** Formal parameter missing in the parameters : &lt;0%s&gt;.
- **Cause:** Formal parameter missing in the parameters.
- **Action:** Provide a matching parameter in the parameters clause for every formal parameter.

**`ERR-313A9`** · `0x313a928c` · `qpERR_ABORT_QSV_MULTIPLE_DECLARATIONS` · [Back to contents](#contents)

- **Description:** Multiple declarations in foreign function formal parameter list : &lt;0%s&gt;.
- **Cause:** Multiple declarations in foreign function formal parameter list.
- **Action:** Remove the duplicate parameter from the foreign function formal parameter list.

**`ERR-313AA`** · `0x313aa28d` · `qpERR_ABORT_QSV_EXTERNAL_PARAMETER_NAME_NOT_FOUND` · [Back to contents](#contents)

- **Description:** External parameter name not found in formal parameter list : &lt;0%s&gt;.
- **Cause:** Failed to find the external parameter name in the formal parameter list.
- **Action:** Provide a parameter in the parameters clause that matches one of the formal parameters.

**`ERR-313AB`** · `0x313ab28e` · `qpERR_ABORT_QSV_INCORRECT_USAGE_OF_XXX` · [Back to contents](#contents)

- **Description:** Incorrect Usage of &lt;0%s&gt; in parameters clause : &lt;1%s&gt;.
- **Cause:** Incorrect usage of RETURN in parameters clause.
- **Action:** Refer to the C/C++ External Procedure Manual for the formal parameters available for specifying a property. Use a valid formal parameter.

**`ERR-313AC`** · `0x313ac28f` · `qpERR_ABORT_QSV_RETURN_MUST_BE_IN_THE_LAST` · [Back to contents](#contents)

- **Description:** RETURN, for actual function return, must be last in the parameters clause: &lt;0%s&gt;.
- **Cause:** RETURN, for actual function return, must be last in the parameters clause.
- **Action:** Place RETURN at the end of the parameters clause.

**`ERR-313AD`** · `0x313ad290` · `qpERR_ABORT_QSV_PSM_ROW_SIZE_EXCEED_LIMIT` · [Back to contents](#contents)

- **Description:** The row size in the stored procedure or function exceeds the maximum limit. ( requested size : &lt;0%ld&gt;, max size : &lt;1%ld&gt; ).
- **Cause:** The row size is too big to process in the stored procedure or function.
- **Action:** Reduce the number of columns to process.

**`ERR-313AE`** · `0x313ae1d7` · `qpERR_ABORT_QMV_NOT_DML_READ_ONLY_VIEW` · [Back to contents](#contents)

- **Description:** Cannot perform a DML operation on a read-only view.
- **Cause:** If the view was created with the read-only option, then any DML operation cannot be performed on it.
- **Action:** Alter the read option of the view with the ALTER VIEW statement.

**`ERR-313AF`** · `0x313af248` · `qpERR_ABORT_QCU_INVALID_FEATURE_ENABLE_VALUE` · [Back to contents](#contents)

- **Description:** Invalid value for OPTIMIZER_FEATURE_ENABLE property.
- **Cause:** The specified value for OPTIMIZER_FEATURE_ENABLE property is invalid.
- **Action:** Check for appropriate values for OPTIMIZER_FEATURE_ENABLE property.Refer to the General Reference Manual for information about supported options. Select an available option.

**`ERR-313B0`** · `0x313b0203` · `qpERR_ABORT_QMR_NO_CALLBACK` · [Back to contents](#contents)

- **Description:** No callback for remote table is registered.
- **Cause:** No callback for the remote table is registered.
- **Action:** Verify that the database link is enabled.

**`ERR-313B1`** · `0x313b1204` · `qpERR_ABORT_QMR_NO_DATABASE_LINK_NAME` · [Back to contents](#contents)

- **Description:** Database link name is NULL.
- **Cause:** Database link name is NULL.
- **Action:** Verify that the database link name is not null.

**`ERR-313B2`** · `0x313b22e8` · `qpERR_ABORT_QDC_AUDIT_ALREADY_STARTED` · [Back to contents](#contents)

- **Description:** Audit has already started.
- **Cause:** Audit has already started.
- **Action:** Stop auditing and try to start again.

**`ERR-313B3`** · `0x313b32e9` · `qpERR_ABORT_QDC_AUDIT_NO_AUDIT_CONDITION_EXISTS` · [Back to contents](#contents)

- **Description:** No audit condition exists.
- **Cause:** There is no audit condition.
- **Action:** Check the audit conditions.

**`ERR-313B4`** · `0x313b42ea` · `qpERR_ABORT_QDC_AUDIT_NO_AUDIT_CONDITION_EXISTS_ON_THE_OBJ` · [Back to contents](#contents)

- **Description:** NO audit condition exists on &lt;0%s&gt;.
- **Cause:** There is no audit condition on the object.
- **Action:** Check the audit conditions on the object.

**`ERR-313B5`** · `0x313b52eb` · `qpERR_ABORT_QDC_AUDIT_NOT_STARTED` · [Back to contents](#contents)

- **Description:** Audit is not running.
- **Cause:** Auditing has not been started.
- **Action:** Start auditing first.

**`ERR-313B6`** · `0x313b60e2` · `qpERR_ABORT_QDB_COMPRESSION_NOT_SUPPORTED_DATATYPE` · [Back to contents](#contents)

- **Description:** Unsupported data type on compression column. &lt;0%s&gt;.
- **Cause:** Dictionary based compression columns do not support some types.
- **Action:** Check the column type.

**`ERR-313B7`** · `0x313b70e3` · `qpERR_ABORT_QDB_COMPRESSION_NOT_SUPPORTED_TABLESPACE` · [Back to contents](#contents)

- **Description:** Unsupported tablespace type on compression column.
- **Cause:** Dictionary based compression columns support only memory tablespaces.
- **Action:** Check the tablespace type.

**`ERR-313B8`** · `0x313b80e4` · `qpERR_ABORT_QDB_CANNOT_DDL_DML_DICTIONARY_TABLE` · [Back to contents](#contents)

- **Description:** Cannot execute DDL/DML on dictionary table.
- **Cause:** DDL/DML cannot be executed on a dictionary table.
- **Action:** Check the specified table.

**`ERR-313B9`** · `0x313b90e5` · `qpERR_ABORT_QDB_CANNOT_CREATE_COMPRESSION_COLUMN_REPLICATION` · [Back to contents](#contents)

- **Description:** Cannot create compression column on the replicated table &lt;0%s&gt;.
- **Cause:** Compression columns do not support replication.
- **Action:** Drop the compression column.

**`ERR-313BA`** · `0x313ba0e6` · `qpERR_ABORT_QDB_CANNOT_ALTER_COMPRESSION_COLUMN` · [Back to contents](#contents)

- **Description:** Cannot alter compression column &lt;0%s&gt;.
- **Cause:** Cannot alter compression columns.
- **Action:** Check the column type.

**`ERR-313BB`** · `0x313bb291` · `qpERR_ABORT_QSV_PROC_USED_BY_CONSTRAINT` · [Back to contents](#contents)

- **Description:** The procedure or function is used by constraint.
- **Cause:** A constraint is using the procedure or function.
- **Action:** Drop a constraint that is using the procedure or function.

**`ERR-313BC`** · `0x313bc292` · `qpERR_ABORT_QSV_PROC_USED_BY_INDEX` · [Back to contents](#contents)

- **Description:** The procedure or function is used by index.
- **Cause:** An index is using the procedure or function.
- **Action:** Drop the index that is using the procedure or function.

**`ERR-313BD`** · `0x313bd293` · `qpERR_ABORT_QSV_DUPLICATE_PKG` · [Back to contents](#contents)

- **Description:** Duplicate package specification or package body names &lt;0%s&gt;.
- **Cause:** The package specification or package body name already exists in the database.
- **Action:** Use another package specification or package body name.

**`ERR-313BE`** · `0x313be294` · `qpERR_ABORT_QSV_NOT_EXIST_PACKAGE_SPECIFICATION` · [Back to contents](#contents)

- **Description:** Package specification not found. &lt;0%s&gt;.
- **Cause:** An attempt was made to create a package body before creating the package specification.
- **Action:** Create the package specification before creating the package body.

**`ERR-313BF`** · `0x313bf295` · `qpERR_ABORT_QSV_NOT_EXIST_PKG` · [Back to contents](#contents)

- **Description:** Package not found. &lt;0%s&gt;.
- **Cause:** The specified package name was not found in the database.
- **Action:** Verify that the package or package body exists.

**`ERR-313C0`** · `0x313c0296` · `qpERR_ABORT_QSV_DUPLICATE_PKG_SUBPROGRAM` · [Back to contents](#contents)

- **Description:** Duplicate procedure or function names found in the package. &lt;0%s&gt;.
- **Cause:** Duplicate procedure or function names were declared in the package specification.
- **Action:** Verify that no duplicate procedure or function names are declared in the package specification.

**`ERR-313C1`** · `0x313c1297` · `qpERR_ABORT_QSV_INVALID_OR_MISSING_SUBPROGRAM` · [Back to contents](#contents)

- **Description:** A subprogram [&lt;0%s&gt;] found in the package is missing in the package body.
- **Cause:** A subprogram found in the package specification is missing in the package body.
- **Action:** Define all of the subprograms from the package specification in the package body.

**`ERR-313C2`** · `0x313c2298` · `qpERR_ABORT_QSV_NOT_EXIST_PKG_BODY` · [Back to contents](#contents)

- **Description:** Package body not found. &lt;0%s&gt;.
- **Cause:** The package body has not been created yet.
- **Action:** Create the package body.

**`ERR-313C3`** · `0x313c3299` · `qpERR_ABORT_QSV_INVALID_IDENTIFIER` · [Back to contents](#contents)

- **Description:** Identifier must be declared. &lt;0%s&gt;.
- **Cause:** The specified identifier is invalid.
- **Action:** Check the specified user name or object name.

**`ERR-313C4`** · `0x313c429a` · `qpERR_ABORT_QSV_UNDEFINED_SUBPROGRAM` · [Back to contents](#contents)

- **Description:** Undefined subprogram. &lt;0%s&gt;.
- **Cause:** The specified subprogram was undefined in the package body.
- **Action:** Define the subprogram in the package body.

**`ERR-313C5`** · `0x313c529b` · `qpERR_ABORT_QSV_CANNOT_DECLARE_REF_CURSOR_VARIABLE` · [Back to contents](#contents)

- **Description:** Cursor Variables cannot be declared in the package specification.
- **Cause:** A cursor variable was declared in the package specification.
- **Action:** Check the variable type.

**`ERR-313C6`** · `0x313c629c` · `qpERR_ABORT_QSV_INVALID_REFERENCE_VARIABLE` · [Back to contents](#contents)

- **Description:** Invalid reference variable.
- **Cause:** Invalid reference variable was declared.
- **Action:** Check the variable type.

**`ERR-313C7`** · `0x313c729d` · `qpERR_ABORT_QSV_SUBPROGRAM_INVALID` · [Back to contents](#contents)

- **Description:** Subprogram must be valid.
- **Cause:** Undefined subprogram was called by another subprogram definition.
- **Action:** Change the order of the function definition chronologically.

**`ERR-313C8`** · `0x313c82db` · `qpERR_ABORT_QSX_NOT_EXIST_SUBPROGRAM_AND_VARIABLE` · [Back to contents](#contents)

- **Description:** Subprogram or variable not found in the package.
- **Cause:** The specified subprogram or variable does not exist in the package.
- **Action:** Check the specified subprogram and variable name.

**`ERR-313C9`** · `0x313c92dc` · `qpERR_ABORT_QSX_ARRAY_INDEX_OVERFLOW` · [Back to contents](#contents)

- **Description:** The value of index array is out of range.
- **Cause:** The value of the index array is out of range.
- **Action:** Check the value of the index array.

**`ERR-313CA`** · `0x313ca2dd` · `qpERR_ABORT_QSX_FUNCTION_HAS_OUT_ARGUMENTS` · [Back to contents](#contents)

- **Description:** A function having OUT or IN-OUT arguments cannot be invoked inside a query or DML.
- **Cause:** A function having OUT or IN-OUT arguments cannot be invoked inside a query or DML.
- **Action:** Check the function's argument types.

**`ERR-313CB`** · `0x313cb310` · `qpERR_ABORT_QDB_NOT_ALLOWED_FOREIGN_KEY_CONSTRAINT` · [Back to contents](#contents)

- **Description:** A CREATE TABLE AS SELECT statement with foreign key constraints is not allowed.
- **Cause:** A CREATE TABLE AS SELECT statement with foreign key constraints is not allowed.
- **Action:** Remove the foreign key constraint.

**`ERR-313CC`** · `0x313cc06b` · `qpERR_ABORT_QCM_JOB_QUEUE_OVERFLOW` · [Back to contents](#contents)

- **Description:** The job thread queue overflows.
- **Cause:** The size of the thread queue is too small for the number of jobs.
- **Action:** Enlarge the size of the JOB_THREAD_QUEUE_SIZE property.

**`ERR-313CD`** · `0x313cd29e` · `qpERR_ABORT_QSV_UNDECLARED_SUBPROGRAM` · [Back to contents](#contents)

- **Description:** Subprogram was undeclared in the package specification. &lt;0%s&gt;.
- **Cause:** A subprogram was undeclared in the package specification.
- **Action:** Declare the subprogram in the package specification.

**`ERR-313CE`** · `0x313ce29f` · `qpERR_ABORT_QSV_VIOLATES_ASSOCIATED_PRAGMA` · [Back to contents](#contents)

- **Description:** Subprogram violates its associated pragma.
- **Cause:** A subprogram has violated its associated pragma.
- **Action:** Check the pragma.

**`ERR-313CF`** · `0x313cf2a0` · `qpERR_ABORT_QSV_INVALID_PRAGMA_RESTRICT_REFERENCE` · [Back to contents](#contents)

- **Description:** Pragma RESTRICT_REFERENCES must be declared in a package specification.
- **Cause:** Pragma RESTRICT_REFERENCES must be declared in a package specification.
- **Action:** Check the object type.

**`ERR-313D0`** · `0x313d016a` · `qpERR_ABORT_QDX_CANNOT_CREATE_NONE_PART_INDEX_ON_MEM_PART_TABLE` · [Back to contents](#contents)

- **Description:** A non-partitioned index can be created on a disk partitioned table.
- **Cause:** A non-partitioned index can be created on a disk partitioned table.
- **Action:** Check whether the table is a disk partitioned table.

**`ERR-313D1`** · `0x313d10e8` · `qpERR_ABORT_QDB_UNABLE_TO_COMPRESS_MEM_PARTITION` · [Back to contents](#contents)

- **Description:** Columnar compression is unsupported for memory partitioned tables.
- **Cause:** Columnar compression is unsupported for memory partitioned tables.
- **Action:** Check whether the table is a memory partitioned table.

**`ERR-313D2`** · `0x313d21d8` · `qpERR_ABORT_QDX_NOT_ALLOWED_MEM_TBS_PRIMARY_AND_UNIQUE_KEY_OF_NONE_PREFIXED_INDEX` · [Back to contents](#contents)

- **Description:** A primary key or a unique key constraint cannot be defined for a local non-prefixed index on a memory partitioned table.
- **Cause:** A primary key or a unique key constraint cannot be defined for a local non-prefixed index on a memory partitioned table.
- **Action:** Do not define a primary key or a unique key constraint for a local non-prefixed index on a memory partitioned table.

**`ERR-313D3`** · `0x313d30e7` · `qpERR_ABORT_QDB_NO_CREATE_PARTITION_IN_COMPOSITE_TBS` · [Back to contents](#contents)

- **Description:** Partitions of a partitioned table cannot be stored in both memory and disk tablespaces.
- **Cause:** Partitions of a partitioned table cannot be stored in both memory and disk tablespaces.
- **Action:** Check whether the tablespace types are the same.

**`ERR-313D4`** · `0x313d40e9` · `qpERR_ABORT_QDB_CANNOT_ALTER_REORGANIZE_COMPRESSION_COLUMN` · [Back to contents](#contents)

- **Description:** ALTER REORGANIZE statement cannot be executed on uncompressed columns. &lt;0%s&gt;.
- **Cause:** The 'ALTER REORGANIZE' statement cannot executed on uncompressed columns.
- **Action:** Check the column.Check whether the specified column is compressed or not.

**`ERR-313D5`** · `0x313d512b` · `qpERR_ABORT_QDS_CANNOT_ALTER_SEQ_TABLE` · [Back to contents](#contents)

- **Description:** Unable to alter the sequence with sync table option.
- **Cause:** Unable to alter the sequence with the sync table option.
- **Action:** Change the sync table option of the sequence.

**`ERR-313D6`** · `0x313d61f1` · `qpERR_ABORT_QMX_TABLE_PARTITION_ACCESS_DENIED` · [Back to contents](#contents)

- **Description:** Unable to update table or partition &lt;0%s&gt;.
- **Cause:** Update operation is not allowed on the table or partition.
- **Action:** Check the access mode of the table or partition.

**`ERR-313D7`** · `0x313d72f1` · `qpERR_ABORT_QDM_ACCESS_NOT_SUPPORT_MVIEW` · [Back to contents](#contents)

- **Description:** Cannot set or change access mode of materialized views.
- **Cause:** An attempt was made to set or change the access mode of a materialized view.
- **Action:** Do not attempt to change the access mode of a materialized view.

**`ERR-313D8`** · `0x313d8302` · `qpERR_ABORT_QDP_GRANT_INSUFFICIENT_PRIVILEGES` · [Back to contents](#contents)

- **Description:** The user has insufficient privileges.
- **Cause:** The user cannot grant the object privilege.
- **Action:** Check the privileges of the user.

**`ERR-313D9`** · `0x313d907f` · `qpERR_ABORT_QDB_DDL_WITH_REPLICATED_PART` · [Back to contents](#contents)

- **Description:** You cannot execute DDL on a replicated partition.
- **Cause:** You cannot execute DDL on a replicated partition.
- **Action:** Verify that the specified partition is not replicated.

**`ERR-313DA`** · `0x313da2de` · `qpERR_ABORT_QSV_UNSUPPORTED_ARRAY_ELEMENT_TYPE` · [Back to contents](#contents)

- **Description:** Unsupported array element type. &lt;0%s&gt;.
- **Cause:** Array type is not supported as an array element.
- **Action:** Use primitive type or ROWTYPE as an array element.

**`ERR-313DE`** · `0x313de004` · `qpERR_ABORT_THREAD_CREATE` · [Back to contents](#contents)

- **Description:** Failed to invoke the thread_create() system function.
- **Cause:** The system failed to create a thread.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-313E8`** · `0x313e800e` · `qpERR_ABORT_BIND_PROCESS` · [Back to contents](#contents)

- **Description:** Failed to invoke the bind_process() system function.
- **Cause:** System failed to bind cpusets to a process.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-313E9`** · `0x313e92a1` · `qpERR_ABORT_QSV_INVALID_PACKAGE_SPECIFICATION` · [Back to contents](#contents)

- **Description:** Invalid package specification. &lt;0%s&gt;.
- **Cause:** A package specification is invalid.
- **Action:** Recompile the package specification.

**`ERR-313EA`** · `0x313ea2df` · `qpERR_ABORT_QSX_MISMATCHED_INTO_LIST_SQLTEXT` · [Back to contents](#contents)

- **Description:** The number of columns in the target list does not match the number of variables in the INTO clause. &lt;0%s&gt;.
- **Cause:** The number of columns in the target list does not match the number of variables in the INTO clause.
- **Action:** Verify that the number of columns and the number of variables are exactly the same.

**`ERR-313EB`** · `0x313eb2a2` · `qpERR_ABORT_QSV_CANNOT_DECLARE_TWICE_PRAGMA_AUTONOMOUS_TRANSACTION` · [Back to contents](#contents)

- **Description:** Pragma AUTONOMOUS_TRANSACTION cannot be declared twice. &lt;0%s&gt;.
- **Cause:** Pragma AUTONOMOUS_TRANSACTION was declared twice in the same block.
- **Action:** Remove the duplicate declaration of the Pragma AUTONOMOUS_TRANSACTION.

**`ERR-313EC`** · `0x313ec2a3` · `qpERR_ABORT_QSV_CANNOT_SPECIFIED_PRAGMA_AUTONOMOUS_TRANSACTION` · [Back to contents](#contents)

- **Description:** Pragma AUTONOMOUS_TRANSACTION cannot be specified here. &lt;0%s&gt;.
- **Cause:** This pragma AUTONOMOUS_TRANSACTION must be declared in the declarative section of a procedure, a function, a top level psm block.
- **Action:** Check the the object type.

**`ERR-313ED`** · `0x313ed2a4` · `qpERR_ABORT_QSV_CANNOT_USE_IN_AUTONOMOUS_TRANSACTION` · [Back to contents](#contents)

- **Description:** Cannot use a reference cursor type in autonomous transaction block. &lt;0%s&gt;.
- **Cause:** Cannot use a reference cursor type in autonomous transaction block.
- **Action:** Do not use a reference cursor type in autonomous transaction block.

**`ERR-313EE`** · `0x313ee0ea` · `qpERR_ABORT_QDB_ADD_COL_COMPRESSION_COL_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** A compressed column cannot be added to a replication target table.
- **Cause:** A compressed column cannot be added to a replication target table.
- **Action:** Do not add a compressed column to a replication target table.

**`ERR-313EF`** · `0x313ef0eb` · `qpERR_ABORT_QDB_CANNOT_ALTER_REORGANIZE_COMPRESSION_COL_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** A compressed column of a replication target table cannot be reorganized.
- **Cause:** A compressed column of a replication target table cannot be reorganized.
- **Action:** Check whether the specified column is compressed or not.

**`ERR-313F0`** · `0x313f00ec` · `qpERR_ABORT_QDB_DROP_COMPRESSED_COLUMN_WITH_REPLICATE_TABLE` · [Back to contents](#contents)

- **Description:** A compressed column cannot be dropped from a replication target table.
- **Cause:** A compressed column cannot be dropped from a replication target table.
- **Action:** Check whether the specified column is compressed or not.

**`ERR-313F1`** · `0x313f10ed` · `qpERR_ABORT_QDB_CANNOT_TRUNCATE_COMPRESSED_TABLE` · [Back to contents](#contents)

- **Description:** A compressed table which is a replication target table cannot be truncated.
- **Cause:** A compressed table which is a replication target table cannot be truncated.
- **Action:** Check whether the specified table is compressed or not.

**`ERR-313FB`** · `0x313fb155` · `qpERR_ABORT_QDN_NOT_SUPPORT_CONSTRAINT_IN_COMPRESSED_COLUMN` · [Back to contents](#contents)

- **Description:** Unable to create or add the constraint for the compressed column. &lt;0%s&gt;.
- **Cause:** The user tried to create a primary key, a unique key or a timestamp constraint on the compressed column.
- **Action:** Do not create a primary key, a unique key or a timestamp constraint on the compressed column.

**`ERR-313FC`** · `0x313fc1f9` · `qpERR_ABORT_QMN_INVALID_TEMPORARY_TABLE` · [Back to contents](#contents)

- **Description:** Cannot use the temporary table as it has been changed.
- **Cause:** The query cannot be executed as the temporary table has become invalid.
- **Action:** Truncate the temporary table and then retry.

**`ERR-313FD`** · `0x313fd249` · `qpERR_ABORT_QCU_NO_SUCH_LATCH_PKG_OBJECT` · [Back to contents](#contents)

- **Description:** Package not found.
- **Cause:** The package or package body was not found in the database.
- **Action:** Verify that the name of the package or package body is correct.

**`ERR-313FF`** · `0x313ff2a5` · `qpERR_ABORT_QSV_PACKAGE_VARIABLE_NOT_HAVE_RETURN` · [Back to contents](#contents)

- **Description:** The identifier is not a procedure or is not defined. &lt;0%s&gt;.
- **Cause:** The identifier is not a procedure or is not defined.
- **Action:** Check the identifier.

**`ERR-31400`** · `0x31400303` · `qpERR_ABORT_QDP_NOT_EXISTS_ROLE` · [Back to contents](#contents)

- **Description:** Role does not exist. &lt;0%s&gt;.
- **Cause:** The specified role does not exist.
- **Action:** Check whether the role exists.

**`ERR-31401`** · `0x31401304` · `qpERR_ABORT_QDP_NOT_SUPPORTED_ROLE_TO_PUBLIC` · [Back to contents](#contents)

- **Description:** Cannot grant a role to PUBLIC.
- **Cause:** The statement for granting a role to PUBLIC is currently unsupported.
- **Action:** Do not grant a role to PUBLIC.

**`ERR-31402`** · `0x31402305` · `qpERR_ABORT_QDP_NOT_SUPPORTED_ROLE_TO_ROLE` · [Back to contents](#contents)

- **Description:** Cannot grant a role to another role.
- **Cause:** The statement for granting a role to another role is not currently supported.
- **Action:** Do not grant a role to another role.

**`ERR-31403`** · `0x31403306` · `qpERR_ABORT_QDP_NOT_SUPPORTED_ROLE_WITH_GRANT_OPTION` · [Back to contents](#contents)

- **Description:** Cannot GRANT to a role WITH GRANT OPTION.
- **Cause:** The WITH GRANT OPTION cannot be granted to a role.
- **Action:** GRANT without WITH GRANT OPTION.

**`ERR-31404`** · `0x3140406c` · `qpERR_ABORT_QCM_NOT_EXIST_USER_OR_ROLE` · [Back to contents](#contents)

- **Description:** User or role not found.
- **Cause:** The specified role or user does not exist.
- **Action:** Check whether the role or user exists.

**`ERR-31405`** · `0x3140506d` · `qpERR_ABORT_QCM_USER_TO_ROLES_MAX_COUNT` · [Back to contents](#contents)

- **Description:** Unable to grant any more roles to the user.
- **Cause:** The number of roles granted to the user has reached the maximum limit.
- **Action:** Do not grant any more roles to the user, or revoke a role first.

**`ERR-31406`** · `0x31406307` · `qpERR_ABORT_QDP_REVOKE_PRIV_NOT_GRANTED_ROLE` · [Back to contents](#contents)

- **Description:** Unable to revoke an ungranted role. &lt;0%s&gt;.
- **Cause:** The specified role cannot be revoked as it has not been granted.
- **Action:** Check the granted roles.

**`ERR-31407`** · `0x31407308` · `qpERR_ABORT_QDP_EXISTS_ROLE` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; already has role. &lt;1%s&gt;.
- **Cause:** A role cannot be granted to a grantee that already has that role.
- **Action:** Check the grantee's role.

**`ERR-31408`** · `0x31408030` · `qpERR_ABORT_QCP_DUPLICATE_LATERAL_KEYWORD` · [Back to contents](#contents)

- **Description:** The LATERAL keyword cannot come after CROSS APPLY or OUTER APPLY.
- **Cause:** The LATERAL keyword comes after CROSS APPLY or OUTER APPLY.
- **Action:** Do not write the LATERAL keyword after CROSS APPLY or OUTER APPLY.

**`ERR-31409`** · `0x314091ff` · `qpERR_ABORT_QMO_NOT_ALLOWED_LVIEW_LEFT_FULL_JOIN_WITH_REF` · [Back to contents](#contents)

- **Description:** Cannot perform a RIGHT or FULL outer join between a lateral view containing a left correlation and a left object.
- **Cause:** A RIGHT or FULL outer join cannot be performed between a lateral view containing a left correlation and a left object.
- **Action:** Use another join type or change the lateral view to an inline view.

**`ERR-3140A`** · `0x3140a1d9` · `qpERR_ABORT_QMV_FIXED_TABLE_WITH_LATERAL_VIEW` · [Back to contents](#contents)

- **Description:** Cannot use a fixed table in a lateral view.
- **Cause:** A fixed table is used in a lateral view.
- **Action:** Do not use a fixed table in a lateral view.

**`ERR-3140B`** · `0x3140b0ee` · `qpERR_ABORT_QDB_UNABLE_TO_COMPRESS_DISK_PARTITION` · [Back to contents](#contents)

- **Description:** Columnar compression is unsupported for disk partitioned tables.
- **Cause:** Columnar compression is unsupported for disk partitioned tables.
- **Action:** Check whether the table is a disk partitioned table.

**`ERR-3140C`** · `0x3140c18e` · `qpERR_ABORT_QMV_NOT_SUPPORT_NESTED_AGGR` · [Back to contents](#contents)

- **Description:** Unsupported use of nested aggregate function with GROUPING SETS clause.
- **Cause:** A nested aggregate function was used with the GROUPING SETS clause.
- **Action:** Use the GROUPING SETS clause without the nested aggregate function.

**`ERR-3140D`** · `0x3140d1da` · `qpERR_ABORT_QMV_INVALID_DEFAULT_VALUE` · [Back to contents](#contents)

- **Description:** The sequence in the default value does not exist.
- **Cause:** The sequence which is used as the default value does not exist.
- **Action:** Create the sequence again or alter the default value.

**`ERR-3140E`** · `0x3140e1fa` · `qpERR_ABORT_QMN_MODIFY_UNABLE_RECORD` · [Back to contents](#contents)

- **Description:** Failed to modify the base table.
- **Cause:** The value in the base table to be updated or deleted is already updated or deleted, or does not exist.
- **Action:** Check the create join view query and result set.

**`ERR-3140F`** · `0x3140f200` · `qpERR_ABORT_QMO_NOT_ALLOWED_OUTER_COLUMN_IN_SUBQUERY_WITH_CONNECT_BY_FUNC` · [Back to contents](#contents)

- **Description:** A CONNECT BY function cannot take a subquery containing an outer column as an argument. &lt;0%s&gt;.
- **Cause:** A subquery containing an outer column is taken as an argument.
- **Action:** Remove the outer column from the subquery.

**`ERR-31410`** · `0x31410201` · `qpERR_ABORT_QMO_NOT_ALLOWED_OUTER_JOIN_OPER` · [Back to contents](#contents)

- **Description:** Unable to execute the outer join operator.
- **Cause:** Unable to execute the outer join operator.
- **Action:** Check the OUTER_JOIN_OPERATOR_TRANSFORM_ENABLE property value.

**`ERR-31411`** · `0x3141116b` · `qpERR_ABORT_QDX_CREATE_HIDDEN_COLUMN_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** Unable to create a function-based index on a replicated table.
- **Cause:** Cannot create a function-based index on a replicated table.
- **Action:** Drop the replication object.

**`ERR-31412`** · `0x3141216c` · `qpERR_ABORT_QDX_DROP_HIDDEN_COLUMN_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** Unable to drop a function-based index from a replicated table.
- **Cause:** Cannot drop a function-based index from a replicated table.
- **Action:** Drop the replication object.

**`ERR-31413`** · `0x31413361` · `qpERR_ABORT_QSF_RECURSIVE_CALL_TO_DCEP_IS_NOT_ALLOWED` · [Back to contents](#contents)

- **Description:** You cannot call the DBMS_CONCURRENT_EXEC package recursively.
- **Cause:** A function or procedure defined in the DBMS_CONCURRENT_EXEC package calls itself again.
- **Action:** Modify the procedure so that recursive calls to the DBMS_CONCURRENT_EXEC package are not made.

**`ERR-31414`** · `0x31414311` · `qpERR_ABORT_QDT_DB_MAXSIZE_EXCEED` · [Back to contents](#contents)

- **Description:** The total size of all disk tablespaces exceeds the maximum limit. (max size : &lt;0%u&gt;MB, available size : &lt;1%u&gt;MB).
- **Cause:** The total size of all disk tablespaces exceeds the maximum limit.
- **Action:** Reduce the size of the tablespace that is being altered with the CREATE TABLESPACE or ALTER TABLESPACE statement.

**`ERR-31415`** · `0x31415156` · `qpERR_ABORT_QDN_NOT_ALLOW_MEM_TBS_PK_UK_OF_GLOBAL_INDEX` · [Back to contents](#contents)

- **Description:** A primary key or unique key constraint can be defined for a non-partitioned index on a disk partitioned table.
- **Cause:** A primary key or unique key constraint can be defined for a non-partitioned index on a disk partitioned table.
- **Action:** Do define a primary key or unique key constraint for a non-partitioned index on a disk partitioned table.

**`ERR-31416`** · `0x31416363` · `qpERR_ABORT_QCI_DISABLED_TCP` · [Back to contents](#contents)

- **Description:** The user cannot connect using TCP.
- **Cause:** This user cannot connect using TCP.
- **Action:** Connect using SSL/UNIX domain/IPC. JAVA users can change the connection method in the application (for iSQL, change the value of the iSQL_CONNECTION environment variable).

**`ERR-31417`** · `0x314171f2` · `qpERR_ABORT_QDR_NOT_SYS_USER_DISABLE_TCP` · [Back to contents](#contents)

- **Description:** Only the SYS user can enable or disable TCP.
- **Cause:** A normal user cannot enable or disable TCP.
- **Action:** Re-login as SYS.

**`ERR-31418`** · `0x314181f3` · `qpERR_ABORT_QDD_CANNOT_DROP_NOT_ENOUGH_RECYCLEBIN_SPACE` · [Back to contents](#contents)

- **Description:** Unable to drop the table because the recycle bin has insufficient &lt;0%s&gt; storage capacity.
- **Cause:** The recycle bin has either insufficient memory, or disk, or memory and disk storage capacity.
- **Action:** Empty the recycle bin or increase RECYCLEBIN_MEM_MAX_SIZE, or RECYCLEBIN_DISK_MAX_SIZE, or both RECYCLEBIN_MEM_MAX_SIZE and RECYCLEBIN_DISK_MAX_SIZE.

**`ERR-31419`** · `0x3141916d` · `qpERR_ABORT_QDX_CANNOT_CREATE_PARTITIONED_INDEX` · [Back to contents](#contents)

- **Description:** Cannot create a partitioned index.
- **Cause:** The partitioned index does not have a partition key column.
- **Action:** Set a partition key on the index key column, or create a localunique index.

**`ERR-3141A`** · `0x3141a24a` · `qpERR_ABORT_QCU_CONNECT_TYPE_OPEN_LIMIT_EXCEED` · [Back to contents](#contents)

- **Description:** The number of opened sokcet handles exceeds the maximum limit.
- **Cause:** The number of opened socket handles exceeds the maximum limit.
- **Action:** Call the CLOSEALL_CONNECT function or change the CONNECT_TYPE_OPEN_LIMIT property value.

**`ERR-3141B`** · `0x3141b23a` · `qpERR_ABORT_QTC_NOT_APPLICABLE_TYPE_IN_LOOP` · [Back to contents](#contents)

- **Description:** An unsupported data type was specified for the loop clause. &lt;0%s&gt;.
- **Cause:** An unsupported data type was specified for the loop clause.
- **Action:** Verify that the following data type is specified for the loop clause: smallint, integer, bigint, list, associative array, or record/rowtype.

**`ERR-3141C`** · `0x3141c23b` · `qpERR_ABORT_QTC_INVALID_LOOP_VALUE` · [Back to contents](#contents)

- **Description:** A value less than 0 was specified.
- **Cause:** A value that is greater than or equal to 0 must be specified for the loop clause.
- **Action:** Specify a positive value.

**`ERR-3141D`** · `0x3141d1db` · `qpERR_ABORT_QMV_NOT_APPLICABLE_TABLE_FUNCTION` · [Back to contents](#contents)

- **Description:** An unsupported data type was specified for the table function &lt;0%s&gt;.
- **Cause:** An argument of the table function clause must be of the associative array type, record type, or list type.
- **Action:** Verify that the data type of the table function is of the associative array type, record type, or list type.

**`ERR-3141E`** · `0x3141e2a9` · `qpERR_ABORT_QSV_NORMAL_PARAM_PASSING_AFTER_NAMED_NOTATION` · [Back to contents](#contents)

- **Description:** A positional argument notation may not follow a name-based one. &lt;0%s&gt;.
- **Cause:** In a stored procedure, a normal parameter notation may not follow a named parameter notation.
- **Action:** Reference arguments as positional notation first, then do the others as name-based one.

**`ERR-3141F`** · `0x3141f2aa` · `qpERR_ABORT_QSV_WRONG_PARAM_NAME_NOTATION` · [Back to contents](#contents)

- **Description:** Name of an argument notation does not exist in declared parameters. &lt;0%s&gt;.
- **Cause:** Name of a parameter notation doesn't exist in declared parameters.
- **Action:** Check the parameters of specified stored procedure.

**`ERR-31420`** · `0x314202ab` · `qpERR_ABORT_QSV_DUPLICATE_PARAM_NAME_NOTATION` · [Back to contents](#contents)

- **Description:** Multiple notation of the same parameter is used. &lt;0%s&gt;.
- **Cause:** Multiple notation of the same parameter is used.
- **Action:** Do not reference argument again.

**`ERR-31421`** · `0x3142123c` · `qpERR_ABORT_QTC_PARAM_NAME_NOTATION_NOW_ALLOWED` · [Back to contents](#contents)

- **Description:** Name-based argument notation is not allowed.
- **Cause:** Name-based argument notation for the expression is not allowed.
- **Action:** Do not reference argument as name-based in the expression.

**`ERR-31422`** · `0x314222a6` · `qpERR_ABORT_QSV_EXCEPTION_IS_NOT_DECLARED_IN_SAME_BLOCK` · [Back to contents](#contents)

- **Description:** PRAGMA EXCEPTION_INIT of &lt;0%s&gt; must follow declaration of its exception in the same declarative part. &lt;1%s&gt;.
- **Cause:** Place the EXCEPTION_INIT pragma directly after the exception declaration referenced by the pragma.
- **Action:** An EXCEPTION_INIT pragma was not declared in the same block as its exception. They must be declared in the proper order in the same block, with the pragma declaration following the exception declaration.

**`ERR-31423`** · `0x314232a7` · `qpERR_ABORT_QSV_REDUNDANT_EXCEPTIONS_IN_HANDLER` · [Back to contents](#contents)

- **Description:** Redundant exceptions &lt;0%s&gt; and &lt;1%s&gt; cannot appear in same exception handler. &lt;2%s&gt;.
- **Cause:** Remove one of the exceptions or initialize it to a different DBVM error number.
- **Action:** The EXCEPTION_INIT pragma requires each exception in the exception handler to be initialized to a different DBVM error number. Verify that the exceptions do not have duplicate error numbers.

**`ERR-31424`** · `0x314242a8` · `qpERR_ABORT_QSV_INVALID_EXCEPTION_ERROR_CODE` · [Back to contents](#contents)

- **Description:** Illegal DBVM error number &lt;0%d&gt; for PRAGMA EXCEPTION_INIT. &lt;1%s&gt;.
- **Cause:** The error number that was passed to an EXCEPTION_INIT pragma is out of range.
- **Action:** Use a valid error number. For further information about error numbers, refer to the Error Message Reference.

**`ERR-31426`** · `0x3142624b` · `qpERR_ABORT_QCU_MEM_POOL_ALLOC_FAILED` · [Back to contents](#contents)

- **Description:** Failed to allocate a memory pool.
- **Cause:** Failed to allocate a memory pool.
- **Action:** Verify that there is enough available memory.

**`ERR-31427`** · `0x3142724c` · `qpERR_ABORT_QCU_HASH_TABLE_ALLOC_FAILED` · [Back to contents](#contents)

- **Description:** Failed to allocate a hash table.
- **Cause:** Failed to allocate a hash table.
- **Action:** Verify that there is enough available memory.

**`ERR-31428`** · `0x3142824d` · `qpERR_ABORT_QCU_HASH_TABLE_FIND_FAILED` · [Back to contents](#contents)

- **Description:** Failed to find a record from a hash table.
- **Cause:** Failed to find a record from a hash table.
- **Action:** Contact DBVM support.

**`ERR-31429`** · `0x3142924e` · `qpERR_ABORT_QCU_HASH_TABLE_ADD_FAILED` · [Back to contents](#contents)

- **Description:** Failed to add a record to a hash table.
- **Cause:** Failed to add a record to a hash table.
- **Action:** Contact DBVM support.

**`ERR-3142A`** · `0x3142a24f` · `qpERR_ABORT_QCU_USER_LOCK_REQUEST_LIMIT_EXCEED` · [Back to contents](#contents)

- **Description:** The number of requested user locks exceeds the maximum limit.
- **Cause:** The number of requested user locks exceeds the maximum limit.
- **Action:** Call the USER_LOCK_RELEASE function or change the USER_LOCK_REQUEST_LIMIT property value.

**`ERR-3142B`** · `0x3142b2ac` · `qpERR_ABORT_QSV_TOO_MANY_MATCH_THIS_CALL` · [Back to contents](#contents)

- **Description:** Too many declarations match this call. &lt;0%s&gt;.
- **Cause:** Too many declarations match this call.
- **Action:** Modify this call or its package declaration so that it is unambiguous.

**`ERR-3142C`** · `0x3142c23d` · `qpERR_ABORT_QTC_OVER_CLAUSE_NOT_ALLOWED` · [Back to contents](#contents)

- **Description:** The OVER clause is not allowed for this function. &lt;0%s&gt;.
- **Cause:** The OVER clause is not allowed here.
- **Action:** Do not use the OVER clause with this function.

**`ERR-3142D`** · `0x3142d1ab` · `qpERR_ABORT_QMV_INVALID_UNPIVOT_ARGUMENT` · [Back to contents](#contents)

- **Description:** Invalid number of arguments for the UNPIVOT clause.
- **Cause:** The number of arguments for the UNPIVOT clause is invalid.
- **Action:** Verify that the correct number of arguments have been input for the UNPIVOT clause.

**`ERR-3142E`** · `0x3142e1ac` · `qpERR_ABORT_QMV_INVALID_UNPIVOT_COLUMN` · [Back to contents](#contents)

- **Description:** Unable to find the specified column name in the unpivoted table. &lt;0%s&gt;.
- **Cause:** The specified column name was not found in the unpivoted table.
- **Action:** Verify that the column name is correct.

**`ERR-3142F`** · `0x3142f25c` · `qpERR_ABORT_QCI_CANNOT_EXEC_DDL` · [Back to contents](#contents)

- **Description:** DDL statements cannot be executed in DA mode. Check the connection type.
- **Cause:** DDL statements cannot be executed in DA mode.
- **Action:** Check the connection type.

**`ERR-31430`** · `0x314300ef` · `qpERR_ABORT_QDB_DUPLICATE_TABLE_NAME` · [Back to contents](#contents)

- **Description:** Duplicate table name &lt;0%s&gt;.
- **Cause:** Duplicate table name, or the name is already used by an existing object.
- **Action:** Verify that no duplicate table names have been specified, or enter a unique table name.

**`ERR-31431`** · `0x314310f0` · `qpERR_ABORT_QDB_CANNOT_JOIN_DISJOIN_HASH_OR_NON_PART_TBL` · [Back to contents](#contents)

- **Description:** Cannot conjoin/disjoin a hash partitioned table or a non-partitioned table.
- **Cause:** You can conjoin/disjoin tables only with non-hash partitioned tables.
- **Action:** Verify that the target tables are range/list partitioned tables.

**`ERR-31432`** · `0x314320f1` · `qpERR_ABORT_QDB_CANNOT_JOIN_PARTITIONED_TABLE` · [Back to contents](#contents)

- **Description:** Unable to conjoin partitioned tables : &lt;0%s&gt;.
- **Cause:** Only partitioned tables can be conjoined.
- **Action:** Verify that the target table is not a partitioned table.

**`ERR-31433`** · `0x314330f2` · `qpERR_ABORT_QDB_CANNOT_JOIN_DISJOIN_TABLE_SPEC` · [Back to contents](#contents)

- **Description:** Unable to conjoin/disjoin tables with primary keys, unique keys, foreign keys, indexes, and triggers. : &lt;0%s&gt;.
- **Cause:** Only partitions without private keys, unique keys, foreign keys, indexes, nor triggers can be exchanged.
- **Action:** Verify that the table does not have any constraints, indexes, or triggers.

**`ERR-31434`** · `0x314340f3` · `qpERR_ABORT_QDB_JOIN_DISJOIN_NOT_READ_WRITE` · [Back to contents](#contents)

- **Description:** Not READ/WRITE : &lt;0%s&gt;.
- **Cause:** A read only or read append table cannot be conjoined/disjoined.
- **Action:** Check the access option of the table.

**`ERR-31435`** · `0x314350f4` · `qpERR_ABORT_QDB_JOIN_DIFFERENT_TABLE_SPEC` · [Back to contents](#contents)

- **Description:** Unidentical table/column spec : &lt;0%s&gt;.
- **Cause:** Unidentical table/column specification.
- **Action:** Verify that the specifications(number of constraints, number/names/order/type/scale/precision of columns, etc.) are identical.

**`ERR-31436`** · `0x314360f5` · `qpERR_ABORT_QDB_JOIN_DIFFERENT_CONSTRAINT_SPEC` · [Back to contents](#contents)

- **Description:** Unidentical constraint specification : &lt;0%s&gt;.
- **Cause:** The table's constraint specification unidentical.
- **Action:** Verify that the constraint specifications(type, scale, precision, etc.) are identical.

**`ERR-31437`** · `0x314370f6` · `qpERR_ABORT_QDB_CANNOT_JOIN_DISJOIN_COLUMN_SPEC` · [Back to contents](#contents)

- **Description:** Unable to conjoin/disjoin hidden/encrypted/compressed columns : &lt;0%s&gt;.
- **Cause:** Only partitions without any hidden/encrypted/compressed columns can be exchanged.
- **Action:** Verify that there are no hidden/encrypted/compressed columns.

**`ERR-31438`** · `0x314380f7` · `qpERR_ABORT_QDB_DISJOIN_NOT_ALL_PARTITION` · [Back to contents](#contents)

- **Description:** All partitions should be listed in the DISJOIN table statement.
- **Cause:** One or more partitions are missing from the SQL statement.
- **Action:** Verify that every partition is in the SQL statement.

**`ERR-31439`** · `0x314392e0` · `qpERR_ABORT_QSX_UNINITIALIZED_ARRAY` · [Back to contents](#contents)

- **Description:** An array (element) is not initialized.
- **Cause:** An array (element) is not initialized.
- **Action:** Verify that a referenced array is initialized.

**`ERR-3143A`** · `0x3143a0f8` · `qpERR_ABORT_QDB_CANNOT_SUPPORT_ON_HYBRID_PARTITIONED_TABLE` · [Back to contents](#contents)

- **Description:** It is unsupported for the hybrid partitioned tables.
- **Cause:** It is unsupported for hybrid partitioned tables.
- **Action:** Check whether the table is a hybrid disk partitioned table.

**`ERR-3143B`** · `0x3143b0f9` · `qpERR_ABORT_QDB_CANNOT_ALTER_PARTITION_ON_SAME_TABLESPACE` · [Back to contents](#contents)

- **Description:** Alter partition cannot be move rows on same tablespaces.
- **Cause:** Alter partition cannot be move rows on same tablespaces.
- **Action:** Check whether the tablespace of a target partition is a same tablespace.

**`ERR-3143C`** · `0x3143c0fa` · `qpERR_ABORT_QDB_MINEXTENTS_LESS_INITEXTENTS` · [Back to contents](#contents)

- **Description:** MINEXTENTS cannot be less than INITEXTENTS.
- **Cause:** The MINEXTENTS value cannot be less than the INITEXTENTS value.
- **Action:** Check the INIEXTENTS and MINEXTENTS values.

**`ERR-3143D`** · `0x3143d0fb` · `qpERR_ABORT_QDB_MINEXTENTS_LESS_MAXEXTENTS` · [Back to contents](#contents)

- **Description:** MINEXTENTS cannot be less than MAXEXTENTS.
- **Cause:** The MINEXTENTS value cannot be less than the MAXEXTENTS value.
- **Action:** Check the MAXEXTENTS and MINEXTENTS values.

**`ERR-3143E`** · `0x3143e2ad` · `qpERR_ABORT_MAX_OPEN_CURSOR` · [Back to contents](#contents)

- **Description:** The number of opened cursor exceeded the maximum limit.
- **Cause:** The number of opened cursor exceeded the maximum limit.
- **Action:** Reduce the number of opened cursors.

**`ERR-3143F`** · `0x3143f2ae` · `qpERR_ABORT_INVALID_CURSOR_OPERATION` · [Back to contents](#contents)

- **Description:** Invalid cursor operation.
- **Cause:** Invalid cursor operation.
- **Action:** Check the cursor variable.

**`ERR-31440`** · `0x314402af` · `qpERR_ABORT_ILLEGAL_VARIABLE_NAME` · [Back to contents](#contents)

- **Description:** Illegal host variable name.
- **Cause:** Illegal host variable name.
- **Action:** Check the host variable name.

**`ERR-31441`** · `0x314411dc` · `qpERR_ABORT_QMV_ORDER_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** recursive WITH Clause needs an initialization branch.
- **Cause:** Rewrite the recursive WITH query to have a branch in a UNION ALL operation with no references to itself.
- **Action:** A WITH Clause query referred to itself (recursive) but did not have a branch in a UNION ALL with no references to itself.

**`ERR-31442`** · `0x314421dd` · `qpERR_ABORT_QMV_DUPLICATE_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** recursive query name referenced more than once in recursive branch of recursive WITH clause element.
- **Cause:** The recursive component of the UNION ALL in a recursive WITH clause element referenced the recursive query name more than once. Only one reference to the recursive query name is allowed in the recursive branch of a recursive WITH clause element.
- **Action:** Rewrite the query using only one reference to the recursive query name in the recursive branch of the recursive WITH clause element.

**`ERR-31443`** · `0x314431de` · `qpERR_ABORT_QMV_NON_EXIST_UNION_ALL_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** recursive WITH clause must use a UNION ALL operation.
- **Cause:** A WITH clause query referred to itself (recursive) but did not use a UNION ALL operation in its definition query.
- **Action:** Rewrite the recursive WITH clause query to use a UNION ALL operation.

**`ERR-31444`** · `0x314441df` · `qpERR_ABORT_QMV_MULTI_SET_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** UNION ALL operation in recursive WITH clause must have only two branches.
- **Cause:** A WITH clause query referred to itself (recursive) but used a UNION ALL operation with more than two branches, witch is not currently supported.
- **Action:** Rewrite the recursive WITH clause query to use only two branches in the UNION ALL operation.

**`ERR-31445`** · `0x314451e0` · `qpERR_ABORT_QMV_OPERATION_NOT_ALLOWED_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; is not allowed in recursive WITH statements.
- **Cause:** Rewrite the query without the unsupported operation.
- **Action:** The recursive component of the UNION ALL in a recursive WITH clause element used an operation that was currently not allowed. The following should not be used in the recursive branch of the UNION ALL operation: GROUP BY, DISTINCT, grouping sets, CONNECT BY, HAVING, aggregate functions.

**`ERR-31446`** · `0x314461e1` · `qpERR_ABORT_QMV_NO_COLUMN_ALIAS_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** recursive WITH clause must have column alias list.
- **Cause:** A WITH Clause query referred to itself (recursive) but did not have a column alias list specified for it.
- **Action:** Add a column alias list for the WITH clause query name.

**`ERR-31447`** · `0x314471e2` · `qpERR_ABORT_QMV_NOT_ALLOWED_JOIN_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** JOIN is not allowed in recursive WITH statements.
- **Cause:** Violation of recursive WITH restrictions:.
- **Action:** Do not use the JOIN operation.

**`ERR-31448`** · `0x314481e3` · `qpERR_ABORT_QMV_ITSELF_DIRECTLY_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** recursive WITH clause must reference itself directly in one of the UNION ALL branches.
- **Cause:** A WITH clause query referred to itself (recursive) indirectly, such as through a subquery or view.
- **Action:** Rewrite the recursive WITH clause query to refer to itself directly in the FROM clause of one of the UNION ALL branches.

**`ERR-31449`** · `0x314491e4` · `qpERR_ABORT_QMV_DUPLICATION_QUERY_NAME_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** Duplicate recursive WITH names.
- **Cause:** The recursive WITH name already exists in the query.
- **Action:** Use another recursive WITH name.

**`ERR-3144A`** · `0x3144a1fb` · `qpERR_ABORT_QMN_RECURSION_LEVEL_MAXIMUM_RECURSIVE_VIEW` · [Back to contents](#contents)

- **Description:** maximum level of recursion reached while executing recursive WITH query.
- **Cause:** A recursive WITH query reached the maximum level of recursion specified and was stopped.
- **Action:** Increase the maximum level of recursion.

**`ERR-3144B`** · `0x3144b0fc` · `qpERR_ABORT_QDB_CANNOT_ALTER_TABLESPACE_ON_SAME_TABLESPACE` · [Back to contents](#contents)

- **Description:** Alter tablespace cannot be move rows on same tablespaces.
- **Cause:** The user tried to move rows by executing a MOVE statement on the same tablespace. Alter tablespace cannot be move rows on the same tablespaces.
- **Action:** Do not execute a MOVE statement on the rows in the same tablespace. Change the tablespace of target table.

**`ERR-3144C`** · `0x3144c0fd` · `qpERR_ABORT_QDB_CANNOT_ALTER_TABLESPACE_ON_NONE_PART_INDEX` · [Back to contents](#contents)

- **Description:** Cannot alter the tablespace for a partitioned table with a non-partitioned index.
- **Cause:** The tablespace cannot be altered for a partitioned table with a non-partitioned index.
- **Action:** Remove the non-partitioned index.

**`ERR-3144D`** · `0x3144d0fe` · `qpERR_ABORT_QDB_MEMORY_USAGE_THRESHOLD` · [Back to contents](#contents)

- **Description:** Need more memory resource. Progress : &lt;0%u&gt;%, Threshold : &lt;1%u&gt;%, Estimated Page Count : &lt;2%lu&gt;.
- **Cause:** There is not enough free space in the memory to execute this DDL statements.
- **Action:** Free up space of memory.

**`ERR-3144E`** · `0x3144e0ff` · `qpERR_ABORT_QDB_TBS_USAGE_THRESHOLD` · [Back to contents](#contents)

- **Description:** Need more free space of tablespace. Tablespace Name: &lt;0%s&gt;, Progress : &lt;1%u&gt;%, Threshold : &lt;2%u&gt;%, Estimated Page Count : &lt;3%lu&gt;.
- **Cause:** The tablespace does not have enough free space to execute DDL.
- **Action:** Free up space of tablespace.

**`ERR-3144F`** · `0x3144f100` · `qpERR_ABORT_QDB_NOT_EXIST_INDEX` · [Back to contents](#contents)

- **Description:** The index was not found in the table : &lt;0%s&gt;.
- **Cause:** Index not found.
- **Action:** Check the index name.

**`ERR-31450`** · `0x3145023e` · `qpERR_ABORT_QTC_SUBQUERY_RETURN_VALUE_CHANGED` · [Back to contents](#contents)

- **Description:** Return values of performance view single-row subquery has changed during execution.
- **Cause:** Return values of performance view single-row subquery has changed during execution.
- **Action:** This error can occur rarely when there is a change in the values of performance view single-row subquery during a query execution. You will get a result without error if you execute again the same query that produced this error. If you meet this error repeatedly, contact DBVM support.

**`ERR-31451`** · `0x314511e5` · `qpERR_ABORT_QMV_CANNOT_LOCK_TABLE_UNTIL_NEXT_DDL_IN_NON_EXCLUSIVE_MODE` · [Back to contents](#contents)

- **Description:** Unable to execute a LOCK TABLE statement with UNTIL NEXT DDL option in non-exclusive mode.
- **Cause:** A LOCK TABLE statement with UNTIL NEXT DDL option cannot be executed in non-exclusive mode.
- **Action:** Retry a LOCK TABLE statement in exclusive mode.

**`ERR-31452`** · `0x314521f4` · `qpERR_ABORT_QMX_CANNOT_LOCK_TABLE_UNTIL_NEXT_DDL_WITH_DML` · [Back to contents](#contents)

- **Description:** Unable to execute a LOCK TABLE statement with UNTIL NEXT DDL option in the transaction that modified data.
- **Cause:** A LOCK TABLE statement with UNTIL NEXT DDL option cannot be executed in the transaction that modified data.
- **Action:** Execute the COMMIT or ROLLBACK statement, and retry a LOCK TABLE statement.

**`ERR-31453`** · `0x314531f5` · `qpERR_ABORT_QMX_CANNOT_LOCK_TABLE_UNTIL_NEXT_DDL_MORE_THAN_ONCE` · [Back to contents](#contents)

- **Description:** Cannot execute a LOCK TABLE statement with UNTIL NEXT DDL option twice or more.
- **Cause:** A LOCK TABLE statement with UNTIL NEXT DDL option cannot be executed twice or more.
- **Action:** Execute the COMMIT or ROLLBACK statement, and retry a LOCK TABLE statement.

**`ERR-31454`** · `0x3145416e` · `qpERR_ABORT_QDX_NON_MEMORY_BTREE_INDEX_REORGANIZATION_OPTION` · [Back to contents](#contents)

- **Description:** The reorganization option is only allowed for a memory B-Tree index.
- **Cause:** The reorganization option was used for a non memory B-Tree index.
- **Action:** Remove the reorganization option from a non memory B-Tree index.

**`ERR-31455`** · `0x31455010` · `qpERR_ABORT_FAULT_TOLERATED` · [Back to contents](#contents)

- **Description:** Failed to work because an internal exception occurred from an OS.[Contact DBVM support].
- **Cause:** An internal exception occurred from an OS.
- **Action:** Check the error number from the trace log for more detailed information. And contact DBVM support.

**`ERR-31456`** · `0x314561e6` · `qpERR_ABORT_QMV_CANNOT_USE_ORDER_BY_CLAUSE` · [Back to contents](#contents)

- **Description:** An ORDER BY clause is not allowed in the function. &lt;0%s&gt;.
- **Cause:** An ORDER BY clause is not allowed in the function.
- **Action:** Remove the ORDER BY clause from the statement.

**`ERR-31457`** · `0x314572e1` · `qpERR_ABORT_QSX_INTO_OR_BULK_COLLECT_INTO_CLAUSE_NOT_ALLOWED` · [Back to contents](#contents)

- **Description:** Into clause is not allowed here.
- **Cause:** The INTO clause and BULK COLLECTION INTO clause can be used only when executing the syntax of SELECT, SELECT FOR UPDATE, and DEQUEUE.
- **Action:** Select and use a query among the syntax of SELECT, SELECT FOR UPDATE or DEQUEUE; otherwise, do not use the INTO clause and BULK COLLECTION INTO clause.

**`ERR-31458`** · `0x31458101` · `qpERR_ABORT_QDB_CANNOT_ALTER_TABLESPACE_TEMPORARY_TABLE` · [Back to contents](#contents)

- **Description:** A temporary table cannot modify the tablespace.
- **Cause:** ALTER TABLESPACE cannot be executed since a temporary table is executed within the same tablespace.
- **Action:** Do not execute the syntax of ALTER TABLESPACE on the temporary table.

**`ERR-31459`** · `0x314592e2` · `qpERR_ABORT_QSX_INVALID_OBJ_RECOMPILE_FAILED` · [Back to contents](#contents)

- **Description:** The attempt to recompile the object was aborted. &lt;0%s&gt; &lt;1%s&gt;.
- **Cause:** The attempt to recompile the object failed due to creating an invalid statement.
- **Action:** Modify the object creating statement.

**`ERR-3145A`** · `0x3145a2ec` · `qpERR_ABORT_QDC_SNAPSHOT_NOT_IN_SERVICE_PHASE` · [Back to contents](#contents)

- **Description:** Snapshot cannot be run since the database is in the service phase.
- **Cause:** Snapshot can be running when the database is in the service phase.
- **Action:** Retry the statement only with the service phase.

**`ERR-3145B`** · `0x3145b102` · `qpERR_ABORT_QDB_USE_ONLY_DISK_TABLE_PARTITION_IN_DISK_EDITION` · [Back to contents](#contents)

- **Description:** Memory/volatile tables or partitions cannot be used in disk edition.
- **Cause:** Only disk tables and partitions are allowed to use in the disk edition.
- **Action:** Use disk tables or disk partitions, otherwise purchase the standard/enterprise edition.

**`ERR-3145C`** · `0x3145c103` · `qpERR_ABORT_QDB_SET_ONLY_DISK_TO_DEFAULT_TABLESPACE_IN_DISK_EDITION` · [Back to contents](#contents)

- **Description:** Memory tablelspace or volatile tablespace cannot be specified as the default tablespace in the disk edition.
- **Cause:** The default tablespace can be specified only with disk tablespace in the disk edition.
- **Action:** Specify disk tablespace as the default tablespace or purchase the standard/enterprise edition.

**`ERR-3145D`** · `0x3145d33c` · `qpERR_ABORT_QDT_CANNOT_USE_USER_MEMORY_TABLESPACE_IN_DISK_EDITION` · [Back to contents](#contents)

- **Description:** Memory tablespace created by a user cannot be used in the disk edition. (Tablespace : &lt;0%s&gt;).
- **Cause:** Only disk/volatile tablespace is allowed to use in the disk edition.
- **Action:** Use disk or volatile tablespace, otherwise purchase the standard/enterprise edition.

**`ERR-3145E`** · `0x3145e104` · `qpERR_ABORT_QDB_USE_SYNONYM_IN_CHECK_CONSTRAINT` · [Back to contents](#contents)

- **Description:** A synonym is not allowed to be a CHECK constraint in a CREATE or ALTER TABLE statement. &lt;0%s&gt;.
- **Cause:** The synonym was used as a CHECK constraint in a CREATE or ALTER TABLE statement.
- **Action:** Remove the synonyms used in the statement.

**`ERR-3145F`** · `0x3145f202` · `qpERR_ABORT_QMO_NOT_ALLOWED_LOB_FILTER` · [Back to contents](#contents)

- **Description:** Lob filter is not supported.
- **Cause:** The lob filter was used within a hierarchy query in the SELECT FOR UPDATE statement.
- **Action:** Remove the lob filter from the query.

**`ERR-31460`** · `0x31460105` · `qpERR_ABORT_QDB_DDL_NOT_SUPPORTED_REPLICATED_TABLE` · [Back to contents](#contents)

- **Description:** This DDL is not supported on replicated table.(Cause : &lt;0%s&gt;).
- **Cause:** This DDL is not supported on replicated table.
- **Action:** Identify the cause and take appropriate action.

**`ERR-31461`** · `0x31461106` · `qpERR_ABORT_QDB_COPY_SWAP_SUPPORT_NORMAL_USER_TABLE` · [Back to contents](#contents)

- **Description:** Invalid table type. &lt;0%s&gt;.
- **Cause:** Copying or swapping DDL supports a normal user table.
- **Action:** Attempt this action on a normal user table.

**`ERR-31462`** · `0x31462107` · `qpERR_ABORT_QDB_SELF_SWAP_DENIED` · [Back to contents](#contents)

- **Description:** Unable to swap the same table.
- **Cause:** The source table and the target table are the same.
- **Action:** Change the source table name or the target table name.

**`ERR-31463`** · `0x31463108` · `qpERR_ABORT_QDB_SWAP_NOT_SUPPORT_REPLICATION_WITH_COMPRESSED_COLUMN` · [Back to contents](#contents)

- **Description:** Invalid replication with compressed columns. &lt;0%s&gt;.
- **Cause:** Swapping DDL does not support a replication with compressed columns.
- **Action:** Remove the compressed columns.

**`ERR-31464`** · `0x31464109` · `qpERR_ABORT_QDB_REPL_PARTITION_METHOD_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition method of the replicated table does not match.
- **Cause:** Replicated table partition method mismatch.
- **Action:** Check the partition method of the replicated table.

**`ERR-31465`** · `0x3146510a` · `qpERR_ABORT_QDB_REPL_PARTITION_CONDITION_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition condition of the replicated table does not match. [&lt;0%s&gt;:&lt;1%s&gt;].
- **Cause:** Replicated table partition condition mismatch.
- **Action:** Check the partition condition of the replicated table.

**`ERR-31466`** · `0x3146610b` · `qpERR_ABORT_QDB_REPL_PARTITION_ORDER_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition order of the replicated table does not match. [&lt;0%s&gt;:&lt;1%s&gt;].
- **Cause:** Replicated table partition order mismatch.
- **Action:** Check the partition order of the replicated table.

**`ERR-31467`** · `0x3146710c` · `qpERR_ABORT_QDB_REPL_TABLE_PARTITION_TYPE_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition type of the replicated table does not match.
- **Cause:** Replicated table partition type mismatch.
- **Action:** Check the partition type of the replicated table.

**`ERR-31468`** · `0x3146810d` · `qpERR_ABORT_QDB_REPL_PARTITION_NAME_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition name of the replicated table does not match. [&lt;0%s&gt;].
- **Cause:** Replicated table partition name mismatch.
- **Action:** Check the partition name of the replicated table.

**`ERR-31469`** · `0x3146910e` · `qpERR_ABORT_QDB_USING_TARGET_NAMES_PREFIX_IS_TOO_LONG` · [Back to contents](#contents)

- **Description:** USING PREFIX clause is too long.
- **Cause:** A generated object name is too long or short.
- **Action:** Give the prefix a shorter name.

**`ERR-3146A`** · `0x3146a10f` · `qpERR_ABORT_QDB_SWAP_TABLES_EXIST_IN_SAME_REPLICATION` · [Back to contents](#contents)

- **Description:** The source table and the target table exist in same replication. &lt;0%s&gt;.
- **Cause:** Swapping DDL does not support the source table and the target table in same replication.
- **Action:** Remove the source table or the target table from the replication.

**`ERR-3146B`** · `0x3146b110` · `qpERR_ABORT_QDB_COPY_SWAP_DIFFERENT_TABLE_OWNER` · [Back to contents](#contents)

- **Description:** The owners of the source table and the target table are different.
- **Cause:** Copying and swapping DDL does not support different table owners.
- **Action:** Check the owners of the source table and the target table.

**`ERR-3146C`** · `0x3146c111` · `qpERR_ABORT_QDB_DROP_COL_UNIQUE_INDEX_WITH_REPLICATED_TBL` · [Back to contents](#contents)

- **Description:** A column contains an unique index that can not be dropped from a replicated table.
- **Cause:** A column contains an unique index that can not be dropped from a replicated table.
- **Action:** Drop column again after dropping the replication.

**`ERR-3146D`** · `0x3146d1e7` · `qpERR_ABORT_QCV_NOT_ALLOWED_ANALYTIC` · [Back to contents](#contents)

- **Description:** An analytic function is not allowed here. &lt;0%s&gt;.
- **Cause:** An analytic function cannot be used here.
- **Action:** Check all anaytic functions.

**`ERR-3146E`** · `0x3146e112` · `qpERR_ABORT_QDB_CANNOT_ALTER_REPLACE_PARTITON_NONE_PART` · [Back to contents](#contents)

- **Description:** ALTER TABLE REPLACE statement is not allowed on a non partitioned table.
- **Cause:** The user tried to execute ALTER TABLE REPLACE statement, but does not support different schema in the partitioned table.
- **Action:** Check the partitioning method of the table.

**`ERR-3146F`** · `0x3146f113` · `qpERR_ABORT_QDB_REPLACE_DIFFERENT_PARTITION` · [Back to contents](#contents)

- **Description:** The schema is different between the source partition table and the destination partition table.
- **Cause:** The user tried to execute a replace DDL command, but does not support different schema in the partitioned table.
- **Action:** Verify that the source and target tables have the same schema.

**`ERR-31470`** · `0x31470378` · `qpERR_ABORT_QDQ_NOT_EMPTY_QUEUE` · [Back to contents](#contents)

- **Description:** A queue is not empty. Only empty queue can reset a msgid.
- **Cause:** Can not perform to reset a msgid because it is not a empty queue.
- **Action:** Check whether the queue is empty, otherwise remove the data from the queue.

**`ERR-31471`** · `0x314712e3` · `qpERR_ABORT_QSX_ARRAY_INDEX_OUT_OF_RANGE` · [Back to contents](#contents)

- **Description:** Index out of range for host language array.
- **Cause:** An index in the array is either less than one or greater than the maximum size of the host language array.
- **Action:** Verify an index in the array or size of the host language array.

**`ERR-31472`** · `0x314722e4` · `qpERR_ABORT_QSX_INVALID_ARRAY_BINDING_PROTOCOL` · [Back to contents](#contents)

- **Description:** Invalid host language array binding protocol.
- **Cause:** Invalid host language array binding protocol.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31473`** · `0x31473114` · `qpERR_ABORT_QDB_INVALID_SRID` · [Back to contents](#contents)

- **Description:** Cannot change the Spatial Reference ID(SRID).
- **Cause:** There is an invalid Spatial Reference ID(SRID) because the specific row has been SRID.
- **Action:** Check that a valid Spatial Reference ID(SRID) is being used.

**`ERR-31474`** · `0x3147423f` · `qpERR_ABORT_QTC_INVALID_SRID_DATATYPE` · [Back to contents](#contents)

- **Description:** Fail to specify the Spatial Reference ID(SRID) because a SRID can be set only in the geometry dataype.
- **Cause:** A Spatial Reference ID(SRID) can be set only in the geometry dataype.
- **Action:** Check the datatype for the Spatial Reference ID(SRID).

**`ERR-31475`** · `0x31475080` · `qpERR_ABORT_QDB_DDL_SYNC_WITH_LOCK_UNTIL_NEXT_DDL` · [Back to contents](#contents)

- **Description:** You cannot execute DDL for the replicated table after performing LOCK.. UNTIL NEXT DDL on REPLICATION_DDL_SYNC enable mode.
- **Cause:** You cannot use the property REPLICATION_DDL_SYNC enable and LOCK.. UNTIL NEX DDL statement on the replicated table.
- **Action:** Change the property REPLICATION_DDL_SYNC to 0(disable) or close a transaction.

**`ERR-31476`** · `0x31476250` · `qpERR_ABORT_QCU_NOT_SUPPORT_SYSTEM_PROPERTY` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; property cannot be changed using ALTER SYSTEM statement.
- **Cause:** The property can be changed using ALTER SESSION statement, becuase Alter level of the property is SESSION.
- **Action:** Use ALTER SESSION statement.

**`ERR-31477`** · `0x3147737a` · `qpERR_ABORT_QDSD_ALTER_DATABASE_SHARD` · [Back to contents](#contents)

- **Description:** Only SYS user can execute SHARD DDL.
- **Cause:** Only SYS user can execute SHARD DDL statement.
- **Action:** Log in as the SYS user and try again.

**`ERR-31478`** · `0x3147837b` · `qpERR_ABORT_QDSD_INSUFFICIENT_ATTRIBUTE` · [Back to contents](#contents)

- **Description:** To execute SHARD DDL statement, the property must be set "&lt;0%s&gt;".
- **Cause:** SHARD DDL statement cannot be executed because of insufficient property settings.
- **Action:** Change the session property value.

**`ERR-31479`** · `0x3147937c` · `qpERR_ABORT_QDSD_SHARD_META_NOT_CREATED` · [Back to contents](#contents)

- **Description:** There is no shard meta SYS_SHARD.
- **Cause:** The shard meta is not created.
- **Action:** Create shard meta.

**`ERR-3147A`** · `0x3147a362` · `qpERR_ABORT_QSF_NO_ROWS_DELETED` · [Back to contents](#contents)

- **Description:** No rows deleted.
- **Cause:** There is no matching data in USER_SRS_ meta table.
- **Action:** Check the USER_SRS_ meta table for data that matches SRID arguement and AUTH_NAME argument.

**`ERR-3147B`** · `0x3147b37d` · `qpERR_ABORT_QDSD_INVALID_NODE_NAME` · [Back to contents](#contents)

- **Description:** The node name is not found. (Node Name : &lt;0%s&gt;).
- **Cause:** Wrong node name is inputted.
- **Action:** Check the node name.

**`ERR-3147C`** · `0x3147c37e` · `qpERR_ABORT_QDSD_ZKC_DEADNODE_EXIST` · [Back to contents](#contents)

- **Description:** Unable to perform the command, because failed node exists in sharding cluster.
- **Cause:** The command cannot be performed when there are failed node exists.
- **Action:** Recover failed node.

**`ERR-3147D`** · `0x3147d37f` · `qpERR_ABORT_QDSD_ZKC_NOT_MY_TURN` · [Back to contents](#contents)

- **Description:** Unable to failback, because the node is not the most recently failed node in sharding cluster.
- **Cause:** Only the most recent failed node can be a target for failback.
- **Action:** Recover the most recent failed node.

**`ERR-3147E`** · `0x3147e380` · `qpERR_ABORT_QDSD_ZKC_CONNECTION_FAIL` · [Back to contents](#contents)

- **Description:** Failed to connect Zookeeper.
- **Cause:** It is unable to connect to ZooKeeper.
- **Action:** Check the network connection with ZooKeeper.

**`ERR-3147F`** · `0x3147f381` · `qpERR_ABORT_QDSD_ZKC_NOT_SUPPORT_OS` · [Back to contents](#contents)

- **Description:** This command can be used only Linux.
- **Cause:** Zookeeper C client only support Linux.
- **Action:** Check OS and contact DBVM support.

**`ERR-31480`** · `0x31480382` · `qpERR_ABORT_QDSD_INVALID_SHARD_NODE` · [Back to contents](#contents)

- **Description:** Invalid shard data node was used.
- **Cause:** The host IP and port number for shard data node cannot be found.
- **Action:** Verify the host IP and port number for shard data node.

**`ERR-31481`** · `0x314812b0` · `qpERR_ABORT_ROLLBACKABLE_DDL_GLOBAL_NOT_ALLOWED_NON_PART_INDEX` · [Back to contents](#contents)

- **Description:** A rollbackable DDL execution fails, because the table has global non partitioned index ( &lt;0%s&gt; ).
- **Cause:** A rollbackable DDL for the table that has global non partitioned index is not supported.
- **Action:** Retry after removing the global non partitioned index.

**`ERR-31482`** · `0x314822b1` · `qpERR_ABORT_ROLLBACKABLE_DDL_GLOBAL_NOT_ALLOWED_DDL_ASYNC` · [Back to contents](#contents)

- **Description:** A rollbackable DDL execution fails, because the table has DDL replicate option.
- **Cause:** A rollbackable DDL for table that has DDL replicate option is not supported.
- **Action:** Retry after removing DDL replicate option on the table.

**`ERR-31483`** · `0x3148312c` · `qpERR_ABORT_QDS_CANNOT_ALTER_SHARDED_SEQUENCE` · [Back to contents](#contents)

- **Description:** Scale of sharded sequence cannot be changed.
- **Cause:** Scale of sharded sequence cannot be changed.
- **Action:** Check scale of sharded sequence.

**`ERR-31484`** · `0x31484383` · `qpERR_ABORT_QDSD_INVALID_LOCAL_NODE_NAME` · [Back to contents](#contents)

- **Description:** The local node name is not valid.
- **Cause:** The local node name was not inputted.
- **Action:** Check the local node name and execute dbms_shard.set_local_node that is shard package procedure to input local node name.

**`ERR-31485`** · `0x31485384` · `qpERR_ABORT_QDSD_INVALID_KSAFETY` · [Back to contents](#contents)

- **Description:** The k-safety value of local node is not valid.
- **Cause:** The k-safety value is wrong.
- **Action:** Check the k-safety value. The value of k-safety can be 0, 1 or 2.

**`ERR-31486`** · `0x31486385` · `qpERR_ABORT_QDSD_EXECUTE_REMOTE_SQL_FAILED` · [Back to contents](#contents)

- **Description:** Failed to execute remote SQL. &lt;0%s&gt;.
- **Cause:** Failed to execute remote SQL.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31487`** · `0x31487386` · `qpERR_ABORT_QDSD_SYNTAX_ERROR_SHARD_DROP` · [Back to contents](#contents)

- **Description:** Invalid Syntax : SHARD DROP statement cannot be used with node name. (Node Name : &lt;0%s&gt;).
- **Cause:** Syntax Error. SHARD DROP statement cannot be used with node name.
- **Action:** Execute SHARD DROP statement without node name on local node.

**`ERR-31488`** · `0x31488387` · `qpERR_ABORT_QDSD_TOO_MANY_SOURCE_NODES_FOR_RESHARDING` · [Back to contents](#contents)

- **Description:** There is more than one source node for resharding.
- **Cause:** There must be one source node for resharding.
- **Action:** Check the number of source nodes.

**`ERR-31489`** · `0x31489388` · `qpERR_ABORT_QDSD_NOT_EXIST_OBJECT_NAME_FOR_RESHARDING` · [Back to contents](#contents)

- **Description:** Object name for resharding is NULL due to unexpected internal error.
- **Cause:** Object name for resharding is NULL due to unexpected internal error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-3148A`** · `0x3148a389` · `qpERR_ABORT_QDSD_TOO_FEW_NODES_FOR_RESHARDING` · [Back to contents](#contents)

- **Description:** Insufficient number of nodes for resharding.
- **Cause:** Cannot reshard when the number of nodes is less than 2.
- **Action:** Check the number of nodes for resharding.

**`ERR-3148B`** · `0x3148b38a` · `qpERR_ABORT_QDSD_NOT_SUPPORT_REMOVE_SHARD_TABLE_WITH_DEFAULT_NODE` · [Back to contents](#contents)

- **Description:** Shard table with default node cannot be removed in shard object.
- **Cause:** Shard table with default node cannot be removed in shard object.
- **Action:** Check if the table has default node.

**`ERR-3148C`** · `0x3148c38b` · `qpERR_ABORT_QDSD_SAME_NODE_NAME` · [Back to contents](#contents)

- **Description:** Unable to reshard, because source node name and destination node name are the same. &lt;0%s&gt;: &lt;1%s&gt;.
- **Cause:** Unable to reshard when source node name and destination node name are same.
- **Action:** Check the source node name and destination node name.

**`ERR-3148D`** · `0x3148d38c` · `qpERR_ABORT_QDSD_TOO_MANY_REPLICA_SETS` · [Back to contents](#contents)

- **Description:** Unable to reshard, because there are several replica sets for the same SMN.
- **Cause:** The number of replica sets for the same SMN must be one for resharding.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-3148E`** · `0x3148e38d` · `qpERR_ABORT_QDSD_INVALID_REPLICA_SET_INFO` · [Back to contents](#contents)

- **Description:** Replica set information is invalid.
- **Cause:** Replica set information is invalid.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-3148F`** · `0x3148f38e` · `qpERR_ABORT_QDSD_TRANSACTION_COMMIT_ERROR` · [Back to contents](#contents)

- **Description:** Transaction commit fails due to unexpected internal error.
- **Cause:** Transaction commit fails due to unexpected internal error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-31490`** · `0x3149038f` · `qpERR_ABORT_QDSD_INVALID_PROPERTY_FOR_SHARDING` · [Back to contents](#contents)

- **Description:** Invalid property value for sharding. &lt;0%s&gt;.
- **Cause:** Invalid property value for sharding.
- **Action:** Check the property value.

**`ERR-31491`** · `0x31491390` · `qpERR_ABORT_QDSD_SHARD_NOT_SAME_CLUSTER_META_DATA_SMN` · [Back to contents](#contents)

- **Description:** Unable to execute SHARD DDL, because the cluster meta SMN(&lt;0%lu&gt;) is different from the data SMN(&lt;1%lu&gt;).
- **Cause:** Unable to execute SHARD DDL, because the cluster meta SMN is different from the data SMN.
- **Action:** Check the node metadata and the cluster meta information.

**`ERR-31492`** · `0x314922ed` · `qpERR_ABORT_QDC_CANNOT_CHANGE_AUTOCOMMIT_IN_SHARD_ENV` · [Back to contents](#contents)

- **Description:** AUTO_COMMIT property cannot be changed to "1" in shard environment.
- **Cause:** AUTO_COMMIT property cannot be changed to "1" in shard environment.
- **Action:** Do not attempt to change AUTO_COMMIT property to "1" in shard environment.

**`ERR-31493`** · `0x31493391` · `qpERR_ABORT_QDSD_INVALID_FAILOVER_NODE_NAME` · [Back to contents](#contents)

- **Description:** Failed to failover, because the target node name is same as local node name. (Node Name : &lt;0%s&gt;).
- **Cause:** Unable to failover when target node name and local node name are same.
- **Action:** Check the target node name.

**`ERR-31494`** · `0x31494392` · `qpERR_ABORT_QDSD_SHARD_KEY_MAX_VALUE_TOO_LONG` · [Back to contents](#contents)

- **Description:** The shard key value is too long.
- **Cause:** The length of the shard key exceeds 100 characters.
- **Action:** Refer to the sharding manual to verify the permissible length of the shard key value.

**`ERR-31495`** · `0x31495393` · `qpERR_ABORT_QDSD_SHARD_OBJECT_NOT_FOUND` · [Back to contents](#contents)

- **Description:** The specified shard object [&lt;0%s&gt;.&lt;1%s&gt;] is not found.
- **Cause:** The table is not found in shard metadata(SYS_SHARD.OBJECTS_).
- **Action:** Check if the table is a shard object or not.

**`ERR-31496`** · `0x31496394` · `qpERR_ABORT_QDSD_ZKC_ALREADY_CONNECTED` · [Back to contents](#contents)

- **Description:** The connection to the sharding cluster already exists.
- **Cause:** The node is already connected to the ZooKeeper.
- **Action:** Check the node status.

**`ERR-31497`** · `0x31497395` · `qpERR_ABORT_QDSD_NOT_SUPP_CLONE_RESHRD` · [Back to contents](#contents)

- **Description:** The clone shard object cannot be the target for resharding.
- **Cause:** The table list includes a clone shard objects, which is not supported in resharding.
- **Action:** Check if the table list includes a clone shard object. Retry after removing the clone shard object from the table list for resharding.

**`ERR-31498`** · `0x31498396` · `qpERR_ABORT_QDSD_SHARD_NOT_JOIN` · [Back to contents](#contents)

- **Description:** The shard node has not yet been joined to the sharding cluster.
- **Cause:** Status of the shard node is not joined.
- **Action:** Check the shard node status and execute a shard DDL to join.

**`ERR-31499`** · `0x314992ee` · `qpERR_ABORT_QDC_GCTX_NOT_ALLOW` · [Back to contents](#contents)

- **Description:** Global Consistent Transaction level is only supported by DBVM sharding.
- **Cause:** Global Consistent Transaction level is only supported by DBVM sharding.
- **Action:** Use another Global Transaction level.

**`ERR-3149A`** · `0x3149a397` · `qpERR_ABORT_QDSD_EXIST_NOT_FAILEDOVER_DEADNODE` · [Back to contents](#contents)

- **Description:** Failed to run failback because there are failed nodes that has not failed over.
- **Cause:** There are failed nodes that has not failed over.
- **Action:** Execute failover SHARD DDL for the failed nodes before failback.

**`ERR-3149B`** · `0x3149b2f2` · `qpERR_ABORT_QDM_USABLE_NOT_SUPPORT_OBJECT` · [Back to contents](#contents)

- **Description:** Cannot change the usable state of objects other than user tables.
- **Cause:** An attempt was made to change the usable state of an object other than a user table.
- **Action:** Do not attempt to change the usable state of an object other than a user table.

**`ERR-3149C`** · `0x3149c115` · `qpERR_ABORT_QDB_NO_SHARD_TABLE` · [Back to contents](#contents)

- **Description:** Unable to change the usable state for the none shard table.
- **Cause:** It is possible to change the usable state only for the shard table.
- **Action:** Check if the table is a shard table.

**`ERR-3149D`** · `0x3149d1e8` · `qpERR_ABORT_QMV_TABLE_WRITE_DENIED` · [Back to contents](#contents)

- **Description:** Unable to write to the clone table &lt;0%s&gt;.: &lt;1%s&gt;.
- **Cause:** Write operation can be only executed on a clone table when the transaction is executed with the GLOBAL_CONSISTENT_TRANSACTION in a joined shard node.
- **Action:** Check the global transaction level and the status of the shard node.

**`ERR-3149E`** · `0x3149e1e9` · `qpERR_ABORT_QMV_BAK_TABLE_WRITE_DENIED` · [Back to contents](#contents)

- **Description:** Unable to write to backup tables.
- **Cause:** Backup tables cannot be inserted, deleted, or updated.
- **Action:** Check the name and type of the table.

**`ERR-3149F`** · `0x3149f1f6` · `qpERR_ABORT_QMX_TABLE_PARTITION_UNUSABLE` · [Back to contents](#contents)

- **Description:** Unable to access to the table or the partition &lt;0%s&gt;, which of state is unusable.
- **Cause:** The table or the partition is unusable state.
- **Action:** Check if the state of tables or partitions is usable.

**`ERR-314A0`** · `0x314a0116` · `qpERR_ABORT_QDB_BOUND_HIGHER_THAN_LAST_PARTITION` · [Back to contents](#contents)

- **Description:** Partition bound must higher than that of the last partition.
- **Cause:** Partition bound specified in DDL did not collate higher than that of the table's last partition.
- **Action:** Check bound of table's last partition.

**`ERR-314A1`** · `0x314a1117` · `qpERR_ABORT_QDB_TOO_MANY_ADD_CONDITION_VALUE` · [Back to contents](#contents)

- **Description:** Too many add condition values.
- **Cause:** The number of add condition values should be less than or equal to the number of partition key columns.
- **Action:** Check the add condition values.

**`ERR-314A2`** · `0x314a2118` · `qpERR_ABORT_QDB_CANNOT_ADD_PARTITION_ON_NONE_RANGE_PART_TABLE` · [Back to contents](#contents)

- **Description:** Cannot add a partition to a non-range partitioned table.
- **Cause:** Unable to add a partition to a non-range partitioned table.
- **Action:** Check the partitioning method or check syntax of the statement.

**`ERR-314A3`** · `0x314a31ea` · `qpERR_ABORT_QMV_CLONE_TABLE_WRITE_DENIED` · [Back to contents](#contents)

- **Description:** Unable to write to the clone table in PSM when executed locally. [&lt;0%s&gt;].
- **Cause:** A clone table cannot be written in PSM when executed locally.
- **Action:** A clone table should be written in PSM when executed globally.

**`ERR-314A4`** · `0x314a4398` · `qpERR_ABORT_QDSD_TOO_MANY_SESSION` · [Back to contents](#contents)

- **Description:** The shard &lt;0%s&gt; DDL cannot be executed because another session is connected.
- **Cause:** The shard DDL joining the cluster cannot be executed it when there is another session.
- **Action:** Close another session and try again.

**`ERR-314A5`** · `0x314a5399` · `qpERR_ABORT_QDSD_SHARD_DDL_TRY_WITH_SHARD_CLI` · [Back to contents](#contents)

- **Description:** The shard DDL cannot be executed with a shard CLI connection.
- **Cause:** The shard DDL cannot be executed with a shard CLI connection.
- **Action:** Connect with ODBC or isql and execute the shard DDL again.

**`ERR-314A6`** · `0x314a639a` · `qpERR_ABORT_QDSD_DROP_FORCE_DETECTED` · [Back to contents](#contents)

- **Description:** Unable to fail back because one or more failed over nodes were removed by the DROP FORCE operation.
- **Cause:** One or more failed over nodes were removed by the DROP FORCE operation.
- **Action:** Use FAILBACK SYNC syntax instead of FAILBACK syntax.

**`ERR-314A7`** · `0x314a739b` · `qpERR_ABORT_QDSD_TARGET_NODE_NOT_FAILED_OVER` · [Back to contents](#contents)

- **Description:** DROP FORCE cannot be executed because the target node was not failed over.
- **Cause:** The target node was not failed over.
- **Action:** Fail over the target node before executing DROP FORCE.

**`ERR-314A8`** · `0x314a839c` · `qpERR_ABORT_QDSD_DROPFORCE_NOT_MY_TURN` · [Back to contents](#contents)

- **Description:** DROP FORCE cannot be executed because the target node is not the node most recently failed over.
- **Cause:** DROP FORCE can only be executed by the most recently failed over node.
- **Action:** Fail over the target node or switch the target node.

**`ERR-314A9`** · `0x314a939d` · `qpERR_ABORT_QDSD_EXIST_NOT_FAILEDOVER_DEADNODE_DROPFORCE` · [Back to contents](#contents)

- **Description:** The target node has to be failed over to execute DROP FORCE.
- **Cause:** The target node was not failed over.
- **Action:** Execute ALTER DATABASE SHARD FAILOVER on the target node.

**`ERR-314AA`** · `0x314aa379` · `qpERR_ABORT_QDQ_USE_QUEUE_TABLE_IN_DISK_TABLESPACE` · [Back to contents](#contents)

- **Description:** Failed to create queue table in disk tablespace.
- **Cause:** Cannot create queue table in disk tablespace.
- **Action:** Create queue table in memory tablespace or volatile tablespace.

**`ERR-341FE`** · `0x341fe1f0` · `qpERR_REBUILD_QMX_TOO_OLD_PLANTREE` · [Back to contents](#contents)

- **Description:** The plan tree is too old.
- **Cause:** The plan tree is too old.
- **Action:** No action is necessary. The plan tree will be automatically recompiled.

**`ERR-34247`** · `0x34247256` · `qpERR_REBUILD_QCI_PROC_INVALID` · [Back to contents](#contents)

- **Description:** A procedure or function was invalidated during execution.
- **Cause:** A procedure or function has been invalidated.
- **Action:** Recompile the required procedure or function again.

**`ERR-34249`** · `0x34249258` · `qpERR_REBUILD_QCI_EXEC` · [Back to contents](#contents)

- **Description:** The statement failed during execution.
- **Cause:** The statement failed during execution.
- **Action:** No action is necessary. The statement will be automatically rebuilt.

**`ERR-342AA`** · `0x342aa241` · `qpERR_REBUILD_QCU_RESOURCE_BUSY` · [Back to contents](#contents)

- **Description:** Resource busy.
- **Cause:** The resource is busy.
- **Action:** No action is necessary.

**`ERR-342D3`** · `0x342d334c` · `qpERR_REBUILD_TRIGGER_INVALID` · [Back to contents](#contents)

- **Description:** A trigger was invalidated during execution.
- **Cause:** A trigger has been invalidated.
- **Action:** Recompile the trigger again.

### 4.5. MM

Main module: server startup, connections, sessions, protocol, and shared resources. Module codes start with `0x4`.

**`ERR-4000F`** · `0x4000f001` · `mmERR_FATAL_LOAD_MSB_ERROR` · [Back to contents](#contents)

- **Description:** Unable to load the message file &lt;0%s&gt;.
- **Cause:** The system failed to find a "msb" file or open the file.
- **Action:** Please make sure that the "msb" file is in the "msg" directory.

**`ERR-40013`** · `0x40013002` · `mmERR_FATAL_MAXHANDLE_ERROR` · [Back to contents](#contents)

- **Description:** Unable to get the maximum number of file handles.
- **Cause:** It is impossible to retrieve the maximum number of file descriptors allowed for this system.
- **Action:** Please send a bug report to the vendor.

**`ERR-4001B`** · `0x4001b003` · `mmERR_FATAL_SETLIMIT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the setlimit() system function.
- **Cause:** An error occurred while invoking the setlimit() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-4001C`** · `0x4001c004` · `mmERR_FATAL_GETLIMIT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the getlimit() system function.
- **Cause:** An error occurred while invoking the getlimit() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-40028`** · `0x40028005` · `mmERR_FATAL_FLOCK_INIT` · [Back to contents](#contents)

- **Description:** Failed to invoke the flock_init() system function [&lt;0%s&gt;].
- **Cause:** The flock_init() system call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-40029`** · `0x40029007` · `mmERR_FATAL_FLOCK_TRYWRLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the flock_trywrlock() system function.
- **Cause:** The flock_trywrlock() system call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-4002A`** · `0x4002a009` · `mmERR_FATAL_FLOCK_UNLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the flock_unlock() system function.
- **Cause:** The flock_unlock() system call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-40052`** · `0x40052019` · `mmERR_FATAL_THREAD_CONDITION_INIT` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_init() system function.
- **Cause:** The system failed to invoke cond_init().
- **Action:** Please send a bug report to the vendor.

**`ERR-40053`** · `0x4005301a` · `mmERR_FATAL_THREAD_CONDITION_SIGNAL` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_signal() system function.
- **Cause:** The system failed to invoke cond_signal().
- **Action:** Please send a bug report to the vendor.

**`ERR-40054`** · `0x4005401b` · `mmERR_FATAL_THREAD_CONDITION_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_destroy() system function.
- **Cause:** Use of invalid condition value.
- **Action:** Please send a bug report to the vendor.

**`ERR-4005B`** · `0x4005b006` · `mmERR_FATAL_FLOCK_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to invoke the flock_destroy() system function [&lt;0%s&gt;].
- **Cause:** The flock_destroy() system call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-4005D`** · `0x4005d008` · `mmERR_FATAL_FLOCK_WRLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the flock_wrlock() system function.
- **Cause:** The flock_wrlock() system call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-40060`** · `0x40060021` · `mmERR_FATAL_OSFileSizeLimit_ERROR` · [Back to contents](#contents)

- **Description:** The maximum file size of the OS is less than that specified in the property. Decrease the file size property.
- **Cause:** The maximum file size of the OS is less than that specified in the property.
- **Action:** Please decrease the file size property.

**`ERR-40068`** · `0x40068023` · `mmERR_FATAL_THREAD_CONDITION_WAIT` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_wait() system function.
- **Cause:** The system failed to invoke the cond_wait() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-4006A`** · `0x4006a024` · `mmERR_FATAL_THREAD_CONDITION_BROADCAST` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_broadcast() system function.
- **Cause:** The system failed to invoke the cond_broadcast() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-4006C`** · `0x4006c025` · `mmERR_FATAL_SOCKET_CREATE_FAILED` · [Back to contents](#contents)

- **Description:** Unable to create socket.
- **Cause:** Unable to create a socket.
- **Action:** Too many files are open. Please change the system parameter.

**`ERR-4006D`** · `0x4006d026` · `mmERR_FATAL_SOCKET_BIND_FAILED` · [Back to contents](#contents)

- **Description:** Unable to bind socket.
- **Cause:** Either the port is already bound or it is impossible to bind the port due to a system limitation.
- **Action:** Please use another port.

**`ERR-40085`** · `0x40085032` · `mmERR_FATAL_PASSWORD_FILE_ERROR` · [Back to contents](#contents)

- **Description:** Password file open error.
- **Cause:** Password file open error.
- **Action:** Plase check your environment.

**`ERR-400B9`** · `0x400b905c` · `mmERR_FATAL_ThrCondWait` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_wait() system function.
- **Cause:** Invalid condition value or invalid mutex.
- **Action:** Please send a bug report to the vendor.

**`ERR-400E2`** · `0x400e207c` · `mmERR_FATAL_THREAD_CREATE_FAILED` · [Back to contents](#contents)

- **Description:** Unable to create thread.
- **Cause:** The system failed to create threads.
- **Action:** Please send a bug report to the vendor.

**`ERR-400E5`** · `0x400e507f` · `mmERR_FATAL_MUTEX_INIT` · [Back to contents](#contents)

- **Description:** Unable to initialize a mutex.
- **Cause:** The system failed to initialize a mutex.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-400E6`** · `0x400e6080` · `mmERR_FATAL_LATCH_INIT` · [Back to contents](#contents)

- **Description:** Unable to initialize a latch.
- **Cause:** The system failed to initialize a latch.
- **Action:** Check the call stack from the trace log and contact DBVM support.

**`ERR-4102C`** · `0x4102c00a` · `mmERR_ABORT_IDN_MISMATCH_ERROR` · [Back to contents](#contents)

- **Description:** Incompatible NLS between the client(&lt;0%s&gt;) and the server(&lt;1%s&gt;).
- **Cause:** The NLS of the client is different from the one supported by the server.
- **Action:** Use the same NLS as the server NLS.

**`ERR-4102D`** · `0x4102d00b` · `mmERR_ABORT_NO_USER_ERROR` · [Back to contents](#contents)

- **Description:** Invalid user.
- **Cause:** The user is not registered in the database.
- **Action:** Use a user who is registered in the database.

**`ERR-4102E`** · `0x4102e00c` · `mmERR_ABORT_INVALID_PASSWORD_ERROR` · [Back to contents](#contents)

- **Description:** Invalid password.
- **Cause:** The password is incorrect.
- **Action:** Enter the correct password for the user.

**`ERR-41033`** · `0x4103300d` · `mmERR_ABORT_INVALID_ERROR` · [Back to contents](#contents)

- **Description:** Invalid communication protocol.
- **Cause:** Code based on an invalid protocol has been found.
- **Action:** Verify the version of library that is used by the client.

**`ERR-41035`** · `0x4103500e` · `mmERR_ABORT_ALREADY_CONNECT_ERROR` · [Back to contents](#contents)

- **Description:** Already connected to a session.
- **Cause:** A new connection has been requested to an already connected session.
- **Action:** Verify the client code.

**`ERR-41039`** · `0x4103900f` · `mmERR_ABORT_INSUFFICIENT_QUERY_ERROR` · [Back to contents](#contents)

- **Description:** SQL statement too short.
- **Cause:** The message from the client did not appear to contain any SQL text.
- **Action:** Verify the SQL statement from the client. Check the error number from the trace log and contact DBVM support.

**`ERR-4103A`** · `0x4103a010` · `mmERR_ABORT_INVALID_STATEMENT_STATE_ERROR` · [Back to contents](#contents)

- **Description:** Invalid statement processing request.
- **Cause:** The request was invalid for the current state of the statement.
- **Action:** Check the client application.

**`ERR-4103C`** · `0x4103c011` · `mmERR_ABORT_INVALID_FETCH_ERROR` · [Back to contents](#contents)

- **Description:** Invalid SQL statement data fetch request.
- **Cause:** An invalid SQL statement fetch request has been detected.
- **Action:** Verify the SQL statement from the client.

**`ERR-4103F`** · `0x4103f012` · `mmERR_ABORT_TOO_MANY_STATEMENT` · [Back to contents](#contents)

- **Description:** There are too many allocated statements.
- **Cause:** Too many statements are allocated on this system.
- **Action:** Remove unused statements or increase system resources.

**`ERR-41040`** · `0x41040013` · `mmERR_ABORT_ADMIN_MODE_ONLY` · [Back to contents](#contents)

- **Description:** Unable to provide service while the server starts up.
- **Cause:** A request for service was made to the server while it was starting up.
- **Action:** Terminate all the clients while the server starts up.

**`ERR-41041`** · `0x41041014` · `mmERR_ABORT_ADMIN_ALREADY_RUNNING` · [Back to contents](#contents)

- **Description:** Another SYSDBA session is already running.
- **Cause:** A SYSDBA session is already running.
- **Action:** Terminate the SYSDBA session process and execute it again.

**`ERR-41043`** · `0x41043015` · `mmERR_ABORT_MMC_ACCESS_MODE` · [Back to contents](#contents)

- **Description:** Invalid access privileges.
- **Cause:** You do not have access privileges for the table.
- **Action:** Verify that you have access privileges for the table.

**`ERR-41047`** · `0x41047016` · `mmERR_ABORT_MMC_TRANSACTION_ALREADY_ACTIVE` · [Back to contents](#contents)

- **Description:** The transaction is already active.
- **Cause:** The transaction is already active.
- **Action:** Wait until the transaction is complete.

**`ERR-41048`** · `0x41048017` · `mmERR_ABORT_MMC_CANT_SET_TRANSACTION_IN_AUTOCOMMIT_MODE` · [Back to contents](#contents)

- **Description:** The transaction is already in auto-commit mode.
- **Cause:** The transaction is already in auto-commit mode.
- **Action:** Check that the transaction is in auto-commit mode.

**`ERR-41050`** · `0x41050018` · `mmERR_ABORT_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Operation not applicable.
- **Cause:** Operation not applicable.
- **Action:** Specify a valid parameter.

**`ERR-41057`** · `0x4105701c` · `mmERR_ABORT_MMC_CANT_LOCK_TABLE_IN_AUTOCOMMIT_MODE` · [Back to contents](#contents)

- **Description:** Unable to execute LOCK TABLE statement while the system is in auto-commit mode.
- **Cause:** The system tried to execute a LOCK TABLE statement while the system was in auto-commit mode.
- **Action:** When the system is in auto-commit mode, Remove the LOCK TABLE statement.

**`ERR-41059`** · `0x4105901d` · `mmERR_ABORT_NO_AVAILABLE_TASK` · [Back to contents](#contents)

- **Description:** Task pool overflow. Check properties.
- **Cause:** There are no more available tasks for service.
- **Action:** Increase the value of the MAX_CLIENT property and restart the database.

**`ERR-4105A`** · `0x4105a01e` · `mmERR_ABORT_OTHER_STATEMENT_REMAINS` · [Back to contents](#contents)

- **Description:** Several statements still open.
- **Cause:** There are a few opened statements.
- **Action:** Close all statements and retry the statement.

**`ERR-4105E`** · `0x4105e01f` · `mmERR_ABORT_BIND_COLUMN_COUNT_MISMATCH` · [Back to contents](#contents)

- **Description:** Mismatched bind column count.
- **Cause:** The number of host variables and the number of data items to bind to them are different.
- **Action:** Check client applications.

**`ERR-4105F`** · `0x4105f020` · `mmERR_ABORT_INVAILD_STACKCOUNT` · [Back to contents](#contents)

- **Description:** Invalid stack count.
- **Cause:** The stack count is too big or too small.
- **Action:** Set the stack count to be a positive integer less than 65536.

**`ERR-41061`** · `0x41061022` · `mmERR_ABORT_TOO_LONG_IDENTIFIER_NAME` · [Back to contents](#contents)

- **Description:** The length of the identifier is too long.
- **Cause:** Identifier too long.
- **Action:** Give the identifier a shorter name.

**`ERR-4106E`** · `0x4106e027` · `mmERR_ABORT_ADMIN_MODE_ERROR` · [Back to contents](#contents)

- **Description:** If ADMIN_MODE is activated, only the users SYS and SYSTEM_ can connect to the database with SYSDBA privileges. Verify that you have SYSDBA privileges.
- **Cause:** When ADMIN_MODE is on, only the SYS and SYSTEM_ users can connect to DB using the SYSDBA option.
- **Action:** Check ADMIN_MODE property.

**`ERR-41076`** · `0x41076028` · `mmERR_ABORT_MMI_NOT_IMPLEMENTED` · [Back to contents](#contents)

- **Description:** Not supported yet.
- **Cause:** Not supported yet.
- **Action:** Not supported yet.

**`ERR-4107A`** · `0x4107a029` · `mmERR_ABORT_STARTUP_PHASE_ERROR` · [Back to contents](#contents)

- **Description:** Unable to start up in the specified phase in the current state.
- **Cause:** It is impossible to start up in the specified phase in the current startup state.
- **Action:** Check the current startup phase.

**`ERR-4107B`** · `0x4107b02a` · `mmERR_ABORT_SHUTDOWN_MODE_ERROR` · [Back to contents](#contents)

- **Description:** Unable to shut down DBVM using the specified mode in the current state.
- **Cause:** It is impossible to shut down the server using the specified mode in the current state.
- **Action:** Check the current startup phase.

**`ERR-4107C`** · `0x4107c02b` · `mmERR_ABORT_INSUFFICIENT_PRIV` · [Back to contents](#contents)

- **Description:** Insufficient privileges. The user has to connect as SYSDBA.
- **Cause:** The user has to connect as SYSDBA.
- **Action:** Check your privileges.

**`ERR-4107D`** · `0x4107d02c` · `mmERR_ABORT_CREATE_DB_ERROR` · [Back to contents](#contents)

- **Description:** Failure to CREATE DATABASE.
- **Cause:** The system failed to create a database.
- **Action:** Check the error message.

**`ERR-4107E`** · `0x4107e02d` · `mmERR_ABORT_DROP_DB_ERROR` · [Back to contents](#contents)

- **Description:** Failure to DROP DATABASE.
- **Cause:** The system failed to drop a database.
- **Action:** Check the error message.

**`ERR-4107F`** · `0x4107f02e` · `mmERR_ABORT_ADMIN_MODE_PRIV` · [Back to contents](#contents)

- **Description:** Failure changing to ADMIN_MODE. Only SYS and SYSTEM_ users can change the current mode to ADMIN_MODE.
- **Cause:** Only the SYS and SYSTEM_ users can change the current mode to ADMIN_MODE.
- **Action:** Check the connected user.

**`ERR-41080`** · `0x4108002f` · `mmERR_ABORT_INVALID_SESSION_ID` · [Back to contents](#contents)

- **Description:** Invalid Session ID &lt;0%d&gt;.
- **Cause:** It is impossible to find the session ID. Use a valid session ID.
- **Action:** Verify that a session with the specified ID exists.

**`ERR-41082`** · `0x41082030` · `mmERR_ABORT_INTERNAL_SERVER_ERROR_ARG` · [Back to contents](#contents)

- **Description:** Internal server error (&lt;0%s&gt;).
- **Cause:** The system encountered an internal server error. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-41083`** · `0x41083031` · `mmERR_ABORT_NOT_UPDATE_PROPERTY` · [Back to contents](#contents)

- **Description:** A specified property does not exist or cannot be updated.
- **Cause:** A specified property does not exist or cannot be updated.
- **Action:** Check the property.

**`ERR-41087`** · `0x41087033` · `mmERR_ABORT_ADMIN_NOT_ACCEPTED` · [Back to contents](#contents)

- **Description:** Failed to connect through a non-SYSDBA channel.
- **Cause:** The user has to connect through a SYSDBA channel.
- **Action:** Change the connection channel type.

**`ERR-41088`** · `0x41088034` · `mmERR_ABORT_SERVER_PHASE_MISMATCHES_QUERY_TYPE` · [Back to contents](#contents)

- **Description:** Unable to execute the query in the current start-up phase.
- **Cause:** This query cannot be executed while the server is in the current state.
- **Action:** After proceeding to a suitable startup phase, try again.

**`ERR-41089`** · `0x41089035` · `mmERR_ABORT_MMC_DATE_FORMAT_LENGTH_EXCEED` · [Back to contents](#contents)

- **Description:** The length of the value of the DEFAULT_DATE_FORMAT property equals or exceeds the maximum length ( &lt;0%d&gt; ).
- **Cause:** DEFAULT_DATE_FORMAT string is too long.
- **Action:** Execute the ALTER SESSION statement with a valid DEFAULT_DATE_FORMAT string.

**`ERR-4108A`** · `0x4108a036` · `mmERR_ABORT_QUEUE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Queue not found.
- **Cause:** The queue is not in the queue manager. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-4108C`** · `0x4108c037` · `mmERR_ABORT_GETRLIMIT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the getrlimit() system function.
- **Cause:** An error occurred while invoking the getrlimit() function. This is an OS (system call error or library function) error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-4108D`** · `0x4108d038` · `mmERR_ABORT_OSFileSizeLimit_ERROR` · [Back to contents](#contents)

- **Description:** The maximum file size of the OS is less than that specified in the property. Decrease the file size property.
- **Cause:** The maximum file size of the OS is less than that specified in the property.
- **Action:** Decrease the file size property.

**`ERR-4108E`** · `0x4108e039` · `mmERR_ABORT_DATABASE_NAME_LENGTH_ERROR` · [Back to contents](#contents)

- **Description:** Invalid Database Name Length. Valid Database Name Length = 1 ~ &lt;0%d&gt;.
- **Cause:** The database name length is invalid.
- **Action:** Use a database name with a valid length.

**`ERR-4108F`** · `0x4108f03a` · `mmERR_ABORT_PAGE_RANGE_ERROR` · [Back to contents](#contents)

- **Description:** Invalid createdb initial size: &lt;0%lu&gt; bytes. Valid size range = &lt;1%lu&gt; ~ &lt;2%lu&gt; bytes.
- **Cause:** The initial DB size specified for database creation is invalid.
- **Action:** Specify an initial DB size within the valid range.

**`ERR-41090`** · `0x4109003b` · `mmERR_ABORT_DATABASE_NAME_ERROR` · [Back to contents](#contents)

- **Description:** Invalid Database Name. Check the properties and retry.
- **Cause:** Invalid database name.
- **Action:** Check the properties and retry.

**`ERR-41091`** · `0x4109103c` · `mmERR_ABORT_SHM_ALREADY_EXIST_ERROR` · [Back to contents](#contents)

- **Description:** Shared Memory Already Exist. Remove Shared Memory First.
- **Cause:** Shared memory already exists.
- **Action:** Remove shared memory first.

**`ERR-41098`** · `0x4109803d` · `mmERR_ABORT_STATEMENT_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Failure to find statement.
- **Cause:** It is impossible to find the statement. Use a valid statement.
- **Action:** Verify that the statement is valid.

**`ERR-41099`** · `0x4109903e` · `mmERR_ABORT_TOO_MANY_SESSION` · [Back to contents](#contents)

- **Description:** There are too many sessions.
- **Cause:** Too many sessions are connected to this system.
- **Action:** Disconnect unused sessions or increase the MAX_CLIENT property.

**`ERR-4109A`** · `0x4109a03f` · `mmERR_ABORT_SESSION_NOT_SPECIFIED` · [Back to contents](#contents)

- **Description:** Session is not specified in protocol.
- **Cause:** The session is not specified in the protocol. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-4109B`** · `0x4109b040` · `mmERR_ABORT_SESSION_NOT_CONNECTED` · [Back to contents](#contents)

- **Description:** Session is not connected.
- **Cause:** The session is not connected. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-4109C`** · `0x4109c041` · `mmERR_ABORT_INVALID_SESSION_PROPERTY` · [Back to contents](#contents)

- **Description:** Invalid session property.
- **Cause:** Invalid session property.
- **Action:** Use a valid session property.

**`ERR-4109D`** · `0x4109d042` · `mmERR_ABORT_INVALID_EXECUTE_OPTION` · [Back to contents](#contents)

- **Description:** Invalid execute option.
- **Cause:** Invalid execute option. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-4109E`** · `0x4109e043` · `mmERR_ABORT_INVALID_LOB_RANGE` · [Back to contents](#contents)

- **Description:** Invalid lob range.
- **Cause:** Invalid lob range.
- **Action:** Check the lob size and use a valid lob range.

**`ERR-4109F`** · `0x4109f044` · `mmERR_ABORT_INVALID_DATA_CONVERSION` · [Back to contents](#contents)

- **Description:** Invalid data conversion.
- **Cause:** Invalid data conversion. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410A0`** · `0x410a0045` · `mmERR_ABORT_INVALID_BIND_PARAMETER_NUMBER` · [Back to contents](#contents)

- **Description:** Invalid bind parameter number.
- **Cause:** Invalid number of binding parameters.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410A1`** · `0x410a1046` · `mmERR_ABORT_ADD_TASK_TIMED_OUT` · [Back to contents](#contents)

- **Description:** Add task timed out.
- **Cause:** A timeout occurred while attempting to add a task. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410A2`** · `0x410a2047` · `mmERR_ABORT_NUMERIC_PRECISION_OVERFLOW` · [Back to contents](#contents)

- **Description:** Numeric precision overflow.
- **Cause:** Numeric precision overflow.
- **Action:** Numeric precision overflow.

**`ERR-410A3`** · `0x410a3048` · `mmERR_ABORT_NUMERIC_SCALE_OVERFLOW` · [Back to contents](#contents)

- **Description:** Numeric scale overflow.
- **Cause:** Numeric scale overflow.
- **Action:** Numeric scale overflow.

**`ERR-410A5`** · `0x410a504a` · `mmERR_ABORT_INVALID_STATEMENT_FREE_MODE` · [Back to contents](#contents)

- **Description:** Invalid statement free mode.
- **Cause:** The client set an invalid free mode for the statement. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410A6`** · `0x410a604b` · `mmERR_ABORT_UNSUPPORTED_FETCHMOVE` · [Back to contents](#contents)

- **Description:** Unsupported fetch move operation.
- **Cause:** Unsupported fetch move operation. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410A9`** · `0x410a904f` · `mmERR_ABORT_INVALID_BIND_COLUMN_NUMBER` · [Back to contents](#contents)

- **Description:** Invalid bind column number.
- **Cause:** Invalid bind column number. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410AA`** · `0x410aa050` · `mmERR_ABORT_INVALID_XA_OPERATION` · [Back to contents](#contents)

- **Description:** Invalid XA operation.
- **Cause:** Invalid XA operation. This is an internal programming exception.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410AB`** · `0x410ab051` · `mmERR_ABORT_NUMERIC_CONVERSION_OVERFLOW` · [Back to contents](#contents)

- **Description:** Numeric conversion overflow.
- **Cause:** An overflow occurred while converting the numeric data type.
- **Action:** Use the correct numeric precision.

**`ERR-410AD`** · `0x410ad053` · `mmERR_ABORT_DATA_CONVERSION_OVERFLOW` · [Back to contents](#contents)

- **Description:** Data conversion overflow.
- **Cause:** Data conversion overflow.
- **Action:** The data cannot be stored in the database as this data type.

**`ERR-410AE`** · `0x410ae054` · `mmERR_ABORT_INVALID_PRECISION` · [Back to contents](#contents)

- **Description:** Invalid precision or length.
- **Cause:** Invalid precision or length.
- **Action:** Specify a suitable precision or length.

**`ERR-410AF`** · `0x410af055` · `mmERR_ABORT_PRECISION_MISMATCH` · [Back to contents](#contents)

- **Description:** Precision mismatch.
- **Cause:** Precision mismatch.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410B0`** · `0x410b0056` · `mmERR_ABORT_UNSUPPORTED_NETWORK_PROTOCOL` · [Back to contents](#contents)

- **Description:** Unsupported network protocol.
- **Cause:** Unsupported network protocol.
- **Action:** Use a supported network protocol.

**`ERR-410B1`** · `0x410b1057` · `mmERR_ABORT_INVALID_SESSION_STATE` · [Back to contents](#contents)

- **Description:** Invalid request in current session state.
- **Cause:** The request was invalid for the current session state.
- **Action:** Check the client application.

**`ERR-410B2`** · `0x410b2058` · `mmERR_ABORT_TASK_ALLOC_FAILED` · [Back to contents](#contents)

- **Description:** Task allocation failed.
- **Cause:** Task memory allocation failed.
- **Action:** Verify that enough memory is available.

**`ERR-410B6`** · `0x410b6059` · `mmERR_ABORT_DNMismatched` · [Back to contents](#contents)

- **Description:** The DNs (Distinguished Names) in the Server and User Certificates are different.("&lt;0%s&gt;" != "&lt;1%s&gt;").
- **Cause:** The DNs (Distinguished Names) in the server and user certificates are different.
- **Action:** Check both the server and client certificates.

**`ERR-410B7`** · `0x410b705a` · `mmERR_ABORT_INVALID_DATA_SIZE` · [Back to contents](#contents)

- **Description:** Invalid size of data to bind to a host variable [ Param ID = &lt;0%d&gt;, Data Type = &lt;1%s&gt;, Data Size = &lt;2%d&gt;, Declared Size of Host Variable = &lt;3%d&gt; ].
- **Cause:** The size of the data and the size of the host variable differ.
- **Action:** Check the size of the data to be bound to the host variable.

**`ERR-410B8`** · `0x410b805b` · `mmERR_ABORT_INVALID_SCALE_SIZE` · [Back to contents](#contents)

- **Description:** Invalid scale of data to bind to a host variable [ Scale Size = &lt;0%d&gt; , Declared Scale of Host Variable = &lt;1%d&gt; ].
- **Cause:** The scale of the data and the scale of the host variable differ.
- **Action:** Check the scale of the data to be bound to the host variable.

**`ERR-410BA`** · `0x410ba05d` · `mmERR_ABORT_NO_ALERTS_REGISTERED` · [Back to contents](#contents)

- **Description:** There are no alerts registered.
- **Cause:** There are no alerts registered.
- **Action:** Register alerts.

**`ERR-410BC`** · `0x410bc05e` · `mmERR_ABORT_NOT_EXIST_XID` · [Back to contents](#contents)

- **Description:** A specified XID does not exist.
- **Cause:** A specified XID does not exist.
- **Action:** Check the XID.

**`ERR-410BD`** · `0x410bd05f` · `mmERR_ABORT_INVALID_XA_SESSION` · [Back to contents](#contents)

- **Description:** Do after xa_open.
- **Cause:** This session is not an XA session.
- **Action:** Check the XID.

**`ERR-410BE`** · `0x410be060` · `mmERR_ABORT_NOT_ASSOCIATED_BRANCH` · [Back to contents](#contents)

- **Description:** A specified XID is not associated.
- **Cause:** A specified XID is not associated.
- **Action:** Check the XID.

**`ERR-410BF`** · `0x410bf061` · `mmERR_ABORT_INVALID_XA_STATE` · [Back to contents](#contents)

- **Description:** State transition error (curr:&lt;0%s&gt;).
- **Cause:** The function routine was invoked in an improper context.
- **Action:** Check the function routine.

**`ERR-410C0`** · `0x410c0062` · `mmERR_ABORT_XID_INUSE` · [Back to contents](#contents)

- **Description:** The specified XID is in use.
- **Cause:** The specified XID is in use.
- **Action:** Check the XID.

**`ERR-410C1`** · `0x410c1063` · `mmERR_ABORT_ALREADY_EXIST_XID` · [Back to contents](#contents)

- **Description:** The specified XID already exists.
- **Cause:** The specified XID already exists.
- **Action:** Check the XID.

**`ERR-410C2`** · `0x410c2064` · `mmERR_ABORT_INVALID_XID` · [Back to contents](#contents)

- **Description:** Invalid XID.
- **Cause:** The specified XID does not exist.
- **Action:** Check the XID.

**`ERR-410C3`** · `0x410c3065` · `mmERR_ABORT_NOT_ALLOWED_DCL` · [Back to contents](#contents)

- **Description:** A DCL SQL command is not allowed in an xa session.
- **Cause:** A DCL SQL statement is not allowed in a global transaction.
- **Action:** Do not use the DCL SQL command.

**`ERR-410C4`** · `0x410c4066` · `mmERR_ABORT_NOT_ALLOWED_DDL` · [Back to contents](#contents)

- **Description:** A DDL SQL command is not allowed in an xa session.
- **Cause:** The DBVM XA application cannot execute any DDL SQL statements.
- **Action:** Do not use the DDL SQL command.

**`ERR-410C5`** · `0x410c5067` · `mmERR_ABORT_SERVER_ALREADY_STARTED` · [Back to contents](#contents)

- **Description:** The server is already started.
- **Cause:** The server is already started.
- **Action:** Stop the server.

**`ERR-410C6`** · `0x410c6068` · `mmERR_ABORT_ATOMIC_EXECUTE_ERROR` · [Back to contents](#contents)

- **Description:** Atomic Execute Error.
- **Cause:** Atomic execute error.
- **Action:** Check the data or the statement.

**`ERR-410C7`** · `0x410c7069` · `mmERR_ABORT_DATABASE_NAME_ASCII_ERROR` · [Back to contents](#contents)

- **Description:** Invalid Character Set for Database Name.
- **Cause:** Invalid database name character set.
- **Action:** Use an ASCII character set for the database name.

**`ERR-410C9`** · `0x410c906a` · `mmERR_ABORT_REMOTE_SYSDBA_NOT_ALLOWED` · [Back to contents](#contents)

- **Description:** Remote access as SYSDBA not allowed.
- **Cause:** The REMOTE_SYSDBA_ENABLE property is set to 0.
- **Action:** Set the REMOTE_SYSDBA_ENABLE property to 1.

**`ERR-410CB`** · `0x410cb06b` · `mmERR_ABORT_MMC_NOT_SUPPORT_REPL_MODE` · [Back to contents](#contents)

- **Description:** This replication mode is not supported at the session level.
- **Cause:** The replication modes (EAGER, ACKED, LAZY) do not pertain to sessions.
- **Action:** No action is necessary.

**`ERR-410CC`** · `0x410cc06c` · `mmERR_ABORT_NullSourceData` · [Back to contents](#contents)

- **Description:** "NULL source data were found when converting from MT source data to CM data.".
- **Cause:** Conversion failed because the source data received as an argument was NULL. This is an internal error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410CD`** · `0x410cd06d` · `mmERR_ABORT_InvalidMantissaLength` · [Back to contents](#contents)

- **Description:** "The mantissa length ( &lt;0%d&gt; ) of the source data exceeds the maximum mantissa length.".
- **Cause:** Conversion failed because the data type value was invalid.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410CE`** · `0x410ce06e` · `mmERR_ABORT_InvalidArrayBinds` · [Back to contents](#contents)

- **Description:** "Array binding is not permitted with SELECT statements.".
- **Cause:** An attempt was made to bind an array when executing a SELECT statement.
- **Action:** Do not attempt to bind an array when executing a SELECT statement.

**`ERR-410CF`** · `0x410cf06f` · `mmERR_ABORT_TOO_MANY_STATEMENTS_IN_THE_SESSION` · [Back to contents](#contents)

- **Description:** There are too many statements in the session.
- **Cause:** Too many statements have been allocated to this session.
- **Action:** Change the value of the MAX_STATEMENTS_PER_SESSION property or remove unused statements.

**`ERR-410D0`** · `0x410d0070` · `mmERR_ABORT_STATEMENT_NUMBER_EXCEEDS_INPUT_VALUE` · [Back to contents](#contents)

- **Description:** The number of allocated statements exceeds the input maximum value.
- **Cause:** The number of allocated statements exceeds the input maximum value.
- **Action:** Enter a larger maximum value.

**`ERR-410D1`** · `0x410d1071` · `mmERR_ABORT_TOO_LONG_PASSWORD_ERROR` · [Back to contents](#contents)

- **Description:** Password too long.
- **Cause:** The input password exceeded the maximum allowable length.
- **Action:** Enter a shorter password.

**`ERR-410D2`** · `0x410d204d` · `mmERR_ABORT_FETCH_OUT_OF_SEQ` · [Back to contents](#contents)

- **Description:** Fetch out of sequence.
- **Cause:** A fetch was attempted using a cursor that is no longer valid.
- **Action:** Do not execute the COMMIT or ROLLBACK statement in a fetch loop.

**`ERR-410D3`** · `0x410d3072` · `mmERR_ABORT_MMC_TIMEZONE_LENGTH_EXCEED` · [Back to contents](#contents)

- **Description:** TIME_ZONE string too long.
- **Cause:** The length of the TIME_ZONE property exceeds the maximum length.
- **Action:** Execute the ALTER SESSION statement with a valid TIME_ZONE string.

**`ERR-410D4`** · `0x410d4073` · `mmERR_ABORT_EXCEEDS_DEDICATED_THREAD_MAX_COUNT` · [Back to contents](#contents)

- **Description:** The number of dedicated threads exceeds the maximum limit.
- **Cause:** The number of dedicated threads exceeds the maximum limit.
- **Action:** Change the value of the DEDICATED_THREAD_MAX_COUNT property.

**`ERR-410D5`** · `0x410d5074` · `mmERR_ABORT_FAIL_TO_ESTABLISH_CONNECTION` · [Back to contents](#contents)

- **Description:** Client unable to establish connection. (&lt;0%s&gt;).
- **Cause:** An attempt to connect as a normal user failed.
- **Action:** Try to connect as sysdba.

**`ERR-410D6`** · `0x410d6075` · `mmERR_ABORT_SHUTDOWN_NOT_SUPPORTED_VIA_IPC` · [Back to contents](#contents)

- **Description:** Not Supported via IPC.
- **Cause:** Executing the command via IPC is not supported.
- **Action:** Try connecting via UNIXDOMAIN. 'SHUTDOWN EXIT' can be executed via IPC.

**`ERR-410D8`** · `0x410d8076` · `mmERR_ABORT_DBMS_NOT_FOUND` · [Back to contents](#contents)

- **Description:** DB not found : &lt;0%s&gt;.
- **Cause:** The specified database does not exist.
- **Action:** Verify that the specified database exists.

**`ERR-410DD`** · `0x410dd078` · `mmERR_ABORT_EXCEEDS_MAX_SESSION` · [Back to contents](#contents)

- **Description:** The number of generable sessions is set at a larger value than the maximum value of MAX_CLIENT.
- **Cause:** The number of generable sessions is set at a larger value than the maximum value of MAX_CLIENT.
- **Action:** Decrease the value of the JOB_THREAD_COUNT or the MAX_CLIENT property.

**`ERR-410E3`** · `0x410e307d` · `mmERR_ABORT_DISABLED_TCP_USER` · [Back to contents](#contents)

- **Description:** The user cannot connect using TCP.
- **Cause:** This user cannot connect using TCP.
- **Action:** Please connect using SSL/UNIX domain/IPC. JAVA users can change the connection method in the application (for iSQL, change the value of the iSQL_CONNECTION environment variable).

**`ERR-410E4`** · `0x410e407e` · `mmERR_ABORT_GET_IPV6_INFO` · [Back to contents](#contents)

- **Description:** Failed to get IPV6 infomation.
- **Cause:** Failed to get IPv6 information.
- **Action:** Contact DBVM support.

**`ERR-410E7`** · `0x410e7081` · `mmERR_ABORT_VALUE_LENGTH_EXCEED` · [Back to contents](#contents)

- **Description:** The length of the value set for &lt;0%s&gt; exceeds the limit ( &lt;1%d&gt; ).
- **Cause:** Input value is too long.
- **Action:** Verify that the length of the input value does not exceed the limit.

**`ERR-410E8`** · `0x410e8082` · `mmERR_ABORT_InvalidProcedure` · [Back to contents](#contents)

- **Description:** The ARRAY INSERT statement cannot be used with a SELECT statement that returns a ResultSet in stored procedures.
- **Cause:** The stored procedure contains both the ARRAY INSERT statement and a SELECT statement that returns a ResultSet.
- **Action:** Verify that the stored procedure does not contain both the ARRAY INSERT statement and a SELECT statement that returns a ResultSet.

**`ERR-410E9`** · `0x410e9083` · `mmERR_ABORT_IP_ACL_DENIED` · [Back to contents](#contents)

- **Description:** Connection is not permitted by the ACCESS_LIST: &lt;0%s&gt; ( IP : &lt;1%s&gt; ).
- **Cause:** ACCESS_LIST is set DENY.
- **Action:** Check and modify to PERMIT on the ACCESS_LIST.

**`ERR-410EA`** · `0x410ea084` · `mmERR_ABORT_INVALID_DATA_TYPE` · [Back to contents](#contents)

- **Description:** Invalid type of data to bind to a host variable [ Param ID = &lt;0%d&gt;, Data Type = &lt;1%d&gt; ].
- **Cause:** The data type to be bound is not valid.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-410EB`** · `0x410eb085` · `mmERR_ABORT_NO_SESSION_TO_CLOSE` · [Back to contents](#contents)

- **Description:** The session to close cannot be found.
- **Cause:** No session to close exists anymore.
- **Action:** Ascertain ID, user, and status of the session in V$SESSION.

**`ERR-410EC`** · `0x410ec086` · `mmERR_ABORT_CANNOT_CLOSE_SELF_SESSION` · [Back to contents](#contents)

- **Description:** The self-accessed session cannot be closed.
- **Cause:** Closing the session is impossible since it is currently being accessed.
- **Action:** Re-close the session after identifying the session ID.

**`ERR-410ED`** · `0x410ed087` · `mmERR_ABORT_SESSION_CLOSE_NOT_PERMITTED` · [Back to contents](#contents)

- **Description:** Failed to close the session(s). Permission denied.
- **Cause:** The authority for closing a session is the responsibility of SYS user.
- **Action:** Login as SYS user then close the session.

**`ERR-410EE`** · `0x410ee088` · `mmERR_ABORT_INVALID_ACCESS_LIST_FILE` · [Back to contents](#contents)

- **Description:** Failed to open or close the access list file : &lt;0%s&gt; - &lt;1%s&gt;.
- **Cause:** The ACCESS_LIST_FILE property is led to an invalid file.
- **Action:** 1. Check to verify whether the file ACCESS_LIST_FILE property leads exists or not. - 2. Check the error number in the trace log file.

**`ERR-410EF`** · `0x410ef089` · `mmERR_ABORT_EXCEEDED_ACCESS_LIST_COUNT_LIMIT` · [Back to contents](#contents)

- **Description:** The access list file has items exceeding the maximum limit.
- **Cause:** The number of items in the access list file exceed the maximum limit which is 1024.
- **Action:** Reduce the number of access list items to be less than the maximum limit.

**`ERR-410F0`** · `0x410f008a` · `mmERR_ABORT_RELOAD_ACL_NOT_PERMITTED` · [Back to contents](#contents)

- **Description:** Failed to reload the access list.
- **Cause:** The ACCESS_LIST_FILE property is omitted or disabled.
- **Action:** Enable the ACCESS_LIST_FILE property and reboot the DBMS.

**`ERR-410F1`** · `0x410f108b` · `mmERR_ABORT_INVALID_ACCESS_LIST_VALUE` · [Back to contents](#contents)

- **Description:** The value of ACCESS_LIST is not acceptable : (Line &lt;0%d&gt;) &lt;1%s&gt;.
- **Cause:** The data in the access list file is not compatible with the specified ACCESS_LIST format.
- **Action:** Modify the data to comply with the ACCESS_LIST format.

**`ERR-410F2`** · `0x410f208c` · `mmERR_ABORT_INVALID_SNAPSHOT_SCN` · [Back to contents](#contents)

- **Description:** This is a snapshot SCN which cannot execute SELECT.
- **Cause:** SCN cannot execute SELECT through a snapshot if SCN has been changed # by a DDL occurred on a relevant table or iLoader is executed by creating a new # table after starting the snapshot.
- **Action:** Re-start the snapshot(ALTER DATABASE BEGIN SNAPSHOT;) after terminating the snapshot currently running(ALTER DATABASE END SNAPSHOT;).

**`ERR-410F3`** · `0x410f308d` · `mmERR_ABORT_INVALID_BEGIN_SNAPSHOT` · [Back to contents](#contents)

- **Description:** Snapshot cannot be started since an iLoader session exists.
- **Cause:** An iLoader session exists. Snapshot is unable to run since it might affect the existing iLoader session.
- **Action:** Terminate the current iLoader session, and then re-start to start the snapshot.

**`ERR-410F4`** · `0x410f408e` · `mmERR_ABORT_INVALID_SNAPSHOT_THRESHOLD` · [Back to contents](#contents)

- **Description:** Snapshot cannot be working since the database exceeds maximum threshold value.
- **Cause:** Snapshot cannot be able to run since the capacity of memory or disk undo space has exceeded the maximum threshold value.
- **Action:** Adjust the property value of SNAPSHOT_MEM_THRESHOLD, SNAPSHOT_DISK_UNDO_THRESHOLD after checking the amount of memory use and undo space in V$SNAPSHOT to secure space for the maximum threshold value.

**`ERR-410F5`** · `0x410f508f` · `mmERR_ABORT_BEGIN_SNAPSHOT` · [Back to contents](#contents)

- **Description:** Snapshot has already been being started.
- **Cause:** There should be no snapshot being executed in order to start the snapshot.
- **Action:** Re-start (ALTER DATABASE BEGIN SNAPSHOT;)the snapshot after terminating(ALTER DATABASE END SNAPSHOT;) the snapshot which is currently running.

**`ERR-410F6`** · `0x410f6090` · `mmERR_ABORT_END_SNAPSHOT` · [Back to contents](#contents)

- **Description:** Snapshot has been ended.
- **Cause:** Snapshot has already been ended.
- **Action:** Retry after executing the statement ALTER DATABASE END SNAPSHOT.

**`ERR-410F7`** · `0x410f7091` · `mmERR_ABORT_INVALID_WORKING_SNAPSHOT` · [Back to contents](#contents)

- **Description:** Snapshot does not work.
- **Cause:** Snapshot is not running. The snapshot should be started in order for it to work.
- **Action:** Retry after executing the snapshot(ALTER DATABASE BEGIN SNAPSHOT;).

**`ERR-410F8`** · `0x410f8092` · `mmERR_ABORT_IPCDA_MESSAGE_TOO_LONG` · [Back to contents](#contents)

- **Description:** The message size exceeds the maximum IPCDA buffer size(&lt;0%d&gt;).
- **Cause:** The size of message to send exceeds the maximum size of IPCDA buffer.
- **Action:** Use another connection type.

**`ERR-410F9`** · `0x410f9093` · `mmERR_ABORT_IPCDA_UNSUPPORTED_QUEUE` · [Back to contents](#contents)

- **Description:** Unsupported IPCDA for queue.
- **Cause:** The queue(enqueue/dequeue) is not supported in IPCDA.
- **Action:** Set another communication protocols. DBVM supports the following communication besides IPCDA ; TCP/IP, Unix Domain Socket, IPC using Shared Memory, SSL/TLS.

**`ERR-410FB`** · `0x410fb094` · `mmERR_ABORT_PLAN_CACHE_INVALID_SQL_TEXT_ID` · [Back to contents](#contents)

- **Description:** SQLTextID must be a number of at least five digits. (SQLTextID = &lt;0%s&gt;).
- **Cause:** SQLTextID does not match the format that you can enter.
- **Action:** SQLTextID must be a number of at least five digits.

**`ERR-410FC`** · `0x410fc095` · `mmERR_ABORT_PLAN_CACHE_NOT_FOUND_SQL_TEXT_ID` · [Back to contents](#contents)

- **Description:** SQLTextID not found. (SQLTextID = &lt;0%s&gt;).
- **Cause:** The SQLTextID does not exist.
- **Action:** Check whether SQLTextID exists in V$SQL_PLAN_CACHE_SQLTEXT.

**`ERR-410FD`** · `0x410fd096` · `mmERR_ABORT_SHARED_TRANSACTION_STATE_INVALID` · [Back to contents](#contents)

- **Description:** The state of shared transaction is invalid. (State = &lt;0%s&gt;, Action = &lt;1%s&gt;).
- **Cause:** This is an internal error related to unexpected state of shared transaction.
- **Action:** Please contact DBVM support.

**`ERR-410FE`** · `0x410fe097` · `mmERR_ABORT_SHARD_ADMIN_MODE_ERROR` · [Back to contents](#contents)

- **Description:** If SHARD_ADMIN_MODE is activated, only the users SYS and SYSTEM_ can connect to the database.
- **Cause:** When SHARD_ADMIN_MODE is on, only the SYS and SYSTEM_ users can connect to DB.
- **Action:** Connect to the database as SYS or SYSTEM_.

**`ERR-410FF`** · `0x410ff098` · `mmERR_ABORT_ALTER_SESSION_NOT_ALLOW` · [Back to contents](#contents)

- **Description:** ALTER SESSION statement is not allowed to execute on a specific session.
- **Cause:** ALTER SESSION statement is not allowed to execute on a specific session.
- **Action:** Check the statement.

**`ERR-41100`** · `0x41100099` · `mmERR_ABORT_GCTX_NOT_PERMIT` · [Back to contents](#contents)

- **Description:** The client library version does not support the Global Consistent Transaction level.
- **Cause:** The client library version does not support the Global Consistent Transaction level.
- **Action:** Upgrade the client library version which supports the Global Consistent Transaction level.

**`ERR-41101`** · `0x4110109a` · `mmERR_ABORT_GLOBAL_TRANSACTIONS_ARE_OPEN` · [Back to contents](#contents)

- **Description:** Global transactions are not finished to run.
- **Cause:** Failed to shutdown Server, because there are running global transactions.
- **Action:** Terminate the running global transactions, or execute 'SHUTDOWN ABORT'.

**`ERR-41102`** · `0x4110209b` · `mmERR_ABORT_CANNOT_CHANGE_AUTOCOMMIT_IN_SHARD_ENV` · [Back to contents](#contents)

- **Description:** Unable to change to auto-commit mode in shard environment.
- **Cause:** Unable to change to auto-commit mode in shard environment.
- **Action:** Do not attempt to change to auto-commit mode in shard environment.

**`ERR-41103`** · `0x4110309c` · `mmERR_ABORT_CONNECT_ERROR_IN_SHARD_ENV` · [Back to contents](#contents)

- **Description:** In shard environment, a client set to autocommit cannot connect to the database.
- **Cause:** In shard environment, a client set to autocommit cannot connect to the database.
- **Action:** Set to non-autocommit mode.

**`ERR-41106`** · `0x4110609f` · `mmERR_ABORT_NO_SHARD_META_CHANGE_TO_REBUILD` · [Back to contents](#contents)

- **Description:** No shard meta information changes to perform shard rebuild. (&lt;0%s&gt;).
- **Cause:** There are no more shard meta information changes to perform shard rebuild.
- **Action:** Check the shard configuration information.

**`ERR-41107`** · `0x411070a0` · `mmERR_ABORT_COMMIT_ERROR` · [Back to contents](#contents)

- **Description:** In shard environment, commit failed.
- **Cause:** This is an internal error.
- **Action:** Please contact DBVM support.

**`ERR-41108`** · `0x411080a1` · `mmERR_ABORT_ROLLBACK_ERROR` · [Back to contents](#contents)

- **Description:** In shard environment, rollback failed.
- **Cause:** This is an internal error.
- **Action:** Please contact DBVM support.

**`ERR-41109`** · `0x411090a2` · `mmERR_ABORT_IP_ACL_CONNECT_OVER` · [Back to contents](#contents)

- **Description:** New connection try exceeds ACL limit: ( IP : &lt;0%s&gt;, ACL: &lt;1%s&gt;, Limit : &lt;2%d&gt;, Connected : &lt;3%d&gt; ).
- **Cause:** New connection try aborted because it exceeds access control list (ACL) limit.
- **Action:** Change the limit value of the ACCESS_LIST.

**`ERR-4110A`** · `0x4110a0a3` · `mmERR_ABORT_MMC_CANT_LOCK_PSM_IN_AUTOCOMMIT_MODE` · [Back to contents](#contents)

- **Description:** Unable to execute LOCK PSM statement while the system is in auto-commit mode.
- **Cause:** The system tried to execute a LOCK PSM statement while the system was in auto-commit mode.
- **Action:** When the system is in auto-commit mode, Remove the LOCK PSM statement.

**`ERR-42000`** · `0x42000000` · `mmERR_IGNORE_NO_ERROR` · [Back to contents](#contents)

- **Description:** No main module error.
- **Cause:** This is not an error.
- **Action:** Ignore this error message.

**`ERR-420A4`** · `0x420a4049` · `mmERR_IGNORE_NO_COLUMN` · [Back to contents](#contents)

- **Description:** No column.
- **Cause:** There was no column in the specified statement.
- **Action:** Ignore this error message.

**`ERR-420A7`** · `0x420a704c` · `mmERR_IGNORE_NO_CURSOR` · [Back to contents](#contents)

- **Description:** No cursor.
- **Cause:** There was no cursor in the specified statement.
- **Action:** Ignore this error message.

**`ERR-420A8`** · `0x420a804e` · `mmERR_IGNORE_NO_PARAMETER` · [Back to contents](#contents)

- **Description:** No parameter.
- **Cause:** There was no parameter in the specified statement.
- **Action:** Ignore this error message.

**`ERR-420AC`** · `0x420ac052` · `mmERR_IGNORE_UNABLE_TO_MAKE_LISTENER` · [Back to contents](#contents)

- **Description:** Unable to make listener.
- **Cause:** Unable to make listener.
- **Action:** Ignore this error message.

**`ERR-420DB`** · `0x420db077` · `mmERR_IGNORE_UNSUPPORTED_PROPERTY` · [Back to contents](#contents)

- **Description:** Unsupported property : [&lt;0%d&gt;].
- **Cause:** Unsupported property was used.
- **Action:** Upgrade the server to the latest version.

**`ERR-420DE`** · `0x420de079` · `mmERR_IGNORE_ONLY_SYSDBA_CANDOTHAT` · [Back to contents](#contents)

- **Description:** Only sysdba can do that.
- **Cause:** Tried to change a property that only sysdba can change.
- **Action:** Login as sysdba and try again.

**`ERR-420DF`** · `0x420df07a` · `mmERR_IGNORE_THREAD_COUNT_UNCHANGED` · [Back to contents](#contents)

- **Description:** Maximum number of threads cannot be changed to smaller value.
- **Cause:** Tried to set the number of threads to a value lower than the current value.
- **Action:** Do not attempt to set the threads to a value lower than the current value.

**`ERR-420E1`** · `0x420e107b` · `mmERR_IGNORE_PASSWORD_GRACE_PERIOD` · [Back to contents](#contents)

- **Description:** The password will expire within &lt;0%d&gt; day(s).
- **Cause:** The password expiration date is approaching.
- **Action:** Change your password.

**`ERR-43104`** · `0x4310409d` · `mmERR_RETRY_SHARD_INTERNAL_STATEMENT_IS_TOO_OLD` · [Back to contents](#contents)

- **Description:** The records required for consistent reading are out of date.
- **Cause:** The records required for consistent reading are out of date.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-44105`** · `0x4410509e` · `mmERR_REBUILD_SHARD_INTERNAL_SHARD_META_OUT_OF_DATE` · [Back to contents](#contents)

- **Description:** Shard meta information of session is out of date.
- **Cause:** Shard meta information has been changed.
- **Action:** Check the error number from the trace log and contact DBVM support.
### 4.6. UL

Client library: connection, data transfer, LOBs, memory, and SQLSTATE. Module codes start with `0x5`.

**`ERR-5000C`** · `0x5000c003` · `ulERR_FATAL_MEMORY_ALLOC_ERROR` · SQLSTATE `HY001` · [Back to contents](#contents)

- **Description:** Memory allocation error. &lt;0%s&gt;.
- **Cause:** Memory space has been exhausted.
- **Action:** Reduce the amount of memory being used by the client application.

**`ERR-50032`** · `0x50032016` · `ulERR_FATAL_FAIL_TO_ESTABLISH_CONNECTION` · SQLSTATE `08001` · [Back to contents](#contents)

- **Description:** Client unable to establish connection. (&lt;0%s&gt;).
- **Cause:** The driver was unable to establish a connection with the data source.
- **Action:** Check the connection information.

**`ERR-50047`** · `0x50047020` · `ulERR_FATAL_MEMORY_MANAGEMENT_ERROR` · SQLSTATE `HY013` · [Back to contents](#contents)

- **Description:** Memory management error &lt;0%s&gt;.
- **Cause:** Memory has been corrupted.
- **Action:** Contact DBVM support.

**`ERR-50137`** · `0x5013705c` · `ulERR_FATAL_LOB_NOT_OPENED` · SQLSTATE `HY013` · [Back to contents](#contents)

- **Description:** Memory management error. An attempt was made to execute an operation on a LOB locator that was not open. Possible memory corruption in &lt;0%s&gt;.
- **Cause:** The state of the ulnLob structure was not ULN_LOB_ST_OPENED while attempting to execute an operation on the ulnLob.
- **Action:** Contact DBVM support.

**`ERR-50139`** · `0x5013905e` · `ulERR_FATAL_LOB_INVALID_STATE` · SQLSTATE `HY013` · [Back to contents](#contents)

- **Description:** Memory management error. The LOB function should not be called in this state. Possible memory corruption in &lt;0%s&gt;.
- **Cause:** The LOB function was called in an invalid state.
- **Action:** Contact DBVM support.

**`ERR-51001`** · `0x51001001` · `ulERR_ABORT_idnSetDefaultFactoryError` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** No idn Default Factory found.
- **Cause:** No character set was found.
- **Action:** Change the NLS_USE property.

**`ERR-51002`** · `0x51002002` · `ulERR_ABORT_INVALID_HANDLE` · SQLSTATE `IH` · [Back to contents](#contents)

- **Description:** Invalid Handle.
- **Cause:** A handle is invalid.
- **Action:** Check if the handle is SQL_NULL_HANDLE or NULL.

**`ERR-5100F`** · `0x5100f004` · `ulERR_ABORT_DateTime_Field_Overflow_Error` · SQLSTATE `22008` · [Back to contents](#contents)

- **Description:** Datetime field overflow. &lt;0%s&gt;.
- **Cause:** Invalid datetime data was used.
- **Action:** Check the data type range.

**`ERR-51010`** · `0x51010005` · `ulERR_ABORT_Invalid_Datatime_Format_Error` · SQLSTATE `22007` · [Back to contents](#contents)

- **Description:** Invalid datetime format.
- **Cause:** The datetime data format is invalid.
- **Action:** Check the datetime format.

**`ERR-51012`** · `0x51012007` · `ulERR_ABORT_Ignored_Option_Error` · SQLSTATE `HYC00` · [Back to contents](#contents)

- **Description:** This option is ignored.
- **Cause:** An unsupported property was used.
- **Action:** Check the property value.

**`ERR-51013`** · `0x51013008` · `ulERR_ABORT_OPTIONAL_FEATURE_NOT_IMPLEMENTED` · SQLSTATE `HYC00` · [Back to contents](#contents)

- **Description:** This optional feature is not implemented.
- **Cause:** An unsupported property was used.
- **Action:** Check the property value.

**`ERR-51014`** · `0x51014009` · `ulERR_ABORT_FUNCTION_SEQUENCE_ERR` · SQLSTATE `HY010` · [Back to contents](#contents)

- **Description:** Function sequence error.
- **Cause:** The function call sequence is out of order.
- **Action:** Refer to the state transition table.

**`ERR-51015`** · `0x5101500a` · `ulERR_ABORT_INVALID_ATTRIBUTE_VALUE` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** Invalid attribute value.
- **Cause:** Invalid attribute value.
- **Action:** Check if the value you provided is valid for specified attribute.

**`ERR-51016`** · `0x5101600b` · `ulERR_ABORT_INVALID_ATTR_OPTION` · SQLSTATE `HY092` · [Back to contents](#contents)

- **Description:** Invalid attribute/option identifier : &lt;0%d&gt;.
- **Cause:** The attribute or option identifier was invalid.
- **Action:** Check the attribute ID or option value.

**`ERR-51018`** · `0x5101800c` · `ulERR_ABORT_INVALID_APP_BUFFER_TYPE` · SQLSTATE `HY003` · [Back to contents](#contents)

- **Description:** Invalid application buffer type : &lt;0%d&gt;.
- **Cause:** The application buffer type was invalid.
- **Action:** Check the host variable type in the application.

**`ERR-51019`** · `0x5101900d` · `ulERR_ABORT_INVALID_DESCRIPTOR_INDEX` · SQLSTATE `07009` · [Back to contents](#contents)

- **Description:** Invalid descriptor index : &lt;0%d&gt;.
- **Cause:** The value specified for the ParameterNumber argument was less than 1, or the value specified for ColumnNumber was greater than the number of columns in the result set.
- **Action:** Check the ParameterNumber argument.

**`ERR-5101A`** · `0x5101a00e` · `ulERR_ABORT_INVALID_PARAM_TYPE` · SQLSTATE `HY105` · [Back to contents](#contents)

- **Description:** Invalid parameter type : &lt;0%d&gt;.
- **Cause:** The value specified for the InputOutputType argument was invalid.
- **Action:** Check the InputOutputType argument.

**`ERR-5101B`** · `0x5101b00f` · `ulERR_ABORT_RESTRICTED_DATATYPE_VIOLATION` · SQLSTATE `07006` · [Back to contents](#contents)

- **Description:** Restricted data type attribute violation. SQL_C_TYPE &lt;0%d&gt; and SQL_TYPE &lt;1%d&gt; cannot be interconverted.
- **Cause:** The data type identified by the ValueType argument cannot be converted to the data type identified by the ParameterType argument.
- **Action:** Check the ValueType and ParameterType attributes.

**`ERR-5101C`** · `0x5101c010` · `ulERR_ABORT_INVALID_USE_OF_NULL_POINTER` · SQLSTATE `HY009` · [Back to contents](#contents)

- **Description:** Invalid use of null pointer.
- **Cause:** Invalid use of null pointer.
- **Action:** Check the value pointer and value length.

**`ERR-5101D`** · `0x5101d011` · `ulERR_ABORT_INVALID_BUFFER_LEN` · SQLSTATE `HY090` · [Back to contents](#contents)

- **Description:** Invalid string or buffer length : &lt;0%d&gt;.
- **Cause:** The value in BufferLength was less than 0 or greater than the property size.
- **Action:** Check the host variable.

**`ERR-51020`** · `0x51020012` · `ulERR_ABORT_Invalid_StrLen_IndPtr_Error` · SQLSTATE `HY090` · [Back to contents](#contents)

- **Description:** Invalid string length.
- **Cause:** The value in BufferLength was less than 0 or greater than the property value.
- **Action:** Check the host variable.

**`ERR-51026`** · `0x51026013` · `ulERR_ABORT_INVALID_CONN_TYPE_ERROR` · SQLSTATE `HY010` · [Back to contents](#contents)

- **Description:** Invalid connection type : (&lt;0%d&gt;).
- **Cause:** Invalid connection type.
- **Action:** Check the value of the CONNTYPE keyword.

**`ERR-5102E`** · `0x5102e015` · `ulERR_ABORT_INVALID_CURSOR_STATE` · SQLSTATE `24000` · [Back to contents](#contents)

- **Description:** Invalid cursor state.
- **Cause:** A cursor was opened on the StatementHandle, and an invalid function was called.
- **Action:** Check the function sequence.

**`ERR-51034`** · `0x51034017` · `ulERR_ABORT_INVALID_SQL_TYPE` · SQLSTATE `HY004` · [Back to contents](#contents)

- **Description:** Invalid SQL data type : &lt;0%d&gt;.
- **Cause:** The value specified for the InfoType argument was not valid for the ODBC version supported by the driver.
- **Action:** Check the InfoType argument.

**`ERR-51035`** · `0x51035018` · `ulERR_ABORT_CONNECTION_NAME_IN_USE` · SQLSTATE `08002` · [Back to contents](#contents)

- **Description:** Connection name in use.
- **Cause:** The specified ConnectionHandle has already been used to establish a connection, and the connection is still open.
- **Action:** Check the ConnectionHandle argument.

**`ERR-51036`** · `0x51036019` · `ulERR_ABORT_NO_CONNECTION` · SQLSTATE `08003` · [Back to contents](#contents)

- **Description:** Connection does not exist.
- **Cause:** The connection specified in the ConnectionHandle argument is not open.
- **Action:** Check the ConnectionHandle argument.

**`ERR-5103A`** · `0x5103a01a` · `ulERR_ABORT_INVALID_TRANSACTION_OPCODE` · SQLSTATE `HY012` · [Back to contents](#contents)

- **Description:** Invalid transaction operation code.
- **Cause:** The value specified for the CompletionType argument was neither SQL_COMMIT nor SQL_ROLLBACK.
- **Action:** Check the CompletionType argument.

**`ERR-51040`** · `0x5104001b` · `ulERR_ABORT_WRONG_FETCH_TYPE` · SQLSTATE `HY106` · [Back to contents](#contents)

- **Description:** Fetch type out of range.
- **Cause:** Invalid FetchOrientation.
- **Action:** Check the FetchOrientation value.

**`ERR-51041`** · `0x5104101c` · `ulERR_ABORT_INDICATOR_REQUIRED_BUT_NOT_SUPPLIED_ERR` · SQLSTATE `22002` · [Back to contents](#contents)

- **Description:** Indicator variable required but not supplied.
- **Cause:** NULL data was bound to an output parameter for which StrLen_or_IndPtr, set in SQLBindParameter, was a null pointer.
- **Action:** Set the StrLen_or_IndPtr argument in SQLBindParameter.

**`ERR-51043`** · `0x5104301d` · `ulERR_ABORT_COMMUNICATION_LINK_FAILURE` · SQLSTATE `08S01` · [Back to contents](#contents)

- **Description:** Communication link failure. &lt;0%s&gt;.
- **Cause:** Communication link failure.
- **Action:** Check the detailed error message following this error message.

**`ERR-51044`** · `0x5104401e` · `ulERR_ABORT_Data_Value_Overflow_Error` · SQLSTATE `22003` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; value out of range.
- **Cause:** The value is out of range.
- **Action:** Check the value.

**`ERR-5104B`** · `0x5104b021` · `ulERR_ABORT_Invalid_Cursor_Position_Error` · SQLSTATE `HY109` · [Back to contents](#contents)

- **Description:** Invalid cursor position.
- **Cause:** The cursor position is within the range of an invalid rowset. Either the row has been deleted or the rowset has not been fetched.
- **Action:** Check that the cursor value is within the range of a fetched rowset.

**`ERR-5104C`** · `0x5104c022` · `ulERR_ABORT_ROW_VALUE_OUT_OF_RANGE_ERR` · SQLSTATE `HY107` · [Back to contents](#contents)

- **Description:** Row value out of range.
- **Cause:** Row value out of range.
- **Action:** Verify that the row value is correct.

**`ERR-5104D`** · `0x5104d023` · `ulERR_ABORT_CONNECTION_TIME_OUT` · SQLSTATE `HYT01` · [Back to contents](#contents)

- **Description:** Connection timeout.
- **Cause:** Connection timeout.
- **Action:** Increase CONNECTION_TIMEOUT value or tune the query.

**`ERR-5104E`** · `0x5104e024` · `ulERR_ABORT_CM_CALLBACK_NOT_EXIST` · SQLSTATE `HY013` · [Back to contents](#contents)

- **Description:** Communication module callback function does not exist.
- **Cause:** The communication module version and CLI version are not compatible.
- **Action:** Contact DBVM support.

**`ERR-5104F`** · `0x5104f025` · `ulERR_ABORT_CM_GENERAL_ERROR` · SQLSTATE `08S01` · [Back to contents](#contents)

- **Description:** Communication link failure. (&lt;0%s&gt;).
- **Cause:** Communication module error.
- **Action:** Check the error message and take appropriate action.

**`ERR-51051`** · `0x51051026` · `ulERR_ABORT_PARAMETER_NOT_BOUND` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Some parameters were not bound.
- **Cause:** Some parameters were not bound.
- **Action:** Check whether all the parameters were bound.

**`ERR-51052`** · `0x51052027` · `ulERR_ABORT_UNHANDLED_MT_TYPE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** An unhandled server data type (&lt;0%d&gt;) has been received.
- **Cause:** Received an invalid server data type.
- **Action:** Check whether the server data type is supported.

**`ERR-51056`** · `0x51056028` · `ulERR_ABORT_INVALID_USE_OF_IMP_DESC` · SQLSTATE `HY017` · [Back to contents](#contents)

- **Description:** Invalid use of an automatically allocated descriptor handle.
- **Cause:** An attempt was made to manipulate a descriptor handle allocated by the driver.
- **Action:** Check the coding, and check that the proper syntax was used.

**`ERR-51057`** · `0x51057029` · `ulERR_ABORT_STMT_HAVE_NO_RESULT_SET` · SQLSTATE `07005` · [Back to contents](#contents)

- **Description:** The prepared statement is not a cursor specification.
- **Cause:** Since the statement associated with the statement handle did not return a result set, there was no column to describe.
- **Action:** Check that the executed query returns a result set.

**`ERR-51059`** · `0x5105902a` · `ulERR_ABORT_INVALID_TRANSACTION_STATE` · SQLSTATE `25000` · [Back to contents](#contents)

- **Description:** Invalid transaction state.
- **Cause:** Failed to execute the command.
- **Action:** Check the transaction status.

**`ERR-5105E`** · `0x5105e02b` · `ulERR_ABORT_ATTRIBUTE_CANNOT_BE_SET_NOW` · SQLSTATE `HY011` · [Back to contents](#contents)

- **Description:** Attribute cannot be set now.
- **Cause:** Failed to set the attribute.
- **Action:** Check the function call sequence.

**`ERR-5105F`** · `0x5105f02c` · `ulERR_ABORT_FUNCTION_TYPE_OUT_OF_RANGE` · SQLSTATE `HY095` · [Back to contents](#contents)

- **Description:** Function type out of range.
- **Cause:** Invalid function type.
- **Action:** Check the function type.

**`ERR-51062`** · `0x5106202d` · `ulERR_ABORT_CONNTYPE_NOT_SUPPORTED` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** Invalid attribute Value : CONNTYPE &lt;0%d&gt; is currently not supported.
- **Cause:** Invalid CONNTYPE.
- **Action:** Check CONNTYPE.

**`ERR-51067`** · `0x5106702f` · `ulERR_ABORT_PORT_NO_ALTIBASE_PORT_NO_NOT_SET` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Neither PORT_NO in the connection string nor the ALTIBASE_PORT_NO environment variable has been set.
- **Cause:** A port has not been set.
- **Action:** Set the port with a connection string or the ALTIBASE_PORT_NO environment variable.

**`ERR-51068`** · `0x51068030` · `ulERR_ABORT_ALTIBASE_HOME_NOT_SET` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** The ALTIBASE_HOME environment variable must be set before trying to connect to the DBVM server through a UNIX domain.
- **Cause:** The ALTIBASE_HOME environment variable has not been set.
- **Action:** Refer to the manual and set the ALTIBASE_HOME environment variable.

**`ERR-5106C`** · `0x5106c031` · `ulERR_ABORT_INVALID_INFO_TYPE` · SQLSTATE `HY096` · [Back to contents](#contents)

- **Description:** Invalid information type. SQLGetInfo does not know the InfoType &lt;0%d&gt;.
- **Cause:** Invalid InfoType.
- **Action:** Verify that InfoType is valid.

**`ERR-5106D`** · `0x5106d032` · `ulERR_ABORT_READONLY_DESCRIPTOR_FIELD` · SQLSTATE `HY091` · [Back to contents](#contents)

- **Description:** Invalid descriptor field identifier : &lt;0%d&gt;. The descriptor field is read-only.
- **Cause:** An attempt was made to change a read-only descriptor field.
- **Action:** Check the coding, and check that the proper syntax was used.

**`ERR-5106E`** · `0x5106e033` · `ulERR_ABORT_INVALID_ALTIBASE_PORT_NO` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** Connection string does not have PORT_NO, and environment variable ALTIBASE_PORT_NO does not have a valid value : &lt;0%s&gt;.
- **Cause:** The connection type is TCP, but the connection string does not specify a PORT_NO. Further, the environment variable ALTIBASE_PORT_NO is not valid.
- **Action:** Set the ALTIBASE_PORT_NO environment variable correctly. Or specify PORT_NO in the connection string.

**`ERR-51070`** · `0x51070035` · `ulERR_ABORT_UNHANDLED_MT_TYPE_BINDINFO` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; : There is missing case in Bindinfo build table, where CTYPE = &lt;1%d&gt;, MTYPE = &lt;2%d&gt;.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-51071`** · `0x51071036` · `ulERR_ABORT_RESTRICTED_DATATYPE_VIOLATION_BOOKMARK` · SQLSTATE `07006` · [Back to contents](#contents)

- **Description:** Restricted data type attribute violation. The ColumnNumber argument was 0, but the TargetType argument was not SQL_C_BOOKMARK or SQL_C_VARBOOKMARK.
- **Cause:** The ColumnNumber argument was 0, but the TargetType argument was not SQL_C_BOOKMARK or SQL_C_VARBOOKMARK.
- **Action:** Check the TargetType argument value.

**`ERR-51072`** · `0x51072037` · `ulERR_ABORT_NUMERIC_VALUE_OUT_OF_RANGE` · SQLSTATE `22003` · [Back to contents](#contents)

- **Description:** Numeric value out of range.
- **Cause:** The numeric value is out of range.
- **Action:** Check the numeric value.

**`ERR-51073`** · `0x51073038` · `ulERR_ABORT_INVALID_DESC_FIELD_IDENTIFIER` · SQLSTATE `HY091` · [Back to contents](#contents)

- **Description:** Invalid descriptor field identifier : &lt;0%d&gt;.
- **Cause:** An invalid descriptor field ID was used.
- **Action:** Check the descriptor field ID.

**`ERR-51075`** · `0x51075039` · `ulERR_ABORT_INVALID_NUMERIC_LITERAL` · SQLSTATE `22018` · [Back to contents](#contents)

- **Description:** Invalid character value for cast specification.
- **Cause:** A data value that cannot be converted has been input.
- **Action:** Check the data type and input value.

**`ERR-51076`** · `0x5107603a` · `ulERR_ABORT_INVALID_CONVERSION` · SQLSTATE `07006` · [Back to contents](#contents)

- **Description:** Restricted data type attribute violation. SQL_TYPE cannot be converted to SQL_C_TYPE as requested.
- **Cause:** The SQL data type cannot be converted to the requested C type.
- **Action:** Use a supported type conversion.

**`ERR-51077`** · `0x5107703b` · `ulERR_ABORT_NUMERIC_VALUE_OUT_OF_RANGE_MINUS` · SQLSTATE `22003` · [Back to contents](#contents)

- **Description:** Numeric value out of range. The bound data type is unsigned but the fetched data is less than zero.
- **Cause:** The numeric value is less than zero.
- **Action:** Check the numeric value.

**`ERR-51078`** · `0x5107803d` · `ulERR_ABORT_NUMERIC_SCALE_OUT_OF_RANGE` · SQLSTATE `22003` · [Back to contents](#contents)

- **Description:** Numeric value out of range. The value exceeded the numeric scale range of SQL_NUMERIC_STRUCT.
- **Cause:** The value exceeded the numeric scale range of SQL_NUMERIC_STRUCT.
- **Action:** Use a value within the numeric scale range of SQL_NUMERIC_STRUCT.

**`ERR-5107A`** · `0x5107a03e` · `ulERR_ABORT_INVALID_CURSOR_POSITION_GD` · SQLSTATE `HY109` · [Back to contents](#contents)

- **Description:** Invalid cursor position. The cursor position was AFTER END or BEFORE START.
- **Cause:** The cursor is outside the result set.
- **Action:** Use SQLFetch or SQLFetchScroll to move to a valid cursor position.

**`ERR-5107B`** · `0x5107b03f` · `ulERR_ABORT_BIT_VALUE_OUT_OF_RANGE` · SQLSTATE `22003` · [Back to contents](#contents)

- **Description:** Numeric value out of range. SQL_C_BIT can only have the value 0 or 1.
- **Cause:** A value other than 0 or 1 was supplied for SQL_C_BIT.
- **Action:** Enter either 0 or 1.

**`ERR-5107C`** · `0x5107c040` · `ulERR_ABORT_BINARY_SIZE_NOT_MATCH` · SQLSTATE `22003` · [Back to contents](#contents)

- **Description:** Numeric value out of range. SQL_C_BINARY data length does not match the size of the SQL data type.
- **Cause:** The SQL_C_BINARY length does not match the size of the SQL value.
- **Action:** Allocate a buffer of sufficient size.

**`ERR-5107D`** · `0x5107d041` · `ulERR_ABORT_CANNOT_INSERT_INTERVAL` · SQLSTATE `07006` · [Back to contents](#contents)

- **Description:** Restricted data type attribute violation. The interval type is only for fetch operations. Interval type columns cannot be created, nor can values be inserted into interval type columns?.
- **Cause:** The interval type is fetch-only and cannot be inserted.
- **Action:** Use another data type.

**`ERR-51081`** · `0x51081042` · `ulERR_ABORT_STRING_LENGTH_TOO_LONG` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** Invalid attribute value. The string is too long to be used as an attribute value.
- **Cause:** Invalid attribute value.
- **Action:** Check the length of the provided string.

**`ERR-51083`** · `0x51083043` · `ulERR_ABORT_INCONSISTENT_NIBBLE_PRECISION_AND_BUFFER_SIZE` · SQLSTATE `22023` · [Back to contents](#contents)

- **Description:** Invalid parameter value. The SQL_NIBBLE data structure precision field value exceeds the specified buffer size.
- **Cause:** Invalid nibble structure precision.
- **Action:** Specify an appropriate precision value for the nibble.

**`ERR-51084`** · `0x51084044` · `ulERR_ABORT_INCONSISTENT_BIT_PRECISION_AND_BUFFER_SIZE` · SQLSTATE `22023` · [Back to contents](#contents)

- **Description:** Invalid parameter value. The SQL_BIT data structure precision field value exceeds the specified buffer size.
- **Cause:** Invalid SQL_BIT structure precision.
- **Action:** Specify an appropriate precision value for the SQL_BIT.

**`ERR-51085`** · `0x51085045` · `ulERR_ABORT_CANNOT_MODIFY_IRD` · SQLSTATE `HY016` · [Back to contents](#contents)

- **Description:** Cannot modify an implementation row descriptor.
- **Cause:** An attempt was made to modify an implementation row descriptor.
- **Action:** Check the coding, and check that the proper syntax was used.

**`ERR-51086`** · `0x51086046` · `ulERR_ABORT_FETCH_OFFSET_OUT_OF_RANGE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Fetch offset is too big or too small.
- **Cause:** A scrollable cursor was used outside the FetchOffset range.
- **Action:** When using a scrollable cursor, use it within the FetchOffset range.

**`ERR-51088`** · `0x51088048` · `ulERR_ABORT_INVALID_ARRAY_SIZE` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** Invalid array size. Please decrease the array size.
- **Cause:** Invalid array size.
- **Action:** Decrease the array size.

**`ERR-51089`** · `0x51089049` · `ulERR_ABORT_CONVERT_CHARSET_FAILED` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failed to convert charset : source charset id = &lt;0%d&gt;, target charset id = &lt;1%d&gt;, source index = &lt;2%d&gt;, target index = &lt;3%d&gt;.
- **Cause:** Failed to encode the string.
- **Action:** Contact DBVM support.

**`ERR-5108A`** · `0x5108a04a` · `ulERR_ABORT_ADMIN_ALREADY_RUNNING` · SQLSTATE `08001` · [Back to contents](#contents)

- **Description:** Another SYSDBA session is already running.
- **Cause:** A SYSDBA session is already running.
- **Action:** Terminate the SYSDBA session process and execute it again.

**`ERR-5108B`** · `0x5108b04b` · `ulERR_ABORT_INCOMPATIBLE_PROPERTY` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Incompatible property : [&lt;0%s&gt;]. Upgrade server.
- **Cause:** Incompatible property was used.
- **Action:** Upgrade the server to the latest version.

**`ERR-5108D`** · `0x5108d04d` · `ulERR_ABORT_INVALID_CONNECTION_STR_FORM` · SQLSTATE `HY090` · [Back to contents](#contents)

- **Description:** Invalid connection string format: &lt;0%d&gt; : [&lt;1%c&gt;].
- **Cause:** The connection string format is invalid.
- **Action:** Check the connection string. If it has exceeded the maximum allowed length. a question mark is output.

**`ERR-51097`** · `0x5109704e` · `ulERR_ABORT_INVALID_DATE_STRING` · SQLSTATE `22007` · [Back to contents](#contents)

- **Description:** Invalid string: [&lt;0%s&gt;] for date format: [&lt;1%s&gt;].
- **Cause:** The input data does not match the date format.
- **Action:** Ensure that the input value matches the date format.

**`ERR-51098`** · `0x5109804f` · `ulERR_ABORT_INVALID_NUMBER_STRING` · SQLSTATE `22018` · [Back to contents](#contents)

- **Description:** Invalid string for number: [&lt;0%.*s&gt;].
- **Cause:** The input string cannot be converted to a number.
- **Action:** Check the input string.

**`ERR-51099`** · `0x51099050` · `ulERR_ABORT_LOCK_SEQUENCE_ERR` · SQLSTATE `HY010` · [Back to contents](#contents)

- **Description:** Lock sequence error.
- **Cause:** invalid Lock call sequence.
- **Action:** Try disconnect and reconnect.

**`ERR-5111C`** · `0x5111c051` · `ulERR_ABORT_PD_ATTRIBUTE_CANNOT_BE_SET_NOW` · SQLSTATE `HY011` · [Back to contents](#contents)

- **Description:** This attribute cannot be set now. You can not call SQLPutData() with StrLen_or_Ind set to SQL_NULL_DATA after one or more previous calls to SQLPutData() for the same parameter have been returned.
- **Cause:** SQL_NULL_DATA was used for SQLPutData().
- **Action:** Enter data other than SQL_NULL_DATA for SQLPutData().

**`ERR-5111D`** · `0x5111d052` · `ulERR_ABORT_PD_DATA_TOO_BIG` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** The SQL_CHAR or SQL_VARCHAR data type cannot be bigger than 32KB.
- **Cause:** The SQL_CHAR or SQL_VARCHARSQL_CHAR data type cannot accept a value larger than 32KB.
- **Action:** Enter a value smaller than 32KB for the SQL_CHAR or SQL_VARCHARSQL_CHAR data type. If the value is larger than 32KB, divide the value and input several times.

**`ERR-5111F`** · `0x5111f053` · `ulERR_ABORT_PD_FIXED_DATA_NOT_ALLOWD_IN_PIECES` · SQLSTATE `HY019` · [Back to contents](#contents)

- **Description:** Non-character and non-binary data sent in pieces.
- **Cause:** An attempt was made to send non-variable data (non-CHAR, BINARY data) in pieces.
- **Action:** Send non-variable data in one piece.

**`ERR-5112C`** · `0x5112c054` · `ulERR_ABORT_LOB_AUTOCOMMIT_MODE_ERR` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** The connection is in autocommit mode. One cannot operate on LOB data in autocommit mode.
- **Cause:** An attempt to execute a LOB operation was made while the connection is in autocommit mode.
- **Action:** Turn off autocommit mode.

**`ERR-5112D`** · `0x5112d055` · `ulERR_ABORT_LOB_FILE_WRITE_ERR` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failed to write LOB data to the file.
- **Cause:** Failed to write LOB data to the file.
- **Action:** Check whether the file path is valid and whether a file can be written.

**`ERR-5112E`** · `0x5112e056` · `ulERR_ABORT_LOB_FILE_READ_ERR` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failed to read from a file.
- **Cause:** Failed to read the file.
- **Action:** Check whether the file path is valid and whether the file can be read.

**`ERR-5112F`** · `0x5112f057` · `ulERR_ABORT_FILE_OPEN` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failed to open file : &lt;0%s&gt;.
- **Cause:** Failed to open the file.
- **Action:** Check whether the file path is valid and whether the file can be read.

**`ERR-51130`** · `0x51130058` · `ulERR_ABORT_FILE_EXIST` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** The file &lt;0%s&gt; already exists.
- **Cause:** The file already exists.
- **Action:** Delete the file, or use the SQL_FILE_OVERWRITE or SQL_FILE_APPEND option.

**`ERR-51131`** · `0x51131059` · `ulERR_ABORT_FILE_CLOSE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failed to close file : &lt;0%s&gt;.
- **Cause:** Failed to close the file.
- **Action:** Check the operating system error number.

**`ERR-51132`** · `0x5113205a` · `ulERR_ABORT_GET_FILE_SIZE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failed to get the file size: &lt;0%s&gt;.
- **Cause:** Failed to retrieve file information due to an operating system error.
- **Action:** Check the operating system error number.

**`ERR-51133`** · `0x5113305b` · `ulERR_ABORT_UNKNOWN_FILE_OPTION` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Unknown file option &lt;0%d&gt;.
- **Cause:** An invalid file option was used.
- **Action:** Use a valid file options (SQL_FILE_CREATE, SQL_FILE_OVERWRITE, SQL_FILE_APPEND, SQL_FILE_READ).

**`ERR-51138`** · `0x5113805d` · `ulERR_ABORT_INVALID_FILE_OPTION` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Invalid fileoption &lt;0%d&gt;.
- **Cause:** The specified file option is invalid. For instance, you may have specified SQL_FILE_CREATE while you intended to send the contents of a file to the DBVM server.
- **Action:** Use a valid file options (SQL_FILE_CREATE, SQL_FILE_OVERWRITE, SQL_FILE_APPEND, SQL_FILE_READ).

**`ERR-5113A`** · `0x5113a05f` · `ulERR_ABORT_FILE_SIZE_TOO_BIG` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** General error. The size of the provided file &lt;0%s&gt; is too big. The maximum file size is 4,294,967,295 bytes (4GB-1byte).
- **Cause:** The file size exceeds the allowed limit.
- **Action:** Check the file size and use a smaller file.

**`ERR-5113C`** · `0x5113c060` · `ulERR_ABORT_INVALID_APP_BUFFER_TYPE_LOB` · SQLSTATE `HY003` · [Back to contents](#contents)

- **Description:** Invalid application buffer type : type id &lt;0%d&gt; cannot be used as a LOB source buffer.
- **Cause:** An invalid buffer type was used.
- **Action:** Check the buffer type.

**`ERR-5113E`** · `0x5113e061` · `ulERR_ABORT_VALIDATE_INVALID_LENGTH` · SQLSTATE `S1090` · [Back to contents](#contents)

- **Description:** Invalid data value.
- **Cause:** The value of the data exceeds the logical value scope.
- **Action:** Check the data value.

**`ERR-5113F`** · `0x5113f062` · `ulERR_ABORT_INVALID_CHARACTER` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Invalid character use.
- **Cause:** An invalid character is being used.
- **Action:** Verify that every character in the input string is a valid character.

**`ERR-51140`** · `0x51140063` · `ulERR_ABORT_INVALID_LOB_RANGE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Invalid lob range.
- **Cause:** Invalid lob range.
- **Action:** Check the lob size and use a valid lob range.

**`ERR-51190`** · `0x51190064` · `ulERR_ABORT_FAILOVER_SUCCESS` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failover success (ERR-&lt;0%x&gt; [&lt;1%s&gt;] &lt;2%s&gt;).
- **Cause:** Session failover success.
- **Action:** Re-execute application logic.

**`ERR-51191`** · `0x51191065` · `ulERR_ABORT_INVALID_ALTERNATE_SERVER_HOST` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** The IP/Host value used in AlternateServers connection attribute is invalid: &lt;0%s&gt;.
- **Cause:** The IP/Host value used in the AlternateServers connection attribute is invalid.
- **Action:** Make sure the IP/Host value used in the AlternateServers connection attribute is valid.

**`ERR-51192`** · `0x51192066` · `ulERR_ABORT_GETADDRINFO_ERROR` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** The call to getaddrinfo() failed. The host name or service may be unknown.
- **Cause:** The host name or service may be unknown.
- **Action:** Check the host name.

**`ERR-51193`** · `0x51193067` · `ulERR_ABORT_CONNECT_INVALIDARG` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** Invalid connect() argument.
- **Cause:** An argument for the connect() function was invalid.
- **Action:** Check the IP and host name.

**`ERR-51194`** · `0x51194068` · `ulERR_ABORT_INVALID_ALTERNATE_SERVER_FORMAT` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** The value of AlternateServers connection attribute is invalid: &lt;0%s&gt;.
- **Cause:** The value of AlternateServers connection attribute does not comply with the specified format.
- **Action:** Make sure the value of AlternateServers connection attribute complies with the specified format.

**`ERR-51195`** · `0x51195069` · `ulERR_ABORT_INVALID_ALTERNATE_SERVER_PORT` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** The port values used in AlternateServers connection attribute are invalid: &lt;0%s&gt;.
- **Cause:** The port values used in the AlternateServers connection attribute are not numbers or out of available range.
- **Action:** Make sure the port values used in the AlternateServers connection attribute are valid.

**`ERR-51196`** · `0x5119606a` · `ulERR_ABORT_ALTERNATE_SERVER_NOT_SET` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** The AlternateServers is not set.
- **Cause:** The AlternateServers is not set.
- **Action:** Set up the value of AlternateServers connection.

**`ERR-511F5`** · `0x511f506b` · `ulERR_ABORT_ACS_INSUFFICIENT_BUFFER_SIZE` · SQLSTATE `00000` · [Back to contents](#contents)

- **Description:** Insufficient buffer size ( &lt;0%d&gt; ). Recommended size is more than ( &lt;1%d&gt; ).
- **Cause:** There was insufficient buffer size for the geometry object.
- **Action:** Increase the buffer size.

**`ERR-511F6`** · `0x511f606c` · `ulERR_ABORT_ACS_INVALID_BYTE_ORDER` · SQLSTATE `00000` · [Back to contents](#contents)

- **Description:** Invalid byte order.
- **Cause:** The byte order is invalid.
- **Action:** Set the byte order information correctly.

**`ERR-511F7`** · `0x511f706d` · `ulERR_ABORT_ACS_INVALID_DATA_TYPE` · SQLSTATE `00000` · [Back to contents](#contents)

- **Description:** Invalid geometry sub-type.
- **Cause:** The geometry sub-type is invalid.
- **Action:** Set the geometry sub-type information correctly.

**`ERR-511F8`** · `0x511f806e` · `ulERR_ABORT_ACS_INVALID_PARAMETER_RANGE` · SQLSTATE `00000` · [Back to contents](#contents)

- **Description:** Invalid parameter value.
- **Cause:** A parameter value was invalid.
- **Action:** Check the parameter value.

**`ERR-511F9`** · `0x511f906f` · `ulERR_ABORT_ACS_INVALID_GEOMETRY` · SQLSTATE `00000` · [Back to contents](#contents)

- **Description:** Invalid geometry value.
- **Cause:** A geometry value was invalid.
- **Action:** Check the geometry value.

**`ERR-511FA`** · `0x511fa070` · `ulERR_ABORT_ACS_INVALID_GEOMETRY_BYTEORDER` · SQLSTATE `00000` · [Back to contents](#contents)

- **Description:** Invalid geometry byte order.
- **Cause:** The geometry byte order was invalid.
- **Action:** Check the geometry byte order and consider calling ACSAdjustByteOrder.

**`ERR-511FB`** · `0x511fb071` · `ulERR_ABORT_ACS_NOT_APPLICABLE_GEOMETRY_TYPE` · SQLSTATE `00000` · [Back to contents](#contents)

- **Description:** Inapplicable geometry type.
- **Cause:** The geometry type is not applicable.
- **Action:** Check the geometry type.

**`ERR-511FC`** · `0x511fc072` · `ulERR_ABORT_ACS_INVALID_WKB` · SQLSTATE `00000` · [Back to contents](#contents)

- **Description:** Error parsing well-known-binary.
- **Cause:** The specified well-known-binary is not correct.
- **Action:** Check the well-known-binary.

**`ERR-511FD`** · `0x511fd073` · `ulERR_ABORT_UNSUPPORTED_FUNCTION` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Unsupported function.
- **Cause:** This function is not supported.
- **Action:** Do not use this function.

**`ERR-511FE`** · `0x511fe074` · `ulERR_ABORT_INVALID_USE_OF_BIND_TYPE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Invalid use of bind type: &lt;0%d&gt;.
- **Cause:** The specified bind type has not been defined.
- **Action:** Check the list of defined bind types and try again.

**`ERR-511FF`** · `0x511ff075` · `ulERR_ABORT_INVALID_USE_OF_FIELD_TYPE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Invalid use of field type: &lt;0%d&gt;.
- **Cause:** The specified field type has not been defined.
- **Action:** Check the field type.

**`ERR-51200`** · `0x51200076` · `ulERR_ABORT_TOO_MANY_STATEMENT` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** There are too many allocated statements.
- **Cause:** Too many statements are allocated.
- **Action:** Remove unused statements.

**`ERR-51201`** · `0x51201079` · `ulERR_ABORT_INVALID_BOOKMARK_VALUE` · SQLSTATE `HY111` · [Back to contents](#contents)

- **Description:** Invalid bookmark value.
- **Cause:** FetchOrientation is SQL_FETCH_BOOKMARK, but the SQL_ATTR_FETCH_BOOKMARK_PTR value is NULL or invalid.
- **Action:** Check your application.

**`ERR-51204`** · `0x5120407c` · `ulERR_ABORT_RESTRICTED_DATATYPE_VIOLATION_BOOKMARK_TYPE` · SQLSTATE `07006` · [Back to contents](#contents)

- **Description:** Restricted data type attribute violation.
- **Cause:** Column 0 is bound with SQL_C_BOOKMARK when SQL_ATTR_USE_BOOKMARKS value is SQL_UB_VARIABLE, or is bound with SQL_C_VARBOOKMARK when SQL_ATTR_USE_BOOKMARKS value is not SQL_UB_VARIABLE.
- **Action:** Set SQL_ATTR_USE_BOOKMARKS to SQL_UB_VARIABLE when binding Column 0 with SQL_C_VARBOOKMARK, or to SQL_UB_FIXED otherwise.

**`ERR-51205`** · `0x5120507d` · `ulERR_ABORT_PROGRAM_TYPE_OUT_OF_RANGE` · SQLSTATE `HY003` · [Back to contents](#contents)

- **Description:** Data type in program out of range.
- **Cause:** ColumnNumber argument is 0 and TargetType does not match bookmark setting.
- **Action:** Use SQL_C_VARBOOKMARK for a variable bookmark, or SQL_C_BOOKMARK for a static bookmark.

**`ERR-51207`** · `0x5120707f` · `ulERR_ABORT_CURSOR_OP_CONFLICT` · SQLSTATE `01001` · [Back to contents](#contents)

- **Description:** Cursor operation conflict.
- **Cause:** The target rows for the UPDATE or DELETE operation could not be found, or have already been updated or deleted.
- **Action:** Refetch before executing UPDATE or DELETE, and do not execute UPDATE or DELETE on deleted rows.

**`ERR-51208`** · `0x51208080` · `ulERR_ABORT_DOES_NOT_MATCH_COLUMN_LIST` · SQLSTATE `21S02` · [Back to contents](#contents)

- **Description:** Type and number of columns in derived table does not match column list.
- **Cause:** The column on which to perform the operation could not be found.
- **Action:** Check if the column is unbound, read-only, or if the length/indicator value is SQL_COLUMN_IGNORE.

**`ERR-51209`** · `0x5120903c` · `ulERR_ABORT_NUMERIC_PRECISION_OUT_OF_RANGE` · SQLSTATE `22003` · [Back to contents](#contents)

- **Description:** Numeric value out of range. The value exceeded the numeric precision range of SQL_NUMERIC_STRUCT.
- **Cause:** The value exceeded the numeric precision range of SQL_NUMERIC_STRUCT.
- **Action:** Change the value or increase the precision.

**`ERR-5120A`** · `0x5120a077` · `ulERR_ABORT_INVALID_INDICATOR` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Invalid indicator value.
- **Cause:** The indicator value was invalid.
- **Action:** Initialize the indicator value.

**`ERR-5120B`** · `0x5120b078` · `ulERR_ABORT_FAIL_OBTAIN_ERROR_INFORMATION` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** failed to obtain error information.
- **Cause:** Failed to obtain error information.
- **Action:** Contact DBVM support.

**`ERR-5120C`** · `0x5120c081` · `ulERR_ABORT_SSL_OPERATION_FAILURE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** SSL operation failure. &lt;0%s&gt;.
- **Cause:** SSL operation failure.
- **Action:** Check the detailed error and take appropriate action.

**`ERR-5120D`** · `0x5120d082` · `ulERR_ABORT_SSL_LIBRARY_ERROR` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failed to load the OpenSSL library - &lt;0%s&gt;.
- **Cause:** Failed to open the library or load functions from the library.
- **Action:** Check whether or not the library has been installed and set properly.

**`ERR-5120E`** · `0x5120e083` · `ulERR_ABORT_SSL_LINK_FAILURE` · SQLSTATE `08S01` · [Back to contents](#contents)

- **Description:** SSL link failure. &lt;0%s&gt;.
- **Cause:** SSL link failure.
- **Action:** Check the detailed error code and take appropriate action.

**`ERR-51210`** · `0x51210087` · `ulERR_ABORT_IPCDA_MESSAGE_TOO_LONG` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Exceeding message size for maximum size of IPCDA buffer(&lt;0%d&gt;).
- **Cause:** The message to convey exceeds the maximum size of IPCDA buffer.
- **Action:** Use another connection type.

**`ERR-51211`** · `0x51211088` · `ulERR_ABORT_IPCDA_UNSUPPORTED_FUNCTION` · SQLSTATE `HYC00` · [Back to contents](#contents)

- **Description:** Unsupported function for IPCDA.
- **Cause:** The function is not supported in IPCDA.
- **Action:** Use another connection type.

**`ERR-51212`** · `0x51212089` · `ulERR_ABORT_IPCDA_UNSUPPORTED_SQL_DATA_TYPE` · SQLSTATE `HYC00` · [Back to contents](#contents)

- **Description:** Unsupported SQL data type(&lt;0%d&gt;) for IPCDA.
- **Cause:** Unsupported SQL data type in IPCDA was used.
- **Action:** Use another connection type.

**`ERR-51213`** · `0x5121308a` · `ulERR_ABORT_IPCDA_UNSUPPORTED_C_DATA_TYPE` · SQLSTATE `HYC00` · [Back to contents](#contents)

- **Description:** Unsupported C data type(&lt;0%d&gt;) for IPCDA.
- **Cause:** Unsupported C data type in IPCDA was used.
- **Action:** Use another connection type.

**`ERR-51214`** · `0x5121408b` · `ulERR_ABORT_SHARD_ERROR` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** The &lt;0%s&gt; of client-side sharding failed due to the following reason: &lt;1%s&gt;.
- **Cause:** The operation of client-side sharding is invalid.
- **Action:** Take an appropriate measure for the error.

**`ERR-51215`** · `0x5121508c` · `ulERR_ABORT_SHARD_CLI_ERROR` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** The &lt;0%s&gt; of client-side sharding failed.: &lt;1%s&gt;.
- **Cause:** The operation of shard data node failed.
- **Action:** Take an appropriate measure for the error.

**`ERR-51216`** · `0x5121608d` · `ulERR_ABORT_SHARD_NODE_FAILOVER_IS_NOT_AVAILABLE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failover is not available.
- **Cause:** Failed to connect to shard library or coordinates.
- **Action:** Check the shard node status or network.

**`ERR-51217`** · `0x5121708e` · `ulERR_ABORT_SHARD_NODE_INVALID_TOUCH` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** This is an invalid transaction performing on multiple nodes.(The previous access node[&lt;0%s&gt;,&lt;1%s&gt;:&lt;2%d&gt;], the current access node[&lt;3%s&gt;,&lt;4%s&gt;:&lt;5%d&gt;]).
- **Cause:** Each transaction is performed only on a single shard data node.
- **Action:** Complete the transaction being currently executed.

**`ERR-51218`** · `0x5121808f` · `ulERR_ABORT_SHARD_VERSION_MISMATCH` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Mismatched Shard version.
- **Cause:** The shard versions of server and client do not correspond.
- **Action:** Use the identical shard and client versions.

**`ERR-51219`** · `0x51219090` · `ulERR_ABORT_SHARD_DATA_NODE_CONNECTION_FAILURE` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt;.
- **Cause:** An error occurred during the data node connection.
- **Action:** Take appropriate measures after verifying the data node and error number.

**`ERR-5121A`** · `0x5121a09b` · `ulERR_ABORT_INVALID_ALTIBASE_IB_PORT_NO` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** Connection string does not have PORT_NO, and environment variable ALTIBASE_IB_PORT_NO does not have a valid value : &lt;0%s&gt;.
- **Cause:** The connection type is IB, but the connection string does not specify a PORT_NO. Further, the environment variable ALTIBASE_IB_PORT_NO is not valid.
- **Action:** Set the ALTIBASE_IB_PORT_NO environment variable correctly. Or specify PORT_NO in the connection string.

**`ERR-5121B`** · `0x5121b09c` · `ulERR_ABORT_PORT_NO_ALTIBASE_IB_PORT_NO_NOT_SET` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Neither PORT_NO in the connection string nor the ALTIBASE_IB_PORT_NO environment variable has been set.
- **Cause:** A port has not been set.
- **Action:** Set the port with a connection string or the ALTIBASE_IB_PORT_NO environment variable.

**`ERR-5121C`** · `0x5121c09d` · `ulERR_ABORT_IB_RCONNECT_INVALIDARG` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** Invalid rconnect() argument.
- **Cause:** An argument for the rconnect() function was invalid.
- **Action:** Check the IP and host name.

**`ERR-5121D`** · `0x5121d085` · `ulERR_ABORT_INVALID_ALTIBASE_SSL_PORT_NO` · SQLSTATE `HY024` · [Back to contents](#contents)

- **Description:** Connection string does not have PORT_NO, and environment variable ALTIBASE_SSL_PORT_NO does not have a valid value : &lt;0%s&gt;.
- **Cause:** The connection type is SSL, but the connection string does not specify a PORT_NO. Further, the environment variable ALTIBASE_SSL_PORT_NO is not valid.
- **Action:** Set the ALTIBASE_SSL_PORT_NO environment variable correctly. Or specify PORT_NO in the connection string.

**`ERR-5121E`** · `0x5121e086` · `ulERR_ABORT_PORT_NO_ALTIBASE_SSL_PORT_NO_NOT_SET` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Neither PORT_NO in the connection string nor the ALTIBASE_SSL_PORT_NO environment variable has been set.
- **Cause:** A port has not been set.
- **Action:** Set the port with a connection string or the ALTIBASE_SSL_PORT_NO environment variable.

**`ERR-5121F`** · `0x5121f091` · `ulERR_ABORT_SHARD_META_CHANGED` · SQLSTATE `01000` · [Back to contents](#contents)

- **Description:** The shard meta information was changed.
- **Cause:** The shard meta information was changed.
- **Action:** Re-execute application logic.

**`ERR-51220`** · `0x51220092` · `ulERR_ABORT_SHARD_INTERNAL_ERROR` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** The shard internal server error (&lt;0%s&gt;).
- **Cause:** Unexepected error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-51221`** · `0x51221093` · `ulERR_ABORT_SHARD_UNSUPPORTED_FUNCTION` · SQLSTATE `HYC00` · [Back to contents](#contents)

- **Description:** The &lt;0%s&gt; is not supported in shard client library.
- **Cause:** This function is not supported in shard client library.
- **Action:** Do not use this function.

**`ERR-51222`** · `0x51222094` · `ulERR_ABORT_FEATURE_NOT_IMPLEMENTED_IN_SHARD` · SQLSTATE `HYC00` · [Back to contents](#contents)

- **Description:** This feature is not implemented.
- **Cause:** An unsupported attribute was used in shard client library.
- **Action:** Check the attribute.

**`ERR-51223`** · `0x51223095` · `ulERR_ABORT_NEED_ROLLBACK` · SQLSTATE `HYC00` · [Back to contents](#contents)

- **Description:** Failed to execute the statement, because the global transaction has been terminated.
- **Cause:** After failing to commit in global transaction level, rollback is necessary to execute a statement to a remote server.
- **Action:** Execute rollback and retry the statement.

**`ERR-51224`** · `0x51224096` · `ulERR_ABORT_INVALID_LOCATOR_HANDLE` · SQLSTATE `IH` · [Back to contents](#contents)

- **Description:** Invalid Locator Handle.
- **Cause:** A locator handle is invalid.
- **Action:** Check if the locator is 0.

**`ERR-51225`** · `0x51225097` · `ulERR_ABORT_SHARD_MULTIPLE_ERRORS` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Multiple errors occurred on each of shard nodes.
- **Cause:** Multiple errors occurred on each of shard nodes.
- **Action:** Check the error messages on each shard node.

**`ERR-51226`** · `0x51226098` · `ulERR_ABORT_FAILED_TO_PROPAGATE_SHARD_META_NUMBER` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failed to propagate shard meta number.
- **Cause:** Failed to propagate shard meta number.
- **Action:** Check the shard node status or network.

**`ERR-51227`** · `0x51227099` · `ulERR_ABORT_FAILED_TO_COMMIT` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Failed to commit a remote transaction. (ERR-&lt;0%x&gt; [&lt;1%s&gt;] &lt;2%s&gt;).
- **Cause:** A network problem occurred.
- **Action:** Verify the state of link on the remote node. Execute rollback and try again.

**`ERR-51228`** · `0x5122809a` · `ulERR_ABORT_FAILOVER_ABORT` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Shard library Connection failover aborted due to User Connection loss.
- **Cause:** A network problem occurred.
- **Action:** Verify the state of link on the remote node. Execute rollback and try again.

**`ERR-52000`** · `0x52000000` · `ulERR_IGNORE_NO_ERROR` · SQLSTATE `00000` · [Back to contents](#contents)

- **Description:** Success.
- **Cause:** This is not an error.
- **Action:** You can ignore this error message.

**`ERR-52011`** · `0x52011006` · `ulERR_IGNORE_OPTION_VALUE_CHANGED` · SQLSTATE `01S02` · [Back to contents](#contents)

- **Description:** Option value changed. &lt;0%s&gt;.
- **Cause:** The set option value has been changed.
- **Action:** Check the option value.

**`ERR-52027`** · `0x52027014` · `ulERR_IGNORE_RIGHT_TRUNCATED` · SQLSTATE `01004` · [Back to contents](#contents)

- **Description:** String data right-truncated.
- **Cause:** The buffer was not large enough to return the entire string.
- **Action:** Check the buffer size.

**`ERR-52046`** · `0x5204601f` · `ulERR_IGNORE_FRACTIONAL_TRUNCATION` · SQLSTATE `01S07` · [Back to contents](#contents)

- **Description:** Fractional truncation.
- **Cause:** The data returned for an input/output or output parameter was truncated.
- **Action:** Contact DBVM support.

**`ERR-52063`** · `0x5206302e` · `ulERR_IGNORE_CONNECTION_STR_IGNORED` · SQLSTATE `01S00` · [Back to contents](#contents)

- **Description:** Connection string pair [&lt;0%s&gt; = {&lt;1%s&gt;};] ignored.
- **Cause:** The connection string keyword is invalid or has no value.
- **Action:** Check the keyword or value.

**`ERR-5206F`** · `0x5206f034` · `ulERR_IGNORE_FETCH_BEFORE_RESULTSET` · SQLSTATE `01S06` · [Back to contents](#contents)

- **Description:** A fetch attempt made before the result set returned the first rowset.
- **Cause:** A fetch attempt made before the result set returned the first rowset.
- **Action:** You may safely ignore this error.

**`ERR-52087`** · `0x52087047` · `ulERR_IGNORE_VALUE_TOO_BIG` · SQLSTATE `01000` · [Back to contents](#contents)

- **Description:** The value is too big to fit in the parameter variable.
- **Cause:** The rowcount value exceeds the out parameter maximum value.
- **Action:** You may safely ignore this error.

**`ERR-5208C`** · `0x5208c04c` · `ulERR_IGNORE_PASSWORD_GRACE_PERIOD` · SQLSTATE `01000` · [Back to contents](#contents)

- **Description:** The password will expire within &lt;0%d&gt; day(s).
- **Cause:** The password expiration date is approaching.
- **Action:** Change the password before it expires.

**`ERR-52202`** · `0x5220207a` · `ulERR_IGNORE_HOLE_DETECTED` · SQLSTATE `02502` · [Back to contents](#contents)

- **Description:** Delete or update hole detected.
- **Cause:** A row in the result table is missing or changed.
- **Action:** Check the indicator variable and handle the hole accordingly.

**`ERR-52203`** · `0x5220307b` · `ulERR_IGNORE_HOLE_DETECTED_BUT_NO_INDICATOR` · SQLSTATE `24519` · [Back to contents](#contents)

- **Description:** Hole detected but no indicator variable provided.
- **Cause:** A hole was found in the result table, but no row status indicator variable was provided.
- **Action:** Set row-status indicator variables.

**`ERR-52206`** · `0x5220607e` · `ulERR_IGNORE_ERROR_IN_ROW` · SQLSTATE `01S01` · [Back to contents](#contents)

- **Description:** Error(s) in row(s).
- **Cause:** One or more rows could not be processed.
- **Action:** Check the error information.

**`ERR-5220F`** · `0x5220f084` · `ulERR_IGNORE_CANNOT_BE_PREFETCHED_ASYNC` · SQLSTATE `HY000` · [Back to contents](#contents)

- **Description:** Synchronous prefetch is executed since the asynchronous prefetch failed.
- **Cause:** Other statement is performing asynchronous prefetch.
- **Action:** Retry asynchronous prefetch after closing the cursor of statement.
### 4.7. LA

Log Analyzer: reading and parsing logs and converting data. Family codes start with `0x5`.

**`ERR-50008`** · `0x50008008` · `ulaERR_FATAL_TX_ALREADY_BEGIN` · [Back to contents](#contents)

- **Description:** Transaction has already begun [&lt;0%u&gt;:&lt;1%u&gt;].
- **Cause:** Transaction already exists in the Transaction ID's slot.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5000A`** · `0x5000a00a` · `ulaERR_FATAL_MUTEX_INITIALIZE` · [Back to contents](#contents)

- **Description:** Failed to initialize mutex [&lt;0%s&gt;].
- **Cause:** Failed to initialize a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5000B`** · `0x5000b00b` · `ulaERR_FATAL_MUTEX_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to destroy mutex [&lt;0%s&gt;].
- **Cause:** Failed to destroy a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5000C`** · `0x5000c00c` · `ulaERR_FATAL_MUTEX_LOCK` · [Back to contents](#contents)

- **Description:** Failed to lock mutex [&lt;0%s&gt;].
- **Cause:** Failed to lock a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5000D`** · `0x5000d00d` · `ulaERR_FATAL_MUTEX_UNLOCK` · [Back to contents](#contents)

- **Description:** Failed to unlock mutex [&lt;0%s&gt;].
- **Cause:** Failed to unlock a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-51006`** · `0x51006006` · `ulaERR_ABORT_MEMORY_ALLOC` · [Back to contents](#contents)

- **Description:** Memory allocation failure.
- **Cause:** Insufficient memory.
- **Action:** Check the amount of free memory.

**`ERR-51012`** · `0x51012012` · `ulaERR_ABORT_META_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The meta information does not exist.
- **Cause:** The meta information does not exist.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-51013`** · `0x51013013` · `ulaERR_ABORT_NET_INITIALIZE_CONTEXT` · [Back to contents](#contents)

- **Description:** Failed to initialize network context [&lt;0%s&gt;].
- **Cause:** Internal API error.
- **Action:** Please send a bug report to the vendor.

**`ERR-51015`** · `0x51015015` · `ulaERR_ABORT_NET_TIMEOUT` · [Back to contents](#contents)

- **Description:** Network timeout [&lt;0%s&gt;].
- **Cause:** A network timeout occurred.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-51016`** · `0x51016016` · `ulaERR_ABORT_NET_READ` · [Back to contents](#contents)

- **Description:** Network read failure [&lt;0%s&gt;, &lt;1%u&gt;].
- **Cause:** Network or DBVM Log Analysis API problem.
- **Action:** Check the network and environment variables.

**`ERR-51017`** · `0x51017017` · `ulaERR_ABORT_NET_EXIT` · [Back to contents](#contents)

- **Description:** Already exited network session [&lt;0%s&gt;].
- **Cause:** The network exit flag has already been set.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-51018`** · `0x51018018` · `ulaERR_ABORT_NET_UNEXPECTED_PROTOCOL` · [Back to contents](#contents)

- **Description:** Unexpected network protocol [&lt;0%s&gt;].
- **Cause:** Invalid protocol.
- **Action:** Check the replication protocol version.

**`ERR-51019`** · `0x51019019` · `ulaERR_ABORT_NET_FINALIZE_PROTOCOL` · [Back to contents](#contents)

- **Description:** Failed to finalize network protocol [&lt;0%s&gt;].
- **Cause:** Internal API error.
- **Action:** Please send a bug report to the vendor.

**`ERR-5101A`** · `0x5101a01a` · `ulaERR_ABORT_NET_FINALIZE_CONTEXT` · [Back to contents](#contents)

- **Description:** Failed to finalize network context [&lt;0%s&gt;].
- **Cause:** Internal API error.
- **Action:** Please send a bug report to the vendor.

**`ERR-5101B`** · `0x5101b01b` · `ulaERR_ABORT_NET_WRITE` · [Back to contents](#contents)

- **Description:** Network write failure [&lt;0%s&gt;, &lt;1%u&gt;].
- **Cause:** Network or DBVM Log Analysis API problem.
- **Action:** Check the network and environment variables.

**`ERR-5101C`** · `0x5101c01c` · `ulaERR_ABORT_NET_FLUSH` · [Back to contents](#contents)

- **Description:** Network flush failure [&lt;0%s&gt;, &lt;1%u&gt;].
- **Cause:** Network or DBVM Log Analysis API problem.
- **Action:** Check the network and environment variables.

**`ERR-5101E`** · `0x5101e01e` · `ulaERR_ABORT_MEM_POOL_ALLOC` · [Back to contents](#contents)

- **Description:** Memory allocation failure in pool.
- **Cause:** The memory pool for XLogs is exhausted.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5101F`** · `0x5101f01f` · `ulaERR_ABORT_MEM_POOL_FREE` · [Back to contents](#contents)

- **Description:** Memory free failure in pool.
- **Cause:** Internal API error.
- **Action:** Please send a bug report to the vendor.

**`ERR-51020`** · `0x51020020` · `ulaERR_ABORT_MEM_POOL_INITIALIZE` · [Back to contents](#contents)

- **Description:** Failed to initialize memory pool.
- **Cause:** Failed to allocate a memory pool for XLogs.
- **Action:** Verify that there is enough available memory.

**`ERR-51021`** · `0x51021021` · `ulaERR_ABORT_MEM_POOL_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to destroy memory pool.
- **Cause:** Internal API error.
- **Action:** Please send a bug report to the vendor.

**`ERR-51022`** · `0x51022022` · `ulaERR_ABORT_LINK_SHUTDOWN` · [Back to contents](#contents)

- **Description:** Failed to shut down link.
- **Cause:** Failed to shut down network.
- **Action:** You may safely ignore this message.

**`ERR-51023`** · `0x51023023` · `ulaERR_ABORT_LINK_FREE` · [Back to contents](#contents)

- **Description:** Failed to free link.
- **Cause:** Failed to free network memory.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-51024`** · `0x51024024` · `ulaERR_ABORT_PROTOCOL_DIFF` · [Back to contents](#contents)

- **Description:** Different protocol versions.
- **Cause:** The replication protocol version is different from that of XLog Sender.
- **Action:** Check the version of the XLog Sender protocol.

**`ERR-51027`** · `0x51027027` · `ulaERR_ABORT_LINK_ALLOC` · [Back to contents](#contents)

- **Description:** Failed to allocate link.
- **Cause:** Failed to allocate network resources.
- **Action:** Verify that there are enough available system resources. Take appropriate action if necessary.

**`ERR-51028`** · `0x51028028` · `ulaERR_ABORT_LINK_LISTEN` · [Back to contents](#contents)

- **Description:** Failed to listen for link.
- **Cause:** Failed to listen to a connection on a socket.
- **Action:** Check the port status.

**`ERR-51029`** · `0x51029029` · `ulaERR_ABORT_LINK_WAIT` · [Back to contents](#contents)

- **Description:** Failed to wait for link.
- **Cause:** Failed while waiting for a link.
- **Action:** Check the network status.

**`ERR-5102A`** · `0x5102a02a` · `ulaERR_ABORT_LINK_ACCEPT` · [Back to contents](#contents)

- **Description:** Failed to accept link.
- **Cause:** Failed to accept a connection on a socket.
- **Action:** Check the network status.

**`ERR-5102B`** · `0x5102b02b` · `ulaERR_ABORT_LINK_SET` · [Back to contents](#contents)

- **Description:** Failed to set link for session.
- **Cause:** cmiSetLinkForSession() failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-5102C`** · `0x5102c02c` · `ulaERR_ABORT_SESSION_ADD` · [Back to contents](#contents)

- **Description:** Failed to add session.
- **Cause:** cmiAddSession() failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-5103F`** · `0x5103f03f` · `ulaERR_ABORT_TABLE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Table Not Found [&lt;0%s&gt;, &lt;1%lu&gt;].
- **Cause:** Failed to retrieve table information from the XLog Collector.
- **Action:** Use the XLog Collector that has information of the table or check the application logic.

**`ERR-51040`** · `0x51040040` · `ulaERR_ABORT_COLUMN_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Column Not Found [&lt;0%s&gt;, &lt;1%u&gt;].
- **Cause:** Failed to retrieve the column from the XLog Collector.
- **Action:** Use the XLog Collector that has information of the table column or check the application logic.

**`ERR-51041`** · `0x51041041` · `ulaERR_ABORT_NOT_INIT_TXTABLE` · [Back to contents](#contents)

- **Description:** Transaction table not initialized.
- **Cause:** The transaction table was not initialized.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-51042`** · `0x51042042` · `ulaERR_ABORT_NO_ENV_VARIABLE` · [Back to contents](#contents)

- **Description:** Environment variable &lt;0%s&gt; is not set.
- **Cause:** Environment variable cannot be found.
- **Action:** Set the environment variable.

**`ERR-51043`** · `0x51043043` · `ulaERR_ABORT_NullSourceData` · [Back to contents](#contents)

- **Description:** Found that source data was NULL, when converting MT source data to CM data.
- **Cause:** The data source contains an DBVM Value that is NULL.
- **Action:** Check that the application has properly passed the DBVM Value when using the API.

**`ERR-51044`** · `0x51044044` · `ulaERR_ABORT_InvalidMantissaLength` · [Back to contents](#contents)

- **Description:** The mantissa length( &lt;%d&gt; ) of source data exceeds the limit of mantissa length.
- **Cause:** The data source contains invalid Numeric data.
- **Action:** Check whether the data source has been passed properly.

**`ERR-51045`** · `0x51045045` · `ulaERR_ABORT_INVALID_DATA_CONVERSION` · [Back to contents](#contents)

- **Description:** Invalid data conversion.
- **Cause:** Invalid data source.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-51046`** · `0x51046046` · `ulaERR_ABORT_NUMERIC_CONVERSION_OVERFLOW` · [Back to contents](#contents)

- **Description:** Numeric conversion overflow.
- **Cause:** An overflow occurred while converting to the numeric data type because it exceeded the range.
- **Action:** Check the data type and whether the value is within range.

**`ERR-51047`** · `0x51047047` · `ulaERR_ABORT_MEM_ALLOC_GET_INSTANCE` · [Back to contents](#contents)

- **Description:** Failed to create an instance of the memory allocator [&lt;0%s&gt;].
- **Cause:** Failed to instantiate the memory allocator object.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-51048`** · `0x51048048` · `ulaERR_ABORT_MEM_ALLOC_SET_ATTR` · [Back to contents](#contents)

- **Description:** Failed to set memory allocator attributes [&lt;0%s&gt;].
- **Cause:** Failed to set attributes on the memory allocator object.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-51049`** · `0x51049049` · `ulaERR_ABORT_ALLOC_CM_BLOCK` · [Back to contents](#contents)

- **Description:** Failed to allocate communication block [&lt;0%s&gt;].
- **Cause:** Failed to allocate memory.
- **Action:** Verify that there is enough available memory.

**`ERR-5104A`** · `0x5104a04a` · `ulaERR_ABORT_FREE_CM_BLOCK` · [Back to contents](#contents)

- **Description:** Failed to free communication block [&lt;0%s&gt;].
- **Cause:** Failed to free memory.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5104B`** · `0x5104b04b` · `ulaERR_ABORT_INSUFFICIENT_XLOG_POOL` · [Back to contents](#contents)

- **Description:** ALA XLog Collector cannot receive allocable XLog because the XLog in XLog Pool is all consumed.
- **Cause:** There is no XLog that is available for use in the XLog Pool.
- **Action:** In order to receive the allocable XLog in ALA Application, restart ALA sender after raising the values of ALA_XLOG_POOL_SIZE. Refer to Adapter for Oracle User��s Manual for more information.

**`ERR-52000`** · `0x52000000` · `ulaERR_IGNORE_LOG_MGR_INITIALIZE` · [Back to contents](#contents)

- **Description:** Failed to initialize log manager.
- **Cause:** Failed to initialize the Log Manager.
- **Action:** Verify that the file path is correct and that you have permission for the file. Check disk space.

**`ERR-52001`** · `0x52001001` · `ulaERR_IGNORE_LOG_FILE_OPEN` · [Back to contents](#contents)

- **Description:** Failed to open log file.
- **Cause:** Failed to open the log file.
- **Action:** Check the maximum number of files that can be open. - Verify that the file path is correct and that you have permission for the file.

**`ERR-52002`** · `0x52002002` · `ulaERR_IGNORE_LOG_FILE_CLOSE` · [Back to contents](#contents)

- **Description:** Failed to close log file.
- **Cause:** Failed to close the log file.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-52003`** · `0x52003003` · `ulaERR_IGNORE_LOG_MGR_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to detroy log manager.
- **Cause:** Failed to destroy the Log Manager.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-52004`** · `0x52004004` · `ulaERR_IGNORE_LOG_MGR_LOCK` · [Back to contents](#contents)

- **Description:** Failed to lock log manager.
- **Cause:** Internal API error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-52005`** · `0x52005005` · `ulaERR_IGNORE_LOG_MGR_UNLOCK` · [Back to contents](#contents)

- **Description:** Failed to unlock log manager.
- **Cause:** Internal API error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-52007`** · `0x52007007` · `ulaERR_IGNORE_GEMOETRY_ENDIAN` · [Back to contents](#contents)

- **Description:** Endian conversion of geometry type failed [&lt;0%s&gt;, &lt;1%u&gt;].
- **Cause:** This is an internal API error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-52009`** · `0x52009009` · `ulaERR_IGNORE_NOT_ACTIVE_TX` · [Back to contents](#contents)

- **Description:** Inactive transaction [&lt;0%u&gt;].
- **Cause:** Transaction is not active.
- **Action:** Check DBVM Log Analysis API.

**`ERR-5200E`** · `0x5200e00e` · `ulaERR_IGNORE_LINKEDLIST_NOT_EMPTY` · [Back to contents](#contents)

- **Description:** Linked list is not empty.
- **Cause:** Internal API error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5200F`** · `0x5200f00f` · `ulaERR_IGNORE_PARAMETER_NULL` · [Back to contents](#contents)

- **Description:** Null parameter [&lt;0%s&gt;].
- **Cause:** Input or output parameter is null.
- **Action:** Check DBVM Log Analysis API.

**`ERR-52010`** · `0x52010010` · `ulaERR_IGNORE_INVALID_ROLE` · [Back to contents](#contents)

- **Description:** Invalid Role [&lt;0%d&gt;].
- **Cause:** DBVM Log Analysis API supports only XLog Sender.
- **Action:** Check XLog Sender DDL.

**`ERR-52011`** · `0x52011011` · `ulaERR_IGNORE_INVALID_REPLICATION_FLAGS` · [Back to contents](#contents)

- **Description:** Invalid replication flags [&lt;0%u&gt;].
- **Cause:** Unsupported protocol.
- **Action:** You may safely ignore this message.

**`ERR-52014`** · `0x52014014` · `ulaERR_IGNORE_NET_TIMEOUT` · [Back to contents](#contents)

- **Description:** Network timeout [&lt;0%s&gt;].
- **Cause:** A network timeout occurred.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-5201D`** · `0x5201d01d` · `ulaERR_IGNORE_PARAMETER_INVALID` · [Back to contents](#contents)

- **Description:** Invalid parameter [&lt;0%s&gt;].
- **Cause:** A parameter is invalid.
- **Action:** Check DBVM Log Analysis API.

**`ERR-52025`** · `0x52025025` · `ulaERR_IGNORE_SOCKET_TYPE_NONE` · [Back to contents](#contents)

- **Description:** Socket type not selected.
- **Cause:** The socket type has not been selected.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-52026`** · `0x52026026` · `ulaERR_IGNORE_SOCKET_TYPE_NOT_SUPPORT` · [Back to contents](#contents)

- **Description:** Socket type not supported.
- **Cause:** The socket type is not supported.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-5202D`** · `0x5202d02d` · `ulaERR_IGNORE_XLOG_SENDER_NAME_DIFF` · [Back to contents](#contents)

- **Description:** Different XLog Sender name [&lt;0%s&gt;:&lt;1%s&gt;].
- **Cause:** The local XLog sender name is different from the remote name.
- **Action:** Check the XLog Sender DDL and Log Analysis API.

**`ERR-5202E`** · `0x5202e02e` · `ulaERR_IGNORE_SOCKET_ALREADY_INITIALIZE` · [Back to contents](#contents)

- **Description:** Socket already initialized.
- **Cause:** Socket can be initialized only once.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-5202F`** · `0x5202f02f` · `ulaERR_IGNORE_SOCKET_NOT_SUPPORT_API` · [Back to contents](#contents)

- **Description:** Socket does not support API.
- **Cause:** The socket does not support the API.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-52030`** · `0x52030030` · `ulaERR_IGNORE_AUTH_INFO_ONE` · [Back to contents](#contents)

- **Description:** One piece of authentication information is needed.
- **Cause:** The TCP socket type needs at least one piece of authentication information.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-52031`** · `0x52031031` · `ulaERR_IGNORE_AUTH_INFO_MAX` · [Back to contents](#contents)

- **Description:** Amount of authentication information already reached maximum.
- **Cause:** The amount of authentication information has already reached the maximum.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-52032`** · `0x52032032` · `ulaERR_IGNORE_AUTH_FAIL` · [Back to contents](#contents)

- **Description:** Authentication failure.
- **Cause:** Peer authentication information do not exist.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-52033`** · `0x52033033` · `ulaERR_IGNORE_XLOG_POOL_EMPTY` · [Back to contents](#contents)

- **Description:** XLog pool is empty.
- **Cause:** XLog pool is empty.
- **Action:** Check the DBVM Log Analysis API.

**`ERR-52034`** · `0x52034034` · `ulaERR_IGNORE_API_INITIALIZE` · [Back to contents](#contents)

- **Description:** Global initialization failed.
- **Cause:** ALA_InitializeAPI() failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-52035`** · `0x52035035` · `ulaERR_IGNORE_API_DESTROY` · [Back to contents](#contents)

- **Description:** Global termination failed.
- **Cause:** Invalid ALA_Handle.
- **Action:** Check the ALA_Handle.

**`ERR-52036`** · `0x52036036` · `ulaERR_IGNORE_MTD_MODULE_GET` · [Back to contents](#contents)

- **Description:** Failed to get MTD Module [&lt;0%s&gt;, &lt;1%u&gt;].
- **Cause:** This is an internal error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-52037`** · `0x52037037` · `ulaERR_IGNORE_MTD_ENCODE` · [Back to contents](#contents)

- **Description:** Failed to encode MTD Module [&lt;0%s&gt;].
- **Cause:** This is an internal error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-52038`** · `0x52038038` · `ulaERR_IGNORE_CMT_INITIALIZE` · [Back to contents](#contents)

- **Description:** Failed to initialize CMT.
- **Cause:** cmtAnyInitialize() failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-52039`** · `0x52039039` · `ulaERR_IGNORE_CMT_FINALIZE` · [Back to contents](#contents)

- **Description:** Failed to finalize CMT.
- **Cause:** This is an internal API error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5203A`** · `0x5203a03a` · `ulaERR_IGNORE_DIAG_HEADER_CREATE` · [Back to contents](#contents)

- **Description:** Failed to create diagnostic header.
- **Cause:** This is an internal API error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5203B`** · `0x5203b03b` · `ulaERR_IGNORE_DIAG_HEADER_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to destroy diagnostic header.
- **Cause:** This is an internal API error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5203C`** · `0x5203c03c` · `ulaERR_IGNORE_MT_TO_CMT_CONVERT` · [Back to contents](#contents)

- **Description:** Failed to convert MT value to CMT value.
- **Cause:** This is an internal API error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-5203D`** · `0x5203d03d` · `ulaERR_IGNORE_CMT_TO_COLUMN_COPY` · [Back to contents](#contents)

- **Description:** Failed to copy CMT value to ulnColumn value.
- **Cause:** ulnDataWritePacketToCache() failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-5203E`** · `0x5203e03e` · `ulaERR_IGNORE_COLUMN_TO_ODBC_CONVERT` · [Back to contents](#contents)

- **Description:** Failed to convert ulnColumn value to ODBC C value.
- **Cause:** Failed to convert the column passed as an argument to a datatype supported by ODBC.
- **Action:** Refer to the log file specified for ALA_EnableLogging and pass a data type supported by ODBC.

### 4.8. LP

APRE: embedded SQL precompiler. Family codes start with `0x5`.

**`ERR-51000`** · `0x51000000` · `ulpERR_ABORT_FILE_OPEN_ERROR` · [Back to contents](#contents)

- **Description:** Failed to open file: &lt;0%s&gt;, errno=&lt;1%d&gt;.
- **Cause:** Failed to open the file.
- **Action:** Check the file path is valid and the client application has enough privileges.

**`ERR-51001`** · `0x51001001` · `ulpERR_ABORT_COMP_Invaild_File_Size` · [Back to contents](#contents)

- **Description:** FileSize (&lt;0%s&gt;) is zero.
- **Cause:** The file size is zero.
- **Action:** Check the file.

**`ERR-51002`** · `0x51002002` · `ulpERR_ABORT_FILE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** File not found: &lt;0%s&gt;.
- **Cause:** File or directory does not exist.
- **Action:** Check the path or create file or change the code.

**`ERR-51003`** · `0x51003003` · `ulpERR_ABORT_FILE_DELETE_ERROR` · [Back to contents](#contents)

- **Description:** Failed to delete file: &lt;0%s&gt;, errno=&lt;1%u&gt;.
- **Cause:** Failed to delete the file.
- **Action:** Check the file path is valid and the client application has enough privileges.

**`ERR-51004`** · `0x51004004` · `ulpERR_ABORT_Memory_Alloc_Error` · [Back to contents](#contents)

- **Description:** Memory allocation error.
- **Cause:** Memory is full or process heap corruption occurred.
- **Action:** If this error occurs on the client, reduce the amount of memory being used by the client application. If this error occurs on the server, verify that there is enough memory.

**`ERR-51005`** · `0x51005005` · `ulpERR_ABORT_Latch_Init_Error` · [Back to contents](#contents)

- **Description:** Latch initialize error. (&lt;1%s&gt;:&lt;0%d&gt; ).
- **Cause:** The system encountered an internal server error.
- **Action:** Contact DBVM support.

**`ERR-51006`** · `0x51006006` · `ulpERR_ABORT_Latch_Read_Error` · [Back to contents](#contents)

- **Description:** Latch read error. (&lt;1%s&gt;:&lt;0%d&gt; ).
- **Cause:** The system encountered an internal server error.
- **Action:** Contact DBVM support.

**`ERR-51007`** · `0x51007007` · `ulpERR_ABORT_Latch_Release_Error` · [Back to contents](#contents)

- **Description:** Latch release error. (&lt;1%s&gt;:&lt;0%d&gt; ).
- **Cause:** The system encountered an internal server error.
- **Action:** Contact DBVM support.

**`ERR-51008`** · `0x51008008` · `ulpERR_ABORT_Latch_Write_Error` · [Back to contents](#contents)

- **Description:** Latch write error. (&lt;1%s&gt;:&lt;0%d&gt; ).
- **Cause:** The system encountered an internal server error.
- **Action:** Contact DBVM support.

**`ERR-51009`** · `0x51009009` · `ulpERR_ABORT_Latch_Destroy_Error` · [Back to contents](#contents)

- **Description:** Latch destroy error. (&lt;1%s&gt;:&lt;0%d&gt;).
- **Cause:** The system encountered an internal server error.
- **Action:** Contact DBVM support.

**`ERR-5100A`** · `0x5100a00a` · `ulpERR_ABORT_FILE_CLOSE_ERROR` · [Back to contents](#contents)

- **Description:** Failed to close file: &lt;0%s&gt;, errno=&lt;1%d&gt;.
- **Cause:** Failed to close the file.
- **Action:** Check the operating system error number.

**`ERR-5100B`** · `0x5100b00b` · `ulpERR_ABORT_FILE_WRITE_ERROR` · [Back to contents](#contents)

- **Description:** Failed to write file: &lt;0%s&gt;, errno=&lt;1%u&gt;.
- **Cause:** Failed to write the file.
- **Action:** Check the file path is valid and the client application has enough privileges.

**`ERR-5100C`** · `0x5100c00c` · `ulpERR_ABORT_COMP_C_Comment_No_Close_Error` · [Back to contents](#contents)

- **Description:** C-type comment is not closed.
- **Cause:** C-type Comment is not closed.
- **Action:** Close C-type Comment.

**`ERR-5100D`** · `0x5100d00d` · `ulpERR_ABORT_COMP_C_Unknown_Structname_Error` · [Back to contents](#contents)

- **Description:** The structure name [&lt;0%s&gt;] is unknown.
- **Cause:** The structure name is unknown.
- **Action:** Change the structure name.

**`ERR-5100E`** · `0x5100e00e` · `ulpERR_ABORT_COMP_C_Duplicate_Structname_Error` · [Back to contents](#contents)

- **Description:** The structure name [&lt;0%s&gt;] is a duplicate.
- **Cause:** The structure name is the same as an existing name.
- **Action:** Change the structure name.

**`ERR-5100F`** · `0x5100f00f` · `ulpERR_ABORT_COMP_C_Add_Symbol_Error` · [Back to contents](#contents)

- **Description:** The symbol name [&lt;0%s&gt;] cannot be added to the symbol table.
- **Cause:** The symbol name cannot be added to the symbol table.
- **Action:** Check the name of the symbol.

**`ERR-51010`** · `0x51010010` · `ulpERR_ABORT_COMP_C_Exceed_Max_Id_Length_Error` · [Back to contents](#contents)

- **Description:** The symbol name exceeds the maximum length: &lt;0%s&gt;.
- **Cause:** The symbol name is too long. Maximum length is 1023.
- **Action:** Change the symbol name to a shorter name.

**`ERR-51011`** · `0x51011011` · `ulpERR_ABORT_COMP_Symbol_Redefinition_Error` · [Back to contents](#contents)

- **Description:** Redefinition of '&lt;0%s&gt;'.
- **Cause:** The symbol has already been defined.
- **Action:** Change the symbol name.

**`ERR-51012`** · `0x51012012` · `ulpERR_ABORT_COMP_Type_Not_Exist_Error` · [Back to contents](#contents)

- **Description:** Unknown type '&lt;0%s&gt;'.
- **Cause:** The type is unknown.
- **Action:** Use a known type.

**`ERR-51013`** · `0x51013013` · `ulpERR_ABORT_COMP_Invalid_Scope_Depth_Error` · [Back to contents](#contents)

- **Description:** Invalid scope depth: &lt;0%d&gt;.
- **Cause:** Braces are nested too deeply. Maximum depth is 100.
- **Action:** Remove some braces to reduce the depth of nesting.

**`ERR-51014`** · `0x51014014` · `ulpERR_ABORT_COMP_Brace_Count_Error` · [Back to contents](#contents)

- **Description:** Inconsistent brace count.
- **Cause:** The number of opening braces does not match the number of closing braces.
- **Action:** Check the number of opening and closing braces.

**`ERR-51015`** · `0x51015015` · `ulpERR_ABORT_COMP_Paren_Count_Error` · [Back to contents](#contents)

- **Description:** Inconsistent parenthesis count error.
- **Cause:** The number of opening parentheses does not match the number of closing parentheses.
- **Action:** Check the number of opening and closing parentheses and try again.

**`ERR-51016`** · `0x51016016` · `ulpERR_ABORT_COMP_Exceed_Max_Nested_Struct_Depth_Error` · [Back to contents](#contents)

- **Description:** The nested structure exceeds the maximum possible depth.
- **Cause:** The nested structure exceeds the maximum possible depth(100).
- **Action:** Decrease the depth of the nested structure.

**`ERR-51017`** · `0x51017017` · `ulpERR_ABORT_COMP_Varchar_In_IncludeFile_Error` · [Back to contents](#contents)

- **Description:** VARCHAR declarations are not permitted in #include files.
- **Cause:** A varchar declaration was used in an #include file.
- **Action:** Remove the varchar declaration from the #include file. Consider using EXEC SQL INCLUDE instead.

**`ERR-51018`** · `0x51018018` · `ulpERR_ABORT_COMP_Syntax_Error` · [Back to contents](#contents)

- **Description:** Failed to compile with invalid syntax.
- **Cause:** The invalid syntax exists in the *.sc file and could not compile the file.
- **Action:** Verify the syntax of the *.sc file.

**`ERR-5101E`** · `0x5101e019` · `ulpERR_ABORT_COMP_Emsqlstmt_Exist_in_CIncludefile_Error` · [Back to contents](#contents)

- **Description:** The C include file can't contain embedded SQL statements.
- **Cause:** The C include file can't contain embedded SQL statements.
- **Action:** Delete the embedded SQL statement.

**`ERR-5101F`** · `0x5101f01a` · `ulpERR_ABORT_COMP_No_End_Declare_Section_Error` · [Back to contents](#contents)

- **Description:** EXEC SQL END DECLARE SECTION does not exist.
- **Cause:** The EXEC SQL END DECLARE SECTION does not exist.
- **Action:** Check the EXEC SQL END DECLARE SECTION.

**`ERR-51020`** · `0x5102001b` · `ulpERR_ABORT_COMP_No_Begin_Declare_Section_Error` · [Back to contents](#contents)

- **Description:** EXEC SQL BEGIN DECLARE SECTION does not exist.
- **Cause:** The EXEC SQL BEGIN DECLARE SECTION does not exist.
- **Action:** Check the EXEC SQL BEGIN DECLARE SECTION.

**`ERR-51021`** · `0x5102101c` · `ulpERR_ABORT_COMP_No_End_Arg_Section_Error` · [Back to contents](#contents)

- **Description:** EXEC SQL END ARGUMENT SECTION does not exist.
- **Cause:** The EXEC SQL BEGIN ARGUMENT SECTION does not exist.
- **Action:** Check the EXEC SQL BEGIN ARGUMENT SECTION.

**`ERR-51022`** · `0x5102201d` · `ulpERR_ABORT_COMP_No_Begin_Arg_Section_Error` · [Back to contents](#contents)

- **Description:** EXEC SQL BEGIN ARGUMENT SECTION does not exist.
- **Cause:** The EXEC SQL BEGIN ARGUMENT SECTION does not exist.
- **Action:** Check the EXEC SQL BEGIN ARGUMENT SECTION.

**`ERR-51023`** · `0x5102301e` · `ulpERR_ABORT_COMP_Unterminated_String_Error` · [Back to contents](#contents)

- **Description:** Unterminated string error.
- **Cause:** Unterminated string.
- **Action:** Check that there is no unterminated string.

**`ERR-51024`** · `0x5102401f` · `ulpERR_ABORT_COMP_Exceed_Max_Connname_Error` · [Back to contents](#contents)

- **Description:** Connection name [&lt;0%s&gt;] is too long. (max length is 50).
- **Cause:** The connection name is too long.
- **Action:** Check the connection name.

**`ERR-51025`** · `0x51025020` · `ulpERR_ABORT_COMP_Exceed_Max_Cursorname_Error` · [Back to contents](#contents)

- **Description:** Cursor name [&lt;0%s&gt;] is too long. (max length is 50).
- **Cause:** The cursor name is too long.
- **Action:** Check the cursor name.

**`ERR-51026`** · `0x51026021` · `ulpERR_ABORT_COMP_Exceed_Max_Stmtname_Error` · [Back to contents](#contents)

- **Description:** Statement name [&lt;0%s&gt;] is too long. (max length is 50).
- **Cause:** The statement name is too long.
- **Action:** Check the statement name.

**`ERR-51027`** · `0x51027022` · `ulpERR_ABORT_COMP_FOR_iternum_Error` · [Back to contents](#contents)

- **Description:** The number of FOR loop iterations must be greater than zero.
- **Cause:** The number of FOR loop iterations was zero.
- **Action:** Ensure that the number of "for" iterations is greater than zero.

**`ERR-51028`** · `0x51028023` · `ulpERR_ABORT_COMP_Unknown_Hostvar_Error` · [Back to contents](#contents)

- **Description:** The host variable [&lt;0%s&gt;] is unknown.
- **Cause:** The host variable is unknown.
- **Action:** Ensure that the host variable has been declared.

**`ERR-51029`** · `0x51029024` · `ulpERR_ABORT_COMP_Lob_Locator_Error` · [Back to contents](#contents)

- **Description:** The host variable in a FREE LOB statement must be a LOB locator.
- **Cause:** The variable was not a LOB locator.
- **Action:** Check the type of the host variable.

**`ERR-5102A`** · `0x5102a025` · `ulpERR_ABORT_COMP_Unterminated_EMString_Error` · [Back to contents](#contents)

- **Description:** Unterminated embedded SQL statement.
- **Cause:** Unterminated embedded SQL statement.
- **Action:** Ensure that the embedded SQL statement ends with a semicolon (';').

**`ERR-5102B`** · `0x5102b026` · `ulpERR_ABORT_COMP_Wrong_IndicatorType_Error` · [Back to contents](#contents)

- **Description:** The indicator variable [&lt;0%s&gt;] should be of type SQLLEN or a compatible type.
- **Cause:** The indicator variable data type is not compatible with SQLLEN.
- **Action:** Change the indicator variable data type to SQLLEN or INT.

**`ERR-5102C`** · `0x5102c027` · `ulpERR_ABORT_COMP_Repeat_Array_Struct_Error` · [Back to contents](#contents)

- **Description:** Two or more arrays of structures are bound to host variables in the same statement.
- **Cause:** Only one array of structures can be bound to a host variable in a single statement.
- **Action:** Bind only one array of structures to a host variable in one statement.

**`ERR-5102D`** · `0x5102d028` · `ulpERR_ABORT_COMP_Invalid_Indicator_Usage_Error` · [Back to contents](#contents)

- **Description:** A host variable that is an array of structures cannot be associated with an indicator.
- **Cause:** A host variable that is an array of structures is associated with an indicator.
- **Action:** Remove the indicator.

**`ERR-51032`** · `0x51032029` · `ulpERR_ABORT_COMP_Unknown_Macro_Overflow_Error` · [Back to contents](#contents)

- **Description:** An unknown macro is too long. (&gt;4k).
- **Cause:** A macro is too long.
- **Action:** Shorten the macro so it is within the allowable size.

**`ERR-51033`** · `0x5103302a` · `ulpERR_ABORT_COMP_IF_Macro_Syntax_Error` · [Back to contents](#contents)

- **Description:** Macro #if statement syntax error.
- **Cause:** The syntax of an #if statement in a macro is incorrect.
- **Action:** Check the syntax of the #if statement in the macro.

**`ERR-51034`** · `0x5103402b` · `ulpERR_ABORT_COMP_ELIF_Macro_Syntax_Error` · [Back to contents](#contents)

- **Description:** Macro #elif statement syntax error.
- **Cause:** The syntax of an #elif statement in a macro is incorrect.
- **Action:** Check the syntax of the #elif statement in the macro.

**`ERR-51035`** · `0x5103502c` · `ulpERR_ABORT_COMP_ELIF_Macro_Sequence_Error` · [Back to contents](#contents)

- **Description:** Macro #elif statement sequence error.
- **Cause:** The position of an #elif statement in a macro is incorrect.
- **Action:** Check the position of the #elif statement in the macro.

**`ERR-51036`** · `0x5103602d` · `ulpERR_ABORT_COMP_ELSE_Macro_Sequence_Error` · [Back to contents](#contents)

- **Description:** Macro #else statement sequence error.
- **Cause:** The position of an #else statement in a macro is incorrect.
- **Action:** Check the position of the #else statement in the macro.

**`ERR-51037`** · `0x5103702e` · `ulpERR_ABORT_COMP_ENDIF_Macro_Sequence_Error` · [Back to contents](#contents)

- **Description:** Macro #endif statement sequence error.
- **Cause:** The position of an #endif statement in a macro is incorrect.
- **Action:** Check the position of the #endif statement in the macro.

**`ERR-51038`** · `0x5103802f` · `ulpERR_ABORT_PREPROC_If_Empty_Char_Constant_Error` · [Back to contents](#contents)

- **Description:** An empty char constant cannot be used with an #if macro expression.
- **Cause:** An empty char constant was used with an #if macro expression.
- **Action:** Do not use an empty char constant with an #if macro expression.

**`ERR-51039`** · `0x51039030` · `ulpERR_ABORT_COMP_Include_Depth_Too_Large_Error` · [Back to contents](#contents)

- **Description:** Include files are nested too deeply. (maximum &lt;0%s&gt;).
- **Cause:** Include files are nested too deeply within other include files.
- **Action:** Do not nest include files more than &lt;0%s&gt; levels deep.

**`ERR-5103A`** · `0x5103a031` · `ulpERR_ABORT_COMP_NO_ENDIF_Macro_Error` · [Back to contents](#contents)

- **Description:** No #endif error.
- **Cause:** An #if statement was used in a macro without an #endif statement.
- **Action:** Remove the #if statement from the macro or add an #endif statement to the macro.

**`ERR-5103B`** · `0x5103b032` · `ulpERR_ABORT_COMP_DEFINE_FUNC_NOBRACE_Error` · [Back to contents](#contents)

- **Description:** A closing parenthesis ')' is missing from the macro parameter list.
- **Cause:** A closing parenthesis ')' is missing from the macro parameter list.
- **Action:** Add a closing parenthesis ')' to the macro parameter list.

**`ERR-5103C`** · `0x5103c033` · `ulpERR_ABORT_COMP_DEFINE_Unknown_Macro_Error` · [Back to contents](#contents)

- **Description:** Unknown macro name, or missing parenthesis after macro name. ( &lt;0%s&gt; ).
- **Cause:** The name of a macro is unknown, or a closing parenthesis is missing after a macro name.
- **Action:** Check the macro name and declaration syntax.

**`ERR-5103D`** · `0x5103d034` · `ulpERR_ABORT_COMP_DEFINE_FUNC_Unterminated_String_Error` · [Back to contents](#contents)

- **Description:** Unterminated string error.
- **Cause:** A string does not have a terminating character.
- **Action:** Check that the string has been properly terminated.

**`ERR-5103E`** · `0x5103e035` · `ulpERR_ABORT_COMP_Define_Macro_Overflow_Error` · [Back to contents](#contents)

- **Description:** The content of a #define macro is too long. (&gt;32k).
- **Cause:** The content of a #define macro is too long.
- **Action:** Check the #define macro and shorten it.

**`ERR-51046`** · `0x51046036` · `ulpERR_ABORT_COMP_Option_Duplicated_Error` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; option is repeated.
- **Cause:** A preprocessing command-line option was specified more than once.
- **Action:** Check the preprocessing command-line option.

**`ERR-51047`** · `0x51047037` · `ulpERR_ABORT_COMP_Option_String_Overflow_Error` · [Back to contents](#contents)

- **Description:** Option string &lt;0%s&gt; is too long.
- **Cause:** An option string was too long.
- **Action:** Check the preprocessing command-line options.

**`ERR-51049`** · `0x51049038` · `ulpERR_ABORT_COMP_Invalid_Input_fileName_Error` · [Back to contents](#contents)

- **Description:** Input file must be a form of '*.sc'.
- **Cause:** The preprocessing filename extension was invalid.
- **Action:** Check the preprocessing file name.

**`ERR-5104A`** · `0x5104a039` · `ulpERR_ABORT_Unknown_Stmttype_Error` · [Back to contents](#contents)

- **Description:** Unknown embedded SQL statement type.
- **Cause:** Unknown embedded SQL statement.
- **Action:** Check the embedded SQL statement.

**`ERR-51054`** · `0x5105403a` · `ulpERR_ABORT_COMP_Not_Supported_WITH_RETURN_Error` · [Back to contents](#contents)

- **Description:** WITH RETURN option is not supported yet.
- **Cause:** The WITH RETURN option is currently unsupported.
- **Action:** Do not use this function.

**`ERR-51055`** · `0x5105503b` · `ulpERR_ABORT_COMP_Not_Supported_READ_ONLY_Error` · [Back to contents](#contents)

- **Description:** READ ONLY option is not supported yet.
- **Cause:** The READ ONLY option is currently unsupported.
- **Action:** Do not use this function.

**`ERR-51056`** · `0x5105603c` · `ulpERR_ABORT_COMP_Not_Supported_ALTER_COMPACT_Error` · [Back to contents](#contents)

- **Description:** ALTER COMPACT option is not supported yet.
- **Cause:** The ALTER COMPACT option is currently unsupported.
- **Action:** Do not use this function.

**`ERR-5105A`** · `0x5105a03d` · `ulpERR_ABORT_Conn_Not_Exist_Error` · [Back to contents](#contents)

- **Description:** The connection does not exist. (Name:&lt;0%s&gt;).
- **Cause:** The server connection was released.
- **Action:** Check the connection with the server.

**`ERR-5105B`** · `0x5105b03e` · `ulpERR_ABORT_Conn_Aleady_Exist_Error` · [Back to contents](#contents)

- **Description:** The connection already exists. (Name:&lt;0%s&gt;).
- **Cause:** The connection with the server already exists.
- **Action:** Check the connection with the server.

**`ERR-5105D`** · `0x5105d03f` · `utERR_ABORT_Conn_First_Trial_Failed` · [Back to contents](#contents)

- **Description:** Failed first connection attempt.
- **Cause:** The first server connection attempt failed.
- **Action:** Check the server connection information.

**`ERR-5105E`** · `0x5105e040` · `ulpERR_ABORT_Conn_Second_Trial_Failed` · [Back to contents](#contents)

- **Description:** Failed second connection attempt.
- **Cause:** The second server connection attempt failed.
- **Action:** Check the server connection information.

**`ERR-5105F`** · `0x5105f041` · `ulERR_ABORT_Disconn_Xa_Error` · [Back to contents](#contents)

- **Description:** Cannot connect or disconnect in a XA Env.
- **Cause:** DBVM Embedded SQL applications cannot invoke connect or disconnect in an XA environment.
- **Action:** Do not use EXEC SQL CONNECT, DISCONNECT statements in an X/Open DTP environment.

**`ERR-51060`** · `0x51060042` · `ulpERR_ABORT_Conflict_Two_Emsqls_Error` · [Back to contents](#contents)

- **Description:** Two embedded SQL statements conflict with each other in a multithreaded environment.
- **Cause:** Replication failed because two or more embedded statements were executed simultaneously.
- **Action:** Check replication handling in the multithreaded program.

**`ERR-51061`** · `0x51061043` · `ulpERR_ABORT_Stmt_Not_Exist_Error` · [Back to contents](#contents)

- **Description:** The statement does not exist. (Name:&lt;0%s&gt;).
- **Cause:** The statement does not exist.
- **Action:** Check the statement syntax.

**`ERR-51062`** · `0x51062044` · `ulpERR_ABORT_Stmt_Need_Prepare_4Execute_Error` · [Back to contents](#contents)

- **Description:** The statement must be prepared for execution. (Name:&lt;0%s&gt;).
- **Cause:** The statement is not ready.
- **Action:** Check the statement syntax.

**`ERR-51063`** · `0x51063045` · `ulpERR_ABORT_Cursor_Not_Exist_Error` · [Back to contents](#contents)

- **Description:** The cursor does not exist. (Name:&lt;0%s&gt;).
- **Cause:** The statement does not exist.
- **Action:** Check the statement syntax.

**`ERR-51064`** · `0x51064046` · `ulpERR_ABORT_Cursor_Need_Declare_4Open_Error` · [Back to contents](#contents)

- **Description:** The cursor must be declared to be opened. (Name:&lt;0%s&gt;).
- **Cause:** The cursor conditions are not valid.
- **Action:** Check the cursor conditions.

**`ERR-51067`** · `0x51067047` · `ulpERR_ABORT_Stmt_Query_Overflow` · [Back to contents](#contents)

- **Description:** The query statement is too long. It must be less than 256k.
- **Cause:** The query statement exceeds 256k.
- **Action:** Check the query statement.

**`ERR-51068`** · `0x51068048` · `ulpERR_ABORT_Too_Many_Rows_Error` · [Back to contents](#contents)

- **Description:** Too many rows returned.
- **Cause:** Too many rows were returned for the allocated space.
- **Action:** Increase the size of the space allocated to receive the returned rows.

**`ERR-51069`** · `0x51069049` · `ulpERR_ABORT_Invalid_User_Error` · [Back to contents](#contents)

- **Description:** Invalid user.
- **Cause:** The user ID does not exist.
- **Action:** Re-enter your user ID.

**`ERR-5106A`** · `0x5106a04a` · `ulpERR_ABORT_Invalid_Passwd_Error` · [Back to contents](#contents)

- **Description:** Invalid password.
- **Cause:** The password was incorrect.
- **Action:** Re-enter your password.

**`ERR-5106B`** · `0x5106b04b` · `ulpERR_ABORT_Stmt_Need_Execute_4Fetch_Error` · [Back to contents](#contents)

- **Description:** The statement must be executed to fetch rows.
- **Cause:** The statement must be executed to fetch rows.
- **Action:** Check the sequence of embedded SQL statements.

**`ERR-5106C`** · `0x5106c04c` · `ulpERR_ABORT_Cursor_Need_Open_4Fetch_Error` · [Back to contents](#contents)

- **Description:** The cursor must be opened to fetch rows.
- **Cause:** The cursor must be opened to fetch rows.
- **Action:** Check the sequence of embedded SQL statements.

**`ERR-5106E`** · `0x5106e04d` · `ulpERR_ABORT_NCHAR_No_Indicator_Error` · [Back to contents](#contents)

- **Description:** The NCHAR type value must have an indicator.
- **Cause:** No indicator.
- **Action:** Make an indicator.

**`ERR-5106F`** · `0x5106f04e` · `ulpERR_ABORT_XA_GetConnectAttr_Error` · [Back to contents](#contents)

- **Description:** Cannot get the connection attributes for ALTIBASE_XA_NAME.
- **Cause:** Cannot get the connection attributes for ALTIBASE_XA_NAME.
- **Action:** Check the XA connection.

**`ERR-51070`** · `0x5107004f` · `ulpERR_ABORT_Atomic_For_Value_Error` · [Back to contents](#contents)

- **Description:** A FOR clause must execute at least once.
- **Cause:** The constant in an Atomic FOR clause was set to less than 1.
- **Action:** Set the constant in the Atomic FOR clause so that it is greater than 1.

**`ERR-51071`** · `0x51071050` · `ulpERR_ABORT_FORstmt_Invalid_usage_Error` · [Back to contents](#contents)

- **Description:** The FOR clause can only be used with variables of array or pointer type.
- **Cause:** An attempt was made to use a variable that was not an array or pointer type with a FOR clause.
- **Action:** Use array or pointer type variables with the FOR clause.

**`ERR-51072`** · `0x51072051` · `ulpERR_ABORT_Invalid_Indicator_Value_Error` · [Back to contents](#contents)

- **Description:** Invalid indicator: &lt;0%d&gt;.
- **Cause:** The value of the indicator is invalid.
- **Action:** Change the indicator value.

**`ERR-51073`** · `0x51073052` · `ulpERR_ABORT_Unknown_Type_For_Shared_Pointer` · [Back to contents](#contents)

- **Description:** The type of the pointer used is not supported.
- **Cause:** The type of the pointer used in DECLARE POINTER statement is not supported.
- **Action:** Declare the pointer with appropriate type.

**`ERR-51074`** · `0x51074053` · `ulpERR_ABORT_Memory_Alloc_Failed` · [Back to contents](#contents)

- **Description:** Memory allocation error. &lt;0%s&gt;.
- **Cause:** Memory space has been exhausted.
- **Action:** Reduce the amount of memory being used in client application.

**`ERR-51075`** · `0x51075054` · `ulpERR_ABORT_Invalid_Array_Size_Error` · [Back to contents](#contents)

- **Description:** Invalid bind set array size: &lt;0%d&gt;.
- **Cause:** The value of the array size is invalid.
- **Action:** Check the value of the array size.

**`ERR-51076`** · `0x51076055` · `ulpERR_ABORT_Type_Not_Exist_Error` · [Back to contents](#contents)

- **Description:** Unknown type: &lt;0%d&gt;.
- **Cause:** Incompatible data type.
- **Action:** Check the compatibility of the data type.

**`ERR-51077`** · `0x51077056` · `ulpERR_ABORT_DynamicSql_Max_ColumnSize_Small` · [Back to contents](#contents)

- **Description:** SQLDA.N is too small: &lt;0%d&gt;.
- **Cause:** The value of the dynamic sql to be bound is too small.
- **Action:** Check the column size and enlarge the value.

**`ERR-51078`** · `0x51078057` · `ulpERR_ABORT_DynamicSql_Max_BindSize_Small` · [Back to contents](#contents)

- **Description:** SQLDA.N is too small: &lt;0%d&gt;.
- **Cause:** The value of the dynamic sql to be bound is too small.
- **Action:** Check the bind size and enlarge the value.

**`ERR-51079`** · `0x51079058` · `ulpERR_ABORT_Not_Supported_Host_Var_Type` · [Back to contents](#contents)

- **Description:** Currently not supported host variable type.
- **Cause:** Currently not supported host variable type.
- **Action:** Refer to the Precompiler user's manual for available host variables.

**`ERR-5107A`** · `0x5107a059` · `ulpERR_ABORT_Column_Value_Is_Null` · [Back to contents](#contents)

- **Description:** The fetched result contains a NULL value. or Fetch column value is NULL.
- **Cause:** The fetched result contains a NULL value. or Fetch column value is NULL.
- **Action:** Verify that the stored procedure contains NULL.(Revise the cursor definition so that no columns possibly containing NULL values are retrieved.).

**`ERR-5107B`** · `0x5107b05a` · `ulpERR_ABORT_Invalid_PSM_Array_Version` · [Back to contents](#contents)

- **Description:** Invalid psm array meta version.
- **Cause:** Invalid psm array meta version.
- **Action:** Contact DBVM support.

**`ERR-5107C`** · `0x5107c05b` · `ulpERR_ABORT_Invalid_PSM_Array_Type` · [Back to contents](#contents)

- **Description:** The apre type and psm array type do not match.
- **Cause:** The apre host variable type and psm array type do not match.
- **Action:** Change the apre host variable types to the data types that are supported by psm array.

**`ERR-5107E`** · `0x5107e05c` · `ulpERR_ABORT_Incompatible_Type_With_Diag_Item` · [Back to contents](#contents)

- **Description:** Incompatible host variable type with the diagnostic item. (&lt;0%s&gt;).
- **Cause:** The data type of the target is not compatible with the data type of the requested diagnostic item.
- **Action:** Change the apre host variable type to the data type that is compatible with the data type of the diagnostic item.

### 4.9. RP

Replication: sender, receiver, metadata, and communication with a remote node. Module codes start with `0x6`.

**`ERR-60002`** · `0x60002000` · `rpERR_FATAL_RP_MEMORY_ALLOCATION` · [Back to contents](#contents)

- **Description:** Unable to allocate memory.
- **Cause:** The system failed to allocate sufficient memory.
- **Action:** Verify that sufficient memory is available.

**`ERR-60006`** · `0x60006003` · `rpERR_FATAL_RP_SENDER_INVALID_OPTION` · [Back to contents](#contents)

- **Description:** Internal error.
- **Cause:** An invalid replication option was set for the replication Sender.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-60071`** · `0x60071041` · `rpERR_FATAL_ThrCondInit` · [Back to contents](#contents)

- **Description:** Failed to invoke the cond_init() system function.
- **Cause:** The system failed to invoke the cond_init() function.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-600A2`** · `0x600a2069` · `rpERR_FATAL_ThrCondBroadcast` · [Back to contents](#contents)

- **Description:** Failed to invoke a system function, cond_broadcast(), errno is (&lt;0%d&gt;).
- **Cause:** The system failed to invoke the cond_broadcast() function.
- **Action:** Please send a bug report to the vendor.

**`ERR-600B4`** · `0x600b4077` · `rpERR_FATAL_ThrMutexInit` · [Back to contents](#contents)

- **Description:** Unable to initialize a mutex.
- **Cause:** The system failed to initialize a mutex.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-600B5`** · `0x600b5078` · `rpERR_FATAL_ThrMutexDestroy` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_destroy() system function.
- **Cause:** The system failed to remove a mutex.
- **Action:** Please send a bug report to the vendor.

**`ERR-60125`** · `0x601250e7` · `rpERR_FATAL_RPD_REPL_META_CRASH` · [Back to contents](#contents)

- **Description:** A replication meta table crashed.
- **Cause:** A replication meta table crashed.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-60167`** · `0x60167129` · `rpERR_FATAL_ThrLatchInit` · [Back to contents](#contents)

- **Description:** Unable to initialize a latch.
- **Cause:** The system failed to initialize a latch.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61003`** · `0x61003001` · `rpERR_ABORT_RP_READ_SOCKET` · [Back to contents](#contents)

- **Description:** Unable to read from a socket.
- **Cause:** The connection to replication has been disconnected or failed to receive data within the specified time.
- **Action:** Increase the replication-related timeout or check the local and remote altibase_rp.log file to find out why the connection is broken.

**`ERR-61004`** · `0x61004002` · `rpERR_ABORT_RP_WRITE_SOCKET` · [Back to contents](#contents)

- **Description:** Unable to write to a socket.
- **Cause:** The system failed to write on socket since connection for replication was closed.
- **Action:** Check the local and remote altibase_rp.log file to find out why the connection is broken.

**`ERR-61008`** · `0x61008004` · `rpERR_ABORT_RP_META_NO_SUCH_DATA` · [Back to contents](#contents)

- **Description:** Unable to find meta information.
- **Cause:** Failed to find information from the replication metadata either because the database crashed or an error occurred.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61009`** · `0x61009005` · `rpERR_ABORT_RP_JOIN_THREAD` · [Back to contents](#contents)

- **Description:** Unable to join the sender thread.
- **Cause:** The system failed to join the sender thread.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6100A`** · `0x6100a006` · `rpERR_ABORT_RP_ALREADY_STARTED` · [Back to contents](#contents)

- **Description:** The sender has already been started.
- **Cause:** The sender has already been started.
- **Action:** Check whether the sender has already been started.

**`ERR-6100B`** · `0x6100b007` · `rpERR_ABORT_RP_MAXIMUM_THREADS_REACHED` · [Back to contents](#contents)

- **Description:** Out of replication threads ( replication thread count &gt; &lt;0%d&gt;).
- **Cause:** The number of replications currently running on the system has exceeded the maximum limit.
- **Action:** Check the maximum number of replication threads.

**`ERR-6100C`** · `0x6100c008` · `rpERR_ABORT_RP_RECEIVER_NOT_FOUND` · [Back to contents](#contents)

- **Description:** The receiver does not exist.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-6100D`** · `0x6100d009` · `rpERR_ABORT_RP_SENDER_HANDSHAKE` · [Back to contents](#contents)

- **Description:** [Sender] Failed to handshake with the peer server (&lt;0%s&gt;).
- **Cause:** Network or server error. - The replication definition might contain an error.
- **Action:** Check the network. - Verify that the replication definition is the same on the corresponding server.

**`ERR-6100E`** · `0x6100e00a` · `rpERR_ABORT_RP_PEER_WAKEUP` · [Back to contents](#contents)

- **Description:** Failed to wake up peer sender.
- **Cause:** When the server started, it attempted to connect to the remote database, but failed.
- **Action:** Start the remote database.

**`ERR-61010`** · `0x6101000b` · `rpERR_ABORT_RP_SENDER_START` · [Back to contents](#contents)

- **Description:** [Sender] Failed to start the sender thread.
- **Cause:** The communication or handshaking failed.
- **Action:** Check the network, the server, and the replication definition.

**`ERR-61011`** · `0x6101100c` · `rpERR_ABORT_RP_SENDER_SYNCSTART` · [Back to contents](#contents)

- **Description:** [Sender] Failed to start sync.
- **Cause:** The communication or handshaking failed.
- **Action:** Check the network, the server, and the replication definition.

**`ERR-61012`** · `0x6101200d` · `rpERR_ABORT_RP_SENDER_CONNECT_PEER` · [Back to contents](#contents)

- **Description:** [Sender] Failed to connect to the peer server.
- **Cause:** Failed to connect to the replication peer server.
- **Action:** 1. Confirm peer server is running. - 2. Verify both IP address and port number are correctly entered. - 3. Ensure that network is working normally.

**`ERR-61013`** · `0x6101300e` · `rpERR_ABORT_RP_SENDER_DO_REPLICATION` · [Back to contents](#contents)

- **Description:** [Sender] Replication failed.
- **Cause:** The replication Sender failed during replication.
- **Action:** Check the error number from the altibase_rp.log file and take appropriate action.

**`ERR-61014`** · `0x6101400f` · `rpERR_ABORT_RP_SENDER_MAKE_XLOG_IN_LOGFILE` · [Back to contents](#contents)

- **Description:** [Sender] Failed to make XLOG in a log file at SN[&lt;0%lu&gt;].
- **Cause:** The replication Sender failed to convert the log of the corresponding SN in the log file to an XLog.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61015`** · `0x61015010` · `rpERR_ABORT_RP_SENDER_CHECK_LOG` · [Back to contents](#contents)

- **Description:** [Sender] Failed to check a physical log at SN[&lt;0%lu&gt;].
- **Cause:** The replication Sender cannot read the log of the corresponding SN.
- **Action:** The replication Sender that sends logs to the DBVM Log Analyzer must specify the SN to another position.

**`ERR-6101D`** · `0x6101d011` · `rpERR_ABORT_RP_SENDER_SYNC_TABLE` · [Back to contents](#contents)

- **Description:** [Sender] Failed to sync a table.
- **Cause:** The replication Sender failed to synchronize the table.
- **Action:** Check the network status or the status of the corresponding server, and take appropriate action.

**`ERR-61021`** · `0x61021012` · `rpERR_ABORT_RP_SENDER_ADD_INSERT_SYNC_XLOG` · [Back to contents](#contents)

- **Description:** [Sender] Failed to add the insert SYNC XLOG.
- **Cause:** The replication Sender failed to send data to the corresponding server.
- **Action:** Please send a bug report to the vendor.

**`ERR-61022`** · `0x61022013` · `rpERR_ABORT_RP_SENDER_SLEEP` · [Back to contents](#contents)

- **Description:** [Sender] Sender Sleep : &lt;0%d&gt; seconds.
- **Cause:** The sender is in sleep.
- **Action:** This message is for information only.

**`ERR-61023`** · `0x61023014` · `rpERR_ABORT_RP_REPLICATION_DISABLED` · [Back to contents](#contents)

- **Description:** Replication is disabled.
- **Cause:** The replication feature of DBVM could not be used. - Replication was not initialized on startup because the port is not set correctly.
- **Action:** Set the port correctly.

**`ERR-61025`** · `0x61025016` · `rpERR_ABORT_RP_REPLICATION_DENY` · [Back to contents](#contents)

- **Description:** Replication denied (&lt;0%s&gt;).
- **Cause:** Replication access was denied because the corresponding server has not yet started.
- **Action:** Restart replication after a brief delay. - If replication has already started, wait for the corresponding server to start.

**`ERR-61026`** · `0x61026017` · `rpERR_ABORT_RP_REPLICATION_NOK` · [Back to contents](#contents)

- **Description:** Unable to process the replication (&lt;0%s&gt;).
- **Cause:** Replication was not possible because some conditions were not satisfied.
- **Action:** Try again later.

**`ERR-61027`** · `0x61027018` · `rpERR_ABORT_RP_REPLICATION_NOT_STARTED` · [Back to contents](#contents)

- **Description:** Replication did not start.
- **Cause:** The replication did not start.
- **Action:** Verify that replication was started.

**`ERR-61028`** · `0x61028019` · `rpERR_ABORT_RP_REPLICATION_SELF_REPLICATION` · [Back to contents](#contents)

- **Description:** A case of self-replication has been detected. (Peer=&lt;0%s&gt;:&lt;1%u&gt;).
- **Cause:** The IP address and port for replication are the same as those of the local server.
- **Action:** Check the IP address and port for replication.

**`ERR-61029`** · `0x6102901a` · `rpERR_ABORT_RP_ENTRY_EXIST` · [Back to contents](#contents)

- **Description:** [Sender] Entry already exists in insert().
- **Cause:** The same transaction table slot is being used.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6102C`** · `0x6102c01b` · `rpERR_ABORT_START_RECEIVER` · [Back to contents](#contents)

- **Description:** [Receiver] Failed to start the receiver.
- **Cause:** The replication Receiver has failed to start either because the versions are different or there is a network error.
- **Action:** Check the replication version between the two nodes, or check the network.

**`ERR-6102D`** · `0x6102d01c` · `rpERR_ABORT_LISTEN` · [Back to contents](#contents)

- **Description:** [Receiver] Failed to listen to a replication socket (Port No:&lt;0%d&gt;).
- **Cause:** Failed to listen on the replication port.
- **Action:** Use other port number or terminate the application using the REPLICATION_PORT_NO port.

**`ERR-61030`** · `0x6103001d` · `rpERR_ABORT_META_BUILD` · [Back to contents](#contents)

- **Description:** [Receiver] Failed to build meta information.
- **Cause:** The system failed to create metadata.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61031`** · `0x6103101e` · `rpERR_ABORT_META_MISMATCH` · [Back to contents](#contents)

- **Description:** [Receiver] Meta information does not match.
- **Cause:** The receiver's meta information does not match the sender's meta information.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61032`** · `0x6103201f` · `rpERR_ABORT_SEND_ACK` · [Back to contents](#contents)

- **Description:** [Receiver] Failed to send ACK.
- **Cause:** Failed to send a handshake ACK to the replication Sender.
- **Action:** Check the network.

**`ERR-61033`** · `0x61033020` · `rpERR_ABORT_TX_BEGIN` · [Back to contents](#contents)

- **Description:** [Receiver] Transaction begin failure.
- **Cause:** The replication Receiver failed to start an internal transaction.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61034`** · `0x61034021` · `rpERR_ABORT_TX_COMMIT` · [Back to contents](#contents)

- **Description:** [Receiver] Transaction commit failure.
- **Cause:** The replication Receiver failed to commit an internal transaction.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61035`** · `0x61035022` · `rpERR_ABORT_UPDATE_CONFLICT` · [Back to contents](#contents)

- **Description:** [Receiver] An update conflict occurred.
- **Cause:** An update conflict occurred while the replication was in process.
- **Action:** You may safely ignore this message if you have restarted replication.

**`ERR-61037`** · `0x61037023` · `rpERR_ABORT_NOT_EXIST_TABLE_DEL` · [Back to contents](#contents)

- **Description:** [Receiver] err_not_exist_table in deleteXlog().
- **Cause:** The table does not exist.
- **Action:** Check the altibase_rp.log file.

**`ERR-61038`** · `0x61038024` · `rpERR_ABORT_NOT_EXIST_TABLE_INS` · [Back to contents](#contents)

- **Description:** [Receiver] err_not_exist_table in insertXlog().
- **Cause:** The table does not exist.
- **Action:** Check the altibase_rp.log file.

**`ERR-61039`** · `0x61039025` · `rpERR_ABORT_NOT_EXIST_TABLE_UPT` · [Back to contents](#contents)

- **Description:** [Receiver] err_not_exist_table in updateXlog().
- **Cause:** The table does not exist.
- **Action:** Check the altibase_rp.log file.

**`ERR-61042`** · `0x61042026` · `rpERR_ABORT_TX_COMMIT2` · [Back to contents](#contents)

- **Description:** [Receiver] err_tx in commit().
- **Cause:** The replication Receiver failed to commit a replicated transaction.
- **Action:** Check the error code from the altibase_rp.log file and take appropriate action. - If the maximum number of rows has been set for creating tables, commit can fail.

**`ERR-61043`** · `0x61043027` · `rpERR_ABORT_TX_ERROR` · [Back to contents](#contents)

- **Description:** [Receiver] err_tx in err_tx().
- **Cause:** The replication Receiver failed to roll back a committed transaction.
- **Action:** Check the error code from the altibase_rp.log file and take appropriate action.

**`ERR-61046`** · `0x61046028` · `rpERR_ABORT_PROTOCOL_RUN` · [Back to contents](#contents)

- **Description:** [Receiver] protocol error in run().
- **Cause:** The replication Receiver received an unexpected protocol from the replication Sender.
- **Action:** Check the replication protocol version between the two nodes. - If the versions are different, change it to the same version. - If the versions are the same, check the error number from the trace log and contact DBVM support.

**`ERR-61047`** · `0x61047029` · `rpERR_ABORT_ERROR_RECVXLOG2` · [Back to contents](#contents)

- **Description:** [Receiver] &lt;0%s&gt; receiver has error in recvXlog().
- **Cause:** Unable to read data from the network connection.
- **Action:** Check the network connection.

**`ERR-61048`** · `0x6104802a` · `rpERR_ABORT_RECVXLOG_RUN` · [Back to contents](#contents)

- **Description:** [Receiver] &lt;0%s&gt; receiver has recvXLog error in run().
- **Cause:** Unable to read data from the network connection.
- **Action:** Check the network connection.

**`ERR-6104B`** · `0x6104b02c` · `rpERR_ABORT_END_THREAD` · [Back to contents](#contents)

- **Description:** [Receiver] &lt;0%s&gt; receiver is ended (by thr_exit).
- **Cause:** The receiver thread has been terminated.
- **Action:** You may safely ignore this message.

**`ERR-6104D`** · `0x6104d02e` · `rpERR_ABORT_CLOSE_LOG_FILE` · [Back to contents](#contents)

- **Description:** [Sender] Failed to close log file logfile&lt;0%d&gt;.log.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-6104E`** · `0x6104e02f` · `rpERR_ABORT_GET_ACK` · [Back to contents](#contents)

- **Description:** [Sender] Failed to get ACK.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-6104F`** · `0x6104f030` · `rpERR_ABORT_RP_SENDER_INIT` · [Back to contents](#contents)

- **Description:** [Sender] Failed to initialize.
- **Cause:** The replication Sender failed to initialize.
- **Action:** Restart the replication Sender. - If the replication Sender repeatedly fails to start, check the error number from the trace log and contact DBVM support.

**`ERR-61050`** · `0x61050031` · `rpERR_ABORT_OPEN_LOG_FILE` · [Back to contents](#contents)

- **Description:** [Sender] Failed to open log file logfile&lt;0%d&gt;.log.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-61053`** · `0x61053032` · `rpERR_ABORT_INVALID_PARAM` · [Back to contents](#contents)

- **Description:** [Sender] Invalid parameter.
- **Cause:** Internal server error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61055`** · `0x61055033` · `rpERR_ABORT_MEMORY_ALLOC` · [Back to contents](#contents)

- **Description:** Memory allocation failure [Function=&lt;0%s&gt;, Variable=&lt;1%s&gt;].
- **Cause:** The system failed to allocate memory.
- **Action:** Check the status of the memory available for allocation and retry.

**`ERR-61056`** · `0x61056034` · `rpERR_ABORT_ALREADY_FINAL` · [Back to contents](#contents)

- **Description:** [Receiver] to be ended (already finalized by manager).
- **Cause:** The replication Receiver terminated abnormally. - This error mainly occurs due to a network error or a rollback of a long-running transaction.
- **Action:** Check the error number from the altibase_rp.log file and take appropriate action. - If the replication Receiver has rolled back a long-running transaction, increase the value of replication_receive_timeout on both nodes.

**`ERR-61057`** · `0x61057035` · `rpERR_ABORT_PROTOCOL_ERROR` · [Back to contents](#contents)

- **Description:** [Receiver] rp_x_b protocol error in run().
- **Cause:** The receiver thread tried to start a transaction that has already been started.
- **Action:** N/A.

**`ERR-6105A`** · `0x6105a036` · `rpERR_ABORT_BEGIN_ERROR_IN_RUN` · [Back to contents](#contents)

- **Description:** [Receiver] begin error in run().
- **Cause:** The replication Receiver failed to add a new transaction.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6105B`** · `0x6105b037` · `rpERR_ABORT_ABORT_ERROR_IN_RUN` · [Back to contents](#contents)

- **Description:** [Receiver] abort error in run().
- **Cause:** The replication Receiver failed to roll back a transaction.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6105C`** · `0x6105c038` · `rpERR_ABORT_COMMIT_ERROR_IN_RUN` · [Back to contents](#contents)

- **Description:** [Receiver] commit error in run().
- **Cause:** The replication Receiver failed to commit a replicated transaction.
- **Action:** Check the error number from the altibase_rp.log file and take appropriate action.

**`ERR-61069`** · `0x6106903a` · `rpERR_ABORT_RP_INTERNAL_ARG` · [Back to contents](#contents)

- **Description:** Internal server error in replication module (&lt;0%s&gt;).
- **Cause:** Program error.
- **Action:** Contact DBVM support.

**`ERR-6106B`** · `0x6106b03b` · `rpERR_ABORT_RP_SENDER_SEND_ERROR` · [Back to contents](#contents)

- **Description:** [Sender] Failed to send XLog to peer network.
- **Cause:** The peer network has a problem.
- **Action:** The system will retry automatically.

**`ERR-6106C`** · `0x6106c03c` · `rpERR_ABORT_RP_SENDER_RECV_ERROR` · [Back to contents](#contents)

- **Description:** [Sender] Failed to receive XLog from peer network.
- **Cause:** The peer network has a problem or is offline.
- **Action:** The system will retry automatically.

**`ERR-6106D`** · `0x6106d03d` · `rpERR_ABORT_RP_SET_SAVEPOINT_ERROR_IN_RUN` · [Back to contents](#contents)

- **Description:** [Receiver] smiTrans set(savepoint) error in run().
- **Cause:** The replication Receiver failed to create a savepoint.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6106E`** · `0x6106e03e` · `rpERR_ABORT_RP_ABORT_SAVEPOINT_ERROR_IN_RUN` · [Back to contents](#contents)

- **Description:** [Receiver] smiTrans abort(savepoint) error in run().
- **Cause:** The replication Receiver failed to roll back to a savepoint.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6106F`** · `0x6106f03f` · `rpERR_ABORT_RP_NOT_DROP_ONE_TABLE` · [Back to contents](#contents)

- **Description:** You cannot drop only one replicated table.
- **Cause:** You cannot drop a table when only one replicated table is remaining.
- **Action:** Drop the replication object, or insert another table and drop the table.

**`ERR-61075`** · `0x61075042` · `rpERR_ABORT_TIMEOUT_EXCEED` · [Back to contents](#contents)

- **Description:** Timeout exceed.
- **Cause:** A timeout occurred while the replication Sender and Receiver were communicating.
- **Action:** Set a larger value for the REPLICATION_RECEIVE_TIMEOUT property.

**`ERR-61076`** · `0x61076043` · `rpERR_ABORT_INVALID_XSN` · [Back to contents](#contents)

- **Description:** [Sender] Invalid XSN[&lt;0%ld&gt;] &gt; Current[&lt;1%ld&gt;] occurred.
- **Cause:** The restart SN value of the replication Sender is invalid.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61077`** · `0x61077044` · `rpERR_ABORT_RP_SENDER_UPDATE_XSN` · [Back to contents](#contents)

- **Description:** [Sender] Failed to update XSN.
- **Cause:** The replication Sender failed to update the restart SN value.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61078`** · `0x61078045` · `rpERR_ABORT_RP_TRANSACTION_TABLE_IN_INSERT` · [Back to contents](#contents)

- **Description:** [Receiver] replication transaction table error during insert() operation.
- **Cause:** The replication Receiver failed to insert data into the transaction table.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61079`** · `0x61079046` · `rpERR_ABORT_RP_FIND_IN_TRANSTABLE_REMOVE` · [Back to contents](#contents)

- **Description:** [Receiver] find error in transaction table during remove() operation.
- **Cause:** Internal server error.
- **Action:** Please send a bug report to the vendor.

**`ERR-6107A`** · `0x6107a047` · `rpERR_ABORT_NOT_HAVE_HOST` · [Back to contents](#contents)

- **Description:** Invalid Host [&lt;0%s&gt;, &lt;1%d&gt;].
- **Cause:** Host Information (IP, Port) doesn't belong to this replication.
- **Action:** Attempt this operation again using the correct host information.

**`ERR-6107B`** · `0x6107b048` · `rpERR_ABORT_COLUMN_COUNT_MISMATCH` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; column count mismatch of &lt;1%s&gt; table. ( column count of received xlog is &lt;2%d&gt; and column count of meta is &lt;3%d&gt;).
- **Cause:** The sender and receiver table column counts do not match.
- **Action:** Reorganize replicated tables and recreate the replication after checking both the sender and receiver table meta information.

**`ERR-6107C`** · `0x6107c049` · `rpERR_ABORT_COLUMN_ID_MISMATCH` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; &lt;1%d&gt;'th column ID mismatch of &lt;2%s&gt; table. ( column ID of received xlog is &lt;3%d&gt; and  column ID of meta is &lt;4%d&gt;).
- **Cause:** The sender and receiver table column IDs do not match.
- **Action:** Reorganize replicated tables and recreate the replication after checking both the sender and receiver table meta information.

**`ERR-61082`** · `0x6108204a` · `rpERR_ABORT_INDEX_COUNT_IS_NOT_AVAILABLE` · [Back to contents](#contents)

- **Description:** [Meta] Index Count isn't available [&lt;0%u&gt;].
- **Cause:** Index count mismatch.
- **Action:** Check the number of table indexes.

**`ERR-61083`** · `0x6108304b` · `rpERR_ABORT_ADD_SESSION` · [Back to contents](#contents)

- **Description:** [Network] Add Session operation failed.
- **Cause:** cmiAddSession() returned an error.
- **Action:** Please send a bug report to the vendor.

**`ERR-61084`** · `0x6108404c` · `rpERR_ABORT_SET_LINK` · [Back to contents](#contents)

- **Description:** [Network] Set link to session failed.
- **Cause:** The session already has another link.
- **Action:** Please send a bug report to the vendor.

**`ERR-61085`** · `0x6108504d` · `rpERR_ABORT_FREE_LINK` · [Back to contents](#contents)

- **Description:** [Network] Free link operation failed.
- **Cause:** Failed to free network memory resources.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61086`** · `0x6108604e` · `rpERR_ABORT_FREE_DISPATCHER` · [Back to contents](#contents)

- **Description:** [Network] Free dispatcher operation failed.
- **Cause:** Failed to free network dispatcher resources.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61087`** · `0x6108704f` · `rpERR_ABORT_SHUTDOWN_LINK` · [Back to contents](#contents)

- **Description:** [Network] Shutdown link operation failed.
- **Cause:** Failed to shut down the network because the corresponding party has terminated first.
- **Action:** You may safely ignore this message.

**`ERR-61088`** · `0x61088050` · `rpERR_ABORT_CLOSE_LINK` · [Back to contents](#contents)

- **Description:** [Network] Close link operation failed.
- **Cause:** Failed to close a network socket.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61089`** · `0x61089051` · `rpERR_ABORT_ALLOC_LINK` · [Back to contents](#contents)

- **Description:** [Network] Alloc link operation failed.
- **Cause:** Failed to allocate network resources.
- **Action:** Check the state of system resources. If they are insufficient, take appropriate action.

**`ERR-6108A`** · `0x6108a052` · `rpERR_ABORT_CONNECT_FAIL` · [Back to contents](#contents)

- **Description:** [Network] Connection failed.
- **Cause:** The system failed to invoke connect() function.
- **Action:** Verify that the corresponding server is alive, or check the network.

**`ERR-6108B`** · `0x6108b053` · `rpERR_ABORT_SEND_FAIL` · [Back to contents](#contents)

- **Description:** [Network] Send operation failed.
- **Cause:** The replication Sender failed to send data to the corresponding server.
- **Action:** Verify that the corresponding server is alive, or check the network status.

**`ERR-6108C`** · `0x6108c054` · `rpERR_ABORT_OPEN_LOB_CURSOR` · [Back to contents](#contents)

- **Description:** [SmExec] A failure occurred while opening LOB Cursor.
- **Cause:** The replication Receiver tried to open a LOB cursor to apply LOB data, but failed.
- **Action:** Check whether the LOB data of the replication target table is the same and take appropriate action.

**`ERR-6108D`** · `0x6108d055` · `rpERR_ABORT_CLOSE_LOB_CURSOR` · [Back to contents](#contents)

- **Description:** [SmExec] A failure occurred while closing the LOB Cursor.
- **Cause:** The replication Receiver tried to close a LOB cursor to finish applying LOB data, but failed.
- **Action:** Check whether the LOB data of the replication target table is the same and take appropriate action.

**`ERR-6108E`** · `0x6108e056` · `rpERR_ABORT_LOB_PREPARE_WRITE` · [Back to contents](#contents)

- **Description:** [SmExec] A failure occurred while preparing for LOB writing.
- **Cause:** The replication Receiver tried to prepare to write the LOB cursor to finish applying LOB data, but failed.
- **Action:** Check whether the LOB data of the replication target table is the same and take appropriate action.

**`ERR-6108F`** · `0x6108f057` · `rpERR_ABORT_LOB_FINISH_WRITE` · [Back to contents](#contents)

- **Description:** [SmExec] A failure occurred while finishing LOB writing.
- **Cause:** The replication Receiver tried to finish writing to the LOB cursor to finish applying LOB data, but failed.
- **Action:** Check whether the LOB data of the replication target table is the same and take appropriate action.

**`ERR-61090`** · `0x61090058` · `rpERR_ABORT_LOB_PARTIAL_WRITE` · [Back to contents](#contents)

- **Description:** [SmExec] A failure occurred while writing the LOB piece.
- **Cause:** The replication Receiver tried to partially write to the LOB cursor to finish applying LOB data, but failed.
- **Action:** Check whether the LOB data of the replication target table is the same and take appropriate action.

**`ERR-61091`** · `0x61091059` · `rpERR_ABORT_LOB_GET_LENGTH` · [Back to contents](#contents)

- **Description:** [SmExec] A failure occurred while getting the LOB piece length.
- **Cause:** The replication Receiver tried to get the length of the LOB cursor to finish applying LOB data, but failed.
- **Action:** Check whether the LOB data of the replication target table is the same and take appropriate action.

**`ERR-61092`** · `0x6109205a` · `rpERR_ABORT_LOB_READ` · [Back to contents](#contents)

- **Description:** [SmExec] A failure occurred while reading an LOB piece.
- **Cause:** The replication Receiver tried to read the LOB cursor to finish applying LOB data, but failed.
- **Action:** Check whether the LOB data of the replication target table is the same and take appropriate action.

**`ERR-61093`** · `0x6109305b` · `rpERR_ABORT_NOT_FOUND_LOCATOR` · [Back to contents](#contents)

- **Description:** [SmExec] Locator [&lt;0%lu&gt;] not found.
- **Cause:** A LOB locator was not found.
- **Action:** Please send a bug report to the vendor.

**`ERR-61094`** · `0x6109405c` · `rpERR_ABORT_RP_SENDER_NOT_FOUND_TABLE` · [Back to contents](#contents)

- **Description:** The given table isn't found in the meta.
- **Cause:** Unable to find the table in the meta.
- **Action:** Check the altibase_rp.log file and replication definition.

**`ERR-61095`** · `0x6109505d` · `rpERR_ABORT_RP_RECEIVER_NOT_FOUND_TABLE` · [Back to contents](#contents)

- **Description:** The given table isn't found in the meta.
- **Cause:** Unable to find the table in the meta.
- **Action:** Check the altibase_rp.log file and replication definition.

**`ERR-61096`** · `0x6109605e` · `rpERR_ABORT_RP_RECEIVER_NOT_FOUND_COLUMN` · [Back to contents](#contents)

- **Description:** The given column isn't found in the meta information.
- **Cause:** Unable to find the column in the meta information.
- **Action:** Check the altibase_rp.log file and replication definition.

**`ERR-61097`** · `0x6109705f` · `rpERR_ABORT_GET_MODULE` · [Back to contents](#contents)

- **Description:** The module couldn't be found on the server using the module ID.
- **Cause:** Unable to find the module pointer on the server.
- **Action:** Verify the altibase_rp.log file and replication definition.

**`ERR-61098`** · `0x61098060` · `rpERR_ABORT_SENDER_INVALID_XLOG_TYPE` · [Back to contents](#contents)

- **Description:** [Sender] Invalid xlog type [&lt;0%u&gt;] in sender analysis.
- **Cause:** The XSN read and created by the replication Sender is invalid.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61099`** · `0x61099061` · `rpERR_ABORT_RECEIVER_INVALID_XLOG_TYPE` · [Back to contents](#contents)

- **Description:** [Receiver] Invalid xlog type [&lt;0%u&gt;] in receiver analysis.
- **Cause:** The replication Receiver received an invalid XLog.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6109A`** · `0x6109a062` · `rpERR_ABORT_ITEM_NOT_EXIST` · [Back to contents](#contents)

- **Description:** [Meta] Replication meta item doesn't exist [Replication Name:&lt;0%s&gt;].
- **Cause:** The replication metadata item does not exist due to a database error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6109C`** · `0x6109c064` · `rpERR_ABORT_CONVERT_ENDIAN` · [Back to contents](#contents)

- **Description:** Endian conversion operation failed.
- **Cause:** A server with different Endians failed to convert the Endians during replication.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6109E`** · `0x6109e065` · `rpERR_ABORT_NOT_EXIST_TABLE` · [Back to contents](#contents)

- **Description:** [Receiver] The specified table doesn't exist.
- **Cause:** The table does not exist.
- **Action:** Check the altibase_rp.log file.

**`ERR-6109F`** · `0x6109f066` · `rpERR_ABORT_RP_ALREADY_STARTED_RECEIVER` · [Back to contents](#contents)

- **Description:** The receiver has already been started.
- **Cause:** The receiver has already been started.
- **Action:** Check whether the receiver has already been started.

**`ERR-610A0`** · `0x610a0067` · `rpERR_ABORT_GIVEUP_SENDER_STOP` · [Back to contents](#contents)

- **Description:** [Sender] Stopping &lt;0%s&gt; sender thread (sender read = SN[&lt;1%ld&gt;], current = SN[&lt;2%ld&gt;], distance from checkpoint = &lt;3%ld&gt;).
- **Cause:** The system tried to restart the sender thread with the current log file as specified by the REPLICATION_MAX_LOGFILE property.
- **Action:** Check the status of the replication object, then synchronize the replication data and then restart replication.

**`ERR-610A1`** · `0x610a1068` · `rpERR_ABORT_GIVEUP_SENDER_RESET` · [Back to contents](#contents)

- **Description:** [Sender] Resetting &lt;0%s&gt; sender XSN (sender XSN = SN[&lt;1%ld&gt;], current = SN[&lt;2%ld&gt;], distance from checkpoint = &lt;3%ld&gt;).
- **Cause:** The system tried to change the current log file as specified by the REPLICATION_MAX_LOGFILE property.
- **Action:** Check the status of the replication object, then synchronize the replication data and then restart replication.

**`ERR-610A3`** · `0x610a306a` · `rpERR_ABORT_ROLE_NOT_SUPPORT_RECEIVER` · [Back to contents](#contents)

- **Description:** [Receiver] The receiver is not supported in this role.
- **Cause:** The replication receiver is not supported in this role.
- **Action:** Check the role of the replication.

**`ERR-610A4`** · `0x610a406b` · `rpERR_ABORT_RECEIVER_UNEXPECTED_PROTOCOL` · [Back to contents](#contents)

- **Description:** [Receiver] Unexpected replication protocol [&lt;0%u&gt;].
- **Cause:** The replication Receiver received an undefined protocol for replication.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610A5`** · `0x610a506c` · `rpERR_ABORT_RECEIVER_TX_NOT_BEGIN` · [Back to contents](#contents)

- **Description:** [Receiver] Transaction has not begun. Received XLog [Type:&lt;0%d&gt;, TID:&lt;1%u&gt;, SN:&lt;2%ld&gt;].
- **Cause:** The replication Receiver received the XLog of a transaction that has not yet started.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610A6`** · `0x610a606d` · `rpERR_ABORT_LOGBUFFER_ALLOC` · [Back to contents](#contents)

- **Description:** Replication log buffer memory allocation failed.
- **Cause:** The system failed to allocate memory.
- **Action:** Verify that sufficient memory is available.

**`ERR-610A7`** · `0x610a706e` · `rpERR_ABORT_RP_SENDER_UPDATE_INVALID_MAX_SN` · [Back to contents](#contents)

- **Description:** [Sender] Failed to update INVALID MAX SN.
- **Cause:** Failed to update replication metadata (INVALID MAX SN) due to a database error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610A8`** · `0x610a806f` · `rpERR_ABORT_RECOVERY_INFO_EXIST` · [Back to contents](#contents)

- **Description:** Recovery information already exists.
- **Cause:** Adding a table into or deleting a table from the replication is prohibited if the recovery option is enabled.
- **Action:** Disable the recovery option or create another replication and try again.

**`ERR-610A9`** · `0x610a9070` · `rpERR_ABORT_RECOVERY_ALREADY_STARTED` · [Back to contents](#contents)

- **Description:** The recovery sender has already been started.
- **Cause:** The recovery sender has already been started.
- **Action:** Wait for complete recovery or cancel the recovery.

**`ERR-610AA`** · `0x610aa071` · `rpERR_ABORT_RP_MAXIMUM_RECOVERYITEM_REACHED` · [Back to contents](#contents)

- **Description:** Irreplicable recovery information.
- **Cause:** The amount of available recovery information on the system exceeds the maximum limit.
- **Action:** Retry after - 1. Increase value of the REPLICATION_MAX_COUNT property. - 2. Remove the replication which enables other RECOVERY option. - 3. Disable RECOVERY option.

**`ERR-610AC`** · `0x610ac072` · `rpERR_ABORT_GIVEUP_RECOVERY_DESTROY` · [Back to contents](#contents)

- **Description:** [Receiver] Destroy &lt;0%s&gt; recovery information (recovery info min sn = SN[&lt;1%ld&gt;], distance from checkpoint = &lt;2%ld&gt;).
- **Cause:** The number of logs that the replication Receiver stored for replication recovery has exceeded REPLICATION_MAX_LOGFILE. - Recovery data and log files necessary for replication recovery have been dropped.
- **Action:** To use the replication recovery option, increase the value of the REPLICATION_MAX_LOGFILE property.

**`ERR-610AD`** · `0x610ad073` · `rpERR_ABORT_RP_RECOVERY_REQUEST` · [Back to contents](#contents)

- **Description:** Failed to send &lt;0%s&gt; recovery request.
- **Cause:** Failed to request replication recovery either because the corresponding server has not started or there is a network error.
- **Action:** Replication recovery is impossible if the corresponding server has been terminated. - To disable this option, set REPLICATION_RECOVERY_MAX_TIME to 0, and restart. - If a network error has occurred, increase REPLICATION_RECOVERY_REQUEST_TIMEOUT, and restart replication. - If connection fails, check the error number from the trace log and contact DBVM support.

**`ERR-610B0`** · `0x610b0074` · `rpERR_ABORT_MISMATCH_OLD_ITEMS_COUNT` · [Back to contents](#contents)

- **Description:** Old items count mismatch (&lt;0%d&gt;:&lt;1%d&gt;).
- **Cause:** The number of rows selected from SYS_REPL_OLD_ITEMS_ is invalid due to a database error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610B2`** · `0x610b2075` · `rpERR_ABORT_CONDITION_COLUMN_IS_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Condition column not found.
- **Cause:** The condition column could not be found.
- **Action:** Check the existence of a condition column.

**`ERR-610B3`** · `0x610b3076` · `rpERR_ABORT_ART` · [Back to contents](#contents)

- **Description:** Error generated by Automatic Recovery Test(ART).
- **Cause:** Ignore.
- **Action:** Ignore.

**`ERR-610B6`** · `0x610b6079` · `rpERR_ABORT_RECEIVER_NOT_FOUND_TABLE` · [Back to contents](#contents)

- **Description:** Table not found in the meta [SN=&lt;0%ld&gt;, Table OID=&lt;1%ld&gt;].
- **Cause:** Failed to find the table with the table OID from replication Receiver metadata due to a database error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610B7`** · `0x610b707a` · `rpERR_ABORT_RECEIVER_NOT_FOUND_PK_COLUMN` · [Back to contents](#contents)

- **Description:** PK Column not found in the meta [SN=&lt;0%ld&gt;, Table OID=&lt;1%ld&gt;, PK Column Seq=&lt;2%d&gt;].
- **Cause:** Failed to find the primary key column from metadata due to a database error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610B8`** · `0x610b807b` · `rpERR_ABORT_RECEIVER_NOT_FOUND_COLUMN` · [Back to contents](#contents)

- **Description:** Column not found in the meta [SN=&lt;0%ld&gt;, Table OID=&lt;1%ld&gt;, Column ID=&lt;2%d&gt;].
- **Cause:** Failed to find the column from metadata due to a database error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610B9`** · `0x610b907c` · `rpERR_ABORT_RP_NOT_DROP_ONE_HOST` · [Back to contents](#contents)

- **Description:** You cannot drop only one host.
- **Cause:** Attempted to drop the only replication host.
- **Action:** Drop the entire replication or keep at least one host.

**`ERR-610BA`** · `0x610ba07d` · `rpERR_ABORT_RP_ABORT_PSM_SVP` · [Back to contents](#contents)

- **Description:** [Receiver] smiTrans abort PSM savepoint error in run().
- **Cause:** The replication receiver failed to abort to the savepoint.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610BB`** · `0x610bb07e` · `rpERR_ABORT_MISMATCH_OFFLINE_LOG_LFGCOUNT` · [Back to contents](#contents)

- **Description:** Offline log LFG counts do not match.
- **Cause:** The sender and receiver offline log LFG counts do not match.
- **Action:** Check the LFG counts.

**`ERR-610BC`** · `0x610bc07f` · `rpERR_ABORT_MISMATCH_OFFLINE_LOG_OSVERSION` · [Back to contents](#contents)

- **Description:** Offline log system OS versions do not match.
- **Cause:** The sender and receiver offline log system OS versions do not match.
- **Action:** Confirm that the operating systems of Active and Standby server are the same or unset OFFLINE option.

**`ERR-610BD`** · `0x610bd080` · `rpERR_ABORT_MISMATCH_OFFLINE_LOG_SMVERSION` · [Back to contents](#contents)

- **Description:** Offline log SM versions do not match.
- **Cause:** The sender and receiver offline log SM versions do not match.
- **Action:** Confirm that the database versions of Active and Standby server are the same or unset OFFLINE option.

**`ERR-610BE`** · `0x610be081` · `rpERR_ABORT_MISMATCH_OFFLINE_LOG_COMPILEBIT` · [Back to contents](#contents)

- **Description:** Offline log compile bits do not match.
- **Cause:** The sender and receiver offline log compile bits do not match.
- **Action:** Confirm that the compile bit versions of Active and Standby server are the same or unset OFFLINE option.

**`ERR-610BF`** · `0x610bf082` · `rpERR_ABORT_SENDER_NOT_FOUND_COLUMN` · [Back to contents](#contents)

- **Description:** Column not found in the meta.
- **Cause:** Failed to find the column from metadata due to a database error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610C0`** · `0x610c0083` · `rpERR_ABORT_MISMATCH_OFFLINE_LOG_FILESIZE` · [Back to contents](#contents)

- **Description:** Offline log file size does not match.
- **Cause:** The sender and receiver offline log file sizes do not match.
- **Action:** Check the log file size.

**`ERR-610C1`** · `0x610c1084` · `rpERR_ABORT_INVALID_CM_VARIABLE_SIZE` · [Back to contents](#contents)

- **Description:** Invalid CM variable size [&lt;0%s&gt;].
- **Cause:** Internal communication logic error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610C2`** · `0x610c2085` · `rpERR_ABORT_RP_NOT_FOUND_OFFMETA` · [Back to contents](#contents)

- **Description:** The meta information for the offline sender cannot be found in memory.
- **Cause:** The remote sender has not been started since the local server was started.
- **Action:** Start the replication in the remote server.

**`ERR-610C3`** · `0x610c3086` · `rpERR_ABORT_INVALID_OFFLINE_RESTARTSN` · [Back to contents](#contents)

- **Description:** [Offline Sender] Failed to get valid XSN.
- **Cause:** The replication stopped before XSN update.
- **Action:** In this case, you cannot use the offline sender.

**`ERR-610C4`** · `0x610c4087` · `rpERR_ABORT_NOT_EXIST_REPL_ITEM` · [Back to contents](#contents)

- **Description:** Replication items not found.
- **Cause:** When the ALTER REPLICATION DROP TABLE statement is executed, the table is not in the replication. - When the ALTER REPLICATION REP START statement is executed, the table on the sender (Active) side is not in the receiver (standby).
- **Action:** Ensure that the replication table exists on both sides or that the table is included in the replication.

**`ERR-610C5`** · `0x610c5088` · `rpERR_ABORT_TX_ALLOC_TIMEOUT` · [Back to contents](#contents)

- **Description:** [Receiver] Transaction allocation exceeds timeout.
- **Cause:** Replication failed to begin a transaction for data replication because of no available transaction.
- **Action:** Check if lots of concurrent transactions are entered. - Check if there are many sessions that have not ended transaction. - Increase TRANSACTION_TABLE_SIZE to a multiple of 2 and restart the system.

**`ERR-610C6`** · `0x610c6089` · `rpERR_ABORT_INVALID_CONT_LOG` · [Back to contents](#contents)

- **Description:** Invalid log exists before current analyzing log [SN:&lt;0%lu&gt;].
- **Cause:** The previously analyzed log has an invalid continue flag.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610C7`** · `0x610c708a` · `rpERR_ABORT_RP_OFFLINE_SENDER_ABNORMALLY_EXIT` · [Back to contents](#contents)

- **Description:** Offline sender exits without finishing some jobs.
- **Cause:** An offline replication Sender has exited without finishing some jobs.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610C8`** · `0x610c808b` · `rpERR_ABORT_RP_WRONG_OPERATION_TYPE` · [Back to contents](#contents)

- **Description:** Invalid Operation type [&lt;0%u&gt;] of replication protocol.
- **Cause:** The replication protocol's operation type is invalid.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610C9`** · `0x610c908c` · `rpERR_ABORT_RP_OVERFLOW` · [Back to contents](#contents)

- **Description:** Size of log record is grater than size of replication log buffer.
- **Cause:** Replication is delayed or replication log buffer size is too small.
- **Action:** Increase REPLICATION_LOG_BUFFER_SIZE and restart the system. - Find and resolve cause of the delay.

**`ERR-610CB`** · `0x610cb08e` · `rpERR_ABORT_REPLICATION_NAME_MISMATCH` · [Back to contents](#contents)

- **Description:** The replication name does not match [&lt;0%s&gt;:&lt;1%s&gt;].
- **Cause:** The replication name does not match.
- **Action:** Check the replication's name.

**`ERR-610CC`** · `0x610cc08f` · `rpERR_ABORT_CONFLICT_RESOLUTION` · [Back to contents](#contents)

- **Description:** The conflict resolution of the replicated table does not match [&lt;0%d&gt;:&lt;1%d&gt;].
- **Cause:** The master/slave conflict resolution scheme for this replication object is not allowed.
- **Action:** Check the conflict resolution scheme of the replication object.

**`ERR-610CD`** · `0x610cd090` · `rpERR_ABORT_REPLICATION_ITEM_COUNT_MISMATCH` · [Back to contents](#contents)

- **Description:** The replication's item count does not match [&lt;0%d&gt;:&lt;1%d&gt;].
- **Cause:** The replication item count mismatch.
- **Action:** Check the replication items.

**`ERR-610CE`** · `0x610ce091` · `rpERR_ABORT_ROLE_MISMATCH` · [Back to contents](#contents)

- **Description:** The replication's role does not match [&lt;0%d&gt;:&lt;1%d&gt;].
- **Cause:** The replication role mismatch.
- **Action:** Check the replication role.

**`ERR-610CF`** · `0x610cf092` · `rpERR_ABORT_TRANSACTION_TABLE_SIZE_MISMATCH` · [Back to contents](#contents)

- **Description:** The transaction table size of the replication does not match [&lt;0%u&gt;:&lt;1%u&gt;].
- **Cause:** Replication transaction table size mismatch.
- **Action:** Check the transaction table size.

**`ERR-610D0`** · `0x610d0093` · `rpERR_ABORT_OPTION_MISMATCH` · [Back to contents](#contents)

- **Description:** The replication's option does not match [&lt;0%d&gt;:&lt;1%d&gt;].
- **Cause:** The replication's option mismatch.
- **Action:** Check the replication's option.

**`ERR-610D1`** · `0x610d1094` · `rpERR_ABORT_CHARACTER_SET_MISMATCH` · [Back to contents](#contents)

- **Description:** The character set of the database does not match. (DB=[&lt;0%s&gt;:&lt;1%s&gt;], National=[&lt;2%s&gt;:&lt;3%s&gt;]).
- **Cause:** Database character set mismatch.
- **Action:** Check the character set of the database.

**`ERR-610D2`** · `0x610d2095` · `rpERR_ABORT_PRIMARY_KEY_COUNT_MISMATCH` · [Back to contents](#contents)

- **Description:** The primary key column count of the replicated table does not match [&lt;0%s&gt;(&lt;1%d&gt;):&lt;2%s&gt;(&lt;3%d&gt;)].
- **Cause:** The primary key column count of the replicated table mismatch.
- **Action:** Check the primary key of the replicated table.

**`ERR-610D3`** · `0x610d3096` · `rpERR_ABORT_USER_NAME_MISMATCH` · [Back to contents](#contents)

- **Description:** The user name of the replicated table's owner does not match [&lt;0%s&gt;(&lt;1%s&gt;):&lt;2%s&gt;(&lt;3%s&gt;)].
- **Cause:** Replicated table's owner user name mismatch.
- **Action:** Check the user name of the replicated table's owner.

**`ERR-610D4`** · `0x610d4097` · `rpERR_ABORT_TABLE_NAME_MISMATCH` · [Back to contents](#contents)

- **Description:** The replicated table name does not match [&lt;0%s&gt;:&lt;1%s&gt;].
- **Cause:** Replicated table name mismatch.
- **Action:** Check the replicated table name.

**`ERR-610D5`** · `0x610d5098` · `rpERR_ABORT_PARTITION_NAME_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition name of the replicated table does not match [&lt;0%s&gt;:&lt;1%s&gt;].
- **Cause:** Replicated table partition name mismatch.
- **Action:** Check the partition name of the replicated table.

**`ERR-610D6`** · `0x610d6099` · `rpERR_ABORT_PARTITION_METHOD_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition method of the replicated table does not match [&lt;0%s&gt;(&lt;1%d&gt;):&lt;2%s&gt;(&lt;3%d&gt;)].
- **Cause:** Replicated table partition method mismatch.
- **Action:** Check the partition method of the replicated table.

**`ERR-610D7`** · `0x610d709a` · `rpERR_ABORT_PARTITION_ORDER_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition order of the replicated table does not match [&lt;0%s&gt;(&lt;1%d&gt;):&lt;2%s&gt;(&lt;3%d&gt;)].
- **Cause:** Replicated table partition order mismatch.
- **Action:** Check the partition order of the replicated table.

**`ERR-610D8`** · `0x610d809b` · `rpERR_ABORT_UNIQUE_INDEX_COUNT_MISMATCH` · [Back to contents](#contents)

- **Description:** The unique index count of the replicated table does not match [&lt;0%s&gt;:&lt;1%s&gt;].
- **Cause:** Replicated table unique index count mismatch.
- **Action:** Check the unique index count of the replicated table.

**`ERR-610D9`** · `0x610d909c` · `rpERR_ABORT_NON_REPLICATION_COLUMN_NOT_NULL` · [Back to contents](#contents)

- **Description:** The non-replicated column of the replicated table has NOT NULL constraint. [&lt;0%s&gt;:&lt;1%s&gt;(&lt;2%s&gt;)].
- **Cause:** The replicated table's non-replicated column has a NOT NULL constraint.
- **Action:** Check the non-replicated column of the replicated table.

**`ERR-610DA`** · `0x610da09d` · `rpERR_ABORT_COLUMN_TYPE_MISMATCH` · [Back to contents](#contents)

- **Description:** The column type of the replicated table does not match. [&lt;0%s&gt;.&lt;1%s&gt;(&lt;2%u&gt;):&lt;3%s&gt;.&lt;4%s&gt;(&lt;5%u&gt;)].
- **Cause:** Replicated table column type mismatch.
- **Action:** Check the column type of the replicated table.

**`ERR-610DB`** · `0x610db09e` · `rpERR_ABORT_COLUMN_SIZE_MISMATCH` · [Back to contents](#contents)

- **Description:** The column size of the replicated table does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, Size:&lt;2%d&gt;, Precision:&lt;3%d&gt;, Scale:&lt;4%d&gt;):&lt;5%s&gt;(Name:&lt;6%s&gt;, Size:&lt;7%d&gt;, Precision: &lt;8%d&gt;, Scale: &lt;9%d&gt;)].
- **Cause:** Replicated table column size mismatch.
- **Action:** Check the column size of the replicated table.

**`ERR-610DC`** · `0x610dc09f` · `rpERR_ABORT_ENCRYPT_PRECISION_MISMATCH` · [Back to contents](#contents)

- **Description:** The encrypt precision of the replicated table's column does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, Precision:&lt;2%d&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, Precision: &lt;5%d&gt;)].
- **Cause:** Replicated table's column encryption precision mismatch.
- **Action:** Check the the encrypt precision of the replicated table's column.

**`ERR-610DD`** · `0x610dd0a0` · `rpERR_ABORT_COLUMN_CHARACTER_SET_MISMATCH` · [Back to contents](#contents)

- **Description:** The column character set of the replicated table does not match. [&lt;0%s&gt;.&lt;1%s&gt;(&lt;2%u&gt;):&lt;3%s&gt;.&lt;4%s&gt;(&lt;5%u&gt;)].
- **Cause:** Replicated table's column character set mismatch.
- **Action:** Check the column character set of the replicated table.

**`ERR-610DE`** · `0x610de0a1` · `rpERR_ABORT_COLUMN_CONSTRAINT_MISMATCH` · [Back to contents](#contents)

- **Description:** NOT NULL constraints of the replicated table's column does not match. [&lt;0%s&gt;.&lt;1%s&gt;(&lt;2%d&gt;):&lt;3%s&gt;.&lt;4%s&gt;(&lt;5%d&gt;)].
- **Cause:** Replicated table's NOT NULL constraints mismatch.
- **Action:** Check the column's constraint of the replicated table.

**`ERR-610DF`** · `0x610df0a2` · `rpERR_ABORT_POLICY_MISMATCH` · [Back to contents](#contents)

- **Description:** The encrypt policy name of the replicated table's column does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, Policy:&lt;2%s&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, Policy:&lt;5%s&gt;)].
- **Cause:** Replicated table's column encryption policy name mismatch.
- **Action:** Check the encrpyt policy name of the replicated table's column.

**`ERR-610E0`** · `0x610e00a3` · `rpERR_ABORT_POLICY_CODE_MISMATCH` · [Back to contents](#contents)

- **Description:** The encrypt policy code of the replicated table's column does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, Policy:&lt;2%s&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, Policy:&lt;5%s&gt;)].
- **Cause:** Replicated table's column encryption policy code mismatch.
- **Action:** Check the encryption policy name of the replicated table's column.

**`ERR-610E1`** · `0x610e10a4` · `rpERR_ABORT_ECC_POLICY_MISMATCH` · [Back to contents](#contents)

- **Description:** The encrypted comparision code policy name of the replicated table's column does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, ECC Policy:&lt;2%s&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, ECC Policy:&lt;5%s&gt;)].
- **Cause:** The replicated table's column encryption comparison code policy name mismatch.
- **Action:** Check the encrypted comparison code policy name of the replicated table's column.

**`ERR-610E2`** · `0x610e20a5` · `rpERR_ABORT_ECC_POLICY_CODE_MISMATCH` · [Back to contents](#contents)

- **Description:** The encrypted comparison policy code of the replicated table's column does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, ECC Policy:&lt;2%s&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, ECC Policy:&lt;5%s&gt;)].
- **Cause:** Replicated table's column encryption comparison code mismatch.
- **Action:** Check the encrypted comparison code of the replicated table's column.

**`ERR-610E3`** · `0x610e30a6` · `rpERR_ABORT_INDEX_NAME_MISMATCH` · [Back to contents](#contents)

- **Description:** The index name of the replicated table does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;):&lt;2%s&gt;(Name:&lt;3%s&gt;)].
- **Cause:** Replicated table index name mismatch.
- **Action:** Check the index name of the replicated table.

**`ERR-610E4`** · `0x610e40a7` · `rpERR_ABORT_INDEX_TYPE_MISMATCH` · [Back to contents](#contents)

- **Description:** The index type of the replicated table does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, Type:&lt;2%u&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, Type:&lt;5%u&gt;)].
- **Cause:** Replicated table index name mismatch.
- **Action:** Check the index name of the replicated table.

**`ERR-610E5`** · `0x610e50a8` · `rpERR_ABORT_INDEX_UNIQUENESS_MISMATCH` · [Back to contents](#contents)

- **Description:** The index uniqueness of the replicated table does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, Uniqueness:&lt;2%d&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, Uniqueness:&lt;5%d&gt;)].
- **Cause:** Replicated table index uniqueness mismatch.
- **Action:** Check the index uniqueness of the replicated table.

**`ERR-610E6`** · `0x610e60a9` · `rpERR_ABORT_LOCAL_INDEX_UNIQUENESS_MISMATCH` · [Back to contents](#contents)

- **Description:** The local index uniqueness of the replicated table does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, Uniqueness:&lt;2%d&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, Uniqueness:&lt;5%d&gt;)].
- **Cause:** Replicated table local index uniqueness mismatch.
- **Action:** Check the local index uniqueness of the replicated table.

**`ERR-610E7`** · `0x610e70aa` · `rpERR_ABORT_INDEX_COLUMN_COUNT_MISMATCH` · [Back to contents](#contents)

- **Description:** The index column count of the replicated table does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, Count:&lt;2%u&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, Count:&lt;5%u&gt;)].
- **Cause:** Replicated table index column count mismatch.
- **Action:** Check the index column count of the replicated table.

**`ERR-610E8`** · `0x610e80ab` · `rpERR_ABORT_INDEX_COLUMN_ID_MISMATCH` · [Back to contents](#contents)

- **Description:** The index column ID of the replicated table does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, ID:&lt;2%u&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, ID:&lt;5%u&gt;)].
- **Cause:** Replicated table index column ID mismatch.
- **Action:** Check the index column ID of the replicated table.

**`ERR-610E9`** · `0x610e90ac` · `rpERR_ABORT_INDEX_COLUMN_ORDER_MISMATCH` · [Back to contents](#contents)

- **Description:** The index column order of the replicated table does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, ID:&lt;2%d&gt;, Flag:&lt;3%d&gt;):&lt;4%s&gt;(Name:&lt;5%s&gt;, ID:&lt;6%d&gt;, Flag:&lt;7%d&gt;)].
- **Cause:** Replicated table index column order mismatch.
- **Action:** Check the index column order of the replicated table.

**`ERR-610EA`** · `0x610ea0ad` · `rpERR_ABORT_MIXED_UNIQUE_INDEX_COLUMN` · [Back to contents](#contents)

- **Description:** The unique index of the replicated table is composed of replication column and non-replication column [&lt;0%s&gt;(&lt;1%s&gt;)].
- **Cause:** The unique index of the replicated table is composed of a replication column and a non-replication column.
- **Action:** Check the unique index of the replicated table.

**`ERR-610ED`** · `0x610ed0af` · `rpERR_ABORT_CANCEL_COMMIT_BY_REPL` · [Back to contents](#contents)

- **Description:** Transaction's commit was canceled by replication conflict.
- **Cause:** Replication conflict occurred in the standby host.
- **Action:** Execute rollback and check your application update logic.

**`ERR-610EF`** · `0x610ef0b1` · `rpERR_ABORT_ABNORMAL_TYPE` · [Back to contents](#contents)

- **Description:** [&lt;0%s&gt;:&lt;1%u&gt;] sender have abnormal type.
- **Cause:** The replication Sender type is set to an invalid value.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610F1`** · `0x610f10b3` · `rpERR_ABORT_RP_SENDER_UPDATE_REMOTE_FAULT_DETECT_TIME` · [Back to contents](#contents)

- **Description:** [Sender] Failed to update REMOTE_FAULT_DETECT_TIME.
- **Cause:** Failed to update the REMOTE_FAULT_DETECT_TIME column in the SYS_REPLICATIONS_ meta table due to a database error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610F2`** · `0x610f20b4` · `rpERR_ABORT_SENDER_APPLY_ABNORMAL_EXIT` · [Back to contents](#contents)

- **Description:** [Sender] The apply thread exits abnormally.
- **Cause:** While the replication Sender was terminating, a related thread terminated abnormally due to a network error.
- **Action:** Some data may have been unsent. Restart the replication Sender and then stop it, to terminate it normally.

**`ERR-610F3`** · `0x610f30b5` · `rpERR_ABORT_FAILBACK_SENDER_NOT_EXIST` · [Back to contents](#contents)

- **Description:** [Receiver] Failback sender does not exist.
- **Cause:** Failback sender does not exist.
- **Action:** Check the status of the replication sender.

**`ERR-610F4`** · `0x610f40b6` · `rpERR_ABORT_FAILBACK_PK_QUEUE_TIMEOUT_EXCEED` · [Back to contents](#contents)

- **Description:** [Receiver] The queue for failback is full.
- **Cause:** The queue for failback is full.
- **Action:** Check status of the replication sender.

**`ERR-610F5`** · `0x610f50b7` · `rpERR_ABORT_FAILBACK_INCREMENTAL_SYNC_MISMATCH` · [Back to contents](#contents)

- **Description:** The REPLICATION_FAILBACK_INCREMENTAL_SYNC property mismatch. [&lt;0%u&gt;:&lt;1%u&gt;].
- **Cause:** The REPLICATION_FAILBACK_INCREMENTAL_SYNC property mismatch.
- **Action:** Check the REPLICATION_FAILBACK_INCREMENTAL_SYNC property.

**`ERR-610F6`** · `0x610f60b8` · `rpERR_ABORT_RP_LOG_BUFFER_PROPERTY_CONFLICT` · [Back to contents](#contents)

- **Description:** The replication log buffer cannot be used when the REPLICATION_SYNC_LOG property is 1.
- **Cause:** The REPLICATION_LOG_BUFFER_SIZE property is greater than 0 and the REPLICATION_SYNC_LOG property is 1.
- **Action:** Check the REPLICATION_LOG_BUFFER_SIZE and REPLICATION_SYNC_LOG properties.

**`ERR-610F7`** · `0x610f70b9` · `rpERR_ABORT_NOT_FOUND_RECORD` · [Back to contents](#contents)

- **Description:** [Receiver] Unable to find record in &lt;0%s&gt; function.
- **Cause:** The record does not exist.
- **Action:** Find the conflicted record in altibase_rp.log or altibase_rp_conflict.log file and match the data or find and resolve the cause of the conflict (such as app logic). - In case that there is no primary key information for the log about conflict in altibase_rp.log or altibase_rp_conflict.log file, set the third bit of RP_MSGLOG_FLAG or the RP_CONFLICT_MSGLOG_FLAG to output the primary key information into the log. - It is possible to match the data using tools such as AltiComp if conflict has already occurred.

**`ERR-610F8`** · `0x610f80ba` · `rpERR_ABORT_RP_SENDER_ADD_XLOG` · [Back to contents](#contents)

- **Description:** [Sender] Failed to add a XLog [TID:&lt;0%u&gt;, SN:&lt;1%lu&gt;, Type:&lt;2%d&gt;, Log Type:&lt;3%d&gt;, Change Log Type:&lt;4%d&gt;].
- **Cause:** The replication Sender failed to create an XLog from a log.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610FB`** · `0x610fb0bd` · `rpERR_ABORT_UNEXPECTED_HANDSHAKE_ACK` · [Back to contents](#contents)

- **Description:** Unexpected replication handshake ACK [Result:&lt;0%u&gt;].
- **Cause:** The replication Sender received an unexpected ACK while handshaking the replication Receiver.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610FC`** · `0x610fc0be` · `rpERR_ABORT_HANDSHAKE_DISCONNECT` · [Back to contents](#contents)

- **Description:** Disconnection during handshaking [&lt;0%s&gt;].
- **Cause:** A network error has occurred.
- **Action:** Check the network status and ensure that all systems are connected to the network.

**`ERR-610FD`** · `0x610fd0bf` · `rpERR_ABORT_SENDER_INFO_NOT_EXIST` · [Back to contents](#contents)

- **Description:** No Sender information for replication &lt;0%s&gt;.
- **Cause:** There is no information about the replication Sender.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-610FE`** · `0x610fe0c0` · `rpERR_ABORT_RPC_REPLICATION_ALREADY_STARTED` · [Back to contents](#contents)

- **Description:** Replication has already started.
- **Cause:** Replication is currently underway.
- **Action:** Stop the current replication to start again.

**`ERR-610FF`** · `0x610ff0c1` · `rpERR_ABORT_RPC_NOT_SUPPORT_REPLICATION_DDL` · [Back to contents](#contents)

- **Description:** This replication DDL is no longer supported.
- **Cause:** An attempt to use a deprecated DDL statement was made.
- **Action:** Refer to the Replication User's Manual.

**`ERR-61100`** · `0x611000c2` · `rpERR_ABORT_RPC_DUPLICATE_REPLICATION` · [Back to contents](#contents)

- **Description:** Duplicate replication names. The replication name already exists in the database.
- **Cause:** The replication name already exists in the database. - The IP address and the port number must be unique.
- **Action:** Use another replication name. - Consult the meta tables in order to find replications that use the same IP address and port number.

**`ERR-61101`** · `0x611010c3` · `rpERR_ABORT_RPC_DUPLICATE_REPL_OPTION` · [Back to contents](#contents)

- **Description:** Duplicate option names.
- **Cause:** Duplicate option names exist.
- **Action:** Check option names for duplicates.

**`ERR-61102`** · `0x611020c4` · `rpERR_ABORT_RPC_MAX_REPLICATION_COUNT` · [Back to contents](#contents)

- **Description:** No more replications may be created. A database cannot have more than the maximum number of replications.
- **Cause:** A database cannot have more than the maximum number of replications.
- **Action:** Decrease the number of replications or increase the value of REPLICATION_MAX_COUNT property.

**`ERR-61103`** · `0x611030c5` · `rpERR_ABORT_RPC_ROLE_NOT_SUPPORT_UNIX_DOMAIN` · [Back to contents](#contents)

- **Description:** UNIX domain socket is not supported in this role.
- **Cause:** This role does not support UNIX_DOMAIN in the 'WITH' clause.
- **Action:** Check the role of the replication.

**`ERR-61104`** · `0x611040c6` · `rpERR_ABORT_RPC_ROLE_SUPPORT_ONE_SOCKET_TYPE` · [Back to contents](#contents)

- **Description:** One socket type is supported in this role.
- **Cause:** This role supports one socket type.
- **Action:** Check the role of the replication.

**`ERR-61105`** · `0x611050c7` · `rpERR_ABORT_RPC_ROLE_SUPPORT_ONE_UNIX_DOMAIN` · [Back to contents](#contents)

- **Description:** Only one UNIX domain socket is supported in this role.
- **Cause:** This role supports one UNIX domain socket.
- **Action:** Check the role of the replication.

**`ERR-61106`** · `0x611060c8` · `rpERR_ABORT_RPC_ROLE_NOT_SUPPORT_REPL_RECOVERY` · [Back to contents](#contents)

- **Description:** Recovery option not supported in this role.
- **Cause:** This role does not support the recovery option.
- **Action:** Check the options or the role of the replication.

**`ERR-61107`** · `0x611070c9` · `rpERR_ABORT_RPC_NOT_SUPPORT_REPL_OFFLINE_AND_RECOVERY` · [Back to contents](#contents)

- **Description:** Offline option is not supported with recovery option.
- **Cause:** Offline option is not supported with recovery option.
- **Action:** Check the replication options.

**`ERR-61108`** · `0x611080ca` · `rpERR_ABORT_RPC_NOT_SUPPORT_REPL_OFFLINE_AND_EAGER` · [Back to contents](#contents)

- **Description:** The offline option is not supported with eager mode.
- **Cause:** Simultaneous use of eager mode and the offline option is not supported.
- **Action:** Change the option or mode of the replication.

**`ERR-61109`** · `0x611090cb` · `rpERR_ABORT_RPC_ROLE_NOT_SUPPORT_REPL_OFFLINE` · [Back to contents](#contents)

- **Description:** Offline option not supported in this role.
- **Cause:** This role does not support the offline option.
- **Action:** Check the options or the role of the replication.

**`ERR-6110A`** · `0x6110a0cc` · `rpERR_ABORT_RPC_ROLE_NOT_SUPPORT_DEFAULT_REPL_MODE` · [Back to contents](#contents)

- **Description:** The default replication mode is not supported in this role.
- **Cause:** This role does not support the default replication mode.
- **Action:** Check the role of the replication.

**`ERR-6110B`** · `0x6110b0cd` · `rpERR_ABORT_RPC_INVALID_HOST_IP_PORT` · [Back to contents](#contents)

- **Description:** The host IP address or port number is invalid.
- **Cause:** Invalid host IP address or port number.
- **Action:** Check the host IP address and port number.

**`ERR-6110C`** · `0x6110c0ce` · `rpERR_ABORT_RPC_ALREADY_EXIST_REPL_HOST` · [Back to contents](#contents)

- **Description:** Replication hosts already exist.
- **Cause:** Replication hosts already exist.
- **Action:** Check the meta tables.

**`ERR-6110D`** · `0x6110d0cf` · `rpERR_ABORT_RPC_REPLICATED_OBJECT_TYPE` · [Back to contents](#contents)

- **Description:** The replicated object type must be a table. &lt;0%s&gt;.
- **Cause:** Only a table may be replicated.
- **Action:** Check the object type.

**`ERR-6110E`** · `0x6110e0d0` · `rpERR_ABORT_RPC_NOT_EXIST_USER` · [Back to contents](#contents)

- **Description:** User not found.
- **Cause:** The user is not in the meta database.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6110F`** · `0x6110f0d1` · `rpERR_ABORT_RPC_NOT_EXISTS_USER` · [Back to contents](#contents)

- **Description:** User not found : &lt;0%s&gt;.
- **Cause:** The name of the specified user was not found in the database.
- **Action:** Verify that the user exists in the database.

**`ERR-61110`** · `0x611100d2` · `rpERR_ABORT_RPC_NOT_EXIST_TABLE` · [Back to contents](#contents)

- **Description:** Table not found.
- **Cause:** The table is not in the meta database.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61111`** · `0x611110d3` · `rpERR_ABORT_RPC_NOT_EXISTS_TABLE` · [Back to contents](#contents)

- **Description:** Table not found : &lt;0%s&gt;.
- **Cause:** The name of the specified table was not found in the database.
- **Action:** Verify that the table exists in the database. - Verify that there are no typos in the table name.

**`ERR-61112`** · `0x611120d4` · `rpERR_ABORT_RPC_REPLICATE_TABLE_WITH_REFERENCE` · [Back to contents](#contents)

- **Description:** Replication is not allowed on tables that have referential constraints. (&lt;0%s&gt;.&lt;1%s&gt;).
- **Cause:** The user tried to replicate a table that has referential constraints.
- **Action:** Verify that the table to be replicated does not have any referential constraints.

**`ERR-61113`** · `0x611130d5` · `rpERR_ABORT_RPC_NOT_EXISTS_PRIMARY_KEY` · [Back to contents](#contents)

- **Description:** A replicated table must have a primary key. (&lt;0%s&gt;.&lt;1%s&gt;).
- **Cause:** No primary key was found in the table to be replicated. - For replication, please specify a table having a primary key.
- **Action:** Create a primary key for the table to be replicated.

**`ERR-61114`** · `0x611140d6` · `rpERR_ABORT_RPC_REPL_RECOVERY_COUNT` · [Back to contents](#contents)

- **Description:** A table can recover only one replication.
- **Cause:** Table recovery already supported by another replication.
- **Action:** Check the replication recovery count.

**`ERR-61115`** · `0x611150d7` · `rpERR_ABORT_RPC_NOT_APPLICABLE_POLICY` · [Back to contents](#contents)

- **Description:** This column policy is not compatible with replication. [&lt;0%s&gt;].
- **Cause:** This column policy is not compatible with replication.
- **Action:** Check the column policy.

**`ERR-61116`** · `0x611160d8` · `rpERR_ABORT_RPC_CANNOT_USE_VOLATILE_TABLE` · [Back to contents](#contents)

- **Description:** Replication not allowed on volatile tables.
- **Cause:** A volatile table cannot be replicated.
- **Action:** Verify that the table to be replicated is not a volatile table.

**`ERR-61117`** · `0x611170d9` · `rpERR_ABORT_RPC_CANNOT_USE_TEMPORARY_TABLE` · [Back to contents](#contents)

- **Description:** Temporary tables cannot be replicated.
- **Cause:** An attempt was made to add a temporary table to a replication object.
- **Action:** Verify that none of the tables to be replicated are temporary tables.

**`ERR-61118`** · `0x611180da` · `rpERR_ABORT_RPC_NOT_SUPPORT_MAX_ROWS_AND_EAGER` · [Back to contents](#contents)

- **Description:** Replication in eager mode is not supported with the MAX ROWS table option.
- **Cause:** A table with the MAX_ROWS option specified cannot be replicated in eager mode.
- **Action:** Check the replication mode.

**`ERR-61119`** · `0x611190db` · `rpERR_ABORT_RPC_NOT_ALLOW_ADD_TABLE` · [Back to contents](#contents)

- **Description:** An ADD TABLE statement is not allowed in recovery support replication.
- **Cause:** An ADD TABLE statement is not allowed in a recovery support replication.
- **Action:** Check the replication options.

**`ERR-6111A`** · `0x6111a0dc` · `rpERR_ABORT_RPC_NOT_EXIST_REPL_ITEM` · [Back to contents](#contents)

- **Description:** No replication items found.
- **Cause:** No replication items were found.
- **Action:** Check the meta tables.

**`ERR-6111B`** · `0x6111b0dd` · `rpERR_ABORT_RPC_NOT_EXIST_REPLICATION` · [Back to contents](#contents)

- **Description:** Undefined replication name. The replication name was not found in the database.
- **Cause:** The replication name was not found in the database. - The name is incorrect or the replication has not been created yet.
- **Action:** Verify that the replication name is typed correctly. - Consult meta tables to see if the same replication name exists in the database.

**`ERR-6111C`** · `0x6111c0de` · `rpERR_ABORT_RPC_ALREADY_RECOVERY_SET` · [Back to contents](#contents)

- **Description:** Recovery option already set.
- **Cause:** The replication recovery option has already been set.
- **Action:** Check the replication options.

**`ERR-6111D`** · `0x6111d0df` · `rpERR_ABORT_RPC_ALREADY_RECOVERY_UNSET` · [Back to contents](#contents)

- **Description:** The recovery option was already unset.
- **Cause:** The replication recovery option was already unset.
- **Action:** Check the replication options.

**`ERR-6111E`** · `0x6111e0e0` · `rpERR_ABORT_RPC_NOT_ALLOW_DROP_TABLE` · [Back to contents](#contents)

- **Description:** An DROP TABLE statement is not allowed in recovery support replication.
- **Cause:** A DROP TABLE statement is not allowed in recovery support replication.
- **Action:** Check the replication options.

**`ERR-6111F`** · `0x6111f0e1` · `rpERR_ABORT_RPC_NOT_EXIST_REPL_HOST` · [Back to contents](#contents)

- **Description:** Replication hosts not found.
- **Cause:** No replication hosts were found.
- **Action:** Check the meta tables.

**`ERR-61120`** · `0x611200e2` · `rpERR_ABORT_RPC_NOT_SUPPORT_AT_SN_CLAUSE` · [Back to contents](#contents)

- **Description:** Replication cannot start from a specific SN unless it is used with the Log Analyzer.
- **Cause:** The AT SN clause was specified, but the role of the replication object is not "Log Analyzer".
- **Action:** Either specify the FOR ANALYSIS clause in the CREATE REPLICATION statement, or do not use the AT SN clause in the ALTER REPLICATION statement.

**`ERR-61121`** · `0x611210e3` · `rpERR_ABORT_RPC_NOT_SUPPORT_RETRY_AND_EAGER` · [Back to contents](#contents)

- **Description:** The retry option is not supported when replication is running in eager mode.
- **Cause:** The retry option is not supported in eager mode.
- **Action:** Either remove the retry option or change the replication mode.

**`ERR-61122`** · `0x611220e4` · `rpERR_ABORT_RPC_ROLE_NOT_SUPPORT_SYNC` · [Back to contents](#contents)

- **Description:** Replication SYNC is not supported in this role.
- **Cause:** This role does not support SYNC.
- **Action:** Check the role of the replication.

**`ERR-61123`** · `0x611230e5` · `rpERR_ABORT_RPC_ALREADY_OFFLINE_SET` · [Back to contents](#contents)

- **Description:** Offline option already set.
- **Cause:** The replication offline option was already set.
- **Action:** Check the replication options.

**`ERR-61124`** · `0x611240e6` · `rpERR_ABORT_RPC_ALREADY_OFFLINE_UNSET` · [Back to contents](#contents)

- **Description:** Offline option already unset.
- **Cause:** The replication offline option was already unset.
- **Action:** Check the replication options.

**`ERR-61126`** · `0x611260e8` · `rpERR_ABORT_RPD_REPL_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Replication not found.
- **Cause:** The specified replication has not been created yet.
- **Action:** Create the replication first. - Verify that the replication name is valid.

**`ERR-61127`** · `0x611270e9` · `rpERR_ABORT_RPD_INTERNAL_ARG` · [Back to contents](#contents)

- **Description:** Internal server error in meta module (&lt;0%s&gt;).
- **Cause:** Failed to execute DML on replication metadata due to a database error.
- **Action:** Check the server logs and contact DBVM support.

**`ERR-61128`** · `0x611280ea` · `rpERR_ABORT_RPD_TOO_MANY_REPLICATION_OLD_ITEMS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many old item metas for replication. (&lt;0%s&gt;).
- **Cause:** A larger number of rows than those existing were returned from SYS_REPL_OLD_ITEMS_. This is an internal server error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61129`** · `0x611290eb` · `rpERR_ABORT_RPD_NOT_ENOUGH_REPLICATION_OLD_ITEMS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few old item metas for replication. (&lt;0%s&gt;).
- **Cause:** A smaller number of rows than those existing were returned from SYS_REPL_OLD_ITEMS_. This is an internal server error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6112A`** · `0x6112a0ec` · `rpERR_ABORT_RPD_NOT_EXIST_REPL_OFFLINE_DIR_PATH` · [Back to contents](#contents)

- **Description:** Replication offline log dir not found.
- **Cause:** No replication offline log directory path was found.
- **Action:** Check the meta tables.

**`ERR-6112B`** · `0x6112b0ed` · `rpERR_ABORT_RPD_TOO_MANY_REPLICATION_OFFLINE_DIR_PATH` · [Back to contents](#contents)

- **Description:** Internal server error. Too many offline log dir paths for replication.
- **Cause:** Too many directories were specified for offline replication.
- **Action:** Specify only one directory.

**`ERR-6112C`** · `0x6112c0ee` · `rpERR_ABORT_RPD_NOT_ENOUGH_REPLICATION_OFFLINE_DIR_PATH` · [Back to contents](#contents)

- **Description:** Internal server error. Too few offline log dir paths for replication.
- **Cause:** A directory has not been specified for offline replication.
- **Action:** Specify a directory.

**`ERR-6112D`** · `0x6112d0ef` · `rpERR_ABORT_RPD_MAX_REPLICATION` · [Back to contents](#contents)

- **Description:** Internal server error.
- **Cause:** This is an internal error related to metadata of the replication object.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6112E`** · `0x6112e0f0` · `rpERR_ABORT_RPD_TOO_MANY_REPLICATION_HOSTS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many hosts for replication.
- **Cause:** This is an internal error related to metadata of replication hosts.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6112F`** · `0x6112f0f1` · `rpERR_ABORT_RPD_NOT_ENOUGH_REPLICATION_HOSTS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few hosts for replication.
- **Cause:** This is an internal error related to metadata of replication hosts.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61130`** · `0x611300f2` · `rpERR_ABORT_RPD_TOO_MANY_REPLICATION_ITEMS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many tables for replication.
- **Cause:** This is an internal error related to SYS_REPL_ITEMS_.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61131`** · `0x611310f3` · `rpERR_ABORT_RPD_NOT_ENOUGH_REPLICATION_ITEMS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few tables for replication.
- **Cause:** This is an internal error related to SYS_REPL_ITEMS_.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61132`** · `0x611320f4` · `rpERR_ABORT_RPD_MAXIMUM_OBJECT_NUMBER_EXCEED` · [Back to contents](#contents)

- **Description:** The number of elements &lt;0%s&gt; exceeds the maximum limit (&lt;1%ld&gt;).
- **Cause:** The specified number of elements exceeds the maximum limit.
- **Action:** Reduce the specified number of elements.

**`ERR-61133`** · `0x611330f5` · `rpERR_ABORT_RPD_TOO_MANY_REPLICATION_OLD_COLUMNS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many old column metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;).
- **Cause:** This is an internal error related to SYS_REPL_ITEMS_.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61134`** · `0x611340f6` · `rpERR_ABORT_RPD_NOT_ENOUGH_REPLICATION_OLD_COLUMNS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few old column metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;).
- **Cause:** This is an internal error related to SYS_REPL_ITEMS_.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61135`** · `0x611350f7` · `rpERR_ABORT_RPD_TOO_MANY_REPLICATION_OLD_INDICES` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many old index metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;).
- **Cause:** This is an internal error related to SYS_REPL_ITEMS_.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61136`** · `0x611360f8` · `rpERR_ABORT_RPD_NOT_ENOUGH_REPLICATION_OLD_INDICES` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few old index metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;).
- **Cause:** This is an internal error related to SYS_REPL_ITEMS_.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61137`** · `0x611370f9` · `rpERR_ABORT_RPD_TOO_MANY_REPLICATION_OLD_INDEX_COLS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too many old index column metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;, &lt;2%u&gt;).
- **Cause:** This is an internal error related to SYS_REPL_ITEMS_.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61138`** · `0x611380fa` · `rpERR_ABORT_RPD_NOT_ENOUGH_REPLICATION_OLD_INDEX_COLS` · [Back to contents](#contents)

- **Description:** Internal server error. There are too few old index column metas for replication. (&lt;0%s&gt;, &lt;1%lu&gt;, &lt;2%u&gt;).
- **Cause:** This is an internal error related to SYS_REPL_ITEMS_.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61139`** · `0x611390fb` · `rpERR_ABORT_RPD_ALREADY_SUPPORT_RECOVERY` · [Back to contents](#contents)

- **Description:** The table recovery is already supported by another replication &lt;0%s&gt;.
- **Cause:** The recovery of this table is already supported by an existing replication.
- **Action:** Check the replication item.

**`ERR-6113A`** · `0x6113a0fc` · `rpERR_ABORT_NOT_EXIST_SYNC_TABLE` · [Back to contents](#contents)

- **Description:** A table to be synchronized does not exist.
- **Cause:** The table is not a replication target object.
- **Action:** Check whether the table is a replication target object.

**`ERR-6113B`** · `0x6113b0fd` · `rpERR_ABORT_SEND_SYNC_TABLES` · [Back to contents](#contents)

- **Description:** Failed to send information about a table to synchronize.
- **Cause:** A network error has occurred.
- **Action:** Check the network status and ensure that all systems are connected to the network.

**`ERR-6113C`** · `0x6113c0fe` · `rpERR_ABORT_INVALID_SYNC_TABLE_NUMBER` · [Back to contents](#contents)

- **Description:** The number of tables to be synchronized is invalid.
- **Cause:** The number of tables to be synchronized is invalid.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6113D`** · `0x6113d0ff` · `rpERR_ABORT_REBUILD_INDEX` · [Back to contents](#contents)

- **Description:** Failed to rebuild indexes after synchronization operation.
- **Cause:** The table may be locked, or meta information may be corrupted.
- **Action:** Wait for the lock to be released and then try again.

**`ERR-6113E`** · `0x6113e100` · `rpERR_ABORT_RP_SYNC` · [Back to contents](#contents)

- **Description:** Synchronization failed. Indexes on the remote server may have been inconsistent.
- **Cause:** Check the log files on the remote server to determine the cause of failure.
- **Action:** Identify and rectify the cause of synchronization failure. - Additionally, check whether indexes on the remote server have been inconsistent, and rebuild the indexes if necessary.

**`ERR-6113F`** · `0x6113f101` · `rpERR_ABORT_SEND_SYNC_START` · [Back to contents](#contents)

- **Description:** Failed to send signal starting replication synchronization.
- **Cause:** A network error has most likely occurred.
- **Action:** Check the network status and ensure that all systems are connected to the network.

**`ERR-61140`** · `0x61140102` · `rpERR_ABORT_LOCK_TABLE` · [Back to contents](#contents)

- **Description:** Failed to lock table for replication synchronization.
- **Cause:** A lock conflict occurred.
- **Action:** Wait for the lock to be released or manually release the lock.

**`ERR-61141`** · `0x61141103` · `rpERR_ABORT_SEND_SYNC_TABLES_NUMBER` · [Back to contents](#contents)

- **Description:** Failed to send information about the number of tables to synchronize.
- **Cause:** A network error has most likely occurred.
- **Action:** Check the network status and ensure that all systems are connected to the network.

**`ERR-61142`** · `0x61142104` · `rpERR_ABORT_ALLOC_CM_BLOCK` · [Back to contents](#contents)

- **Description:** [Network] Allocate communication block failed.
- **Cause:** Failed to allocate network resources.
- **Action:** Check the state of system resources. If they are insufficient, take appropriate action.

**`ERR-61143`** · `0x61143105` · `rpERR_ABORT_FREE_CM_BLOCK` · [Back to contents](#contents)

- **Description:** [Network] Free communication block failed.
- **Cause:** Failed to free network memory resources.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61144`** · `0x61144106` · `rpERR_ABORT_LOB_TRIM` · [Back to contents](#contents)

- **Description:** [SmExec] A failure occurred while trimming LOB type data.
- **Cause:** Failed to trim LOB data.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61145`** · `0x61145107` · `rpERR_ABORT_RPC_CANNOT_REPLICATE_TABLE_WITH_COMPRESSED_COLUMN` · [Back to contents](#contents)

- **Description:** Replication is not allowed on tables that have compressed column.
- **Cause:** A table with a compressed column cannot be replicated.
- **Action:** Verify that the table to be replicated does not have any compressed columns.

**`ERR-61146`** · `0x61146108` · `rpERR_ABORT_INVALID_PACKET_TYPE` · [Back to contents](#contents)

- **Description:** Invalid communication packet type.
- **Cause:** An invalid communication packet type has been detected.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61147`** · `0x61147109` · `rpERR_ABORT_CHECK_NAME_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Check constraint name of the replicated table does not exist. [&lt;0%s&gt;(Name: &lt;1%s&gt;)].
- **Cause:** The check constraint name of the replicated table does not match.
- **Action:** Check the check constraint name.

**`ERR-61148`** · `0x6114810a` · `rpERR_ABORT_CHECK_CONDITION_MISMATCH` · [Back to contents](#contents)

- **Description:** Check constraint condition string of the replicated table mismatch. [&lt;0%s&gt;(Condition String: &lt;1%s&gt;):&lt;2%s&gt;(Condition String: &lt;3%s&gt;)].
- **Cause:** The check constraint condition string for both tables does not match.
- **Action:** Check the condition string in check constraint.

**`ERR-61149`** · `0x6114910b` · `rpERR_ABORT_CHECK_COLUMN_NOT_REPL` · [Back to contents](#contents)

- **Description:** Check constraint is composed of replication column and non-replication column. [&lt;0%s&gt;(&lt;1%s&gt;)].
- **Cause:** The check constraint column composition does not match.
- **Action:** Check the column in check constraint.

**`ERR-6114A`** · `0x6114a10c` · `rpERR_ABORT_FUNC_BASED_INDEX_EXPRESSION_MISMATCH` · [Back to contents](#contents)

- **Description:** Function-based index expression string of the replicated table mismatch. [&lt;0%s&gt;(Name:&lt;1%s&gt;, Expression String:&lt;2%s&gt;:&lt;3%s&gt;(Name:&lt;4%s&gt;, Expression String:&lt;5%s&gt;)].
- **Cause:** The function-based index expression string is not the same as the corresponding table.
- **Action:** Check the expression string in the function-based index.

**`ERR-6114B`** · `0x6114b10d` · `rpERR_ABORT_FUNC_BASED_INDEX_COUNT_MISMATCH` · [Back to contents](#contents)

- **Description:** Function-based index count of the replicated table does not equal. [&lt;0%s&gt;:&lt;1%s&gt;].
- **Cause:** The function-based index count of the replicated table does not match.
- **Action:** Check the function-based index.

**`ERR-6114C`** · `0x6114c10e` · `rpERR_ABORT_COLUMN_HIDDEN_MISMATCH` · [Back to contents](#contents)

- **Description:** Hidden columns mismatch.[&lt;0%s&gt;.&lt;1%s&gt;(&lt;2%u&gt;):&lt;3%s&gt;.&lt;4%s&gt;(&lt;5%u&gt;)].
- **Cause:** The hidden column names and the regular column names are identical for the replication target tables.
- **Action:** Check whether the hidden column names and the regular column names are identical.

**`ERR-6114D`** · `0x6114d10f` · `rpERR_ABORT_FUNC_BASED_INDEX_COLUMN_NOT_REPL` · [Back to contents](#contents)

- **Description:** Function-based index is composed of replication column and non-replication column [&lt;%0s&gt;(&lt;%1s&gt;)].
- **Cause:** The function based index is composed of a replicated column and a non-replicated column.
- **Action:** Check the composition of the function based index.

**`ERR-6114E`** · `0x6114e110` · `rpERR_ABORT_COMPATIBILITY_BETWEEN_TABLE_AND_PARTITION` · [Back to contents](#contents)

- **Description:** The replication units mismatch: &lt;0%s&gt;.
- **Cause:** The replication unit (table or partition) to be dropped or synced is not the same as the existing replication unit.
- **Action:** Check whether the specified replication unit exists in the partition_unit column of the SYS_REPL_IMTES_ meta table.

**`ERR-6114F`** · `0x6114f111` · `rpERR_ABORT_RPC_NOT_EXISTS_PARTITION` · [Back to contents](#contents)

- **Description:** Partition not found : &lt;0%s&gt;.
- **Cause:** The name of the specified partition was not found in the specified table.
- **Action:** Verify that the partition exists in the database. - Verify that there are no typos in the partition name.

**`ERR-61150`** · `0x61150112` · `rpERR_ABORT_RPC_EXISTS_OFFLINE_OPTION_COMPRESSED_COLUMN` · [Back to contents](#contents)

- **Description:** Offline replication cannot be performed on a compressed table. [&lt;0%s&gt;.&lt;1%s&gt;].
- **Cause:** Offline replication cannot be performed on a compressed table.
- **Action:** Check whether the specified table is compressed or not.

**`ERR-61151`** · `0x61151113` · `rpERR_ABORT_RPC_NOT_SUPPORT_OFFLINE_REPLICATE_TABLE_WITH_COMPRESSED_COLUMN` · [Back to contents](#contents)

- **Description:** Compressed tables do not support offline replication.
- **Cause:** Compressed tables do not support offline replication.
- **Action:** Check whether the specified table is compressed or not.

**`ERR-61152`** · `0x61152114` · `rpERR_ABORT_RP_SYNC_WITH_INDEX_CAUTION` · [Back to contents](#contents)

- **Description:** Replication synchronization failed. Check whether the index on the remote server is consistent.
- **Cause:** Check logs on the local and remote servers for the cause of failure.
- **Action:** Check whether the index on the remote server is inconsistent and rebuild it, if necessary.

**`ERR-61153`** · `0x61153115` · `rpERR_ABORT_RP_SYNC_WITHOUT_INDEX_CAUTION` · [Back to contents](#contents)

- **Description:** Replication synchronization failed.
- **Cause:** Check logs on the local and remote servers for the cause of failure.
- **Action:** Check the cause for synchronization failure and fix it.

**`ERR-61154`** · `0x61154116` · `rpERR_ABORT_INSERT_GLOBAL_INDEX_TABLE` · [Back to contents](#contents)

- **Description:** Failed to insert the record to the global index table.
- **Cause:** Inserting data into a partition and a global index failed while duplicating a partition with a global index.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61155`** · `0x61155117` · `rpERR_ABORT_UPDATE_GLOBAL_INDEX_TABLE` · [Back to contents](#contents)

- **Description:** Failed to update the record to the global index table.
- **Cause:** Updating data on a partition and a global index failed while duplicating a partition with a global index.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61156`** · `0x61156118` · `rpERR_ABORT_DELETE_GLOBAL_INDEX_TABLE` · [Back to contents](#contents)

- **Description:** Failed to delete the record from the global index table.
- **Cause:** Deleting data from a partition and a global index failed while duplicating a partition with a global index.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61157`** · `0x61157119` · `rpERR_ABORT_RPD_OVERFLOW_COUNT_REPL_OFFLINE_DIR_PATH` · [Back to contents](#contents)

- **Description:** Exceeds the maximum number of log directory paths allowed to be specified.
- **Cause:** Only one log directory path can be specified with the replication offline option.
- **Action:** Check the log directory path of the Active server.

**`ERR-61158`** · `0x6115811a` · `rpERR_ABORT_DATA_STILL_REMAIN_IN_BUFFER` · [Back to contents](#contents)

- **Description:** If receive buffer has been processed, no data should remain in the receive buffer.
- **Cause:** Already processed data remains in the replication receive buffer.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61159`** · `0x6115911b` · `rpERR_ABORT_REPLICATION_MODE_MISMATCH` · [Back to contents](#contents)

- **Description:** The replication mode does not match. [&lt;0%u&gt;:&lt;1%u&gt;].
- **Cause:** The mode of the replicated table mismatch.
- **Action:** Please check the mode of the replicated table.

**`ERR-6115A`** · `0x6115a11c` · `rpERR_ABORT_PARTITION_CONDITION_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition condition of the replicated table does not match. [&lt;0%s&gt;:&lt;1%s&gt;].
- **Cause:** The partition condition of the replicated table mismatch.
- **Action:** Please check the partition condition of the replicated table.

**`ERR-6115B`** · `0x6115b11d` · `rpERR_ABORT_NOT_SUPPORT_FEATURE_WITH_V6_PROTOCOL` · [Back to contents](#contents)

- **Description:** This feature is not supported with __REPLICATION_USE_V6_PROTOCOL property. (&lt;0%s&gt;).
- **Cause:** When using A5 protocol, this feature is not surpported.
- **Action:** Check the __REPLICATION_USE_V6_PROTOCOL property or table schemes.

**`ERR-6115C`** · `0x6115c11e` · `rpERR_ABORT_RPC_NOT_SUPPORT_REPL_GAPLESS_AND_EAGER` · [Back to contents](#contents)

- **Description:** The gap control option is not supported with eager mode.
- **Cause:** Simultaneous use of eager mode and the gap control option is not supported.
- **Action:** Change the option or mode of the replication.

**`ERR-6115D`** · `0x6115d11f` · `rpERR_ABORT_RPC_ALREADY_GAPLESS_SET` · [Back to contents](#contents)

- **Description:** The gapless option already set.
- **Cause:** The replication gapless option has already been set.
- **Action:** Check the replication options.

**`ERR-6115E`** · `0x6115e120` · `rpERR_ABORT_RPC_ALREADY_GAPLESS_UNSET` · [Back to contents](#contents)

- **Description:** The gapless option was already unset.
- **Cause:** The replication gapless option was already unset.
- **Action:** Check the replication options.

**`ERR-6115F`** · `0x6115f121` · `rpERR_ABORT_RPC_NOT_SUPPORT_REPL_PARALLEL_OPTION_AND_EAGER` · [Back to contents](#contents)

- **Description:** The parallel option is not supported with eager mode.
- **Cause:** Simultaneous use of eager mode and the parallel option is not supported.
- **Action:** Change the option or mode of the replication.

**`ERR-61160`** · `0x61160122` · `rpERR_ABORT_RPC_NOT_PROPER_VALUE_FOR_PARALLEL_COUNT` · [Back to contents](#contents)

- **Description:** Invalid the parallel count  value. Valid value range = 0 ~ 512.
- **Cause:** The value of parallel count is invalid.
- **Action:** Spcify the value of parallel count whthin valid range.

**`ERR-61161`** · `0x61161123` · `rpERR_ABORT_RPC_ALREADY_PARALLEL_SET` · [Back to contents](#contents)

- **Description:** The parallel option already set.
- **Cause:** The replication parallel option has already been set.
- **Action:** Check the replication options.

**`ERR-61162`** · `0x61162124` · `rpERR_ABORT_RPC_ALREADY_PARALLEL_UNSET` · [Back to contents](#contents)

- **Description:** The parallel option was already unset.
- **Cause:** The replication parallel option was already unset.
- **Action:** Check the replication options.

**`ERR-61163`** · `0x61163125` · `rpERR_ABORT_RPC_ALREADY_GROUPING_SET` · [Back to contents](#contents)

- **Description:** The grouping option already set.
- **Cause:** The grouping option has already been set.
- **Action:** Check the replication options.

**`ERR-61164`** · `0x61164126` · `rpERR_ABORT_RPC_ALREADY_GROUPING_UNSET` · [Back to contents](#contents)

- **Description:** The grouping option was already unset.
- **Cause:** The grouping option was already unset.
- **Action:** Check the replication options.

**`ERR-61165`** · `0x61165127` · `rpERR_ABORT_RPC_NOT_SUPPORT_REPL_GROUPING_AND_EAGER` · [Back to contents](#contents)

- **Description:** The grouping option is not supported with eager mode.
- **Cause:** Simultaneous use of eager mode and the grouping option is not supported.
- **Action:** Change the option or mode of the replication.

**`ERR-61166`** · `0x61166128` · `rpERR_ABORT_AHEAD_ANALYZER_TIMED_WAIT_ERROR` · [Back to contents](#contents)

- **Description:** Internal server error. ( system call ( timedwait ) got error ).
- **Cause:** cond_timedwait() returned false while the Ahead Analyzer for grouping transaction was waiting after finishing the analysis in the replication with the grouping option enabled.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61168`** · `0x6116812a` · `rpERR_ABORT_TRANSACTION_NOT_ACTIVE` · [Back to contents](#contents)

- **Description:** Transaction is not active.
- **Cause:** A transaction is not active.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61169`** · `0x6116912b` · `rpERR_ABORT_SOCKET_OPEN_ERROR` · [Back to contents](#contents)

- **Description:** Socket Can not be openned.
- **Cause:** An error occurred while opening the socket.
- **Action:** Please check system resources.

**`ERR-6116A`** · `0x6116a12c` · `rpERR_ABORT_SOCKET_SET_BLOCK_MODE` · [Back to contents](#contents)

- **Description:** Socket can not be set as block mode.
- **Cause:** An error occurred while setting a block mode to socket.
- **Action:** Please check network status.

**`ERR-6116B`** · `0x6116b12d` · `rpERR_ABORT_SOCKET_GET_OPTION` · [Back to contents](#contents)

- **Description:** Socket can not be gotten option value.
- **Cause:** An error occurred while getting socket option.
- **Action:** Please check system resource (file descriptor) or network resources.

**`ERR-6116C`** · `0x6116c12e` · `rpERR_ABORT_POLL_REMOVE_SOCK` · [Back to contents](#contents)

- **Description:** Socket can not be removed from the poll.
- **Cause:** An error occurred while removing socket from the poll.
- **Action:** Please check system (file descriptor) or network resources.

**`ERR-6116D`** · `0x6116d12f` · `rpERR_ABORT_POLL_DISPATCH_TIMEOUT` · [Back to contents](#contents)

- **Description:** There is no network event in time.
- **Cause:** There is no network I/O in time.
- **Action:** Please check network interface controller.

**`ERR-6116E`** · `0x6116e130` · `rpERR_ABORT_POLL_DISPATCH_ERROR` · [Back to contents](#contents)

- **Description:** Fail to invoke the dispatcher system function.
- **Cause:** This is a system call error.
- **Action:** Please check system resources (file descriptor or memory).

**`ERR-6116F`** · `0x6116f131` · `rpERR_ABORT_POLL_CREATE_ERROR` · [Back to contents](#contents)

- **Description:** Dispatcher can not be created.
- **Cause:** An error occurred while creating dispatcher was being created.
- **Action:** Please check system resources (file descriptor or memory).

**`ERR-61170`** · `0x61170132` · `rpERR_ABORT_SOCK_GET_ADDR_INFO_ERROR` · [Back to contents](#contents)

- **Description:** Fail to invoke getAddrInfo system function. (IP = &lt;0%s&gt;, PORT = &lt;1%d&gt;).
- **Cause:** IP address and port number are wrong, or There is not enough memory.
- **Action:** Please check IP address and port Number, or system resources(memory).

**`ERR-61171`** · `0x61171133` · `rpERR_ABORT_REPLICATION_HAS_RECOVERY_OPTION_IN_SPLIT_PARTITION` · [Back to contents](#contents)

- **Description:** Replication option is set to recovery.(Replcation Name:&lt;0%s&gt;, User:&lt;1%s&gt;, Table:&lt;2%s&gt;, Partition:&lt;3%s&gt;).
- **Cause:** The partition split cannot be performed in recovery option.
- **Action:** Check the replication options.

**`ERR-61172`** · `0x61172134` · `rpERR_ABORT_REPLICATION_HAS_RECOVERY_OPTION_IN_MERGE_PARTITION` · [Back to contents](#contents)

- **Description:** Replication option is set to recovery.(Replcation Name:&lt;0%s&gt;, User:&lt;1%s&gt;, Table:&lt;2%s&gt;, Partition:&lt;3%s&gt;, Partition:&lt;4%s&gt;).
- **Cause:** The partition merge cannot be performed in recovery option.
- **Action:** Check the replication options.

**`ERR-61173`** · `0x61173135` · `rpERR_ABORT_TABLE_PARTITIONS_ARE_NOT_SAME_REPLICATION` · [Back to contents](#contents)

- **Description:** Replicated partitions are not included same replication.(User:&lt;0%s&gt;, Table:&lt;1%s&gt;, Partition:&lt;2%s&gt;, Partition:&lt;3%s&gt;).
- **Cause:** The partition merge cannot be performed in other replicated partition.
- **Action:** Check the partition name of the replicated table.

**`ERR-61174`** · `0x61174136` · `rpERR_ABORT_PARTITION_NAME_DIFF` · [Back to contents](#contents)

- **Description:** The partition name of local table must be same with remote one.( Replication name: &lt;0%s&gt; Local (User:&lt;1%s&gt;, Table:&lt;2%s&gt;, Partition:&lt;3%s&gt;), Remote (User:&lt;4%s&gt;, Table:&lt;5%s&gt;, Partition:&lt;6%s&gt;) ).
- **Cause:** The partition name of local table is not same with remote one.
- **Action:** Modify the partition name of local table.

**`ERR-61175`** · `0x61175137` · `rpERR_ABORT_TABLE_NAME_DIFF` · [Back to contents](#contents)

- **Description:** The name of local table must be same with remote one.(Replication name: &lt;0%s&gt; Local (User:&lt;1%s&gt;, Table:&lt;2%s&gt;, Partition:&lt;3%s&gt;), Remote (User:&lt;4%s&gt;, Table:&lt;5%s&gt;, Partition:&lt;6%s&gt;) ).
- **Cause:** The name of local table must be same with remote one.
- **Action:** Verify that the name of local table is same with remote table.

**`ERR-61176`** · `0x61176138` · `rpERR_ABORT_REPLICATION_HAS_RECOVERY_OPTION_IN_DROP_PARTITION` · [Back to contents](#contents)

- **Description:** Replication option is set to recovery.(Replcation Name:&lt;0%s&gt;, User:&lt;1%s&gt;, Table:&lt;2%s&gt;, Partition:&lt;3%s&gt;).
- **Cause:** Cannot perform a DDL(DROP PARTITION) in recovery option.
- **Action:** Remove the recovery option.

**`ERR-61177`** · `0x61177139` · `rpERR_ABORT_POLL_ADD_SOCK` · [Back to contents](#contents)

- **Description:** A Socket cannot be added to the poll.
- **Cause:** An error occurred while adding a socket to the poll.
- **Action:** Check the system or network resources; in particular, verify the file descriptor.

**`ERR-61178`** · `0x6117813a` · `rpERR_ABORT_RPC_NOT_PROPER_VALUE` · [Back to contents](#contents)

- **Description:** Invalid &lt;0%s&gt; value : &lt;1%s&gt;. Valid value range = &lt;2%lu&gt; ~ &lt;3%lu&gt; &lt;4%s&gt;.
- **Cause:** The value is out of range.
- **Action:** Spcify the value whthin valid range.

**`ERR-6117B`** · `0x6117b13b` · `rpERR_ABORT_RPC_NOT_SUPPORT_REPL_LOCAL_AND_EAGER` · [Back to contents](#contents)

- **Description:** It is unable to use eager mode when local replication option used.
- **Cause:** Eager mode does not support local replication option.
- **Action:** Change replication mode or remove LOCAL option.

**`ERR-6117C`** · `0x6117c13c` · `rpERR_ABORT_SELF_REPLICATION_TABLE` · [Back to contents](#contents)

- **Description:** Self-replication has been detected due to duplicate table name. [&lt;0%s&gt;.&lt;1%s&gt;.&lt;2%s&gt;:&lt;3%s&gt;.&lt;4%s&gt;.&lt;5%s&gt;].
- **Cause:** The same name is used in the source and target tables.
- **Action:** Set a different name for the source and target tables.

**`ERR-6117D`** · `0x6117d13d` · `rpERR_ABORT_SELF_REPLICATION_NAME` · [Back to contents](#contents)

- **Description:** Self-replication has been detected due to duplicate replication name. [&lt;0%s&gt;].
- **Cause:** Same replication name used for itself and peer replicaiton.
- **Action:** Use different peer replication name from its replication name.

**`ERR-6117E`** · `0x6117e13e` · `rpERR_ABORT_RP_NOT_SUPPORT_CONVERT_APPLY_DATA_TYPE` · [Back to contents](#contents)

- **Description:** The table(&lt;0%s&gt;.&lt;1%s&gt;:&lt;2%s&gt;.&lt;3%s&gt;) containing &lt;4%s&gt; does not support sql apply feature.
- **Cause:** The table containing specific data type does not support sql apply feature.
- **Action:** Please drop specific data type from the table.

**`ERR-6117F`** · `0x6117f13f` · `rpERR_ABORT_REPLICATION_DDL_ENABLE_LEVEL` · [Back to contents](#contents)

- **Description:** Cannot execute this DDL on a replicated table when the system property REPLICATION_DDL_ENABLE_LEVEL is &lt;0%u&gt;.
- **Cause:** System property REPLICATION_DDL_ENABLE_LEVEL is not appropriate for this DDL.
- **Action:** Check the system property REPLICATION_DDL_ENABLE_LEVEL.

**`ERR-61180`** · `0x61180140` · `rpERR_ABORT_RPC_DDL_NOT_SUPPORTED_REPLICATED_TABLE` · [Back to contents](#contents)

- **Description:** This DDL is not supported on replicated table.(Cause : &lt;0%s&gt;).
- **Cause:** This DDL is not supported on replicated table.
- **Action:** Identify the cause and take appropriate action.

**`ERR-61181`** · `0x61181141` · `rpERR_ABORT_RP_ALREADY_DDL_SYNC` · [Back to contents](#contents)

- **Description:** Can not perform a DDL synchronization because it is currently in progress (Replication name : &lt;0%s&gt;).
- **Cause:** Can not perform a DDL synchronization because it is currently in progress.
- **Action:** Retry after finishing the DDL synchronization.

**`ERR-61182`** · `0x61182142` · `rpERR_ABORT_RP_DDL_SYNC_NOT_SUPPORT_EAGER` · [Back to contents](#contents)

- **Description:** Can not execute a DDL synchronization on a table using eager mode replication.
- **Cause:** Can not execute a DDL synchronization for a table using eager mode replication.
- **Action:** Change the replication mode in eager mode replication or remove the table in eager mode replication.

**`ERR-61183`** · `0x61183143` · `rpERR_ABORT_RP_DDL_SYNC_NOT_SUPPORT_GLOBAL_NON_PARTITION_INDEX` · [Back to contents](#contents)

- **Description:** A DDL synchronization is not support on a table with global non-partitioned index.
- **Cause:** A DDL synchronization is not support on a table with global non-partitioned index.
- **Action:** Verify that the table with a global non-paritited index.

**`ERR-61184`** · `0x61184144` · `rpERR_ABORT_RP_DDL_SYNC_DISABLE` · [Back to contents](#contents)

- **Description:** Can not perform the DDL synchronization when the value of the REPLICATION_DDL_SYNC property is 0.
- **Cause:** Can not perform the DDL synchronization when the value of the REPLICATION_DDL_SYNC property is 0.
- **Action:** Verify and change the value of the REPLICATION_DDL_SYNC property is 1.

**`ERR-61185`** · `0x61185145` · `rpERR_ABORT_RP_DDL_SYNC_ERROR_AFTER_COMMIT_MSG` · [Back to contents](#contents)

- **Description:** A DDL synchronization is failed after sending commit message. The table schema of the remote server may have been inconsistent.
- **Cause:** A DDL synchronization is failed after sending commit message.
- **Action:** Verify that the replication actually commits.

**`ERR-61186`** · `0x61186146` · `rpERR_ABORT_RP_DDL_SYNC_RECEIVE_ERROR` · [Back to contents](#contents)

- **Description:** A DDL synchronization receives the error message from the remote server (&lt;0%s&gt;).
- **Cause:** Receive the error message from the remote server.
- **Action:** Perform a DDL synchronization after troubleshooting the remote server.

**`ERR-61187`** · `0x61187147` · `rpERR_ABORT_RP_SENDER_NOT_RUNNING` · [Back to contents](#contents)

- **Description:** The sender of replication &lt;0%s&gt; is not running.
- **Cause:** The sender of replication is not running.
- **Action:** Restart replication or wait for the replication sender to run.

**`ERR-61188`** · `0x61188148` · `rpERR_ABORT_RP_DDL_SYNC_SQL_LENGTH_ERROR` · [Back to contents](#contents)

- **Description:** The length of the SQL query exceeds the maximum limit (&lt;0%u&gt;).
- **Cause:** The length of the SQL query exceeds the maximum limit.
- **Action:** Refer to the Replication Manaual for the maximum possible length allowed for the DDL synchronization query.

**`ERR-61189`** · `0x61189149` · `rpERR_ABORT_PARENT_AND_CHILD_CONNECT_DIFFERENT` · [Back to contents](#contents)

- **Description:** Failed to connected by the parallel senders. The parallel senders get different IP address from DNS server.
- **Cause:** The parallel senders must be connected by the same IP.
- **Action:** Verify the DNS server or restart the replication sender. (When you restart the replication, the parallel senders have been connected by the same IP.).

**`ERR-6118A`** · `0x6118a14a` · `rpERR_ABORT_RPC_ROLE_NOT_SUPPORT_IB` · [Back to contents](#contents)

- **Description:** InfiniBand(IB) can not be used with 'FOR ANALYSIS' syntax.
- **Cause:** InfiniBand(IB) can not be used with 'FOR ANALYSIS' syntax.
- **Action:** Check the role of the replication. Do not use the InfiniBand(IB).

**`ERR-6118B`** · `0x6118b14b` · `rpERR_ABORT_RPC_NOT_DEFAULT_SRID` · [Back to contents](#contents)

- **Description:** Only the default SRID can be replicated.
- **Cause:** The SRID of the geometry column is not the default.
- **Action:** Check the SRID of the geometry column.

**`ERR-6118C`** · `0x6118c14c` · `rpERR_ABORT_RP_DDL_SYNC_WITH_PROPAGATION` · [Back to contents](#contents)

- **Description:** The propagation option(FOR PROPAGABLE LOGGING/ FOR PROPAGATION) does not support DDL synchronization.
- **Cause:** The propagation option(FOR PROPAGABLE LOGGING/ FOR PROPAGATION) does not support DDL synchronization.
- **Action:** Remove the propagation option.

**`ERR-6118D`** · `0x6118d14d` · `rpERR_ABORT_HBT_DETECT_PEER_SERVER_ERROR` · [Back to contents](#contents)

- **Description:** The HeartBeat thread(HBT) detects peer server or network error.
- **Cause:** 1. Peer server is not running. - 2. Network is not working.
- **Action:** 1. Confirm peer server is running. - 2. Ensure that network is working normally.

**`ERR-6118E`** · `0x6118e14e` · `rpERR_ABORT_SEND_TIMEOUT_EXCEED` · [Back to contents](#contents)

- **Description:** Timeout exceed while the replication Sender and Receiver were communicating.
- **Cause:** A timeout occurred while the replication Sender and Receiver were communicating.
- **Action:** Set a larger value for the REPLICATION_SENDER_SEND_TIMEOUT property. - Check the peer server or network connection.

**`ERR-6118F`** · `0x6118f14f` · `rpERR_ABORT_FAULT_TOLERATED` · [Back to contents](#contents)

- **Description:** Failed to work because an internal exception occurred from an OS.[Contact DBVM support].
- **Cause:** An internal exception occurred from an OS.
- **Action:** Check the error number from the trace log for more detailed information. And contact DBVM support.

**`ERR-61190`** · `0x61190150` · `rpERR_ABORT_PARTITION_COUNT_MISMATCH` · [Back to contents](#contents)

- **Description:** The partition count of the replicated table does not match [&lt;0%s&gt;(&lt;1%d&gt;):&lt;2%s&gt;(&lt;3%d&gt;)].
- **Cause:** Replicated table partition count mismatch.
- **Action:** Check the partition count of the replicated table.

**`ERR-61191`** · `0x61191151` · `rpERR_ABORT_SYNC_FAILED_BY_BULK_INSERT` · [Back to contents](#contents)

- **Description:** Replication synchronization failed by replication bulk insert.
- **Cause:** Bulk insert error has been occurred while executing the received record.
- **Action:** Check the altibase_rp.log file.

**`ERR-61192`** · `0x61192152` · `rpERR_ABORT_SRID_MISMATCH` · [Back to contents](#contents)

- **Description:** The geometry SRID of the replicated table's column does not match. [&lt;0%s&gt;(Name:&lt;1%s&gt;, SRID:&lt;2%d&gt;):&lt;3%s&gt;(Name:&lt;4%s&gt;, SRID: &lt;5%d&gt;)].
- **Cause:** Replicated table's column geometry SRID mismatch.
- **Action:** Check the geometry SRID of the replicated table's column.

**`ERR-61193`** · `0x61193153` · `rpERR_ABORT_NOT_SUPPORT_SRID_REMOTE` · [Back to contents](#contents)

- **Description:** The geometry SRID of &lt;0%s&gt; table's column is not supported on the remote server.
- **Cause:** The remote server is a version that does not support geometry SRID.
- **Action:** Check the error number from the trace log for more detailed information. And contact DBVM support.

**`ERR-61194`** · `0x61194154` · `rpERR_ABORT_RPC_NOT_SUPPORT_REPL_CONDITIONAL_START_AND_EAGER` · [Back to contents](#contents)

- **Description:** SYNC CONDITIONAL and START CONDITIONAL clauses are not supported with replication eager mode.
- **Cause:** It's unable to execute the statement, becuase SYNC CONDITIONAL and START CONDITIONAL clauses are not supported with replication eager mode.
- **Action:** Check the replication mode.

**`ERR-61195`** · `0x61195155` · `rpERR_ABORT_DDL_SYNC_WITH_LOCK_UNTIL_NEXT_DDL` · [Back to contents](#contents)

- **Description:** You cannot execute DDL for the replicated table after performing LOCK.. UNTIL NEXT DDL on REPLICATION_DDL_SYNC enable mode.
- **Cause:** You cannot use the property REPLICATION_DDL_SYNC enable and LOCK.. UNTIL NEX DDL statement on the replicated table.
- **Action:** hange the property REPLICATION_DDL_SYNC to 0(disable) or close a transaction.

**`ERR-61196`** · `0x61196156` · `rpERR_ABORT_RPD_TOO_LONG_MUTEX_NAME` · [Back to contents](#contents)

- **Description:** A mutex name is too long. (&lt;0%s&gt;).
- **Cause:** The Internal mutex name is over 64 characters.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-61197`** · `0x61197157` · `rpERR_ABORT_RPD_TOO_LONG_FILE_PATH` · [Back to contents](#contents)

- **Description:** A xlogfile full-path is too long. (&lt;0%s&gt;).
- **Cause:** A xlogfile full-path is over 1024 characters.
- **Action:** Modify XLOGFILE_DIR property to short full-path.

**`ERR-61198`** · `0x61198158` · `rpERR_ABORT_RPD_FAILURE_UNLINK_FILE` · [Back to contents](#contents)

- **Description:** Failed to delete xlogfile. [path=(&lt;0%s&gt;), errcode=&lt;1%d&gt;].
- **Cause:** The system failed to remove a file, because the file is busy.
- **Action:** Terminate unnecessary processes.

**`ERR-61199`** · `0x61199159` · `rpERR_ABORT_RPD_CREATER_THREAD_NOT_ALIVE` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; xlogfile creater thread has beed terminated.
- **Cause:** The xlogfile creater thread has been terminated.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6119A`** · `0x6119a15a` · `rpERR_ABORT_RPD_FLUSHER_THREAD_NOT_ALIVE` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; xlogfile flusher thread has been terminated.
- **Cause:** The xlogfile flusher thread has been terminated.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6119B`** · `0x6119b15b` · `rpERR_ABORT_RPN_UNABLE_READ_CONTEXT` · [Back to contents](#contents)

- **Description:** Invalid read context.
- **Cause:** Internal error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6119C`** · `0x6119c15c` · `rpERR_ABORT_RPX_FAIL_WRITE_XLOG_IN_XLOGFILE` · [Back to contents](#contents)

- **Description:** Failed to write xlog into xlogfile.
- **Cause:** Internal error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-6119D`** · `0x6119d15d` · `rpERR_ABORT_RPC_CONSISTENT_MODE_MUST_HAVE_PARALLEL` · [Back to contents](#contents)

- **Description:** syntax error : PARALLEL APPLIER Option is missing on CREATE CONSISTENT REPLICATION statement.
- **Cause:** Consistent replication should be made with parallel applier option.
- **Action:** Check the syntax of CREATE CONSISTENT REPLICATION statement.

**`ERR-6119E`** · `0x6119e15e` · `rpERR_ABORT_RPC_NOT_COMPATIBLE_ROLE_OPTION_IN_CONSISTENT_MODE` · [Back to contents](#contents)

- **Description:** Unable to use the role option in consistent replication.
- **Cause:** Cannot create consistent replication with role option, except for parallel applier option.
- **Action:** Check the constraint for consistent replication.

**`ERR-6119F`** · `0x6119f15f` · `rpERR_ABORT_RPC_CONSISTENT_DO_NOT_HAVE_ANY_OTHER_OPTIONS` · [Back to contents](#contents)

- **Description:** Unable to use the option in consistent replication.
- **Cause:** Unable to use any option in consistent replication, except for parallel applier option.
- **Action:** Check the constraint for consistent replication.

**`ERR-611A0`** · `0x611a0160` · `rpERR_ABORT_RPC_FLUSH_XLOGFILE_STATEMENT_CAN_ONLY_RUN_IN_CONSISTENT` · [Back to contents](#contents)

- **Description:** ALTER REPLICATION ... FLUSH FROM XLOGFILE statement can be executed only in a consistent mode replication.
- **Cause:** This statement can be executed only in a consistent mode replication.
- **Action:** Check if the replication mode is consistent or not.

**`ERR-611A1`** · `0x611a1161` · `rpERR_ABORT_RPC_FAILED_FLUSH_XLOGFILE` · [Back to contents](#contents)

- **Description:** Failed to flush xlog files.
- **Cause:** Internal error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-611A2`** · `0x611a2162` · `rpERR_ABORT_RPC_CANNOT_FIND_REMOTE_META` · [Back to contents](#contents)

- **Description:** Cannot find the replication remote metadata.
- **Cause:** Xlogfile recovery receiver must have a replication remote metadata.
- **Action:** Check if the replication has started after DBVM server startup. - A replication remote metadata is generated when the replication starts after DBVM server startup.

**`ERR-611A3`** · `0x611a3163` · `rpERR_ABORT_RPC_RECEIVER_IS_WORKING_ON_IT` · [Back to contents](#contents)

- **Description:** Xlogfile recovery cannot run while another receiver is working on synchronization or recovery.
- **Cause:** Another receiver with same replication name is processing on synchronization or recovery.
- **Action:** Check whether another receiver with same replication name is processing on synchronization or recovery.

**`ERR-611A4`** · `0x611a4164` · `rpERR_ABORT_RP_CANNOT_FIND_XLOGFILE` · [Back to contents](#contents)

- **Description:** Unable to find a xlogfile related with the replication name. (&lt;0%s&gt;).
- **Cause:** If the replication has been started once in consistent mode, the xlogfile should exist as "xlogfile_repName_fileno". But the file cannot be found.
- **Action:** Check the replication's name and verify that the xlogfile exists in XLOGFILE_DIR.

**`ERR-611A5`** · `0x611a5165` · `rpERR_ABORT_RPC_NOT_SUPPORT_FAILBACK_THIS_MODE` · [Back to contents](#contents)

- **Description:** Failback is not supported in this replication mode.
- **Cause:** Failback is supported only in the consistent mode.
- **Action:** Verify whether the replication mode is the consistent mode.

**`ERR-611A6`** · `0x611a6166` · `rpERR_ABORT_RPC_NOT_SUPPORT_RETRY_AND_CONSISTENT` · [Back to contents](#contents)

- **Description:** The retry option is not supported when a replication is running in the consistent mode.
- **Cause:** The retry option is not supported in the consistent mode.
- **Action:** Either remove the retry option or change the replication mode.

**`ERR-611A9`** · `0x611a9169` · `rpERR_ABORT_RP_RECEIVER_INITIALIZE_FAIL` · [Back to contents](#contents)

- **Description:** The receiver(%s) has not started, because the replication meta information has been changed.
- **Cause:** The receiver has not started, because the replication meta has been changed.
- **Action:** Restart replication and check the replication metadata.

**`ERR-611AA`** · `0x611aa16a` · `rpERR_ABORT_RP_XLOG_FILE_FAILBACK_MASTER_SENDER_INITIALIZE_FAIL` · [Back to contents](#contents)

- **Description:** Failed to perform a failback, because the replication meta information has been changed.
- **Cause:** Failed to perform a failback, because the replication meta information has been changed.
- **Action:** Retry 'ALTER REPLICATION repl_name FAILBACK'.

**`ERR-611AB`** · `0x611ab16b` · `rpERR_ABORT_RPC_FAILOVER_ONLY_SUPPORT_SHARD_SYSTEM` · [Back to contents](#contents)

- **Description:** Failed to perform a replication failover, because SHARD_ENABLE property is not 1.
- **Cause:** ALTER REPLICATION ... FAILOVER statement can be executed when SHARD_ENABLE property is 1.
- **Action:** Check if SHARD_ENABLE property is 1.

**`ERR-611AC`** · `0x611ac16c` · `rpERR_ABORT_RPC_FAILOVER_ONLY_SUPPORT_CONSISTENT_MODE` · [Back to contents](#contents)

- **Description:** Failed to perform a replication failover, because the replication mode is not a consistent mode.
- **Cause:** ALTER REPLICATION ... FAILOVER statement can be executed only in consistent mode.
- **Action:** Check if the replication mode is the consistent mode.

**`ERR-611AD`** · `0x611ad16d` · `rpERR_ABORT_OFFLINE_OPTION_IS_NOT_SET` · [Back to contents](#contents)

- **Description:** Offline option is not set.
- **Cause:** Replication is created without the offline option.
- **Action:** Check the options of the replication.

**`ERR-611AE`** · `0x611ae16e` · `rpERR_ABORT_OFFLINE_META_ROLE_NOT_SUPPORT` · [Back to contents](#contents)

- **Description:** Offline meta is supported only ANALYSIS.
- **Cause:** This role does not support offline meta.
- **Action:** Check the role of the replication.

**`ERR-611AF`** · `0x611af16f` · `rpERR_ABORT_RPC_ROLE_NOT_SUPPORT_REPL_META_LOGGING` · [Back to contents](#contents)

- **Description:** Meta Logging option is supported only ANALYSIS.
- **Cause:** This role does not support the Meta Logging option.
- **Action:** Check the options or the role of the replication.

**`ERR-611B0`** · `0x611b0170` · `rpERR_ABORT_RP_REMOTE_META_EXIST` · [Back to contents](#contents)

- **Description:** BUILD OFFLINE META is already run.
- **Cause:** Remote meta already exists.
- **Action:** run 'ALTER REPLICATION replication_name RESET OFFLINE META;'.

**`ERR-611B1`** · `0x611b1171` · `rpERR_ABORT_RP_REMOTE_META_FILE_IS_CORRUPTED` · [Back to contents](#contents)

- **Description:** Remote meta file is corrupt. (Meta End SN : &lt;0%ld&gt;, Restart SN : &lt;1%ld&gt;).
- **Cause:** The 'replication_name_META_NEW.bin' file is corrupt. Restart SN is more than Meta End SN of 'replication_name_META_OLD.bin' file.
- **Action:** Run 'ALTER REPLICATION replication_name BUILD OFFLINE META AT SN(sn)' with a value less than Meta End SN.

**`ERR-611B2`** · `0x611b2172` · `rpERR_ABORT_RP_ERR_REMOTE_META_NOT_BUILD_OFFLINE_META` · [Back to contents](#contents)

- **Description:** Remote meta is not from building offline meta.
- **Cause:** Remote meta is not from building offline meta.
- **Action:** Check the role of the replication.

**`ERR-611B3`** · `0x611b3173` · `rpERR_ABORT_ERR_NO_VALID_METAFILE` · [Back to contents](#contents)

- **Description:** There is no valid meta file.
- **Cause:** There is no meta file. Or it's not valid.
- **Action:** 'BUILD OFFLINE META' can't proceed anymore. Contact DBVM support.

**`ERR-611B4`** · `0x611b4174` · `rpERR_ABORT_ERR_NO_VALID_SNFILE` · [Back to contents](#contents)

- **Description:** There is no valid sn file.
- **Cause:** There is no sn file. Or it's not valid.
- **Action:** 'BUILD OFFLINE META' can't proceed anymore. Contact DBVM support.

**`ERR-611B5`** · `0x611b5175` · `rpERR_ABORT_FAIL_TO_CREATE_DIRECTORY` · [Back to contents](#contents)

- **Description:** Failed to create meta directory (Dir Name :&lt;0%s&gt; ).
- **Cause:** The specified directory could not be created.
- **Action:** Check the directory path or permission.

**`ERR-611B6`** · `0x611b6176` · `rpERR_ABORT_RP_OFFLINE_ALA_SENDER_PROCESS_DDL` · [Back to contents](#contents)

- **Description:** Offline ALA Sender read DDL log.
- **Cause:** Offline ALA Sender read DDL log.
- **Action:** After executing DDL on the target DB, Offline Adapter should be executed again.

**`ERR-611B7`** · `0x611b7177` · `rpERR_ABORT_TABLEOID_IN_USE_EXIST` · [Back to contents](#contents)

- **Description:** ADD TABLE operation has failed because TABLE OID of this table is included in replication gap.
- **Cause:** Reused TABLE OID is included in replication gap.
- **Action:** Resolve the replication gap before operating ADD TABLE query.

**`ERR-611B8`** · `0x611b8178` · `rpERR_ABORT_TX_SEGMENT_ENTRY_ALLOC` · [Back to contents](#contents)

- **Description:** [Receiver] Transaction updating disk table data failed due to transaction segment allocation failure.
- **Cause:** Failed to allocate an entry in the transaction segment.
- **Action:** Check the free space in the tablespace and logs, then retry the operation.

**`ERR-62024`** · `0x62024015` · `rpERR_IGNORE_RP_SENDER_HASH_INIT` · [Back to contents](#contents)

- **Description:** [Sender] Failed to initialize the hash table.
- **Cause:** The replication feature of DBVM could not be used. - Replication was not initialized on startup because the port is not set correctly.
- **Action:** Set the port correctly.

**`ERR-6204A`** · `0x6204a02b` · `rpERR_IGNORE_RECEIVER_START` · [Back to contents](#contents)

- **Description:** [Receiver] started ...
- **Cause:** The receiver thread has already been started.
- **Action:** You can safely ignore this message.

**`ERR-6204C`** · `0x6204c02d` · `rpERR_IGNORE_START_SENDER` · [Back to contents](#contents)

- **Description:** [Sender] Replication &lt;0%s&gt; Start... at [&lt;1%ld&gt;].
- **Cause:** The replication started up correctly.
- **Action:** N/A.

**`ERR-62068`** · `0x62068039` · `rpERR_IGNORE_RP_INIT_SOCK` · [Back to contents](#contents)

- **Description:** Unable to initialize a socket.
- **Cause:** Not enough memory. - Unable to connect to a remote server.
- **Action:** Check the remote server availability and the amount of free memory.

**`ERR-62070`** · `0x62070040` · `rpERR_IGNORE_RP_PROTOCOL_DIFF` · [Back to contents](#contents)

- **Description:** Different replication protocols.
- **Cause:** The replication protocol is different from that on the peer server.
- **Action:** Check the replication protocol version, endian, and 32/64 bit.

**`ERR-6209B`** · `0x6209b063` · `rpERR_IGNORE_RP_META_DIFF` · [Back to contents](#contents)

- **Description:** Replication meta is different.
- **Cause:** The replication meta is different from that on the peer server.
- **Action:** Check the DBVM version and the replication protocol version.

**`ERR-620CA`** · `0x620ca08d` · `rpERR_IGNORE_RP_NO_SPACE` · [Back to contents](#contents)

- **Description:** There is not available space for replication log buffer.
- **Cause:** Replication is delayed or replication log buffer size is too small.
- **Action:** Increase REPLICATION_LOG_BUFFER_SIZE and restart the system. - Find and resolve cause of the delay.

**`ERR-620EB`** · `0x620eb0ae` · `rpERR_IGNORE_EXIT_FLAG_SET` · [Back to contents](#contents)

- **Description:** Exit flag is set.
- **Cause:** The exit flag has been set.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-620EE`** · `0x620ee0b0` · `rpERR_IGNORE_NOT_ACITVE_TX` · [Back to contents](#contents)

- **Description:** The transaction does not exist in transaction table of the sender.
- **Cause:** The Sender of the replication is not alone. Another Sender of the replication is processing the transaction.
- **Action:** This is not an error of DBVM.

**`ERR-620F0`** · `0x620f00b2` · `rpERR_IGNORE_RP_SENDER_STOP` · [Back to contents](#contents)

- **Description:** [Sender] Stop sender thread &lt;0%s&gt;:&lt;1%u&gt; at [&lt;2%ld&gt;], Restart SN[&lt;3%ld&gt;].
- **Cause:** This error occurs when the replication Sender stops.
- **Action:** You may safely ignore this message.

**`ERR-620F9`** · `0x620f90bb` · `rpERR_IGNORE_TIMESTAMP_INSERT_CONFLICT` · [Back to contents](#contents)

- **Description:** [Receiver] An insert conflict occurred during timestamp conflict resolution.
- **Cause:** The timestamp value of an XLog is older than an existing one.
- **Action:** This behavior is normal and can be expected from time to time.

**`ERR-620FA`** · `0x620fa0bc` · `rpERR_IGNORE_TIMESTAMP_UPDATE_CONFLICT` · [Back to contents](#contents)

- **Description:** [Receiver] An update conflict occurred during timestamp conflict resolution.
- **Cause:** The timestamp value of an XLog is older than an existing one.
- **Action:** This behavior is normal and can be expected from time to time.

**`ERR-621A7`** · `0x621a7167` · `rpERR_IGNORE_RPX_END_OF_XLOGFILES` · [Back to contents](#contents)

- **Description:** Reach end of xlogfiles.
- **Cause:** The end of the available xlog files has been reached.
- **Action:** Wait for new xlog files or check the replication settings.

**`ERR-641A8`** · `0x641a8168` · `rpERR_REBUILD_RPD_MISS_MATCH_LOCK_TABLE_AND_META` · [Back to contents](#contents)

- **Description:** The replication meta information has been changed.
- **Cause:** The replication meta information has been changed.
- **Action:** You may safely ignore this message.

### 4.10. CM

Network protocol and communication channels: sockets, sessions, and dispatching. Module codes start with `0x7`.

**`ERR-70076`** · `0x70076034` · `cmERR_FATAL_CMN_SHM_ATTACH` · [Back to contents](#contents)

- **Description:** Unable to attach the shared memory.
- **Cause:** Failed to invoke the shmat() function.
- **Action:** Ensure that you have permission to access the shared memory. Contact DBVM support.

**`ERR-70077`** · `0x70077035` · `cmERR_FATAL_CMN_SHM_CTL` · [Back to contents](#contents)

- **Description:** Unable to delete the shared memory.
- **Cause:** Failed to invoke the shmctl() function.
- **Action:** Ensure that you have permission to access the shared memory. Contact DBVM support.

**`ERR-70078`** · `0x70078036` · `cmERR_FATAL_CMN_SEM_CTL` · [Back to contents](#contents)

- **Description:** Unable to delete the semaphore.
- **Cause:** Failed to invoke the semctl() function.
- **Action:** Verify that you have permission to access the semaphore. Contact DBVM support.

**`ERR-70079`** · `0x70079037` · `cmERR_FATAL_CMN_SEM_OP` · [Back to contents](#contents)

- **Description:** Unable to execute operations on a semaphore.
- **Cause:** Failed to invoke the semop() function.
- **Action:** Check the error number and verify that the semaphore group exists.

**`ERR-7007D`** · `0x7007d038` · `cmERR_FATAL_CMN_MUTEX_LOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_lock() system function.
- **Cause:** Failed to invoke the mutex_lock() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-7007E`** · `0x7007e039` · `cmERR_FATAL_CMN_MUTEX_UNLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the mutex_unlock() system function.
- **Cause:** Failed to invoke the mutex_unlock() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71001`** · `0x71001001` · `cmERR_ABORT_INVALID_MODULE` · [Back to contents](#contents)

- **Description:** Invalid module.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71003`** · `0x71003002` · `cmERR_ABORT_INVALID_SESSION` · [Back to contents](#contents)

- **Description:** Invalid session.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71004`** · `0x71004003` · `cmERR_ABORT_INVALID_OPERATION` · [Back to contents](#contents)

- **Description:** Invalid operation.
- **Cause:** Client version is higher than Server version or internal error occurs while interpreting protocol.
- **Action:** Make sure Client version is same or lower than Server version or contact DBVM support.

**`ERR-71005`** · `0x71005004` · `cmERR_ABORT_INVALID_LINK_TYPE` · [Back to contents](#contents)

- **Description:** Invalid link type.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71006`** · `0x71006005` · `cmERR_ABORT_INVALID_LINK_IMPL` · [Back to contents](#contents)

- **Description:** Invalid link impl.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71008`** · `0x71008006` · `cmERR_ABORT_UNSUPPORTED_LINK_IMPL` · [Back to contents](#contents)

- **Description:** Unsupported link impl.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71009`** · `0x71009007` · `cmERR_ABORT_UNSUPPORTED_DISPATCHER_IMPL` · [Back to contents](#contents)

- **Description:** Unsupported dispatcher impl.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7100A`** · `0x7100a008` · `cmERR_ABORT_SESSION_NOT_ADDED` · [Back to contents](#contents)

- **Description:** Session not added.
- **Cause:** Internal error.
- **Action:** Verify that the session has been added.

**`ERR-7100B`** · `0x7100b009` · `cmERR_ABORT_SESSION_LIMIT_REACH` · [Back to contents](#contents)

- **Description:** Session limit reached.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7100C`** · `0x7100c00a` · `cmERR_ABORT_SESSION_DOES_NOT_EXIST` · [Back to contents](#contents)

- **Description:** Session does not exist.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7100D`** · `0x7100d00b` · `cmERR_ABORT_SOCKET_ALREADY_OPENED` · [Back to contents](#contents)

- **Description:** Socket already opened.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7100E`** · `0x7100e00c` · `cmERR_ABORT_SOCKET_OPEN_ERROR` · [Back to contents](#contents)

- **Description:** Unable to create a socket, errno=&lt;0%u&gt;.
- **Cause:** Failed to invoke the socket() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-7100F`** · `0x7100f00d` · `cmERR_ABORT_BIND_ERROR` · [Back to contents](#contents)

- **Description:** Unable to bind the socket, errno=&lt;0%u&gt;.
- **Cause:** Failed to invoke the bind() system function on the socket.
- **Action:** Check the error number and take the appropriate action.

**`ERR-71010`** · `0x7101000e` · `cmERR_ABORT_LISTEN_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the listen() system function.
- **Cause:** Failed to invoke the listen() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71011`** · `0x7101100f` · `cmERR_ABORT_LINK_LIMIT_REACH` · [Back to contents](#contents)

- **Description:** Link limit reached.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71012`** · `0x71012010` · `cmERR_ABORT_LINK_ALREADY_IN_DISPATCHING` · [Back to contents](#contents)

- **Description:** Link already in dispatch.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71013`** · `0x71013011` · `cmERR_ABORT_TIMED_OUT` · [Back to contents](#contents)

- **Description:** Timed out.
- **Cause:** A network timeout occurred.
- **Action:** Check the network.

**`ERR-71014`** · `0x71014012` · `cmERR_ABORT_POLL_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the poll() system function.
- **Cause:** Failed to invoke the poll() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71015`** · `0x71015013` · `cmERR_ABORT_SELECT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the select() system function, socket_no=&lt;0%d&gt;.
- **Cause:** Failed to invoke the select() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71016`** · `0x71016014` · `cmERR_ABORT_ACCEPT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the accept() system function.
- **Cause:** Failed to invoke the accept() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71017`** · `0x71017015` · `cmERR_ABORT_CONNECT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the connect() system function, errno=&lt;0%u&gt;.
- **Cause:** Failed to invoke the connect() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71018`** · `0x71018016` · `cmERR_ABORT_RECV_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the read() system function.
- **Cause:** Failed to invoke the read() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71019`** · `0x71019017` · `cmERR_ABORT_SEND_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the write() system function.
- **Cause:** Failed to invoke the write() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-7101A`** · `0x7101a018` · `cmERR_ABORT_CONNECTION_CLOSED` · [Back to contents](#contents)

- **Description:** Connection closed.
- **Cause:** The connection has been closed due to network failure or abnormal client termination.
- **Action:** Check the network or client status.

**`ERR-7101B`** · `0x7101b019` · `cmERR_ABORT_UNIX_PATH_TRUNCATED` · [Back to contents](#contents)

- **Description:** Unix domain socket path truncated.
- **Cause:** Unix domain socket path truncated.
- **Action:** The DBVM socket path is too long. Make it shorter.

**`ERR-7101C`** · `0x7101c01a` · `cmERR_ABORT_LINK_ALREADY_REGISTERED` · [Back to contents](#contents)

- **Description:** Link already registered to Session.
- **Cause:** Link already registered to session.
- **Action:** Ensure that a session has been initialized and ensure that no link is already registered.

**`ERR-7101D`** · `0x7101d01b` · `cmERR_ABORT_PROTOCOL_HEADER_ERROR` · [Back to contents](#contents)

- **Description:** Protocol header error.(&lt;0%s&gt;).
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7101E`** · `0x7101e01c` · `cmERR_ABORT_UNKNOWN_MODULE` · [Back to contents](#contents)

- **Description:** Unknown module.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71021`** · `0x7102101d` · `cmERR_ABORT_INVALID_PROTOCOL_SEQUENCE` · [Back to contents](#contents)

- **Description:** Invalid protocol sequence.
- **Cause:** Invalid protocol sequence.
- **Action:** Contact DBVM support.

**`ERR-71022`** · `0x7102201e` · `cmERR_ABORT_INVALID_XA_XID_DATA_SIZE` · [Back to contents](#contents)

- **Description:** Invalid XA XID data size.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71023`** · `0x7102301f` · `cmERR_ABORT_MARSHAL_ERROR` · [Back to contents](#contents)

- **Description:** Protocol marshal error.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71024`** · `0x71024020` · `cmERR_ABORT_CALLBACK_DOES_NOT_EXIST` · [Back to contents](#contents)

- **Description:** Callback does not exist.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71026`** · `0x71026021` · `cmERR_ABORT_INCOMPLETE_VARIABLE` · [Back to contents](#contents)

- **Description:** Incomplete variable.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71027`** · `0x71027022` · `cmERR_ABORT_VARIABLE_NOT_EMPTY` · [Back to contents](#contents)

- **Description:** Variable not empty.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71028`** · `0x71028023` · `cmERR_ABORT_VARIABLE_PIECE_RANGE_MISMATCH` · [Back to contents](#contents)

- **Description:** Variable piece range mismatch.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71029`** · `0x71029024` · `cmERR_ABORT_VARIABLE_SEQUENCE_SIZE_MISMATCH` · [Back to contents](#contents)

- **Description:** Variable sequence size mismatch.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7102A`** · `0x7102a025` · `cmERR_ABORT_INVALID_VARIABLE_TYPE` · [Back to contents](#contents)

- **Description:** Invalid variable type.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7102B`** · `0x7102b026` · `cmERR_ABORT_INVALID_DATATYPE` · [Back to contents](#contents)

- **Description:** Invalid data type.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7102E`** · `0x7102e027` · `cmERR_ABORT_NUMERIC_SIZE_OVERFLOW` · [Back to contents](#contents)

- **Description:** Numeric data size overflow.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7102F`** · `0x7102f028` · `cmERR_ABORT_SOCKET_SET_BLOCKING_FAILED` · [Back to contents](#contents)

- **Description:** Unable to set the socket to blocking mode.
- **Cause:** Failed to invoke the fcntl() function for setting a socket to blocking mode. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71030`** · `0x71030029` · `cmERR_ABORT_SOCKET_SET_NONBLOCKING_FAILED` · [Back to contents](#contents)

- **Description:** Unable to set the socket to non-blocking mode.
- **Cause:** Failed to invoke the fcntl() function for setting a socket to non-blocking mode. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71032`** · `0x7103202b` · `cmERR_ABORT_SOCKET_SHUTDOWN_FAILED` · [Back to contents](#contents)

- **Description:** Unable to shut down the socket.
- **Cause:** Failed to invoke the shutdown() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71033`** · `0x7103302c` · `cmERR_ABORT_UNSUPPORTED_LINK_INFO_KEY` · [Back to contents](#contents)

- **Description:** Unsupported link info key.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71034`** · `0x7103402d` · `cmERR_ABORT_GETSOCKNAME_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the getsockname() system function.
- **Cause:** Failed to invoke the getsockname() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71036`** · `0x7103602e` · `cmERR_ABORT_SHARED_POOL_NOT_EXIST` · [Back to contents](#contents)

- **Description:** Shared pool does not exist.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-71037`** · `0x7103702f` · `cmERR_ABORT_STRING_OUTPUT_ERROR` · [Back to contents](#contents)

- **Description:** String output error.
- **Cause:** Failed to invoke a string output function, such as printf(). This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-7103A`** · `0x7103a031` · `cmERR_ABORT_VARIABLE_PIECE_TOO_LARGE` · [Back to contents](#contents)

- **Description:** Variable piece too large.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7103B`** · `0x7103b032` · `cmERR_ABORT_VARIABLE_SIZE_MISMATCH` · [Back to contents](#contents)

- **Description:** Variable size mismatch.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7103C`** · `0x7103c033` · `cmERR_ABORT_VARIABLE_RANGE_MISMATCH` · [Back to contents](#contents)

- **Description:** Variable range mismatch.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-7108A`** · `0x7108a03a` · `cmERR_ABORT_CMN_SOCKET_CLOSED` · [Back to contents](#contents)

- **Description:** Socket communication error.
- **Cause:** The socket on the client has already been closed.
- **Action:** Contact DBVM support.

**`ERR-7108B`** · `0x7108b03b` · `cmERR_ABORT_CMN_ERR_FULL_IPC_CHANNEL` · [Back to contents](#contents)

- **Description:** No more IPC channels.
- **Cause:** All IPC channels have been allocated to clients.
- **Action:** Use a TCP/UNIX Domain channel or create more IPC channels.

**`ERR-7108C`** · `0x7108c03c` · `cmERR_ABORT_CMN_SEM_INIT_OP` · [Back to contents](#contents)

- **Description:** Unable to invoke the semop() function as described in the system semaphore properties.
- **Cause:** Failed to invoke the semop() system function.
- **Action:** Check the system semaphore properties.

**`ERR-71096`** · `0x7109603d` · `cmERR_ABORT_GETADDRINFO_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the getaddrinfo() system function: &lt;0%s&gt;.
- **Cause:** Failed to invoke the getaddrinfo() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71097`** · `0x7109703e` · `cmERR_ABORT_GETNAMEINFO_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the getnameinfo() system function.
- **Cause:** Failed to invoke the getnameinfo() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71098`** · `0x7109803f` · `cmERR_ABORT_SETSOCKOPT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the setsockopt() system function: &lt;0%s&gt;.
- **Cause:** Failed to invoke the setsockopt() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-71099`** · `0x71099040` · `cmERR_ABORT_CONNECT_INVALIDARG` · [Back to contents](#contents)

- **Description:** Invalid argument supplied for connect().
- **Cause:** Invalid argument supplied for connect().
- **Action:** Check the IP address and hostname.

**`ERR-7109C`** · `0x7109c041` · `cmERR_ABORT_SHMGET_ERROR` · [Back to contents](#contents)

- **Description:** Failed to get shared memory ID.
- **Cause:** Failed to get shared memory ID with the key.
- **Action:** Check your platform.

**`ERR-7109D`** · `0x7109d042` · `cmERR_ABORT_COMPRESS_DATA_ERROR` · [Back to contents](#contents)

- **Description:** Failed to compress data in a packet.
- **Cause:** Failed to compress packet data.
- **Action:** Contact DBVM support.

**`ERR-7109E`** · `0x7109e043` · `cmERR_ABORT_DECOMPRESS_DATA_ERROR` · [Back to contents](#contents)

- **Description:** Failed to decompress data in a packet.
- **Cause:** Failed to decompress packet data.
- **Action:** Contact DBVM support.

**`ERR-7109F`** · `0x7109f044` · `cmERR_ABORT_UNSUPPORTED_NETWORK_PROTOCOL` · [Back to contents](#contents)

- **Description:** Unsupported network protocol.
- **Cause:** Unsupported network protocol.
- **Action:** Check the protocol version of the client application and use an appropriate library.

**`ERR-710A0`** · `0x710a0045` · `cmERR_ABORT_INVALID_CERTIFICATE` · [Back to contents](#contents)

- **Description:** Failed to load a certificate. SSL error: &lt;0%s&gt;.
- **Cause:** Failed to load a valid certificate from the file the user specified in the altibase.properties file.
- **Action:** Check whether or not the certificate and its location are valid.

**`ERR-710A1`** · `0x710a1046` · `cmERR_ABORT_INVALID_PRIVATE_KEY` · [Back to contents](#contents)

- **Description:** Failed to load a private key. SSL error: &lt;0%s&gt;.
- **Cause:** Failed to load a valid private key from the file the user specified in the altibase.properties file.
- **Action:** Check whether or not the private key and its location are valid.

**`ERR-710A2`** · `0x710a2047` · `cmERR_ABORT_PRIVATE_KEY_VERIFICATION` · [Back to contents](#contents)

- **Description:** Failed to verify the private key. SSL error: &lt;0%s&gt;.
- **Cause:** Private key does not match the certificate loaded into SSL context.
- **Action:** Check whether or not the private key matches the certificate.

**`ERR-710A3`** · `0x710a3048` · `cmERR_ABORT_SSL_HANDSHAKE` · [Back to contents](#contents)

- **Description:** SSL handshake failed. SSL error: &lt;0%s&gt;.
- **Cause:** SSL handshake failed.
- **Action:** Refer to the altibase_boot.log file for further information about the failure.

**`ERR-710A4`** · `0x710a4049` · `cmERR_ABORT_SSL_READ` · [Back to contents](#contents)

- **Description:** SSL read failed. SSL error: &lt;0%s&gt;.
- **Cause:** SSL read failed.
- **Action:** Refer to the altibase_boot.log file for further information about the failure.

**`ERR-710A5`** · `0x710a504a` · `cmERR_ABORT_SSL_WRITE` · [Back to contents](#contents)

- **Description:** SSL write failed. SSL error: &lt;0%s&gt;.
- **Cause:** SSL write failed.
- **Action:** Refer to the altibase_boot.log file for further information about the failure.

**`ERR-710A6`** · `0x710a604b` · `cmERR_ABORT_SSL_SHUTDOWN` · [Back to contents](#contents)

- **Description:** SSL shutdown failed. SSL error: &lt;0%s&gt;.
- **Cause:** SSL shutdown failed.
- **Action:** Refer to the altibase_boot.log file for further information about the failure.

**`ERR-710A7`** · `0x710a704c` · `cmERR_ABORT_INVALID_VERIFY_LOCATION` · [Back to contents](#contents)

- **Description:** Failed to load trusted certificates from the specified location(s). SSL error: &lt;0%s&gt;.
- **Cause:** Failed to load trusted certificates from the specified location(s).
- **Action:** Check whether the CA and/or CAPath properties are valid.

**`ERR-710A8`** · `0x710a804d` · `cmERR_ABORT_INVALID_CA_LIST_FILE` · [Back to contents](#contents)

- **Description:** Failed to load trusted certificates from the CA file. SSL error: &lt;0%s&gt;.
- **Cause:** Failed to load trusted certificates from the CA file.
- **Action:** Check whether or not the CA file is valid.

**`ERR-710A9`** · `0x710a904e` · `cmERR_ABORT_SSL_CONNECT` · [Back to contents](#contents)

- **Description:** SSL connect failed.
- **Cause:** SSL connect failed.
- **Action:** Refer to the altibase_boot.log file for further information about the failure.

**`ERR-710AA`** · `0x710aa04f` · `cmERR_ABORT_VERIFY_PEER_CERITIFICATE` · [Back to contents](#contents)

- **Description:** Failed to verify the peer certificate. SSL error: &lt;0%s&gt;.
- **Cause:** Failed to verify the peer certificate.
- **Action:** Check whether or not the peer has a valid certificate.

**`ERR-710AB`** · `0x710ab050` · `cmERR_ABORT_SSL_OPERATION` · [Back to contents](#contents)

- **Description:** SSL error: &lt;0%s&gt;.
- **Cause:** SSL operation failed.
- **Action:** Refer to the altibase_boot.log file for further information about the failure.

**`ERR-710AC`** · `0x710ac051` · `cmERR_ABORT_DLOPEN` · [Back to contents](#contents)

- **Description:** Failed to open the &lt;0%s&gt; library. Error: &lt;1%s&gt;.
- **Cause:** Failed to open the library.
- **Action:** Check whether or not the library has been installed and set properly.

**`ERR-710AD`** · `0x710ad052` · `cmERR_ABORT_DLSYM` · [Back to contents](#contents)

- **Description:** Failed to load functions from the &lt;0%s&gt; library. Error: &lt;1%s&gt;.
- **Cause:** Failed to load functions from the library.
- **Action:** Check whether or not the library has been installed properly.

**`ERR-710AE`** · `0x710ae053` · `cmERR_ABORT_GETSOCKOPT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the getsockopt() system function: &lt;0%s&gt;.
- **Cause:** Failed to invoke the getsockopt() system function. This is a system call error.
- **Action:** Contact DBVM support.

**`ERR-710AF`** · `0x710af054` · `cmERR_ABORT_SHARD_VERSION_MISMATCH` · [Back to contents](#contents)

- **Description:** Mismatched Shard version.
- **Cause:** The shard versions of server and client do not correspond.
- **Action:** Use the identical shard and client versions.

**`ERR-710B0`** · `0x710b0055` · `cmERR_ABORT_SYSTEM_CALL_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the &lt;0%s&gt; system function.
- **Cause:** Failed to invoke the system function. This is a system call error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-710B1`** · `0x710b1056` · `cmERR_ABORT_IB_RSOCKET_ALREADY_OPENED` · [Back to contents](#contents)

- **Description:** IB rsocket already opened.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-710B2`** · `0x710b2057` · `cmERR_ABORT_IB_RSOCKET_OPEN_ERROR` · [Back to contents](#contents)

- **Description:** Unable to create a IB rsocket, errno=&lt;0%u&gt;.
- **Cause:** Failed to invoke the rsocket() function.
- **Action:** Contact DBVM support.

**`ERR-710B3`** · `0x710b3058` · `cmERR_ABORT_IB_RBIND_ERROR` · [Back to contents](#contents)

- **Description:** Unable to bind the IB rsocket, errno=&lt;0%u&gt;.
- **Cause:** Failed to invoke the rbind() function on the IB rsocket.
- **Action:** Check the error number and take the appropriate action.

**`ERR-710B4`** · `0x710b4059` · `cmERR_ABORT_IB_RLISTEN_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the rlisten() function.
- **Cause:** Failed to invoke the rlisten() function.
- **Action:** Contact DBVM support.

**`ERR-710B5`** · `0x710b505a` · `cmERR_ABORT_IB_RPOLL_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the rpoll() function.
- **Cause:** Failed to invoke the rpoll() function.
- **Action:** Contact DBVM support.

**`ERR-710B6`** · `0x710b605b` · `cmERR_ABORT_IB_RSELECT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the rselect() function.
- **Cause:** Failed to invoke the rselect() function.
- **Action:** Contact DBVM support.

**`ERR-710B7`** · `0x710b705c` · `cmERR_ABORT_IB_RACCEPT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the raccept() function.
- **Cause:** Failed to invoke the raccept() function.
- **Action:** Contact DBVM support.

**`ERR-710B8`** · `0x710b805d` · `cmERR_ABORT_IB_RCONNECT_INVALIDARG` · [Back to contents](#contents)

- **Description:** Invalid argument supplied for rconnect().
- **Cause:** Invalid argument supplied for rconnect().
- **Action:** Check the IP address and hostname.

**`ERR-710B9`** · `0x710b905e` · `cmERR_ABORT_IB_RCONNECT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the rconnect() function, errno=&lt;0%u&gt;.
- **Cause:** Failed to invoke the rconnect() function.
- **Action:** Contact DBVM support.

**`ERR-710BA`** · `0x710ba05f` · `cmERR_ABORT_IB_RRECV_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the rread() function.
- **Cause:** Failed to invoke the rread() function.
- **Action:** Contact DBVM support.

**`ERR-710BB`** · `0x710bb060` · `cmERR_ABORT_IB_RSEND_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the rwrite() function.
- **Cause:** Failed to invoke the rwrite() function.
- **Action:** Contact DBVM support.

**`ERR-710BC`** · `0x710bc061` · `cmERR_ABORT_IB_RSOCKET_SHUTDOWN_FAILED` · [Back to contents](#contents)

- **Description:** Unable to shut down the socket.
- **Cause:** Failed to invoke the rshutdown() function.
- **Action:** Contact DBVM support.

**`ERR-710BD`** · `0x710bd062` · `cmERR_ABORT_IB_RSETSOCKOPT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the rsetsockopt() function: &lt;0%s&gt;.
- **Cause:** Failed to invoke the rsetsockopt() function.
- **Action:** Contact DBVM support.

**`ERR-710BE`** · `0x710be063` · `cmERR_ABORT_IB_RGETSOCKOPT_ERROR` · [Back to contents](#contents)

- **Description:** Failed to invoke the rgetsockopt() function: &lt;0%s&gt;.
- **Cause:** Failed to invoke the rgetsockopt() function.
- **Action:** Contact DBVM support.

**`ERR-710BF`** · `0x710bf064` · `cmERR_ABORT_IB_RSOCKET_SET_BLOCKING_FAILED` · [Back to contents](#contents)

- **Description:** Unable to set the IB rsocket to blocking mode.
- **Cause:** Failed to invoke the rfcntl() function for setting a socket to blocking mode.
- **Action:** Contact DBVM support.

**`ERR-710C0`** · `0x710c0065` · `cmERR_ABORT_IB_RSOCKET_SET_NONBLOCKING_FAILED` · [Back to contents](#contents)

- **Description:** Unable to set the IB rsocket to non-blocking mode.
- **Cause:** Failed to invoke the rfcntl() function for setting a socket to non-blocking mode.
- **Action:** Contact DBVM support.

**`ERR-710C2`** · `0x710c2067` · `cmERR_ABORT_IB_RPOLL_INVALID_DIRECTION` · [Back to contents](#contents)

- **Description:** Invalid direction: &lt;0%d&gt;.
- **Cause:** Internal error.
- **Action:** Contact DBVM support.

**`ERR-710C3`** · `0x710c3068` · `cmERR_ABORT_COMPRESS_DATA_ERROR_WITH_TYPE` · [Back to contents](#contents)

- **Description:** Failed to compress data in a packet. (compress type : &lt;0%d&gt;).
- **Cause:** Failed to compress packet data.
- **Action:** Contact DBVM support.

**`ERR-710C4`** · `0x710c4069` · `cmERR_ABORT_DECOMPRESS_DATA_ERROR_WITH_TYPE` · [Back to contents](#contents)

- **Description:** Failed to decompress data in a packet. (decompress type : &lt;0%d&gt;).
- **Cause:** Failed to decompress packet data.
- **Action:** Contact DBVM support.

**`ERR-72000`** · `0x72000000` · `cmERR_IGNORE_NoError` · [Back to contents](#contents)

- **Description:** No CM module error.
- **Cause:** This is not an error.
- **Action:** You can safely ignore this error message.

**`ERR-72038`** · `0x72038030` · `cmERR_IGNORE_STRING_TRUNCATED` · [Back to contents](#contents)

- **Description:** String truncated.
- **Cause:** Output string truncated.
- **Action:** Ignore this error message.

**`ERR-73031`** · `0x7303102a` · `cmERR_RETRY_SOCKET_OPERATION_WOULD_BLOCK` · [Back to contents](#contents)

- **Description:** Socket operation would be blocked.
- **Cause:** A socket is not ready for this operation.
- **Action:** You may safely ignore this message.

**`ERR-730C1`** · `0x730c1066` · `cmERR_RETRY_IB_RSOCKET_OPERATION_WOULD_BLOCK` · [Back to contents](#contents)

- **Description:** IB rsocket operation would be blocked.
- **Cause:** A IB rsocket is not ready for this operation.
- **Action:** You may safely ignore this message.
### 4.11. UT

Utilities: iSQL and service programs. Module codes start with `0x9`.

**`ERR-90103`** · `0x90103062` · `utERR_FATAL_Mutex` · [Back to contents](#contents)

- **Description:** Mutex Operation Error.(&lt;0%s&gt;).
- **Cause:** The application encountered an unexpected error with the mutex.
- **Action:** This is possibly a programming error. Check the error number from the trace log and contact DBVM support.

**`ERR-90121`** · `0x901210a7` · `utERR_FATAL_Signal` · [Back to contents](#contents)

- **Description:** Signal Operation Error.(&lt;0%s&gt;).
- **Cause:** An internal call to a signal function returned an error.
- **Action:** Please send a bug report to the vendor.

**`ERR-90127`** · `0x90127031` · `utERR_FATAL_FLOCK_INIT` · [Back to contents](#contents)

- **Description:** Failed to invoke the flock_init() system function [&lt;0%s&gt;].
- **Cause:** The flock_init() system call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-90128`** · `0x90128032` · `utERR_FATAL_FLOCK_DESTROY` · [Back to contents](#contents)

- **Description:** Failed to invoke the flock_destroy() system function [&lt;0%s&gt;].
- **Cause:** The flock_destroy() system call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-90129`** · `0x90129033` · `utERR_FATAL_FLOCK_TRYWRLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the flock_trywrlock() system function.
- **Cause:** The flock_trywrlock() system call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-9012A`** · `0x9012a034` · `utERR_FATAL_FLOCK_UNLOCK` · [Back to contents](#contents)

- **Description:** Failed to invoke the flock_unlock() system function.
- **Cause:** The flock_unlock() system call failed.
- **Action:** Please send a bug report to the vendor.

**`ERR-91002`** · `0x91002001` · `utERR_ABORT_alreadyExistFileError` · [Back to contents](#contents)

- **Description:** File (&lt;0%s&gt;) already exists.
- **Cause:** The file already exists.
- **Action:** Remove or rename the file.

**`ERR-91003`** · `0x91003002` · `utERR_ABORT_env_not_exist` · [Back to contents](#contents)

- **Description:** The environment (&lt;0%s&gt;) does not exist.
- **Cause:** The ALTIBASE environment has not been set.
- **Action:** Set the ALTIBASE environment value.

**`ERR-91004`** · `0x91004003` · `utERR_ABORT_Invalid_dataType_Error` · [Back to contents](#contents)

- **Description:** Invalid data type specified.
- **Cause:** The data type to be bound is not valid.
- **Action:** Check the data type to be bound.

**`ERR-91005`** · `0x91005004` · `utERR_ABORT_name_length_overflow_Error` · [Back to contents](#contents)

- **Description:** The host variable name length must be less than &lt;0%d&gt; characters.
- **Cause:** Host variable name length overflow.
- **Action:** Decrease the length of the host variable name.

**`ERR-91006`** · `0x91006005` · `utERR_ABORT_memory_error` · [Back to contents](#contents)

- **Description:** Memory allocation error.(&lt;0%s&gt;:&lt;1%d&gt;).
- **Cause:** The application failed to allocate memory for an environment handle with SQLAllocEnv.
- **Action:** Verify that there is enough memory to run the application. If necessary, take action to make more memory available for the application.

**`ERR-91007`** · `0x91007006` · `utERR_ABORT_host_variable_not_defined_error` · [Back to contents](#contents)

- **Description:** The host variable &lt;0%s&gt; was not defined.
- **Cause:** Host variable not defined.
- **Action:** Define the host variable.

**`ERR-91008`** · `0x91008007` · `utERR_ABORT_type_mismatch_error` · [Back to contents](#contents)

- **Description:** Type mismatch error.
- **Cause:** The types do not match.
- **Action:** Ensure that the data types are matched.

**`ERR-91009`** · `0x91009008` · `utERR_ABORT_too_large_error` · [Back to contents](#contents)

- **Description:** Too large data specified.
- **Cause:** The length of the specified data was too large.
- **Action:** Decrease the length of the data.

**`ERR-9100A`** · `0x9100a009` · `utERR_ABORT_value_OutOfRange_error` · [Back to contents](#contents)

- **Description:** Host value out of range.
- **Cause:** Host value out of range.
- **Action:** Check the host value and ensure that it is within range.

**`ERR-9100B`** · `0x9100b00a` · `utERR_ABORT_account_privilege_error` · [Back to contents](#contents)

- **Description:** Privilege error for sysdba user account.
- **Cause:** Sysdba users must be connected with ALTIBASE user accounts.
- **Action:** Check the user account.

**`ERR-9100C`** · `0x9100c00b` · `utERR_ABORT_stat_error` · [Back to contents](#contents)

- **Description:** stat() system call error (errno=&lt;0%d&gt;).
- **Cause:** The stat() call encountered an error.
- **Action:** Check the file system.

**`ERR-9100D`** · `0x9100d00c` · `utERR_ABORT_Unterminated_error` · [Back to contents](#contents)

- **Description:** Unterminated user command.
- **Cause:** An unterminated user command was input.
- **Action:** Check the command.

**`ERR-9100E`** · `0x9100e00d` · `utERR_ABORT_open_Syspasswd_FileError` · [Back to contents](#contents)

- **Description:** could not open syspassword file (&lt;0%s&gt;).
- **Cause:** The syspassword does not exist, or you do not have sufficient permission.
- **Action:** Ensure that the file exists and that you have sufficient permission to open the file.

**`ERR-9100F`** · `0x9100f00e` · `utERR_ABORT_Incorrect_Password` · [Back to contents](#contents)

- **Description:** Incorrect Password.
- **Cause:** The password was incorrect.
- **Action:** Check the password.

**`ERR-91010`** · `0x9101000f` · `utERR_ABORT_Syntax_Error` · [Back to contents](#contents)

- **Description:** Syntax Error.
- **Cause:** Syntax Error.
- **Action:** Check the syntax.

**`ERR-91011`** · `0x91011010` · `utERR_ABORT_No_History_Error` · [Back to contents](#contents)

- **Description:** No user command saved.
- **Cause:** There are no saved commands.
- **Action:** Specify a command and retry.

**`ERR-91012`** · `0x91012011` · `utERR_ABORT_History_Range_Error` · [Back to contents](#contents)

- **Description:** History number must be between 1 and &lt;0%d&gt;.
- **Cause:** An incorrect history number was specified.
- **Action:** Change the history number and retry.

**`ERR-91013`** · `0x91013012` · `utERR_ABORT_Too_Long_Query_Error` · [Back to contents](#contents)

- **Description:** The query was too long; the maximum length is &lt;0%d&gt;.
- **Cause:** The query was too long.
- **Action:** Shorten the query.

**`ERR-91014`** · `0x91014014` · `utERR_ABORT_Table_No_Exist_Error` · [Back to contents](#contents)

- **Description:** The table (&lt;0%s&gt;) does not exist.
- **Cause:** No table with that name exists.
- **Action:** Check the table name and try again.

**`ERR-91015`** · `0x91015015` · `utERR_ABORT_Comm_Failure_Error` · [Back to contents](#contents)

- **Description:** Communication failure.
- **Cause:** The network connection was closed.
- **Action:** Check the dbms server.

**`ERR-91016`** · `0x91016016` · `utERR_ABORT_Sequence_No_Exist_Error` · [Back to contents](#contents)

- **Description:** The sequence does not exist.
- **Cause:** No sequence with that name exists.
- **Action:** Check the sequence name.

**`ERR-91017`** · `0x91017017` · `utERR_ABORT_Invalid_Command_Error` · [Back to contents](#contents)

- **Description:** The use of this command is not allowed in a script file.
- **Cause:** Invalid command use.
- **Action:** Do not use this command in a script file.

**`ERR-91018`** · `0x91018018` · `utERR_ABORT_sysdba_privilege_Error` · [Back to contents](#contents)

- **Description:** Please reconnect as sysdba.
- **Cause:** sysdba user must be used for this action.
- **Action:** Reconnect as sysdba.

**`ERR-91019`** · `0x91019019` · `utERR_ABORT_command_buffer_Error` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; must be greater than &lt;1%d&gt;.
- **Cause:** The ISQL_BUFFER_SIZE(or XDB_ISQL_BUFFER_SIZE for XDB) was too small.
- **Action:** Increase the value of the ISQL_BUFFER_SIZE(or XDB_ISQL_BUFFER_SIZE for XDB) environment variable.

**`ERR-9101A`** · `0x9101a01a` · `utERR_ABORT_property_omit_Error` · [Back to contents](#contents)

- **Description:** Property (&lt;0%s&gt;) not found.
- **Cause:** The property was not found.
- **Action:** Check whether the property exists.

**`ERR-9101B`** · `0x9101b01b` · `utERR_ABORT_Column_Size_Error` · [Back to contents](#contents)

- **Description:** ColSize option value out of range (&lt;0%d&gt; - &lt;1%d&gt;).
- **Cause:** An invalid ColSize value was specified.
- **Action:** Check the ColSize value.

**`ERR-9101C`** · `0x9101c01c` · `utERR_ABORT_Page_Size_Error` · [Back to contents](#contents)

- **Description:** PageSize option value out of range (&lt;0%d&gt; - &lt;1%d&gt;).
- **Cause:** An invalid PageSize value was specified.
- **Action:** Check the PageSize value.

**`ERR-9101D`** · `0x9101d01d` · `utERR_ABORT_already_spool_on_Error` · [Back to contents](#contents)

- **Description:** Spool is already in an ON state. (&lt;0%s&gt;).
- **Cause:** Spool already ON.
- **Action:** Turn off the spool and retry.

**`ERR-9101E`** · `0x9101e01e` · `utERR_ABORT_cant_spool_off_Error` · [Back to contents](#contents)

- **Description:** Spool is not in an ON state.
- **Cause:** Can't turn off a spool that is already off.
- **Action:** Only attempt this action in a spool-on state.

**`ERR-9101F`** · `0x9101f01f` · `utERR_ABORT_closeFileError` · [Back to contents](#contents)

- **Description:** Could not close the file (&lt;0%s&gt;).
- **Cause:** The application failed to close a file.
- **Action:** This could be a system problem or programming error. Verify that there is no problem with your file system. If there is no such problem, check the error number from the trace log and contact DBVM support.

**`ERR-91020`** · `0x91020020` · `utERR_ABORT_Not_Connected_Error` · [Back to contents](#contents)

- **Description:** No Connection State.
- **Cause:** No Connection exists.
- **Action:** Connect first and try again.

**`ERR-91021`** · `0x91021021` · `utERR_ABORT_Line_Size_Error` · [Back to contents](#contents)

- **Description:** Line Size option value out of range (&lt;0%d&gt; - &lt;1%d&gt;).
- **Cause:** An invalid line size was specified.
- **Action:** Check the line size.

**`ERR-91022`** · `0x91022022` · `utERR_ABORT_UNDISPLAYABLE_DATATYPE_Error` · [Back to contents](#contents)

- **Description:** LOB and GEOMETRY type data cannot be displayed.
- **Cause:** Can't print LOB or GEOMETRY data using the console.
- **Action:** Use a user CLI Application for printing.

**`ERR-91025`** · `0x91025023` · `utERR_ABORT_WRONG_DATATYPE_Error` · [Back to contents](#contents)

- **Description:** Unknown data types cannot be displayed.
- **Cause:** Can't print unknown data types using the console.
- **Action:** Use a user CLI Application for printing.

**`ERR-91026`** · `0x91026024` · `utERR_ABORT_Proc_No_Exist_Error` · [Back to contents](#contents)

- **Description:** The procedure (&lt;0%s&gt;) does not exist.
- **Cause:** There is no procedure with the name you specified.
- **Action:** Check the procedure name and try again.

**`ERR-91027`** · `0x9102703d` · `utERR_ABORT_Dup_Option_Error` · [Back to contents](#contents)

- **Description:** Option (&lt;0%s&gt;) is used more than once.
- **Cause:** A duplicate option was specified.
- **Action:** Check the options.

**`ERR-91028`** · `0x9102803e` · `utERR_ABORT_Unknown_Option_Error` · [Back to contents](#contents)

- **Description:** An unknown Option (&lt;0%s&gt;) was specified.
- **Cause:** An unknown option was specified.
- **Action:** Check the option and try again.

**`ERR-91029`** · `0x9102903f` · `utERR_ABORT_Option_Value_Range_Error` · [Back to contents](#contents)

- **Description:** The option value (&lt;0%s&gt;) must be greater than (&lt;1%d&gt;).
- **Cause:** The option value was not within the valid range.
- **Action:** Change the option value.

**`ERR-9102A`** · `0x9102a040` · `utERR_ABORT_Not_Support_dataType_Error` · [Back to contents](#contents)

- **Description:** The data type (&lt;0%s&gt;&lt;1%s&gt;) &lt;2%s&gt;&lt;3%s&gt; is not supported.
- **Cause:** An invalid data type was used.
- **Action:** Check the data type.

**`ERR-9102B`** · `0x9102b041` · `utERR_ABORT_Token_Value_Range_Error` · [Back to contents](#contents)

- **Description:** Token value length overflow. Maximum token length=&lt;0%d&gt;. Column =&lt;1%s&gt;, Value=&lt;2%s&gt;.
- **Cause:** The token value length exceeded the valid range.
- **Action:** Decrease the token length.

**`ERR-9102C`** · `0x9102c042` · `utERR_ABORT_Parse_Command_Error` · [Back to contents](#contents)

- **Description:** Input command parser error.
- **Cause:** The command parse token was invalid.
- **Action:** Check the token.

**`ERR-9102E`** · `0x9102e043` · `utERR_ABORT_Result_Attr_Count_Error` · [Back to contents](#contents)

- **Description:** Result attribute count is different. (Form=&lt;0%d&gt;, User=&lt;1%d&gt;.
- **Cause:** The table data type information was different.
- **Action:** Check the table information.

**`ERR-9102F`** · `0x9102f044` · `utERR_ABORT_Delete_Table_Error` · [Back to contents](#contents)

- **Description:** Failed to delete record from table (&lt;0%s&gt;).
- **Cause:** Delete operation failed.
- **Action:** Check the table recordset.

**`ERR-91030`** · `0x91030045` · `utERR_ABORT_Arg_omit_Error` · [Back to contents](#contents)

- **Description:** Argument (&lt;0%s&gt;) not found.
- **Cause:** A necessary argument was omitted.
- **Action:** Provide the argument and try again.

**`ERR-91031`** · `0x91031046` · `utERR_ABORT_Option_Incorrect_Error` · [Back to contents](#contents)

- **Description:** The &lt;0%s&gt; option (&lt;1%s&gt;) was not used, or the precedence option is not correct.
- **Cause:** Option use error.
- **Action:** Ensure that you are using the options correctly.

**`ERR-91032`** · `0x91032047` · `utERR_ABORT_Field_Terminator_Error` · [Back to contents](#contents)

- **Description:** Field, Row and Enclosingchar terminators must be different.
- **Cause:** A terminator conflict occurred.
- **Action:** Use a different terminator.

**`ERR-91033`** · `0x91033048` · `utERR_ABORT_SQLColumn_Error` · [Back to contents](#contents)

- **Description:** Field, Row and Enclosingchar terminators must be different.
- **Cause:** A terminator conflict occurred.
- **Action:** Use a different terminator.

**`ERR-91034`** · `0x91034049` · `utERR_ABORT_no_index_Error` · [Back to contents](#contents)

- **Description:** The table (&lt;0%s&gt;) does not have an index.
- **Cause:** The table does not have an index.
- **Action:** Add an index to the table.

**`ERR-91035`** · `0x9103504a` · `utERR_ABORT_too_many_Seq_Error` · [Back to contents](#contents)

- **Description:** Too many sequences were used. (LIMIT=&lt;0%d&gt;).
- **Cause:** The number of sequences exceeded the valid range.
- **Action:** Decrease the number of sequences.

**`ERR-91036`** · `0x9103604b` · `utERR_ABORT_too_many_Attr_Error` · [Back to contents](#contents)

- **Description:** Too many attributes were used. (LIMIT=&lt;0%d&gt;).
- **Cause:** The number of attributes exceeded the valid range.
- **Action:** Decrease the number of attributes.

**`ERR-91037`** · `0x9103704c` · `utERR_ABORT_No_Column_Sequence_Error` · [Back to contents](#contents)

- **Description:** No existing column linked to sequence (&lt;0%s&gt;).
- **Cause:** No column is linked to the sequence.
- **Action:** Check the form file.

**`ERR-91038`** · `0x9103804d` · `utERR_ABORT_Many_Column_Sequence_Error` · [Back to contents](#contents)

- **Description:** Duplicate column (&lt;0%s&gt;) to sequence (&lt;1%d&gt;) links.
- **Cause:** A column is linked to the sequence two or more times.
- **Action:** Check form file.

**`ERR-91039`** · `0x9103904e` · `utERR_ABORT_Unkown_Datatype_Error` · [Back to contents](#contents)

- **Description:** An unknown datatype &lt;0%s&gt; was used.
- **Cause:** An assign attempt was made using an unknown data type.
- **Action:** Check the data type used for binding.

**`ERR-9103A`** · `0x9103a04f` · `utERR_ABORT_Wrong_Column_Count_Error` · [Back to contents](#contents)

- **Description:** Column count mismatch (size=&lt;0%d&gt;.
- **Cause:** Invalid data fetch processing.
- **Action:** Check the table information.

**`ERR-9103B`** · `0x9103b050` · `utERR_ABORT_Invalid_Option_Error` · [Back to contents](#contents)

- **Description:** Invalid option (&lt;0%s&gt;).
- **Cause:** An invalid option was used.
- **Action:** Check the options.

**`ERR-9103C`** · `0x9103c051` · `utERR_ABORT_Option_Value_Overflow_Error` · [Back to contents](#contents)

- **Description:** The option value for &lt;0%s&gt; must not exceed the upper limit (&lt;1%d&gt; &lt;2%s&gt;).
- **Cause:** The option value exceeded the upper limit.
- **Action:** Change the option value.

**`ERR-9103D`** · `0x9103d052` · `utERR_ABORT_Parsing_Error` · [Back to contents](#contents)

- **Description:** Data parsing error (Column : &lt;0%s&gt;).
- **Cause:** Data parsing error.
- **Action:** Check the token.

**`ERR-9103E`** · `0x9103e053` · `utERR_ABORT_UserID_Omit_Error` · [Back to contents](#contents)

- **Description:** A user ID must be specified.
- **Cause:** The userID was omitted.
- **Action:** Enter a userID.

**`ERR-9103F`** · `0x9103f054` · `utERR_ABORT_Password_Omit_Error` · [Back to contents](#contents)

- **Description:** A password must be specified.
- **Cause:** The password was omitted.
- **Action:** Enter a password.

**`ERR-91040`** · `0x91040055` · `utERR_ABORT_ServerName_Omit_Error` · [Back to contents](#contents)

- **Description:** A ServerName must be specified.
- **Cause:** The ServerName was omitted.
- **Action:** Enter a serverName.

**`ERR-91041`** · `0x91041057` · `utERR_ABORT_LOB_Opt_Str_Error` · [Back to contents](#contents)

- **Description:** Missing or invalid LOB option string.
- **Cause:** A LOB option string is missing or invalid.
- **Action:** Check the LOB option string.

**`ERR-91042`** · `0x91042058` · `utERR_ABORT_Invalid_Value` · [Back to contents](#contents)

- **Description:** Invalid data value.
- **Cause:** The value of the data exceeds the valid range.
- **Action:** Check the data value.

**`ERR-91043`** · `0x9104305a` · `utERR_ABORT_Invalid_Value_Len` · [Back to contents](#contents)

- **Description:** Invalid data length.
- **Cause:** The length of the data exceeds the valid range.
- **Action:** Check the length of the data.

**`ERR-91044`** · `0x9104405b` · `utERR_ABORT_Data_File_IO_Error` · [Back to contents](#contents)

- **Description:** Error occurred during data file I/O.
- **Cause:** The file does not exist, there is no more space in the filesystem, the file size is too big, or a similar error has occurred.
- **Action:** Check the filesystem.

**`ERR-91045`** · `0x9104505c` · `utERR_ABORT_LOB_File_IO_Error` · [Back to contents](#contents)

- **Description:** Error occurred during LOB file I/O.
- **Cause:** The file does not exist, there is no more space in the filesystem, the file size is too big, or a similar error has occurred.
- **Action:** Check the filesystem.

**`ERR-91046`** · `0x9104605d` · `utERR_ABORT_Nls_Use_Error` · [Back to contents](#contents)

- **Description:** ALTIBASE_NLS_USE does not match DATA_NLS_USE.
- **Cause:** ALTIBASE_NLS_USE does not match DATA_NLS_USE in formout file.
- **Action:** Change ALTIBASE_NLS_USE to match DATA_NLS_USE and retry.

**`ERR-91047`** · `0x9104705e` · `utERR_ABORT_CSV_Option_Error` · [Back to contents](#contents)

- **Description:** The -rule csv option can't be used with the -t or -e options.
- **Cause:** An attempt was made to use the -rule csv option with the -t or -e option.
- **Action:** Check the options and try again.

**`ERR-91064`** · `0x91064069` · `utERR_ABORT_password_Error` · [Back to contents](#contents)

- **Description:** Cound not find the password for user (&lt;0%s&gt;).
- **Cause:** Could not get user information.
- **Action:** Check the user name and try again.

**`ERR-91065`** · `0x9106506a` · `utERR_ABORT_aexport_Property_Error` · [Back to contents](#contents)

- **Description:** Invalid property value (&lt;0%s&gt;).
- **Cause:** An invalid property value was assigned, or the value was omitted.
- **Action:** Check the property value.

**`ERR-91066`** · `0x9106606b` · `utERR_ABORT_Property_Loading_Error` · [Back to contents](#contents)

- **Description:** Property File Loading Error.(&lt;0%s&gt;).
- **Cause:** An invalid or nonexistent property path was specified.
- **Action:** Check the property file.

**`ERR-910C8`** · `0x910c806d` · `utERR_ABORT_AUDIT_Alloc_Handle_Error` · [Back to contents](#contents)

- **Description:** Can't get the Handle from &lt;0%s&gt;.
- **Cause:** The application failed to allocate memory for an environment handle with SQLAllocEnv.
- **Action:** Verify that there is enough memory to run the application. If necessary, make more memory available for the application.

**`ERR-910C9`** · `0x910c906e` · `utERR_ABORT_AUDIT_Already_Conn_Error` · [Back to contents](#contents)

- **Description:** Already connected to server.
- **Cause:** The application attempted to use an uninitialized connection handle.
- **Action:** This is possibly a programming error. Check the error number from the trace log and contact DBVM support.

**`ERR-910CA`** · `0x910ca06f` · `utERR_ABORT_AUDIT_Create_Instance_Error` · [Back to contents](#contents)

- **Description:** Failed to create object &lt;0%s&gt;.
- **Cause:** The application failed to allocate memory to create an object.
- **Action:** Verify that there is enough memory to run the application. If necessary, make more memory available for the application.

**`ERR-910CC`** · `0x910cc070` · `utERR_ABORT_AUDIT_Check_Log_File_Error` · [Back to contents](#contents)

- **Description:** Failed to open the log file &lt;0%s&gt;.
- **Cause:** Failed to open the log file.
- **Action:** Check the log file designated in the properties and the permissions mode of the log file.

**`ERR-910CD`** · `0x910cd071` · `utERR_ABORT_AUDIT_Wrong_Parameter_Error` · [Back to contents](#contents)

- **Description:** A parameter is incorrect.
- **Cause:** An invalid parameter was used.
- **Action:** Check the parameters.

**`ERR-910CE`** · `0x910ce072` · `utERR_ABORT_AUDIT_Not_Found_Parameter_Error` · [Back to contents](#contents)

- **Description:** Invalid Property Name &lt;0%s&gt; Assigned.
- **Cause:** An invalid property name has been defined.
- **Action:** Check the property name in the property file.

**`ERR-910CF`** · `0x910cf073` · `utERR_ABORT_AUDIT_ERANGE_Error` · [Back to contents](#contents)

- **Description:** The value of the properties parameter &lt;0%s&gt; was out of range.
- **Cause:** The parameter's value is incorrect.
- **Action:** Check the value of the parameter.

**`ERR-910D0`** · `0x910d0074` · `utERR_ABORT_AUDIT_EINVAL_Error` · [Back to contents](#contents)

- **Description:** Properties parameter &lt;0%s&gt; no conversion was performed, wrong parameter.
- **Cause:** The parameter was incorrect.
- **Action:** Check the parameter.

**`ERR-910D1`** · `0x910d1075` · `utERR_ABORT_AUDIT_NULL_Parameter_Error` · [Back to contents](#contents)

- **Description:** Undefined Property &lt;0%s&gt;.
- **Cause:** Property not defined in the property file.
- **Action:** Check the property file.

**`ERR-910D2`** · `0x910d2076` · `utERR_ABORT_AUDIT_Invalid_Parameter_Error` · [Back to contents](#contents)

- **Description:** An invalid property value &lt;0%s&gt; was defined.
- **Cause:** An invalid property value was defined in the property file.
- **Action:** Check the property value.

**`ERR-910D3`** · `0x910d3077` · `utERR_ABORT_AUDIT_Wrong_URL_Error` · [Back to contents](#contents)

- **Description:** Invalid DBMS URL.
- **Cause:** The URL for connection to the DBMS is incorrect.
- **Action:** Check the URL.

**`ERR-910D4`** · `0x910d4078` · `utERR_ABORT_AUDIT_Alloc_Memory_Error` · [Back to contents](#contents)

- **Description:** Memory Allocation failed.
- **Cause:** The application failed to allocate memory.
- **Action:** Verify that there is enough memory to run the application. If necessary, make more memory available for the application.

**`ERR-910D5`** · `0x910d5079` · `utERR_ABORT_AUDIT_Different_Column_Error` · [Back to contents](#contents)

- **Description:** The column counts for (&lt;0%s&gt;) and (&lt;1%s&gt;) are different.
- **Cause:** The master and slave have different table column counts.
- **Action:** Ensure that the table schema for the master and slave are the same.

**`ERR-910D6`** · `0x910d607a` · `utERR_ABORT_AUDIT_DIFF_File_Open_Error` · [Back to contents](#contents)

- **Description:** Failed to open &lt;0%s&gt; diff file &lt;1%s&gt;.
- **Cause:** Failed to open log file.
- **Action:** Check the log file name and permissions mode of the files.

**`ERR-910D7`** · `0x910d707b` · `utERR_ABORT_AUDIT_PK_Different_Order_Error` · [Back to contents](#contents)

- **Description:** The order of the primary key on the master(&lt;0%s&gt;) is different from that on the slave (&lt;1%s&gt;).
- **Cause:** The primary key orders on the master and slave are different.
- **Action:** Ensure that the table schema for the master and slave are the same.

**`ERR-910D8`** · `0x910d807c` · `utERR_ABORT_AUDIT_Master_No_PK_Error` · [Back to contents](#contents)

- **Description:** No primary key column exists (&lt;0%s&gt;:&lt;1%s&gt;).
- **Cause:** The master table does not have a primary key column.
- **Action:** Change the master table so that is has a primary key column.

**`ERR-910D9`** · `0x910d907d` · `utERR_ABORT_AUDIT_Different_PK_Columns_Error` · [Back to contents](#contents)

- **Description:** The PK column count for (&lt;0%s&gt;) is different than that for (&lt;1%s&gt;).
- **Cause:** The number of primary key columns in the master table is different from that in the slave table.
- **Action:** Ensure that the table schema for the master and slave are the same.

**`ERR-910DA`** · `0x910da07e` · `utERR_ABORT_AUDIT_PK_CanNotBe_EXCLUDE_Error` · [Back to contents](#contents)

- **Description:** Primary key columns cannot be defined as EXCLUDE columns (&lt;0%s&gt;).
- **Cause:** Primary key columns cannot be defined as EXCLUDE columns.
- **Action:** Check the EXCLUDE property value.

**`ERR-910DB`** · `0x910db07f` · `utERR_ABORT_AUDIT_NOT_Fount_Column_EXCLUDE_Error` · [Back to contents](#contents)

- **Description:** Invalid column defined in EXCLUDE property (&lt;0%s&gt;).
- **Cause:** An invalid column was defined in the property file's EXCLUDE property.
- **Action:** Check the EXCLUDE property value.

**`ERR-910DC`** · `0x910dc080` · `utERR_ABORT_AUDIT_Thread_Join_Error` · [Back to contents](#contents)

- **Description:** thread_join() &lt;0%d&gt; failed.
- **Cause:** The application encountered an error while joining threads.
- **Action:** This is possibly a programming error. Check the error number from the trace log and contact DBVM support.

**`ERR-910DD`** · `0x910dd081` · `utERR_ABORT_AUDIT_Connect_TO_Master_Error` · [Back to contents](#contents)

- **Description:** Failed to connect to master &lt;0%s&gt; server.
- **Cause:** Failed to connect to master server.
- **Action:** Check the connection information.

**`ERR-910DE`** · `0x910de082` · `utERR_ABORT_AUDIT_Connect_TO_Slaver_Error` · [Back to contents](#contents)

- **Description:** Failed to connect to slave &lt;0%s&gt; server.
- **Cause:** Failed to connect to slave server.
- **Action:** Check the connection information.

**`ERR-910DF`** · `0x910df083` · `utERR_ABORT_openFileError` · [Back to contents](#contents)

- **Description:** Could not open file (&lt;0%s&gt;).
- **Cause:** The file does not exist, or does not have enough permissions mode.
- **Action:** Check the permissions mode of the file and whether the file exists.

**`ERR-910E0`** · `0x910e0084` · `utERR_ABORT_sysdba_connect_Error` · [Back to contents](#contents)

- **Description:** You cannot connect to the server remotely with the sysdba option.
- **Cause:** You cannot connect to a server remotely with the sysdba option.
- **Action:** Check the SERVER and PORT_NO options.

**`ERR-910E1`** · `0x910e1085` · `utERR_ABORT_AUDIT_Managing_Thread_Filemode` · [Back to contents](#contents)

- **Description:** Thread management failed for the file mode with table &lt;0%s&gt; and &lt;1%s&gt;.
- **Cause:** The application encountered an error while handling a thread.
- **Action:** This is possibly a programming error. Check the error number from the trace log and contact DBVM support.

**`ERR-910E2`** · `0x910e2086` · `utERR_ABORT_AUDIT_File_Open_4CSVfile` · [Back to contents](#contents)

- **Description:** Could not create or open the &lt;0%s&gt; csv file.
- **Cause:** An attempt to create or open a csv file failed.
- **Action:** Check the file system disk and try again.

**`ERR-910E3`** · `0x910e3087` · `utERR_ABORT_AUDIT_File_Close_4CSVfile` · [Back to contents](#contents)

- **Description:** Could not close the &lt;0%s&gt; csv file.
- **Cause:** An attempt to close a csv file failed.
- **Action:** Check the file system disk and try again.

**`ERR-910E4`** · `0x910e4088` · `utERR_ABORT_AUDIT_File_Write_4CSVfile` · [Back to contents](#contents)

- **Description:** Could not write to the &lt;0%s&gt; csv file.
- **Cause:** An attempt to write to a csv file failed.
- **Action:** Check the file system disk and try again.

**`ERR-910E5`** · `0x910e5089` · `utERR_ABORT_AUDIT_Cursor_Close` · [Back to contents](#contents)

- **Description:** A cursor was not closed correctly.
- **Cause:** A cursor was not closed correctly.
- **Action:** Check the statement.

**`ERR-910E6`** · `0x910e608a` · `utERR_ABORT_AUDIT_File_Read_4CSVfile` · [Back to contents](#contents)

- **Description:** Could not read the &lt;0%s&gt; csv file.
- **Cause:** An attempt to read a csv file failed.
- **Action:** Check the file system disk and try again.

**`ERR-910E7`** · `0x910e708b` · `utERR_ABORT_AUDIT_Wrong_CSV_Format` · [Back to contents](#contents)

- **Description:** Wrong CSV file format. (&lt;0%s&gt;).
- **Cause:** The attempt to convert data from the CSV file format to the original data format failed.
- **Action:** Check the csv file and try again.

**`ERR-910E8`** · `0x910e808c` · `utERR_ABORT_AUDIT_CSV_Token_Buffer_Overflow` · [Back to contents](#contents)

- **Description:** Buffer overflow occurred during CSV format conversion. (data:'&lt;0%s&gt;').
- **Cause:** The attempt to convert data from the CSV file format to the original data format failed.
- **Action:** Check the csv file and try again.

**`ERR-910FA`** · `0x910fa025` · `utERR_ABORT_Operation_Canceled` · [Back to contents](#contents)

- **Description:** Operation cancelled.
- **Cause:** SQLCancel was called on the StatementHandle.
- **Action:** No action is necessary.

**`ERR-910FB`** · `0x910fb026` · `utERR_ABORT_Connected_Idle_Instance_Error` · [Back to contents](#contents)

- **Description:** Connected to idle instance.
- **Cause:** No error has occurred, just notification of connection to an idle instance of DBVM.
- **Action:** No action is necessary.

**`ERR-910FC`** · `0x910fc027` · `utERR_ABORT_Incorrect_User` · [Back to contents](#contents)

- **Description:** Incorrect user name used (&lt;0%s&gt;).
- **Cause:** Only "sys" user can use "-sysdba" option.
- **Action:** Login as "sys" user name to use "-sysdba" option.

**`ERR-910FD`** · `0x910fd05f` · `utERR_ABORT_Invalid_CSV_File_Format_Error` · [Back to contents](#contents)

- **Description:** Invalid CSV file format token. Column=&lt;0%s&gt;, Value=&lt;1%s&gt;.
- **Cause:** The CSV file format is wrong.
- **Action:** Check the CSV data file.

**`ERR-91100`** · `0x91100060` · `utERR_ABORT_File_Lock_Error` · [Back to contents](#contents)

- **Description:** File [&lt;0%s&gt;] open failed. Already in use.
- **Cause:** The specified file is already in use.
- **Action:** Check whether the file is already in use.

**`ERR-91101`** · `0x91101028` · `utERR_ABORT_LOB_AUTOCOMMIT_MODE_ERR` · [Back to contents](#contents)

- **Description:** Connection is in autocommit mode. One cannot operate on LOB data when autocommit mode is on.
- **Cause:** An attempt to execute a LOB operation was made while the connection was in autocommit mode.
- **Action:** Turn off autocommit mode.

**`ERR-91102`** · `0x91102061` · `utERR_ABORT_Form_Parser_Error` · [Back to contents](#contents)

- **Description:** Input form parser error.
- **Cause:** The form file is wrong.
- **Action:** Check the form file.

**`ERR-91104`** · `0x91104063` · `utERR_ABORT_OutFile_IO_Error` · [Back to contents](#contents)

- **Description:** An error occurred during file output.
- **Cause:** The file does not exist, there is no more space in the file system, the file size is too big, or a similar error has occurred.
- **Action:** Check the file system.

**`ERR-91105`** · `0x91105013` · `utERR_ABORT_User_No_Exist_Error` · [Back to contents](#contents)

- **Description:** The user (&lt;0%s&gt;) does not exist.
- **Cause:** No user with that name exists.
- **Action:** Check the user name and try again.

**`ERR-91106`** · `0x91106064` · `utERR_ABORT_Bad_File_IO_Error` · [Back to contents](#contents)

- **Description:** An error occurred during bad file I/O.
- **Cause:** The file does not exist, there is no more space in the file system, the file size is too big, or a similar error has occurred.
- **Action:** Check the file system.

**`ERR-91107`** · `0x91107065` · `utERR_ABORT_Log_File_IO_Error` · [Back to contents](#contents)

- **Description:** An error occurred during log file I/O.
- **Cause:** The file does not exist, there is no more space in the file system, the file size is too big, or a similar error has occurred.
- **Action:** Check the file system.

**`ERR-91108`** · `0x9110808f` · `utERR_ABORT_UPLOAD_Error` · [Back to contents](#contents)

- **Description:** Could not upload the entire data file.
- **Cause:** The data file appears to be invalid.
- **Action:** Check the data file and try again.

**`ERR-91109`** · `0x91109090` · `utERR_ABORT_LIB_VERSION_Error` · [Back to contents](#contents)

- **Description:** An iLoader library version incompatibility error occurred.
- **Cause:** An iLoader library version incompatibility error occurred.
- **Action:** Check the iLoader library version.

**`ERR-9110A`** · `0x9110a091` · `utERR_ABORT_THREAD_Error` · [Back to contents](#contents)

- **Description:** Could not create a new thread.
- **Cause:** A platform kernel limit pertaining to the number of threads or memory usage was exceeded.
- **Action:** Decrease the number of threads.

**`ERR-9110B`** · `0x9110b092` · `utERR_ABORT_INVALID_USE_OF_NULL_POINTER` · [Back to contents](#contents)

- **Description:** Invalid use of null pointer. (&lt;0%s&gt;).
- **Cause:** A null pointer was used.
- **Action:** Check the pointer and try again.

**`ERR-9110C`** · `0x9110c093` · `utERR_ABORT_OPTION_VERSION_Error` · [Back to contents](#contents)

- **Description:** A library option version incompatibility error occurred.
- **Cause:** Different library option versions are in use.
- **Action:** Check the option versions.

**`ERR-9110D`** · `0x9110d094` · `utERR_ABORT_INVALID_ATTR_OPTION` · [Back to contents](#contents)

- **Description:** Invalid attribute/option identifier : &lt;0%d&gt;.
- **Cause:** An invalid attribute/option identifier was used.
- **Action:** Send a bug report to the vendor.

**`ERR-9110E`** · `0x9110e095` · `utERR_ABORT_Unsupported_Feature` · [Back to contents](#contents)

- **Description:** Unsupported feature : &lt;0%s&gt;.
- **Cause:** This feature is not supported.
- **Action:** Do not use this feature.

**`ERR-9110F`** · `0x9110f096` · `utERR_ABORT_MsgLog_Init_Error` · [Back to contents](#contents)

- **Description:** Unable to initialize message log file.
- **Cause:** Unable to Initialize a message log file.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-91110`** · `0x91110097` · `utERR_ABORT_LockFile_Init_Error` · [Back to contents](#contents)

- **Description:** Unable to initialize file lock.[&lt;0%s&gt;].
- **Cause:** An attempt to initialize a file lock failed.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-91111`** · `0x91111098` · `utERR_ABORT_LockFile_Destroy_Error` · [Back to contents](#contents)

- **Description:** Unable to destroy file lock.[&lt;0%s&gt;].
- **Cause:** An attempt to destroy a file lock failed.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-91112`** · `0x91112099` · `utERR_ABORT_LockFile_Not_Exist` · [Back to contents](#contents)

- **Description:** File to be locked does not exist.[&lt;0%s&gt;].
- **Cause:** The file to be locked does not exist.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-91113`** · `0x9111309a` · `utERR_ABORT_FileLock_Hold_Error` · [Back to contents](#contents)

- **Description:** Could not hold a lock on a file.
- **Cause:** A lock on a file could not be held.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-91114`** · `0x9111409b` · `utERR_ABORT_FileLock_Release_Error` · [Back to contents](#contents)

- **Description:** Could not release a lock on a file.
- **Cause:** A lock on a file could not be released.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-91115`** · `0x9111509c` · `utERR_ABORT_Failed_To_Check_Server_Running` · [Back to contents](#contents)

- **Description:** Could not obtain server status; possible socket problem.
- **Cause:** The server status could not be determined.
- **Action:** Check for a socket problem.

**`ERR-91116`** · `0x9111609d` · `utERR_ABORT_PidFile_Failed_To_Check_Exist` · [Back to contents](#contents)

- **Description:** Unable to verify the existence of pid file : &lt;0%s&gt;.
- **Cause:** The existence of a pid file could not be verified.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-91117`** · `0x9111709e` · `utERR_ABORT_PidFile_Exist` · [Back to contents](#contents)

- **Description:** Pid file (&lt;0%s&gt;) exists.
- **Cause:** The pid file already exists.
- **Action:** Check the checkServer(xdbcheckServer for XDB) process and then run killCheckServer(xdbkillCheckServer for XDB). Alternatively, delete the pid file and run checkServer.

**`ERR-91118`** · `0x9111809f` · `utERR_ABORT_PidFile_Create_Error` · [Back to contents](#contents)

- **Description:** Unable to create the pid file [rc:&lt;0%d&gt;].
- **Cause:** The pid file could not be created.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-91119`** · `0x911190a0` · `utERR_ABORT_PidFile_Remove_Error` · [Back to contents](#contents)

- **Description:** Unable to remove the pid file [rc:&lt;0%d&gt;].
- **Cause:** The pid file could not be removed.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-9111A`** · `0x9111a0a1` · `utERR_ABORT_PidFile_Open_Error` · [Back to contents](#contents)

- **Description:** Unable to open the pid file [rc:&lt;0%d&gt;].
- **Cause:** The pid file could not be opened.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-9111B`** · `0x9111b0a2` · `utERR_ABORT_PidFile_Close_Error` · [Back to contents](#contents)

- **Description:** Unable to close pid file [rc:&lt;0%d&gt;].
- **Cause:** The pid file could not be closed.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-9111C`** · `0x9111c0a3` · `utERR_ABORT_PidFile_Read_Error` · [Back to contents](#contents)

- **Description:** pid structure read error [rc:&lt;0%d&gt;].
- **Cause:** The pid could not be read from the pid file.
- **Action:** Check that the path and filename are correct, that suitable permissions have been granted, and that the pid file is valid.

**`ERR-9111D`** · `0x9111d0a4` · `utERR_ABORT_PidFile_Write_Error` · [Back to contents](#contents)

- **Description:** pid structure write error [rc:&lt;0%d&gt;].
- **Cause:** The pid could not be written to the pid file.
- **Action:** Check that the path and filename are correct and that suitable permissions have been granted.

**`ERR-9111E`** · `0x9111e0a5` · `utERR_ABORT_Process_Kill_Error` · [Back to contents](#contents)

- **Description:** Unable to kill the process [pid:&lt;0%d&gt;].
- **Cause:** An attempt to kill a process failed.
- **Action:** Check whether the process has already been killed.

**`ERR-9111F`** · `0x9111f059` · `utERR_ABORT_Invalid_Value_errno` · [Back to contents](#contents)

- **Description:** Invalid data value (errno=&lt;0%d&gt;).
- **Cause:** The value of the data exceeds the valid range.
- **Action:** Check the data value.

**`ERR-91120`** · `0x911200a6` · `utERR_ABORT_FUNCTION_SEQUENCE_ERR` · [Back to contents](#contents)

- **Description:** Function sequence error.
- **Cause:** The order in which function calls were made is invalid.
- **Action:** Refer to the state transition table to determine the correct function call order.

**`ERR-91122`** · `0x911220a9` · `utERR_ABORT_NOT_EXIST_TABLESPACE_ERR` · [Back to contents](#contents)

- **Description:** The default tablespace for the user &lt;0%s&gt; does not exist.
- **Cause:** The tablespace that was set as the default for this user has been modified or deleted.
- **Action:** Set the default tablespace for this user and run aexport(xdbaexport for XDB) again.

**`ERR-91123`** · `0x91123056` · `utERR_ABORT_Port_Omit_Error` · [Back to contents](#contents)

- **Description:** No port number was specified.
- **Cause:** The -port option value was omitted.
- **Action:** Specify a port number for the port option and try again.

**`ERR-91124`** · `0x91124029` · `utERR_ABORT_GRACE_TIME_WARN` · [Back to contents](#contents)

- **Description:** The password will expire within &lt;0%d&gt; days.
- **Cause:** The user's account has expired and the password needs to be changed.
- **Action:** Change the user's password.

**`ERR-91125`** · `0x9112502a` · `utERR_ABORT_Num_Width_Error` · [Back to contents](#contents)

- **Description:** NumWidth option value out of range (&lt;0%d&gt; - &lt;1%d&gt;).
- **Cause:** An invalid numwidth was specified.
- **Action:** Check the numwidth.

**`ERR-91126`** · `0x9112602b` · `utERR_ABORT_INVALID_CONN_ATTR` · [Back to contents](#contents)

- **Description:** Invalid connection attribute pair: &lt;0%s&gt; = &lt;1%s&gt;.
- **Cause:** The connection attribute is invalid.
- **Action:** Check the connection attribute.

**`ERR-9112B`** · `0x9112b0aa` · `utERR_ABORT_Insufficient_Priv_Error` · [Back to contents](#contents)

- **Description:** Needs the CREATE TABLE privilege to analyze object dependencies.
- **Cause:** The user does not have the CREATE TABLE privilege to analyze object dependencies.
- **Action:** Grant the CREATE TABLE or CREATE ANY TABLE privileges to the user and re-execute aexport.

**`ERR-9112C`** · `0x9112c0ab` · `utERR_ABORT_Db_Charset_Fetch_Error` · [Back to contents](#contents)

- **Description:** Unable to fetch the database character set.
- **Cause:** Failed to fetch the database character set.
- **Action:** Set the -NLS_USE parameter or the ALTIBASE_NLS_USE environment variable and re-execute aexport.

**`ERR-9112D`** · `0x9112d0ac` · `utERR_ABORT_Repl_Offline_Log_Path_Fetch_Error` · [Back to contents](#contents)

- **Description:** Unable to fetch log directory paths for the replication &lt;0%s&gt; in offline mode.
- **Cause:** Failed to fetch log directory paths for the replication in offline mode.
- **Action:** This is possibly meta inconsistency. Contact DBVM support.

**`ERR-9112E`** · `0x9112e0a8` · `utERR_ABORT_DAEMON_SUPPORT_ERR` · [Back to contents](#contents)

- **Description:** The daemon process supports only tcp connection.
- **Cause:** The daemon process supports only tcp connection.
- **Action:** Please reconnect to the daemon process with tcp connection.

**`ERR-9112F`** · `0x9112f0ad` · `utERR_ABORT_INVALID_FMT` · [Back to contents](#contents)

- **Description:** Invalid file format.
- **Cause:** Failed to read from the profiling file.
- **Action:** Check the versions of the profiling file and the altiProfile tool.

**`ERR-91130`** · `0x911300ae` · `utERR_ABORT_FILE_OPEN` · [Back to contents](#contents)

- **Description:** Unable to open file (&lt;0%s&gt;).
- **Cause:** The path or filename is invalid.
- **Action:** Verify that the path and filename are correct and that you have read/write permission for the file.

**`ERR-91131`** · `0x911310af` · `utERR_ABORT_FILE_CLOSE` · [Back to contents](#contents)

- **Description:** Unable to close file (&lt;0%d&gt;).
- **Cause:** An invalid file handle was specified.
- **Action:** Memory corruption may occur. Check the error number and contact DBVM support.

**`ERR-91132`** · `0x911320b0` · `utERR_ABORT_INVALID_HANDLE` · [Back to contents](#contents)

- **Description:** Invalid Handle.
- **Cause:** NULL handle was specified.
- **Action:** Memory corruption may occur. Check the error number and contact DBVM support.

**`ERR-91133`** · `0x9113302c` · `utERR_ABORT_Exceed_Max_String` · [Back to contents](#contents)

- **Description:** String is too long. Maximum size is &lt;0%d&gt; characters.
- **Cause:** The string is longer than the maximum length.
- **Action:** Use a string shorter than the maximum length.

**`ERR-91134`** · `0x9113402d` · `utERR_ABORT_Failed_Open_Path` · [Back to contents](#contents)

- **Description:** Failed to open the path.(&lt;0%s&gt;: &lt;1%s&gt;).
- **Cause:** Either an invalid path was specified or you have insufficient persmission.
- **Action:** Verify that you have entered the correct path or that you have sufficient permission.

**`ERR-91135`** · `0x911350b1` · `utERR_ABORT_INVALID_ALTIWRAP_COMMAND` · [Back to contents](#contents)

- **Description:** Invalid command arguments.
- **Cause:** Invalid command arguments.
- **Action:** Verify that the command arguments are valid.

**`ERR-91136`** · `0x911360b2` · `utERR_ABORT_MEMORY_ALLOCATION` · [Back to contents](#contents)

- **Description:** Insufficient memory for PSM Query Encryption.
- **Cause:** Insufficient memory.
- **Action:** Verify that the system has enough available memory.

**`ERR-91137`** · `0x911370b3` · `utERR_ABORT_TOO_LONG_PATH_NAME` · [Back to contents](#contents)

- **Description:** The path name was too long; the maximum length is &lt;0%d&gt;.
- **Cause:** The path name was too long.
- **Action:** Shorten the path name.

**`ERR-91138`** · `0x9113802e` · `utERR_ABORT_Cancel_Not_Supported` · [Back to contents](#contents)

- **Description:** Canceling is not supported.
- **Cause:** The driver does not support the SQLCancel function.
- **Action:** Wait for the statement to be completed or close this session using ALTER DATABASE by another session.

**`ERR-91139`** · `0x9113902f` · `utERR_ABORT_Illegal_Format_String` · [Back to contents](#contents)

- **Description:** Illegal FORMAT String (&lt;0%s&gt;).
- **Cause:** An invalid format string was specified.
- **Action:** Retry again with a valid format string.

**`ERR-9113A`** · `0x9113a030` · `utERR_ABORT_Column_Not_Defined` · [Back to contents](#contents)

- **Description:** Column not defined (&lt;0%s&gt;).
- **Cause:** The specified column name was not defined.
- **Action:** Retry again with a valid column name.

**`ERR-9113B`** · `0x9113b066` · `utERR_ABORT_Param_Count_Mismatch` · [Back to contents](#contents)

- **Description:** Parameter count mismatch. Required=(&lt;0%d&gt;), INSERT statement=(&lt;1%s&gt;).
- **Cause:** The number of parameters in the INSERT statement is different from the number of table columns.
- **Action:** Check the form file.

**`ERR-9113C`** · `0x9113c08d` · `utERR_ABORT_Table_Not_Found_Error` · [Back to contents](#contents)

- **Description:** The table (&lt;0%s&gt;.&lt;1%s&gt;) specified in the configuration file does not exist on the &lt;2%s&gt; database.
- **Cause:** The specified table does not exist in the database.
- **Action:** Check to see if the specified table name located in the altiComp configuration file is correct.

**`ERR-9113D`** · `0x9113d035` · `utERR_ABORT_Failed_To_Cancel` · [Back to contents](#contents)

- **Description:** Cancel cannot be done at the moment.
- **Cause:** The cancel request cannot be accepted at the moment.
- **Action:** Wait until the statement is completed.

**`ERR-9113E`** · `0x9113e067` · `utERR_ABORT_Prefetch_Row_Error` · [Back to contents](#contents)

- **Description:** -prefetch_row option value out of range (&lt;0%d&gt; - &lt;1%d&gt;).
- **Cause:** An invalid PrefetchRow value was specified.
- **Action:** Check the PrefetchRow value.

**`ERR-9113F`** · `0x9113f036` · `utERR_ABORT_Failed_To_Sysdba_Connect_Remotely` · [Back to contents](#contents)

- **Description:** Unable to connect to deactivated DBVM by remotely using -sysdba option.
- **Cause:** The remote DBVM is not operating.
- **Action:** Try again after starting DBVM.

**`ERR-91140`** · `0x91140068` · `utERR_ABORT_Async_Prefetch_Auto_Warning` · [Back to contents](#contents)

- **Description:** Unable to run auto tuning due to the CLI restriction. '-async_prefetch on' will be automatically applied.
- **Cause:** The auto tuning is only supported on Linux environment.
- **Action:** '-async_prefetch on' is automatically applied on operating systems other than Linux to execute an iloader out command. However, '-async_prefetch on' should be specified whether or not to display a warning.

**`ERR-91141`** · `0x91141037` · `utERR_ABORT_PrefetchRows_Error` · [Back to contents](#contents)

- **Description:** PrefetchRows option value out of range (&lt;0%d&gt; - &lt;1%d&gt;).
- **Cause:** An invalid PrefetchRows value was specified.
- **Action:** Check the PrefetchRows value.

**`ERR-91142`** · `0x91142038` · `utERR_ABORT_AsyncPrefetch_Auto_Warning` · [Back to contents](#contents)

- **Description:** Unable to run auto tuning due to the CLI restriction. 'AsyncPrefetch on' will be automatically applied.
- **Cause:** The auto tuning is only supported on Linux environment.
- **Action:** 'AsyncPrefetch on' is automatically applied on operating systems other than Linux. However, 'AsyncPrefetch on' should be specified whether or not to display a warning.

**`ERR-91143`** · `0x9114308e` · `utERR_ABORT_AUDIT_DB_Error` · [Back to contents](#contents)

- **Description:** Error occurred on the database while processing LOB data. (&lt;0%s&gt;).
- **Cause:** The specified error returned from the database.
- **Action:** Send a bug report to the vendor.

**`ERR-91144`** · `0x9114406c` · `utERR_ABORT_DbmsMetadata_No_Exist_Error` · [Back to contents](#contents)

- **Description:** DBMS_METADATA package does not exist.
- **Cause:** DBMS_METADATA package does not exist.
- **Action:** Create the DBMS_METADATA pacakge with dbms_metadata.sql and dbms_metadata.plb in the $ALTIBASE_HOME/packages directory.

**`ERR-91145`** · `0x91145039` · `utERR_ABORT_Open_Altibase_Properties_FileError` · [Back to contents](#contents)

- **Description:** Unable to open altibase.properties file.
- **Cause:** The altibase.properties file has not been found.
- **Action:** Check altibase.properties file.

**`ERR-91146`** · `0x9114603a` · `utERR_ABORT_FilePerm_OutOfRange_Error` · [Back to contents](#contents)

- **Description:** File permission value is out of range (&lt;0%s&gt;=&lt;1%s&gt;).
- **Cause:** File permission value is out of range.
- **Action:** Use valid file permission value.

**`ERR-91147`** · `0x9114703b` · `utERR_ABORT_Option_No_Value_Error` · [Back to contents](#contents)

- **Description:** No value specified for the option (&lt;0%s&gt;).
- **Cause:** Option value was not specified.
- **Action:** Specify option value.

**`ERR-91148`** · `0x9114803c` · `utERR_ABORT_Option_Invalid_Value_Error` · [Back to contents](#contents)

- **Description:** Invalid option value specified (&lt;0%s&gt; &lt;1%s&gt;).
- **Cause:** Invalid option value was specified.
- **Action:** Use valid option value.

**`ERR-92001`** · `0x92001000` · `utERR_IGNORE_NoError` · [Back to contents](#contents)

- **Description:** No UT module error.
- **Cause:** This is not an error.
- **Action:** You can safely ignore this error message.

### 4.12. ST

Service types, mathematical functions, and calculations. Module codes start with `0xA`.

In this section, description, cause, and action are separate fields; entries are formatted as vertical cards.

**`ERR-A0003`** · `0xa0003002` · `stERR_FATAL_MEMORY_SHORTAGE` · [Back to contents](#contents)

- **Description:** Out of memory.
- **Cause:** The system has run out of available memory.
- **Action:** Verify that the system has sufficient memory.

**`ERR-A0005`** · `0xa0005003` · `stERR_FATAL_INCOMPATIBLE_TYPE` · [Back to contents](#contents)

- **Description:** Incompatible data type &lt;0%s&gt;.
- **Cause:** Incompatible data type.
- **Action:** Check the compatibility between data types.

**`ERR-A0031`** · `0xa003102b` · `stERR_FATAL_COLUMN_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Unable to find a column.
- **Cause:** The requested column does not exist or was specified incorrectly.
- **Action:** Verify that the column being looked for is valid.

**`ERR-A1002`** · `0xa1002001` · `stERR_ABORT_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Not applicable.
- **Cause:** This error occurs due to a logical programming error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-A1007`** · `0xa1007004` · `stERR_ABORT_LANGUAGE_MODULE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Language module &lt;0%s&gt; not found.
- **Cause:** The requested language module is missing or not loaded.
- **Action:** Verify the language module name and availability.

**`ERR-A1008`** · `0xa1008005` · `stERR_ABORT_DATATYPE_MODULE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Data type module &lt;0%s&gt; not found.
- **Cause:** The data type module was not found.
- **Action:** Verify the data type and the availability of the corresponding module.

**`ERR-A1009`** · `0xa1009006` · `stERR_ABORT_CONVERSION_MODULE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Conversion module &lt;0%s&gt; not found.
- **Cause:** The conversion module was not found.
- **Action:** Verify the compatibility of the data types and the availability of the conversion module.

**`ERR-A100A`** · `0xa100a007` · `stERR_ABORT_FUNCTION_MODULE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** Function module &lt;0%s&gt; not found.
- **Cause:** The function module was not found.
- **Action:** Verify the function name and the availability of its module.

**`ERR-A100B`** · `0xa100b008` · `stERR_ABORT_INVALID_FUNCTION_ARGUMENT` · [Back to contents](#contents)

- **Description:** Invalid number of arguments for a function.
- **Cause:** The function received an invalid number of arguments.
- **Action:** Check the number of arguments for the function.

**`ERR-A100C`** · `0xa100c009` · `stERR_ABORT_CONVERSION_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Conversion not applicable.
- **Cause:** Conversion is not defined for the specified data types.
- **Action:** Check the compatibility between data types.

**`ERR-A100D`** · `0xa100d00a` · `stERR_ABORT_INVALID_LENGTH` · [Back to contents](#contents)

- **Description:** Invalid length of the data type.
- **Cause:** The data type has an invalid length.
- **Action:** Check the length of the data type.

**`ERR-A100E`** · `0xa100e00b` · `stERR_ABORT_INVALID_PRECISION` · [Back to contents](#contents)

- **Description:** Invalid precision of the data type.
- **Cause:** The data type has an invalid precision.
- **Action:** Check the precision of the data type.

**`ERR-A100F`** · `0xa100f00c` · `stERR_ABORT_INVALID_SCALE` · [Back to contents](#contents)

- **Description:** Invalid scale of the data type.
- **Cause:** The data type has an invalid scale.
- **Action:** Check the scale of the data type.

**`ERR-A1010`** · `0xa101000d` · `stERR_ABORT_VALUE_OVERFLOW` · [Back to contents](#contents)

- **Description:** Value overflow.
- **Cause:** The calculation result exceeds the range of the data type.
- **Action:** Change the value or data type.

**`ERR-A1011`** · `0xa101100e` · `stERR_ABORT_INVALID_LITERAL` · [Back to contents](#contents)

- **Description:** Invalid literal.
- **Cause:** The literal does not match the expected syntax or data type.
- **Action:** Check the constant indicating the data type.

**`ERR-A1013`** · `0xa101300f` · `stERR_ABORT_STACK_OVERFLOW` · [Back to contents](#contents)

- **Description:** Calculation stack overflow.
- **Cause:** The calculation stack overflowed because the expression is too deep or complex.
- **Action:** Alter the calculation stack size using the ALTER SESSION statement.

**`ERR-A1014`** · `0xa1014010` · `stERR_ABORT_NOT_AGGREGATION` · [Back to contents](#contents)

- **Description:** The function is not an aggregate function.
- **Cause:** ALL or DISTINCT is used with a function that is not an aggregate function.
- **Action:** Remove the ALL or DISTINCT keyword.

**`ERR-A1016`** · `0xa1016011` · `stERR_ABORT_DIVIDE_BY_ZERO` · [Back to contents](#contents)

- **Description:** Division by zero.
- **Cause:** The expression attempts to divide a number by zero.
- **Action:** Determine whether an attempt to divide a number by zero is being made.

**`ERR-A1017`** · `0xa1017012` · `stERR_ABORT_ARGUMENT_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** The argument is not applicable.
- **Cause:** The argument is not applicable to the function.
- **Action:** Change the argument so that it falls within the valid range.

**`ERR-A1018`** · `0xa1018013` · `stERR_ABORT_NOT_SUPPORTED_OBJECT_TYPE` · [Back to contents](#contents)

- **Description:** The specified object type is not currently supported.
- **Cause:** The requested object type is not available in the current implementation.
- **Action:** For geometry types, only the POINT type is currently supported.

**`ERR-A1019`** · `0xa1019014` · `stERR_ABORT_OBJECT_TYPE_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Inapplicable object type.
- **Cause:** The specified object type is not applicable to the function.
- **Action:** Check the object type.

**`ERR-A101A`** · `0xa101a015` · `stERR_ABORT_INVALID_WKT` · [Back to contents](#contents)

- **Description:** Error parsing well-known-text.
- **Cause:** The specified well-known-text is not correct.
- **Action:** Check the well-known-text.

**`ERR-A101B`** · `0xa101b016` · `stERR_ABORT_TO_CHAR_MAX_PRECISION` · [Back to contents](#contents)

- **Description:** The value exceeds the maximum precision ( &lt;0%d&gt; ) of the format.
- **Cause:** Maximum precision of format exceeded.
- **Action:** Check the size of format string.

**`ERR-A101C`** · `0xa101c017` · `stERR_ABORT_VALIDATE_INVALID_VALUE` · [Back to contents](#contents)

- **Description:** Invalid data value.
- **Cause:** The value of the data exceeds the logical value scope.
- **Action:** Check the data value.

**`ERR-A101D`** · `0xa101d018` · `stERR_ABORT_VALIDATE_INVALID_LENGTH` · [Back to contents](#contents)

- **Description:** Invalid data length.
- **Cause:** The length of the data exceeds the valid scope.
- **Action:** Check the length of the data.

**`ERR-A101E`** · `0xa101e019` · `stERR_ABORT_CODING_INVALID_FMT` · [Back to contents](#contents)

- **Description:** Invalid coding format.
- **Cause:** The compiled coding format is not valid.
- **Action:** Check the compiled format.

**`ERR-A101F`** · `0xa101f01a` · `stERR_ABORT_CODING_DATA_FMT_MISMATCH` · [Back to contents](#contents)

- **Description:** Mismatched data and format.
- **Cause:** The data string does not match the specified format.
- **Action:** Check the data string.

**`ERR-A1020`** · `0xa102001b` · `stERR_ABORT_INVALID_LITERAL_AFTER_ESCAPE` · [Back to contents](#contents)

- **Description:** Missing or invalid literal following the escape character.
- **Cause:** Either '%' or '_' must follow the escape character.
- **Action:** Check the LIKE predicate.

**`ERR-A1021`** · `0xa102101c` · `stERR_ABORT_INVALID_ESCAPE` · [Back to contents](#contents)

- **Description:** Invalid escape literal.
- **Cause:** The length of the escape is greater than one. The escape literal is invalid.
- **Action:** Check the escape character in the LIKE predicate.

**`ERR-A1022`** · `0xa102201d` · `stERR_ABORT_INVALID_DATE` · [Back to contents](#contents)

- **Description:** Invalid date literal.
- **Cause:** The text to be converted to a date type is invalid.
- **Action:** Check the arguments for the date conversion function.

**`ERR-A1023`** · `0xa102301e` · `stERR_ABORT_INVALID_YEAR` · [Back to contents](#contents)

- **Description:** Invalid year.
- **Cause:** The year part of the date literal is invalid or out of range.
- **Action:** Check the arguments for the date conversion function.

**`ERR-A1024`** · `0xa102401f` · `stERR_ABORT_INVALID_MONTH` · [Back to contents](#contents)

- **Description:** Invalid month.
- **Cause:** The month part of the date literal is invalid or out of range.
- **Action:** Check the arguments for the date conversion function.

**`ERR-A1025`** · `0xa1025020` · `stERR_ABORT_INVALID_DAY` · [Back to contents](#contents)

- **Description:** Invalid day.
- **Cause:** The day part of the date literal is invalid or out of range.
- **Action:** Check the arguments for the date conversion function.

**`ERR-A1026`** · `0xa1026021` · `stERR_ABORT_INVALID_HOUR` · [Back to contents](#contents)

- **Description:** Invalid hour.
- **Cause:** The hour part of the date literal is invalid or out of range.
- **Action:** Check the arguments for the date conversion function.

**`ERR-A1027`** · `0xa1027022` · `stERR_ABORT_INVALID_MINUTE` · [Back to contents](#contents)

- **Description:** Invalid minutes.
- **Cause:** The minutes part of the date literal is invalid or out of range.
- **Action:** Check the arguments for the date conversion function.

**`ERR-A1028`** · `0xa1028023` · `stERR_ABORT_INVALID_SECOND` · [Back to contents](#contents)

- **Description:** Invalid seconds.
- **Cause:** The seconds part of the date literal is invalid or out of range.
- **Action:** Check the arguments for the date conversion function.

**`ERR-A1029`** · `0xa1029024` · `stERR_ABORT_INVALID_MICROSECOND` · [Back to contents](#contents)

- **Description:** Invalid microseconds.
- **Cause:** The microseconds part of the date literal is invalid or out of range.
- **Action:** Check the arguments for the date conversion function.

**`ERR-A102B`** · `0xa102b025` · `stERR_ABORT_INVALID_DIGEST_ALGORITHM` · [Back to contents](#contents)

- **Description:** Invalid digest algorithm.
- **Cause:** The digest algorithm name is unknown.
- **Action:** Check the second argument on the digest function.

**`ERR-A102C`** · `0xa102c026` · `stERR_ABORT_ARGUMENT_VALUE_OUT_OF_RANGE` · [Back to contents](#contents)

- **Description:** The argument '&lt;0%d&gt;' is out of range.
- **Cause:** The argument value is outside the allowed range.
- **Action:** Check the argument value.

**`ERR-A102D`** · `0xa102d027` · `stERR_ABORT_DATEDIFF_OUT_OF_RANGE_IN_SECOND` · [Back to contents](#contents)

- **Description:** The interval between startdate and enddate exceeded 68 years.
- **Cause:** If the date field name is 'SECOND', the interval between startdate and enddate must be less than 68 years.
- **Action:** Check the values of startdate and enddate.

**`ERR-A102E`** · `0xa102e028` · `stERR_ABORT_DATEDIFF_OUT_OF_RANGE_IN_MICROSECOND` · [Back to contents](#contents)

- **Description:** The interval between startdate and enddate exceeded 30 days.
- **Cause:** If the date field name is 'MICROSECOND', the interval between startdate and enddate must be less than 30 days.
- **Action:** Check the values of startdate and enddate.

**`ERR-A102F`** · `0xa102f029` · `stERR_ABORT_INVALID_SIZE_OF_SECOND_AND_MICROSECOND` · [Back to contents](#contents)

- **Description:** The values of SSSSSSSS must be a number of eight digits.
- **Cause:** The values of SSSSSSSS is smaller than eight digits.
- **Action:** Check the value of SSSSSSSS.

**`ERR-A1030`** · `0xa103002a` · `stERR_ABORT_INVALID_CHARACTER` · [Back to contents](#contents)

- **Description:** Invalid character use.
- **Cause:** An invalid character is being used.
- **Action:** Verify that every character in the input string is a valid character.

**`ERR-A1032`** · `0xa103202c` · `stERR_ABORT_TRAVERSE_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Unable to traverse.
- **Cause:** The traverse could not be executed.
- **Action:** Verify that the traverse is valid.

**`ERR-A1033`** · `0xa103302d` · `stERR_ABORT_INVALID_BYTE_ORDER` · [Back to contents](#contents)

- **Description:** Invalid byte order information.
- **Cause:** Byte order is invalid.
- **Action:** Verify the validity of the byte order.

**`ERR-A1034`** · `0xa103402e` · `stERR_ABORT_INVALID_FUNCTION_PRECISION` · [Back to contents](#contents)

- **Description:** Invalid function precision.
- **Cause:** The function precision is not valid.
- **Action:** Verify the validity of the function precision.

**`ERR-A1035`** · `0xa103502f` · `stERR_ABORT_INVALID_BUFFER_DISTANCE` · [Back to contents](#contents)

- **Description:** Invalid distance value for the buffer function.
- **Cause:** The distance value for the buffer function is outside the allowed range.
- **Action:** Verify the validity of the distance value for the buffer function.

**`ERR-A1036`** · `0xa1036030` · `stERR_ABORT_INVALID_RELATE_PATTERN` · [Back to contents](#contents)

- **Description:** Invalid pattern of the relate function.
- **Cause:** The relate function pattern does not match the required format.
- **Action:** Verify that values matching '*TF012' are set, and that the pattern length is 9.

**`ERR-A1037`** · `0xa1037031` · `stERR_ABORT_STNMR_DUMP_EMPTY_OBJECT` · [Back to contents](#contents)

- **Description:** Empty dump object.
- **Cause:** You did not specify a dump object for the dump table.
- **Action:** Specify a dump object for the dump table.

**`ERR-A1038`** · `0xa1038032` · `stERR_ABORT_STNMR_INVALID_DUMP_OBJECT` · [Back to contents](#contents)

- **Description:** Invalid dump object.
- **Cause:** The object is not valid for the dump table.
- **Action:** Use a valid dump object for the dump table.

**`ERR-A1039`** · `0xa1039033` · `stERR_ABORT_OBJECT_BUFFER_OVERFLOW` · [Back to contents](#contents)

- **Description:** Object buffer overflow.
- **Cause:** The object buffer is too small for the current operation.
- **Action:** Use the ALTER SESSION/SYSTEM SET ST_OBJECT_BUFFER_SIZE statement or the ST_OBJECT_BUFFER_SIZE hint to increase the object buffer size.

**`ERR-A103A`** · `0xa103a034` · `stERR_ABORT_OBJECT_INTEGRITY_VIOLATION` · [Back to contents](#contents)

- **Description:** Object integrity violation.
- **Cause:** The geometry object failed an integrity check.
- **Action:** Verify that a valid object is being used.

**`ERR-A103B`** · `0xa103b035` · `stERR_ABORT_RING_POINT_COUNT_LESS_THAN_4` · [Back to contents](#contents)

- **Description:** The ring (&lt;0%d&gt;) has less than 4 points.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A103C`** · `0xa103c036` · `stERR_ABORT_NOT_CLOSED_RING` · [Back to contents](#contents)

- **Description:** The ring (&lt;0%d&gt;) is not closed.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A103D`** · `0xa103d037` · `stERR_ABORT_OBJECT_SIZE` · [Back to contents](#contents)

- **Description:** The size of the object is incorrect.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A103E`** · `0xa103e038` · `stERR_ABORT_RING_BOUND_CROSS` · [Back to contents](#contents)

- **Description:** The ring &lt;0%d&gt; and ring &lt;1%d&gt; bounds cross.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A103F`** · `0xa103f039` · `stERR_ABORT_POLYGON_HAS_MULTI_EXTERNAL_RING` · [Back to contents](#contents)

- **Description:** The external ring does not include the internal ring &lt;0%d&gt;.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A1040`** · `0xa104003a` · `stERR_ABORT_LINE_POINT_COUNT` · [Back to contents](#contents)

- **Description:** The point count of a line is less than 2.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A1041`** · `0xa104103b` · `stERR_ABORT_LINE_POINT_SAME` · [Back to contents](#contents)

- **Description:** A line has only two points with the same value.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A1042`** · `0xa104203c` · `stERR_ABORT_RING_LINE_COUNT` · [Back to contents](#contents)

- **Description:** A ring has less than three lines.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A1043`** · `0xa104303d` · `stERR_ABORT_RING_ZERO_AREA` · [Back to contents](#contents)

- **Description:** The area of a ring is zero.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A1044`** · `0xa104403e` · `stERR_ABORT_RING_LINE_CROSS` · [Back to contents](#contents)

- **Description:** A ring has crossing lines.
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A1045`** · `0xa104503f` · `stERR_ABORT_POLYGON_INTERSECTS` · [Back to contents](#contents)

- **Description:** A multipolygon has intersecting polygons : (polygon:&lt;0%d&gt;, ring:&lt;1%d&gt;), (polygon:&lt;2%d&gt;, ring:&lt;3%d&gt;).
- **Cause:** Object integrity violation.
- **Action:** Verify that a valid object is being used.

**`ERR-A1046`** · `0xa1046040` · `stERR_ABORT_INVALID_WKB` · [Back to contents](#contents)

- **Description:** Error parsing well-known-binary.
- **Cause:** The specified well-known-binary is not correct.
- **Action:** Check the well-known-binary.

**`ERR-A1047`** · `0xa1047041` · `stERR_ABORT_INVALID_OBJECT_IN_GEOMCOLLECTION` · [Back to contents](#contents)

- **Description:** The type &lt;0%d&gt; of object &lt;1%d&gt; in the geometry collection is not valid.
- **Cause:** The specified well-known-binary is not correct.
- **Action:** Check the well-known-binary.

**`ERR-A1048`** · `0xa1048042` · `stERR_ABORT_INVALID_STORED_DATA_LENGTH` · [Back to contents](#contents)

- **Description:** The data saved in the DBMS are not the expected length.
- **Cause:** The disk page is broken or the meta table has invalid data.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-A1049`** · `0xa1049043` · `stERR_ABORT_INVALID_POLYGON` · [Back to contents](#contents)

- **Description:** Invalid Polygon.
- **Cause:** An attempt was made to perform an operation on an invalid polygon.
- **Action:** Check the structure of the polygon and try again.

**`ERR-A104A`** · `0xa104a044` · `stERR_ABORT_UNKNOWN_POLYGON` · [Back to contents](#contents)

- **Description:** Unverified Polygon.
- **Cause:** An attempt was made to perform an operation on a polygon that has not been verified.
- **Action:** Insert the Polygon again, or perform a validity check on the polygon.

**`ERR-A104B`** · `0xa104b045` · `stERR_ABORT_UNEXPECTED_ERROR` · [Back to contents](#contents)

- **Description:** Unexpected error: &lt;0%s&gt;: &lt;1%s&gt;.
- **Cause:** This error occurs due to a logical programming error.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-A104C`** · `0xa104c046` · `stERR_ABORT_INVALID_POINTS` · [Back to contents](#contents)

- **Description:** Invalid combination of identical points.
- **Cause:** Two or more points in the geometry object that must have different values have the same values.
- **Action:** Ensure that the geometry object is valid.

**`ERR-A104D`** · `0xa104d047` · `stERR_ABORT_INVALID_GEOMETRY` · [Back to contents](#contents)

- **Description:** Invalid Geometry.
- **Cause:** An attempt was made to perform an operation on an invalid geometry object.
- **Action:** Ensure that the geometry object is valid.

**`ERR-A104E`** · `0xa104e048` · `stERR_ABORT_INVALID_SRID` · [Back to contents](#contents)

- **Description:** The Spatial Reference ID(SRID) is incorrect.
- **Cause:** The Spatial Reference ID(SRID) of the geometry column is different from the input SRID.
- **Action:** Verify the input Spatial Reference ID(SRID).

**`ERR-A104F`** · `0xa104f049` · `stERR_ABORT_MIXED_SRID` · [Back to contents](#contents)

- **Description:** Operation on mixed SRID geometries. (&lt;0%d&gt;: &lt;1%d&gt;).
- **Cause:** SRIDs of the geometries are mixed.
- **Action:** Ensure that all geometries in the operation have the same SRID.

**`ERR-A1050`** · `0xa105004a` · `stERR_ABORT_UNKNOWN_SRID` · [Back to contents](#contents)

- **Description:** Unknown Spatial Reference ID (&lt;0%d&gt;).
- **Cause:** The Spatial Reference ID(SRID) was not found.
- **Action:** Verify the input Spatial Reference ID(SRID).

**`ERR-A1051`** · `0xa105104b` · `stERR_ABORT_PROJ4_INIT_FAILED` · [Back to contents](#contents)

- **Description:** Failed to initialize PROJ4 library (&lt;0%s&gt;, &lt;1%d&gt;, &lt;2%d&gt;).
- **Cause:** Failed to initialize PROJ4 library.
- **Action:** Verify the input arguments.

**`ERR-A1052`** · `0xa105204c` · `stERR_ABORT_PROJ4_TRANSFORM_FAILED` · [Back to contents](#contents)

- **Description:** Failed to PROJ4 transform (&lt;0%s&gt;).
- **Cause:** Failed to PROJ4 transform.
- **Action:** Verify the input arguments.

**`ERR-A1053`** · `0xa105304d` · `stERR_ABORT_INVALID_GEOMETRY_MADEBY_GEOMFROMWKB` · [Back to contents](#contents)

- **Description:** Invalid Geometry(&lt;0%s&gt;).
- **Cause:** An attempt was made to perform an operation on an invalid geometry.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-A2000`** · `0xa2000000` · `stERR_IGNORE_NOERROR` · [Back to contents](#contents)

- **Description:** Ignore this message.
- **Cause:** This is not an error.
- **Action:** Ignore this message.
### 4.13. DK

Database Link: connections to external DBMSs and data exchange. Module codes start with `0xC`.

**`ERR-C000F`** · `0xc000f00f` · `dkERR_FATAL_ThrMutexInit` · [Back to contents](#contents)

- **Description:** Unable to initialize a mutex.
- **Cause:** The system failed to initialize a mutex.
- **Action:** Check the error number in the trace log and contact your operating system engineer.

**`ERR-C002D`** · `0xc002d02d` · `dkERR_FATAL_DK_FAILED` · [Back to contents](#contents)

- **Description:** A fatal error occurred!! This error is very critical.
- **Cause:** Undefined error.
- **Action:** Please send a bug report to the vendor.

**`ERR-C1000`** · `0xc1000000` · `dkERR_ABORT_NotSupportOperation` · [Back to contents](#contents)

- **Description:** Not supported operation.
- **Cause:** The current operation isn't supported yet.
- **Action:** Verify that the current operation is valid.

**`ERR-C1001`** · `0xc1001001` · `dkERR_ABORT_MEMORY_ALLOCATION` · [Back to contents](#contents)

- **Description:** Insufficient memory for Database Link.
- **Cause:** The memory manager could not allocate sufficient memory for the query processor.
- **Action:** Verify that the system has sufficient memory.

**`ERR-C1002`** · `0xc1002002` · `dkERR_ABORT_DK_FUNCTION_NOT_ALLOWED` · [Back to contents](#contents)

- **Description:** This function is executable only in an execute procedure/function statement.
- **Cause:** The function was called in DML.
- **Action:** Use this function only in an EXECUTE statement.

**`ERR-C1003`** · `0xc1003003` · `dkERR_ABORT_DK_MISMATCHED_COLUMN_TYPE` · [Back to contents](#contents)

- **Description:** Type mismatched column type and return type.
- **Cause:** The column type and return type do not match.
- **Action:** Check the column specification.

**`ERR-C1004`** · `0xc1004004` · `dkERR_ABORT_DK_UNSUPPORTED_COLUMN_TYPE` · [Back to contents](#contents)

- **Description:** Not supported column type of remote database.
- **Cause:** The column type is unsupported.
- **Action:** Check the column specification of database link.

**`ERR-C1005`** · `0xc1005005` · `dkERR_ABORT_DK_PARSING_DBLINK_CONF_FAILED` · [Back to contents](#contents)

- **Description:** Cannot parse dblink.conf - &lt;0%s&gt;.
- **Cause:** The dblink.conf file could not be parsed.
- **Action:** Check the dblink.conf file.

**`ERR-C1006`** · `0xc1006006` · `dkERR_ABORT_DK_OPEN_DBLINK_CONF_FAILED` · [Back to contents](#contents)

- **Description:** Cannot open dblink.conf.
- **Cause:** The dblink.conf file could not be opened.
- **Action:** Check the dblink.conf file.

**`ERR-C1007`** · `0xc1007007` · `dkERR_ABORT_DK_NO_HOME_DIRECTORY` · [Back to contents](#contents)

- **Description:** The 'ALTIBASE_HOME' environment must be set.
- **Cause:** The environment variable 'ALTIBASE_HOME' is not set.
- **Action:** Check the environment variable 'ALTIBASE_HOME'.

**`ERR-C1008`** · `0xc1008008` · `dkERR_ABORT_DKM_SESSION_INIT_FAILED` · [Back to contents](#contents)

- **Description:** Failed to initialize a linker data session (Session Id:&lt;0%d&gt;).
- **Cause:** The number of linker data sessions is full.
- **Action:** Check the number of sessions from performance view.

**`ERR-C1009`** · `0xc1009009` · `dkERR_ABORT_DKM_GTX_PREPARE_PHASE_FAILED` · [Back to contents](#contents)

- **Description:** Remote atomic transaction in prepare phase failed.
- **Cause:** There is a network problem or protocol version inconsistency between DBVM and the AltiLinker process.
- **Action:** Check the network or product version.

**`ERR-C100A`** · `0xc100a00a` · `dkERR_ABORT_DKM_GTX_COMMIT_PHASE_FAILED` · [Back to contents](#contents)

- **Description:** Remote atomic transaction in commit phase failed.
- **Cause:** There is a network problem or protocol version inconsistency between DBVM and the AltiLinker process.
- **Action:** Check the number of sessions from performance views.

**`ERR-C100B`** · `0xc100b00b` · `dkERR_ABORT_DK_INVALID_TX_LEVEL` · [Back to contents](#contents)

- **Description:** Invalid atomic transaction level value for remote transaction.
- **Cause:** An invalid atomic transaction level is set.
- **Action:** Check this transaction information from performance view.

**`ERR-C100C`** · `0xc100c00c` · `dkERR_ABORT_DKM_GTX_ROLLBACK_IMPOSSIBLE` · [Back to contents](#contents)

- **Description:** Cannot rollback the remote transaction.
- **Cause:** The remote server currently has the autocommit mode set to ��On��.
- **Action:** Check the atomic transaction level and the auto-commit mode of the remote server.

**`ERR-C100D`** · `0xc100d00d` · `dkERR_ABORT_DKT_ROLLBACK_FAILED` · [Back to contents](#contents)

- **Description:** Failed to rollback the remote transaction.
- **Cause:** There is a network problem or protocol version inconsistency between DBVM and the AltiLinker process.
- **Action:** Check the network or product version.

**`ERR-C100E`** · `0xc100e00e` · `dkERR_ABORT_DKT_GLOBAL_COORDINATOR_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The global coordinator does not exist.
- **Cause:** A global transaction can not be handled from an invalid transaction ID.
- **Action:** Check the transaction information using performance views.

**`ERR-C1010`** · `0xc1010010` · `dkERR_ABORT_DKM_INVALID_DBLINK` · [Back to contents](#contents)

- **Description:** Unable to find a database link.
- **Cause:** A database link is removed or the wrong database link name is used.
- **Action:** Verify that the correct database link name is being used through the use of performance views.

**`ERR-C1011`** · `0xc1011011` · `dkERR_ABORT_DKM_INVALID_REMOTE_STMT` · [Back to contents](#contents)

- **Description:** Unable to find a remote statemtent.
- **Cause:** The remote statement has finished processing.
- **Action:** Check the remote statement information using performance views.

**`ERR-C1012`** · `0xc1012012` · `dkERR_ABORT_DKT_INVALID_REMOTE_TX` · [Back to contents](#contents)

- **Description:** Unable to find a remote transaction.
- **Cause:** The remote transaction has finished processing.
- **Action:** Check the remote transaction information using performance views.

**`ERR-C1013`** · `0xc1013013` · `dkERR_ABORT_DKM_COMMIT_FAILED` · [Back to contents](#contents)

- **Description:** Failed to commit a remote transaction.
- **Cause:** A network problem occurred.
- **Action:** Check the transaction or session information using performance views, and consider using 'commit force'.

**`ERR-C1014`** · `0xc1014014` · `dkERR_ABORT_DKM_ROLLBACK_IMPOSSIBLE` · [Back to contents](#contents)

- **Description:** Unable to rollback remote transaction.
- **Cause:** The autocommit mode is not set correctly, or the atomic transaction level is set to 'remote statement execution level.'.
- **Action:** Check the auto-commit mode or atomic transaction level.

**`ERR-C1015`** · `0xc1015015` · `dkERR_ABORT_DKM_DBLINK_ALREADY_EXIST` · [Back to contents](#contents)

- **Description:** Database link already exists.
- **Cause:** A database link already exists.
- **Action:** Check the database link information using performance views.

**`ERR-C1016`** · `0xc1016016` · `dkERR_ABORT_DKM_INVALID_USER_MODE` · [Back to contents](#contents)

- **Description:** Invalid user mode.
- **Cause:** An input value for user mode is invalid.
- **Action:** Check if the input value for the user mode is set to 'PUBLIC' or 'PRIVATE'.

**`ERR-C1017`** · `0xc1017017` · `dkERR_ABORT_DKS_ALLOC_LINK` · [Back to contents](#contents)

- **Description:** [Network] Failed to allocate a communication link.
- **Cause:** Failed to create a llink object due to insufficient memory.
- **Action:** Check the error number in the trace log and take appropriate action.

**`ERR-C1018`** · `0xc1018018` · `dkERR_ABORT_DKS_ALLOC_CM_BLOCK` · [Back to contents](#contents)

- **Description:** [Network] Failed to allocate a communication block.
- **Cause:** Failed to allocate a memory buffer for network communication.
- **Action:** Check the error number in the trace log and take appropriate action.

**`ERR-C1019`** · `0xc1019019` · `dkERR_ABORT_DKS_SHUTDOWN_LINK` · [Back to contents](#contents)

- **Description:** [Network] Failed to shutdown a communication link.
- **Cause:** The other party closed the socket before the network was shut down.
- **Action:** You may safely ignore this error.

**`ERR-C101A`** · `0xc101a01a` · `dkERR_ABORT_DKS_CLOSE_LINK` · [Back to contents](#contents)

- **Description:** [Network] Failed to close a communication link.
- **Cause:** The network socket was closed.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-C101B`** · `0xc101b01b` · `dkERR_ABORT_DKS_FREE_CM_BLOCK` · [Back to contents](#contents)

- **Description:** [Network] Failed to free a communication read or write block.
- **Cause:** An allocated memory buffer was freed.
- **Action:** Check the error number and take the appropriate action.

**`ERR-C101C`** · `0xc101c01c` · `dkERR_ABORT_DKS_FREE_LINK` · [Back to contents](#contents)

- **Description:** [Network] Failed to free a communication link.
- **Cause:** A created link object was freed.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-C101D`** · `0xc101d01d` · `dkERR_ABORT_DKO_DBLINK_IS_BEING_USED` · [Back to contents](#contents)

- **Description:** Database link already being used.
- **Cause:** An attempt was made to shut down the database link while it was being used by another session.
- **Action:** Check the performance view for dynamic database link information.

**`ERR-C101E`** · `0xc101e01e` · `dkERR_ABORT_DKO_DBLINK_ALREADY_EXIST` · [Back to contents](#contents)

- **Description:** Database link name already exists.
- **Cause:** There was an attempt to create a database link with a name that already exists.
- **Action:** Check the meta table and verify that the database link name does not conflict with an existing object.

**`ERR-C101F`** · `0xc101f01f` · `dkERR_ABORT_DKA_ACCESS_LINKER_EXEC_FILE` · [Back to contents](#contents)

- **Description:** Unable to get the Altilinker process execution file.
- **Cause:** An AltiLinker process execution file does not exist or the wrong file path is used.
- **Action:** Can not find or access 'ALTIBASE_HOME/bin/altilinker.jar' file.

**`ERR-C1020`** · `0xc1020020` · `dkERR_ABORT_DKA_FORK_EXEC_LINKER_PROCESS` · [Back to contents](#contents)

- **Description:** Unable to execute Altilinker process.
- **Cause:** Failed to start the AltiLinker process.
- **Action:** Check whether JAVA_HOME is specified, or whether you have the execute privilege, or whether there are too many symbolic links. - If none of the above are wrong, check the error number in the trace log and take appropriate action.

**`ERR-C1021`** · `0xc1021021` · `dkERR_ABORT_DKS_LINKER_SESSION_CONNECT` · [Back to contents](#contents)

- **Description:** [Network] Failed to connect with Altilinker process.
- **Cause:** cmiConnectWithoutData() returned an error.
- **Action:** Check the network connection or verify that the AltiLinker process running.

**`ERR-C1022`** · `0xc1022022` · `dkERR_ABORT_ADLP_PROTOCOL` · [Back to contents](#contents)

- **Description:** ADLP protocol failed to work.
- **Cause:** ADLP protocol error.
- **Action:** Check the version of the AltiLinker process and DBVM server or check the error number from the trace log and contact DBVM support.

**`ERR-C1023`** · `0xc1023023` · `dkERR_ABORT_DKP_TIMEOUT` · [Back to contents](#contents)

- **Description:** [Network] A timeout occurred.
- **Cause:** Network failure.
- **Action:** Check network connection or check the error number from the trace log and contact DBVM support.

**`ERR-C1024`** · `0xc1024024` · `dkERR_ABORT_DKP_ANALYZE_ADLP_HEADER` · [Back to contents](#contents)

- **Description:** [Network] Failed to analyze an ADLP header.
- **Cause:** Network failure or wrong protocol version.
- **Action:** Check network connection or check the error number from the trace log and contact DBVM support.

**`ERR-C1025`** · `0xc1025025` · `dkERR_ABORT_DKP_CMI_SEND` · [Back to contents](#contents)

- **Description:** [Network] Failed to send a packet.
- **Cause:** cmiSend() returned an error.
- **Action:** Check the network connection, whether the AltiLinker process is running or check the error number from the trace log and contact DBVM support.

**`ERR-C1026`** · `0xc1026026` · `dkERR_ABORT_DKM_ALTILINKER_DISABLED` · [Back to contents](#contents)

- **Description:** Failed to execute Altilinker process.
- **Cause:** The user tried to start the AltiLinker process but it was disabled.
- **Action:** Check the property file 'dblink.conf'.

**`ERR-C1027`** · `0xc1027027` · `dkERR_ABORT_DKM_ALTILINKER_ALREAY_RUNNING` · [Back to contents](#contents)

- **Description:** Altilinker process already running.
- **Cause:** The AltiLinker process is already running.
- **Action:** Check if an AltiLinker process is already running.

**`ERR-C1028`** · `0xc1028028` · `dkERR_ABORT_DKM_ALTILINKER_IS_NOT_RUNNING` · [Back to contents](#contents)

- **Description:** No running Altilinker process.
- **Cause:** The AltiLinker process is not running.
- **Action:** Check if an AltiLinker process is running.

**`ERR-C1029`** · `0xc1029029` · `dkERR_ABORT_DTK_REMOTE_SERVER_ERROR` · [Back to contents](#contents)

- **Description:** Remote server error occurred ( Error code: &lt;0%d&gt;, SQL state: &lt;1%s&gt;, Description: &lt;2%s&gt; ).
- **Cause:** There was a remote server error caused by a syntax error in the remote statement.
- **Action:** Check the syntax of the remote statement and check the remote server error logs.

**`ERR-C102A`** · `0xc102a02a` · `dkERR_ABORT_DKT_INVALID_JDBC_DRIVER` · [Back to contents](#contents)

- **Description:** Invalid JDBC driver.
- **Cause:** The JDBC driver either does not exist or is invalid.
- **Action:** Check the directory and the JDBC drivers.

**`ERR-C102B`** · `0xc102b02b` · `dkERR_ABORT_DKT_INVALID_STMT_TYPE` · [Back to contents](#contents)

- **Description:** Invalid remote statement type.
- **Cause:** There is a misapplication of the procedure function.
- **Action:** Check the syntax of the remote statement.

**`ERR-C102C`** · `0xc102c02c` · `dkERR_ABORT_DKM_GET_ERROR_INFO` · [Back to contents](#contents)

- **Description:** Failed to get remote statement execution error information.
- **Cause:** This error was either not caused by the remote server, or was simply not executed yet.
- **Action:** Verify that the remote statement executed and check the remote server's log files.

**`ERR-C102E`** · `0xc102e02e` · `dkERR_ABORT_DKM_REMOTE_STMT_IS_NOT_FAILED` · [Back to contents](#contents)

- **Description:** No error for the remote statement.
- **Cause:** The function was called successfully, so there is no remote_statement_id to pass to the REMOTE_GET_ERROR_INFO function.
- **Action:** Check the result of the remote statement execution.

**`ERR-C102F`** · `0xc102f02f` · `dkERR_ABORT_DKP_INVALID_REMOTE_STMT` · [Back to contents](#contents)

- **Description:** Invalid remote statement id detected in protocol operation.
- **Cause:** DBVM received the query results of a terminated session from AltiLinker.
- **Action:** Forcefully kill AltiLinker, then execute the ALTER DATABASE LINKER STOP FORCE command, and then execute the ALTER DATABASE LINKER START command.

**`ERR-C1030`** · `0xc1030030` · `dkERR_ABORT_DKT_GLOBAL_TX_NOT_PREPARED` · [Back to contents](#contents)

- **Description:** Global transaction not prepared to commit.
- **Cause:** Network error or internal malfunction.
- **Action:** Check the network and check the error number from the trace log and contact DBVM support.

**`ERR-C1031`** · `0xc1031031` · `dkERR_ABORT_DKM_DBLINK_DISABLED` · [Back to contents](#contents)

- **Description:** dblink disabled.
- **Cause:** Dblink disabled.
- **Action:** Check the altibase.properties file and set the correct value.

**`ERR-C1032`** · `0xc1032032` · `dkERR_ABORT_TRAVERSE_NOT_APPLICABLE` · [Back to contents](#contents)

- **Description:** Impossible to traverse.
- **Cause:** The traverse is impossible.
- **Action:** Verify that the traverse is valid.

**`ERR-C1033`** · `0xc1033033` · `dkERR_ABORT_FUNCTION_NOT_AVAILABLE` · [Back to contents](#contents)

- **Description:** The function is not available.
- **Cause:** The function doesn't have to be called.
- **Action:** Please make sure that the function is valid.

**`ERR-C1034`** · `0xc1034034` · `dkERR_ABORT_META_IS_DIFFERENT` · [Back to contents](#contents)

- **Description:** Remote table's meta has changed.
- **Cause:** The AltiLinker process is not running.
- **Action:** Check if an AltiLinker process is running.

**`ERR-C1036`** · `0xc1036036` · `dkERR_ABORT_DKO_DBLINK_NOT_EXIST` · [Back to contents](#contents)

- **Description:** A database link does not exist.
- **Cause:** The specified database link does not exist.
- **Action:** Verify that the correct database link was specified, or use performance views to check for available database links.

**`ERR-C1037`** · `0xc1037037` · `dkERR_ABORT_ARGUMENT_IS_NOT_CONSTANT` · [Back to contents](#contents)

- **Description:** The argument is not a constant value.
- **Cause:** The argument is not a constant value.
- **Action:** Check the function's arguments.

**`ERR-C1038`** · `0xc1038038` · `dkERR_ABORT_ARGUMENT_IS_NOT_PROPER_TYPE` · [Back to contents](#contents)

- **Description:** The argument is not proper type.
- **Cause:** The argument is not of the smallint or integer types.
- **Action:** Check the function's arguments.

**`ERR-C1039`** · `0xc1039039` · `dkERR_ABORT_DKM_INVALID_TARGET` · [Back to contents](#contents)

- **Description:** Unable to find a valid target.
- **Cause:** A database link property file is not set correctly.
- **Action:** Check the JDBC driver or the URL of the target remote server in the database link property file.

**`ERR-C103A`** · `0xc103a03a` · `dkERR_ABORT_DKS_REMOTE_SESSION_IS_BUSY` · [Back to contents](#contents)

- **Description:** Unable to close session, a remote node session is busy.
- **Cause:** There is a currently executing remote statement.
- **Action:** Check performance views to find the remote transaction or statement, and then close the session after commiting or rolling back the remote transaction.

**`ERR-C103B`** · `0xc103b03b` · `dkERR_ABORT_DKM_DATA_SESSION_NOT_EXIST` · [Back to contents](#contents)

- **Description:** No linker data session exists.
- **Cause:** There is a currently executing remote statement.
- **Action:** Check performance views to find the remote transaction or statement, and then close the session after commiting or rolling back the remote transaction.

**`ERR-C103C`** · `0xc103c03c` · `dkERR_ABORT_DKS_SESSION_NOT_EXIST` · [Back to contents](#contents)

- **Description:** Session not exist.
- **Cause:** Tried to connect using a session that does not exist.
- **Action:** Please check a performance view for session information and close session.

**`ERR-C103D`** · `0xc103d03d` · `dkERR_ABORT_DKM_INVALID_COLUMN` · [Back to contents](#contents)

- **Description:** Unable to find column meta.
- **Cause:** Wrong column index used or this column does not exist.
- **Action:** Check the 'REMOTE_GET_COLUMN_VALUE' function in the procedure.

**`ERR-C103E`** · `0xc103e03e` · `dkERR_ABORT_DKT_REMOTE_SERVER_DISCONNECT` · [Back to contents](#contents)

- **Description:** [Network] Unable to access a remote server.
- **Cause:** An incorrect user ID or password was specified for the target remote server, or the connection was disconnected.
- **Action:** Check the TARGET item in the 'dblink.conf' configuration file or check the connection with the target remote server.

**`ERR-C103F`** · `0xc103f03f` · `dkERR_ABORT_DKM_COLUMN_VALUE_NULL` · [Back to contents](#contents)

- **Description:** No column value.
- **Cause:** REMOTE_GET_COLUMN_VALUE_ function is used against a column which has no value.
- **Action:** Check the procedure.

**`ERR-C1041`** · `0xc1041040` · `dkERR_ABORT_DKD_REMOTE_QUERY_EMPTY` · [Back to contents](#contents)

- **Description:** Empty remote query.
- **Cause:** The remote query is empty.
- **Action:** Check the remote query.

**`ERR-C1042`** · `0xc1042041` · `dkERR_ABORT_DKD_NO_COLUMN` · [Back to contents](#contents)

- **Description:** No column.
- **Cause:** There is no column.
- **Action:** Check column count and information.

**`ERR-C1043`** · `0xc1043042` · `dkERR_ABORT_DKT_SAVEPOINT_ALREADY_EXIST` · [Back to contents](#contents)

- **Description:** Same savepoint name already exists.
- **Cause:** The savepoint name already exists.
- **Action:** Use a different name for the savepoint.

**`ERR-C1044`** · `0xc1044043` · `dkERR_ABORT_DKS_DATA_SESSION_ALREADY_EXIST` · [Back to contents](#contents)

- **Description:** A linker data session already exists.
- **Cause:** Tried to create a linker data session that already exists.
- **Action:** Check the performance view for linker data session information.

**`ERR-C1045`** · `0xc1045044` · `dkERR_ABORT_DKM_NOT_SUPPORT_GTX_LEVEL` · [Back to contents](#contents)

- **Description:** Not supported global transaction level.
- **Cause:** The global transaction level was set to an unsupported value.
- **Action:** Check the performance view or the altibase.properties file.

**`ERR-C1046`** · `0xc1046045` · `dkERR_ABORT_DKM_NOT_SUPPORT_AUTOCOMMIT_MODE` · [Back to contents](#contents)

- **Description:** Not supported autocommit mode.
- **Cause:** The autocommit mode was set to an unsupported value.
- **Action:** Check the performance view or the altibase.properties file.

**`ERR-C1047`** · `0xc1047046` · `dkERR_ABORT_DKT_REMOTE_STMT_TYPE` · [Back to contents](#contents)

- **Description:** Invalid remote statement type.
- **Cause:** An invalid remote statement type is being used.
- **Action:** Verify that the correct remote statement type is being used, or refer to the Database Link User��s Manual.

**`ERR-C1048`** · `0xc1048047` · `dkERR_ABORT_DKD_REMOTE_TABLE_COLUMN_IS_NO_NULL` · [Back to contents](#contents)

- **Description:** Received null value from non null column of remote table.
- **Cause:** The specified column in the remote table has a NOT NULL constraint, but a NULL value was received.
- **Action:** Check whether changes have been made to the remote table's schema.

**`ERR-C1049`** · `0xc1049048` · `dkERR_ABORT_DKA_PREPARE_LINKER_SHUTDOWN_FAILED` · [Back to contents](#contents)

- **Description:** Failed to prepare AltiLinker process shutdown, AltiLinker maybe busy now.
- **Cause:** The AltiLinker process is currently too busy to shut down.
- **Action:** Check the the AltiLinker status using performance views, retry this command after the AltiLinker process is finished, or use the 'FORCE' option.

**`ERR-C104A`** · `0xc104a049` · `dkERR_ABORT_DKT_REMOTE_NODE_SESSION_COUNT_EXCESS` · [Back to contents](#contents)

- **Description:** Cannot create remote node session any more.
- **Cause:** Too many remote node sessions exist.
- **Action:** Increase the 'ALTILINKER_REMOTE_NODE_SESSION_COUNT' property or check the error number from the trace log and contact DBVM support.

**`ERR-C104B`** · `0xc104b04a` · `dkERR_ABORT_DKM_INVALID_USER` · [Back to contents](#contents)

- **Description:** Failed to drop a database link by invalid user.
- **Cause:** A user who is not the owner of a database link tried to drop it.
- **Action:** Check the ownership of the database link.

**`ERR-C104C`** · `0xc104c04b` · `dkERR_ABORT_DKM_START_ALTILINKER_PROCESS` · [Back to contents](#contents)

- **Description:** Unable to fork AltiLinker process.
- **Cause:** Another process is using same port number or wrong property file etc.
- **Action:** Verify that the correct port number or property file path is being used.

**`ERR-C104D`** · `0xc104d04c` · `dkERR_ABORT_DKM_CREATE_CTRL_SESSION_FAILED` · [Back to contents](#contents)

- **Description:** Failed to create linker control session.
- **Cause:** Another process is using same port number or wrong property file etc.
- **Action:** Verify that the correct port number or property file path is being used.

**`ERR-C104E`** · `0xc104e04d` · `dkERR_ABORT_DKM_DBLINK_PROPERTIES_LOAD_FAILED` · [Back to contents](#contents)

- **Description:** Failed to load dblink.conf.
- **Cause:** The dblink property file specified is incorrect or does not exist.
- **Action:** Check the formatting and contents of the dblink property file and restart the AltiLinker process.

**`ERR-C104F`** · `0xc104f04e` · `dkERR_ABORT_DKM_INVALID_TRANSACTION` · [Back to contents](#contents)

- **Description:** Invalid remote transaction.
- **Cause:** Couldn't find the global transaction or remote transaction.
- **Action:** Check the right statement id or transaction id.

**`ERR-C1050`** · `0xc105004f` · `dkERR_ABORT_DKT_SAVEPOINT_NOT_EXIST` · [Back to contents](#contents)

- **Description:** Savepoint not exist.
- **Cause:** The savepoint does not exist or no savepoint name entered.
- **Action:** Verify that the savepoint name is correct.

**`ERR-C1051`** · `0xc1051050` · `dkERR_ABORT_DKP_INVALID_SESSION_ID` · [Back to contents](#contents)

- **Description:** Invalid session id.
- **Cause:** An invalid session ID was passed.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-C1052`** · `0xc1052051` · `dkERR_ABORT_DKA_DO_LINKER_SHUTDOWN_FAILED` · [Back to contents](#contents)

- **Description:** [Network] Failed to shutdown AltiLinker process.
- **Cause:** Network failure.
- **Action:** Verify that the AltiLinker process running. If it is, check the error number from the trace log and contact DBVM support.

**`ERR-C1053`** · `0xc1053052` · `dkERR_ABORT_DKM_INVALID_REMOTE_STMT_TYPE` · [Back to contents](#contents)

- **Description:** Invalid remote statement type.
- **Cause:** Tried to execute invalid remote statement type.
- **Action:** Check the remote statement type or string.

**`ERR-C1054`** · `0xc1054053` · `dkERR_ABORT_DKM_NEXT_ROW_FAILED` · [Back to contents](#contents)

- **Description:** Failed to get next row.
- **Cause:** The remote statement is already freed or the wrong statement ID was used.
- **Action:** Verify the remote statement ID and that the remote statement is active.

**`ERR-C1055`** · `0xc1055054` · `dkERR_ABORT_DKM_INVALID_COLUMN_INDEX` · [Back to contents](#contents)

- **Description:** Invalid column index.
- **Cause:** The wrong column index number was used.
- **Action:** Check the 'REMOTE_GET_COLUMN_VALUE' function in the procedure.

**`ERR-C1056`** · `0xc1056055` · `dkERR_ABORT_DKI_WRONG_LINK_NAME` · [Back to contents](#contents)

- **Description:** Invalid database link name.
- **Cause:** The specified database link name is invalid.
- **Action:** Check the database link name.

**`ERR-C1057`** · `0xc1057056` · `dkERR_ABORT_ALTILINKER_DISCONNECTED` · [Back to contents](#contents)

- **Description:** [FAILURE] Altilinker process disconnected.
- **Cause:** The AltiLinker process was killed or disconnected.
- **Action:** Verify that the AltiLinker process is active and that it is currently connected.

**`ERR-C1058`** · `0xc1058057` · `dkERR_ABORT_DKM_SET_SAVEPOINT` · [Back to contents](#contents)

- **Description:** Failed to set a savepoint to remote server.
- **Cause:** The remote node session is running in autocommit mode, or the remote server does not support changes to the autocommit mode.
- **Action:** Verify that the autocommit mode of the remote node session is set to 'OFF'.

**`ERR-C1059`** · `0xc1059058` · `dkERR_ABORT_DKI_STATEMENT_IS_NULL` · [Back to contents](#contents)

- **Description:** There is no internal statement information.
- **Cause:** Internal statement is missing.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-C105A`** · `0xc105a059` · `dkERR_ABORT_DKM_LINKER_DUMP_ERROR` · [Back to contents](#contents)

- **Description:** Failed to dump altilinker information.
- **Cause:** The AltiLinker process is running abnormally.
- **Action:** Verify the AltiLinker process status and the "altibase_lk.log" file.

**`ERR-C105B`** · `0xc105b05a` · `dkERR_ABORT_DKD_INVALID_BUFFER_SIZE` · [Back to contents](#contents)

- **Description:** The buffer size is not large enough to fetch the remote query results.
- **Cause:** The remote server record size is greater than the allocated dblink buffer size.
- **Action:** Check the DBLINK_DATA_BUFFER_BLOCK_SIZE, DBLINK_DATA_BUFFER_BLOCK_COUNT, DBLINK_DATA_BUFFER_ALLOC_RATIO or DBLINK_REMOTE_TABLE_BUFFER_SIZE property.

**`ERR-C105C`** · `0xc105c05b` · `dkERR_ABORT_DKD_INTERNAL_BUFFER_FULL` · [Back to contents](#contents)

- **Description:** Insufficient memory for the Database Link.
- **Cause:** Internal buffer for database link is full.
- **Action:** Please check whether the query result is too large.

**`ERR-C105D`** · `0xc105d05c` · `dkERR_ABORT_DKM_DBLINK_ALTILINKER_STATUS` · [Back to contents](#contents)

- **Description:** DBLINK_ALTILINKER_STATUS is only available in the DAEMON process.
- **Cause:** DBLINK_ALTILINKER_STATUS is visible at DAEMON process.
- **Action:** Please query with the SYSDBA privilege.

**`ERR-C105E`** · `0xc105e05d` · `dkERR_ABORT_DKN_GET_ADDR_INFO_ERROR` · [Back to contents](#contents)

- **Description:** An error occurred while receiving address information over the network.
- **Cause:** There is error while getting address info.
- **Action:** Please check network status.

**`ERR-C105F`** · `0xc105f05e` · `dkERR_ABORT_DKN_OPEN_SOCKET_ERROR` · [Back to contents](#contents)

- **Description:** A network error occurred.
- **Cause:** An error occurred while opening the socket.
- **Action:** Please check network status.

**`ERR-C1060`** · `0xc106005f` · `dkERR_ABORT_DKN_SELECT_SOCKET_ERROR` · [Back to contents](#contents)

- **Description:** A network error occurred.
- **Cause:** An error occurred while selecting the socket.
- **Action:** Please check network status.

**`ERR-C1061`** · `0xc1061060` · `dkERR_ABORT_DKN_NOT_ENOUGH_DATA_IN_WRITE_BUFFER` · [Back to contents](#contents)

- **Description:** An error occurred while sending data over the network.
- **Cause:** The data does not adhere to ADLP.
- **Action:** Please send a bug report to the vendor.

**`ERR-C1062`** · `0xc1062061` · `dkERR_ABORT_DKN_NOT_ENOUGH_DATA_IN_READ_BUFFER` · [Back to contents](#contents)

- **Description:** An error occurred while receiving data over the network.
- **Cause:** The data does not adhere to ADLP.
- **Action:** Please send a bug report to the vendor.

**`ERR-C1063`** · `0xc1063062` · `dkERR_ABORT_DKN_SEND_SOCKET_ERROR` · [Back to contents](#contents)

- **Description:** An error occurred while sending data over the network.
- **Cause:** An error occurred while sending data to the socket.
- **Action:** Please check network status.

**`ERR-C1064`** · `0xc1064063` · `dkERR_ABORT_DKN_RECV_SOCKET_ERROR` · [Back to contents](#contents)

- **Description:** An error occurred while receiving data over the network.
- **Cause:** An error occurred while receiving data from the socket.
- **Action:** Please check network status.

**`ERR-C1065`** · `0xc1065064` · `dkERR_ABORT_DKN_WRONG_HEADER_SIGN` · [Back to contents](#contents)

- **Description:** The ADLP protocol header is wrong.
- **Cause:** The communication protocol header is invalid.
- **Action:** Please check the network or product version.

**`ERR-C1066`** · `0xc1066065` · `dkERR_ABORT_DKT_INVALID_COLUMN_INDEX` · [Back to contents](#contents)

- **Description:** Invalid column index.
- **Cause:** The wrong column index number was used.
- **Action:** Check the 'REMOTE_GET_RESULT_BATCH' function in the procedure.

**`ERR-C1067`** · `0xc1067066` · `dkERR_ABORT_DKT_INVALID_REMOTE_STMT_TYPE` · [Back to contents](#contents)

- **Description:** Invalid remote statement type.
- **Cause:** Tried to execute invalid remote statement type.
- **Action:** Check the remote statement type or string.

**`ERR-C1068`** · `0xc1068067` · `dkERR_ABORT_XA_APPLY_FAIL` · [Back to contents](#contents)

- **Description:** Fail notifier application. Result type = &lt;0%u&gt;, Global tx id = &lt;1%lu&gt;.
- **Cause:** There's network error or remote server failure.
- **Action:** Please check network and remote server's status.

**`ERR-C1069`** · `0xc1069068` · `dkERR_ABORT_DKM_CAN_NOT_CHANGE_GTX_LEVEL` · [Back to contents](#contents)

- **Description:** It can not change transaction level while global transaction is running.
- **Cause:** There's running global transaction.
- **Action:** Please try again after finish global transaction.

**`ERR-C106A`** · `0xc106a069` · `dkERR_ABORT_DK_INTERNAL_ERROR` · [Back to contents](#contents)

- **Description:** Internal error occurs. (&lt;0%s&gt;).
- **Cause:** internal error.
- **Action:** Please send a bug report to the vendor.

**`ERR-C106B`** · `0xc106b06a` · `dkERR_ABORT_DKM_CANNOT_SET_SAVEPOINT` · [Back to contents](#contents)

- **Description:** It cannot set a savepoint to remote server in global transaction level 2.
- **Cause:** Global transaction level is 2.
- **Action:** Please check global transaction level.

**`ERR-C106C`** · `0xc106c06b` · `dkERR_ABORT_DKA_JAVA_EXEC_ERR` · [Back to contents](#contents)

- **Description:** Java binary which can execute the Altilinker process cannot be found [ &lt;0%s&gt;: &lt;1%s&gt; ].
- **Cause:** Either java has not been installed or JAVA_HOME has been incorrectly configured, otherwise, the system privilege does not exist.
- **Action:** The Java binary with the system privilege is required to execute the process. - To do that, install JRE on a machine where AltiLinker would be operating, and then configure the installation path of JRE in JAVA_HOME environment variables or verify the system privilege if it has already been installed.

**`ERR-C106D`** · `0xc106d06c` · `dkERR_ABORT_DKA_JAVA_HOME_ERR` · [Back to contents](#contents)

- **Description:** altilinker cannot be executed since the environment variables of JAVA_HOME has not been configured yet.
- **Cause:** The Java_HOME environment variables are not configured.
- **Action:** Accurately configure the installation path in which JRE is installed in the JAVA_HOME environment variables.

**`ERR-C106E`** · `0xc106e06d` · `dkERR_ABORT_DKT_ALTILINKER_XAEXCEPTION` · [Back to contents](#contents)

- **Description:** XAException occurred.
- **Cause:** XAException occured from Altilinker process.
- **Action:** Check XAException message in altibase_lk file and take appropriate action.

**`ERR-C106F`** · `0xc106f06e` · `dkERR_ABORT_DKM_NOT_EXECUTE_DML` · [Back to contents](#contents)

- **Description:** Failed to execute a DML because the global transaction has been terminated.
- **Cause:** After failed to commit in global transaction level 2, do not execute a DML statement to a remote server.
- **Action:** Execute rollback and try again.

**`ERR-C4035`** · `0xc4035035` · `dkERR_REBUILD_META_IS_DIFFERENT` · [Back to contents](#contents)

- **Description:** Remote table's meta has changed.
- **Cause:** The AltiLinker process is not running.
- **Action:** Check if an AltiLinker process is running.

### 4.14. SD

Sharding: metadata, nodes, ranges, replicas, and failover. Module codes start with `0xE`.

**`ERR-E032C`** · `0xe032c05f` · `sdERR_FATAL_SDI_ZKC_CONNECTION_MISSING` · [Back to contents](#contents)

- **Description:** Disconnected from ZooKeeper.
- **Cause:** Connection with ZooKeeper has been lost.
- **Action:** Check the connection with ZooKeeper.

**`ERR-E0330`** · `0xe0330063` · `sdERR_FATAL_SDI_ZKC_LOCK_ERROR` · [Back to contents](#contents)

- **Description:** There is a problem with ZooKeeper lock.
- **Cause:** ZooKeeper lock is Corrupted.
- **Action:** Check ZooKeeper lock metadata information.

**`ERR-E1001`** · `0xe1001000` · `sdERR_ABORT_SDM_SHARD_META_NOT_CREATED` · [Back to contents](#contents)

- **Description:** There is no shard meta &lt;0%s&gt;.
- **Cause:** The shard meta has not been created.
- **Action:** Create shard meta.

**`ERR-E1002`** · `0xe1002001` · `sdERR_ABORT_SDM_SHARD_NODE_OVERFLOW` · [Back to contents](#contents)

- **Description:** There is overflow in the number of shard data nodes.
- **Cause:** The shard data nodes are exceeded.
- **Action:** Refer to the manual to verify the number of permissible shard data nodes.

**`ERR-E1003`** · `0xe1003002` · `sdERR_ABORT_SDM_SHARD_NODE_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The shard data node cannot be found.
- **Cause:** The specified shard data node does not exist.
- **Action:** Verify if the name of shard data node is correct.

**`ERR-E1004`** · `0xe1004003` · `sdERR_ABORT_SDM_SHARD_TABLE_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The shard object cannot be found.
- **Cause:** The shard object does not exist.
- **Action:** Verify if the shard object is correct.

**`ERR-E1005`** · `0xe1005004` · `sdERR_ABORT_SDM_SHARD_KEY_COLUMN_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The shard key &lt;0%s&gt;.&lt;1%s&gt;.&lt;2%s&gt; cannot be found.
- **Cause:** The specified shard key does not exist.
- **Action:** Verify if the shard key is correct.

**`ERR-E1006`** · `0xe1006005` · `sdERR_ABORT_SDM_UNSUPPORTED_SHARD_KEY_COLUMN_TYPE` · [Back to contents](#contents)

- **Description:** The data type of shard key &lt;0%s&gt;.&lt;1%s&gt;.&lt;2%s&gt; is not supported.
- **Cause:** The data type is not supported by the shard key.
- **Action:** Verify if the data type used in the shard key is correct.

**`ERR-E1007`** · `0xe1007006` · `sdERR_ABORT_SDM_INVALID_RANGE_FUNCTION` · [Back to contents](#contents)

- **Description:** The split method in the shard key does not correspond.
- **Cause:** The split method in the shard key does not correspond.
- **Action:** Verify if the split method is correct.

**`ERR-E1008`** · `0xe1008007` · `sdERR_ABORT_SDM_AREADY_EXIST_SHARD_OBJECT` · [Back to contents](#contents)

- **Description:** The object already exists.
- **Cause:** The object is a pre-existing shard object.
- **Action:** Verify the object name.

**`ERR-E1009`** · `0xe1009008` · `sdERR_ABORT_SDM_SYSTEM_OBJECT` · [Back to contents](#contents)

- **Description:** A shard object cannot be created with a meta object.
- **Cause:** A shard object cannot be created with a meta object.
- **Action:** Verify if the object privilege is correct.

**`ERR-E100A`** · `0xe100a009` · `sdERR_ABORT_SDM_CHECK_META_VERSION` · [Back to contents](#contents)

- **Description:** Confirmation of shard version failed.
- **Cause:** The shard version cannot be confirmed.
- **Action:** Verify the shard version with the dbvm -v command to see if the version is correct.

**`ERR-E100B`** · `0xe100b00a` · `sdERR_ABORT_SDM_MISMATCH_META_VERSION` · [Back to contents](#contents)

- **Description:** The shard version between meta node and data node is mismatched.
- **Cause:** The shard version between meta and data nodes does not correspond.
- **Action:** Verify the shard version with the dbvm -v command to see if the version is correct.

**`ERR-E100D`** · `0xe100d00b` · `sdERR_ABORT_SDM_DUPLICATED_RANGE_VALUE` · [Back to contents](#contents)

- **Description:** The range value of shard key is duplicated.
- **Cause:** The range value of shard key is duplicated.
- **Action:** Verify if the range value of shard key is correct.

**`ERR-E100E`** · `0xe100e00c` · `sdERR_ABORT_SDM_INVALID_SHARD_NODE_INFO` · [Back to contents](#contents)

- **Description:** Invalid information of shard meta node.
- **Cause:** Table SYS_SHARD.LOCAL_META_INFO_ has no record or more than one record.
- **Action:** Execute function DBMS_SHARD.RESET_META_NODE_ID to correct the table SYS_SHARD.LOCAL_META_INFO_.

**`ERR-E100F`** · `0xe100f00d` · `sdERR_ABORT_SDM_SHARD_RANGE_OVERFLOW` · [Back to contents](#contents)

- **Description:** There is overflow in the number of shard ranges.
- **Cause:** The shard ranges are exceeded.
- **Action:** Refer to the manual to verify the number of permissible shard ranges.

**`ERR-E1010`** · `0xe101000e` · `sdERR_ABORT_SDM_EXIST_REFERENCES_NODE` · [Back to contents](#contents)

- **Description:** There is an object that references a node.
- **Cause:** There is an object that references a node.
- **Action:** Verify the shard meta information.

**`ERR-E1011`** · `0xe101100f` · `sdERR_ABORT_SDM_DO_NOT_MATCH_SPLIT_METHOD` · [Back to contents](#contents)

- **Description:** The partition split method of the partitioned table does not match with the shard split method.
- **Cause:** For shard table, the partition split method of the partitioned table should be same with the shard split method.
- **Action:** Check if the shard split method matches the partition split method of the partitioned table.

**`ERR-E1012`** · `0xe1012010` · `sdERR_ABORT_SDM_PARTITION_KEY_COUNT` · [Back to contents](#contents)

- **Description:** The shard key is not automatically created on the table, because there are partition keys more than one.
- **Cause:** The table should have only one partition key for shard table.
- **Action:** Check the number of partition key columns and change the table to have one partition key.

**`ERR-E1013`** · `0xe1013011` · `sdERR_ABORT_SDM_UNSUPPORTED_SHARD_TABLE_TYPE` · [Back to contents](#contents)

- **Description:** Unable to set shard table, becuase the table is non-partitioned table.
- **Cause:** It is not supported for non-partitioned table to set shard table.
- **Action:** Check if the table is partitioned table.

**`ERR-E1014`** · `0xe1014012` · `sdERR_ABORT_SDM_PARTITION_KEY_COND_COUNT` · [Back to contents](#contents)

- **Description:** The shard key is not automatically created, because there are muliple partition condition values of the partition &lt;0%s&gt;.
- **Cause:** The partitioned table with partitions including mulitple partition condition values is not supported in shard table.
- **Action:** Check if the partitioned table have partitions including mulitple partition condition values.

**`ERR-E1015`** · `0xe1015013` · `sdERR_ABORT_SDM_SHARD_PARTITION_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The partition &lt;0%s&gt; of the table &lt;1%s&gt; cannot be found.
- **Cause:** The specified partition does not exist.
- **Action:** Correct the partition name.

**`ERR-E1016`** · `0xe1016014` · `sdERR_ABORT_SDM_SHARD_PARTITION_VALUE_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The partition value &lt;0%s&gt; of the table &lt;1%s&gt; cannot be found.
- **Cause:** The specified partition value does not exist in the shard table.
- **Action:** Check the partition value of the partition table.

**`ERR-E1017`** · `0xe1017015` · `sdERR_ABORT_SDM_NOT_EXISTS_PRIMARY_KEY` · [Back to contents](#contents)

- **Description:** PRIMARY KEY constraint not found in the shard table.
- **Cause:** A shard table should have a primary key constraint.
- **Action:** Add a primary key constraint to the shard table and retry the operation.

**`ERR-E1018`** · `0xe1018016` · `sdERR_ABORT_SDM_USE_SHARD_TABLE_IN_VIEW` · [Back to contents](#contents)

- **Description:** A view cannot be registered in this statement. :&lt;0%s&gt;.
- **Cause:** A view cannot be registered as a shard table.
- **Action:** Change to table name instead of the view and retry the operation.

**`ERR-E1019`** · `0xe1019017` · `sdERR_ABORT_SDM_TABLE_PARTITION` · [Back to contents](#contents)

- **Description:** The specified partition is not found. &lt;0%s&gt;.
- **Cause:** The specified partition does not exist.
- **Action:** Change the partition name and retry the operation.

**`ERR-E101A`** · `0xe101a018` · `sdERR_ABORT_SDM_DUPLICATED_TABLE_PARTITION` · [Back to contents](#contents)

- **Description:** The specified partition name is duplicated. &lt;0%s&gt;.
- **Cause:** The specified partition name is duplicated.
- **Action:** Verify if the partition name is not duplicated.

**`ERR-E101B`** · `0xe101b019` · `sdERR_ABORT_SDM_MISSMATCHED_PARTITION_COUNT` · [Back to contents](#contents)

- **Description:** The specified partition_node_list are not matched with real table partitions.
- **Cause:** The specified partition_node_list are not matched with real table partitions.
- **Action:** Check the partition information and retry the operation.

**`ERR-E101C`** · `0xe101c01a` · `sdERR_ABORT_SDM_UNSUPPORTED_SHARD_PROCEDURE_PARAMETER_TYPE` · [Back to contents](#contents)

- **Description:** Unbindable data types are included in parameters of the shard procedure. &lt;0%s&gt;.&lt;1%s&gt;.&lt;2%s&gt;.
- **Cause:** To be registered as a shard procedure, a procedure should use a parameter with primitive data type.
- **Action:** Check the data type of the parameter in the stored procedure.

**`ERR-E101D`** · `0xe101d01b` · `sdERR_ABORT_SDM_NOT_FAILEDOVER` · [Back to contents](#contents)

- **Description:** DROP FORCE cannot be executed because the target node was not failed over.
- **Cause:** The target node was not failed over.
- **Action:** Fail over the target node before executing DROP FORCE.

**`ERR-E1065`** · `0xe106501c` · `sdERR_ABORT_SDA_NOT_SUPPORTED_SQLTEXT_FOR_SHARD` · [Back to contents](#contents)

- **Description:** The statement is not supported in DBVM sharding due to the following reason. : &lt;0%s&gt;&lt;1%s&gt;.
- **Cause:** DBVM sharding does not support the statement.
- **Action:** Verify if the statement is correct.

**`ERR-E1066`** · `0xe106601d` · `sdERR_ABORT_SDA_INVALID_SHARD_KEY_CONDITION` · [Back to contents](#contents)

- **Description:** Invalid shard key value expression was used.
- **Cause:** The expression of shard key value is invalid.
- **Action:** Verify if the shard key expression is correct.

**`ERR-E1067`** · `0xe106701e` · `sdERR_ABORT_SDA_NOT_EXIST_SHARD_KEY_CONDITION` · [Back to contents](#contents)

- **Description:** The shard key value cannot be found.
- **Cause:** The shard key value does not exist.
- **Action:** Verify if the shard key exists.

**`ERR-E1068`** · `0xe106801f` · `sdERR_ABORT_SDA_DATA_NODE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** The data node corresponding to the shard key cannot be found.
- **Cause:** The data node that matches the shard key cannot be found due to inappropriate setting of shard tables.
- **Action:** Verify the distribution setting or shard key value.

**`ERR-E10C9`** · `0xe10c9020` · `sdERR_ABORT_SDF_INVALID_SHARD_NODE` · [Back to contents](#contents)

- **Description:** Invalid shard data node was used.
- **Cause:** The host IP and port number for shard data node cannot be found.
- **Action:** Verify the host IP and port number for shard data node.

**`ERR-E10CA`** · `0xe10ca021` · `sdERR_ABORT_SDF_AREADY_EXIST_SHARD_NODE` · [Back to contents](#contents)

- **Description:** The shard data node of identical IP and port already exists.
- **Cause:** The shard data node of identical IP and port already exists.
- **Action:** Verify the IP and port of the shard data node.

**`ERR-E10CB`** · `0xe10cb022` · `sdERR_ABORT_SDF_SHARD_USER_NAME_TOO_LONG` · [Back to contents](#contents)

- **Description:** The object user name is too long.
- **Cause:** The user name of a shard object is permitted to contain less than 128 characters.
- **Action:** Verify the length of the object user name.

**`ERR-E10CC`** · `0xe10cc023` · `sdERR_ABORT_SDF_SHARD_TABLE_NAME_TOO_LONG` · [Back to contents](#contents)

- **Description:** The object name is too long.
- **Cause:** The shard object name is permitted to contain less than 128 characters.
- **Action:** Shorten the object name.

**`ERR-E10CD`** · `0xe10cd024` · `sdERR_ABORT_SDF_SHARD_NODE_NAME_TOO_LONG` · [Back to contents](#contents)

- **Description:** The name of shard data node is too long.
- **Cause:** The name of shard data node is permitted to contain less than 40 characters.
- **Action:** Verify the length of the shard data node name.

**`ERR-E10CE`** · `0xe10ce025` · `sdERR_ABORT_SDF_SHARD_MAX_VALUE_TOO_LONG` · [Back to contents](#contents)

- **Description:** The maximum value for shard split method is too large.
- **Cause:** The maximum value for shard split method is too large.
- **Action:** Refer to the manual to verify permissible range for the shard split method.

**`ERR-E10CF`** · `0xe10cf026` · `sdERR_ABORT_SDF_SHARD_KEYCOLUMN_NAME_TOO_LONG` · [Back to contents](#contents)

- **Description:** The shard key name is too long.
- **Cause:** The shard key name is permitted to contain less than 40 characters.
- **Action:** Verify the length of the shard key name.

**`ERR-E10D0`** · `0xe10d0027` · `sdERR_ABORT_SDF_INVALID_SHARD_SPLIT_METHOD_NAME` · [Back to contents](#contents)

- **Description:** The shard split method is invalid.
- **Cause:** Invalid shard split method is used.
- **Action:** Refer to the manual verify if the shard split method is correct.

**`ERR-E10D1`** · `0xe10d1028` · `sdERR_ABORT_SDF_INVALID_SHARD_TABLE` · [Back to contents](#contents)

- **Description:** The specified object cannot be found.
- **Cause:** The specified object does not exist.
- **Action:** Retry after verifying the object and user name.

**`ERR-E10D2`** · `0xe10d2029` · `sdERR_ABORT_SDF_INVALID_RANGE_VALUE` · [Back to contents](#contents)

- **Description:** The permissible range of shard key &lt;0%s&gt; is invalid.
- **Cause:** The permissible range for the shard key is invalid.
- **Action:** Refer to the manual to verify the permissible range for the shard key.

**`ERR-E10D3`** · `0xe10d302a` · `sdERR_ABORT_SDF_INVALID_SUB_SHARD_KEY_NAME` · [Back to contents](#contents)

- **Description:** Invalid sub-shard key name.
- **Cause:** Sub-shard key name and shard key name are the same.
- **Action:** Verify if the name of sub-shard key is correct.

**`ERR-E10D4`** · `0xe10d402b` · `sdERR_ABORT_SDF_UNSUPPORTED_SUB_SHARD_KEY_SPLIT_TYPE` · [Back to contents](#contents)

- **Description:** The split method of sub-shard key is not supported.
- **Cause:** Unsupported sub-shard key split method.
- **Action:** Verify that the split method of the sub-shard key.

**`ERR-E10D5`** · `0xe10d502c` · `sdERR_ABORT_SDF_UNSUPPORTED_SHARD_SPLIT_METHOD_NAME` · [Back to contents](#contents)

- **Description:** The shard split method is not supported.
- **Cause:** The shard split method is not supported.
- **Action:** Verify that the split method name.

**`ERR-E10D6`** · `0xe10d602d` · `sdERR_ABORT_SDF_UNSUPPORTED_META_CONNTYPE` · [Back to contents](#contents)

- **Description:** The internal(meta) connection type is not supported. : &lt;0%d&gt;.
- **Cause:** Supported internal connection types are 1, 8.
- **Action:** Verify the internal connection type.

**`ERR-E10D7`** · `0xe10d702e` · `sdERR_ABORT_SDF_CANNOT_DELETE_CURRENT_SMN` · [Back to contents](#contents)

- **Description:** The shard meta data as the current SMN can not be deleted.
- **Cause:** Only the shard meta data with the old shard meta number can be deleted.
- **Action:** Check the current shard meta number of SYS_SHARD.GLOBAL_META_INFO_.

**`ERR-E10D8`** · `0xe10d802f` · `sdERR_ABORT_SDF_INVALID_META_CHANGE` · [Back to contents](#contents)

- **Description:** Invalid shard meta change information.
- **Cause:** The shard meta information that you need is not exist.
- **Action:** Check the the shard meta information of the object.

**`ERR-E10D9`** · `0xe10d9030` · `sdERR_ABORT_SDF_SHARD_REP_ARG_WRONG` · [Back to contents](#contents)

- **Description:** The &lt;0%s&gt; argument for shard replication is not applicable.
- **Cause:** The argument is not applicable to the function.
- **Action:** Verify that the argument falls within the valid range.

**`ERR-E10DA`** · `0xe10da031` · `sdERR_ABORT_SDF_SHARD_LOCAL_META_ERROR` · [Back to contents](#contents)

- **Description:** The local_meta_info_ of shard meta has problem.
- **Cause:** An unexpected error related to shard meta has occurred.
- **Action:** Check shard meta and the error number in the trace log file and contact DBVM support.

**`ERR-E10DB`** · `0xe10db032` · `sdERR_ABORT_SDF_CANNOT_EXECUTE_IN_AUTOCOMMIT_MODE` · [Back to contents](#contents)

- **Description:** Unable to modify shard meta in auto-commit mode.
- **Cause:** A modification of shard meta is allowed only in non-autocommit mode.
- **Action:** Change system to non-autocommit mode and try agian.

**`ERR-E10DC`** · `0xe10dc033` · `sdERR_ABORT_SDF_INVALID_GTX_LEVEL` · [Back to contents](#contents)

- **Description:** Unable to modify shard meta in non global transaction mode.
- **Cause:** A modification of shard meta is allowed only in global transaction level.
- **Action:** Change the global transaction level and try again.

**`ERR-E10DD`** · `0xe10dd034` · `sdERR_ABORT_SDF_INVALID_TABLE_TYPE` · [Back to contents](#contents)

- **Description:** Unable to set shard table, because the table &lt;0%s&gt; is non-partitioned table and k-safety is not 0.
- **Cause:** A non-partitioned table can be set shard table only when k-safety is 0.
- **Action:** Check if the table is a partitioned table.

**`ERR-E10DE`** · `0xe10de035` · `sdERR_ABORT_SDF_SHARD_PARTITION_NAME_TOO_LONG` · [Back to contents](#contents)

- **Description:** The partition name is too long.
- **Cause:** The partition name of shard table is permitted to contain less than 128 characters.
- **Action:** Check the length of the partition name.

**`ERR-E10DF`** · `0xe10df036` · `sdERR_ABORT_SDF_INVALID_COMPOSITE_TABLE` · [Back to contents](#contents)

- **Description:** The shard table with composite shard key is not supported when k-safety is not 0.
- **Cause:** The shard table with composite shard key can be used only when k-safety is 0.
- **Action:** Check the shard configuration information.

**`ERR-E10E0`** · `0xe10e0037` · `sdERR_ABORT_SDF_INVALID_META_CHANGE_ARG` · [Back to contents](#contents)

- **Description:** Invalid shard meta change information [ &lt;0%s&gt;, &lt;1%s&gt;, &lt;2%s&gt;, &lt;3%s&gt;, &lt;4%s&gt;, &lt;5%s&gt;, &lt;6%s&gt;, &lt;7%s&gt; ].
- **Cause:** The shard meta information that you need is not exist.
- **Action:** Check the the shard meta information of the object.

**`ERR-E10E1`** · `0xe10e1038` · `sdERR_ABORT_SDF_RECORD_EXIST` · [Back to contents](#contents)

- **Description:** The record already exists.
- **Cause:** The table should not have any data in your specified option.
- **Action:** Remove existing data or specify a option that allows existing data.

**`ERR-E10E2`** · `0xe10e2039` · `sdERR_ABORT_SDF_INVALID_OPTION` · [Back to contents](#contents)

- **Description:** Invalid option : &lt;0%s&gt;.
- **Cause:** A function option was missing or invalid.
- **Action:** Check the function options.

**`ERR-E10E3`** · `0xe10e303a` · `sdERR_ABORT_SDF_DIFFERENT_SCHEMA` · [Back to contents](#contents)

- **Description:** The shard object schema is different with other shard nodes.
- **Cause:** A shard object should have same schema in all shard nodes.
- **Action:** Check the shard object schema with a existing shard node's matching shard object schema.

**`ERR-E10E4`** · `0xe10e403b` · `sdERR_ABORT_SDF_TOO_LONG_REPL_NAME` · [Back to contents](#contents)

- **Description:** Replication name is too long.
- **Cause:** A replication name is permitted to contain less than 35 characters.
- **Action:** Check the length of replication name.

**`ERR-E10E5`** · `0xe10e503c` · `sdERR_ABORT_SDF_CHECK_RECORD_EXIST` · [Back to contents](#contents)

- **Description:** The irregular record exists : node &lt;0%s&gt;.
- **Cause:** A shard table in a shard node cannot have any data not complying with the shard table's data distribution specification.
- **Action:** Remove not complying data or specify a option that allows not complying data.

**`ERR-E10E6`** · `0xe10e603d` · `sdERR_ABORT_SDF_INVALID_ARGUMENT` · [Back to contents](#contents)

- **Description:** Invalid argument : &lt;0%s&gt;.
- **Cause:** A function argument was missing or invalid.
- **Action:** Check the function argument.

**`ERR-E112D`** · `0xe112d03e` · `sdERR_ABORT_SHARD_LIBRARY_ERROR` · [Back to contents](#contents)

- **Description:** An error occurred in the library function call when executing &lt;1%s&gt; for shard data node &lt;0%s&gt;.
- **Cause:** There is an error in library function call of shard data node.
- **Action:** Verify the state of shard data node.

**`ERR-E112E`** · `0xe112e03f` · `sdERR_ABORT_SHARD_LIBRARY_ERROR_1` · [Back to contents](#contents)

- **Description:** The following error occurs when &lt;1%s&gt; of shard data node &lt;0%s&gt; is performed.: &lt;2%s&gt;.
- **Cause:** An error occurred during the library function call of the shard data node.
- **Action:** Verify the state of shard data node.

**`ERR-E112F`** · `0xe112f040` · `sdERR_ABORT_SHARD_LIBRARY_ERROR_2` · [Back to contents](#contents)

- **Description:** The following error occurs when &lt;1%s&gt; of shard data node &lt;0%s&gt; is performed.: &lt;2%s&gt;&lt;3%s&gt;.
- **Cause:** An error occurred during the library function call of the shard data node.
- **Action:** Verify the state of shard data node.

**`ERR-E1130`** · `0xe1130041` · `sdERR_ABORT_SHARD_LIBRARY_ERROR_3` · [Back to contents](#contents)

- **Description:** The following error occurs when &lt;1%s&gt; of shard data node &lt;0%s&gt; is performed.: &lt;2%s&gt;&lt;3%s&gt;&lt;4%s&gt;.
- **Cause:** An error occurred during the library function call of the shard data node.
- **Action:** Verify the state of shard data node.

**`ERR-E1131`** · `0xe1131042` · `sdERR_ABORT_SHARD_LIBRARY_ERROR_4` · [Back to contents](#contents)

- **Description:** The following error occurs when &lt;1%s&gt; of shard data node &lt;0%s&gt; is performed.: &lt;2%s&gt;&lt;3%s&gt;&lt;4%s&gt;&lt;5%s&gt;.
- **Cause:** An error occurred during the library function call of the shard data node.
- **Action:** Verify the state of shard data node.

**`ERR-E1132`** · `0xe1132043` · `sdERR_ABORT_SHARD_LIBRARY_LINK_FAILURE_ERROR` · [Back to contents](#contents)

- **Description:** The link failed when performing &lt;1%s&gt; on shard data node &lt;0%s&gt;.: &lt;2%s&gt;.
- **Cause:** The link on the shard data node failed.
- **Action:** Verify the state of link on the shard data node.

**`ERR-E1133`** · `0xe1133044` · `sdERR_ABORT_INIT_SDL_ODBCCLI` · [Back to contents](#contents)

- **Description:** The library initialization failed and the following error occurred: &lt;0%s&gt;.
- **Cause:** Library initialization failed.
- **Action:** Verify the library of shard meta node.

**`ERR-E1134`** · `0xe1134045` · `sdERR_ABORT_EXECUTE_NULL_DBC` · [Back to contents](#contents)

- **Description:** The connection cannot be found when shard data node &lt;0%s&gt; is &lt;1%s&gt;.
- **Cause:** The connection state of shard data node does not exist.
- **Action:** Verify the connection state.

**`ERR-E1135`** · `0xe1135046` · `sdERR_ABORT_EXECUTE_NULL_STMT` · [Back to contents](#contents)

- **Description:** The statement cannot be found when shard data node &lt;0%s&gt; is &lt;1%s&gt;.
- **Cause:** The statement in the shard data node does not exist.
- **Action:** Verify the statement in the shard data node.

**`ERR-E1136`** · `0xe1136047` · `sdERR_ABORT_UNINITIALIZED_LIBRARY` · [Back to contents](#contents)

- **Description:** Shard data node &lt;0%s&gt; fails to perform &lt;1%s&gt; because the library was not initialized.
- **Cause:** The library of shard meta node was not initialized.
- **Action:** Restart the server after verifying the library of shard meta node.

**`ERR-E1137`** · `0xe1137048` · `sdERR_ABORT_DBCLINK_ALLOC` · [Back to contents](#contents)

- **Description:** &lt;1%s&gt; on shard data node &lt;0%s&gt; failed.
- **Cause:** There is insufficient memory for the shard data node connection.
- **Action:** Verify the memory usage.

**`ERR-E1138`** · `0xe1138049` · `sdERR_ABORT_SHARD_XA_LIBRARY_ERROR` · [Back to contents](#contents)

- **Description:** An error occurred in the library function call when executing &lt;1%s&gt; for shard &lt;0%s&gt;.
- **Cause:** There is an error in library function call of shard xa function.
- **Action:** Verify the state of shard library.

**`ERR-E1139`** · `0xe113904a` · `sdERR_ABORT_SHARD_LIBRARY_FAILOVER_SUCCESS` · [Back to contents](#contents)

- **Description:** The &lt;1%s&gt; of server-side failover success.: &lt;0%s&gt; &lt;2%s&gt;.
- **Cause:** Session failover success.
- **Action:** Re-execute application logic.

**`ERR-E113A`** · `0xe113a04b` · `sdERR_ABORT_INTERNAL_ALTERNATE_NODE_SETTING_IS_MISSING` · [Back to contents](#contents)

- **Description:** Alternate shard node &lt;0%s&gt; information is missing from external or internal network settings.
- **Cause:** Alternate shard node information is missing from external or internal network settings.
- **Action:** Verify the alternate host IP and port number of the shard node.

**`ERR-E113B`** · `0xe113b04c` · `sdERR_ABORT_SHARD_NODE_FAILOVER_IS_NOT_AVAILABLE` · [Back to contents](#contents)

- **Description:** Failover is not available when performing &lt;1%s&gt; on remote node &lt;0%s&gt;.: &lt;2%s&gt;.
- **Cause:** Failed to connect to shard library or coordinates.
- **Action:** Check the shard node status or network.

**`ERR-E113C`** · `0xe113c04d` · `sdERR_ABORT_EXECUTE_NULL_SD_STMT` · [Back to contents](#contents)

- **Description:** The shard statement cannot be found when performing &lt;1%s&gt; to shard data node &lt;0%s&gt;.
- **Cause:** The statement in the shard coordinator does not exist.
- **Action:** Verify the statement in the shard coordinator.

**`ERR-E113D`** · `0xe113d04e` · `sdERR_ABORT_REMOTE_COMMIT_FAILED` · [Back to contents](#contents)

- **Description:** Failed to commit a remote transaction when performing &lt;1%s&gt; on remote node &lt;0%s&gt;.: &lt;2%s&gt;.
- **Cause:** A network problem occurred.
- **Action:** Verify the state of link on the remote node. Execute rollback and try again.

**`ERR-E113E`** · `0xe113e04f` · `sdERR_ABORT_PREPARE_DID_NOT_BEGIN_TX` · [Back to contents](#contents)

- **Description:** Failed to commit a transaction, because the transaction did not begin.
- **Cause:** The transaction is not begin.
- **Action:** Verify the state of link on the remote node. Execute rollback and try again.

**`ERR-E113F`** · `0xe113f050` · `sdERR_ABORT_SHARD_MULTIPLE_ERRORS` · [Back to contents](#contents)

- **Description:** Multiple errors occurred on each of shard nodes.
- **Cause:** Multiple errors occurred on each of shard nodes.
- **Action:** Check the error messages on each shard node.

**`ERR-E1191`** · `0xe1191051` · `sdERR_ABORT_SDPJ_SYNTAX` · [Back to contents](#contents)

- **Description:** JSON syntax error.
- **Cause:** The unusable reserved words or delimiter inapplicable was used. Or the reserved word cannot be used.
- **Action:** Refer to JSON format.

**`ERR-E1192`** · `0xe1192052` · `sdERR_ABORT_SDPJ_ALLOC` · [Back to contents](#contents)

- **Description:** JSON parsering failed at &lt;0%d&gt;% due to insufficient memory buffer.
- **Cause:** There is insufficient memory buffer in JSON parser.
- **Action:** Verify the memory buffer size.

**`ERR-E1193`** · `0xe1193053` · `sdERR_ABORT_SDPJ_CONVERT` · [Back to contents](#contents)

- **Description:** Fail to convert the condition to shard analyze information. (&lt;0%s&gt;).
- **Cause:** The condition does not contain shard information or is incorrect.
- **Action:** Verify the condition.

**`ERR-E1321`** · `0xe1321054` · `sdERR_ABORT_SDI_SHARD_LINKER_NOT_INITIALIZED` · [Back to contents](#contents)

- **Description:** The meta connection cannot be initialized.
- **Cause:** The meta connection was not initialized.
- **Action:** Verify the setting of shard meta and data is correct.

**`ERR-E1322`** · `0xe1322055` · `sdERR_ABORT_SDI_INCOMPLETE_RANGE_SET` · [Back to contents](#contents)

- **Description:** The shard key range of &lt;0%s&gt;.&lt;1%s&gt; is invalid.
- **Cause:** The shard key range is invalid.
- **Action:** Verify the key range for shard split method.

**`ERR-E1323`** · `0xe1323056` · `sdERR_ABORT_SDI_NOT_EXIST_SHARD_ANALYSIS` · [Back to contents](#contents)

- **Description:** The result of shard analysis does not exist.
- **Cause:** The result of shard analysis does not exist.
- **Action:** Verify the distribution setting or shard key value.

**`ERR-E1324`** · `0xe1324057` · `sdERR_ABORT_SDI_DATA_NODE_NOT_FOUND` · [Back to contents](#contents)

- **Description:** The data node corresponding to the shard key cannot be found.
- **Cause:** The data node that matches the shard key cannot be found due to inappropriate setting of shard tables.
- **Action:** Verify the distribution setting or shard key value.

**`ERR-E1325`** · `0xe1325058` · `sdERR_ABORT_SDI_DUPLICATED_NODE_NAME` · [Back to contents](#contents)

- **Description:** Duplicate node name &lt;0%s&gt;.
- **Cause:** Duplicate node name.
- **Action:** Verify that no duplicate node names are specified.

**`ERR-E1326`** · `0xe1326059` · `sdERR_ABORT_SDI_INVALID_NODE_NAME` · [Back to contents](#contents)

- **Description:** Invalid node name &lt;0%s&gt;.
- **Cause:** Invalid node name.
- **Action:** Verify that the node name is valid.

**`ERR-E1327`** · `0xe132705a` · `sdERR_ABORT_SDI_INVALID_NODE_NAME2` · [Back to contents](#contents)

- **Description:** Invalid node name: &lt;0%s&gt;.
- **Cause:** Invalid node name.
- **Action:** Verify that the node name is valid.

**`ERR-E1328`** · `0xe132805b` · `sdERR_ABORT_SDI_SHARD_META_PROPAGATION_TIMEOUT` · [Back to contents](#contents)

- **Description:** Shard meta update propagation timeout.
- **Cause:** The changes of the shard meta information are not arrived in time limit.
- **Action:** Check shard meta number and information.

**`ERR-E1329`** · `0xe132905c` · `sdERR_ABORT_SDI_ZKC_CONNECTION_INFO_MISSING` · [Back to contents](#contents)

- **Description:** Unable to connect ZooKeeper, because wrong configurations exist in zoo.cfg.
- **Cause:** Wrong configurations exist in zoo.cfg.
- **Action:** Check the configuration in zoo.cfg.

**`ERR-E132A`** · `0xe132a05d` · `sdERR_ABORT_SDI_ZKC_ZOOCFG_NO_EXIST` · [Back to contents](#contents)

- **Description:** The file zoo.cfg is not found.
- **Cause:** zoo.cfg file is missing.
- **Action:** Copy zoo.cfg file from other server.

**`ERR-E132B`** · `0xe132b05e` · `sdERR_ABORT_SDI_ZKC_CONNECTION_FAIL` · [Back to contents](#contents)

- **Description:** Failed to connect ZooKeeper.
- **Cause:** It is unable to connect to ZooKeeper.
- **Action:** Check the network connection with ZooKeeper.

**`ERR-E132D`** · `0xe132d060` · `sdERR_ABORT_SDI_ZKC_NODE_EXISTS` · [Back to contents](#contents)

- **Description:** The node name already exists.
- **Cause:** The node name is duplicated.
- **Action:** Retry with the new node name.

**`ERR-E132E`** · `0xe132e061` · `sdERR_ABORT_SDI_ZKC_NO_NODE` · [Back to contents](#contents)

- **Description:** The node name is not found.
- **Cause:** Invalid node name entered.
- **Action:** Check the entered node name.

**`ERR-E132F`** · `0xe132f062` · `sdERR_ABORT_SDI_ZKC_WAITING_TIMEOUT` · [Back to contents](#contents)

- **Description:** ZooKeeper lock timeout occurred.
- **Cause:** It fails to lock ZooKeeper due to timeout.
- **Action:** Check the ZooKeeper meta information.

**`ERR-E1331`** · `0xe1331064` · `sdERR_ABORT_SDI_ZKC_VALIDATE_FAIL` · [Back to contents](#contents)

- **Description:** Unable to join sharding cluster because the node metadata is different from ZooKeeper metadata [&lt;0%s&gt;].
- **Cause:** The node metadata is not same with Zookeper meta information.
- **Action:** Check the node metadata information.

**`ERR-E1332`** · `0xe1332065` · `sdERR_ABORT_SDI_ZKC_STATE_VALIDATE_FAIL` · [Back to contents](#contents)

- **Description:** Unable to execute the command, because it cannot alter the node state.
- **Cause:** It is unable to alter the node state, because it tried prohibited change.
- **Action:** Check the command and node state.

**`ERR-E1333`** · `0xe1333066` · `sdERR_ABORT_SDI_ZKC_TOO_MUCH_SERVER_INFO` · [Back to contents](#contents)

- **Description:** There is several server information in zoo.cfg more than 7.
- **Cause:** It can set a maximum of 7 servers in zoo.cfg.
- **Action:** Check zoo.cfg file and server infomation in it.

**`ERR-E1334`** · `0xe1334067` · `sdERR_ABORT_SDI_ZKC_DB_VALIDATE_FAIL` · [Back to contents](#contents)

- **Description:** Unable to create database, because node metadata is different from ZooKeeper metadata.
- **Cause:** The node metadata is not same with Zookeper meta information.
- **Action:** Check the node metadata.

**`ERR-E1335`** · `0xe1335068` · `sdERR_ABORT_SDI_INVALID_KSAFETY` · [Back to contents](#contents)

- **Description:** The k-safety of local node is not valid.
- **Cause:** The k-safety value is wrong.
- **Action:** Check the k-safety and execute dbms_shard.set_replication that is shard package procedure to set k-safety.

**`ERR-E1336`** · `0xe1336069` · `sdERR_ABORT_SDI_ZKC_ETC_ERROR` · [Back to contents](#contents)

- **Description:** There is a problem the zookeeper server [error code: &lt;0%d&gt;].
- **Cause:** The zookeeper server has an unkown problem.
- **Action:** Check the zookeeper server.

**`ERR-E1337`** · `0xe133706a` · `sdERR_ABORT_SDI_SHARD_NOT_SAME_DATA_SESSION_SMN` · [Back to contents](#contents)

- **Description:** The data smn and the session smn are different.
- **Cause:** The data smn and the session smn are not the same.
- **Action:** Check the node metadata information.

**`ERR-E1338`** · `0xe133806b` · `sdERR_ABORT_SDI_SHARD_NOT_JOIN` · [Back to contents](#contents)

- **Description:** The shard node has not yet been joined to the cluster.
- **Cause:** Status of the shard node is not joined.
- **Action:** Check the shard node status and execute shard ddl to join.

**`ERR-E1339`** · `0xe133906c` · `sdERR_ABORT_SDI_INVALID_TRANSACTION` · [Back to contents](#contents)

- **Description:** The transaction is invalid.
- **Cause:** The transaction has not been begun.
- **Action:** Check stste of the transaction.

**`ERR-E133A`** · `0xe133a06d` · `sdERR_ABORT_SDI_NOT_EXIST_RANGE_VALUE` · [Back to contents](#contents)

- **Description:** Range value does not exist.
- **Cause:** Range value does not exist.
- **Action:** Check range value exists.

**`ERR-E133B`** · `0xe133b06e` · `sdERR_ABORT_SDI_INVALID_SMN` · [Back to contents](#contents)

- **Description:** Session SMN is invalid.
- **Cause:** Value of Session SMN is 0.
- **Action:** Check meta connection.

**`ERR-E133C`** · `0xe133c06f` · `sdERR_ABORT_SDI_NOT_EXIST_SHARD_KEY_COLUMN` · [Back to contents](#contents)

- **Description:** Shard key column does not exist.
- **Cause:** Shard key column does not exist.
- **Action:** Check column value (KEY_COLUMN_NAME) in SYS_SHARD.OBJECTS_ table.

**`ERR-E133D`** · `0xe133d070` · `sdERR_ABORT_NOT_EXIST_STMT` · [Back to contents](#contents)

- **Description:** Statement does not exist.
- **Cause:** Statement does not exist.
- **Action:** Verify the error number in the trace log file and contact DBVM support.

**`ERR-E133E`** · `0xe133e071` · `sdERR_ABORT_NOT_EXIST_SD_STMT` · [Back to contents](#contents)

- **Description:** Shard statement does not exist.
- **Cause:** Shard statement does not exist.
- **Action:** Verify the error number in the trace log file and contact DBVM support.

**`ERR-E133F`** · `0xe133f072` · `sdERR_ABORT_NOT_EXIST_PROPERTY` · [Back to contents](#contents)

- **Description:** The property does not exist.
- **Cause:** The property does not exist.
- **Action:** Verify the property.

**`ERR-E1340`** · `0xe1340073` · `sdERR_ABORT_NOT_EXIST_PARTITION_NAME` · [Back to contents](#contents)

- **Description:** Partition name does not exist.
- **Cause:** Partition name does not exist.
- **Action:** Verify the error number in the trace log file and contact DBVM support.

**`ERR-E1341`** · `0xe1341074` · `sdERR_ABORT_NOT_EXIST_REPLICA_SET` · [Back to contents](#contents)

- **Description:** Replica set does not exist.
- **Cause:** Replica set does not exist.
- **Action:** Check SYS_SHARD.REPLICA_SETS_ table.

**`ERR-E1342`** · `0xe1342075` · `sdERR_ABORT_NOT_RUNNING_REPLICATION` · [Back to contents](#contents)

- **Description:** Replication &lt;0%s&gt; is not running.
- **Cause:** Replication for Backup is not running.
- **Action:** Check replication state.

**`ERR-E1343`** · `0xe1343076` · `sdERR_ABORT_TOO_MANY_SOURCE_NODE_FOR_RESHARDING` · [Back to contents](#contents)

- **Description:** There are too many source nodes.
- **Cause:** There are too many source nodes.
- **Action:** Verify count of source node is one.

**`ERR-E1344`** · `0xe1344077` · `sdERR_ABORT_ZKC_DEADNODE_EXIST` · [Back to contents](#contents)

- **Description:** Unable to perform the command, because dead node exists in sharding cluster.
- **Cause:** The command cannot be performed when there are dead node exists.
- **Action:** Failback or drop dead node.

**`ERR-E1345`** · `0xe1345078` · `sdERR_ABORT_ZKC_FAILOVER_HISTORY_TOO_LONG` · [Back to contents](#contents)

- **Description:** Failed to Failover, because there are too many failed nodes.
- **Cause:** Failed to failover, because failover history is full due to too many failed nodes in sharding cluster system.
- **Action:** Try to recover the failed nodes.

**`ERR-E1346`** · `0xe1346079` · `sdERR_ABORT_EXECUTE_REMOTE_SQL_FAILED` · [Back to contents](#contents)

- **Description:** Failed to execute remote SQL. &lt;0%s&gt;.
- **Cause:** Failed to execute remote SQL.
- **Action:** Check the error number from the trace log and contact DBVM support.

**`ERR-E1347`** · `0xe134707a` · `sdERR_ABORT_SDI_NOT_EXIST_PROC_SQLTEXT` · [Back to contents](#contents)

- **Description:** Procedure or function not found : &lt;0%s&gt;.
- **Cause:** The specified procedure or function name was not found in the database.
- **Action:** Verify that the procedure or function exists.

**`ERR-E1348`** · `0xe134807b` · `sdERR_ABORT_SDI_DATA_NODE_NOT_FOUND_BY_VALUE` · [Back to contents](#contents)

- **Description:** The data node corresponding to the shard key value [&lt;0%s&gt;] cannot be found.
- **Cause:** The data node that matches the shard key cannot be found due to inappropriate setting of shard tables.
- **Action:** Verify the distribution setting or shard key value.

**`ERR-E1349`** · `0xe134907c` · `sdERR_ABORT_SDI_DATA_NODE_NOT_FOUND_BY_PART` · [Back to contents](#contents)

- **Description:** The data node corresponding to the partition [&lt;0%s&gt;] cannot be found.
- **Cause:** The data node that matches the shard key cannot be found due to inappropriate setting of shard tables.
- **Action:** Verify the distribution setting or shard key value.

**`ERR-E134A`** · `0xe134a07d` · `sdERR_ABORT_SDI_PART_NAME_ERROR` · [Back to contents](#contents)

- **Description:** The solo table [&lt;0%s&gt;] cannot use a partition name [&lt;1%s&gt;] in a shard operation.
- **Cause:** Unable to use partition name in a solo shard object.
- **Action:** Verify the shard distribution setting.

**`ERR-E134B`** · `0xe134b07e` · `sdERR_ABORT_SDI_SHARD_OBJECT_NOT_EXIST` · [Back to contents](#contents)

- **Description:** The shard object cannot be found [&lt;0%s&gt;].
- **Cause:** The shard object does not exist.
- **Action:** Verify if the shard object name is correct.

**`ERR-E134C`** · `0xe134c07f` · `sdERR_ABORT_SDI_SHARD_KEY_ERROR` · [Back to contents](#contents)

- **Description:** Unable to use shard key with a solo shard object or a clone shard object.
- **Cause:** Unable to use a shard key with a solo shard object or a clone shard object.
- **Action:** Verify the shard distribution setting.

**`ERR-E134D`** · `0xe134d080` · `sdERR_ABORT_FAILED_TO_PROPAGATE_SHARD_META_NUMBER` · [Back to contents](#contents)

- **Description:** Failed to propagate shard meta number.
- **Cause:** Failed to propagate shard meta number.
- **Action:** Check the shard node status or network.

**`ERR-E134E`** · `0xe134e081` · `sdERR_ABORT_SESSION_SMN_REVERSED` · [Back to contents](#contents)

- **Description:** Fail to perform shard rebuild because the current and last shard meta numbers are reversed.
- **Cause:** The current and last shard meta numbers of the session are reversed.
- **Action:** Reconnect the client application and check the shard configuration information.

**`ERR-E134F`** · `0xe134f082` · `sdERR_ABORT_SHARD_META_OUT_OF_DATE` · [Back to contents](#contents)

- **Description:** Shard meta information of session is out of date.
- **Cause:** Shard meta information has been changed.
- **Action:** Check the shard configuration information or shard node status.

**`ERR-E1350`** · `0xe1350083` · `sdERR_ABORT_SDI_SHARD_OBJECT_CANNOT_EXEC_DDL` · [Back to contents](#contents)

- **Description:** A DDL statement cannot be executed on a shard object(table/index/procedure).
- **Cause:** A DDL statement was tried to be executed on shard object(table/index/procedure).
- **Action:** Don't use a DDL statement on a shard object(table/index/procedure).

**`ERR-E1351`** · `0xe1351084` · `sdERR_ABORT_SDI_SHARD_REPL_CANNOT_EXEC_DCLDDL` · [Back to contents](#contents)

- **Description:** A DCL/DDL statement cannot be executed on a system management replication for sharding.
- **Cause:** A DCL/DDL statement was tried to be executed on a system management replication for sharding.
- **Action:** Don't use a DCL/DDL statement on a system managed replication for sharding.

**`ERR-E1352`** · `0xe1352085` · `sdERR_ABORT_SDI_ALREADY_IN_CLUSTER` · [Back to contents](#contents)

- **Description:** Executing SET_LOCAL_NODE procedure is not allowed for the already added node.
- **Cause:** The command cannot be performed on a node that is already in the cluster.
- **Action:** Drop the node and try again.

**`ERR-E1385`** · `0xe1385088` · `sdERR_ABORT_EXIST_SHARD_TABLE_OUTSIDE_SHARD_VIEW` · [Back to contents](#contents)

- **Description:** The shard table is only available within the shard view.: &lt;0%s&gt;.
- **Cause:** The shard table is only available within the shard view.
- **Action:** Rewrite the shard query.

**`ERR-E1386`** · `0xe1386089` · `sdERR_ABORT_INVALID_SHARD_QUERY` · [Back to contents](#contents)

- **Description:** &lt;0%s&gt; &lt;1%s&gt;.
- **Cause:** The shard query is invalid.
- **Action:** Rewrite the shard query.

**`ERR-E1387`** · `0xe138708a` · `sdERR_ABORT_UNSUPPORTED_SHARD_DATA_IN_DML` · [Back to contents](#contents)

- **Description:** The shard keyword is not supported in DML statements.
- **Cause:** The shard query is invalid.
- **Action:** Rewrite the shard query.

**`ERR-E1388`** · `0xe138808b` · `sdERR_ABORT_SHARD_REBUILD_ERROR` · [Back to contents](#contents)

- **Description:** Shard rebuild error.
- **Cause:** The changes of the shard meta information are not applicable on online.
- **Action:** Re-connect the client program.

**`ERR-E1389`** · `0xe138908c` · `sdERR_ABORT_SDC_INSUFFICIENT_ATTRIBUTE` · [Back to contents](#contents)

- **Description:** To execute SHARD DDL statement, the property must be set "&lt;0%s&gt;".
- **Cause:** SHARD DDL statement cannot be executed because of insufficient property settings.
- **Action:** Change the session property value.

**`ERR-E13E7`** · `0xe13e708d` · `sdERR_ABORT_SDC_UNEXPECTED_ERROR` · [Back to contents](#contents)

- **Description:** Unexpected errors have occurred.: &lt;0%s&gt;: &lt;1%s&gt;.
- **Cause:** An unexpected error has occurred.
- **Action:** Verify the error number in the trace log file and contact DBVM support.

**`ERR-E13E8`** · `0xe13e8086` · `sdERR_ABORT_SDI_UNSUPPORTED_GLOBAL_DDL` · [Back to contents](#contents)

- **Description:** The DDL statement is not allowed in GLOBAL DDL.
- **Cause:** The DDL statement was tried to be executed when the GLOBAL_DDL property was on.
- **Action:** Set the GLOBAL_DDL property to 0.

**`ERR-E13E9`** · `0xe13e9087` · `sdERR_ABORT_SDI_UNSUPPORTED_SPLIT_PARTITION_GLOBAL_DDL` · [Back to contents](#contents)

- **Description:** Only right in-place split partition statements are allowed in GLOBAL DDL.
- **Cause:** Left in-place or out-place split partition statement was tried in GLOBAL DDL.
- **Action:** Rewrite the split partition statement.

[Back to section](README.md) · [Home](../README.md)
