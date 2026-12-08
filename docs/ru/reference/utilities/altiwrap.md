[Назад к разделу](../README.md) · [На главную](../../README.md)

# altiwrap

Шифрует код PSM-модулей — процедур, функций, пакетов, тел пакетов и наборов типов (typeset) — чтобы скрыть исходный текст.

**Для работы требуется:** Стандартная установка DBVM.

## Содержание

1. [Синтаксис](#1-синтаксис)
2. [Параметры](#2-параметры)
3. [Пример вызова](#3-пример-вызова)

## 1. Синтаксис

```text
altiwrap [-h | --help]
altiwrap --iname input_file [--oname output_file]
```

## 2. Параметры

| Параметр | Назначение |
|---|---|
| `-h`, `--help` | Показать справку. |
| `--iname` | Файл с исходным кодом PSM. |
| `--oname` | Необязательный. Файл для зашифрованного кода; если не указан, используется имя входного файла с расширением `.plb` (расширение входного файла при отсутствии — `.sql`). |

## 3. Пример вызова

Исходный файл `f_wrap_test.sql`:

```sql
create or replace function f_wrap_test(a integer) return integer
as
begin
    return a * 2;
end;
/
```

Шифрование:

```bash
altiwrap --iname f_wrap_test.sql --oname f_wrap_test.plb
```

```text
Processing f_wrap_test.sql to f_wrap_test.plb
```

В выходном файле исходный текст заменён блоком `WRAPPED` с зашифрованным телом:

```text
create or replace function f_wrap_test WRAPPED
'OTc=
OTQ=
AB9jcmVhdGUgb3IgcmVwbGFjZSBmdW5jdGlvbiBmX3dyYXBfdGVzdChhIGludGVnZXIpXAQBdHVybvwBCAphcwpiZWdpbgogQgByZYwDCWEgKiAyOwplbmQ7ChEAAEVEMzI1NDU1QkFFNkU2RkZGRTNFMDE4OTYxMEMxQ0U0MkY5Qzk0ODk=
';
/
```

Файл выполняется в isql как обычный скрипт; модуль компилируется и работает:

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

[Назад к разделу](../README.md) · [На главную](../../README.md)
