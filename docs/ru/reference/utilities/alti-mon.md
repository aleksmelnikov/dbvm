[Назад к разделу](../README.md) · [На главную](../../README.md)

# altiMon

Следит за процессом сервера и состоянием хоста, записывая метрики в журналы.
Скрипт `altimon.sh` запускает Java-приложение `altiMon/altimon.jar`.

**Для работы требуются:** Java 8 или новее, переменные `JAVA_HOME` и
`ALTIBASE_HOME`, утилита `ps` и переменная `USER`; доступ к
`$ALTIBASE_HOME/altiMon`. Для метрик ОС — нативная библиотека PICL.

## Содержание

1. [Синтаксис](#1-синтаксис)
2. [Настройка](#2-настройка)
3. [Пример вызова](#3-пример-вызова)
4. [Журналы](#4-журналы)
5. [Нерешённые вопросы](#5-нерешённые-вопросы)

## 1. Синтаксис

```text
altimon.sh {start | stop}
```

`start` запускает мониторинг в фоне, сначала печатает содержимое
`altimon_stderr.log`, затем новые строки `altimon.log`;
`stop` завершает процесс по PID из `altiMon/altimon.pid`. Обе команды ищут
процесс через `ps -ef` и фильтр по `$USER`: если `ps` нет или переменная пуста,
`start` не увидит уже запущенный экземпляр, а `stop` не остановит его — тогда
процесс завершают `kill` по PID из `altimon.pid`.

## 2. Настройка

Основной файл — `$ALTIBASE_HOME/altiMon/conf/config.xml`. Метрики задаются в
`Metrics.xml` и `GroupMetrics.xml` в том же каталоге.

| Параметр | Назначение |
|---|---|
| `Altimon/@monitorOsMetric` | Собирать метрики ОС: `true` или `false`. |
| `LogDir` | Каталог журналов; по умолчанию `logs`. |
| `Interval` | Период сбора метрик, секунды. |
| `MaintenancePeriod` | Срок хранения журналов, дни. |
| `DBConnectionWatchdogCycle` | Период проверки подключения к БД, секунды. |
| `DateFormat` | Формат даты в журналах. |
| `Target/@Name` | Имя контролируемой базы. |
| `HomeDirectory` | Каталог сервера; по умолчанию `$ALTIBASE_HOME`. |
| `User` | Пользователь БД; по умолчанию `sys`. |
| `Password` | Пароль; атрибут `Encrypted` обязателен (`Yes`/`No`); при `No` утилита шифрует пароль и перезаписывает `config.xml`. |
| `Port` | Порт сервера. |
| `DbName` | Имя базы. |
| `NLS` | Кодировка подключения. |
| `IPv6` | Использовать IPv6. |
| `ConnectionProperties` | Дополнительные свойства подключения. |

Метрики ОС собираются через PICL (Platform Information Collection Library) —
нативную библиотеку, которую Java-приложение загружает через JNI. Её путь
задаётся переменной `PICL_LIB` в `altimon.sh`. Если платформа не
поддерживается, altiMon завершается с `Failed to load the PICL C library`;
тогда `monitorOsMetric` ставят в `false`, и остаются метрики БД.

`User`, `Password`, `Port` и `DbName` должны соответствовать целевой базе.

## 3. Пример вызова

```bash
altimon.sh start
```

```text
INFO | ... | Initializing and testing the SQL metric (SESSION_COUNT)...
INFO | ... | --- STARTUP altimon SUCCESS ---
```

```bash
altimon.sh stop
```

```text
Shutting down...
INFO | ... | --- SHUTDOWN altimon SUCCESS ---
```

## 4. Журналы

В `$ALTIBASE_HOME/altiMon/logs` создаются:

- `altimon.log` — ход работы;
- `<МЕТРИКА>.log` — значения (`SESSION_COUNT.log`, `MEMSTAT_SUM.log` и т. д.);
- `OsMetrics.log` — все метрики ОС;
- `alert.log` — предупреждения WARNING/CRITICAL;
- `<имя группы>.csv` — групповые метрики (`group1.csv`, `group2.csv`);
- `report.html` — отчёт о конфигурации, создаваемый при запуске.

Файл `altimon_stderr.log` лежит в `$ALTIBASE_HOME/altiMon`.

## 5. Нерешённые вопросы

- PICL не поддерживает современные ядра: загрузчик распознаёт только Linux с
  ядром 2.x или 3.x. На ядре 6.17 метрики ОС не собираются, и при
  `monitorOsMetric="true"` altiMon завершается с `Failed to load the PICL C
  library`. Даже при `monitorOsMetric="false"` групповые метрики, ссылающиеся
  на метрики ОС, пишут исключения PICL в `altimon_stderr.log`; на метрики БД
  это не влияет.

[Назад к разделу](../README.md) · [На главную](../../README.md)
