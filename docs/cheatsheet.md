<!-- SPDX-License-Identifier: LGPL-3.0-only -->
<!-- SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev> -->

# genotf cheatsheet

Every export of `@mplx/genotf`. Guides are listed in
[the introduction](index.md).

```jennifer
import "@mplx/genotf/" as genotf;
import "@mplx/genotf/genotyper.j" as genotyper;
import "@mplx/genotf/genescan.j" as genescan;
import "@mplx/genotf/genemapper.j" as genemapper;
import "@mplx/genotf/macalias.j" as macalias;
```

Every failure is `Error{kind: "genotf"}`, except what the dependencies throw
for broken input: `@deckyard/abif` (kind `"abif"`) under `genescan`,
`@mplx/javaser` (kind `"javaser"` or `"limit"`) under `genemapper`.

## Telling formats apart (`genotf`)

| Function | Returns | Does |
|---|---|---|
| `genotf.formatOf(data)` | `string` | `"genotyper"`, `"genemapper"`, `"abif"`, `"java-serialization"`, or `""`, from the first bytes |

## Genotyper documents (`genotyper`)

| Constant | Value | Meaning |
|---|---|---|
| `genotyper.MAGIC` | `"0000001000020008"` | the first 8 bytes of every document, as hex |

| Function | Returns | Does |
|---|---|---|
| `genotyper.isDocument(data)` | `bool` | whether the bytes start like a Genotyper document |
| `genotyper.read(data)` | `genotyper.Document` | decode a document: categories, lanes with peaks, labels and calls, the results table |
| `genotyper.open(path)` | `genotyper.Document` | `read` of a file |

### `genotyper.Document`

| Field | Meaning |
|---|---|
| `byteOrder as string` | `"be"`, or `"le"` when class numbers are little-endian (some Windows-saved files) |
| `records as int` | the number of records |
| `categories as list of Category` | the categories |
| `lanes as list of Lane` | the dye lanes |
| `table as list of list of string` | the results table as displayed, header row first; empty when none |
| `issues as list of string` | what could not be read; empty for a clean document |

### `genotyper.Category`

| Field | Meaning |
|---|---|
| `name as string` | its name |
| `fromBp as float` | the size range's start, bp |
| `toBp as float` | the size range's end, bp |
| `dyeMask as int` | bit `1 << dye` per dye it covers |
| `colour as string` | display colour, `#rrrrggggbbbb` |

### `genotyper.Lane`

| Field | Meaning |
|---|---|
| `index as int` | position in the document, from 1 |
| `number as int` | lane or capillary number on the run |
| `dye as int` | the dye, from 1 (blue) |
| `name as string` | the lane's name |
| `info as string` | a second text, often empty |
| `sourceFile as string` | the sample or results file it came from |
| `sourcePath as string` | that file's full classic Mac path, `""` when unknown |
| `sourceType as string` | that file's type code (`FSAm`, `RSLT`) |
| `peaks as list of Peak` | its peak table |
| `labels as list of Label` | its labels |
| `calls as list of Call` | its labelled peaks |

### `genotyper.Peak`

| Field | Meaning |
|---|---|
| `row as int` | row, from 0 |
| `scan as int` | apex scan |
| `startScan as int` | first scan |
| `endScan as int` | last scan |
| `height as int` | height, RFU |
| `area as int` | area |
| `sizeBp as float` | size, bp |

### `genotyper.Label`

| Field | Meaning |
|---|---|
| `scan as int` | the scan the label names |
| `peakRow as int` | its peak's row |
| `sizeBp as float` | its peak's size, bp |
| `kind as string` | `"category"`, `"size"`, `"height"`, or a number |
| `text as string` | the label as displayed |

### `genotyper.Call`

| Field | Meaning |
|---|---|
| `peakRow as int` | its peak's row |
| `sizeBp as float` | size, bp |
| `height as int` | height, RFU |
| `area as int` | area |
| `scan as int` | apex scan |
| `categories as list of string` | categories of the lane's dye holding its size |
| `labels as list of string` | its labels' texts |

## GeneScan documents (`genescan`)

