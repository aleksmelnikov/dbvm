[Назад к разделу](README.md) · [На главную](../../README.md)

# DDL

Операторы определения данных (Data Definition Language) создают, изменяют и
удаляют объекты схемы. Объект принадлежит схеме пользователя: если владелец не
указан, объект создаётся в схеме текущего пользователя. Для выполнения DDL
нужны системные привилегии (`CREATE TABLE`, `CREATE ANY TABLE`,
`ALTER ANY TABLE` и т. п.) или пользователь `SYS`. Имена объектов
нечувствительны к регистру, если не заключены в двойные кавычки; схему и
табличное пространство лучше указывать явно.

## Содержание

- [1. Базы данных](#1-базы-данных)
    - [1.1. Создание базы](#11-создание-базы)
    - [1.2. Изменение базы](#12-изменение-базы)
    - [1.3. Удаление базы](#13-удаление-базы)
- [2. Файлы](#2-файлы)
    - [2.1. Типы файлов](#21-типы-файлов)
    - [2.2. Спецификация файлов](#22-спецификация-файлов)
    - [2.3. Файлы данных и временные файлы](#23-файлы-данных-и-временные-файлы)
    - [2.4. Контрольные образы табличных пространств в памяти](#24-контрольные-образы-табличных-пространств-в-памяти)
    - [2.5. Журналы](#25-журналы)
    - [2.6. Log anchor](#26-log-anchor)
    - [2.7. Файлы резервных копий](#27-файлы-резервных-копий)
- [3. Табличные пространства](#3-табличные-пространства)
    - [3.1. Создание табличных пространств](#31-создание-табличных-пространств)
    - [3.2. Изменение табличных пространств](#32-изменение-табличных-пространств)
    - [3.3. Удаление табличных пространств](#33-удаление-табличных-пространств)
- [4. Таблицы](#4-таблицы)
    - [4.1. Создание таблицы](#41-создание-таблицы)
    - [4.2. Ограничения столбцов](#42-ограничения-столбцов)
    - [4.3. Временные таблицы](#43-временные-таблицы)
    - [4.4. Секционирование](#44-секционирование)
    - [4.5. CREATE TABLE AS SELECT](#45-create-table-as-select)
    - [4.6. Параметры хранения](#46-параметры-хранения)
    - [4.7. Изменение таблицы](#47-изменение-таблицы)
    - [4.8. Удаление, очистка и переименование таблицы](#48-удаление-очистка-и-переименование-таблицы)
    - [4.9. CONJOIN и DISJOIN](#49-conjoin-и-disjoin)
    - [4.10. Ограничения таблиц](#410-ограничения-таблиц)
- [5. Индексы](#5-индексы)
- [6. Представления](#6-представления)
- [7. Последовательности](#7-последовательности)
- [8. Синонимы](#8-синонимы)
- [9. Пользователи и роли](#9-пользователи-и-роли)
- [10. Программные объекты](#10-программные-объекты)
    - [10.1. Триггеры](#101-триггеры)
    - [10.2. Процедуры](#102-процедуры)
    - [10.3. Функции](#103-функции)
    - [10.4. Пакеты](#104-пакеты)
    - [10.5. Библиотеки](#105-библиотеки)
    - [10.6. Задания](#106-задания)
    - [10.7. Очереди](#107-очереди)
- [11. Интеграция и сервис](#11-интеграция-и-сервис)
    - [11.1. Репликация](#111-репликация)
    - [11.2. Ссылки на базы данных](#112-ссылки-на-базы-данных)
    - [11.3. Каталоги](#113-каталоги)
- [12. Метаданные](#12-метаданные)
- [13. Нерешённые вопросы](#13-нерешённые-вопросы)

## 1. Базы данных

### 1.1. Создание базы

Создаёт базу данных и системные табличные пространства. Оператор доступен
только пользователю `SYS` в режиме `SYSDBA` и только в фазе `PROCESS`.

```sql
CREATE DATABASE database_name
    INITSIZE = size
    { ARCHIVELOG | NOARCHIVELOG }
    { CHARACTER SET database_charset
      NATIONAL CHARACTER SET national_charset
    | NATIONAL CHARACTER SET national_charset
      CHARACTER SET database_charset };
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `database_name` | Обязательный | — | Имя создаваемой базы. Должно совпадать со свойством `DB_NAME`; не более 40 байт. |
| `INITSIZE = size` | Обязательный | — | Начальный размер базы в единицах `K`, `M` или `G`; без суффикса значение интерпретируется в килобайтах. Нулевое и отрицательное значение недопустимо. |
| `ARCHIVELOG` | Обязательный выбор | — | Включает режим архивирования журналов; требуется для восстановления после сбоя носителя. |
| `NOARCHIVELOG` | Обязательный выбор | — | Отключает архивирование; восстановление после сбоя носителя невозможно. |
| `CHARACTER SET database_charset` | Обязательный | — | Кодировка базы данных. Допустимые значения определяются сборкой сервера. |
| `NATIONAL CHARACTER SET national_charset` | Обязательный | — | Национальная кодировка для типов `NCHAR`/`NVARCHAR`. |

Предложения `CHARACTER SET` и `NATIONAL CHARACTER SET` обязательны; порядок
этих двух предложений может быть любым.

Пользовательские табличные пространства в `CREATE DATABASE` не задаются: они
создаются отдельно после запуска базы.

### 1.2. Изменение базы

Изменяет состояние, файлы и режим существующей базы, а также выполняет
административные операции резервного копирования и восстановления. Большинство
форм выполняется пользователем `SYS` в `SYSDBA` до фазы `SERVICE`; исключение —
`SESSION CLOSE`, для которого режим `SYSDBA` не требуется.

#### Запуск и остановка

```sql
ALTER DATABASE database_name PROCESS;
ALTER DATABASE database_name CONTROL;
ALTER DATABASE database_name META;
ALTER DATABASE database_name META UPGRADE;
ALTER DATABASE database_name META RESETLOGS;
ALTER DATABASE database_name META RESETUNDO;
ALTER DATABASE database_name SERVICE;
ALTER DATABASE database_name DOWNGRADE;

ALTER DATABASE database_name
    SHUTDOWN { NORMAL | IMMEDIATE | EXIT };
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `database_name` | Обязательный | — | Имя изменяемой базы. |
| `PROCESS` | Выбор | — | Переводит базу в фазу `PROCESS`; доступны только административные операции. |
| `CONTROL` | Выбор | — | Фаза `CONTROL`: восстановление после сбоя носителя, переименование и создание файлов, удаление табличных пространств. |
| `META` | Выбор | — | Фаза `META`: загружаются метаданные. |
| `META UPGRADE` | Выбор | — | Обновляет метаданные после завершения восстановления. |
| `META RESETLOGS` | Выбор | — | Удаляет ненужные журналы после неполного восстановления и открывает базу для дальнейшего запуска. |
| `META RESETUNDO` | Выбор | — | Принимается синтаксисом, но в текущей реализации не влияет на запуск. |
| `SERVICE` | Выбор | — | Фаза `SERVICE`: загружаются таблицы, становятся доступны репликация и обычные подключения. |
| `DOWNGRADE` | Выбор | — | Понижает версию метаданных. |
| `SHUTDOWN NORMAL` | Выбор | — | Ожидает отключения всех клиентов и завершает работу штатно. |
| `SHUTDOWN IMMEDIATE` | Выбор | — | Принудительно отключает клиентов и завершает работу штатно. |
| `SHUTDOWN EXIT` | Выбор | — | Аварийно завершает процесс сервера; при следующем запуске потребуется восстановление. |

Операции с файлами данных, контрольными образами, журналами и файлами
резервных копий описаны в [разделе 2](#2-файлы).

#### Сеансы и распределённые транзакции

```sql
ALTER DATABASE database_name
    SESSION CLOSE { session_id | USER user_name | ALL };

ALTER DATABASE database_name
    DTX { COMMIT | ROLLBACK } transaction_id;
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `database_name` | Обязательный | — | Имя базы. |
| `session_id` | Обязательный выбор | — | Идентификатор завершаемого сеанса. Текущий сеанс завершить нельзя. |
| `USER user_name` | Обязательный выбор | — | Завершает сеансы указанного пользователя; транзакции откатываются. |
| `ALL` | Обязательный выбор | — | Завершает все сеансы, кроме текущего. |
| `DTX COMMIT` | Обязательный выбор | — | Завершает указанную распределённую транзакцию фиксацией. |
| `DTX ROLLBACK` | Обязательный выбор | — | Завершает указанную распределённую транзакцию откатом. |
| `transaction_id` | Обязательный | — | Идентификатор распределённой транзакции. |

#### Резервное копирование

```sql
ALTER DATABASE BACKUP TABLESPACE tablespace_name TO 'path';
ALTER DATABASE BACKUP DATABASE TO 'path';

ALTER DATABASE BACKUP INCREMENTAL LEVEL { 0 | 1 } [CUMULATIVE]
    { DATABASE | TABLESPACE tablespace_name [, ...] }
    [WITH TAG 'tag_name'];
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `TABLESPACE tablespace_name [, ...]` | Обязательный выбор | — | Полное копирование табличного пространства; форма `BACKUP TABLESPACE` принимает одно имя, для нескольких пространств выполните отдельные операторы. |
| `DATABASE` | Обязательный выбор | — | Полное копирование всех memory- и disk-табличных пространств и log anchor. |
| `TO 'path'` | Обязательный | — | Каталог, в который записывается полная резервная копия. |
| `INCREMENTAL` | Обязательная форма | — | Выполняет инкрементное копирование. Требуется режим `ARCHIVELOG`. |
| `LEVEL 0` | Обязательный выбор | — | Базовый инкрементный уровень: копируются все используемые страницы. |
| `LEVEL 1` | Обязательный выбор | — | Копируются страницы, изменённые с предыдущего уровня. |
| `CUMULATIVE` | Опциональный | Нет | Уровень 1 копирует изменения с последнего уровня 0, а не с последнего уровня 1. |
| `WITH TAG 'tag_name'` | Опциональный | Без тега | Задаёт имя тега для последующего восстановления `FROM TAG`. |

Копирование log anchor и операции с расположением файлов резервных копий
описаны в разделах 2.6 и 2.7.

#### Восстановление и восстановление после сбоя

```sql
ALTER DATABASE RESTORE DATABASE
    [FROM TAG 'tag_name' | UNTIL TIME 'time'];

ALTER DATABASE RESTORE TABLESPACE tablespace_name [, ...];

ALTER DATABASE RECOVER DATABASE
    [FROM TAG 'tag_name' | UNTIL TIME 'time' | UNTIL CANCEL]
    [USING BACKUP LOGANCHOR];
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `RESTORE DATABASE` | Обязательная форма | — | Восстанавливает базу из полной или инкрементной резервной копии. |
| `RESTORE TABLESPACE ...` | Обязательная форма | — | Восстанавливает перечисленные табличные пространства. |
| `FROM TAG 'tag_name'` | Опциональный | Последняя доступная копия | Выбирает резервную копию по тегу. |
| `UNTIL TIME 'time'` | Опциональный | Текущий момент | Ограничивает восстановление указанным моментом времени. |
| `RECOVER DATABASE` | Обязательная форма | — | Выполняет полное или неполное восстановление с применением архивных журналов. |
| `UNTIL CANCEL` | Опциональный | — | Останавливает применение журналов на последней допустимой записи. |
| `USING BACKUP LOGANCHOR` | Опциональный | Нет | Использует резервную копию log anchor вместо текущей. |

#### Снимки данных

```sql
ALTER DATABASE BEGIN SNAPSHOT;
ALTER DATABASE END SNAPSHOT;
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `BEGIN SNAPSHOT` | Обязательная форма | — | Фиксирует SCN на момент начала снимка для выгрузки согласованных данных через iLoader. |
| `END SNAPSHOT` | Обязательная форма | — | Завершает снимок и освобождает его ресурсы. |

`BEGIN/END SNAPSHOT` управляет MVCC-снимком и не создаёт файлов; файлы
контрольных образов memory-табличных пространств описаны в разделе 2.4.

### 1.3. Удаление базы

Удаляет базу, её данные, журналы и log anchor. Выполняется пользователем `SYS`
в `SYSDBA` только в фазе `PROCESS`.

```sql
DROP DATABASE database_name;
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `database_name` | Обязательный | — | Имя удаляемой базы; должно совпадать с текущим `DB_NAME`. |

## 2. Файлы

СУБД использует несколько типов файлов: файлы данных, временные файлы,
контрольные образы табличных пространств в памяти, журналы, log anchor и
файлы резервных копий. Для разных типов предусмотрены разные операторы;
часть операций выполняется на уровне базы (`ALTER DATABASE`), часть — на
уровне табличного пространства (`ALTER TABLESPACE`), часть — на уровне
системы (`ALTER SYSTEM`).

### 2.1. Типы файлов

| Тип | Назначение | Управление |
|---|---|---|
| `DATAFILE` | Файлы данных дисковых табличных пространств. | `CREATE TABLESPACE ... DATAFILE`, `ALTER TABLESPACE ... ADD/DROP/RENAME/ALTER DATAFILE`, `ALTER DATABASE RENAME/CREATE DATAFILE`. |
| `TEMPFILE` | Временные файлы пространств `TEMPORARY`. | `CREATE TEMPORARY TABLESPACE ... TEMPFILE`, `ALTER TABLESPACE ... ADD/DROP/RENAME/ALTER TEMPFILE`. |
| `CHECKPOINT IMAGE` | Контрольные образы табличных пространств в памяти. | `CREATE MEMORY TABLESPACE ... CHECKPOINT PATH`, `ALTER TABLESPACE ... ADD/RENAME/DROP CHECKPOINT PATH`, `ALTER DATABASE CREATE CHECKPOINT IMAGE`. |
| `REDO LOG` | Журналы транзакций. | `ALTER SYSTEM SWITCH LOGFILE`; размер и число файлов задаются свойствами. |
| `ARCHIVE LOG` | Архивные журналы. | `ALTER DATABASE ARCHIVELOG/NOARCHIVELOG`, `ALTER SYSTEM ARCHIVE LOG START/STOP`. |
| `LOG ANCHOR` | Служебные файлы с информацией о журналах и файлах. | `ALTER DATABASE BACKUP LOGANCHOR`; используется при `RESTORE ... USING BACKUP LOGANCHOR`. |
| `BACKUP FILE` | Полные и инкрементные копии. | `ALTER DATABASE BACKUP ...`, `CHANGE BACKUP DIRECTORY`, `MOVE BACKUP FILE`, `DELETE OBSOLETE BACKUP FILES`, `REMOVE BACKUP INFO FILE`. |
| `PASSWORD FILE` | Файл паролей `syspassword`. | Не управляется SQL; используется утилита `altipasswd`. |

«Снапшоты» табличных пространств в памяти — это контрольные образы
(`CHECKPOINT IMAGE`). Оператор `ALTER DATABASE BEGIN/END SNAPSHOT` создаёт
MVCC-снимок и к файлам не относится.

### 2.2. Спецификация файлов

```sql
filespec ::= 'path' [SIZE n [K | M | G]] [REUSE]
    [ AUTOEXTEND { OFF
                 | ON [NEXT n [K | M | G]]
                      [MAXSIZE { n [K | M | G] | UNLIMITED }] } ]
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `'path'` | Обязательный | — | Путь к файлу. Для операций переименования в фазе `CONTROL` путь должен быть абсолютным. |
| `SIZE n [K \| M \| G]` | Опциональный | Зависит от операции и свойства сервера | Начальный размер файла. Без суффикса единица измерения — килобайты. |
| `REUSE` | Опциональный | Нет | Разрешает переиспользовать существующий файл, уничтожив его содержимое. |
| `AUTOEXTEND` | Опциональный | `OFF` | Включает или отключает автоматическое увеличение файла. |
| `NEXT n [K \| M \| G]` | Опциональный | Свойство `USER_DATA_FILE_NEXT_SIZE`; для memory/volatile — `EXPAND_CHUNK_PAGE_COUNT` | Шаг автоматического увеличения. |
| `MAXSIZE n [K \| M \| G]` | Опциональный | Свойство `USER_DATA_FILE_MAX_SIZE`; для memory/volatile — без предела | Максимальный размер файла. |
| `UNLIMITED` | Опциональный | Для memory/volatile включён | Не ограничивает максимальный размер. |

`filespec` используется в `CREATE TABLESPACE` (раздел 3.1) и в
`ALTER TABLESPACE ... ADD { DATAFILE | TEMPFILE }` (раздел 2.3).

### 2.3. Файлы данных и временные файлы

```sql
ALTER DATABASE RENAME DATAFILE 'old_path' TO 'new_path';
ALTER DATABASE CREATE DATAFILE 'old_path' [AS 'new_path'];

ALTER TABLESPACE tbs ADD { DATAFILE | TEMPFILE } filespec [, ...];
ALTER TABLESPACE tbs DROP { DATAFILE | TEMPFILE } 'path' [, ...];
ALTER TABLESPACE tbs RENAME { DATAFILE | TEMPFILE } 'old_path' [, ...]
    TO 'new_path' [, ...];
ALTER TABLESPACE tbs ALTER { DATAFILE | TEMPFILE } 'path'
    { AUTOEXTEND { ON [NEXT size] [MAXSIZE size | UNLIMITED] | OFF }
    | SIZE size };
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `ALTER DATABASE RENAME DATAFILE 'old_path' TO 'new_path'` | Обязательная форма | — | Меняет путь к существующему файлу данных. Выполняется в фазе `CONTROL`; оба пути абсолютные. |
| `ALTER DATABASE CREATE DATAFILE 'old_path' [AS 'new_path']` | Обязательная форма | Имя файла из `old_path` | Восстанавливает потерянный файл данных по данным log anchor. Выполняется в фазе `CONTROL`. |
| `ALTER TABLESPACE ... ADD { DATAFILE \| TEMPFILE } filespec` | Обязательная форма | — | Добавляет один или несколько файлов в дисковое или temporary-пространство. |
| `ALTER TABLESPACE ... DROP { DATAFILE \| TEMPFILE } 'path'` | Обязательная форма | — | Удаляет файл из пространства; физический файл удаляется вручную. |
| `ALTER TABLESPACE ... RENAME { DATAFILE \| TEMPFILE } 'old_path' TO 'new_path'` | Обязательная форма | — | Переименовывает или переносит файлы; выполняется в фазе `CONTROL`. |
| `ALTER TABLESPACE ... ALTER ... SIZE` | Обязательная форма | — | Изменяет размер файла. |
| `ALTER TABLESPACE ... ALTER ... AUTOEXTEND` | Обязательная форма | — | Изменяет параметры автоматического роста файла. |

`CREATE DATAFILE` — не обычное создание файла, а операция восстановления
после потери. Обычное создание выполняется через
`CREATE TABLESPACE ... DATAFILE 'path' ...` или
`ALTER TABLESPACE ... ADD DATAFILE 'path' ...`.

### 2.4. Контрольные образы табличных пространств в памяти

```sql
ALTER DATABASE CREATE CHECKPOINT IMAGE 'image_name';

ALTER TABLESPACE tbs ADD CHECKPOINT PATH 'path';
ALTER TABLESPACE tbs RENAME CHECKPOINT PATH 'old_path' TO 'new_path';
ALTER TABLESPACE tbs DROP CHECKPOINT PATH 'path';
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `ALTER DATABASE CREATE CHECKPOINT IMAGE 'image_name'` | Обязательная форма | — | Создаёт потерянный контрольный образ memory-табличного пространства в заданном для него каталоге. Выполняется в фазе `CONTROL`. |
| `ALTER TABLESPACE ... ADD CHECKPOINT PATH 'path'` | Обязательная форма | — | Добавляет каталог контрольных образов; выполняется в фазе `CONTROL`. |
| `ALTER TABLESPACE ... RENAME CHECKPOINT PATH 'old_path' TO 'new_path'` | Обязательная форма | — | Меняет каталог контрольных образов; выполняется в фазе `CONTROL`. |
| `ALTER TABLESPACE ... DROP CHECKPOINT PATH 'path'` | Обязательная форма | — | Удаляет каталог контрольных образов; должен остаться хотя бы один каталог. |

Контрольные образы создаются для табличных пространств в памяти. Каталоги
`CHECKPOINT PATH` можно задать при создании пространства (раздел 3.1) и
изменять операторами `ALTER TABLESPACE`. `ALTER DATABASE BEGIN/END SNAPSHOT`
управляет MVCC-снимком, а не файлами контрольных образов.

### 2.5. Журналы

```sql
ALTER DATABASE { ARCHIVELOG | NOARCHIVELOG };
ALTER SYSTEM SWITCH LOGFILE;
ALTER SYSTEM ARCHIVE LOG { START | STOP };
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `ALTER DATABASE ARCHIVELOG` | Обязательный выбор | — | Включает архивирование журналов в фазе `CONTROL`. |
| `ALTER DATABASE NOARCHIVELOG` | Обязательный выбор | — | Отключает архивирование журналов в фазе `CONTROL`. |
| `ALTER SYSTEM SWITCH LOGFILE` | Обязательная форма | — | Переключает текущий redo-журнал. |
| `ALTER SYSTEM ARCHIVE LOG START` | Обязательный выбор | — | Запускает архивирование журналов. |
| `ALTER SYSTEM ARCHIVE LOG STOP` | Обязательный выбор | — | Останавливает архивирование журналов. |

`ALTER SYSTEM` не является DDL в узком смысле, но эти операторы управляют
журналами и поэтому включены в раздел. Размер и число redo-журналов
задаются свойствами сервера.

### 2.6. Log anchor

```sql
ALTER DATABASE BACKUP LOGANCHOR TO 'path';
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `ALTER DATABASE BACKUP LOGANCHOR TO 'path'` | Обязательная форма | — | Полное копирование файлов log anchor без остановки сервиса. |

Копия log anchor используется при восстановлении:
`RESTORE ... USING BACKUP LOGANCHOR` (раздел 1.2).

### 2.7. Файлы резервных копий

```sql
ALTER DATABASE CHANGE BACKUP DIRECTORY 'path';
ALTER DATABASE MOVE BACKUP FILE TO 'path' [WITH CONTENTS];
ALTER DATABASE DELETE OBSOLETE BACKUP FILES;
ALTER DATABASE REMOVE BACKUP INFO FILE;
ALTER DATABASE { ENABLE | DISABLE } INCREMENTAL CHUNK CHANGE TRACKING;
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `CHANGE BACKUP DIRECTORY 'path'` | Обязательная форма | — | Меняет каталог для инкрементных резервных копий. |
| `MOVE BACKUP FILE TO 'path'` | Обязательная форма | — | Переносит файлы резервных копий в новый каталог. |
| `WITH CONTENTS` | Опциональный | Нет | При переносе копирует существующие файлы резервных копий. |
| `DELETE OBSOLETE BACKUP FILES` | Обязательная форма | — | Удаляет устаревшие файлы инкрементных копий. |
| `REMOVE BACKUP INFO FILE` | Обязательная форма | — | Удаляет информационный файл резервных копий. |
| `ENABLE INCREMENTAL CHUNK CHANGE TRACKING` | Обязательный выбор | Выключено | Включает отслеживание изменённых страниц для инкрементных копий. |
| `DISABLE INCREMENTAL CHUNK CHANGE TRACKING` | Обязательный выбор | — | Отключает отслеживание изменённых страниц. |

Создание полных и инкрементных копий (`ALTER DATABASE BACKUP ...`) и
восстановление (`RESTORE`/`RECOVER`) описаны в разделе 1.2; здесь собраны
операции с расположением файлов резервных копий.

## 3. Табличные пространства

Табличное пространство объединяет файлы или области памяти, в которых
размещаются сегменты объектов.

### 3.1. Создание табличных пространств

```sql
CREATE [DISK [DATA]] TABLESPACE tbs
    DATAFILE filespec [, ...]
    [ EXTENTSIZE n [K | M | G] ]
    [ SEGMENT MANAGEMENT { AUTO | MANUAL } ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ];

CREATE MEMORY [DATA] TABLESPACE tbs
    SIZE n [K | M | G]
    [ AUTOEXTEND { OFF
                 | ON [NEXT n [K | M | G]]
                      [MAXSIZE { n [K | M | G] | UNLIMITED }] } ]
    [ CHECKPOINT PATH 'path' [, 'path' ...] ]
    [ SPLIT EACH n [K | M | G] ]
    [ { ONLINE | OFFLINE } ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ];

CREATE VOLATILE [DATA] TABLESPACE tbs
    SIZE n [K | M | G]
    [ AUTOEXTEND { OFF
                 | ON [NEXT n [K | M | G]]
                      [MAXSIZE { n [K | M | G] | UNLIMITED }] } ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ];

CREATE TEMPORARY TABLESPACE tbs
    TEMPFILE filespec [, ...]
    [ EXTENTSIZE n [K | M | G] ]
    [ SEGMENT MANAGEMENT { AUTO | MANUAL } ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ];
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `DISK` | Опциональный | Дисковое пространство | Создаёт дисковое табличное пространство. |
| `MEMORY` | Опциональный выбор | — | Создаёт пространство памяти для memory-таблиц. |
| `VOLATILE` | Опциональный выбор | — | Создаёт volatile-пространство для временных таблиц; очищается при перезапуске. |
| `TEMPORARY` | Опциональный выбор | — | Создаёт временное пространство для промежуточных результатов запросов. |
| `DATA` | Опциональный | Пространство данных | Уточняет назначение пространства; тип `DATA` используется по умолчанию. |
| `tablespace_name` | Обязательный | — | Имя создаваемого табличного пространства. |
| `DATAFILE filespec` | Обязательный для `DISK` | — | Файл данных; синтаксис `filespec` — в разделе 2.2. |
| `TEMPFILE filespec` | Обязательный для `TEMPORARY` | — | Временный файл; синтаксис `filespec` — в разделе 2.2. |
| `SIZE size` | Обязательный для `MEMORY`/`VOLATILE` | Для `DISK` — `USER_DATA_FILE_INIT_SIZE`, обычно 100M | Начальный размер файла или пространства. Единицы: `K`, `M`, `G`; без суффикса — килобайты. |
| `REUSE` | Опциональный | Нет | Разрешает переиспользовать существующий файл, уничтожив его содержимое. |
| `AUTOEXTEND` | Опциональный | `OFF` | Управляет автоматическим увеличением размера. |
| `NEXT size` | Опциональный | Значение свойства `USER_DATA_FILE_NEXT_SIZE`; для memory/volatile — `EXPAND_CHUNK_PAGE_COUNT` | Шаг автоматического увеличения. |
| `MAXSIZE size` | Опциональный | Для `DISK` — `USER_DATA_FILE_MAX_SIZE`; для memory/volatile — `UNLIMITED` | Максимальный размер файла или пространства. |
| `UNLIMITED` | Опциональный | Для memory/volatile включён | Не ограничивает максимальный размер. |
| `EXTENTSIZE size` | Опциональный | `8 * PAGESIZE` (64 КБ при странице 8 КБ) | Размер экстента; должен быть не менее `2 * PAGESIZE`, иначе `ERR-31200`. |
| `SEGMENT MANAGEMENT` | Опциональный | `AUTO` (свойство `DEFAULT_SEGMENT_MANAGEMENT_TYPE`) | Способ управления сегментами: `AUTO` (bitmap) или `MANUAL` (free list). |
| `CHECKPOINT PATH 'path'` | Опциональный | Каталог `MEM_DB_DIR` | Каталог контрольных образов memory-пространства; можно указать несколько путей. |
| `SPLIT EACH size` | Опциональный | `DEFAULT_MEM_DB_FILE_SIZE` | Размер части при разбиении файла контрольного образа. |
| `ONLINE` / `OFFLINE` | Опциональный | `ONLINE` | Начальное состояние memory-пространства. |
| `COMPRESSED LOGGING` / `UNCOMPRESSED LOGGING` | Опциональный | `UNCOMPRESSED LOGGING` | Включает или отключает сжатие журнала изменений пространства. |

`DISK` и `DATA` можно опустить: по умолчанию создаётся дисковое пространство
данных. Дисковое пространство состоит из файлов данных; `REUSE` разрешает
переиспользовать существующий файл, уничтожив его содержимое. Параметры
`AUTOEXTEND`, `NEXT` и `MAXSIZE` управляют автоматическим ростом.

Пространство памяти хранит таблицы в памяти, а на диск сохраняет контрольные
образы. `CHECKPOINT PATH` задаёт каталоги этих образов, `SPLIT EACH` — размер
части при разбиении файла. Volatile-пространство используется для временных
таблиц и очищается при перезапуске сервера. Temporary-пространство хранит
промежуточные результаты запросов в дисковых файлах.

### 3.2. Изменение табличных пространств

`ALTER TABLESPACE` изменяет параметры и состояние пространства:

```sql
ALTER TABLESPACE tbs
    ALTER AUTOEXTEND { ON [NEXT size] [MAXSIZE size | UNLIMITED] | OFF };

ALTER TABLESPACE tbs { ONLINE | OFFLINE };
ALTER TABLESPACE tbs { COMPRESSED | UNCOMPRESSED } LOGGING;
ALTER TABLESPACE tbs RENAME TO new_tbs;

ALTER TABLESPACE tbs { BEGIN | END } BACKUP;
ALTER TABLESPACE tbs DISCARD;
```

| Операция | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `tablespace_name` | Обязательный | — | Имя изменяемого пространства. |
| `ALTER AUTOEXTEND` | Опциональная операция | — | Без имени файла меняет автоматический рост всего memory- или volatile-пространства; для дискового файла — `ALTER DATAFILE 'path' AUTOEXTEND` (раздел 2.3). |
| `ONLINE` | Опциональная операция | — | Переводит пространство в онлайн. |
| `OFFLINE` | Опциональная операция | — | Переводит пространство в офлайн; объекты становятся недоступны. |
| `COMPRESSED LOGGING` / `UNCOMPRESSED LOGGING` | Опциональная операция | `UNCOMPRESSED LOGGING` | Включает или отключает сжатие журнала изменений пространства. |
| `RENAME TO` | Опциональная операция | — | Переименовывает табличное пространство. |
| `DISCARD` | Опциональная операция | — | Помечает пространство как отброшенное в фазе `CONTROL`; вернуть его в `ONLINE` нельзя. |
| `BEGIN BACKUP` | Опциональная операция | — | Начинает онлайн-копирование пространства. |
| `END BACKUP` | Опциональная операция | — | Завершает онлайн-копирование пространства. |

Для пространств памяти и volatile доступны не все операции: `BEGIN BACKUP`
применяется к дисковым и memory-пространствам, но не к volatile. `ALTER
AUTOEXTEND` без имени файла меняет автоматический рост всего memory- или
volatile-пространства. Операции с файлами данных и временными файлами
описаны в разделе 2.3, с каталогами контрольных образов — в разделе 2.4.

### 3.3. Удаление табличных пространств

```sql
DROP TABLESPACE tbs
    [INCLUDING CONTENTS [AND DATAFILES]]
    [CASCADE CONSTRAINTS];
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `tablespace_name` | Обязательный | — | Имя удаляемого пространства. |
| `INCLUDING CONTENTS` | Обязательный, если пространство не пусто | Нет | Разрешает удаление вместе с объектами. |
| `AND DATAFILES` | Опциональный | Нет | Удаляет файлы данных; не применяется к volatile-пространствам. |
| `CASCADE CONSTRAINTS` | Опциональный | Нет | Удаляет внешние ключи, ссылающиеся на таблицы пространства. |

Если в пространстве есть объекты, необходимо указать `INCLUDING CONTENTS`.
`AND DATAFILES` удаляет и файлы, но не применяется к volatile-пространствам.
`CASCADE CONSTRAINTS` удаляет внешние ключи из других пространств, которые
ссылаются на таблицы удаляемого пространства. Системные пространства
`SYS_TBS_MEM_DIC`, `SYS_TBS_MEM_DATA`, `SYS_TBS_DISK_DATA`,
`SYS_TBS_DISK_UNDO` и `SYS_TBS_DISK_TEMP` удалить нельзя.

## 4. Таблицы

### 4.1. Создание таблицы

Синтаксис оператора:

```sql
CREATE [GLOBAL TEMPORARY] TABLE [schema.]table
(
    { column_definition | table_constraint } [, ...]
)
[ ON COMMIT { DELETE | PRESERVE } ROWS ]
[ PARTITION BY { RANGE | HASH | LIST | RANGE_USING_HASH }
    ( column [, ...] ) ( PARTITION part [, ...] ) ]
[ { ENABLE | DISABLE } ROW MOVEMENT ]
[ MAXROWS n ]
[ ACCESS { READ ONLY | READ WRITE | READ APPEND } ]
[ TABLESPACE tbs ]
[ PCTFREE n ] [ PCTUSED n ]
[ INITRANS n ] [ MAXTRANS n ]
[ STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n ) ]
[ { COMPRESSED | UNCOMPRESSED } LOGGING ]
[ { LOGGING | NOLOGGING } ]
[ PARALLEL n | NOPARALLEL ]
[ COMPRESS ( column [, ...] ) ]
[ LOB ( column [, ...] ) STORE AS
    ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
      [, ...] ) ];

column_definition ::=
    column data_type
    [ FIXED | VARIABLE | VARIABLE LARGE ]
    [ IN ROW n ]
    [ DEFAULT expression ]
    [ column_constraint ... ];

column_constraint ::=
    [ CONSTRAINT name ]
    { NULL
    | NOT NULL
    | CHECK ( condition )
    | { UNIQUE | LOCALUNIQUE | PRIMARY KEY }
        [ ASC | DESC ]
        [ DIRECTKEY [ MAXSIZE n ] ]
        [ SET PERSISTENT = { ON | OFF } ]
        [ USING INDEX
            [ LOCAL [ ( PARTITION index_partition ON table_partition
                       [ TABLESPACE tbs ] [, ...] ) ] ]
            [ TABLESPACE tbs | PARALLEL n | NOPARALLEL
            | LOGGING | NOLOGGING [ FORCE | NOFORCE ] ]
            [ INITRANS n ] [ MAXTRANS n ] ]
    | references_specification
        [ ENABLE ] [ VALIDATE | NOVALIDATE ] };

table_constraint ::=
    [ CONSTRAINT name ]
    { { UNIQUE | LOCALUNIQUE | PRIMARY KEY }
        ( column [ ASC | DESC ] [, ...] )
        [ DIRECTKEY [ MAXSIZE n ] ]
        [ SET PERSISTENT = { ON | OFF } ]
        [ USING INDEX
            [ LOCAL [ ( PARTITION index_partition ON table_partition
                       [ TABLESPACE tbs ] [, ...] ) ] ]
            [ TABLESPACE tbs | PARALLEL n | NOPARALLEL
            | LOGGING | NOLOGGING [ FORCE | NOFORCE ] ]
            [ INITRANS n ] [ MAXTRANS n ] ]
    | FOREIGN KEY ( column [, ...] ) references_specification
        [ ENABLE ] [ VALIDATE | NOVALIDATE ]
    | CHECK ( condition ) };

references_specification ::=
    REFERENCES [schema.]table [ ( column [, ...] ) ]
    [ ON INSERT NO ACTION ]
    [ ON UPDATE NO ACTION ]
    [ ON DELETE { NO ACTION | CASCADE | SET NULL } ];

lob_storage_attribute ::=
    TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `[GLOBAL] TEMPORARY` | Опциональный | Обычная таблица | Создаёт временную таблицу; `GLOBAL` не влияет на поведение. |
| `[schema.]table` | Обязательный | Схема текущего пользователя | Имя таблицы. |
| `column_definition` | Обязательный | — | Имя, тип и необязательные атрибуты столбца (`FIXED`/`VARIABLE`, `IN ROW`, `DEFAULT`, ограничения). |
| `DEFAULT expression` | Опциональный | `NULL` | Начальное значение; для `TIMESTAMP` явный `DEFAULT` запрещён. |
| `column_constraint` | Опциональный | `NULL` разрешён | Ограничение столбца: `NULL`/`NOT NULL`, `UNIQUE`, `LOCALUNIQUE`, `PRIMARY KEY`, `CHECK`, `REFERENCES`. |
| `table_constraint` | Опциональный | — | Ограничение набора столбцов: `UNIQUE`, `LOCALUNIQUE`, `PRIMARY KEY`, `FOREIGN KEY`, `CHECK`. |
| `ON COMMIT { DELETE \| PRESERVE } ROWS` | Опциональный; только для временных таблиц | `DELETE ROWS` | Удалять данные при `COMMIT`/`ROLLBACK` или сохранять до конца сеанса. |
| `TABLESPACE tablespace` | Опциональный | `DEFAULT TABLESPACE` пользователя | Табличное пространство таблицы. |
| `MAXROWS n` | Опциональный | Не ограничено | Максимальное число строк; несовместимо с секционированием. |
| `{ ENABLE \| DISABLE } ROW MOVEMENT` | Опциональный | `DISABLE` | Разрешает или запрещает перенос строки между секциями. |
| `{ LOGGING \| NOLOGGING }` | Опциональный | `LOGGING` | Ведение журнала изменений. |
| `{ COMPRESSED \| UNCOMPRESSED } LOGGING` | Опциональный | `UNCOMPRESSED LOGGING` | Сжатие журнала изменений таблицы. |
| `COMPRESS (column [, ...])` | Опциональный | Без сжатия | Сжатие указанных столбцов; нельзя сжимать PK/UNIQUE и `TIMESTAMP`. |
| `ACCESS ...` | Опциональный | `READ WRITE` | Режим доступа: `READ ONLY`, `READ WRITE` или `READ APPEND`. |
| `PARALLEL n` / `NOPARALLEL` | Опциональный | `NOPARALLEL` | Число потоков параллельного выполнения. |
| `LOB (...) STORE AS ( lob_storage_attribute [, ...] )` | Опциональный | Табличное пространство таблицы | Отдельное хранение LOB для дисковой таблицы; атрибуты `TABLESPACE`, `LOGGING`/`NOLOGGING`, `BUFFER`/`NOBUFFER`. |
| `STORAGE (INITEXTENTS ..., NEXTEXTENTS ..., MINEXTENTS ..., MAXEXTENTS ...)` | Опциональный | `1`, `1`, `1`, без предела | Параметры экстентов сегмента. |
| `PCTFREE` | Опциональный | `10` | Процент свободного места страницы для обновлений. |
| `PCTUSED` | Опциональный | `40` | Порог заполненности страницы для возобновления вставки. |
| `INITRANS` | Опциональный | `2` | Начальное число слотов транзакций. |
| `MAXTRANS` | Опциональный | `120` | Максимальное число слотов транзакций. |

Обязательны только имя таблицы и список столбцов с типами. Порядок
необязательных предложений фиксирован и соответствует показанному: сначала
`ON COMMIT`, затем секционирование, параметры таблицы, `STORAGE`,
журналирование, параллелизм, сжатие столбцов и в конце — `LOB ... STORE AS`.
Внутри `STORAGE`, `LOB` и `USING INDEX` порядок элементов также задан
грамматикой; повторять одно и то же предложение нельзя.

Тип хранения таблицы определяется табличным пространством: в дисковом
пространстве создаётся дисковая таблица, в пространстве памяти — таблица в
памяти. Отдельного ключевого слова `MEMORY` у `CREATE TABLE` нет.

### 4.2. Ограничения столбцов

Каждый столбец описывается именем, типом и необязательными ограничениями.
Типы и допустимые диапазоны приведены в разделе [Типы данных](data-types.md).

| Ограничение | Смысл |
|---|---|
| `NOT NULL` | Значение `NULL` запрещено. |
| `NULL` | Значение `NULL` разрешено; поведение по умолчанию. |
| `UNIQUE` | Значения уникальны; `NULL` допускается. |
| `PRIMARY KEY` | Уникальный и обязательный ключ; в таблице не более одного. |
| `CHECK (condition)` | Значение должно удовлетворять условию. |
| `REFERENCES table [(column)]` | Внешний ключ на первичный или уникальный ключ другой таблицы. |

Ограничению можно дать имя: `CONSTRAINT name ...`. Для внешнего ключа
поддерживаются действия `ON INSERT NO ACTION`, `ON UPDATE NO ACTION`,
`ON DELETE NO ACTION`, `ON DELETE CASCADE` и `ON DELETE SET NULL`. Для
`SET NULL` столбец внешнего ключа должен допускать `NULL`. Ограничение можно
создать включённым (`ENABLE`) и проверить существующие строки (`VALIDATE`)
или пропустить проверку (`NOVALIDATE`).

Ограничения `PRIMARY KEY`, `UNIQUE` и `LOCALUNIQUE` можно задавать как для
столбца, так и для набора столбцов. Ключ может включать до 32 столбцов. Для
`UNIQUE` и внешнего ключа число и типы столбцов должны совпадать с ключом,
на который они ссылаются.

В `DEFAULT` можно указать `последовательность.NEXTVAL`; значение выдаётся при
вставке строки. В `CHECK` нельзя
использовать подзапросы, последовательности, псевдостолбцы (`LEVEL`, `ROWNUM`),
недетерминированные функции (`SYSDATE`, `USER_ID`) и значения LOB.

Если для столбца не задан `DEFAULT`, начальным значением является `NULL`.
Исключение — `TIMESTAMP`: значение такого столбца формирует сервер, а явный
`DEFAULT` для него не допускается.

### 4.3. Временные таблицы

Временная таблица создаётся оператором `CREATE [GLOBAL] TEMPORARY TABLE`.
Определение таблицы сохраняется в словаре, а данные видны только в пределах
сеанса или транзакции:

- `ON COMMIT DELETE ROWS` — данные удаляются при `COMMIT` или `ROLLBACK`;
  это режим по умолчанию.
- `ON COMMIT PRESERVE ROWS` — данные сохраняются до завершения сеанса.

Временные таблицы размещаются только в volatile-пространстве. Для них нельзя
задавать секционирование и внешние ключи. Распределённые транзакции с такими
таблицами не поддерживаются.

### 4.4. Секционирование

Секционирование задаётся после списка столбцов и ограничений таблицы, но до
остальных параметров таблицы (`ENABLE ROW MOVEMENT`, `TABLESPACE` и т. д.).
Полный синтаксис для диапазонного секционирования:

```sql
CREATE TABLE [schema.]table
(
    column type [constraint],
    ...
)
PARTITION BY RANGE (column [, ...])
(
    PARTITION p1 VALUES LESS THAN (value [, ...])
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION p2 VALUES LESS THAN (value [, ...])
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION pdefault VALUES DEFAULT
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }]
)
[ENABLE ROW MOVEMENT]
[TABLESPACE tbs];
```

Полный синтаксис описания одной секции:

```sql
PARTITION part
    [ VALUES LESS THAN (value [, ...])
    | VALUES (value [, ...])
    | VALUES DEFAULT ]
    [ TABLESPACE tbs ]
    [ LOB ( column [, ...] ) STORE AS
        ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
          [, ...] ) ]
    [ ACCESS { READ ONLY | READ WRITE | READ APPEND } ]
```

Порядок внутри секции: сначала `TABLESPACE`, затем `LOB ... STORE AS`, затем
`ACCESS`. `TABLESPACE` после `VALUES ...` относится к секции, а `TABLESPACE`
после закрывающей `)` — ко всей таблице.

Хеш-секционирование не использует секцию `DEFAULT`:

```sql
CREATE TABLE [schema.]table
(
    ...
)
PARTITION BY HASH (column [, ...])
(
    PARTITION p1
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION p2
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }]
)
[ENABLE ROW MOVEMENT]
[TABLESPACE tbs];
```

Списочное секционирование требует одну секцию `DEFAULT`:

```sql
CREATE TABLE [schema.]table
(
    ...
)
PARTITION BY LIST (column)
(
    PARTITION p1 VALUES (value [, ...])
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION pdefault VALUES DEFAULT
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }]
)
[ENABLE ROW MOVEMENT]
[TABLESPACE tbs];
```

`RANGE_USING_HASH` использует диапазонные секции, но границы вычисляются по
остатку от деления хеша ключа на 1000; секция `DEFAULT` обязательна:

```sql
CREATE TABLE [schema.]table
(
    ...
)
PARTITION BY RANGE_USING_HASH (column)
(
    PARTITION p1 VALUES LESS THAN (value)
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }],
    PARTITION pdefault VALUES DEFAULT
        [TABLESPACE tbs]
        [LOB (lob_column [, ...]) STORE AS
            ( { TABLESPACE lob_tbs | LOGGING | NOLOGGING
              | BUFFER | NOBUFFER } [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND }]
)
[ENABLE ROW MOVEMENT]
[TABLESPACE tbs];
```

Для `LIST` и `RANGE_USING_HASH` секция `DEFAULT` обязательна: её отсутствие
даёт `ERR-31263`. Для `RANGE` секция `DEFAULT` необязательна, но рекомендуется:
в неё попадают значения выше последней границы и `NULL`. Для всех методов
`DEFAULT` собирает значения, не вошедшие в остальные секции. Диапазонный и
хеш-ключ может содержать до 32 столбцов, ключ списка и `RANGE_USING_HASH` —
только один столбец.

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `RANGE` | Обязательный выбор метода | — | Диапазонное секционирование по верхней границе. |
| `HASH` | Обязательный выбор метода | — | Равномерное распределение по хешу ключа. |
| `LIST` | Обязательный выбор метода | — | Секционирование по явному списку значений. |
| `RANGE_USING_HASH` | Обязательный выбор метода | — | Диапазоны по остатку хеша ключа, делённому на 1000. |
| `column [, ...]` | Обязательный | — | Ключ секционирования; `LIST` и `RANGE_USING_HASH` используют один столбец. |
| `VALUES LESS THAN (...)` | Обязательный для `RANGE` и `RANGE_USING_HASH` | — | Верхняя невключаемая граница секции. |
| `VALUES (...)` | Обязательный для `LIST` | — | Список значений секции. |
| `VALUES DEFAULT` | Обязательный для `RANGE_USING_HASH` и `LIST`; опциональный для `RANGE` | — | Секция для значений вне остальных диапазонов и `NULL`. |
| `TABLESPACE tbs` в секции | Опциональный | Табличное пространство таблицы | Размещение конкретной секции. |
| `TABLESPACE tbs` после списка секций | Опциональный | `DEFAULT TABLESPACE` пользователя | Размещение таблицы и секций без своего `TABLESPACE`. |
| `LOB ... STORE AS` | Опциональный | Табличное пространство секции | Отдельное размещение LOB-столбцов секции. |
| `ACCESS ...` | Опциональный | `READ WRITE` | Режим доступа секции. |
| `ENABLE ROW MOVEMENT` | Опциональный | `DISABLE` | Разрешает перенос строки в другую секцию при изменении ключа. |

Если параметр секции не указан, секция размещается в табличном пространстве
таблицы; LOB-данные — в табличном пространстве секции. По умолчанию перенос
строки между секциями запрещён, и изменение ключа завершается ошибкой.

### 4.5. CREATE TABLE AS SELECT

Оператор `CREATE TABLE ... AS SELECT` создаёт таблицу по результату запроса:

```sql
CREATE [GLOBAL TEMPORARY] TABLE [schema.]table
    [ ( { column_name [ column_constraint ] | table_constraint } [, ...] ) ]
    [ ON COMMIT { DELETE | PRESERVE } ROWS ]
    [ PARTITION BY { RANGE | HASH | LIST | RANGE_USING_HASH }
        ( column [, ...] ) ( PARTITION part [, ...] ) ]
    [ { ENABLE | DISABLE } ROW MOVEMENT ]
    [ MAXROWS n ]
    [ ACCESS { READ ONLY | READ WRITE | READ APPEND } ]
    [ TABLESPACE tbs ]
    [ PCTFREE n ] [ PCTUSED n ]
    [ INITRANS n ] [ MAXTRANS n ]
    [ STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n ) ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ]
    [ { LOGGING | NOLOGGING } ]
    [ PARALLEL n | NOPARALLEL ]
    [ LOB ( column [, ...] ) STORE AS
        ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
          [, ...] ) ]
AS query;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `CREATE TABLE ... AS SELECT` | Обязательная форма | — | Создаёт таблицу по результату запроса. |
| `( column_definition \| table_constraint ) [, ...]` | Опциональный | Имена столбцов запроса | Явные имена столбцов и ограничения новой таблицы. |
| `SELECT ...` | Обязательный | — | Запрос, определяющий типы и данные. |
| `TABLESPACE tbs` | Опциональный | `DEFAULT TABLESPACE` пользователя | Размещение новой таблицы. |

Типы столбцов определяются запросом: указывать тип в списке столбцов CTAS
запрещено (`ERR-31006`); допустимы только имя столбца и ограничения. Число имён
в списке столбцов должно совпадать с числом выражений
запроса; выражение без алиаса требует явного имени. Ограничения и индексы
исходной таблицы автоматически не создаются; явно заданные в `CREATE TABLE`
ограничения сохраняются. Сочетать `COMPRESS` с одновременным созданием и
заполнением таблицы нельзя.

### 4.6. Параметры хранения

| Предложение | Назначение |
|---|---|
| `TABLESPACE tbs` | Размещение таблицы и её сегмента. |
| `MAXROWS n` | Максимальное число строк; несовместимо с секционированием. |
| `LOGGING` / `NOLOGGING` | Ведение журнала изменений таблицы. |
| `COMPRESS (column [, ...])` | Сжатие указанных столбцов по словарю. |
| `ACCESS READ ONLY` | Только чтение; DML запрещён. |
| `ACCESS READ WRITE` | Обычный режим; значение по умолчанию. |
| `ACCESS READ APPEND` | Разрешена только вставка новых строк. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Параметры экстентов: `INITEXTENTS`, `NEXTEXTENTS`, `MINEXTENTS`, `MAXEXTENTS`. |
| `PCTFREE`, `PCTUSED`, `INITRANS`, `MAXTRANS` | Параметры страниц и слотов транзакций дисковой таблицы. |

Сжимать нельзя столбцы первичного и уникального ключей, а также `TIMESTAMP`.
Для дисковой таблицы данные LOB можно вынести в отдельное табличное
пространство с помощью `LOB (column) STORE AS (TABLESPACE tbs)`. Для таблицы в
памяти LOB хранятся вместе с таблицей.

### 4.7. Изменение таблицы

`ALTER TABLE` изменяет определение существующей таблицы. Основные формы:

| Форма | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `ADD [COLUMN] (...)` | Выбор | — | Добавляет столбцы и/или ограничения. |
| `DROP [COLUMN] column` | Выбор | — | Удаляет один столбец. |
| `DROP [COLUMN] (column1, column2)` | Выбор | — | Удаляет несколько столбцов. |
| `MODIFY [COLUMN] column ...` | Выбор | — | Меняет тип, `DEFAULT`, `NOT NULL` или снимает шифрование (`DECRYPT`) одного столбца. |
| `MODIFY [COLUMN] (column1 ..., column2 ...)` | Выбор | — | Меняет несколько столбцов. |
| `ALTER [COLUMN] ... SET/DROP DEFAULT` | Выбор | — | Изменяет или удаляет значение по умолчанию. |
| `ALTER [COLUMN] ... NULL/NOT NULL` | Выбор | — | Меняет допустимость `NULL`. |
| `ALTER [COLUMN] LOB ... STORE AS` | Выбор | — | Меняет параметры хранения LOB-столбца. |
| `RENAME COLUMN ... TO ...` | Выбор | — | Переименовывает столбец. |
| `RENAME TO new_table` | Выбор | — | Переименовывает таблицу. |
| `ADD table_constraint` | Выбор | — | Добавляет ограничение. |
| `RENAME CONSTRAINT ... TO ...` | Выбор | — | Переименовывает ограничение. |
| `DROP CONSTRAINT name` | Выбор | — | Удаляет ограничение по имени. |
| `MODIFY CONSTRAINT ... ENABLE/DISABLE` | Выбор | Ограничение включено | Включает или отключает ограничение. |
| `DROP PRIMARY KEY [CASCADE]` | Выбор | Без каскада | Удаляет первичный ключ; `CASCADE` удаляет зависимые внешние ключи. |
| `DROP UNIQUE (columns) [CASCADE]` | Выбор | Без каскада | Удаляет уникальный ключ по столбцам. |
| `DROP LOCALUNIQUE (columns) [CASCADE]` | Выбор | Без каскада | Удаляет локально уникальный ключ секционированной таблицы. |
| `ADD PARTITION ...` | Выбор | — | Добавляет секцию. |
| `DROP PARTITION ...` | Выбор | — | Удаляет секцию и её строки. |
| `MERGE PARTITIONS ... INTO PARTITION ...` | Выбор | — | Объединяет две секции в одну. |
| `SPLIT PARTITION ... INTO (...)` | Выбор | — | Разделяет секцию по `AT` или `VALUES`. |
| `RENAME PARTITION ... TO ...` | Выбор | — | Переименовывает секцию. |
| `TRUNCATE PARTITION ...` | Выбор | — | Удаляет все строки секции. |
| `COALESCE PARTITION` | Выбор | — | Объединяет hash-секции. |
| `ALTER PARTITION ... TABLESPACE ...` | Выбор | — | Меняет табличное пространство секции, её индексов и LOB. |
| `ENABLE` / `DISABLE ROW MOVEMENT` | Выбор | `DISABLE` | Разрешает или запрещает перенос строки между секциями. |
| `MAXROWS n` | Выбор | Не ограничено | Меняет предел числа строк. |
| `ALL INDEX ENABLE/DISABLE` | Выбор | Индексы включены | Включает или отключает все индексы таблицы. |
| `ACCESS ...` | Выбор | `READ WRITE`, `USABLE` | Меняет режим доступа таблицы или секции. |
| `LOGGING` / `NOLOGGING` | Выбор | `LOGGING` | Меняет режим журналирования. |
| `PARALLEL n` / `NOPARALLEL` | Выбор | Сервер выбирает число потоков | Меняет параллелизм операций с таблицей. |
| `COMPRESSED` / `UNCOMPRESSED LOGGING` | Выбор | `UNCOMPRESSED LOGGING` | Включает или отключает сжатие журнала. |
| `PCTFREE`, `PCTUSED`, `INITRANS`, `MAXTRANS` | Выбор | Значения таблицы | Меняет физические параметры дисковой таблицы. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Выбор | Значения сегмента | Меняет параметры экстентов. |
| `COMPACT [PARTITION ...] [MAXPAGES n]` | Выбор | Все страницы | Возвращает пустые страницы табличному пространству. |
| `ALLOCATE EXTENT [(SIZE n [K \| M \| G])]` | Выбор | Размер по умолчанию | Выделяет таблице дополнительный экстент. |
| `REORGANIZE [COLUMN] ...` | Выбор | — | Реорганизует пространство таблицы или LOB-столбца. |
| `ADD` / `DROP SUPPLEMENTAL LOG DATA (ALL) COLUMNS` | Выбор | Дополнительный журнал отключён | Включает или отключает дополнительное журналирование для репликации. |
| `REPLACE old_table [PARTITION ...]` | Выбор | — | Заменяет таблицу в ходе онлайн-изменения табличного пространства. |
| `ALTER TABLESPACE new_tablespace` | Выбор | — | Переносит таблицу в другое пространство. |
| `TOLERATE DATA LOSS` | Опциональный | Нет | Разрешает сужение типа с потерей данных. |


```sql
ALTER TABLE [schema.]table
    ADD [COLUMN] ( column_definition | table_constraint [, ...] )
    [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
    [(PARTITION part LOB ( column ) STORE AS ( lob_storage_attribute [, ...] ), ...)]
    [COMPRESS ( column [, ...] )];

ALTER TABLE [schema.]table
    ALTER [COLUMN] ( column
        { SET DEFAULT expression | DROP DEFAULT | NULL | NOT NULL } );
ALTER TABLE [schema.]table
    ALTER [COLUMN] LOB ( column [, ...] ) STORE AS ( lob_storage_attribute [, ...] );
ALTER TABLE [schema.]table
    ALTER [COLUMN] LOB STORE AS ( lob_storage_attribute [, ...] );

ALTER TABLE [schema.]table
    MODIFY [COLUMN] column data_type
        [ FIXED | VARIABLE | VARIABLE LARGE ]
        [ IN ROW n ]
        [ TOLERATE DATA LOSS ]
        [ DEFAULT expression ]
        [ NULL | NOT NULL ];
ALTER TABLE [schema.]table
    MODIFY [COLUMN] ( column data_type ..., column data_type ... );

ALTER TABLE [schema.]table
    MODIFY [COLUMN] column DECRYPT;

ALTER TABLE [schema.]table DROP [COLUMN] column;
ALTER TABLE [schema.]table DROP [COLUMN] ( column [, ...] );

ALTER TABLE [schema.]table ADD table_constraint;
ALTER TABLE [schema.]table RENAME CONSTRAINT old_name TO new_name;
ALTER TABLE [schema.]table DROP CONSTRAINT name;
ALTER TABLE [schema.]table MODIFY CONSTRAINT name { ENABLE | DISABLE };
ALTER TABLE [schema.]table DROP PRIMARY KEY [CASCADE];
ALTER TABLE [schema.]table DROP UNIQUE ( column [, ...] ) [CASCADE];
ALTER TABLE [schema.]table DROP LOCALUNIQUE ( column [, ...] ) [CASCADE];

ALTER TABLE [schema.]table RENAME TO new_table;
ALTER TABLE [schema.]table RENAME COLUMN old_name TO new_name;
ALTER TABLE [schema.]table MAXROWS n;
ALTER TABLE [schema.]table ALL INDEX { ENABLE | DISABLE };
ALTER TABLE [schema.]table ACCESS
    { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE };

ALTER TABLE [schema.]table { LOGGING | NOLOGGING };
ALTER TABLE [schema.]table { PARALLEL n | NOPARALLEL };
ALTER TABLE [schema.]table { COMPRESSED | UNCOMPRESSED } LOGGING;
ALTER TABLE [schema.]table [PCTFREE n] [PCTUSED n] [INITRANS n] [MAXTRANS n];
ALTER TABLE [schema.]table STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n );
ALTER TABLE [schema.]table COMPACT [PARTITION part] [MAXPAGES n];
ALTER TABLE [schema.]table ALLOCATE EXTENT [(SIZE n [K | M | G])];
ALTER TABLE [schema.]table REORGANIZE [COLUMN] column;
ALTER TABLE [schema.]table REORGANIZE [COLUMN] ( column [, ...] );
ALTER TABLE [schema.]table
    { ADD | DROP } SUPPLEMENTAL LOG DATA (ALL) COLUMNS;

ALTER TABLE [schema.]table REPLACE old_table [PARTITION part]
    [USING PREFIX index_name] [RENAME FORCE] [IGNORE FOREIGN KEY CHILD];
ALTER TABLE [schema.]table ALTER TABLESPACE new_tablespace;

ALTER TABLE [schema.]table
    ADD PARTITION part
        [VALUES LESS THAN ( value [, ...] )]
        [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] [, ...] )];
ALTER TABLE [schema.]table DROP PARTITION part;
ALTER TABLE [schema.]table MERGE PARTITIONS p1, p2 INTO PARTITION new_part
    [TABLESPACE tbs]
    [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
    [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
    [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] [, ...] )];

ALTER TABLE [schema.]table
    SPLIT PARTITION part AT ( value [, ...] ) INTO
    ( PARTITION p1 [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] )],
      PARTITION p2 [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] )] );
ALTER TABLE [schema.]table
    SPLIT PARTITION part VALUES ( value [, ...] ) INTO
    ( PARTITION p1 [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] )],
      PARTITION p2 [TABLESPACE tbs]
        [LOB ( column ) STORE AS ( lob_storage_attribute [, ...] )]
        [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
        [INDEX ( index_name PARTITION index_part [TABLESPACE tbs] )] );

ALTER TABLE [schema.]table RENAME PARTITION part TO new_part;
ALTER TABLE [schema.]table TRUNCATE PARTITION part;
ALTER TABLE [schema.]table COALESCE PARTITION;
ALTER TABLE [schema.]table { ENABLE | DISABLE } ROW MOVEMENT;
ALTER TABLE [schema.]table ACCESS PARTITION part
    { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE };
ALTER TABLE [schema.]table ALTER PARTITION part TABLESPACE tbs
    [INDEX ( index_name TABLESPACE tbs [, ...] )]
    [LOB ( column TABLESPACE tbs [, ...] )];
```

При `ADD` список столбцов и ограничений заключается в скобки; ограничение
можно добавить и отдельным оператором `ADD table_constraint` без скобок.
`MODIFY` позволяет изменить тип, значение по умолчанию, признак `NULL` или
снять шифрование столбца; при сужении типа сервер может потребовать явно
разрешить потерю данных с помощью `TOLERATE DATA LOSS`.

Ограничения можно удалять по имени (`DROP CONSTRAINT`), а также операторами
`DROP PRIMARY KEY`, `DROP UNIQUE (columns)` и `DROP LOCALUNIQUE (columns)`.
При удалении первичного или уникального ключа можно указать `CASCADE`, чтобы
удалить зависимые внешние ключи.

Для секционированной таблицы `ALTER TABLE` также умеет добавлять, удалять,
объединять, разделять и переименовывать секции, очищать секцию, менять её
табличное пространство и режим доступа. `ADD PARTITION` поддерживает только
хеш-секцию без значений и диапазонную секцию с `VALUES LESS THAN`; списочную
секцию этим оператором добавить нельзя. Операторы `ALL INDEX`, `ACCESS`,
`COMPACT`, `ALLOCATE EXTENT`, `REORGANIZE`, `STORAGE` и
`ADD/DROP SUPPLEMENTAL LOG` управляют индексами, доступом и сегментом таблицы.
Для несекционированной таблицы операции с секциями недопустимы.

### 4.8. Удаление, очистка и переименование таблицы

```sql
DROP TABLE [schema.]table [CASCADE CONSTRAINTS];
TRUNCATE TABLE [schema.]table;
RENAME [schema.]old_name TO new_name;
FLASHBACK TABLE [schema.]table_name TO BEFORE DROP [RENAME TO new_name];
PURGE TABLE [schema.]table_name;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `DROP TABLE ... [CASCADE CONSTRAINTS]` | Обязательная форма | Без каскада | Удаляет таблицу; `CASCADE CONSTRAINTS` удаляет зависимые внешние ключи. |
| `TRUNCATE TABLE ...` | Обязательная форма | — | Удаляет все строки, сохраняя определение. |
| `RENAME old TO new` | Обязательная форма | — | Переименовывает таблицу; ключевое слово `TABLE` не используется. |
| `FLASHBACK TABLE ... TO BEFORE DROP` | Обязательная форма | — | Восстанавливает таблицу из корзины. |
| `RENAME TO new_name` | Опциональный | Исходное имя | Новое имя при восстановлении из корзины. |
| `PURGE TABLE ...` | Обязательная форма | — | Окончательно удаляет таблицу из корзины. |

`DROP TABLE` удаляет таблицу и её данные. `CASCADE CONSTRAINTS` удаляет также
внешние ключи других таблиц, которые ссылаются на удаляемую таблицу.
`TRUNCATE TABLE` быстро удаляет все строки, сохраняя определение таблицы.
`RENAME old TO new` переименовывает таблицу.

При включённом свойстве `RECYCLEBIN_ENABLE` удалённая таблица попадает в
корзину. Её можно восстановить оператором `FLASHBACK TABLE` или окончательно
удалить оператором `PURGE TABLE`.

### 4.9. CONJOIN и DISJOIN


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `CONJOIN TABLE table` | Обязательная форма | — | Имя новой секционированной таблицы. |
| `PARTITION BY { RANGE \| LIST }` | Обязательный | — | Метод секционирования; `HASH` не поддерживается. |
| `TABLE source TO PARTITION part VALUES ...` | Обязательный | — | Исходная таблица, целевая секция и её значения. |
| `ENABLE` / `DISABLE ROW MOVEMENT` | Опциональный | `DISABLE` | Разрешает или запрещает перенос строк между секциями. |
| `ACCESS ...` | Опциональный | `READ WRITE`, `USABLE` | Режим доступа новой таблицы. |
| `TABLESPACE tbs` | Опциональный | `DEFAULT TABLESPACE` пользователя | Размещение новой таблицы. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Опциональный | Значения по умолчанию | Параметры экстентов новой таблицы. |
| `LOGGING` / `NOLOGGING` | Опциональный | `LOGGING` | Режим журналирования. |
| `PARALLEL n` / `NOPARALLEL` | Опциональный | Сервер выбирает число потоков | Параллельное создание таблицы. |
| `LOB ... STORE AS` | Опциональный | Параметры по умолчанию | Параметры хранения LOB-столбцов. |
| `DISJOIN TABLE table (PARTITION part TO TABLE new_table, ...)` | Обязательная форма | — | Разделяет секции на отдельные таблицы. |

`CONJOIN TABLE` создаёт секционированную таблицу из нескольких обычных таблиц
и переносит их строки в соответствующие секции. Исходные таблицы после этого
удаляются.

```sql
CONJOIN TABLE table
    PARTITION BY { RANGE | LIST } ( column [, ...] )
    (
        TABLE source_table TO PARTITION part
            { VALUES LESS THAN ( value [, ...] )
            | VALUES ( value [, ...] )
            | VALUES DEFAULT }
        [, ...]
    )
    [{ ENABLE | DISABLE } ROW MOVEMENT]
    [ACCESS { READ ONLY | READ WRITE | READ APPEND | USABLE | UNUSABLE }]
    [TABLESPACE tbs]
    [PCTFREE n] [PCTUSED n] [INITRANS n] [MAXTRANS n]
    [STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )]
    [{COMPRESSED | UNCOMPRESSED} LOGGING]
    [LOGGING | NOLOGGING]
    [PARALLEL n | NOPARALLEL]
    [LOB ( column [, ...] ) STORE AS
        ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
          [, ...] )];

DISJOIN TABLE table
    ( PARTITION part TO TABLE new_table [, ...] );
```

```sql
CONJOIN TABLE t3
PARTITION BY LIST (i1)
(
    TABLE t1 TO PARTITION p1 VALUES (1, 2, 3),
    TABLE t2 TO PARTITION p2 VALUES DEFAULT
)
TABLESPACE tbs3;
```

Поддерживаются диапазонное и списочное секционирование; хеш-секционирование
не используется. Исходные таблицы должны совпадать по числу, именам, порядку
и типам столбцов, а также по ограничениям `CHECK` и `NOT NULL`. Схема новой
таблицы должна совпадать со схемой исходных таблиц. В исходных таблицах не
должно быть скрытых, защищённых и сжатых столбцов и событийных триггеров.
После `CONJOIN` данные, не соответствующие ключу секции, могут оказаться в
секции, поэтому целостность выборки следует проверить.

`DISJOIN TABLE` выполняет обратную операцию — выделяет секции в отдельные
таблицы:

```sql
DISJOIN TABLE t3
(
    PARTITION p1 TO TABLE t1,
    PARTITION p2 TO TABLE t2
);
```

Имена исходных и новых таблиц указываются без имени схемы.

### 4.10. Ограничения таблиц

- В одной таблице не более 1024 столбцов.
- В одной таблице не более одного первичного ключа.
- Первичный ключ, уникальный ключ и индекс могут содержать до 32 столбцов.
- Суммарное число индексов, первичных и уникальных ключей на таблицу — не более 1024.
- `MAXROWS` нельзя указывать для секционированной таблицы.
- Временные таблицы нельзя секционировать, они не поддерживают внешние ключи и размещаются только в volatile-пространстве.
- Секционированный ключ `RANGE` или `HASH` может содержать до 32 столбцов; ключ `LIST` — один столбец.
- `NUMBER` без аргументов — это `FLOAT`, а не `NUMERIC`; подробности в разделе [Типы данных](data-types.md).
- В таблице допускается не более одного столбца `TIMESTAMP`.
- Прямой ключ (`DIRECTKEY`) нельзя создать для дисковой таблицы.
- Системные табличные пространства удалять запрещено.

## 5. Индексы

Индекс ускоряет поиск и проверку ограничений. Синтаксис создания:

```sql
CREATE [UNIQUE | LOCALUNIQUE] INDEX [schema.]index
ON [schema.]table ( expression [ASC | DESC] [, ...] )
[ LOCAL [ ( PARTITION index_partition ON table_partition
           [ TABLESPACE tbs ] [, ...] ) ] ]
[ INDEXTYPE IS { BTREE | RTREE } ]
[ DIRECTKEY [ MAXSIZE n ] ]
[ SET PERSISTENT = { ON | OFF } ]
[ TABLESPACE tbs | PARALLEL n | NOPARALLEL
| LOGGING | NOLOGGING [ FORCE | NOFORCE ] ]
[ INITRANS n ] [ MAXTRANS n ]
[ STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n ) ];
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `UNIQUE` | Опциональный | Обычный индекс | Запрещает повторяющиеся значения ключа. |
| `LOCALUNIQUE` | Опциональный | — | Уникальность в пределах каждой секции локального индекса; требует указания `LOCAL`. |
| `[schema.]index` | Обязательный | Схема текущего пользователя | Имя индекса. |
| `ON [schema.]table` | Обязательный | — | Таблица, для которой строится индекс. |
| `expression [ASC \| DESC]` | Обязательный | `ASC` | Ключ индекса; допускается выражение с детерминированными функциями. |
| `INDEXTYPE IS` | Опциональный | `BTREE` | Тип индекса: `BTREE` или `RTREE`. Ключевое слово `TDRTREE` разбирается грамматикой, но не зарегистрировано в системе и завершается `ERR-11059`. |
| `DIRECTKEY` | Опциональный | Нет | Прямой ключ в узлах индекса; только для memory-таблиц. |
| `MAXSIZE n` | Опциональный | `8` байт | Максимальный размер прямого ключа. |
| `LOCAL` | Опциональный | Обычный индекс | Создаёт локальный индекс с секцией на каждую секцию таблицы. |
| `PARTITION index_partition ON table_partition` | Обязательный внутри `LOCAL (...)` | — | Сопоставляет секцию индекса секции таблицы. |
| `TABLESPACE tbs` | Опциональный | `DEFAULT TABLESPACE` владельца | Размещение индекса или его секции; для memory-индекса игнорируется. |
| `SET PERSISTENT = { ON \| OFF }` | Опциональный | Значение свойства | Включает или выключает свойство `PERSISTENT` индекса. |
| `LOGGING` / `NOLOGGING` | Опциональный | `LOGGING` | Ведение журнала при создании индекса. |
| `FORCE` / `NOFORCE` | Опциональный | Не задано | Принудительная запись дискового индекса сразу после создания или запрет такой записи. |
| `PARALLEL n` / `NOPARALLEL` | Опциональный | Число потоков выбирает сервер | Параллельное построение индекса. |
| `INITRANS n [MAXTRANS n]` | Опциональный | `INDEX_INITRANS = 8`, `INDEX_MAXTRANS = 50` | Начальное и максимальное число слотов транзакций в блоке индекса. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Опциональный | Значения сегмента | Параметры экстентов индекса. |

По умолчанию создаётся B+-дерево (`BTREE`). `RTREE` применяется для
пространственных данных; `TDRTREE` в проверенной сборке недоступен. Индекс может
строиться по выражению, а не только
по столбцу; функции в выражении должны быть детерминированными. Индекс может
включать до 32 столбцов.

Для секционированной таблицы по умолчанию создаётся обычный индекс. Ключевое
слово `LOCAL` создаёт локальный индекс с секцией на каждую секцию таблицы;
локальный индекс может быть как `BTREE`, так и `RTREE` (уникальность для
`RTREE` не поддерживается). `LOCALUNIQUE` требует уникальности в пределах
каждой секции индекса и указания `LOCAL`.

`DIRECTKEY` создаёт индекс, в узлах которого хранится само значение ключа.
Такой индекс допустим только для таблицы в памяти, не может быть построен по
сжатому или зашифрованному столбцу и использует первый столбец составного
ключа. Без `MAXSIZE` предельный размер прямого ключа — 8 байт.

Индекс, созданный для ограничения `PRIMARY KEY` или `UNIQUE`, нельзя удалить
через `DROP INDEX`: сначала удалите ограничение оператором `ALTER TABLE`.

```sql
ALTER INDEX [schema.]index
    { REBUILD [ PARTITION partition_name [ TABLESPACE tbs ] ]
    | RENAME TO new_index_name
    | SET PERSISTENT = { ON | OFF }
    | SET DIRECTKEY = { ON | OFF }
    | SET DIRECTKEY MAXSIZE n
    | AGING
    | REORGANIZATION
    | ALLOCATE EXTENT [ ( SIZE n [K | M | G] ) ]
    | STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )
    | INITRANS n | MAXTRANS n };

DROP INDEX [schema.]index;
```


| Операция | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `REBUILD` | Опциональная операция | — | Перестраивает индекс или указанную секцию. |
| `PARTITION partition_name` | Опциональный | Весь индекс | Ограничивает перестроение одной секцией. |
| `TABLESPACE tbs` | Опциональный | Прежнее пространство | Новое размещение при перестроении секции. |
| `RENAME TO new_index_name` | Опциональная операция | — | Переименовывает индекс. |
| `SET DIRECTKEY = { ON \| OFF }` | Опциональная операция | — | Включает прямой ключ или преобразует его в обычный индекс. |
| `SET DIRECTKEY MAXSIZE n` | Опциональная операция | `MAXSIZE 8` | Включает прямой ключ и задаёт предельный размер ключа. |
| `SET PERSISTENT = { ON \| OFF }` | Опциональная операция | Значение свойства | Включает или отключает свойство `PERSISTENT`. |
| `AGING` | Опциональная операция | — | Записывает SCN фиксации в страницу индекса и удаляет старые версии узлов; только для дискового индекса. |
| `REORGANIZATION` | Опциональная операция | — | Реорганизует пространство memory B-tree индекса. |
| `ALLOCATE EXTENT [(SIZE n [K \| M \| G])]` | Опциональная операция | Размер по умолчанию | Выделяет индексу дополнительный экстент. |
| `STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n )` | Опциональная операция | Значения сегмента | Меняет параметры экстентов индекса. |
| `DROP INDEX [schema.]index_name` | Обязательная форма | — | Удаляет индекс; индексы ограничений удаляются через `ALTER TABLE`. |

`REBUILD` перестраивает индекс или его секцию, `RENAME` переименовывает индекс.
`SET DIRECTKEY` и `SET PERSISTENT` применяются к memory-индексам (на дисковом
индексе — `ERR-111A5` и `ERR-312C9`), `AGING` — к дисковым индексам,
`REORGANIZATION` — к memory B-tree индексам. `ALLOCATE EXTENT`, `STORAGE`,
`INITRANS` и `MAXTRANS` обслуживают сегмент индекса.

## 6. Представления

Обычное представление хранит только запрос, а не данные. Синтаксис:

```sql
CREATE [OR REPLACE] [FORCE | NO FORCE] VIEW [schema.]view
    [ ( column [, ...] ) ]
    AS query
    [ WITH READ ONLY ];

ALTER VIEW [schema.]view COMPILE;
DROP VIEW [schema.]view;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `OR REPLACE` | Опциональный | Нет | Заменяет существующее представление без удаления. |
| `FORCE` / `NO FORCE` | Опциональный | `NO FORCE` | Создаёт представление даже при ошибке компиляции или требует успешной компиляции. |
| `[schema.]view` | Обязательный | Схема текущего пользователя | Имя представления. |
| `(column [, ...])` | Опциональный | Имена столбцов запроса | Явные имена столбцов представления. |
| `AS query` | Обязательный | — | Определяющий запрос. |
| `WITH READ ONLY` | Опциональный | Нет | Запрещает изменение данных через представление. |
| `ALTER VIEW ... COMPILE` | Обязательная форма | — | Повторно компилирует представление. |
| `DROP VIEW ...` | Обязательная форма | — | Удаляет представление. |

`OR REPLACE` заменяет существующее представление, не удаляя его. `FORCE`
создаёт представление даже при ошибке компиляции; такое представление
остаётся недействительным до успешной компиляции. `NO FORCE` (значение по
умолчанию) требует успешной компиляции. `WITH READ ONLY` запрещает
изменение данных через представление. Представление может содержать до 1024
выражений; для изменения данных через представление нужны соответствующие
привилегии на базовые объекты.

Материализованное представление хранит результат запроса. В DBVM оно доступно
только для чтения, а обновление выполняется полным:

```sql
CREATE MATERIALIZED VIEW [schema.]mv
    [ ( column [, ...] ) ]
    [ PARTITION BY { RANGE | HASH | LIST | RANGE_USING_HASH }
        ( column [, ...] ) ( PARTITION part [, ...] ) ]
    [ { ENABLE | DISABLE } ROW MOVEMENT ]
    [ MAXROWS n ]
    [ TABLESPACE tbs ]
    [ INITRANS n ] [ MAXTRANS n ]
    [ STORAGE ( INITEXTENTS n NEXTEXTENTS n MINEXTENTS n MAXEXTENTS n ) ]
    [ { COMPRESSED | UNCOMPRESSED } LOGGING ]
    [ { LOGGING | NOLOGGING } ]
    [ PARALLEL n | NOPARALLEL ]
    [ LOB ( column [, ...] ) STORE AS
        ( { TABLESPACE tbs | LOGGING | NOLOGGING | BUFFER | NOBUFFER }
          [, ...] ) ]
    [ BUILD { IMMEDIATE | DEFERRED } ]
    [ REFRESH { FORCE | COMPLETE } [ ON DEMAND ] ]
AS query;

ALTER MATERIALIZED VIEW [schema.]mv
    REFRESH { { FORCE | COMPLETE } [ ON DEMAND ] | ON DEMAND };
DROP MATERIALIZED VIEW [schema.]mv;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `[schema.]mv` | Обязательный | Схема текущего пользователя | Имя материализованного представления. |
| `( column [, ...] )` | Опциональный | Имена столбцов запроса | Явные имена столбцов материализованного представления. |
| `BUILD IMMEDIATE` / `BUILD DEFERRED` | Опциональный | `BUILD IMMEDIATE` | Заполняет результат при создании или откладывает заполнение. |
| `TABLESPACE tbs` | Опциональный | `DEFAULT TABLESPACE` пользователя | Размещение результата. |
| `REFRESH FORCE [ON DEMAND]` | Опциональный | `REFRESH FORCE ON DEMAND` | Обновление по запросу; `FORCE` выбирает доступный способ. |
| `REFRESH COMPLETE [ON DEMAND]` | Опциональный | — | Полное обновление результата по запросу. |
| `AS query` | Обязательный | — | Запрос, результат которого сохраняется. |
| `ALTER MATERIALIZED VIEW ... REFRESH ...` | Обязательная форма | — | Выполняет обновление `FORCE` или `COMPLETE` по запросу. |
| `DROP MATERIALIZED VIEW ...` | Обязательная форма | — | Удаляет материализованное представление и его служебные объекты. |

Для материализованного представления указываются собственное табличное
пространство и правило обновления. Поддерживаются `BUILD IMMEDIATE` и
`BUILD DEFERRED`, обновление `FORCE` или `COMPLETE` и время `ON DEMAND`.
Параметры `FAST`, `ON COMMIT` и `NEVER REFRESH` грамматикой принимаются, но
сервер отклоняет их как неподдерживаемые (`ERR-31376` для `REFRESH FAST`).
Само по себе `REFRESH` в `ALTER MATERIALIZED VIEW` недопустимо: укажите
`FORCE`, `COMPLETE` или `ON DEMAND`.

## 7. Последовательности

Последовательность генерирует числовые значения независимо от таблиц:

```sql
CREATE SEQUENCE [schema.]seq
    [ START WITH n ]
    [ INCREMENT BY n ]
    [ { MINVALUE n | NOMINVALUE } ]
    [ { MAXVALUE n | NOMAXVALUE } ]
    [ { CYCLE | NOCYCLE } ]
    [ { CACHE n | NOCACHE } ]
    [ LOCAL | SHARD [ FIXED ] ]
    [ { ENABLE | DISABLE } SYNC TABLE ];
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `[schema.]seq` | Обязательный | Схема текущего пользователя | Имя последовательности. |
| `START WITH n` | Опциональный | `MINVALUE` для возрастающей, `MAXVALUE` для убывающей | Первое выдаваемое значение. |
| `INCREMENT BY n` | Опциональный | `1` | Шаг изменения значения. |
| `MINVALUE n` / `NOMINVALUE` | Опциональный | `1` для возрастающей, `-9223372036854775806` для убывающей | Минимальное значение. |
| `MAXVALUE n` / `NOMAXVALUE` | Опциональный | `9223372036854775806` для возрастающей, `-1` для убывающей | Максимальное значение. |
| `CYCLE` / `NOCYCLE` | Опциональный | `NOCYCLE` | Продолжать выдачу с противоположной границы после достижения предела. |
| `CACHE n` / `NOCACHE` | Опциональный | `CACHE 20` | Число значений, кэшируемых в памяти; `NOCACHE` отключает кэш. |
| `LOCAL` | Опциональный выбор | — | Локальная последовательность в шардированной конфигурации. |
| `SHARD [FIXED]` | Опциональный выбор | — | Шардированная последовательность; `FIXED` фиксирует масштаб. |
| `ENABLE` / `DISABLE` `SYNC TABLE` | Опциональный | `DISABLE` | Создаёт или не создаёт служебную таблицу репликации последовательности. |

`START WITH` задаёт первое значение, `INCREMENT BY` — шаг (по умолчанию 1).
`CYCLE` разрешает продолжить выдачу с противоположной границы после
достижения `MAXVALUE` или `MINVALUE`. `CACHE` задаёт число значений,
кэшируемых в памяти; по умолчанию кэшируется 20 значений. `LOCAL` и
`SHARD [FIXED]` задают локальность последовательности в шардированной
конфигурации. `ENABLE SYNC TABLE` создаёт служебную таблицу
`имя_последовательности$seq` для репликации последовательности.

```sql
ALTER SEQUENCE [schema.]seq
    { [ START WITH n ]
      [ INCREMENT BY n ]
      [ { MINVALUE n | NOMINVALUE } ]
      [ { MAXVALUE n | NOMAXVALUE } ]
      [ { CYCLE | NOCYCLE } ]
      [ { CACHE n | NOCACHE } ]
      [ RESTART [ WITH n ] ]
      [ LOCAL | SHARD [ FIXED ] ]
    | { ENABLE | DISABLE } SYNC TABLE
    | FLUSH CACHE };

DROP SEQUENCE [schema.]seq;
```

`CREATE SEQUENCE` не принимает `RESTART`; для этого используется
`ALTER SEQUENCE`. `START WITH` меняет начальное значение, `RESTART [WITH n]` —
текущее значение
(без `WITH` оно сбрасывается на `MINVALUE` или `MAXVALUE`). `FLUSH CACHE`
сбрасывает кэш; это отдельная форма `ALTER SEQUENCE` и не сочетается с другими
параметрами в одном операторе. Значение `seq.CURRVAL` доступно только после
первого обращения к `seq.NEXTVAL` в текущем сеансе.

## 8. Синонимы

Синоним — альтернативное имя таблицы, представления, последовательности,
процедуры, функции или другого синонима:

```sql
CREATE [OR REPLACE] [PUBLIC] SYNONYM [schema.]synonym
    FOR [schema.]object;

DROP [PUBLIC] SYNONYM [schema.]synonym;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `OR REPLACE` | Опциональный | Нет | Заменяет существующий синоним. |
| `PUBLIC` | Опциональный | Приватный синоним | Делает синоним доступным всем пользователям. |
| `[schema.]synonym` | Обязательный | Схема текущего пользователя | Имя синонима. |
| `FOR [schema.]object` | Обязательный | — | Объект, для которого создаётся псевдоним. |
| `DROP [PUBLIC] SYNONYM ...` | Обязательная форма | — | Удаляет публичный или приватный синоним. |

Приватный синоним виден только владельцу, публичный — всем пользователям.
Синоним занимает общее пространство имён с таблицами, представлениями и
последовательностями, поэтому его имя должно быть уникальным в схеме. Объект,
на который указывает синоним, может ещё не существовать; при обращении к
синониму требуются привилегии на сам объект.

## 9. Пользователи и роли

Пользователь создаётся с паролем и, при необходимости, с табличными
пространствами по умолчанию:

```sql
CREATE USER name IDENTIFIED BY password
    [DEFAULT TABLESPACE tbs]
    [TEMPORARY TABLESPACE tbs]
    [ACCESS tbs { ON | OFF }]
    [LIMIT (limit_option [, ...])]
    [{ ENABLE | DISABLE } TCP];

ALTER USER name
    { IDENTIFIED BY password
    | DEFAULT TABLESPACE tbs
    | TEMPORARY TABLESPACE tbs
    | ACCESS tbs { ON | OFF } [ ACCESS tbs { ON | OFF } ... ]
    | LIMIT ( limit_option [, ...] )
    | ACCOUNT { LOCK | UNLOCK }
    | { ENABLE | DISABLE } TCP };

DROP USER name [CASCADE];

limit_option ::=
    { FAILED_LOGIN_ATTEMPTS | PASSWORD_LOCK_TIME | PASSWORD_LIFE_TIME
    | PASSWORD_GRACE_TIME | PASSWORD_REUSE_MAX | PASSWORD_REUSE_TIME }
        { n | UNLIMITED }
  | PASSWORD_VERIFY_FUNCTION function;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `name` | Обязательный | — | Уникальное имя пользователя. |
| `IDENTIFIED BY password` | Обязательный | — | Пароль пользователя. |
| `DEFAULT TABLESPACE tbs` | Опциональный | Системное memory-пространство по умолчанию | Пространство для объектов пользователя. |
| `TEMPORARY TABLESPACE tbs` | Опциональный | Системное временное пространство | Пространство для промежуточных результатов запросов. |
| `ACCESS tbs { ON \| OFF }` | Опциональный | Доступ определяется привилегиями | Разрешает или запрещает пользователю доступ к табличному пространству. |
| `LIMIT (...)` | Опциональный | Политика паролей отключена | Список ограничений политики паролей; параметры перечислены ниже. |
| `ENABLE` / `DISABLE TCP` | Опциональный | TCP включён | Разрешает или запрещает TCP-подключения пользователя. |
| `ALTER USER ... IDENTIFIED BY` | Опциональная форма | — | Меняет пароль. |
| `ALTER USER ... DEFAULT TABLESPACE` | Опциональная форма | — | Меняет пространство по умолчанию. |
| `ACCOUNT LOCK` / `ACCOUNT UNLOCK` | Опциональная форма | Аккаунт разблокирован | Блокирует или разблокирует аккаунт. |
| `DROP USER name [CASCADE]` | Обязательная форма | Без каскада | Удаляет пользователя; `CASCADE` удаляет объекты его схемы. |

Параметры `LIMIT`:

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `FAILED_LOGIN_ATTEMPTS` | Опциональный | Политика не задана | Число неудачных входов до блокировки; `UNLIMITED` снимает предел. |
| `PASSWORD_LOCK_TIME` | Опциональный | Политика не задана | Время в днях до автоматической разблокировки. |
| `PASSWORD_LIFE_TIME` | Опциональный | Политика не задана | Срок действия пароля в днях. |
| `PASSWORD_GRACE_TIME` | Опциональный | Политика не задана | Льготный период в днях после истечения срока пароля. |
| `PASSWORD_REUSE_TIME` | Опциональный | Политика не задана | Время в днях, после которого пароль можно повторить. |
| `PASSWORD_REUSE_MAX` | Опциональный | Политика не задана | Число смен пароля, после которого пароль можно повторить. |
| `PASSWORD_VERIFY_FUNCTION` | Опциональный | Проверка не используется | Функция-обработчик проверки пароля, возвращающая `TRUE`. |

Создавать пользователей и менять их параметры может `SYS` или пользователь с
соответствующей системной привилегией. В `CREATE USER` параметры можно
перечислять в любом порядке; `ALTER USER` изменяет только один параметр за
оператор (исключение — список `ACCESS`, который можно повторить). `ACCOUNT LOCK`
и `ACCOUNT UNLOCK` доступны только в `ALTER USER`. Пользователь может сменить
собственный пароль. `DROP USER` удаляет пользователя; если в его
схеме есть объекты, необходимо указать `CASCADE`, иначе оператор завершится
ошибкой.

Роль — именованный набор привилегий:

```sql
CREATE ROLE role_name;
DROP ROLE role_name;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `role_name` | Обязательный | — | Уникальное имя роли. |
| `CREATE ROLE` | Обязательная форма | — | Создаёт роль без привилегий. |
| `DROP ROLE` | Обязательная форма | — | Удаляет роль. |

Только что созданная роль не содержит привилегий. Привилегии выдаются роли, а
затем роль — пользователю операторами `GRANT`; их синтаксис и управление
привилегиями описаны в разделе [DCL](dcl.md). Чтобы привилегии роли
применились, пользователь должен повторно подключиться к базе.

## 10. Программные объекты

### 10.1. Триггеры

Триггер связывает событие изменения таблицы с телом на языке PSM:

```sql
CREATE [OR REPLACE] TRIGGER [schema.]trigger
    { BEFORE | AFTER | INSTEAD OF }
    { INSERT | DELETE | UPDATE [OF column [, ...]] }
    [OR { INSERT | DELETE | UPDATE [OF column [, ...]] } ...]
    ON [schema.]table
    [ REFERENCING
        { OLD | NEW } [ { ROW | TABLE } ] [ AS ] alias
        [, { OLD | NEW } [ { ROW | TABLE } ] [ AS ] alias ... ] ]
    [ { FOR EACH ROW [ { ENABLE | DISABLE } ] [ WHEN (condition) ]
      | FOR EACH STATEMENT [ { ENABLE | DISABLE } ]
      | { ENABLE | DISABLE } } ]
AS | IS
    [ DECLARE
        declaration_section ]
BEGIN
    ...
END [ trigger_name ];
/
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `OR REPLACE` | Опциональный | Нет | Заменяет существующий триггер. |
| `[schema.]trigger` | Обязательный | Схема текущего пользователя | Имя триггера. |
| `BEFORE` / `AFTER` / `INSTEAD OF` | Обязательный выбор | — | Момент срабатывания; `INSTEAD OF` только для представлений. |
| `INSERT` / `DELETE` / `UPDATE [OF ...]` | Обязательный выбор | — | Событие; можно указать несколько. |
| `ON [schema.]table` | Обязательный | — | Таблица или представление, к которому привязан триггер. |
| `REFERENCING OLD/NEW [ROW\|TABLE] AS alias` | Опциональный | Нет псевдонимов | Псевдонимы старой и новой строки или таблицы. |
| `FOR EACH ROW` | Опциональный выбор | `FOR EACH STATEMENT` | Построчное срабатывание. |
| `FOR EACH STATEMENT` | Опциональный выбор | Да | Однократное срабатывание на оператор. |
| `WHEN (condition)` | Опциональный | Нет условия | Дополнительное условие; только с `FOR EACH ROW`. |
| `ENABLE` / `DISABLE` | Опциональный | `ENABLE` | Включает или отключает триггер; указывается либо отдельно, либо внутри `FOR EACH`. |
| `AS` / `IS` | Обязательный выбор | — | Начало тела триггера. |
| `END [trigger_name]` | Обязательный | — | Завершает тело; имя после `END` необязательно. |
| `ALTER TRIGGER ... ENABLE/DISABLE/COMPILE` | Обязательная форма | — | Меняет состояние или компилирует триггер. |
| `DROP TRIGGER ...` | Обязательная форма | — | Удаляет триггер. |

Тело триггера, переменные и обработка исключений описываются в разделе
[PSM](psm.md). `ALTER TRIGGER` включает, отключает или компилирует триггер:

```sql
ALTER TRIGGER [schema.]trigger { ENABLE | DISABLE | COMPILE };
DROP TRIGGER [schema.]trigger;
```

### 10.2. Процедуры

Процедура — именованный PSM-блок, который выполняет операции и возвращает
результаты через параметры `OUT` и `IN OUT`; `RETURN` значения не возвращает.

```sql
CREATE [OR REPLACE] PROCEDURE [schema.]procedure
    [ ( parameter_declaration [, ...] ) ]
    [ AUTHID { DEFINER | CURRENT_USER } ]
{ AS | IS }
    [ declaration_section ]
BEGIN
    ...
END [ procedure_name ];
/

CREATE [OR REPLACE] PROCEDURE [schema.]procedure
    WRAPPED 'wrapped_source';

ALTER PROCEDURE [schema.]procedure COMPILE;
DROP PROCEDURE [schema.]procedure;
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `OR REPLACE` | Опциональный | Нет | Заменяет существующую процедуру. |
| `[schema.]procedure` | Обязательный | Схема текущего пользователя | Имя процедуры. |
| `parameter_declaration` | Опциональный | Без параметров | Параметры в скобках. |
| `AUTHID { DEFINER \| CURRENT_USER }` | Опциональный | `DEFINER` | Права выполнения: владельца или вызывающего. |
| `AS` / `IS` | Обязательный выбор | — | Начало тела. |
| `declaration_section` | Опциональный | Пусто | Локальные объявления. |
| `BEGIN ... END [procedure_name]` | Обязательный | — | Исполняемый блок; имя после `END` необязательно. |
| `WRAPPED 'wrapped_source'` | Альтернативная форма | — | Загружает зашифрованный исходный текст вместо открытого тела. |
| `ALTER PROCEDURE ... COMPILE` | Обязательная форма | — | Повторная компиляция. |
| `DROP PROCEDURE ...` | Обязательная форма | — | Удаление процедуры. |

Параметры объявляются как
`name [IN | OUT | IN OUT] [NOCOPY] data_type [DEFAULT expression]`. Режим по
умолчанию — `IN`; для `OUT` и `IN OUT` значение по умолчанию не задаётся;
`NOCOPY` применим к ассоциативным массивам.

### 10.3. Функции

Функция — PSM-блок, который обязательно возвращает одно значение через
`RETURN` и может вызываться в SQL-выражениях.

```sql
CREATE [OR REPLACE] FUNCTION [schema.]function
    [ ( parameter_declaration [, ...] ) ]
    RETURN data_type
    [ DETERMINISTIC ]
    [ AUTHID { DEFINER | CURRENT_USER } ]
{ AS | IS }
    [ declaration_section ]
BEGIN
    ...
END [ function_name ];
/

CREATE [OR REPLACE] FUNCTION [schema.]function
    WRAPPED 'wrapped_source';

ALTER FUNCTION [schema.]function COMPILE;
DROP FUNCTION [schema.]function;
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `OR REPLACE` | Опциональный | Нет | Заменяет существующую функцию. |
| `[schema.]function` | Обязательный | Схема текущего пользователя | Имя функции. |
| `parameter_declaration` | Опциональный | Без параметров | Параметры в скобках. |
| `RETURN data_type` | Обязательный | — | Тип возвращаемого значения. |
| `DETERMINISTIC` | Опциональный | Не задано | Одинаковые аргументы дают одинаковый результат. |
| `AUTHID { DEFINER \| CURRENT_USER }` | Опциональный | `DEFINER` | Права выполнения: владельца или вызывающего. |
| `AS` / `IS` | Обязательный выбор | — | Начало тела. |
| `declaration_section` | Опциональный | Пусто | Локальные объявления. |
| `BEGIN ... END [function_name]` | Обязательный | — | Тело функции; должен присутствовать `RETURN`. |
| `WRAPPED 'wrapped_source'` | Альтернативная форма | — | Загружает зашифрованный исходный текст вместо открытого тела. |
| `ALTER FUNCTION ... COMPILE` | Обязательная форма | — | Повторная компиляция. |
| `DROP FUNCTION ...` | Обязательная форма | — | Удаление функции. |

Параметры объявляются как
`name [IN | OUT | IN OUT] [NOCOPY] data_type [DEFAULT expression]`. Режим по
умолчанию — `IN`; для `OUT` и `IN OUT` значение по умолчанию не задаётся;
`NOCOPY` применим к ассоциативным массивам.

### 10.4. Пакеты

Пакет состоит из спецификации и необязательного тела. Спецификация объявляет
доступные извне переменные, типы, курсоры и подпрограммы, а тело содержит их
реализацию и инициализацию.

```sql
CREATE [OR REPLACE] PACKAGE [schema.]package
    [ AUTHID { DEFINER | CURRENT_USER } ]
{ AS | IS }
    declaration_section
END [ package_name ];
/

CREATE [OR REPLACE] PACKAGE BODY [schema.]package
{ AS | IS }
    declaration_section
[ BEGIN
    initialization_section ]
END [ package_name ];
/

CREATE [OR REPLACE] PACKAGE [schema.]package
    WRAPPED 'wrapped_source';

CREATE [OR REPLACE] PACKAGE BODY [schema.]package
    WRAPPED 'wrapped_source';

ALTER PACKAGE [schema.]package
    COMPILE [ SPECIFICATION | BODY | PACKAGE ];

DROP PACKAGE [BODY] [schema.]package;
```

| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `OR REPLACE` | Опциональный | Нет | Заменяет существующую спецификацию или тело. |
| `[schema.]package` | Обязательный | Схема текущего пользователя | Имя пакета. |
| `AUTHID DEFINER` | Опциональный выбор | `DEFINER` | Спецификация выполняется с привилегиями владельца; в теле не указывается. |
| `AUTHID CURRENT_USER` | Опциональный выбор | — | Спецификация выполняется с привилегиями вызывающего пользователя. |
| `AS` / `IS` | Обязательный выбор | — | Начало спецификации или тела. |
| `declaration_section` | Опциональный | Пусто | Объявления спецификации или реализации тела. |
| `PACKAGE BODY` | Опциональный | Только спецификация | Создаёт тело пакета; спецификация должна существовать раньше. |
| `BEGIN initialization_section` | Опциональный | Без инициализации | Инициализация пакета при первом обращении в сеансе. |
| `WRAPPED 'wrapped_source'` | Альтернативная форма | — | Загружает зашифрованный исходный текст спецификации или тела. |
| `END [package_name]` | Обязательный | — | Завершает спецификацию или тело; имя необязательно. |
| `ALTER PACKAGE ... COMPILE` | Обязательная форма | `PACKAGE` | Перекомпилирует пакет; можно выбрать спецификацию или тело. |
| `DROP PACKAGE ...` | Обязательная форма | Удаляет пакет целиком | Удаляет спецификацию и тело. |
| `DROP PACKAGE BODY ...` | Обязательная форма | — | Удаляет только тело, сохраняя спецификацию. |

Тело пакета не может быть создано без спецификации и должно реализовать все
объявленные в ней подпрограммы. Пакетные переменные существуют в пределах
сеанса; инициализация выполняется один раз при первом обращении к пакету.

### 10.5. Библиотеки

Библиотека — внешняя разделяемая библиотека, функции которой вызываются из
PSM:

```sql
CREATE [OR REPLACE] LIBRARY [schema.]library AS 'path';
ALTER LIBRARY [schema.]library COMPILE;
DROP LIBRARY [schema.]library;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `OR REPLACE` | Опциональный | Нет | Заменяет существующую библиотеку. |
| `[schema.]library` | Обязательный | Схема текущего пользователя | Имя библиотеки. |
| `AS 'path'` | Обязательный | — | Путь к файлу разделяемой библиотеки. |
| `ALTER LIBRARY ... COMPILE` | Обязательная форма | — | Компилирует библиотеку. |
| `DROP LIBRARY ...` | Обязательная форма | — | Удаляет библиотеку. |

Путь указывает на файл разделяемой библиотеки. Перед использованием функции
библиотеки должна быть объявлена соответствующая PSM-обёртка.

### 10.6. Задания

Задание запускает хранимую процедуру по расписанию:

```sql
CREATE JOB [schema.]job
    EXEC [schema.]procedure [( argument [, ...] )]
    START expression
    [END expression]
    [INTERVAL n { YEAR | MONTH | DAY | HOUR | MINUTE }]
    [{ ENABLE | DISABLE }]
    [COMMENT 'text'];

ALTER JOB [schema.]job SET
    { EXEC [schema.]procedure [( argument [, ...] )]
    | START expression
    | END expression
    | INTERVAL n { YEAR | MONTH | DAY | HOUR | MINUTE }
    | { ENABLE | DISABLE }
    | COMMENT 'text' };

DROP JOB [schema.]job;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `[schema.]job` | Обязательный | Схема текущего пользователя | Имя задания. |
| `EXEC [schema.]procedure [(argument, ...)]` | Обязательный | — | Хранимая процедура и аргументы, передаваемые при запуске. |
| `START expression` | Обязательный | — | Дата и время первого запуска. |
| `END expression` | Опциональный | Не задано | Дата и время прекращения запусков. |
| `INTERVAL n ...` | Опциональный | Без повтора | Период повторения в `YEAR`, `MONTH`, `DAY`, `HOUR` или `MINUTE`. |
| `ENABLE` / `DISABLE` | Опциональный | `DISABLE` | Включает или отключает задание. |
| `COMMENT 'text'` | Опциональный | Нет | Комментарий к заданию. |
| `ALTER JOB ... SET ...` | Обязательная форма | — | Меняет процедуру, расписание, состояние или комментарий задания. |
| `DROP JOB ...` | Обязательная форма | — | Удаляет задание. |

`START` и `END` принимают значение типа `DATE` или выражение типа `DATE`.
`INTERVAL` задаёт период повторного запуска. По умолчанию задание отключено.
Для работы планировщика должны быть включены свойства `JOB_SCHEDULER_ENABLE` и
`JOB_THREAD_COUNT`. `ALTER JOB` меняет одну настройку за оператор: процедуру,
`START`, `END`, `INTERVAL`, состояние `ENABLE`/`DISABLE` или комментарий.
Процедура задания не может иметь аргументов `OUT` или `INOUT`; сообщения об
ошибках записываются в трассировочный файл.

### 10.7. Очереди

Очередь хранит сообщения и может быть создана с максимальным размером
сообщения или с явно заданными столбцами:

```sql
CREATE QUEUE [schema.]queue
    ( size [ { FIXED | VARIABLE | VARIABLE LARGE } ] [IN ROW n] )
    [MAXROWS n]
    [DELETE { ON | OFF }]
    [TABLESPACE tbs];

CREATE QUEUE [schema.]queue
    ( column type [, ...] )
    [MAXROWS n]
    [DELETE { ON | OFF }]
    [TABLESPACE tbs];

ALTER QUEUE [schema.]queue
    { COMPACT [MAXPAGES n]
    | MSGID RESET
    | DELETE { ON | OFF } };

DROP QUEUE [schema.]queue;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `[schema.]queue` | Обязательный | Схема текущего пользователя | Имя очереди; не более `QC_MAX_OBJECT_NAME_LEN − 12` байт (обычно 116). |
| `(size)` | Обязательный выбор | — | Максимальный размер сообщения, от 1 до 32 000 байт. |
| `FIXED` / `VARIABLE` / `VARIABLE LARGE` | Опциональный | Способ выбирает сервер | Задаёт способ хранения сообщений. |
| `IN ROW n` | Опциональный | Без ограничения | Задаёт размер части сообщения, хранимой в строке. |
| `(column type [, ...])` | Обязательный выбор | — | Явные столбцы очереди; ограничения и `TIMESTAMP` не поддерживаются. |
| `MAXROWS n` | Опциональный | Без ограничения (`MAXROW = 0`) | Максимальное число записей. |
| `DELETE { ON \| OFF }` | Опциональный | `ON` | Разрешает или запрещает удаление сообщений оператором `DELETE`. |
| `TABLESPACE tbs` | Опциональный | `DEFAULT TABLESPACE` пользователя | Размещение очереди. |
| `ALTER QUEUE ... COMPACT [MAXPAGES n]` | Опциональная форма | — | Возвращает пустые страницы табличному пространству очереди. |
| `ALTER QUEUE ... MSGID RESET` | Опциональная форма | — | Сбрасывает счётчик идентификаторов сообщений очереди. |
| `ALTER QUEUE ... DELETE { ON \| OFF }` | Опциональная форма | `ON` | Меняет допустимость удаления сообщений. |
| `DROP QUEUE ...` | Обязательная форма | — | Удаляет очередь. |

Размер сообщения задаётся в байтах в диапазоне от 1 до 32 000. `MAXROWS`
ограничивает число записей; по умолчанию число записей не ограничено
(в словаре `MAXROW = 0`). При создании очереди также создаётся объект
`имя_очередиNEXT_MSG_ID`, поэтому его имя не должно совпадать с существующим
объектом. Имя очереди ограничено `QC_MAX_OBJECT_NAME_LEN − 12` байтами.
Постановка и извлечение сообщений
выполняются операторами `ENQUEUE` и `DEQUEUE`, которые относятся к DML.

## 11. Интеграция и сервис

### 11.1. Репликация

Репликация передаёт изменения таблиц между серверами. Создавать и изменять
объекты репликации могут пользователи `SYS` и `SYSTEM_`:

```sql
CREATE [LAZY | EAGER | NOWAIT | CONSISTENT] REPLICATION name
    [FOR { ANALYSIS | ANALYSIS PROPAGATION | PROPAGATION
         | PROPAGABLE LOGGING }]
    [AS { MASTER | SLAVE }]
    [ OPTIONS [ RECOVERY ] [ GAPLESS ] [ GROUPING ] [ DDL_REPLICATE ]
              [ V6_PROTOCOL ]
              [ OFFLINE 'dir' [, 'dir' ...] ]
              [ PARALLEL n [ size [ K | M | G ] ] ]
              [ LOCAL peer_name ] ]
    WITH { { 'remote_ip', port
             [ USING { TCP | IB } [ latency ] ] } [, ...]
         | UNIX_DOMAIN }
    [FROM schema.table [PARTITION part]
        TO schema.table [PARTITION part] [, ...]];

ALTER REPLICATION name
    { START [RETRY | CONDITIONAL | AT SN(n) | WITH OFFLINE]
    | STOP [IMMEDIATE]
    | SYNC [ONLY] [PARALLEL n]
        [TABLE schema.table [PARTITION part] [, ...]]
    | SYNC CONDITIONAL
    | QUICKSTART [RETRY]
    | RESET
    | FAILBACK
    | FAILOVER
    | FLUSH [ WAIT seconds | ALL [ WAIT seconds ] | FROM XLOGFILE ]
    | ADD TABLE replication_item
    | DROP TABLE replication_item
    | ADD HOST 'remote_ip', port
        [ USING { TCP | IB } [ latency ] ] [, ...]
    | DROP HOST 'remote_ip', port
        [ USING { TCP | IB } [ latency ] ] [, ...]
    | SET HOST 'remote_ip', port
        [ USING { TCP | IB } [ latency ] ] [, ...]
    | SET MODE { LAZY | EAGER | NOWAIT | CONSISTENT }
    | SET { RECOVERY | GAPLESS | GROUPING | DDL_REPLICATE }
        { ENABLE | DISABLE }
    | SET PARALLEL n [ size [ K | M | G ] ]
    | SET OFFLINE { ENABLE WITH 'dir' [, ...] | DISABLE }
    | DELETE ITEM_REPLACE_HISTORY };

ALTER REPLICATION TEMPORARY GET TABLE
    schema.table [PARTITION part] [, ...]
    FROM 'remote_ip', port [USING { TCP | IB } [latency]];

DROP REPLICATION name;

replication_item ::=
    FROM schema.table [PARTITION part]
    TO schema.table [PARTITION part];
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `replication_name` | Обязательный | — | Имя объекта репликации; должно совпадать на обоих серверах. |
| `LAZY` / `EAGER` / `NOWAIT` / `CONSISTENT` | Опциональный | `LAZY` | Режим передачи и применения изменений. |
| `FOR ANALYSIS` | Опциональный | Обычная репликация | Создаёт Xlog Sender для анализа журнала. |
| `FOR ANALYSIS PROPAGATION` | Опциональный | — | Создаёт Xlog Sender с ролью propagation для анализа. |
| `FOR PROPAGATION` | Опциональный | — | Передаёт полученные propagable-логи следующему серверу. |
| `FOR PROPAGABLE LOGGING` | Опциональный | — | Записывает полученные логи для дальнейшей передачи. |
| `AS MASTER` / `AS SLAVE` | Опциональный | Без разрешения конфликтов | Задаёт схему разрешения конфликтов master-slave. |
| `OPTIONS` | Обязательный перед списком опций | — | Начинает список опций `RECOVERY`, `GAPLESS`, `GROUPING`, `DDL_REPLICATE`, `V6_PROTOCOL`, `OFFLINE`, `PARALLEL`, `LOCAL`. |
| `RECOVERY` / `GAPLESS` / `GROUPING` / `DDL_REPLICATE` | Опциональный | Отключено | Включает восстановление, устранение разрывов, группировку транзакций или репликацию DDL. |
| `V6_PROTOCOL` | Опциональный | Выключен | Использует протокол репликации версии 6. |
| `LOCAL peer_name` | Опциональный | Без парного имени | Задаёт имя парного объекта репликации (peer replication); не должно совпадать с именем самого объекта. |
| `OFFLINE 'dir'` | Опциональный | — | Каталоги для offline-репликации. |
| `PARALLEL n [size]` | Опциональный | `1` | Число параллельных applier-потоков и размер буфера. |
| `WITH 'remote_ip', port` | Обязательный выбор | — | IP-адрес и порт удалённого сервера; можно указать несколько серверов. |
| `WITH UNIX_DOMAIN` | Обязательный выбор вместо IP | — | Подключение через UNIX-доменный сокет; порт не указывается. |
| `USING { TCP \| IB } [latency]` | Опциональный | `TCP` | Способ связи с удалённым сервером; `latency` допустим только для `IB`. |
| `FROM ... TO ...` | Обязательный для репликации данных | — | Пара сопоставленных таблиц или секций; можно указать несколько. |
| `START` / `STOP` / `SYNC` / `QUICKSTART` | Обязательный выбор для `ALTER` | — | Запуск, остановка, синхронизация или быстрый запуск репликации. |
| `ADD TABLE` / `DROP TABLE` | Обязательный выбор для `ALTER` | — | Добавляет или удаляет пару таблиц; выполняется при остановленной репликации. |
| `ADD HOST` / `DROP HOST` | Обязательный выбор для `ALTER` | — | Добавляет или удаляет удалённый сервер; выполняется при остановленной репликации. |
| `SET HOST` | Обязательный выбор для `ALTER` | Первый сервер | Делает указанный сервер текущим; выполняется при остановленной репликации. |
| `SET ...` | Обязательный выбор для `ALTER` | — | Меняет `RECOVERY`, `GAPLESS`, `GROUPING`, `DDL_REPLICATE`, `PARALLEL`, `OFFLINE` или `HOST`; `SET MODE` принимается грамматикой, но в текущей реализации не поддерживается. |
| `FLUSH [WAIT s \| ALL [WAIT s] \| FROM XLOGFILE]` | Обязательный выбор для `ALTER` | — | Сбрасывает очередь передачи; `FROM XLOGFILE` сбрасывает файлы журнала и допустим только для consistent-репликации. |
| `TEMPORARY GET TABLE` | Обязательный выбор для `ALTER` | — | Получает указанные таблицы или секции с удалённого сервера. |
| `DELETE ITEM_REPLACE_HISTORY` | Обязательный выбор для `ALTER` | — | Удаляет историю замен элементов репликации. |
| `DROP REPLICATION ...` | Обязательная форма | — | Удаляет объект репликации. |

По умолчанию имя объекта репликации должно совпадать на обоих серверах; для
локальной репликации опция `LOCAL` позволяет задать другое имя парного объекта.
Для каждой таблицы указывается пара `FROM ... TO ...`; владелец таблицы
обязателен, таблицы сопоставляются один к одному. Если у таблицы указана секция `PARTITION`,
секция должна быть указана и в `FROM`, и в `TO`. Параметры конфликтов,
направления передачи и восстановления описаны в разделе
[Репликация](../../explanation/replication.md).

`START` продолжает передачу с последней подтверждённой позиции, `QUICKSTART` —
с текущей. `SYNC` синхронизирует таблицы и запускает передачу, `SYNC ONLY` —
только синхронизирует без запуска sender-потока. `STOP IMMEDIATE` завершает
работу без ожидания применения накопленных изменений, `RESET` удаляет
сохранённые метаданные и сбрасывает XSN. `ADD HOST`, `DROP HOST` и
`SET HOST` выполняются только при остановленной репликации; `SET HOST`
выбирает сервер, к которому sender подключается после запуска.

### 11.2. Ссылки на базы данных

Ссылка на базу данных позволяет обращаться к объектам удалённой базы:

```sql
CREATE [PUBLIC | PRIVATE] DATABASE LINK link_name
    [ CONNECT TO user IDENTIFIED BY password ]
    USING target;

ALTER DATABASE LINKER START;
ALTER DATABASE LINKER { STOP [FORCE] | DUMP };

DROP [PUBLIC | PRIVATE] DATABASE LINK link_name;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `PUBLIC` / `PRIVATE` | Опциональный | `PRIVATE` | Делает ссылку доступной всем пользователям или только владельцу. |
| `link_name` | Обязательный | — | Имя ссылки на базу данных. |
| `CONNECT TO user IDENTIFIED BY password` | Опциональный | Подключение без явных учётных данных | Учётные данные удалённой базы. |
| `USING target` | Обязательный | — | Идентификатор цели подключения к удалённой базе (не строковый литерал). |
| `ALTER DATABASE LINKER START` | Обязательная форма | — | Запускает процесс `AltiLinker`. |
| `ALTER DATABASE LINKER STOP [FORCE]` | Обязательная форма | Без `FORCE` | Останавливает процесс; `FORCE` завершает его принудительно. |
| `ALTER DATABASE LINKER DUMP` | Обязательная форма | — | Записывает диагностическую информацию о процессе. |
| `DROP [PUBLIC] DATABASE LINK ...` | Обязательная форма | — | Удаляет ссылку. |

`USING` задаёт идентификатор цели подключения к удалённой базе; строковый
литерал здесь не допускается. Приватная ссылка доступна владельцу, публичная —
всем пользователям. Для управления процессом
`AltiLinker` применяются административные операторы
`ALTER DATABASE LINKER { START | STOP [FORCE] | DUMP }`.

### 11.3. Каталоги

Каталог — объект базы, сопоставленный каталогу файловой системы для PSM:

```sql
CREATE [OR REPLACE] DIRECTORY directory_name AS 'absolute_path';
DROP DIRECTORY directory_name;
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `OR REPLACE` | Опциональный | Нет | Заменяет существующий объект каталога. |
| `directory_name` | Обязательный | — | Имя объекта каталога. |
| `AS 'absolute_path'` | Обязательный | — | Абсолютный путь к каталогу файловой системы. |
| `DROP DIRECTORY ...` | Обязательная форма | — | Удаляет объект каталога. |

`CREATE DIRECTORY` не создаёт каталог в файловой системе, а только регистрирует
его путь. Владельцем объекта всегда является `SYS`; создавший пользователь
получает права чтения и записи с возможностью их передачи. Путь должен быть
абсолютным.

## 12. Метаданные

Комментарии к таблицам и столбцам задаются оператором `COMMENT`:

```sql
COMMENT ON TABLE [schema.]table IS 'text';
COMMENT ON COLUMN table.column IS 'text';
COMMENT ON COLUMN [schema.]table.column IS 'text';
```


| Параметр | Обязательность | По умолчанию | Описание |
|---|---|---|---|
| `TABLE` / `COLUMN` | Обязательный выбор | — | Тип объекта комментирования; комментарии к представлениям не поддерживаются. |
| `[schema.]object` | Обязательный | Схема текущего пользователя | Имя таблицы или столбца. |
| `IS 'text'` | Обязательный | — | Текст до 4000 байт; пустая строка удаляет комментарий. |

Текст комментария может содержать до 4000 байт. Пустая строка (`''`) удаляет
комментарий. Комментарии хранятся в системном словаре и доступны через
метаданные объектов; изменять их может владелец объекта, `SYS` или
пользователь с привилегией `ALTER` на объект.

## 13. Нерешённые вопросы

### 13.1. `ALTER DATAFILE ... ONLINE|OFFLINE`

Форма

```sql
ALTER TABLESPACE tbs ALTER DATAFILE 'path' { ONLINE | OFFLINE };
```

присутствует в грамматике и разбирается парсером, но при выполнении
`alterDataFileOnLineMode()` безусловно возвращает `NotSupport` с сообщением
`DATAFILE ONLINE/OFFLINE`. В комментарии к реализации указано, что режим
потерял смысл начиная с Altibase 4 (BUG-11341). Поэтому форма не описана как
рабочий DDL; для управления доступностью используется
`ALTER TABLESPACE ... { ONLINE | OFFLINE }`.

Открытый вопрос: оставлять ли эту форму в справочнике с явной пометкой
«не поддерживается» или не упоминать её вовсе.

[Назад к разделу](README.md) · [На главную](../../README.md)
