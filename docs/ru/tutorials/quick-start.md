[Назад к разделу](README.md) · [На главную](../README.md)

# Быстрый старт

В этом уроке DBVM запускается в готовом образе Docker/Podman: создаём
контейнер, открываем isql или оболочку, выполняем запросы и завершаем работу.
В примерах используются команды Docker.

Команды урока выполняются в двух средах — в оболочке ОС и в приглашении
клиента СУБД `iSQL>`.

**Команды выполняемые в оболочке ОС:**

Команды `docker stop` и `docker rm` нужны только для контейнера, запущенного без
`--rm`; `docker rmi` удаляет образ и не зависит от способа запуска контейнера.

- `docker pull registry.dbvm.com/dbvm-astralinux-2.12.46`
- `docker image ls | grep dbvm`
- `docker run --name dbvm-astralinux -it --rm -e MODE=isql -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46`
- `docker run --name dbvm-astralinux -it --rm -e MODE=shell -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46`
- `isql -sysdba -u sys -p manager` — только в режиме `shell`
- `echo "$ALTIBASE_HOME"`
- `ls -l "$ALTIBASE_HOME/dbs/system001.dbf"`
- `ps -ef | grep '[a]ltibase'`
- `docker stop dbvm-astralinux`;
- `docker rm dbvm-astralinux`;
- `docker rmi registry.dbvm.com/dbvm-astralinux-2.12.46`;
- `exit`.

**Команды выполняемые в приглашении `iSQL>`:**

- `!ls -l $ALTIBASE_HOME/dbs/system001.dbf`
- `!hostname`
- `select * from tab;`
- `select * from v$tab;`
- `set vertical on;`
- `select * from v$version;`
- `exit;`

## Содержание