| Function | Returns | Does |
|---|---|---|
| `genescan.kindOf(data)` | `string` | `"sample-sheet"`, `"injection-list"`, `"project"`, `"sample"` or `""` for an ABIF file |
| `genescan.readSheet(data)` | `genescan.Sheet` | a sample sheet, or the sheet inside an injection list, row by row |
| `genescan.readInjectionList(data)` | `genescan.InjectionList` | an injection list: its sheet, sample names and comments |
| `genescan.readProject(data)` | `genescan.Project` | a GeneScan project's sample files |

### `genescan.Sheet`

| Field | Meaning |
|---|---|
| `name as string` | the sheet's name text |
| `codes as list of string` | each column's four-character code (`SmIn`, `SSNM`, ...) |
| `rows as list of list of string` | the cells, row by row |

### `genescan.InjectionList`

| Field | Meaning |
|---|---|
| `sheet as Sheet` | its sample sheet |
| `samples as list of string` | the sample names (`SMPL`) |
| `comments as list of string` | the comments (`CMNT`) |

### `genescan.SampleFile`

| Field | Meaning |
|---|---|
| `fileName as string` | its name |
| `path as string` | its full classic Mac path, `""` when unknown |
| `fileType as string` | its type code |
| `creator as string` | its creator code |

### `genescan.Project`

| Field | Meaning |
|---|---|
| `samples as list of SampleFile` | its sample files |

## GeneMapper projects (`genemapper`)

| Function | Returns | Does |
|---|---|---|
| `genemapper.isProject(data)` | `bool` | a `GeneMapper` header and a Java serialization stream at byte 64 |
| `genemapper.read(data)` | `genemapper.Project` | decode a project: samples, markers, calls, history, dropped peaks |
| `genemapper.open(path)` | `genemapper.Project` | `read` of a file |

### `genemapper.Project`

| Field | Meaning |
|---|---|
| `header as string` | the header text (`GeneMapper4.000`) |
| `name as string` | the project's name |
| `samples as list of Sample` | its samples |

### `genemapper.Sample`

| Field | Meaning |
|---|---|
| `file as string` | its sample file's name |
| `name as string` | its name |
| `panel as string` | its panel |
| `markers as list of Marker` | its markers |

### `genemapper.Marker`

| Field | Meaning |
|---|---|
| `name as string` | the marker |
| `calls as list of Allele` | the calls in force |
| `history as list of Allele` | the edit history (original calls and their deletion records) |
| `dropped as list of Allele` | peaks the caller dropped |

### `genemapper.Allele`

| Field | Meaning |
|---|---|
| `name as string` | the allele |
| `sizeBp as float` | size, bp |
| `height as int` | its peak's height, RFU; -1 without a peak |
| `quality as float` | the stored quality value |
| `origin as string` | `"HEURISTIC_ENGINE"`, `"USER"` |
| `operation as string` | the algorithm or `"Delete Operation"`; `""` if none |
| `status as string` | `"Created"`, `"Deleted"`, `"Edited"` or `""` |

## Mac alias records (`macalias`)

| Constant | Value | Meaning |
|---|---|---|
| `macalias.FIXED_SIZE` | `150` | bytes of an alias record before its extras |

| Function | Returns | Does |
|---|---|---|
| `macalias.isAlias(data, at)` | `bool` | whether an alias record (version 2, either byte order) starts at `at` |
| `macalias.read(data, at)` | `macalias.Alias` | decode the alias record at `at` |
| `macalias.findPath(data, from, stop)` | `string` | the full-path extra in bytes the fixed layout does not fit, `""` if none |

### `macalias.Alias`

| Field | Meaning |
|---|---|
| `size as int` | the record's size |
| `kind as int` | 0 file, 1 folder |
| `volume as string` | the volume's name |
| `fileName as string` | the target's name, leading control characters removed |
| `fileType as string` | the target's type code |
| `creator as string` | the target's creator code |
| `folder as string` | the parent folder's name, `""` without it |
| `path as string` | the full path, `""` without it |
| `byteOrder as string` | `"be"` or `"le"` (fixed fields of a Windows port) |
