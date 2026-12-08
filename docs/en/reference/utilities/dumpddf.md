[Back to section](../README.md) · [Home](../../README.md)

# dumpddf

Prints service information stored in data file headers and the contents of
individual pages.

**Required:** Read access to the data files.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Example](#3-example)

## 1. Syntax

```text
dumpddf {-f file} [-m] [-p pid] [-t page_type] [-l line_size] [-b block_size] [-h] [-x]
```

## 2. Options

| Option | Purpose |
|---|---|
| `-f` | Data file name; required. |
| `-m` | Print the data file header. |
| `-p` | Page ID to print. |
| `-t` | Page type: `0`–`25`, `h` — temporary hash page, `s` — temporary sort page. The `Usage` line prints `0~26`, but `26` is rejected. |
| `-l` | Bytes per hex dump line; default `32`. |
| `-b` | Lines per hex dump block; default `4`. |
| `-h` | Read a page from a textual hex dump at the start of the file; use `-p` to print a page from a binary file in hex. |
| `-x` | Do not print the utility banner. |

The `Usage` line mentions `-e`, but the utility does not accept it and exits
with `invalid option`.

## 3. Example

```bash
dumpddf -f $ALTIBASE_HOME/dbs/system001.dbf -m
```

```text
[BEGIN DATABASE FILE HEADER]

Binary DB Version             [ 7.3.0 ]
Redo LSN                      [ 383, 1590871 ]
Create LSN                    [ 0, 2167 ]
MustRedo LSN                  [ 0, 0 ]
DataFileDescSlot ID           [ 4294967295, 4294967295 ]

  [BEGIN BACKUPFILE INFORMATION]

        Begin Backup Time             [ 1970_01_01 03:00:00 ]
        ...
  [END BACKUPFILE INFORMATION]

[END DATABASE FILE HEADER]
```

The output depends on the contents of the particular data file.

[Back to section](../README.md) · [Home](../../README.md)
