[Назад к разделу](../README.md) · [На главную](../../README.md)

# dumpla

Преобразует бинарные файлы `loganchor` в текстовый вид. Эти файлы хранят сведения о табличных пространствах, файлах данных и восстановлении.

**Для работы требуется:** Доступ к файлам `loganchor`.

## Содержание

1. [Синтаксис](#1-синтаксис)
2. [Параметры](#2-параметры)
3. [Пример](#3-пример)

## 1. Синтаксис

```text
dumpla <loganchor_file>
```

## 2. Параметры

| Параметр | Назначение |
|---|---|
| `loganchor_file` | Путь к одному из файлов `loganchor0`, `loganchor1` или `loganchor2`. `-?` не поддерживается: флаг трактуется как имя файла. При числе аргументов не 1 утилита печатает `usage: dumpla loganchor_file` и возвращает `255`. |

## 3. Пример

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

Вывод длинный: после заголовка идут размеры структур (`[LOGANCHOR ATTRIBUTE
SIZE]`) и секция `[LOGANCHOR HEADER]` с версией, режимом архивирования, LSN и
состоянием сервера, затем атрибуты change tracking и backup info, табличных
пространств, путей и образов контрольных точек, файлов данных. Вывод
заканчивается строкой `END OF LOGANCHOR`.

Если файл отсутствует или не является `loganchor`, выводится `Check file type`,
а код возврата равен `255`.

[Назад к разделу](../README.md) · [На главную](../../README.md)
