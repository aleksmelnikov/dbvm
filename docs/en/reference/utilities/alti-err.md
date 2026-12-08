[Back to section](../README.md) · [Home](../../README.md)

# altierr

Searches error descriptions by number or by message text. It is a shell script
in `$ALTIBASE_HOME/bin` that scans the text file
`$ALTIBASE_HOME/msg/manual.txt`.

**Required:** The file `$ALTIBASE_HOME/msg/manual.txt`; for a hexadecimal
number (`0x...`), the `bc` utility.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Example calls](#3-example-calls)
4. [`manual.txt`](#4-manualtxt)
5. [About `bc`](#5-about-bc)

## 1. Syntax

```text
altierr {-w keyword_pattern | [-n] error_number}
```

## 2. Options

| Option | Purpose |
|---|---|
| `-w` | Search for messages matching an awk regular-expression pattern (for example, `connect`, `"shared memory"`). |
| `-n` | Search for an error code by number; for a numeric argument the option can be omitted. |

The number may be decimal (`200773`, `-200773`) or hexadecimal (`0x31045`).
A text search returns all matches.

## 3. Example calls

```bash
altierr 200773
```

```text
0x31045 ( 200773) qpERR_ABORT_QDN_DUPLICATE_PRIMARY_KEY A primary key already exists in the table.
# *Cause: The table already has a primary key. A table can have only one primary key.
# *Action: If a primary key already exists, drop the key before creating a new one.
```

A hexadecimal number gives the same result:

```bash
altierr -n 0x31045
```

Text search:

```bash
altierr -w connect
```

## 4. `manual.txt`

The search uses the text file `$ALTIBASE_HOME/msg/manual.txt`, not the binary
message files `.msb`. The `make manual` target produces `install/manual.txt`,
which the packager copies to `msg/manual.txt`; the file is part of the
distribution. Manual copying is needed only in a working build without
packaging:

```bash
make manual
cp install/manual.txt $ALTIBASE_HOME/msg/manual.txt
```

## 5. About `bc`

`bc` is needed only for a number with the `0x` prefix. The script converts the
hexadecimal number to decimal and back to bring it to the `0xXXXXX` form used
by the search. For a decimal number and for a `-w` search, `bc` is not called.

That conversion changes nothing: `printf '%05X'` or shell arithmetic
(`$((0x31045))`) give the same result, so `bc` is required by the script text,
not by the search itself.

[Back to section](../README.md) · [Home](../../README.md)
