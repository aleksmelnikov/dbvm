<p align="center">
  <img src="docs/dbvm-logo.png" alt="Logo">
</p>

<p align="center">
  <a href="README.md">English</a> · <b>Русский</b>
</p>

# DBVM

Универсальная реляционная СУБД с гибридным хранением данных на диске и в памяти,
Oracle-совместимым SQL и PL/SQL-совместимым процедурным языком PSM.

<p align="center">
  <img src="docs/dbvm-hybrid-storage.png" alt="Гибридное хранение DBVM: память и диск" width="640">
</p>

## Ключевые возможности

- **Гибридное хранение.** Горячие данные можно держать в памяти, а основной
  объём — на диске. Обе модели работают в одном сервере.
- **Oracle-совместимый SQL.** Знакомые конструкции SQL и архитектура,
  близкая к Oracle, упрощают перенос приложений и работу команды.
- **PL/SQL-совместимый PSM.** Хранимые процедуры, функции, триггеры, пакеты,
  курсоры, обработка исключений и динамический SQL.
- **Поддерживает cтандартные пакеты** `DBMS_*`, `STANDARD`, `SYS_*`, `UTL_*`.
- **MVCC и ACID.** Конкурентный доступ без лишних блокировок и
  транзакционная целостность данных.
- **Репликация и Database Link.** Обмен данными между экземплярами DBVM и
  доступ к удалённым базам через единый SQL-интерфейс.
- **Открытый код.** DBVM развивается как открытый форк Altibase Community
  Edition.

## Ограничения и особенности

- Проект развивает Oracle-совместимый синтаксис и PL/SQL-совместимый PSM,
  чтобы перенос приложений и использование навыков команды был проще.
  Но полная совместимость не гарантируется.

## Быстрый старт

- Быстрый старт: [RU](https://aleksmelnikov.github.io/dbvm/ru/tutorials/quick-start.html) /
  [EN](https://aleksmelnikov.github.io/dbvm/en/tutorials/quick-start.html).
- Быстрый старт (зеркало): [RU](https://dbvmcom.sourcecraft.site/dbvm/ru/tutorials/quick-start.html) /
  [EN](https://dbvmcom.sourcecraft.site/dbvm/en/tutorials/quick-start.html).

## Документация

- Документация DBVM: [RU](https://aleksmelnikov.github.io/dbvm/ru/index.html) /
  [EN](https://aleksmelnikov.github.io/dbvm/en/index.html) — учебники,
  руководства, справочник и описание архитектуры.
- Документация DBVM (зеркало): [RU](https://dbvmcom.sourcecraft.site/dbvm/ru/reference/index.html) /
  [EN](https://dbvmcom.sourcecraft.site/dbvm/en/reference/index.html).
- [Установка из пакетов](pkg/native/README.md) — сборка RPM/DEB, установка
  и проверка.
- [Сборка из исходников](INSTALL.Fedora.md) — подготовка окружения и
  сборка на Fedora.
- Исторический README оригинального проекта доступен в
  [docs/legacy/README-orig.md](docs/legacy/README-orig.md) только для
  ознакомления.

## Лицензия

Условия лицензирования и список лицензий приведены в [COPYING.readme](COPYING.readme).

## Участие в проекте

Issues, предложения и pull request'ы приветствуются. Если хотите помочь,
начните с [CONTRIBUTING.md](CONTRIBUTING.md).

## Донаты

Развитие проекта можно поддержать:

- ETH: `0x176080a4074AAf0792d32cA8eE94777070668C7E`
- BTC: `bc1qlk93dac9q23uk09vzmfa5204a5jc3wdcy6cf3k`
- SOL: `8dXF6kNCWf4KPSP3J49i4KNz4SgypPJ4Zbmd1xrxq3xN`
