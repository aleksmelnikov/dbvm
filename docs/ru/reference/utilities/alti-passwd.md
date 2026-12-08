[Назад к разделу](../README.md) · [На главную](../../README.md)

# altipasswd

Приводит пароль в файле `$ALTIBASE_HOME/conf/syspassword` в соответствие с новым
паролем пользователя SYS.

**Для работы требуются:** `ALTIBASE_HOME`, читаемый
`$ALTIBASE_HOME/conf/altibase.properties`, права на чтение и запись
`$ALTIBASE_HOME/conf/syspassword` и интерактивный терминал: утилита запрашивает
пароли через `getpass`. Для автоматизации нужен `expect` или аналогичный
инструмент.

## Содержание

1. [Синтаксис](#1-синтаксис)
2. [Назначение](#2-назначение)
3. [Пример](#3-пример)

## 1. Синтаксис

```text
altipasswd
```

## 2. Назначение

Когда БД не находится в состоянии SERVICE, административные команды выполняются
в isql с ключом `-sysdba`, а пароль SYS берётся из файла `syspassword`. После
изменения пароля оператором `ALTER USER` файл нужно обновить. Иначе при запуске
и административных подключениях вне состояния SERVICE проверка идёт по файлу
`syspassword` и завершится ошибкой; остановка из состояния SERVICE использует
пароль базы. Также нужно заменить пароль в скриптах `$ALTIBASE_HOME/bin/server`,
`is` и `il`.

## 3. Пример

Сменим пароль SYS в базе:

```sql
ALTER USER SYS IDENTIFIED BY manager1234;
```

```text
Alter success.
```

Затем обновим файл паролей. Утилита ждёт ввода с терминала, поэтому в примере
используется `expect`:

```bash
expect -f /dev/stdin <<EOF
set timeout 10
spawn altipasswd
expect "Previous Password"
send -- "manager\r"
expect "New Password"
send -- "manager1234\r"
expect "Retype New Password"
send -- "manager1234\r"
expect eof
EOF
```

```text
spawn altipasswd
Previous Password :
New Password :
Retype New Password :
```

Проверка: подключение с новым паролем проходит, со старым — нет.

```bash
isql -s localhost -u sys -p manager1234 -sysdba
```

```text
ISQL_CONNECTION = UNIX, SERVER = localhost
```

```bash
isql -s localhost -u sys -p manager -sysdba
```

```text
[ERR-4102E : Invalid password]
```

[Назад к разделу](../README.md) · [На главную](../../README.md)
