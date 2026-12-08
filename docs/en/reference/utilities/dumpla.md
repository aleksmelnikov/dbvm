[Back to section](../README.md) · [Home](../../README.md)

# dumpla

Converts binary `loganchor` files to text. They hold information about tablespaces, data files and recovery.

**Required:** Access to `loganchor` files.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Example](#3-example)

## 1. Syntax

```text
dumpla <loganchor_file>
```

## 2. Options

| Option | Purpose |
|---|---|
| `loganchor_file` | Path to one of `loganchor0`, `loganchor1` or `loganchor2`. `-?` is not supported: the flag is treated as a file name. With an argument count other than 1, the utility prints `usage: dumpla loganchor_file` and returns `255`. |

## 3. Example

```bash
dumpla $ALTIBASE_HOME/logs/loganchor0
```

```text
<< DUMP OF LOGANCHOR FILE - $ALTIBASE_HOME/logs/loganchor0 >>


------------------------
[LOGANCHOR ATTRIBUTE SIZE
Loganchor Static Area                [ 1712 ]
Tablespace Attribute                 [ 600 ]
Checkpoint Path Attribute            [ 520 ]
Checkpoint Image Attribute           [ 36 ]
Disk Datafile Attribute              [ 592 ]
...
```

The output is long: the header is followed by structure sizes (`[LOGANCHOR
ATTRIBUTE SIZE]`) and the `[LOGANCHOR HEADER]` section with the version, archive
mode, LSN and server state, then change tracking and backup info attributes,
tablespace attributes, checkpoint path and image attributes, and data file
attributes. It ends with `END OF LOGANCHOR`.

If the file is missing or is not a `loganchor` file, the utility prints
`Check file type` and returns exit code `255`.

[Back to section](../README.md) · [Home](../../README.md)
