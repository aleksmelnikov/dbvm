[Назад к разделу](../README.md) · [На главную](../../README.md)

# altiAudit

Преобразует бинарный журнал аудита в текстовый вид.

**Для работы требуется:** Доступ к каталогу `$ALTIBASE_HOME/trc` с журналами аудита.

## Содержание

1. [Синтаксис](#1-синтаксис)
2. [Параметры](#2-параметры)
3. [Пример](#3-пример)

## 1. Синтаксис

```text
altiAudit [-s] <audit_log_file>
```

```bash
altiAudit -h
```

```text
Usage: altiAudit [-s] INPUT_FILENAME
INPUT_FILENAME : The name of the file to print information.
-s : Print summarized information.
```

## 2. Параметры

| Параметр | Назначение |
|---|---|
| `-s` | Краткий вывод: по одной строке на запись журнала. |
| `<audit_log_file>` | Файл журнала аудита. |

## 3. Пример

Журнал аудита появляется, когда аудирование включено и запущено. Условия
аудита задаёт оператор `AUDIT`, запуск выполняет `ALTER SYSTEM START AUDIT`:

```sql
AUDIT ALL ON app.t1 BY ACCESS WHENEVER SUCCESSFUL;
ALTER SYSTEM START AUDIT;
```

Файлы журнала лежат в каталоге `AUDIT_LOG_DIR` (по умолчанию
`$ALTIBASE_HOME/trc`) и называются `alti-<время>-<номер>.aud`. Записи
накапливаются в буфере и записываются в файл при заполнении буфера или при
остановке аудита. Актуальное имя файла показывает
`ls $ALTIBASE_HOME/trc/*.aud`.

Полный вывод с разбором каждой записи по блокам Session Info, Query Info,
Query Elapsed Time и SQL:

```bash
altiAudit $ALTIBASE_HOME/trc/alti-1795615324-0.aud
```

Краткий вывод — те же поля одной строкой на запись:

```bash
altiAudit -s $ALTIBASE_HOME/trc/alti-1795615324-0.aud
```

[Назад к разделу](../README.md) · [На главную](../../README.md)
