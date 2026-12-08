[Назад к разделу](README.md) · [На главную](../README.md)

# Dblink

Связываем две базы DBVM через database link и проверяем запрос к удалённой базе
по созданному линку.

## Содержание

1. [Запуск контейнеров](#1-запуск-контейнеров)
2. [IP-адреса контейнеров](#2-ip-адреса-контейнеров)
3. [Настройка dblink.conf](#3-настройка-dblinkconf)
4. [Перезапуск линкера](#4-перезапуск-линкера)
5. [Создание dblink](#5-создание-dblink)
6. [Работа через dblink](#6-работа-через-dblink)
7. [Удаление dblink](#7-удаление-dblink)
8. [Завершение](#8-завершение)

## 1. Запуск контейнеров

Запустим два контейнера с базами — `dbvm-pr` и `dbvm-by`:

```bash
docker run -d --name dbvm-pr -u altibase -e MODE=daemon registry.dbvm.com/dbvm-astralinux-2.12.46
docker run -d --name dbvm-by -u altibase -e MODE=daemon registry.dbvm.com/dbvm-astralinux-2.12.46
```

Флаги команды:

- `-d` — запуск в фоновом режиме;
- `--name dbvm-pr` — имя первого контейнера (для второго — `dbvm-by`);
- `-u altibase` — пользователь внутри контейнера;
- `-e MODE=daemon` — создать и запустить БД, затем ожидать;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — имя образа.

Дождитесь готовности обеих баз:

```bash
docker logs dbvm-pr | grep 'STARTUP Process SUCCESS'
docker logs dbvm-by | grep 'STARTUP Process SUCCESS'
```

```text
--- STARTUP Process SUCCESS ---
--- STARTUP Process SUCCESS ---
```

## 2. IP-адреса контейнеров

Сохраним IP-адреса обоих контейнеров в переменные:

```bash
IP_PR=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' dbvm-pr)
IP_BY=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' dbvm-by)
echo "$IP_PR $IP_BY"
```

Флаги команды:

- `-f` — шаблон вывода `docker inspect`;
- `dbvm-pr`, `dbvm-by` — имена контейнеров.

```text
172.17.0.3 172.17.0.4
```

Это адреса текущего запуска; при следующем запуске значения могут отличаться.

## 3. Настройка dblink.conf

В каждом контейнере укажем адрес другой базы для ресурса `target1`. В шаблоне
задан `127.0.0.1:4111`, его нужно заменить на IP второго контейнера и порт
`20300`:

```bash
docker exec dbvm-pr bash -lc "source /home/altibase/set_altibase.env; sed -i -e 's/127.0.0.1:4111/$IP_BY:20300/g' \$ALTIBASE_HOME/conf/dblink.conf"
docker exec dbvm-by bash -lc "source /home/altibase/set_altibase.env; sed -i -e 's/127.0.0.1:4111/$IP_PR:20300/g' \$ALTIBASE_HOME/conf/dblink.conf"
```

Флаги команды:

- `dbvm-pr`, `dbvm-by` — имена контейнеров;
- `$IP_BY`, `$IP_PR` — IP-адреса контейнеров;
- `bash -lc` — оболочка с загруженным окружением;
- `sed -i` — заменить адрес в файле на месте.

Проверим результат в обоих контейнерах:

```bash
docker exec dbvm-pr bash -lc 'source /home/altibase/set_altibase.env; grep -A3 "NAME           = \"target1\"" $ALTIBASE_HOME/conf/dblink.conf'
docker exec dbvm-by bash -lc 'source /home/altibase/set_altibase.env; grep -A3 "NAME           = \"target1\"" $ALTIBASE_HOME/conf/dblink.conf'
```

```text
            NAME           = "target1"
            JDBC_DRIVER    = "/home/altibase/altibase_home/lib/Altibase.jar"
            CONNECTION_URL = "jdbc:Altibase://172.17.0.4:20300/mydb"
            USER           = "sys"

            NAME           = "target1"
            JDBC_DRIVER    = "/home/altibase/altibase_home/lib/Altibase.jar"
            CONNECTION_URL = "jdbc:Altibase://172.17.0.3:20300/mydb"
            USER           = "sys"
```

## 4. Перезапуск линкера

Откройте два терминала — по одному для каждой базы. Подключимся к каждой
базе в режиме SYSDBA и перезапустим процесс линкера:

```bash
docker exec -it dbvm-pr bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba'
docker exec -it dbvm-by bash -lc 'source /home/altibase/set_altibase.env; isql -u sys -p manager -sysdba'
```

Флаги команды:

- `-it` — интерактивный режим с терминалом;
- `dbvm-pr`, `dbvm-by` — имена контейнеров;
- `isql`: `-u sys` — пользователь, `-p manager` — пароль, `-sysdba` — режим SYSDBA.

В каждом сеансе:

```sql
alter database linker stop;
alter database linker start;
```

```text
Alter success.
Alter success.
```

## 5. Создание dblink

Создадим приватный линк в обеих базах — в каждом контейнере он указывает на второй.

**dbvm-pr**

```sql
CONNECT sys/manager as sysdba;
CREATE PRIVATE DATABASE LINK link1 CONNECT TO sys IDENTIFIED BY manager USING target1;
```

```text
Connect success.
Create success.
```

**dbvm-by**

```sql
CONNECT sys/manager as sysdba;
CREATE PRIVATE DATABASE LINK link1 CONNECT TO sys IDENTIFIED BY manager USING target1;
```

```text
Connect success.
Create success.
```

`target1` — имя ресурса из `dblink.conf`, которое мы настроили в разделе 3.

## 6. Работа через dblink

Сравним сигнатуру локальной базы и базы за линком в обоих контейнерах.

**dbvm-pr**

```sql
set vertical on;
select 'local', DB_SIGNATURE from v$database;
select 'remote', DB_SIGNATURE from v$database@link1;
```

```text
'LOCAL'      : local
DB_SIGNATURE : 4E76170A06D1-6B048667:0003C2CC-1EE02DF9

1 row selected.

'REMOTE'     : remote
DB_SIGNATURE : F2601B9149D1-6B048667:0003171D-1EE02DF9

1 row selected.
```

**dbvm-by**

```sql
set vertical on;
select 'local', DB_SIGNATURE from v$database;
select 'remote', DB_SIGNATURE from v$database@link1;
```

```text
'LOCAL'      : local
DB_SIGNATURE : F2601B9149D1-6B048667:0003171D-1EE02DF9

1 row selected.

'REMOTE'     : remote
DB_SIGNATURE : 4E76170A06D1-6B048667:0003C2CC-1EE02DF9

1 row selected.
```

Сигнатура за линком совпадает с локальной сигнатурой другого контейнера. Конкретные значения при каждом запуске будут другими.

## 7. Удаление dblink

Удалим линк в обеих базах:

**dbvm-pr**

```sql
drop private database link link1;
```

```text
Drop success.
```

**dbvm-by**

```sql
drop private database link link1;
```

```text
Drop success.
```

## 8. Завершение

> **Внимание:** `docker rm` удаляет контейнеры и все данные внутри них.

Завершите оба сеанса и удалите контейнеры:

```sql
exit;
```

```bash
docker stop dbvm-pr dbvm-by
docker rm dbvm-pr dbvm-by
```

[Назад к разделу](README.md) · [На главную](../README.md)
