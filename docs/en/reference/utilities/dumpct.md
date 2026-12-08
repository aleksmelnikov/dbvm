[Back to section](../README.md) · [Home](../../README.md)

# dumpct

Prints the contents of the `changeTracking` service file, which is used by
incremental backups, in text form.

**Required:** The `changeTracking` file and read access to it.

## Contents

1. [Syntax](#1-syntax)
2. [Example](#2-example)
3. [The `changeTracking` file](#3-the-changetracking-file)

## 1. Syntax

```text
dumpct <changeTracking_file_name>
```

## 2. Example

```bash
dumpct $ALTIBASE_HOME/dbs/changeTracking
```

```text
<< DUMP OF CHANGETRACKING FILE - $ALTIBASE_HOME/dbs/changeTracking >>


------------------------
[CHANGE TRAKING FILE HDR]
Change tracking body count    [ 1 ]
Icremental backup chunk size  [ 4 ]
Last flush LSN                [ 0, 1429096 ]
Database name                 [ mydb ]

------------------------
[CHANGE TRAKING FILE BODY]
Change tracking body ID   [ 0 ]
Flush LSN                 [ 0, 1429096 ]

Datafile descriptor slot

------------------------
Slot ID                      [ 1, 0 ]
Tracking state               [ 0 ]
Tablespace type              [ 1 ]
Page size                    [ 32768 ]
Bitmap extent count          [ 3 ]
Current tracking list ID     [ 0 ]
Differential0 BmpExt list
List :                       [ 64 ]
Hint :                       [ 64 ]
Differential1 BmpExt list
List :                       [ 128 ]
Hint :                       [ 128 ]
Cumulative BmpExt list
List :                       [ 192 ]
Hint :                       [ 192 ]
Tablespace ID                [ 0 ]
File ID                      [ 0 ]
------------------------
```

The header shows the number of tracking bodies, the incremental backup chunk
size, the last flush LSN and the database name. For each body it prints
`Flush LSN`, the tracking state and the page size. For each tablespace slot it
prints the slot ID, tracking state, tablespace type, page size, bitmap extent
count, current tracking list ID, the Differential0/1 and Cumulative lists, the
tablespace ID and the file ID.

If the file is missing or has a different format, the utility prints
`Check file type` and returns exit code `255`.

## 3. The `changeTracking` file

The file is created in the data directory (by default `$ALTIBASE_HOME/dbs`) when
change tracking for incremental backups is enabled:

```sql
ALTER DATABASE ENABLE INCREMENTAL CHUNK CHANGE TRACKING;
```

The database must be in archive log mode.

[Back to section](../README.md) · [Home](../../README.md)
