[Back to section](README.md) · [Home](../README.md)

# Replication conflict resolution

During replication, the receiver applies changes to its own tables. A conflict
occurs when an inserted row already exists, an updated row has been changed
locally, or its before-image does not match the expected one. DBVM supports
three conflict resolution schemes.

| Scheme | How it is set | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| User-defined | `REPLICATION_INSERT_REPLACE` and `REPLICATION_UPDATE_REPLACE` on the receiver | `0` — conflict; `1` — delete + insert | `0` — check the before-image; `1` — overwrite by primary key | Conflict |
| Master-slave | `AS MASTER` or `AS SLAVE` in `CREATE REPLICATION` on both servers | `CHECK` for `AS MASTER`, `FORCE` for `AS SLAVE` | `CHECK` for `AS MASTER`, `FORCE` for `AS SLAVE` | `CHECK` or `FORCE` |
| Timestamp | A `TIMESTAMP` column in the table and `REPLICATION_TIMESTAMP_RESOLUTION=1` | Compare the after-image timestamp with the local one | Compare the after-image timestamp with the local one | Not resolved |

The `AS MASTER`/`AS SLAVE` policy and replacement properties are set on the
replication object and apply to all its tables, including `DELETE`. The
timestamp scheme is enabled for an individual table with a `TIMESTAMP` column
and takes precedence for its `INSERT` and `UPDATE`. Separate objects are needed
for different object policies or different remote servers; for the latter, set
`REPLICATION_ALLOW_DUPLICATE_HOSTS=1`.

For a table with a `TIMESTAMP` column and
`REPLICATION_TIMESTAMP_RESOLUTION=1`, the timestamp scheme is used. For
`INSERT` and `UPDATE`, the `REPLICATION_INSERT_REPLACE`,
`REPLICATION_UPDATE_REPLACE`, and `AS MASTER`/`AS SLAVE` settings do not apply
to that table. `DELETE` is still handled by the `AS MASTER`/`AS SLAVE` policy
when one is set.

## 1. Preparation

The example uses servers A (`192.0.2.10`) and B (`192.0.2.11`). The
`192.0.2.0/24` addresses are reserved for documentation; replace them with real
ones. The replication port on both servers is `35001`.

Check the port:

```sql
SELECT NAME, VALUE1 FROM V$PROPERTY WHERE NAME = 'REPLICATION_PORT_NO';
```

If the value is `0`, replication is disabled. Set `REPLICATION_PORT_NO` in
`altibase.properties` and restart the server.

Create the user and tables on both servers:

```sql
-- user SYS
CREATE USER app IDENTIFIED BY app
    DEFAULT TABLESPACE SYS_TBS_DISK_DATA;

CONNECT app/app;

CREATE TABLE items_replace (
    id   INTEGER PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    qty  INTEGER
);

CREATE TABLE items_ms (
    id   INTEGER PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    qty  INTEGER
);

CREATE TABLE items_ts (
    id         INTEGER PRIMARY KEY,
    name       VARCHAR(50) NOT NULL,
    qty        INTEGER,
    updated_at TIMESTAMP
);

INSERT INTO items_replace VALUES (1, 'widget', 10);
INSERT INTO items_ms      VALUES (1, 'widget', 10);
INSERT INTO items_ts
    VALUES (1, 'widget', 10, BYTE'0000000100000001');
INSERT INTO items_ts
    VALUES (2, 'gear', 5, BYTE'0000000200000002');
COMMIT;
```

Tables must have a primary key. `DDL_REPLICATE` is not enabled in this example,
so DDL is not transferred and the tables are created on both servers in
advance. The explicit `BYTE(8)` values for `TIMESTAMP` are used only to make the
examples reproducible; normally the server generates the
timestamp. Replication commands in the following sections are run as `SYS`.

## 2. User-defined scheme

This scheme is used when `CREATE REPLICATION` does not contain `AS MASTER` or
`AS SLAVE`. Enable replacement on receiver B:

```sql
ALTER SYSTEM SET REPLICATION_INSERT_REPLACE = 1;
ALTER SYSTEM SET REPLICATION_UPDATE_REPLACE = 1;
```

If `ALTER SYSTEM SET` is unavailable, add these properties to
`altibase.properties` and restart the server.

Create the replication object on both servers:

