[Назад к разделу](README.md) · [На главную](../README.md)

# Первый бэкап

Физический онлайн-бекап базы: проверка режима архивирования журналов,
включение `archivelog`, создание каталога и выполнение бекапа с проверкой
получившихся файлов. Восстановление и recovery рассматриваются в
[инструкции](../how-to/backup-restore.md).

Пример выполняется с контейнером из [быстрого старта](quick-start.md).

## Содержание

1. [Запуск контейнера](#1-запуск-контейнера)
2. [Проверка режима архивирования](#2-проверка-режима-архивирования)
3. [Включение archivelog](#3-включение-archivelog)
4. [Каталог бекапа](#4-каталог-бекапа)
5. [Онлайн-бекап](#5-онлайн-бекап)
6. [Проверка файлов бекапа](#6-проверка-файлов-бекапа)
7. [Завершение](#7-завершение)

## 1. Запуск контейнера

Запустим контейнер с БД в фоновом режиме:

```bash
docker run -d --name dbvm-backup -u altibase -e MODE=daemon registry.dbvm.com/dbvm-astralinux-2.12.46
```

Флаги команды:

- `-d` — запуск в фоновом режиме;
- `--name dbvm-backup` — имя контейнера;
- `-u altibase` — пользователь внутри контейнера;
- `-e MODE=daemon` — создать и запустить БД, затем ожидать;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — имя образа.

Дождитесь готовности БД:

```bash
docker logs dbvm-backup | grep 'STARTUP Process SUCCESS'
```

```text
--- STARTUP Process SUCCESS ---
```

## 2. Проверка режима архивирования

Бекап выполняется администратором, поэтому подключимся к БД в режиме SYSDBA
и проверим текущий режим:

```bash
docker exec -it dbvm-backup bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba'
```

Флаги команды:

- `-it` — интерактивный режим с терминалом;
- `dbvm-backup` — имя контейнера;
- `bash -lc` — оболочка с загруженным окружением;
- `isql`: `-u sys` — пользователь, `-p manager` — пароль, `-sysdba` — режим SYSDBA.

```sql
select decode(archive_mode,0,'archivelog mode is disable',1,'archivelog mode is enable') from V$ARCHIVE;
```

```text
archivelog mode is disable
1 row selected.
```

## 3. Включение archivelog

Онлайн-бекап требует режима `archivelog`. Переключение доступно только в фазе
`CONTROL`, поэтому остановим БД, перейдём в нужную фазу, изменим режим и
запустим БД обратно:

```sql
shutdown immediate;
startup control;
alter database archivelog;
startup service;
```

```text
shutdown immediate success.
TRANSITION TO PHASE : PROCESS
TRANSITION TO PHASE : CONTROL
Alter success.
...
--- STARTUP Process SUCCESS ---
Command executed successfully.
```

Проверим режим ещё раз:

```sql
select decode(archive_mode,0,'archivelog mode is disable',1,'archivelog mode is enable') from V$ARCHIVE;
```

```text
archivelog mode is enable
1 row selected.
```

## 4. Каталог бекапа

Создадим каталог для файлов бекапа. Команда ОС выполняется из сеанса isql
через `!`:

```sql
! mkdir -p /home/altibase/backup_dir
```

Флаги команды:

- `!` — передать всё, что после него, оболочке ОС;
- `mkdir -p` — создать каталог, включая промежуточные.

## 5. Онлайн-бекап

Создадим полный бекап и заархивируем текущий журнальный файл:

```sql
ALTER DATABASE BACKUP DATABASE TO '/home/altibase/backup_dir';
ALTER SYSTEM SWITCH LOGFILE;
```

```text
Alter success.
Alter success.
```

## 6. Проверка файлов бекапа

Посмотрим содержимое каталога из того же сеанса:

```sql
! ls ~/backup_dir
```

```text
SYS_TBS_MEM_DATA-0-0
SYS_TBS_MEM_DIC-0-0
loganchor0
loganchor1
loganchor2
system001.dbf
undo001.dbf
```

Файлы данных, контрольные образы и log anchor (управляющие файлы) находятся в
каталоге бекапа; текущие redo-журналы в копию не входят.

## 7. Завершение

Завершите сеанс:

```sql
exit;
```

> **Внимание:** `docker rm` удаляет контейнер и все данные внутри него.

Остановите и удалите контейнер:

```bash
docker stop dbvm-backup
docker rm dbvm-backup
```

[Назад к разделу](README.md) · [На главную](../README.md)