1. [Образы и режимы их запуска](#1-образы-и-режимы-их-запуска)
2. [Загрузка образа](#2-загрузка-образа)
3. [Запуск и работа в режиме isql](#3-запуск-и-работа-в-режиме-isql)
   - [3.1. Выполнение команд ОС](#31-выполнение-команд-ос)
   - [3.2. Выполнение команд SQL](#32-выполнение-команд-sql)
4. [Запуск и работа в режиме shell](#4-запуск-и-работа-в-режиме-shell)
   - [4.1. Выполнение команд ОС](#41-выполнение-команд-ос)
   - [4.2. Выполнение команд SQL](#42-выполнение-команд-sql)
5. [Завершение работы с контейнером](#5-завершение-работы-с-контейнером)

## 1. Образы и режимы их запуска

Доступны образы Docker/Podman с предустановленной СУБД DBVM:

| ОС внутри контейнера | Образ |
|---|---|
| Astra Linux Community Edition 2.12.46 | `registry.dbvm.com/dbvm-astralinux-2.12.46` |
| Redos Linux 7.3 | `registry.dbvm.com/dbvm-redos-7.3` |

Docker и Podman используют один формат образов, поэтому в командах можно
подставить `podman` вместо `docker`.

Режим запуска задаётся переменной `MODE` (регистр важен):

- `MODE=isql` — после создания и запуска БД открывается подключённый к БД
  клиент isql;
- `MODE=shell` — после создания и запуска БД открывается оболочка ОС, из которой
  можно подключиться к БД командой `isql -sysdba -u sys -p manager`.

## 2. Загрузка образа

```bash
docker pull registry.dbvm.com/dbvm-astralinux-2.12.46
```

Проверьте, что образ появился в локальном реестре:

```bash
docker image ls | grep dbvm
```

## 3. Запуск и работа в режиме isql

```bash
docker run --name dbvm-astralinux -it --rm -e MODE=isql -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

В консоли пройдёт создание и запуск БД, затем появится приглашение `iSQL>`.

Флаги команды:

- `run` — создание и запуск контейнера;
- `--name dbvm-astralinux` — имя контейнера;
- `-it` — интерактивный режим с терминалом;
- `--rm` — удаление контейнера при выходе;
- `-e MODE=isql` — после запуска БД автоматически открывается клиент;
  значение регистрочувствительно;
- `-u altibase` — пользователь внутри контейнера;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — имя образа.

Признак успешного запуска — сообщения `[SUCCESS]` при создании БД,
`--- STARTUP Process SUCCESS ---` и приглашение `iSQL>`:

```text
[CM] Listener started : TCP on port 20300 [IPV4]
[CM] Listener started : UNIX
[CM] Listener started : IPC
[RP] Initialization : [PASS]
--- STARTUP Process SUCCESS ---
Command executed successfully.
...
iSQL>
```

> **Внимание:** флаг `--rm` удаляет контейнер при выходе, а вместе с ним —
> данные, созданные внутри контейнера. Для демонстрации это допустимо; если
> данные нужно сохранить, запускайте контейнер без `--rm`.

### 3.1. Выполнение команд ОС

Команды ОС выполняются из приглашения `iSQL>` через `!`: всё, что стоит после
восклицательного знака, передаётся оболочке контейнера.

```text
!ls -l $ALTIBASE_HOME/dbs/system001.dbf
!hostname
```

```text
-rw-r----- 1 altibase altibase 104865792 Nov 25 08:18 /home/altibase/altibase_home/dbs/system001.dbf
869c1c78b4ca
```

Имя хоста и размер файла будут другими в каждом контейнере.

### 3.2. Выполнение команд SQL

В приглашении `iSQL>` выполните:

```sql
select * from tab;
select * from v$tab;
set vertical on;
select * from v$version;
```

В `tab` видны системные таблицы (`DBA_USERS_`, `SYS_AUDIT_` и другие),
в `v$tab` — представления производительности (`V$ACCESS_LIST`, `V$ALLCOLUMN`,
`V$ARCHIVE` и другие). После `set vertical on` версия выводится по строкам:

```text
PRODUCT_VERSION         : 7.3.0.0.0
...
PROTOCOL_VERSION        : 7.1.8
REPL_PROTOCOL_VERSION   : 7.4.8
```

Подробнее о командах isql — в [справочнике](../reference/utilities/isql.md).

Завершите сеанс:

```sql
exit;
```

## 4. Запуск и работа в режиме shell

```bash
docker run --name dbvm-astralinux -it --rm -e MODE=shell -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

В консоли пройдёт создание и запуск БД, затем откроется приглашение оболочки.

Флаги команды:

- `run` — создание и запуск контейнера;
- `--name dbvm-astralinux` — имя контейнера;
- `-it` — интерактивный режим с терминалом;
- `--rm` — удаление контейнера при выходе;
- `-e MODE=shell` — после запуска БД автоматически открывается оболочка ОС;
  значение регистрочувствительно;
- `-u altibase` — пользователь внутри контейнера;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — имя образа.

> **Внимание:** флаг `--rm` удаляет контейнер при выходе, а вместе с ним —
> данные, созданные внутри контейнера.

Признак успешного запуска — сообщения `[SUCCESS]` при создании БД,
`--- STARTUP Process SUCCESS ---` и приглашение оболочки:

```text
[CM] Listener started : TCP on port 20300 [IPV4]
[CM] Listener started : UNIX
[CM] Listener started : IPC
[RP] Initialization : [PASS]
--- STARTUP Process SUCCESS ---
Command executed successfully.
...
altibase@<container>:~$
```

Этот режим подходит для правки конфигурации БД или для других действий в ОС
(см. 4.1).

### 4.1. Выполнение команд ОС

В режиме shell проверьте окружение и состояние сервера. Переменная
`ALTIBASE_HOME` должна указывать на каталог установленной СУБД, файл базы
должен существовать, а процесс сервера — быть запущен:

```bash
echo "$ALTIBASE_HOME"
ls -l "$ALTIBASE_HOME/dbs/system001.dbf"
ps -ef | grep '[a]ltibase'
```

Первая команда выводит путь к каталогу СУБД, вторая — файл базы, третья —
процесс сервера. Если процесс не найден, проверьте запуск командой
`server status`.

### 4.2. Выполнение команд SQL

В оболочке подключитесь к БД:

```bash
isql -sysdba -u sys -p manager
```

Флаги команды:

- `-sysdba` — подключение в режиме SYSDBA;
- `-u sys` — пользователь БД;
- `-p manager` — пароль пользователя.

После подключения к БД в приглашении `iSQL(sysdba)>` выполните проверочный запрос:

```sql
select PRODUCT_VERSION from V$VERSION;
```

```text
PRODUCT_VERSION
---------------
7.3.0.0.0
1 row selected.
```

Завершите сеанс isql:

```sql
exit;
```

Затем выйдите из оболочки контейнера:

```bash
exit
```

## 5. Завершение работы с контейнером

В примерах выше используется `--rm`, поэтому контейнер удаляется автоматически.

> **Внимание:** `docker rm` удаляет контейнер и все данные внутри него.

Если вы убрали этот флаг, остановите и удалите контейнер вручную:

```bash
docker stop dbvm-astralinux
docker rm dbvm-astralinux
```

Образ можно удалить из локального реестра, когда он больше не нужен:

```bash
docker rmi registry.dbvm.com/dbvm-astralinux-2.12.46
```

Следующий шаг — [Первая база](first-database.md).

[Назад к разделу](README.md) · [На главную](../README.md)
