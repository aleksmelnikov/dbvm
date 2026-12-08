[Back to section](../README.md) · [Home](../../README.md)

# dumpdb

Prints service information about in-memory tablespaces: checkpoint image
headers, page lists, tables and page contents.

**Required:** A running server or checkpoint files in `$ALTIBASE_HOME/dbs`; for
jobs with `-f`, read access to the specified file.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Examples](#3-examples)
4. [Unresolved issues](#4-unresolved-issues)

## 1. Syntax

```text
dumpdb {-j job_number} [-i pingpong_number] [-o] [-f file_name]
       [-s] [-p] [-d]
```

## 2. Options

| Option | Purpose |
|---|---|
| `-j` | Job number (see the table). |
| `-i` | Pingpong file number: `0` or `1`. |
| `-o` | Table OID for jobs `4` and `5`. |
| `-f` | Checkpoint image for jobs `0`, `1` and `7`. |
| `-s` | Tablespace ID. |
| `-p` | Page ID. |
| `-d` | Detailed output. |

| `-j` | Job | Additional options |
|---|---|---|
| `0` | `META` | `-s`, `-f` |
| `1` | `TABLESPACE` | `-s`, `-f` |
| `2` | `TABLESPACE-FLI` | `-s`, `-d` |
| `3` | `TABLESPACE-FREE-PAGE-LIST` | `-s` |
| `4` | `TABLE` | `-o`, `-d` |
| `5` | `TABLE-ALLOC-PAGE-LIST` | `-o` |
| `6` | `PAGE` | `-s`, `-p`, `-d` |
| `7` | `INCREMENTAL_BACKUP_META` | `-f` (checkpoint image `.ibak`) |

Job `7` expects an incremental backup file `.ibak`, for example
`SYS_TBS_MEM_DATA-0-0_TAG_MONDAY.ibak`. Only a non-zero backup start or end
time in the header is checked; other files produce
`<name> is not Incremental Backup File`.

Calling the utility without options prints help with the same job list.

## 3. Examples

Checkpoint image header:

```bash
dumpdb -j 0 -s 0 -f $ALTIBASE_HOME/dbs/SYS_TBS_MEM_DATA-0-0
```

```text
[BEGIN CHECKPOINT IMAGE HEADER]
Binary DB Version             [ 7.3.0 ]
Redo LSN       [ 383, 1590871 ]
Create LSN     [ 0, 1481 ]
DataFileDescSlot ID           [ 4294967295, 4294967295 ]
```

Tablespace information:

```bash
dumpdb -j 1 -s 0
```

Page contents:

```bash
dumpdb -j 6 -s 0 -p 4
```

Table list with OIDs:

```bash
dumpdb -j 4
```

The job `4` output has a `SelfOID` column; that value is used as `-o` for jobs
`4` and `5`.

## 4. Unresolved issues

- Job `1` with `-f` crashes with `Segmentation fault` if the file path contains
  a directory. `parseDBFileName()` splits the string on `-` and does not strip
  the directory, so the tablespace name includes the path; `initAllMemTBS()`
  returns an error, but its result is not checked; for the MEMBASE page
  `allocDbf()` ignores `-f` and rebuilds the file name. Running from the
  directory with the file and a bare file name works:

  ```bash
  cd $ALTIBASE_HOME/dbs
  dumpdb -j 1 -s 0 -f SYS_TBS_MEM_DATA-0-0
  ```

- Job `4` with a non-existent OID aborts: `dumpTableRecord()` gets a pointer
  through `getOIDPtr()` without checking that it is a table header. Job `5`
  validates the OID and prints the help.

[Back to section](../README.md) · [Home](../../README.md)
