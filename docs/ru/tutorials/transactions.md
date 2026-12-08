[Назад к разделу](README.md) · [На главную](../README.md)

# Транзакции и видимость

Как изменения одного сеанса становятся видны другому: два сеанса isql,
изменение строки без фиксации, `COMMIT` и `ROLLBACK`. Пример выполняется с
контейнером из [быстрого старта](quick-start.md).

## Содержание

1. [Запуск контейнера](#1-запуск-контейнера)
2. [Таблица и начальная строка](#2-таблица-и-начальная-строка)
3. [Два сеанса](#3-два-сеанса)
4. [Изменение без фиксации](#4-изменение-без-фиксации)
5. [Фиксация изменений](#5-фиксация-изменений)
6. [Откат изменений](#6-откат-изменений)
7. [Завершение](#7-завершение)

## 1. Запуск контейнера

Контейнер должен работать в фоне — к нему подключатся два сеанса:

```bash
docker run -d --name dbvm-tx -u altibase -e MODE=daemon registry.dbvm.com/dbvm-astralinux-2.12.46
```

Флаги команды:

- `-d` — запуск в фоновом режиме;
- `--name dbvm-tx` — имя контейнера;
- `-u altibase` — пользователь внутри контейнера;
- `-e MODE=daemon` — создать и запустить БД, затем ожидать;
- `registry.dbvm.com/dbvm-astralinux-2.12.46` — имя образа.

Дождитесь готовности БД:

```bash
docker logs dbvm-tx | grep 'STARTUP Process SUCCESS'
```

```text
--- STARTUP Process SUCCESS ---
```

## 2. Таблица и начальная строка

Подключимся к БД и создадим таблицу с одной строкой:

```bash
docker exec -it dbvm-tx bash -lc 'source /home/altibase/set_altibase.env; isql -s localhost -u sys -p manager'
```

Флаги команды:

- `-it` — интерактивный режим с терминалом;
- `dbvm-tx` — имя контейнера;
- `bash -lc` — запустить оболочку с загрузкой окружения;
- `isql` — подключение: `-s localhost`, `-u sys`, `-p manager`.

```sql
CREATE TABLE tx_demo (id INTEGER, name VARCHAR(20));
INSERT INTO tx_demo VALUES (1, 'alpha');
COMMIT;
exit;
```

```text
Create success.
1 row inserted.
Commit success.
```

## 3. Два сеанса

Откройте два терминала и подключитесь к БД в каждом — это сеансы A и B.
Команда подключения та же, что в разделе 2.

Перед каждой командой указано, в каком сеансе она выполняется: **Сеанс A**
или **Сеанс B**.

## 4. Изменение без фиксации

В сеансе A изменим строку, но не будем её фиксировать:

**Сеанс A**

```sql
UPDATE tx_demo SET name='changed' WHERE id=1;
```

```text
1 row updated.
```

В сеансе B пока запрос видит старое значение:

**Сеанс B**

```sql
SELECT * FROM tx_demo;
```

```text
ID          NAME
-------------------------------------
1           alpha
1 row selected.
```

## 5. Фиксация изменений

Зафиксируем изменение в сеансе A:

**Сеанс A**

```sql
COMMIT;
```

```text
Commit success.
```

Теперь сеанс B видит новое значение:

**Сеанс B**

```sql
SELECT * FROM tx_demo;
```

```text
ID          NAME
-------------------------------------
1           changed
1 row selected.
```

## 6. Откат изменений

Снова изменим строку в сеансе A, но на этот раз откатим её:

**Сеанс A**

```sql
UPDATE tx_demo SET name='second' WHERE id=1;
ROLLBACK;
```

```text
1 row updated.
Rollback success.
```

Сеанс B по-прежнему видит `(1, changed)` — откат вернул последнее
зафиксированное значение:

**Сеанс B**

```sql
SELECT * FROM tx_demo;
```

```text
ID          NAME
-------------------------------------
1           changed
1 row selected.
```

## 7. Завершение

Завершите оба сеанса:

```sql
exit;
```

> **Внимание:** `docker rm` удаляет контейнер и все данные внутри него.

Остановите и удалите контейнер:

```bash
docker stop dbvm-tx
docker rm dbvm-tx
```

[Назад к разделу](README.md) · [На главную](../README.md)
