[Back to section](../README.md) · [Home](../../README.md)

# awrite

Creates a 1 GB file in two ways — with `fallocate()` and with `write()` — and
measures the time to fill the file through `mmap`. The result helps choose how
logs are created in the `LOG_CREATE_METHOD` property: `0` — `write()`, `1` —
`fallocate()`.

**Required:** About 1 GB of free disk space in the current directory and about
1 GB of memory; write permission in the current directory.

## Contents

1. [Syntax](#1-syntax)
2. [Options](#2-options)
3. [Example](#3-example)

## 1. Syntax

```text
awrite
```

## 2. Options

The utility takes no options.

## 3. Example

```bash
awrite
```

```text
fallocate to expand file size to 1GB
 Elapsed Time ==>            0.668 seconds
write to expand file size to 1GB
 Elapsed Time ==>            0.663 seconds
```

The utility creates `1Gf.out` and `1Gw.out` in the current directory and removes
them after measuring. If support for `fallocate()` was omitted at build time, the utility prints
`Warning : This system does not implement fallocate().` and measures `write()`
only. If the `fallocate()` call fails at run time, it prints
`Warning : The fallocate() is not supported by the filesystem(or kernel).` and
exits with an error without measuring `write()`. The times depend on the file
system and host load.

[Back to section](../README.md) · [Home](../../README.md)
