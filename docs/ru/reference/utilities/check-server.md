[Назад к разделу](../README.md) · [На главную](../../README.md)

# checkServer

Следит за процессом сервера и при аварийном завершении выполняет заданный
сценарий — например, перезапуск. При остановке через `server stop` сценарий не
выполняется: `server` сначала вызывает `killCheckServer`.

**Для работы требуется:** Командная оболочка и права на управление процессом
сервера.

## Содержание

1. [Синтаксис](#1-синтаксис)
2. [Параметры](#2-параметры)
3. [Пример](#3-пример)

## 1. Синтаксис

```text
checkServer [-n] [-f server-restart-script-file]
```

Требуется указать хотя бы одну из опций; без параметров выводится
`USAGE : checkServer [-n] {-f server_restart_script_file}` и код возврата 255.

## 2. Параметры

| Параметр | Назначение |
|---|---|
| `-n` | Работать в текущем терминале; без него утилита уходит в фон. |
| `-f` | Сценарий перезапуска после аварийного завершения сервера. Запускается через `sh`. При штатной остановке `server stop` сначала вызывает `killCheckServer`, поэтому сценарий не выполняется. |

## 3. Пример

Запустим утилиту в текущем терминале:

```bash
checkServer -n -f ./restart.sh
```

```text
Initializing File Lock..
Check Lock File Existence..
[SUCCESS] ok. Lock File Existence..
Open File Lock..
[SUCCESS] ok. File Lock Opened..
pidFilename : $ALTIBASE_HOME/trc/checkServer.pid
[SUCCESS] ok. Waiting Altibase-Process To Lock..
```

Без `-n` утилита переходит в фон. Дождавшись завершения сервера, она выполняет
сценарий, ждёт 5 секунд и снова начинает следить за процессом.

PID хранится в `$ALTIBASE_HOME/trc/checkServer.pid`, журнал — в
`$ALTIBASE_HOME/trc/checkServer.log`. Если после аварийного завершения остался
PID-файл, запуск завершается с `ERROR CODE : -19`; файл нужно удалить.

Остановить утилиту можно через `killCheckServer` — она печатает
`checkServer killed.` и удаляет PID-файл.

[Назад к разделу](../README.md) · [На главную](../../README.md)