```sql
-- server A
CREATE REPLICATION rep_conflict
    WITH '192.0.2.11', 35001
    FROM app.items_replace TO app.items_replace;

-- server B
CREATE REPLICATION rep_conflict
    WITH '192.0.2.10', 35001
    FROM app.items_replace TO app.items_replace;
```

Start the sender on server A:

```sql
ALTER REPLICATION rep_conflict START;
```

Check the object state:

```sql
SELECT REPLICATION_NAME, CONFLICT_RESOLUTION, IS_STARTED
FROM SYSTEM_.SYS_REPLICATIONS_
WHERE REPLICATION_NAME = 'REP_CONFLICT';
```

For the user-defined scheme, `CONFLICT_RESOLUTION` is `0`. On server A,
`IS_STARTED` becomes `1` after the start; on server B it remains `0`, but the
receiver accepts changes when the sender connects.

Test replacement on an `INSERT` conflict. First create a local row on B that
does not exist on A:

```sql
-- server B
INSERT INTO app.items_replace VALUES (2, 'local', 5);
COMMIT;
```

Then insert a row with the same key on A:

```sql
-- server A
INSERT INTO app.items_replace VALUES (2, 'remote', 7);
COMMIT;
```

On B, row `id=2` becomes `remote` with `qty=7`: the receiver deleted the local
row and inserted the new one.

Test replacement on an `UPDATE` conflict. Change the row on B locally so that
the before-image does not match:

```sql
-- server B
UPDATE app.items_replace SET qty = 99 WHERE id = 2;
COMMIT;
```

Then update the row on A; the before-image on A is still `7`:

```sql
-- server A
UPDATE app.items_replace SET qty = 30 WHERE id = 2;
COMMIT;
```

On B, the value becomes `30` even though the local before-image was `99`.

With `REPLICATION_INSERT_REPLACE=0` or `REPLICATION_UPDATE_REPLACE=0`, the
conflict is written to `altibase_rp.log` and the receiver row is not changed.

## 3. Master-slave

The policy is set on both servers and must be opposite: `AS MASTER` on one side
and `AS SLAVE` on the other. Stop and drop the object from the previous variant:

```sql
-- server A
ALTER REPLICATION rep_conflict STOP;
DROP REPLICATION rep_conflict;

-- server B (the object was not started)
DROP REPLICATION rep_conflict;
```

Create the object with the policies:

```sql
-- server A — master
CREATE REPLICATION rep_conflict AS MASTER
    WITH '192.0.2.11', 35001
    FROM app.items_ms TO app.items_ms;

-- server B — slave
CREATE REPLICATION rep_conflict AS SLAVE
    WITH '192.0.2.10', 35001
    FROM app.items_ms TO app.items_ms;
```

Start the sender on A:

```sql
ALTER REPLICATION rep_conflict START;
```

Check the policies:

```sql
SELECT REPLICATION_NAME, CONFLICT_RESOLUTION
FROM SYSTEM_.SYS_REPLICATIONS_
WHERE REPLICATION_NAME = 'REP_CONFLICT';
```

On the master, `CONFLICT_RESOLUTION` is `1`; on the slave, it is `2`.

Test forced application. Create a local row on B with a key that does not exist
on A:

```sql
-- server B
INSERT INTO app.items_ms VALUES (2, 'local', 5);
COMMIT;
```

Insert a row with the same key on A:

```sql
-- server A
INSERT INTO app.items_ms VALUES (2, 'remote', 7);
COMMIT;
```

Receiver B runs as `AS SLAVE`, so it applies the change forcibly (`FORCE`): row
`id=2` becomes `remote` with `qty=7`.

Test an `UPDATE` with a mismatched before-image:

```sql
-- server B
UPDATE app.items_ms SET qty = 99 WHERE id = 2;
COMMIT;

-- server A
UPDATE app.items_ms SET qty = 30 WHERE id = 2;
COMMIT;
```

On B, the value becomes `30` again. If the receiver were `AS MASTER`, it would
perform a check (`CHECK`), keep `99`, and write a conflict to
`altibase_rp.log`.

If both sides use the same policy, or only one side sets a policy, the
handshake fails.

## 4. Timestamp scheme

The scheme is used for a table with a `TIMESTAMP` column when
`REPLICATION_TIMESTAMP_RESOLUTION=1`. This is the default; check it:

```sql
SELECT NAME, VALUE1 FROM V$PROPERTY
WHERE NAME = 'REPLICATION_TIMESTAMP_RESOLUTION';
```

