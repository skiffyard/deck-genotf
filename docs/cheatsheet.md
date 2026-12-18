<!-- SPDX-License-Identifier: LGPL-3.0-only -->
<!-- SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev> -->

# genotf cheatsheet

Every export of `@skiffyard/genotf`. Guides are listed in
[the introduction](index.md).

```jennifer
import "@skiffyard/genotf/" as genotf;
import "@skiffyard/genotf/genotyper.j" as genotyper;
import "@skiffyard/genotf/genescan.j" as genescan;
import "@skiffyard/genotf/genemapper.j" as genemapper;
import "@skiffyard/genotf/gmtable.j" as gmtable;
import "@skiffyard/genotf/osiris.j" as osiris;
import "@skiffyard/genotf/macalias.j" as macalias;
```

Every failure is `Error{kind: "genotf"}`, except what the dependencies throw
for broken input: `@deckyard/abif` (kind `"abif"` or `"limit"`) under `genescan`,
`@skiffyard/javaser` (kind `"javaser"` or `"limit"`) under `genemapper`, and
`xml`'s `"limit"` under `osiris`.

## Telling formats apart (`genotf`)

| Function | Returns | Does |
|---|---|---|
| `genotf.formatOf(data)` | `string` | `"genotyper"`, `"genemapper"`, `"abif"`, `"java-serialization"`, or `""`, from the first bytes |

### `genotf.Typing`

What `gmtable.typings` and `osiris.typings` return: one sample's alleles
per locus, the shape of `@deckyard/forensicgenetics`' `Mixture.loci`.

| Field | Meaning |
|---|---|
| `sample as string` | the sample's name |
| `file as string` | its sample file, `""` when the source names none |
| `loci as map of string to list of string` | locus -> allele names, first-seen order, no repeats; loci without alleles left out |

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

## GeneMapper and Peak Scanner tables (`gmtable`)

| Function | Returns | Does |
|---|---|---|
| `gmtable.read(data)` | `gmtable.Table` | parse an exported tab-delimited table: header and cells |
| `gmtable.open(path)` | `gmtable.Table` | `read` of a file |
| `gmtable.cell(t, row, name)` | `string` | the cell of row `row` (from 0) under the column named `name` |
| `gmtable.genotypes(t)` | `list of gmtable.Genotype` | the rows of a Genotypes table, numbered columns collapsed into peaks |
| `gmtable.sizing(t)` | `list of gmtable.SizedPeak` | the rows of a Sizing table, GeneMapper's or Peak Scanner's |
| `gmtable.typings(rows)` | `list of genotf.Typing` | alleles per marker for each sample file; empty and off-ladder alleles left out |

### `gmtable.Table`

| Field | Meaning |
|---|---|
| `kind as string` | `"genotypes"`, `"sizing"` or `""` |
| `columns as list of string` | the header names; a trailing empty one dropped |
| `rows as list of list of string` | the cells, unquoted |

### `gmtable.Peak`

| Field | Meaning |
|---|---|
| `allele as string` | `Allele n`: `"15"`, `"OL"`, `"?"`, or `""` |
| `sizeBp as float` | `Size n`, bp; -1.0 if empty |
| `height as int` | `Height n`, RFU; -1 if empty |
| `area as float` | `Peak Area n` or `Area n`; -1.0 if empty |
| `dataPoint as int` | `Data Point n`; -1 if empty |
| `offLadder as bool` | the allele is `OL` or `?` |

### `gmtable.Genotype`

| Field | Meaning |
|---|---|
| `sampleFile as string` | `Sample File` |
| `sampleName as string` | `Sample Name` |
| `panel as string` | `Panel` |
| `marker as string` | `Marker` |
| `dye as string` | `Dye` |
| `peaks as list of Peak` | one per number with a non-empty cell |
| `fields as map of string to string` | every other column, by name |

### `gmtable.SizedPeak`

| Field | Meaning |
|---|---|
| `dye as string` | from `Dye/Sample Peak` |
| `peak as int` | from `Dye/Sample Peak` |
| `sizeStandard as bool` | `Dye/Sample Peak` ends in `*`: a size-standard peak |
| `sampleFile as string` | `Sample File Name` |
| `sampleName as string` | `Sample Name` |
| `marker as string` | `Marker` |
| `allele as string` | `Allele` |
| `sizeBp as float` | `Size`, bp; -1.0 if empty |
| `height as int` | `Height`, RFU; -1 if empty |
| `area as float` | `Area` or `Area in Point`; -1.0 if empty |
| `dataPoint as int` | `Data Point`; -1 if empty |
| `offLadder as bool` | the allele is `OL` or `?` |
| `fields as map of string to string` | every other column, by name |

