[Назад к разделу](../README.md) · [На главную](../../README.md)

# dumpct

Выводит содержимое служебного файла `changeTracking`, который используется
инкрементным резервным копированием, в текстовом виде.

**Для работы требуется:** Файл `changeTracking` и доступ на чтение.

## Содержание

1. [Синтаксис](#1-синтаксис)
2. [Пример](#2-пример)
3. [Файл `changeTracking`](#3-файл-changetracking)

## 1. Синтаксис

```text
dumpct <changeTracking_file_name>
```

## 2. Пример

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

В заголовке выводятся число тел отслеживания, размер чанка инкрементного
копирования, последний LSN сброса и имя базы. Для каждого тела печатается
`Flush LSN`, состояние отслеживания и размер страницы. Для каждого слота
табличного пространства выводятся ID слота, состояние отслеживания, тип
пространства, размер страницы, число bitmap-экстентов, текущий ID списка,
списки Differential0/1 и Cumulative, ID табличного пространства и ID файла.

Если файл отсутствует или имеет другой формат, выводится `Check file type`,
а код возврата равен `255`.

## 3. Файл `changeTracking`

Файл создаётся в каталоге данных (по умолчанию `$ALTIBASE_HOME/dbs`) при
включении отслеживания изменений для инкрементного резервного копирования:

```sql
ALTER DATABASE ENABLE INCREMENTAL CHUNK CHANGE TRACKING;
```

Для этого база должна работать в режиме archive log.

[Назад к разделу](../README.md) · [На главную](../../README.md)
