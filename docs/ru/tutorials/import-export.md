[Назад к разделу](README.md) · [На главную](../README.md)

# Импорт и экспорт данных

Логический бекап таблицы: выгрузка структуры и данных в файлы утилитой
`iloader`, изменение таблицы и восстановление содержимого из файла. Пример
выполняется в контейнере из [быстрого старта](quick-start.md).

## Содержание

1. [Запуск контейнера](#1-запуск-контейнера)
2. [Таблица для примера](#2-таблица-для-примера)
3. [FORM-файл](#3-form-файл)
4. [Выгрузка данных](#4-выгрузка-данных)
5. [Изменение данных](#5-изменение-данных)
6. [Загрузка данных из файла](#6-загрузка-данных-из-файла)
7. [Проверка результата](#7-проверка-результата)
8. [Завершение](#8-завершение)

## 1. Запуск контейнера

Нам нужна оболочка ОС внутри контейнера, поэтому используем режим `shell`:

```bash
docker run --name dbvm-iloader -it --rm -e MODE=shell -u altibase registry.dbvm.com/dbvm-astralinux-2.12.46
```

Флаги команды:

- `run` — создание и запуск контейнера;
- `--name dbvm-iloader` — имя контейнера;
- `-it` — интерактивный режим с терминалом;
- `--rm` — удаление контейнера при выходе;
- `-e MODE=shell` — после запуска БД открывается оболочка ОС;
- `-u altibase` — пользователь внутри контейнера;
- последний аргумент — имя образа.

> **Внимание:** флаг `--rm` удаляет контейнер при выходе, а вместе с ним —
> данные, созданные внутри контейнера. Для демонстрации это допустимо; если
> данные нужно сохранить, запускайте контейнер без `--rm`.

## 2. Таблица для примера

Подключимся к БД и создадим таблицу с двумя строками:

```bash
isql -s localhost -u sys -p manager
```

Флаги команды:

- `-s localhost` — имя или IP-адрес сервера; `localhost` — сервер внутри контейнера;
- `-u sys` — имя пользователя БД;
- `-p manager` — пароль пользователя.

```sql
CREATE TABLE export_demo (id INTEGER, name VARCHAR(20));
INSERT INTO export_demo VALUES (1, 'alpha');
INSERT INTO export_demo VALUES (2, 'beta');
COMMIT;
SELECT * FROM export_demo;
exit;
```

```text
Create success.
1 row inserted.
1 row inserted.
Commit success.
ID          NAME
---------------
1           alpha
2           beta
2 rows selected.
```

## 3. FORM-файл

`iloader` выгружает данные в формате, который описывается FORM-файлом. Создадим
его командой `formout` и посмотрим содержимое:

```bash
cd ~
iloader -s localhost -u sys -p manager formout -T export_demo -f export_demo.fmt
```

Флаги команды:

- `-s localhost` — сервер;
- `-u sys` — пользователь БД;
- `-p manager` — пароль пользователя;
- `formout` — создать FORM-файл;
- `-T export_demo` — таблица;
- `-f export_demo.fmt` — имя FORM-файла.

```bash
cat export_demo.fmt
```

```text
table EXPORT_DEMO
{
"ID" integer;
"NAME" varchar (20);
}
DATA_NLS_USE=UTF8
```

Значение зависит от кодировки подключения (`NLS_USE`).

## 4. Выгрузка данных

Команда `out` записывает строки таблицы в файл данных:

```bash
iloader -s localhost -u sys -p manager out -f export_demo.fmt -d export_demo.dat
```

Флаги команды:

- `-s localhost` — сервер;
- `-u sys` — пользователь БД;
- `-p manager` — пароль пользователя;
- `out` — выгрузить данные;
- `-f export_demo.fmt` — FORM-файл;
- `-d export_demo.dat` — файл данных.

```text
     DOWNLOAD : 5.3050 msec

     Total 2 record download(EXPORT_DEMO)
```

```bash
cat export_demo.dat
```

```text
1,"alpha"
2,"beta"
```

## 5. Изменение данных

Удалим одну строку, чтобы потом восстановить таблицу из файла:

```bash
isql -s localhost -u sys -p manager
```

Флаги команды:

- `-s localhost` — сервер;
- `-u sys` — пользователь БД;
- `-p manager` — пароль пользователя.

```sql
DELETE FROM export_demo WHERE id=2;
SELECT * FROM export_demo;
exit;
```

```text
1 row deleted.
ID          NAME
---------------
1           alpha
1 row selected.
```

## 6. Загрузка данных из файла

Команда `in` с режимом `replace` заменяет содержимое таблицы данными из файла.
Файлы `-log` и `-bad` получают журнал загрузки и строки с ошибками:

```bash
iloader -s localhost -u sys -p manager in -f export_demo.fmt -d export_demo.dat \
  -mode replace -log export_demo.log -bad export_demo.bad
```

Флаги команды:

- `-s localhost` — сервер;
- `-u sys` — пользователь БД;
- `-p manager` — пароль пользователя;
- `in` — загрузить данные;
- `-f export_demo.fmt` — FORM-файл;
- `-d export_demo.dat` — файл данных;
- `-mode replace` — заменить содержимое таблицы;
- `-log export_demo.log` — журнал загрузки;
- `-bad export_demo.bad` — строки с ошибками.

```text
     UPLOAD : 19.1840 msec

     Load Count  : 2(EXPORT_DEMO)
```

## 7. Проверка результата

Снова подключимся к БД и убедимся, что обе строки восстановлены:

```bash
isql -s localhost -u sys -p manager
```

Флаги команды:

- `-s localhost` — сервер;
- `-u sys` — пользователь БД;
- `-p manager` — пароль пользователя.

```sql
SELECT * FROM export_demo;
exit;
```

```text
ID          NAME
---------------
1           alpha
2           beta
2 rows selected.
```

Проверим журнал загрузки:

```bash
cat export_demo.log
cat export_demo.bad
```

```text
<DataLoad>
TableName : EXPORT_DEMO
Start Time : Mon Nov 23 13:34:42 2026
End Time : Mon Nov 23 13:34:42 2026
Total Row Count : 2
Load Row Count  : 2
Error Row Count : 0
```

Файл `export_demo.bad` пуст — ошибок при загрузке не было.

## 8. Завершение

Выйдите из оболочки контейнера:

```bash
exit
```

Дальше — [завершение работы с контейнером](quick-start.md#5-завершение-работы-с-контейнером).

[Назад к разделу](README.md) · [На главную](../README.md)