## OSIRIS reports (`osiris`)

| Function | Returns | Does |
|---|---|---|
| `osiris.isReport(data)` | `bool` | an `OsirisAnalysisReport` root element in the first 1024 bytes |
| `osiris.read(data)` | `osiris.Report` | decode an `.oar` or `.oer` report |
| `osiris.open(path)` | `osiris.Report` | `read` of a file |
| `osiris.texts(r, numbers)` | `list of string` | the texts of notices |
| `osiris.typings(r)` | `list of genotf.Typing` | alleles per locus for each sample that is no ladder; disabled and off-ladder calls left out |

### `osiris.Report`

| Field | Meaning |
|---|---|
| `version as string` | `"2.16 for Linux"` |
| `fullVersion as string` | `"OSIRIS 2.16 for Linux"`, `""` if absent |
| `fileName as string` | the report's path when written |
| `creationTime as int` | seconds since 1970, UTC |
| `kit as string` | the marker set |
| `ils as string` | the internal lane standard, `""` if absent |
| `ilsChannel as int` | the ILS's channel |
| `dyes as list of Dye` | the kit's channels and loci |
| `samples as list of Sample` | the samples |
| `notices as list of int` | notices about the folder |
| `messages as map of int to Message` | every notice's message, by number |

### `osiris.Dye`

| Field | Meaning |
|---|---|
| `number as int` | the channel, from 1 |
| `dye as string` | the dye's name, `""` if absent |
| `loci as list of string` | its loci |

### `osiris.Sample`

| Field | Meaning |
|---|---|
| `name as string` | the sample file's name, no path or extension |
| `sampleName as string` | the sample name, `""` if absent |
| `type as string` | `"Sample"`, `"Ladder"`, `"+Control"`, `"-Control"`, `"Unknown"` |
| `runStart as string` | the run's start, `""` if absent |
| `positiveControl as string` | the positive control's name, else `""` |
| `notices as list of int` | sample notices |
| `ilsNotices as list of int` | ILS notices |
| `channels as list of Channel` | channels with notices or artifacts |
| `loci as list of Locus` | its loci |
| `notes as string` | sample notes, `""` for none |

### `osiris.Channel`

| Field | Meaning |
|---|---|
| `number as int` | the channel, from 1 |
| `notices as list of int` | channel notices |
| `artifacts as list of Artifact` | flagged peaks |

### `osiris.Locus`

| Field | Meaning |
|---|---|
| `name as string` | the locus |
| `notices as list of int` | locus notices |
| `alleles as list of Allele` | the calls in force |
| `edited as list of Allele` | calls edits replaced (`OldAllele`) |
| `notes as string` | locus notes, `""` for none |

### `osiris.Allele`

| Field | Meaning |
|---|---|
| `id as int` | the peak's id |
| `name as string` | the allele |
| `sizeBp as float` | size, bp |
| `meanBp as float` | size from the mean ladder; -1.0 if absent |
| `height as int` | RFU, rounded |
| `area as float` | peak area; -1.0 if absent |
| `time as float` | seconds; -1.0 if absent |
| `fit as float` | curve fit; -1.0 if absent |
| `offLadder as string` | `"true"`, `"false"`, `"accepted"`, or `""` |
| `count as int` | 2 for a homozygote's single peak, else 1 |
| `disabled as bool` | disabled by a user |
| `interLocus as string` | the adjacent locus of a call between two, else `""` |
| `notices as list of int` | the call's notices |

### `osiris.Artifact`

| Field | Meaning |
|---|---|
| `id as int` | the peak's id |
| `level as int` | highest notice priority, 1 most severe |
| `height as int` | RFU, rounded |
| `meanBp as float` | size, bp |
| `area as float` | peak area; -1.0 if absent |
| `time as float` | seconds |
| `fit as float` | curve fit; -1.0 if absent |
| `label as string` | its notices' texts, one per line |
| `disabled as bool` | disabled by a user |
| `notices as list of int` | its notices |
| `calls as list of ArtifactCall` | the allele it is or resembles |

### `osiris.ArtifactCall`

| Field | Meaning |
|---|---|
| `name as string` | the allele name |
| `offLadder as string` | `"true"`, `"false"`, `"accepted"`, or `""` |
| `sizeBp as float` | size, bp |
| `locus as string` | the locus |
| `location as int` | 0 inside it, -1 left, 1 right |

### `osiris.Message`

| Field | Meaning |
|---|---|
| `number as int` | its number |
| `text as string` | its text |
| `name as string` | message-book name (`smStutter`), `""` if absent |
| `hidden as bool` | hidden by OSIRIS |
| `enabled as bool` | in force |
| `critical as bool` | critical |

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
