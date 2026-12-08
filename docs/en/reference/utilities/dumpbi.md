[Back to section](../README.md) · [Home](../../README.md)

# dumpbi

Prints the contents of the `backupinfo` service file, which keeps information
about incremental backups, in text form.

**Required:** The `backupinfo` file and read/write access (the utility opens it `O_RDWR`).

## Contents

1. [Syntax](#1-syntax)
2. [Example](#2-example)
3. [The `backupinfo` file](#3-the-backupinfo-file)

## 1. Syntax

```text
dumpbi <backupinfo_file_name>
```

## 2. Example

```bash
dumpbi $ALTIBASE_HOME/dbs/backupinfo
```

The utility banner is omitted from the example.

```text
<< DUMP OF BACKUOINFO FILE - $ALTIBASE_HOME/dbs/backupinfo >>


------------------------
[BACKUO INFO FILE HDR]
Backup info slot count        [ 0 ]
Last backup LSN               [ 0, 0 ]
Database name                 [ mydb ]

------------------------
```

The utility prints the header and the information from the file: the number of
backup slots, the last LSN and the database name. If the slot count is greater
than zero, it also prints a `[BACKUP INFO SLOT]` section with the slot index,
backup start and end times, chunk count and size, backup target, level and type,
tablespace and file IDs, original file size, tag and backup file name.

If the file is missing, not writable or unreadable, the utility prints
`Check file type` and returns exit code `255`. There is no format check: an
unrelated file of a suitable size may be printed as `backupinfo`.

## 3. The `backupinfo` file

The file is created in the data directory (by default `$ALTIBASE_HOME/dbs`) when
change tracking for incremental backups is enabled:

```sql
ALTER DATABASE ENABLE INCREMENTAL CHUNK CHANGE TRACKING;
```

The database must be in archive log mode.

[Back to section](../README.md) · [Home](../../README.md)
