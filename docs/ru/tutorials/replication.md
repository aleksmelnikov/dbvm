[Назад к разделу](README.md) · [На главную](../README.md)

# Репликация двух баз

Настроим репликацию `Active — Standby` между двумя базами DBVM: создадим
одинаковые таблицы, объект репликации, запустим его и проверим, что новая строка
появилась во второй базе.

## Содержание

1. [Запуск контейнеров](#1-запуск-контейнеров)
2. [IP-адреса контейнеров](#2-ip-адреса-контейнеров)
3. [Проверка порта репликации](#3-проверка-порта-репликации)
4. [Схемы и таблицы](#4-схемы-и-таблицы)
5. [Создание репликации](#5-создание-репликации)
6. [Запуск репликации](#6-запуск-репликации)
7. [Проверка репликации](#7-проверка-репликации)
8. [Останов и удаление](#8-останов-и-удаление)
9. [Завершение](#9-завершение)

## 1. Запуск контейнеров

Запустим два контейнера с включённым портом репликации:

```bash
docker run -d --name dbvm-rep-pr -u altibase -e MODE=daemon -e MASTER_REP_PORT=35001 registry.dbvm.com/dbvm-astralinux-2.12.46
docker run -d --name dbvm-rep-by -u altibase -e MODE=daemon -e MASTER_REP_PORT=35001 registry.dbvm.com/dbvm-astralinux-2.12.46
```

Флаги команды:

- `-d` — запуск в фоновом режиме;
- `--name dbvm-rep-pr` — имя первого контейнера (второй — `dbvm-rep-by`);
- `-u altibase` — пользователь внутри контейнера;
- `-e MODE=daemon` — создать и запустить БД, затем ожидать;
- `-e MASTER_REP_PORT=35001` — порт репликации;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — имя образа.

Дождитесь готовности обеих баз:

```bash
docker logs dbvm-rep-pr | grep 'STARTUP Process SUCCESS'
docker logs dbvm-rep-by | grep 'STARTUP Process SUCCESS'
```

```text
--- STARTUP Process SUCCESS ---
--- STARTUP Process SUCCESS ---
```

## 2. IP-адреса контейнеров

Сохраним IP-адреса в переменные:

```bash
IP_PR=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' dbvm-rep-pr)
IP_BY=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' dbvm-rep-by)
echo "$IP_PR $IP_BY"
```

```text
172.17.0.3 172.17.0.4
```

Флаги команды:

- `-f` — шаблон вывода `docker inspect`;
- `dbvm-rep-pr`, `dbvm-rep-by` — имена контейнеров.

Это адреса текущего запуска; при следующем запуске значения могут отличаться.

## 3. Проверка порта репликации

Проверим порт в обеих базах:

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
set vertical on;
SELECT NAME, VALUE1 FROM V$PROPERTY WHERE NAME = 'REPLICATION_PORT_NO';
exit;
EOF
```

Флаги команды:

- `-i` — передать команды через стандартный ввод;
- `dbvm-rep-pr`, `dbvm-rep-by` — имена контейнеров;
- `isql`: `-u sys` — пользователь, `-p manager` — пароль, `-sysdba` — режим SYSDBA.

```text
NAME   : REPLICATION_PORT_NO
VALUE1 : 35001

1 row selected.
```

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
set vertical on;
SELECT NAME, VALUE1 FROM V$PROPERTY WHERE NAME = 'REPLICATION_PORT_NO';
exit;
EOF
```

```text
NAME   : REPLICATION_PORT_NO
VALUE1 : 35001

1 row selected.
```

## 4. Схемы и таблицы

DDL не реплицируется, поэтому создадим пользователя `hh` и таблицу `employees`
в обеих базах. Таблица репликации обязательно должна иметь первичный ключ.

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u sys -p manager' <<EOF
CONNECT sys/manager as sysdba;
CREATE USER hh IDENTIFIED BY hh DEFAULT TABLESPACE SYS_TBS_DISK_DATA;
CONNECT hh/hh;
CREATE TABLE employees (
    id         INTEGER PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name  VARCHAR(50) NOT NULL,
    position   VARCHAR(50),
    salary     NUMERIC(10,2),
    hired_at   DATE
);
INSERT INTO employees VALUES (1, 'John', 'Doe', 'Manager', 50000, TO_DATE('2022-01-15','YYYY-MM-DD'));
INSERT INTO employees VALUES (2, 'Anna', 'Petrovich', 'Developer', 65000, TO_DATE('2022-05-20','YYYY-MM-DD'));
INSERT INTO employees VALUES (3, 'Helen', 'Semenova', 'HR Specialist', 45000, TO_DATE('2022-03-10','YYYY-MM-DD'));
COMMIT;
exit;
EOF
```

Флаги команды:

- `-i` — передать команды через стандартный ввод;
- `dbvm-rep-pr`, `dbvm-rep-by` — имена контейнеров;
- `isql`: `-s localhost` — сервер, `-u sys` — пользователь, `-p manager` — пароль.

```text
Connect success.
Connect success.
Create success.
Create success.
1 row inserted.
1 row inserted.
1 row inserted.
Commit success.
```

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u sys -p manager' <<EOF
CONNECT sys/manager as sysdba;
CREATE USER hh IDENTIFIED BY hh DEFAULT TABLESPACE SYS_TBS_DISK_DATA;
CONNECT hh/hh;
CREATE TABLE employees (
    id         INTEGER PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name  VARCHAR(50) NOT NULL,
    position   VARCHAR(50),
    salary     NUMERIC(10,2),
    hired_at   DATE
);
INSERT INTO employees VALUES (1, 'John', 'Doe', 'Manager', 50000, TO_DATE('2022-01-15','YYYY-MM-DD'));
INSERT INTO employees VALUES (2, 'Anna', 'Petrovich', 'Developer', 65000, TO_DATE('2022-05-20','YYYY-MM-DD'));
INSERT INTO employees VALUES (3, 'Helen', 'Semenova', 'HR Specialist', 45000, TO_DATE('2022-03-10','YYYY-MM-DD'));
COMMIT;
exit;
EOF
```

```text
Connect success.
Connect success.
Create success.
Create success.
1 row inserted.
1 row inserted.
1 row inserted.
Commit success.
```

## 5. Создание репликации

Создадим объект репликации в каждой базе, указав адрес другой базы и порт
`35001`. Команда собирается в оболочке хоста, поэтому IP подставляется из
переменных.

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc "source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt" <<EOF
CREATE REPLICATION rep1 WITH '$IP_BY',35001 FROM hh.employees TO hh.employees;
exit;
EOF
```

```text
Create success.
```

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc "source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt" <<EOF
CREATE REPLICATION rep1 WITH '$IP_PR',35001 FROM hh.employees TO hh.employees;
exit;
EOF
```

```text
Create success.
```

## 6. Запуск репликации

Запустим репликацию в базе `dbvm-rep-pr`:

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
alter replication rep1 start;
exit;
EOF
```

```text
Alter success.
```

Проверим состояние отправителя и получателя.

**dbvm-rep-pr (отправитель)**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
select REP_NAME, START_FLAG, NET_ERROR_FLAG, SENDER_IP, PEER_IP, PEER_PORT,
       REPL_MODE, ACT_REPL_MODE from v$repsender;
exit;
EOF
```

```text
REP_NAME       : REP1
START_FLAG     : 0
NET_ERROR_FLAG : 0
SENDER_IP      : 172.17.0.3
PEER_IP        : 172.17.0.4
PEER_PORT      : 35001
REPL_MODE      : LAZY
ACT_REPL_MODE  : LAZY

1 row selected.
```

**dbvm-rep-by (получатель)**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
select REP_NAME, MY_IP, MY_PORT, PEER_IP, INSERT_SUCCESS_COUNT
from v$repreceiver;
exit;
EOF
```

```text
REP_NAME             : REP1
MY_IP                : 172.17.0.4
MY_PORT              : 35001
PEER_IP              : 172.17.0.3
INSERT_SUCCESS_COUNT : 0

1 row selected.
```

## 7. Проверка репликации

Добавим строку в базу `dbvm-rep-pr`:

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u hh -p hh' <<EOF
INSERT INTO employees VALUES (4, 'Tom', 'Jones', 'Developer', 52000, TO_DATE('2023-01-15','YYYY-MM-DD'));
COMMIT;
exit;
EOF
```

```text
1 row inserted.
Commit success.
```

Проверим её в базе `dbvm-rep-by`:

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u hh -p hh' <<EOF
set vertical on;
SELECT id, first_name, last_name, salary FROM employees WHERE id=4;
exit;
EOF
```

```text
ID         : 4
FIRST_NAME : Tom
LAST_NAME  : Jones
SALARY     : 52000

1 row selected.
```

Счётчик вставок у получателя увеличился:

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
select INSERT_SUCCESS_COUNT from v$repreceiver;
exit;
EOF
```

```text
INSERT_SUCCESS_COUNT
--------------------
1

1 row selected.
```

## 8. Останов и удаление

Остановим репликацию в `dbvm-rep-pr` и удалим объект в обеих базах.

**dbvm-rep-pr**

```bash
docker exec -i dbvm-rep-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
alter replication rep1 stop;
drop replication rep1;
exit;
EOF
```

```text
Alter success.
Drop success.
```

**dbvm-rep-by**

```bash
docker exec -i dbvm-rep-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba -noprompt' <<EOF
drop replication rep1;
exit;
EOF
```

```text
Drop success.
```

## 9. Завершение

> **Внимание:** `docker rm` удаляет контейнеры и все данные внутри них.

Завершите сеансы и удалите контейнеры:

```bash
docker stop dbvm-rep-pr dbvm-rep-by
docker rm dbvm-rep-pr dbvm-rep-by
```

[Назад к разделу](README.md) · [На главную](../README.md)
