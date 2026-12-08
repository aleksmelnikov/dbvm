[Назад к разделу](../README.md) · [На главную](../../README.md)

# killCheckServer

Завершает запущенную утилиту `checkServer`.

**Для работы требуется:** Запущенная утилита `checkServer`.

## Содержание

1. [Синтаксис](#1-синтаксис)
2. [Пример](#2-пример)

## 1. Синтаксис

```text
killCheckServer
```

Утилита не принимает параметров.

## 2. Пример

```bash
killCheckServer
```

```text
checkServer killed.
```

После успешного завершения удаляется файл
`$ALTIBASE_HOME/trc/checkServer.pid`, код возврата — `0`.

Если `checkServer` не запущен и PID-файла нет, выводится
`ERROR CODE : -27`, код возврата — `255`.

[Назад к разделу](../README.md) · [На главную](../../README.md)
