[Назад к разделу](README.md) · [На главную](../README.md)

# Резервное копирование и восстановление

Практические инструкции: полная и инкрементная копия на работающем сервере,
восстановление базы и отдельного табличного пространства, холодная копия.
Теория — в разделе
[Резервное копирование и восстановление](../explanation/backup-recovery.md).

## Содержание

1. [Подготовка](#1-подготовка)
2. [Полная копия](#2-полная-копия)
3. [Инкрементная копия](#3-инкрементная-копия)
4. [Восстановление из копии](#4-восстановление-из-копии)
5. [Восстановление на момент времени](#5-восстановление-на-момент-времени)
6. [Восстановление табличного пространства](#6-восстановление-табличного-пространства)
7. [Холодная копия](#7-холодная-копия)
8. [Обслуживание копий](#8-обслуживание-копий)
9. [Ограничения](#9-ограничения)
10. [Связанные документы](#10-связанные-документы)

## 1. Подготовка

Команды `BACKUP`, `RESTORE` и `RECOVER` выполняются пользователем `SYS` в
режиме `SYSDBA`. Проверьте режим архивирования:

```sql
SELECT DECODE(ARCHIVE_MODE, 0, 'NOARCHIVELOG', 1, 'ARCHIVELOG')
FROM V$ARCHIVE;
```

Для онлайн-копий и восстановления нужен `ARCHIVELOG`. Переключение
выполняется в фазе `CONTROL`:

```sql
SHUTDOWN IMMEDIATE;
STARTUP CONTROL;
ALTER DATABASE ARCHIVELOG;
STARTUP SERVICE;
```

Создайте каталог для копий вне каталога данных. Каталог должен быть доступен
процессу сервера и иметь запас места не меньше объёма копируемых файлов:

```bash
mkdir -p /backup/dbvm
```

> **Внимание:** архивные журналы занимают место независимо от копий. Следите
> за свободным местом в `ARCHIVE_DIR` и в каталоге копий.

## 2. Полная копия

Полная копия базы выполняется на работающем сервере:

```sql
ALTER DATABASE BACKUP DATABASE TO '/backup/dbvm/full_01';
```

`BACKUP DATABASE` копирует файлы данных, контрольные образы memory-табличных
пространств и log anchor. Текущие redo-журналы в копию не входят. Операция сама
завершается принудительной сменой журнала, фиксируя границу копии в архиве.

Копия отдельного табличного пространства:

```sql
ALTER DATABASE BACKUP TABLESPACE app_data TO '/backup/dbvm/app_data_01';
```

Форма `BACKUP TABLESPACE` принимает одно имя. Для нескольких пространств
выполните отдельные операторы.

Проверьте, что каталог заполнился:

```bash
ls -l /backup/dbvm/full_01
```

В каталоге должны быть файлы данных, контрольные образы memory-пространств и
файлы `loganchor0`, `loganchor1`, `loganchor2`.

## 3. Инкрементная копия

Инкрементная копия требует `ARCHIVELOG`, включённого отслеживания изменённых
страниц и каталога для файлов копий:

```sql
ALTER DATABASE ENABLE INCREMENTAL CHUNK CHANGE TRACKING;
ALTER DATABASE CHANGE BACKUP DIRECTORY '/backup/dbvm/incr';
```

Создайте базовый уровень и следующий за ним уровень 1:

```sql
ALTER DATABASE BACKUP INCREMENTAL LEVEL 0 DATABASE
    WITH TAG 'weekly';

ALTER DATABASE BACKUP INCREMENTAL LEVEL 1 DATABASE
    WITH TAG 'daily';
```

Уровень 1 копирует страницы, изменённые с предыдущего инкрементного уровня.
Форма `LEVEL 1 CUMULATIVE` копирует изменения с последнего уровня 0. Тег
`WITH TAG` позволяет выбрать копию при восстановлении.

Проверьте цепочку копий:

```sql
SELECT BACKUP_LEVEL, BACKUP_TYPE, TABLESPACE_ID,
       BACKUP_TAG, BACKUP_FILE
FROM V$BACKUP_INFO
ORDER BY BEGIN_BACKUP_TIME;
```

Без предшествующего уровня 0 уровень 1 не создаётся. Служебные файлы
`backupinfo` и `changeTracking` находятся в каталоге данных
(`$ALTIBASE_HOME/dbs`), а каталог из `CHANGE BACKUP DIRECTORY` хранит файлы
копий. При восстановлении нужны цепочка файлов копий и файл `backupinfo`.
Отключение отслеживания удаляет только `changeTracking`; историю цепочки
удаляет `REMOVE BACKUP INFO FILE`.

## 4. Восстановление из копии

Восстановление выполняется в фазе `CONTROL`. Для инкрементной цепочки,
учтённой в `backupinfo`, остановите сервер, перейдите в `CONTROL`,
восстановите файлы и примените журналы:

```sql
SHUTDOWN IMMEDIATE;
STARTUP CONTROL;

ALTER DATABASE RESTORE DATABASE;
ALTER DATABASE RECOVER DATABASE;

STARTUP SERVICE;
```

`RESTORE DATABASE` восстанавливает файлы только из цепочки, записанной в
`backupinfo` (уровень 0 и уровни 1). Полная копия `BACKUP DATABASE TO '...'` в
`backupinfo` не регистрируется, поэтому `RESTORE DATABASE` её не
восстанавливает. Такие файлы возвращают на место копированием до запуска:
остановите сервер, разместите файлы из каталога копии в соответствующих
каталогах `MEM_DB_DIR`, `DEFAULT_DISK_DB_DIR` и `LOGANCHOR_DIR`, затем в фазе
`CONTROL` выполните `ALTER DATABASE RECOVER DATABASE` и `STARTUP SERVICE`.

`RECOVER DATABASE` применяет архивные и доступные онлайн-журналы к
восстановленным файлам. `RESTORE DATABASE` и `RECOVER DATABASE` требуют режима
`ARCHIVELOG`; при ошибке сервер не переходит к `SERVICE`, а причина
записывается в журнал запуска. После устранения причины команды можно
повторить.

После `STARTUP SERVICE` проверьте базу:

```sql
SELECT DB_NAME, DB_SIGNATURE FROM V$DATABASE;
SELECT COUNT(*) FROM app.items;
```

Если файл данных переименован или перемещён, путь исправляется в фазе
`CONTROL` оператором `ALTER DATABASE RENAME DATAFILE 'old_path' TO 'new_path'`.
Потерянный файл при доступном log anchor создаётся оператором
`ALTER DATABASE CREATE DATAFILE 'old_path' [AS 'new_path']`.

## 5. Восстановление на момент времени

Неполное восстановление ограничивает набор копий и применяемых журналов
указанным моментом:

```sql
SHUTDOWN IMMEDIATE;
STARTUP CONTROL;

ALTER DATABASE RESTORE DATABASE
    UNTIL TIME '2026-11-29:12:00:00';

ALTER DATABASE RECOVER DATABASE
    UNTIL TIME '2026-11-29:12:00:00';

STARTUP SERVICE;
```

Время указывается в формате `YYYY-MM-DD:HH:MI:SS`. Восстановление по тегу
выбирает копию, созданную с `WITH TAG`:

```sql
ALTER DATABASE RESTORE DATABASE FROM TAG 'weekly';
ALTER DATABASE RECOVER DATABASE;
```

Если после неполного восстановления часть журналов больше не нужна, в фазе
`CONTROL` выполняется `ALTER DATABASE mydb META RESETLOGS`. Команда удаляет
ненужные журналы; перед её выполнением убедитесь, что база восстановлена до
требуемой точки.

## 6. Восстановление табличного пространства

Потерянное или повреждённое табличное пространство восстанавливается отдельно:

```sql
SHUTDOWN IMMEDIATE;
STARTUP CONTROL;

ALTER DATABASE RESTORE TABLESPACE app_data;
ALTER DATABASE RECOVER DATABASE;

STARTUP SERVICE;
```

`RESTORE TABLESPACE` копирует файлы только указанных пространств, а
`RECOVER DATABASE` применяет журналы ко всей базе. Если файл потерян, но
log anchor доступен, можно создать его оператором
`ALTER DATABASE CREATE DATAFILE 'old_path' [AS 'new_path']` и затем применить
журналы. Потерянный контрольный образ memory-пространства создаётся оператором
`ALTER DATABASE CREATE CHECKPOINT IMAGE 'image_name'`.

## 7. Холодная копия

Холодная копия снимается только после чистого останова. Она не требует
`ARCHIVELOG`, но не позволяет восстановить изменения после момента копии.

```bash
server stop
mkdir -p /backup/dbvm
tar -czf /backup/dbvm/cold_$(date +%Y%m%d).tar.gz \
    -C "$ALTIBASE_HOME" dbs logs conf/altibase.properties
server start
```

В архив включены данные, журналы, log anchor и файл конфигурации. Если
используется архивирование, добавьте в архив каталог `ARCHIVE_DIR`.

Восстановление холодной копии:

```bash
server stop
mv "$ALTIBASE_HOME/dbs"  "$ALTIBASE_HOME/dbs.old"
mv "$ALTIBASE_HOME/logs" "$ALTIBASE_HOME/logs.old"
tar -xzf /backup/dbvm/cold_YYYYMMDD.tar.gz -C "$ALTIBASE_HOME"
server start
```

Старые каталоги сохраняются до успешного запуска и проверки данных. Копирование
каталогов при работающем сервере холодной копией не является: файлы данных и
журналы в этот момент изменяются.

## 8. Обслуживание копий

Состояние инкрементных копий:

```sql
SELECT BACKUP_LEVEL, BACKUP_TARGET, BACKUP_TAG,
       BEGIN_BACKUP_TIME, END_BACKUP_TIME
FROM V$BACKUP_INFO;
```

Копии, которые больше не нужны для восстановления:

```sql
SELECT * FROM V$OBSOLETE_BACKUP_INFO;
ALTER DATABASE DELETE OBSOLETE BACKUP FILES;
```

Перенос существующих файлов копий:

```sql
ALTER DATABASE MOVE BACKUP FILE TO '/backup/dbvm/archive' WITH CONTENTS;
```

Удаление истории инкрементных копий:

```sql
ALTER DATABASE REMOVE BACKUP INFO FILE;
```

`REMOVE BACKUP INFO FILE` выполняется только в фазе `PROCESS` или ниже и
удаляет сведения, по которым восстанавливается цепочка. После него
инкрементное восстановление невозможно; используйте команду только при
переходе на новую цепочку копий.

## 9. Ограничения

- `BACKUP`, `RESTORE` и `RECOVER` требуют режима `ARCHIVELOG`; в
  `NOARCHIVELOG` доступна только холодная копия после останова.
- `RESTORE` и `RECOVER` выполняются в фазе `CONTROL`, а `BACKUP` — на
  работающем сервере в фазе не ниже `META`.
- Полная копия не содержит текущих redo-журналов. Для восстановления на
  момент после копии нужны архивные и доступные онлайн-журналы.
- Инкрементная цепочка требует уровня 0, включённого отслеживания изменений и
  сохранности backup info file.
- Volatile-табличные пространства не копируются и очищаются при перезапуске.
- Копия, снятая на работающем сервере, требует применения redo и не является
  мгновенным снимком базы.
- Работоспособность копии подтверждается только пробным восстановлением на
  отдельном стенде.

## 10. Связанные документы

- [Резервное копирование и восстановление](../explanation/backup-recovery.md) —
  журнал, контрольные точки и виды восстановления.
- [Запуск и останов базы данных](../explanation/startup-shutdown.md) — фазы и
  restart recovery.
- [Изменение базы](../reference/sql/ddl.md#12-изменение-базы) — синтаксис
  `BACKUP`, `RESTORE` и `RECOVER`.
- [Словарь данных](../reference/data-dictionary.md) — `V$BACKUP_INFO`,
  `V$OBSOLETE_BACKUP_INFO`, `V$ARCHIVE`.
- [Конфигурация](../reference/configuration.md) — `ARCHIVE_DIR`,
  `LOG_DIR`, `MEM_DB_DIR`.
- [dumpbi](../reference/utilities/dumpbi.md) — просмотр backup info file.

[Назад к разделу](README.md) · [На главную](../README.md)