If the value is `0`, set it to `1` and restart replication: the property is read
when the receiver metadata is built.

Stop and drop the object from the previous variant:

```sql
-- server A
ALTER REPLICATION rep_conflict STOP;
DROP REPLICATION rep_conflict;

-- server B (the object was not started)
DROP REPLICATION rep_conflict;
```

Create the object without `AS MASTER` or `AS SLAVE`:

```sql
-- server A
CREATE REPLICATION rep_conflict
    WITH '192.0.2.11', 35001
    FROM app.items_ts TO app.items_ts;

-- server B
CREATE REPLICATION rep_conflict
    WITH '192.0.2.10', 35001
    FROM app.items_ts TO app.items_ts;
```

Start the sender on A:

```sql
ALTER REPLICATION rep_conflict START;
```

Create local rows `id=3` and `id=4` on B with timestamp `05`:

```sql
-- server B
INSERT INTO app.items_ts
    VALUES (3, 'local-old', 5, BYTE'0000000500000005');
INSERT INTO app.items_ts
    VALUES (4, 'local-new', 5, BYTE'0000000500000005');
COMMIT;
```

Insert the same keys on A: an older timestamp `04` for `id=3` and a newer
timestamp `06` for `id=4`:

```sql
-- server A
INSERT INTO app.items_ts
    VALUES (3, 'remote-old', 7, BYTE'0000000400000004');
INSERT INTO app.items_ts
    VALUES (4, 'remote-new', 7, BYTE'0000000600000006');
COMMIT;
```

On B, row `id=3` remains `local-old`: timestamp `04` is less than local `05`.
Row `id=4` becomes `remote-new`: timestamp `06` is greater than local `05`.

Test `UPDATE`. On A, set row `id=1` to timestamp `04`, then to timestamp `02`:

```sql
-- server A
UPDATE app.items_ts
   SET qty = 30, updated_at = BYTE'0000000400000004'
 WHERE id = 1;
COMMIT;

UPDATE app.items_ts
   SET qty = 40, updated_at = BYTE'0000000200000002'
 WHERE id = 1;
COMMIT;
```

B applies the first change: timestamp `04` is greater than local `01`. The second
change with timestamp `02` is older than the current `04` and is not applied;
B keeps `qty=30`.

Comparison rule: if the after-image timestamp is greater than or equal to the
local one, the change is applied. If it is less, `INSERT` is skipped and
`UPDATE` records a conflict. `DELETE` is not resolved by the timestamp scheme.

## 5. Verification

Object state:

```sql
SELECT REPLICATION_NAME, CONFLICT_RESOLUTION, ROLE, IS_STARTED
FROM SYSTEM_.SYS_REPLICATIONS_;
```

`CONFLICT_RESOLUTION`: `0` — user-defined scheme, `1` — `AS MASTER`,
`2` — `AS SLAVE`. `ROLE` is `0` for normal replication.

Sender and receiver state:

```sql
SELECT * FROM V$REPSENDER;
SELECT * FROM V$REPRECEIVER;
```

Conflicts are written to `altibase_rp.log`. The `altiComp` utility is used to
find and resolve data differences.

## 6. Restrictions

- LOB columns do not participate in conflict resolution: they have no key and
  no before-image comparison.
- The user-defined and timestamp schemes do not resolve `DELETE` conflicts.
  Master-slave with `AS SLAVE` applies deletes forcibly.
- The object policy (`AS MASTER`/`AS SLAVE`) and replacement properties apply to
  all tables of the object. The timestamp scheme is enabled for a table with a
  `TIMESTAMP` column and takes precedence for its `INSERT`/`UPDATE`. Separate
  objects are needed for different object policies or different remote servers
  (`REPLICATION_ALLOW_DUPLICATE_HOSTS=1`).
- The timestamp scheme takes precedence over `AS MASTER`/`AS SLAVE` and the
  replacement properties for `INSERT` and `UPDATE`. To return to the
  conventional scheme, set
  `REPLICATION_TIMESTAMP_RESOLUTION=0` and restart replication, or use a table
  without a `TIMESTAMP` column.
- Clocks on the servers must be synchronized: `TIMESTAMP` values are compared
  across nodes.
- `DDL_REPLICATE` is not enabled in this example, so DDL is not transferred and
  table structure changes are performed on both servers separately. With
  `DDL_REPLICATE` enabled, structure changes are replicated.

[Back to section](README.md) · [Home](../README.md)
