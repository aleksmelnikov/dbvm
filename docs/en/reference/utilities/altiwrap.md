[Back to section](../README.md) · [Home](../../README.md)

# altiwrap

Encrypts PSM modules — procedures, functions, packages, package bodies and typesets — so that PSM source is not exposed.

**Required:** A standard DBVM installation.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Example call](#3-example-call)

## 1. Syntax

```text
altiwrap [-h | --help]
altiwrap --iname input_file [--oname output_file]
```

## 2. Options

| Option | Purpose |
|---|---|
| `-h`, `--help` | Show help. |
| `--iname` | File with PSM source code. |
| `--oname` | Optional. Output file; defaults to the input file name with a `.plb` extension. |

## 3. Example call

Source file `f_wrap_test.sql`:

```sql
create or replace function f_wrap_test(a integer) return integer
as
begin
    return a * 2;
end;
/
```

Encryption:

```bash
altiwrap --iname f_wrap_test.sql --oname f_wrap_test.plb
```

```text
Processing f_wrap_test.sql to f_wrap_test.plb
```

In the output file the source is replaced by a `WRAPPED` block with the
encrypted body:

```text
create or replace function f_wrap_test WRAPPED
'OTc=
OTQ=
AB9jcmVhdGUgb3IgcmVwbGFjZSBmdW5jdGlvbiBmX3dyYXBfdGVzdChhIGludGVnZXIpXAQBdHVybvwBCAphcwpiZWdpbgogQgByZYwDCWEgKiAyOwplbmQ7ChEAAEVEMzI1NDU1QkFFNkU2RkZGRTNFMDE4OTYxMEMxQ0U0MkY5Qzk0ODk=
';
/
```

The file runs in isql as a regular script; the module compiles and works:

```sql
START f_wrap_test.plb;
SELECT f_wrap_test(21) FROM DUAL;
```

```text
Create success.
F_WRAP_TEST(21)
------------------
42
1 row selected.
```

[Back to section](../README.md) · [Home](../../README.md)
