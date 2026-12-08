[Back to section](README.md) · [Home](../../README.md)

# Spatial data

The SQL spatial extension: the `GEOMETRY` type, WKT/EWKT literals, functions
for creating and analyzing geometry, topological and MBR predicates, the
`RTREE` index, spatial reference identifiers (SRID), and the `SYS_SPATIAL`
package.

This document is written as a reference: syntax, parameters, restrictions,
privileges, errors, and working examples. Ordinary types, `SELECT` syntax and
DDL are described in [Data Types](data-types.md), [SELECT](select.md) and
[DDL](ddl.md). Descriptions of spatial metadata objects are given in the
[Data Dictionary](../data-dictionary.md#411-spatial-data).

## Contents

- [1. Support overview](#1-support-overview)
- [2. The GEOMETRY type](#2-the-geometry-type)
    - [2.1. Declaring a column](#21-declaring-a-column)
    - [2.2. Type synonyms](#22-type-synonyms)
    - [2.3. Precision and size](#23-precision-and-size)
    - [2.4. WKT and EWKT literals](#24-wkt-and-ewkt-literals)
    - [2.5. Internal representation](#25-internal-representation)
- [3. SRID](#3-srid)
    - [3.1. The column SRID attribute](#31-the-column-srid-attribute)
    - [3.2. SRID checking on write](#32-srid-checking-on-write)
    - [3.3. SRID metadata](#33-srid-metadata)
- [4. Creating and converting geometry](#4-creating-and-converting-geometry)
    - [4.1. From WKT text](#41-from-wkt-text)
    - [4.2. From binary WKB](#42-from-binary-wkb)
    - [4.3. New constructors](#43-new-constructors)
    - [4.4. Output functions](#44-output-functions)
    - [4.5. SRID functions](#45-srid-functions)
- [5. Properties and element access](#5-properties-and-element-access)
- [6. Predicates](#6-predicates)
    - [6.1. Topological predicates](#61-topological-predicates)
    - [6.2. Negations](#62-negations)
    - [6.3. MBR predicates](#63-mbr-predicates)
- [7. Geometric operations](#7-geometric-operations)
- [8. The RTREE spatial index](#8-the-rtree-spatial-index)
    - [8.1. Creation](#81-creation)
    - [8.2. Restrictions and errors](#82-restrictions-and-errors)
    - [8.3. Use in queries](#83-use-in-queries)
    - [8.4. Privileges](#84-privileges)
    - [8.5. Metadata and monitoring](#85-metadata-and-monitoring)
- [9. Parameters and hints](#9-parameters-and-hints)
- [10. The SYS_SPATIAL package](#10-the-sys_spatial-package)
- [11. Errors](#11-errors)
- [12. Examples](#12-examples)
- [13. Limitations and special cases](#13-limitations-and-special-cases)

## 1. Support overview

Two-dimensional (`2D`) geometry of seven basic forms is supported: `POINT`,
`LINESTRING`, `POLYGON`, `MULTIPOINT`, `MULTILINESTRING`, `MULTIPOLYGON` and
`GEOMETRYCOLLECTION`. All of them are stored in columns of the single SQL type
`GEOMETRY`; the form names can be used as type synonyms when declaring a
column.

Supported:

- the WKT text format and the extended EWKT format with an `SRID=…;` prefix;
- the binary WKB format and the extended EWKB format;
- functions for construction, analysis, transformation and spatial
  predicates;
- the `RTREE` spatial index for disk and memory tables;
- binding a column to a coordinate system through the `SRID` attribute and
  the `USER_SRS_` reference table.

Three-dimensional objects, arcs, curves, surfaces and user-defined geometry
types are not supported. The `ST_TRANSFORM` function exists in the source but
is included in a build only when the PROJ.4 library is available; it is absent
from the verified build.

All functions that return `GEOMETRY` return `NULL` for a `NULL` argument.
Spatial predicates return `BOOLEAN` and can therefore be used in `WHERE`,
`ON` and `CASE`; `BOOLEAN` cannot appear in a `SELECT` list — attempting to do
so raises `ERR-31193`.

The `ST_RELATE` pattern specifies a DE-9IM matrix of nine positions: the
intersection of the interior, boundary and exterior of the first object with
the interior, boundary and exterior of the second one. Allowed position values
are `T` (intersection exists), `F` (no intersection), `*` (don't care), `0`
(zero-dimensional), `1` (one-dimensional) and `2` (two-dimensional).

## 2. The GEOMETRY type

### 2.1. Declaring a column

```sql
column_name GEOMETRY [ ( precision ) ] [ SRID srid ]
column_name type_alias [ ( precision ) ] [ SRID srid ]
```

| Parameter | Required | Default | Description |
|---|---|---|---|
| `precision` | No | `32000` | Maximum size of a geometry value in bytes. Valid range: `8` to `104857600` (100 MB). |
| `SRID srid` | No | `0` | Spatial reference ID of the column. `0` means “not set”. Valid range is `−2147483647…2147483647`; `−2147483648` is rejected. |

```sql
CREATE TABLE places (
    id       INTEGER,
    shape    GEOMETRY,
    limited  GEOMETRY(1000),
    wgs84    GEOMETRY SRID 4326
);
```

The `SRID` attribute can be specified only for a `GEOMETRY` column (including
its synonyms). For any other type, `ERR-31474` is raised.

A `GEOMETRY` column cannot be a primary key and cannot have a `UNIQUE`
constraint; either attempt raises `ERR-311ED`. Allowed column constraints are
`NOT NULL` and `CHECK`.

### 2.2. Type synonyms

The following names declare the same `GEOMETRY` type:

| Name | Form it denotes |
|---|---|
| `GEOMETRY` | Any geometry |
| `POINT` | Point |
| `LINESTRING` | Line |
| `POLYGON` | Polygon |
| `MULTIPOINT` | Multipoint |
| `MULTILINESTRING` | Multiline |
| `MULTIPOLYGON` | Multipolygon |
| `GEOMETRYCOLLECTION` | Geometry collection |

No restriction on the value's form is imposed by the synonym: a column
declared as `POINT` can also contain a `LINESTRING`. Synonyms are not stored in
metadata: such a column is described as `GEOMETRY`.

### 2.3. Precision and size

A `GEOMETRY` value consists of a fixed-size header and a variable-length body.
The header contains the object type, byte order, validity flag, size and a
minimum bounding rectangle (MBR) with `minX`, `minY`, `maxX`, `maxY`.

| Value | Setting |
|---|---|
| Default precision | `32000` bytes |
| Minimum precision | `8` bytes |
| Maximum precision | `104857600` bytes |
| Maximum stored value size | `104857600` bytes |
| Alignment | 8 bytes |

Out-of-range precision raises `ERR-A100D`. If an object body does not fit in
the object buffer, `ERR-A1039` is raised; the buffer is controlled by the
`ST_OBJECT_BUFFER_SIZE` parameter.

### 2.4. WKT and EWKT literals

The typed literal `GEOMETRY'…'` parses WKT text. An SRID can be supplied before
the text as `SRID=number;`; the object then has the extended type with that
SRID. WKT keywords are case-insensitive.

```sql
GEOMETRY'POINT(1 2)'
GEOMETRY'LINESTRING(0 0, 1 1, 2 2)'
GEOMETRY'POLYGON((0 0, 0 2, 2 2, 2 0, 0 0), (0.5 0.5, 0.5 1.5, 1.5 1.5, 1.5 0.5, 0.5 0.5))'
GEOMETRY'MULTIPOINT(0 0, 1 1)'
GEOMETRY'MULTILINESTRING((0 0, 1 1), (2 2, 3 3))'
GEOMETRY'MULTIPOLYGON(((0 0, 0 1, 1 1, 1 0, 0 0)))'
GEOMETRY'GEOMETRYCOLLECTION(POINT(1 2), LINESTRING(0 0, 1 1))'
GEOMETRY'POINT EMPTY'
GEOMETRY'SRID=4326;POINT(1 2)'
```

| Rule | Description |
|---|---|
| `EMPTY` | Allowed for geometric forms; output is `EMPTY`. |
| `SRID=n;` | `n` must be within `−2147483647…2147483647`; otherwise `ERR-A1010` (`ERR-21010` in a column declaration). |
| `SRID=0;` | Equivalent to no SRID. |
| Parse error | `ERR-A101A` (`Invalid WKT`). |
| Point count | A line needs at least two points; a ring at least four, including the repeated first point. |

The `RECTANGLE(x1 y1, x2 y2)` format is parsed by the common WKT parser: it is
accepted by the `GEOMETRY'…'` literal, by `ST_GEOMFROMTEXT` and by
`ST_RECTFROMTEXT`, and converted into
`POLYGON((x1 y1, x2 y1, x2 y2, x1 y2, x1 y1))`.

### 2.5. Internal representation

Each form has a regular and an extended (`EXT`) variant. The extended variant
differs by the presence of an SRID field. Internal type identifiers:

| Form | Regular type | Extended type |
|---|---|---|
| `POINT` | 2001 | 2501 |
| `LINESTRING` | 2003 | 2503 |
| `POLYGON` | 2005 | 2505 |
| `MULTIPOINT` | 2011 | 2511 |
| `MULTILINESTRING` | 2013 | 2513 |
| `MULTIPOLYGON` | 2015 | 2515 |
| `GEOMETRYCOLLECTION` | 2020 | 2520 |
| `NULL` | 9990 | — |
| `EMPTY` | 9991 | — |

These numbers are internal and do not match WKB type codes. At SQL level the
user works only with WKT forms and functions; knowledge of the internal
representation is not required.

Type codes in the external binary format:

| Form | WKB | EWKB |
|---|---|---|
| `POINT` | 1 | 101 |
| `LINESTRING` | 2 | 102 |
| `POLYGON` | 3 | 103 |
| `MULTIPOINT` | 4 | 104 |
| `MULTILINESTRING` | 5 | 105 |
| `MULTIPOLYGON` | 6 | 106 |
| `GEOMETRYCOLLECTION` | 7 | 107 |

WKB byte order can be direct (NDR, little endian) or reversed (XDR, big
endian).

## 3. SRID

### 3.1. The column SRID attribute

A column SRID is set in `CREATE TABLE` / `ALTER TABLE` with `SRID n`. Column
information is written to the `SYS_GEOMETRIES_` metadata table and the
`SYS_GEOMETRY_COLUMNS_` view, whose `SRID` field holds the specified value.
`COORD_DIMENSION` is always `2`.

A column SRID can also be changed later or supplied when adding a column:

```sql
ALTER TABLE places MODIFY shape SRID 3857;
ALTER TABLE places MODIFY COLUMN shape SRID 3857;
ALTER TABLE places ADD (shape2 GEOMETRY SRID 4326);
```

Repeating the type in `MODIFY` (`MODIFY shape GEOMETRY SRID 3857`) is a syntax
error. If the column already contains objects whose SRID differs from the new
value and from `0`, the change is rejected with `ERR-31473`. SRID is not
inherited from a geometry value and is not substituted automatically.

### 3.2. SRID checking on write

The check is performed when a value is written to a column and inserted into
an index. The rules are:

| Column SRID | Value SRID | Result |
|---|---|---|
| `0` | any | Value accepted |
| non-`0` | `0` (plain WKT) | Value accepted |
| non-`0` | equal | Value accepted |
| non-`0` | different | `ERR-A104E` |

Thus `0` means “not set” during the check, not “SRID zero”. The check does not
require the SRID to be present in `USER_SRS_`: an arbitrary number can be
stored if it matches the column SRID.

Functions that combine several geometries (`ST_COLLECT`, `ST_MAKELINE`,
`ST_MAKEPOLYGON`) require equal SRIDs; otherwise `ERR-A104F` is raised with
both values.

### 3.3. SRID metadata

| Object | Purpose |
|---|---|
| `SYS_GEOMETRIES_` | Metadata table: user, table, column, dimension and SRID for each geometry column. |
| `SYS_GEOMETRY_COLUMNS_` | Metadata view with schema, table and column names; synonym — `GEOMETRY_COLUMNS`. |
| `USER_SRS_` | Coordinate system reference table; synonym — `SPATIAL_REF_SYS`. Columns: `SRID`, `AUTH_NAME`, `AUTH_SRID`, `SRTEXT`, `PROJ4TEXT`. |

Direct `INSERT`/`UPDATE`/`DELETE` against `USER_SRS_` is prohibited
(`ERR-311BF`). The reference table is changed only through `SYS_SPATIAL`
procedures. Column details are in the
[Data Dictionary](../data-dictionary.md#411-spatial-data).

## 4. Creating and converting geometry

### 4.1. From WKT text

```sql
ST_GEOMFROMTEXT ( wkt [ , srid ] )
GEOMFROMTEXT    ( wkt [ , srid ] )
ST_POINTFROMTEXT   ( wkt [ , srid ] )
POINTFROMTEXT      ( wkt [ , srid ] )
ST_LINEFROMTEXT    ( wkt [ , srid ] )
LINEFROMTEXT       ( wkt [ , srid ] )
ST_POLYFROMTEXT    ( wkt [ , srid ] )
POLYFROMTEXT       ( wkt [ , srid ] )
ST_POLYGONFROMTEXT ( wkt [ , srid ] )
ST_RECTFROMTEXT    ( rectangle_text )
RECTFROMTEXT       ( rectangle_text )
ST_MPOINTFROMTEXT  ( wkt [ , srid ] )
MPOINTFROMTEXT     ( wkt [ , srid ] )
ST_MLINEFROMTEXT   ( wkt [ , srid ] )
MLINEFROMTEXT      ( wkt [ , srid ] )
ST_MPOLYFROMTEXT   ( wkt [ , srid ] )
MPOLYFROMTEXT      ( wkt [ , srid ] )
ST_GEOMCOLLFROMTEXT ( wkt [ , srid ] )
GEOMCOLLFROMTEXT    ( wkt [ , srid ] )
ST_GEOMFROMEWKT     ( ewkt )
GEOMFROMEWKT        ( ewkt )
```

| Parameter | Type | Description |
|---|---|---|
| `wkt` | Character | WKT text of the required form. |
| `srid` | `INTEGER` | Optional SRID. When supplied, the result has the extended type; `NULL` is equivalent to omitting the argument. |
| `ewkt` | Character | WKT text with an `SRID=…;` prefix. |

All functions return `GEOMETRY`. Invalid text raises `ERR-A101A`. The
`ST_*FROMTEXT` functions expect the exact corresponding form: for example,
`ST_POINTFROMTEXT('LINESTRING(...)')` fails with `ERR-A1019`.

`ST_RECTFROMTEXT` accepts only `RECTANGLE(x1 y1, x2 y2)`; the result is a
four-vertex `POLYGON`.

### 4.2. From binary WKB

```sql
ST_GEOMFROMWKB       ( wkb )
ST_GEOMFROMEWKB      ( wkb )
GEOMFROMWKB          ( wkb )
GEOMFROMEWKB         ( wkb )
ST_POINTFROMWKB      ( wkb )
POINTFROMWKB         ( wkb )
ST_LINEFROMWKB       ( wkb )
LINEFROMWKB          ( wkb )
ST_LINESTRINGFROMWKB ( wkb [ , srid ] )
ST_POLYFROMWKB       ( wkb )
POLYFROMWKB          ( wkb )
ST_RECTFROMWKB       ( wkb )
RECTFROMWKB          ( wkb )
ST_MPOINTFROMWKB     ( wkb )
MPOINTFROMWKB        ( wkb )
MLINEFROMWKB         ( wkb )
ST_MPOLYFROMWKB      ( wkb )
MPOLYFROMWKB         ( wkb )
ST_GEOMCOLLFROMWKB   ( wkb )
GEOMCOLLFROMWKB      ( wkb )
```

The `wkb` argument is `BINARY`; the result is `GEOMETRY`. A binary parse error
is `ERR-A1046`. Only `ST_LINESTRINGFROMWKB` supports the extra `srid`
argument; all other functions take exactly one argument. `ST_GEOMFROMEWKB`
parses the extended EWKB format and preserves its SRID.

### 4.3. New constructors

| Function | Arguments | Result | Description |
|---|---|---|---|
| `ST_GEOMETRY` | `VARCHAR` | `GEOMETRY` | Parse WKT with validation; result precision equals `ST_OBJECT_BUFFER_SIZE`. |
| `ST_MAKEPOINT`, `ST_POINT` | `x DOUBLE, y DOUBLE` | `POINT` | Point from coordinates. |
| `ST_MAKELINE` | `g1 GEOMETRY, g2 GEOMETRY` | `LINESTRING` | Line from two objects. Exactly two arguments; differing SRIDs raise `ERR-A104F`. |
| `ST_MAKEPOLYGON` | `ring GEOMETRY` | `POLYGON` | Polygon from a closed line. Exactly one argument. |
| `ST_POLYGON` | `ring GEOMETRY, srid INTEGER` | `POLYGON` | Same, with an SRID. |
| `ST_MAKEENVELOPE` | `minX DOUBLE, minY DOUBLE, maxX DOUBLE, maxY DOUBLE [ , srid INTEGER ]` | `POLYGON` | Rectangle from two diagonal points; 4 or 5 arguments. |
| `ST_COLLECT` | `g1 GEOMETRY, g2 GEOMETRY` | `GEOMETRY` | Combine two objects into `MULTI*` or `GEOMETRYCOLLECTION`. Exactly two arguments; differing SRIDs raise `ERR-A104F`. |

For two objects of the same kind, `ST_COLLECT` returns the corresponding
`MULTI` type (two points → `MULTIPOINT`); for different kinds it returns
`GEOMETRYCOLLECTION`.

### 4.4. Output functions

| Function | Arguments | Result type | Description |
|---|---|---|---|
| `ST_ASTEXT`, `ASTEXT` | `g [ , precision ]` | `VARCHAR` | WKT without SRID. Default precision `256`; valid range `32` to the `VARCHAR` maximum; otherwise `ERR-A1034`. |
| `ST_ASEWKT`, `ASEWKT` | `g` | `VARCHAR` | EWKT with the `SRID=n;` prefix, including `SRID=0;` for regular objects. |
| `ST_ASBINARY`, `ASBINARY` | `g` | `BINARY` | Binary WKB representation. |
| `ST_ASEWKB`, `ASEWKB` | `g` | `BINARY` | Extended binary EWKB representation. |

For an empty object, `ST_ASTEXT` and `ST_ASEWKT` return `EMPTY`.

### 4.5. SRID functions

```sql
ST_SRID   ( g )             -- INTEGER
SRID      ( g )
ST_SETSRID( g , srid )      -- GEOMETRY
SETSRID   ( g , srid )
ST_TRANSFORM( g , to_srid )             -- GEOMETRY
ST_TRANSFORM( g , to_proj4text )        -- GEOMETRY
ST_TRANSFORM( g , from_proj4text , to_srid )
ST_TRANSFORM( g , from_proj4text , to_proj4text )
```

`ST_SRID` returns the SRID of an extended object or `0` for a regular one; for
`NULL` it returns `NULL`. `ST_SETSRID` reassigns the SRID without changing
coordinates; the result always has the extended type, so with SRID `0`
`ST_ASEWKT` outputs `SRID=0;…`.

`ST_TRANSFORM` recalculates coordinates via PROJ.4. PROJ.4 text is taken from
`PROJ4TEXT` in `USER_SRS_`:

- a numeric argument is an SRID looked up in the table (`ERR-A1050` if absent);
- a character argument is a PROJ.4 definition used directly;
- if the `from_` argument is omitted, the source geometry's SRID is used;
- an empty geometry is copied unchanged, including its SRID; the result's SRID
  becomes `0` only when a non-empty extended object with a textual PROJ.4
  definition is transformed;
- if the source and target SRIDs are equal, a copy of the source object is
  returned;
- PROJ.4 initialization and transformation errors are `ERR-A1051` and
  `ERR-A1052`.

`ST_TRANSFORM` is not registered in the verified build because PROJ.4 is not
compiled in; calling it raises `ERR-31129`.

## 5. Properties and element access

| Function | Arguments | Result | Description and applicable form |
|---|---|---|---|
| `ST_DIMENSION`, `DIMENSION` | `g` | `INTEGER` | Dimension: `0` for points, `1` for lines, `2` for polygons; for collections, the maximum dimension of elements; `-1` for `EMPTY`. |
| `ST_GEOMETRYTYPE`, `GEOMETRYTYPE` | `g` | `VARCHAR` | Form name: `POINT`, `LINESTRING`, `POLYGON`, `MULTIPOINT`, `MULTILINESTRING`, `MULTIPOLYGON`, `GEOMETRYCOLLECTION`. |
| `ST_ISEMPTY`, `ISEMPTY` | `g` | `INTEGER` | `1` for an empty object, otherwise `0`. |
| `ST_ISSIMPLE`, `ISSIMPLE` | `g` | `INTEGER` | `1` if the object is simple (no self-intersections). |
| `ST_ISVALID`, `ISVALID` | `g [ , check ]` | `INTEGER` | Full check: `1` for valid, `0` for invalid. With `check = 1`, only the structure size of `POLYGON`/`MULTIPOLYGON`/`GEOMETRYCOLLECTION` is checked and `1` or `-1` is returned. |
| `ST_ISVALIDHEADER`, `ISVALIDHEADER` | `g` | `INTEGER` | Check the validity flag in the header without a full traversal. |
| `ST_ISCOLLECTION` | `g` | `INTEGER` | `1` for `GEOMETRYCOLLECTION`. |
| `ST_BOUNDARY`, `BOUNDARY` | `g` | `GEOMETRY` | Boundary of the object. |
| `ST_ENVELOPE`, `ENVELOPE` | `g` | `GEOMETRY` | MBR as a `POLYGON`. |
| `ST_X`, `COORDX`, `X`, `ST_Y`, `COORDY`, `Y` | `g` | `DOUBLE` | Point coordinate; other forms raise `ERR-A1019`. |
| `ST_STARTPOINT`, `STARTPOINT` | `g` | `GEOMETRY` | First point of a `LINESTRING`. |
| `ST_ENDPOINT`, `ENDPOINT` | `g` | `GEOMETRY` | Last point of a `LINESTRING`. |
| `ST_ISRING`, `ISRING` | `g` | `INTEGER` | `1` if the line is closed and simple. |
| `ST_ISCLOSED`, `ISCLOSED` | `g` | `INTEGER` | `1` if a line or multiline is closed. |
| `ST_NUMPOINTS`, `NUMPOINTS` | `g` | `INTEGER` | Number of points; applicable to all forms. |
| `ST_POINTN`, `POINTN` | `g , n` | `GEOMETRY` | Point number `n` (from `1`) in a `LINESTRING`. |
| `ST_CENTROID`, `CENTROID` | `g` | `GEOMETRY` | Centroid of a `POLYGON` or `MULTIPOLYGON`. |
| `ST_POINTONSURFACE`, `POINTONSURFACE` | `g` | `GEOMETRY` | Point inside a `POLYGON` or `MULTIPOLYGON`. |
| `ST_AREA`, `AREA` | `g` | `DOUBLE` | Area of a `POLYGON` or `MULTIPOLYGON`. |
| `ST_LENGTH`, `GEOMETRYLENGTH` | `g` | `DOUBLE` | Length of a `LINESTRING` or `MULTILINESTRING`. |
| `ST_EXTERIORRING`, `EXTERIORRING` | `g` | `GEOMETRY` | Exterior ring of a `POLYGON`. |
| `ST_NUMINTERIORRING`, `NUMINTERIORRING` | `g` | `INTEGER` | Number of interior rings (`POLYGON`, `MULTIPOLYGON`). |
| `ST_INTERIORRINGN`, `INTERIORRINGN` | `g , n` | `GEOMETRY` | Interior ring number `n` (from `1`) of a `POLYGON`. |
| `ST_NUMGEOMETRIES`, `NUMGEOMETRIES` | `g` | `INTEGER` | Number of elements in `MULTI*` or `GEOMETRYCOLLECTION`. |
| `ST_GEOMETRYN`, `GEOMETRYN` | `g , n` | `GEOMETRY` | Element number `n` (from `1`) of `MULTI*` or a collection. |
| `ST_MINX`, `MINX`, `ST_MAXX`, `MAXX`, `ST_MINY`, `MINY`, `ST_MAXY`, `MAXY` | `g` | `DOUBLE` | Coordinate extremes from the object's MBR. |
| `ST_REVERSE`, `REVERSE` | `g` | `GEOMETRY` | Reverse the order of points; a point is returned unchanged, `EMPTY` raises `ERR-A1019`. |

Element numbers in `ST_POINTN`, `ST_GEOMETRYN` and `ST_INTERIORRINGN` start at
`1`. Calling them for an inapplicable form raises `ERR-A1019`; operating on
invalid geometry raises `ERR-A104D` or `ERR-A1049`.

## 6. Predicates

### 6.1. Topological predicates

```sql
ST_EQUALS     ( g1 , g2 )     EQUALS     ( g1 , g2 )
ST_DISJOINT   ( g1 , g2 )     DISJOINT   ( g1 , g2 )
ST_TOUCHES    ( g1 , g2 )     TOUCHES    ( g1 , g2 )
ST_WITHIN     ( g1 , g2 )     WITHIN     ( g1 , g2 )
ST_OVERLAPS   ( g1 , g2 )     OVERLAPS   ( g1 , g2 )
ST_CROSSES    ( g1 , g2 )     CROSSES    ( g1 , g2 )
ST_INTERSECTS ( g1 , g2 )     INTERSECTS ( g1 , g2 )
ST_CONTAINS   ( g1 , g2 )     CONTAINS   ( g1 , g2 )
ST_RELATE     ( g1 , g2 , pattern )   RELATE ( g1 , g2 , pattern )
```

All return `BOOLEAN`; `g1` and `g2` are `GEOMETRY`. The `ST_RELATE` pattern is
a string of nine characters, each being `*`, `T`, `F`, `0`, `1` or `2`;
otherwise `ERR-A1036` is raised.

```sql
SELECT id FROM places
 WHERE ST_CONTAINS(shape, GEOMETRY'POINT(1 2)');
```

### 6.2. Negations

Versions prefixed with `NOT` are available:

```sql
NOTEQUALS   ( g1 , g2 )    NOTCONTAINS   ( g1 , g2 )
NOTTOUCHES  ( g1 , g2 )    NOTRELATE     ( g1 , g2 , pattern )
NOTWITHIN   ( g1 , g2 )    NOTCROSSES    ( g1 , g2 )
NOTOVERLAPS ( g1 , g2 )
```

They return `BOOLEAN` and are equivalent to the negation of the corresponding
positive predicate. There are no `ST_NOT…` variants.

### 6.3. MBR predicates

```sql
ST_ISMBRINTERSECTS ( g1 , g2 )   ISMBRINTERSECTS ( g1 , g2 )   ISMBBINTERSECTS ( g1 , g2 )
ST_ISMBRCONTAINS   ( g1 , g2 )   ISMBRCONTAINS   ( g1 , g2 )   ISMBBCONTAINS   ( g1 , g2 )
ST_ISMBRWITHIN     ( g1 , g2 )   ISMBRWITHIN     ( g1 , g2 )   ISMBBWITHIN     ( g1 , g2 )
```

These predicates compare only minimum bounding rectangles and return
`BOOLEAN`. In `ST_ISMBRCONTAINS` the first argument is the containing object;
in `ST_ISMBRWITHIN` the first argument is the object being tested for
containment; `ST_ISMBRINTERSECTS` is symmetric. The `ISMBB*` names are retained
for compatibility and are full synonyms of `ISMBR*`. An `RTREE` range is built
by MBR predicates
(`ST_ISMBR*`/`ISMBB*`) and most topological predicates (`ST_CONTAINS`,
`ST_INTERSECTS`, `ST_WITHIN`, `ST_TOUCHES`, `ST_OVERLAPS`, `ST_CROSSES`,
`ST_EQUALS`); `ST_DISJOINT` and `ST_RELATE` do not build a range.

`IS NULL` and `IS NOT NULL` on a geometry column do not use the `RTREE` index:
a full scan is always performed.

## 7. Geometric operations

| Function | Arguments | Result | Description |
|---|---|---|---|
| `ST_DISTANCE`, `DISTANCE` | `g1 , g2` | `DOUBLE` | Shortest distance between objects. |
| `ST_INTERSECTION`, `INTERSECTION` | `g1 , g2` | `GEOMETRY` | Intersection. |
| `ST_DIFFERENCE`, `DIFFERENCE` | `g1 , g2` | `GEOMETRY` | Difference. |
| `ST_UNION`, `UNION` | `g1 , g2` | `GEOMETRY` | Union. |
| `ST_SYMDIFFERENCE`, `SYMDIFFERENCE` | `g1 , g2` | `GEOMETRY` | Symmetric difference. |
| `ST_BUFFER`, `BUFFER` | `g , distance DOUBLE` | `GEOMETRY` | Buffer zone. A negative distance raises `ERR-A1035`. |
| `ST_CONVEXHULL`, `CONVEXHULL` | `g` | `GEOMETRY` | Convex hull. |

Operations on invalid geometry raise `ERR-A104D` or `ERR-A1049`.
`ST_CONVEXHULL` returns a copy of the input for `POINT`, `MULTIPOINT`,
`LINESTRING`, `MULTILINESTRING` and `EMPTY`; a hull is computed only for
`POLYGON` and `MULTIPOLYGON`.

## 8. The RTREE spatial index

### 8.1. Creation

```sql
CREATE INDEX index_name
    ON table_name ( geometry_column )
    [ INDEXTYPE IS RTREE ];
```

The default index type for a `GEOMETRY` column is `RTREE`, so
`INDEXTYPE IS RTREE` may be omitted. The index exists for disk and memory
tables; its internal type is `6`.

```sql
CREATE INDEX places_g_idx ON places(shape);
CREATE INDEX places_wgs_idx ON places(wgs84) INDEXTYPE IS RTREE;
```

### 8.2. Restrictions and errors

| Restriction | Error |
|---|---|
| `RTREE` index cannot be unique | `ERR-3123C` |
| `RTREE` index cannot be composite | `ERR-31237` |
| `RTREE` index cannot be built on a non-geometry column | `ERR-31237` |
| `INDEXTYPE IS BTREE` on a `GEOMETRY` column | `ERR-31237` |
| Unknown index type, e.g. `INDEXTYPE IS TDRTREE` | `ERR-11059` |
| A second `RTREE` index on the same column | `ERR-31051` |
| Non-partitioned index on a partitioned memory (or volatile) table | `ERR-313D0` |

`TDRTREE` is accepted by the statement grammar but is not registered in the
system, so it raises `ERR-11059`.

### 8.3. Use in queries

An `RTREE` index is used for a range search when the condition contains one of
the MBR predicates `ST_ISMBRCONTAINS`, `ST_ISMBRINTERSECTS`, `ST_ISMBRWITHIN`
(or their `ISMBB*` synonyms), or one of the topological predicates
`ST_CONTAINS`, `ST_INTERSECTS`, `ST_WITHIN`, `ST_TOUCHES`, `ST_OVERLAPS`,
`ST_CROSSES`, `ST_EQUALS`. `ST_DISJOINT` and `ST_RELATE` do not build a range.
The plan contains a line like:

```text
SCAN ( TABLE: SYS.PLACES, INDEX: SYS.PLACES_G_IDX, RANGE SCAN, ACCESS: ??, COST: 0.02 )
```

Predicates that do not build a range remain a filter. Conditions combined with
`OR` are merged into a single range search.

### 8.4. Privileges

Index creation follows the general DDL rules: the creator must own the table
or hold `CREATE ANY INDEX` / the `INDEX` privilege on the table. There is no
separate privilege for spatial indexes.

### 8.5. Metadata and monitoring

| Object | Information |
|---|---|
| `SYS_INDICES_` | `INDEX_TYPE = 6` for an `RTREE`, `IS_UNIQUE = F`, `COLUMN_CNT = 1`. |
| `V$DISK_RTREE_HEADER` | Disk R-tree header: identifiers, state, extents. |
| `V$MEM_RTREE_HEADER` | Memory R-tree header. |
| `V$MEM_RTREE_NODEPOOL` | Node pool of memory R-trees. |
| `D$DISK_INDEX_RTREE_*`, `D$MEM_INDEX_RTREE_*`, `D$VOL_INDEX_RTREE_*` | Internal dump tables of R-tree structure. |

## 9. Parameters and hints

| Parameter | Range | Default | Purpose |
|---|---|---|---|
| `ST_OBJECT_BUFFER_SIZE` | `32000…104857600` | `32000` | Buffer size for geometry function results. Set in `altibase.properties`, `ALTER SYSTEM` and `ALTER SESSION`. |
| `ST_ALLOW_INVALID_OBJECT` | `0…2` | `0` | `0` — validate objects; `1` and `2` — allow invalid objects. |
| `ST_GEOMETRY_VALIDATION_ENABLE` | `0…1` | `1` | Enable validation of written geometry. |
| `ST_USE_CLIPPER_LIBRARY` | `0…1` | `0` | `0` — GPC library, `1` — built-in clipper. |
| `ST_CLIP_TOLERANCE` | `0…8` | `3` | Clipping precision (`1e-4` to `1e-12`, default `1e-7`). |

The buffer size can be overridden for one statement with a hint:

```sql
SELECT /*+ ST_OBJECT_BUFFER_SIZE(100000) */
       ST_ASTEXT(shape)
  FROM places;
```

Both hint names are accepted: `ST_OBJECT_BUFFER_SIZE(n)` and
`ALTI_ST_OBJECT_BUFFER_SIZE(n)`. If the buffer is too small during execution
of a geometry function, `ERR-A1039` is raised.

`ST_ALLOW_INVALID_OBJECT` and `ST_GEOMETRY_VALIDATION_ENABLE` control the same
internal validation flag; the last assigned value takes precedence. Both
parameters are writable, so changes take effect without a server restart.

## 10. The SYS_SPATIAL package

The `SYS_SPATIAL` package and its public synonym are created by a separate
installation script, `packages/sys_spatial.sql`; they are not installed in the
verified build, so calls fail with `ERR-313C3`. Install the package before
running the examples in this section and section 12.4.

```sql
CREATE OR REPLACE PACKAGE SYS_SPATIAL IS
    PROCEDURE ADD_SPATIAL_REF_SYS (
        SRID      IN INTEGER,
        AUTH_NAME IN VARCHAR(256),
        AUTH_SRID IN INTEGER,
        SRTEXT    IN VARCHAR(2048),
        PROJ4TEXT IN VARCHAR(2048) );

    PROCEDURE DELETE_SPATIAL_REF_SYS (
        SRID      IN INTEGER,
        AUTH_NAME IN VARCHAR(256) );
END SYS_SPATIAL;
```

| Procedure | Action |
|---|---|
| `ADD_SPATIAL_REF_SYS` | Add a row to `USER_SRS_`. `SRID` and `AUTH_SRID` must be unique; duplicates raise `ERR-11058`. |
| `DELETE_SPATIAL_REF_SYS` | Delete a row by the `(SRID, AUTH_NAME)` pair. If no row exists, `ERR-3147A` is raised. |

Both procedures work with metadata: a `COMMIT` is required after the call.

```sql
EXECUTE SYS_SPATIAL.ADD_SPATIAL_REF_SYS(
    4326, 'EPSG', 4326,
    'GEOGCS["WGS 84"]',
    '+proj=longlat +datum=WGS84 +no_defs' );
COMMIT;

SELECT SRID, AUTH_NAME, AUTH_SRID FROM SYSTEM_.USER_SRS_;
```

Calling the package procedures requires `EXECUTE ANY PROCEDURE`; without it
`ERR-311B1` is raised. Direct DML against `USER_SRS_` is prohibited
(`ERR-311BF`).

The procedures are wrappers over the internal functions `ADD_USER_SRS` and
`DELETE_USER_SRS`. In the verified build, calling those internal functions
directly as a scalar function in `SELECT` caused the server to terminate
abnormally; use `SYS_SPATIAL` only.

## 11. Errors

### 11.1. Spatial errors

| Code | Name | Cause |
|---|---|---|
| `ERR-A100D` | `stERR_ABORT_INVALID_LENGTH` | Invalid `GEOMETRY` precision or data length. |
| `ERR-A1010` | `stERR_ABORT_VALUE_OVERFLOW` | SRID outside the `INTEGER` range. |
| `ERR-A1018` | `stERR_ABORT_NOT_SUPPORTED_OBJECT_TYPE` | Unsupported object type. |
| `ERR-A1019` | `stERR_ABORT_OBJECT_TYPE_NOT_APPLICABLE` | Form not applicable to the function. |
| `ERR-A101A` | `stERR_ABORT_INVALID_WKT` | WKT parse error. |
| `ERR-A1034` | `stERR_ABORT_INVALID_FUNCTION_PRECISION` | Invalid `ST_ASTEXT` precision. |
| `ERR-A1035` | `stERR_ABORT_INVALID_BUFFER_DISTANCE` | Negative distance in `ST_BUFFER`. |
| `ERR-A1036` | `stERR_ABORT_INVALID_RELATE_PATTERN` | Invalid `ST_RELATE` pattern. |
| `ERR-A1039` | `stERR_ABORT_OBJECT_BUFFER_OVERFLOW` | `ST_OBJECT_BUFFER_SIZE` too small. |
| `ERR-A1046` | `stERR_ABORT_INVALID_WKB` | WKB parse error. |
| `ERR-A104D` | `stERR_ABORT_INVALID_GEOMETRY` | Operation on invalid geometry. |
| `ERR-A104E` | `stERR_ABORT_INVALID_SRID` | Value SRID does not match the column SRID. |
| `ERR-A104F` | `stERR_ABORT_MIXED_SRID` | Different SRIDs in `ST_COLLECT`, `ST_MAKELINE`, `ST_MAKEPOLYGON`. |
| `ERR-A1050` | `stERR_ABORT_UNKNOWN_SRID` | No row in `USER_SRS_`. |
| `ERR-A1051` | `stERR_ABORT_PROJ4_INIT_FAILED` | PROJ.4 initialization error. |
| `ERR-A1052` | `stERR_ABORT_PROJ4_TRANSFORM_FAILED` | PROJ.4 transformation error. |

The full list of messages is in [Error Codes](../error-codes.md).

### 11.2. DDL and call errors

| Code | Situation |
|---|---|
| `ERR-11058` | Duplicate `SRID` or `AUTH_SRID` in `USER_SRS_`. |
| `ERR-11059` | Unknown index type name. |
| `ERR-31051` | Second `RTREE` index on the same column. |
| `ERR-311ED` | `PRIMARY KEY` or `UNIQUE` on a `GEOMETRY` column. |
| `ERR-31237` | Index cannot be created for this data type. |
| `ERR-3123C` | Unique or composite index on geometry. |
| `ERR-313D0` | Non-partitioned index on a partitioned memory (or volatile) table. |
| `ERR-31473` | SRID change conflicts with already stored values. |
| `ERR-31474` | `SRID` attribute on a non-geometry column. |
| `ERR-3147A` | `DELETE_SPATIAL_REF_SYS`: no matching row. |
| `ERR-311B1` | No privilege to execute the package procedure. |
| `ERR-311BF` | Direct DML against a metadata table. |
| `ERR-31129` | Function not registered in the build (`ST_TRANSFORM`). |
| `ERR-31193` | `BOOLEAN` predicate in the `SELECT` list. |

## 12. Examples

### 12.1. Table, index and query

```sql
CREATE TABLE places (
    id    INTEGER,
    name  VARCHAR(100),
    shape GEOMETRY SRID 4326
);

CREATE INDEX places_shape_idx ON places(shape) INDEXTYPE IS RTREE;

INSERT INTO places VALUES
  (1, 'Point A', GEOMETRY'SRID=4326;POINT(37.6 55.7)');

SELECT id, name, ST_ASTEXT(shape)
  FROM places
 WHERE ST_ISMBRINTERSECTS(
           shape,
           GEOMETRY'SRID=4326;POLYGON((37 55,37 56,38 56,38 55,37 55))' );
```

### 12.2. Building geometry

```sql
SELECT ST_ASTEXT(ST_MAKEPOINT(1, 2)) FROM DUAL;
-- POINT(1 2)

SELECT ST_ASTEXT(ST_MAKEENVELOPE(0, 0, 2, 3)) FROM DUAL;
-- POLYGON((0 0, 2 0, 2 3, 0 3, 0 0))

SELECT ST_ASEWKT(ST_SETSRID(GEOMETRY'POINT(1 2)', 4326)) FROM DUAL;
-- SRID=4326;POINT(1 2)

SELECT ST_ASTEXT(ST_COLLECT(GEOMETRY'POINT(1 2)', GEOMETRY'POINT(3 4)')) FROM DUAL;
-- MULTIPOINT(1 2, 3 4)
```

### 12.3. Validity check

```sql
SELECT ST_ISVALID(GEOMETRY'POLYGON((0 0,2 2,0 2,2 0,0 0))') FROM DUAL;
-- 0

SELECT ST_AREA(GEOMETRY'POLYGON((0 0,2 2,0 2,2 0,0 0))') FROM DUAL;
-- ERR-A104D
```

### 12.4. Coordinate system reference

```sql
EXECUTE SYS_SPATIAL.ADD_SPATIAL_REF_SYS(
    3857, 'EPSG', 3857,
    'PROJCS["WGS 84 / Pseudo-Mercator"]',
    '+proj=merc +a=6378137 +b=6378137 +lat_ts=0 +lon_0=0 '
    '+x_0=0 +y_0=0 +datum=WGS84 +units=m +no_defs' );
COMMIT;

SELECT SRID, AUTH_NAME, AUTH_SRID
  FROM SPATIAL_REF_SYS
 ORDER BY SRID;
```

## 13. Limitations and special cases

1. Only two-dimensional geometry is supported; Z coordinates and 3D WKT
   types are not parsed.
2. `POINT`, `LINESTRING`, etc. in a column declaration are synonyms of
   `GEOMETRY`, not separate types that validate the value's form.
3. `ST_ASEWKT` adds the `SRID=0;` prefix even for objects without an SRID.
4. `ST_TRANSFORM` is absent from the verified build; with PROJ.4 available it
   has the four forms listed above.
5. Calling `ADD_USER_SRS` / `DELETE_USER_SRS` directly from `SELECT` caused the
   server to terminate abnormally; use the `SYS_SPATIAL` package.
6. Invalid geometry (for example, a self-crossing ring) can be created by a
   literal and stored in a table; `ST_ISVALID` returns `0` and geometric
   operations raise `ERR-A104D`.
7. `IS NULL` and `IS NOT NULL` on a geometry column always cause a full scan,
   even when an `RTREE` index exists.
8. Spatial predicates return `BOOLEAN`, so such expressions cannot appear in
   a `SELECT` list; use `WHERE`.
9. `USER_SRS_` can be changed only through `SYS_SPATIAL`; changes require
   `COMMIT` and are lost on transaction rollback.
10. Spatial names (`AREA`, `POINT`, `GEOMETRY`, `SRID`, `ASTEXT`, etc.) are not
    reserved and can be used as table or column names; the exceptions are the
    general SQL keywords `UNION` and `WITHIN`.
11. `GEOMETRY` is allowed as a PSM parameter and local variable type; a
    geometry column value cannot be used in a trigger.
12. `ADDGEOMETRYCOLUMNS` and `DROPGEOMETRYCOLUMNS` do not exist in DBVM:
    records about geometry columns are maintained automatically.
13. `NULL` and `EMPTY` are counted through an `RTREE`: `COUNT(*)` with the
    `index` hint matches a full scan; MBR predicates do not select them.

[Back to section](README.md) · [Home](../../README.md)
