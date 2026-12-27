<p align="center">
  <img src="docs/dbvm-logo.png" alt="Logo">
</p>

<p align="center">
  <a href="README.md">English</a> · <b>Русский</b>
</p>

# DBVM

Универсальная реляционная СУБД с гибридным хранением данных на диске и в памяти,
Oracle-совместимым SQL и PL/SQL-совместимым процедурным языком PSM.

## Как устроен гибрид: данные в памяти и на диске в одном запросе

<p align="center">
  <img src="docs/dbvm-tablespaces.png" alt="Табличные пространства DBVM: Memory, Disk и Volatile" width="900">
</p>

В DBVM in-memory таблицы — это не кэш дисковых страниц: данные в памяти и на диске хранятся по-разному и имеют разную внутреннюю организацию структур данных и индексов.

| Тип табличного пространства | Назначение и хранение | Журналирование и checkpoint | После перезапуска сервера |
|---|---|---|---|
| **Memory** (`SYS_TBS_MEM_DATA`, `CREATE MEMORY TABLESPACE`) | Таблицы и индексы в оперативной памяти без буферного пула; минимальные задержки | Redo-журнал и checkpoint-образы | Данные восстанавливаются по checkpoint-образам и redo-журналу |
| **Disk** (`SYS_TBS_DISK_DATA`, `CREATE DISK TABLESPACE`) | Классическое страничное хранение данных в файлах на диске через буферный пул | Redo-журнал, undo и контрольные точки | Данные восстанавливаются по файлам данных и redo-журналу |
| **Volatile** (`CREATE VOLATILE TABLESPACE`) | In-memory пространства для временных таблиц; без checkpoint-образов | Redo-журналирование и checkpoint не делаются; out-place MVCC в памяти обеспечивает `ROLLBACK` в транзакции | Данные очищаются |

На уровне SQL memory- и disk-таблицы доступны единообразно для приложения. Их можно объединять в одном JOIN, изменять в рамках одной ACID-транзакции (с MVCC: out-place для таблиц памяти и in-place с undo для дисковых таблиц) и обрабатывать в одной хранимой процедуре. Volatile-таблицы предназначены для временных данных и подчиняются ограничениям временных таблиц.

## Пример работы: объединяем данные в памяти и на диске

Ниже приведён пример: таблица активных пользовательских сессий в памяти и справочник пользователей на диске.

```sql
-- 1. Создаем таблицу активных сессий в оперативной памяти
CREATE TABLE active_sessions (
    session_id    BIGINT PRIMARY KEY,
    user_id       INTEGER NOT NULL,
    last_activity DATE
) TABLESPACE SYS_TBS_MEM_DATA;

CREATE INDEX idx_active_sessions_user_id ON active_sessions(user_id) TABLESPACE SYS_TBS_MEM_DATA;

-- 2. Создаем справочник пользователей на диске
CREATE TABLE users (
    user_id      INTEGER PRIMARY KEY,
    username     VARCHAR(64) NOT NULL
) TABLESPACE SYS_TBS_DISK_DATA;

-- 3. Заполняем тестовыми данными
INSERT INTO users VALUES (101, 'alex_dev');
INSERT INTO active_sessions VALUES (9001, 101, SYSDATE);
COMMIT;

-- 4. Выполняем обычный JOIN между таблицей в памяти и таблицей на диске
SELECT s.session_id, u.username, s.last_activity
  FROM active_sessions s
  JOIN users u ON s.user_id = u.user_id;
```

Результат выполнения запроса:

```text
SESSION_ID | USERNAME  | LAST_ACTIVITY
-----------+-----------+--------------
9001       | alex_dev  | 24-DEC-2026
```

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
