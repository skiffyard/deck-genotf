# Design

## Scope

Reading the analysis files of the Applied Biosystems™ fragment-analysis
software family (Genotyper™ documents; GeneScan™ projects, sample sheets
and injection lists; GeneMapper™ projects and the tables GeneMapper and
Peak Scanner™ export) and the reports of NCBI's OSIRIS into plain values.
One deck for the family, one module per format, so a program that reads
one format uses one namespace. The sample files themselves are ABIF, a
published format with its own deck (`@deckyard/abif`). No writing.

## Decisions

- **One deck, modules shape.** The formats share helpers (Mac aliases,
  Mac OS Roman text) and change for the same reason: a new file shows
  something new. Separate modules keep their APIs apart.
- **Read everything at once.** `genotyper.read` returns the whole document
  as plain structs. Walking it needs no calls into the module, so the
  document is not passed back across the module boundary.
- **Records found, then interpreted.** The record tree is walked once
  (finding records by tag, class number, length and class name, and
  stepping over lane fields and peak tables, which can look like records);
  object numbers are kept for back-references. The classes the deck reads
  are then decoded by their layout.
- **Damage is local.** A lane whose fields do not fit, or a label naming a
  missing peak, goes to `Document.issues`; the rest is read. A lane whose
  new source is not a record where it is announced keeps empty source fields
  and gets an issue; no other record stands in for it. A file that is
  not a Genotyper document fails.
- **Calls group labels by peak row**, not by scan (offset in lanes of
  GeneScan results files), and get the categories of the lane's dye.
- **Text is Mac OS Roman**, decoded with the `encoding` library's
  `"macintosh"` codec (Jennifer 0.28.0); the deck carries no table.
  Exported tables are UTF-8, or Windows-1252 when not valid UTF-8 (what
  GeneMapper on Windows writes); OSIRIS reports are UTF-8.
- **Exported tables by column name.** Columns depend on the table
  settings and the version, so `gmtable` finds every column by its header
  name; numbered columns become one peak per number, unknown columns stay
  text in `fields`. Off-ladder (`OL`) and no-bin (`?`) alleles are kept
  and flagged, not dropped; empty numbers are -1.
- **OSIRIS through the core `xml` library.** The report is the schema
  `OsirisAnalysisReport-2.0.xsd`; notices are message numbers, checked
  against the report's messages.
- **Profiles without the dependency.** `typings` returns `genotf.Typing`,
  plain locus -> alleles maps in `@deckyard/forensicgenetics`' mixture
  shape; the conversion is documented, so the deck does not depend on it.
- **Aliases by Apple's layout**, with a fallback for records the layout
  does not fit (Windows ports): the full path found by its extra.

## Errors

`Error{kind: "genotf"}` for bytes that are not the format asked for and for
alias records that are not there, and for a record whose data runs past its
end or holds a NaN or infinite number. Problems inside a Genotyper document
that leave the records intact are data (`Document.issues`), not errors. A
table or report that breaks its layout (a ragged row, a number that is
none, a missing required element, a notice without its message) fails
whole with the same kind; `xml`'s `"limit"` passes through. A sample sheet of
too many cells, and GeneMapper samples that share too many objects, throw
`"limit"`.

## Security and limits

The reader only reads: lengths are checked against the record and file they
sit in before use, and walking stops at a record's end. Records nest a few
levels deep; the walk recurses per level, not per record.

Counts in a file are not trusted to size the work:

- A sample sheet has at most as many rows as its fullest column has cells and
  at most 1,000,000 cells (a real one has a few thousand): an empty column
  costs 28 bytes, and columns can share their data.
- `gmtable` visits the numbered columns that exist, not every number up to
  the highest.
- A Genotyper source record is read once, however many lanes refer to it.
- GeneMapper samples share panel, project and settings objects. One pass over
  the object graph finds the objects that lead to a `MarkerResult`; each
  sample's walk enters only those, 2,000,000 for all samples together. A
  result that two samples reach belongs to both.

## Testing and validation

GeneScan documents are built as ABIF bytes in the tests, with the real
documents' irregularities. The GeneMapper test project is written by the
JDK from Externalizable stand-in classes named as GeneMapper's
(`testdata/gen/GmFixture.java`, invented values, embedded by
`testdata/gen/embed.j`).

The Genotyper overlays build documents from bytes: categories in two dyes, lanes with
new and back-referenced sources, labels before a later back-reference (they
take no object number), a peak row that looks like a record header, Mac OS
Roman names, a name led by a line feed, little-endian class numbers, a
damaged lane, a results table. No vendor or user files are in the
repository. With `GENOTF_SAMPLES` naming a folder of the Genotyper 3.7
tutorial documents, a further test checks them.

The `gmtable` overlay builds tables with the column layouts of real
exports (GeneMapper ID-X with trailing tabs, columns in another order,
a reduced table, sizing tables of GeneMapper and Peak Scanner with
size-standard marks) and reads three GeneMapper 4 Genotypes tables of
anemonefish microsatellites in `testdata/gmtable` (MIT, see its README).
The `osiris` overlay reads reports laid out as OSIRIS 2.16's writer code
lays them out, with invented values; no OSIRIS report is published with
its sources.

Checked outside the suite: the 7 Genotyper tutorial documents and the
GeneMapper ID-X example project, and real documents of each kind, whose
results agree with what other readers and the documents' own tables show.

## Known limitations and open questions

- Macro step parameters, the statistics record and the trailer are not
  decoded; several fixed fields are unknown.
- `genescan` needs `@deckyard/abif` 0.3.0 (lenient parsing) and
  `genemapper` needs `@skiffyard/javaser`; `tools/vendor-deps.sh` fetches
  both in CI.
- GeneScan projects: only the sample files are read; panels, analysis
  parameters and the size standard are user-defined structures not
  decoded.
- GeneMapper: only the fields listed in the module are read; positions in
  custom data are those of GeneMapper ID-X projects with the headers
  `GeneMapper1.200` and `4.000`, and could move in other versions.

- `gmtable`: Peak Scanner Cloud's column names (`Dye, Sample Peak`,
  `Area (Data Point)`) are taken from a third-party importer, not from
  files. Quality flag values are not interpreted.
- `osiris`: checked against OSIRIS's schema and source, not against
  report files; lab settings, QC values, reviews and acceptances are not
  read.

## Dependencies on decks

`@deckyard/abif` `^0.3.0` (the lenient parse) for `genescan`;
`@skiffyard/javaser` `>=0.2.0` for `genemapper`, which reads the
`javaser.Stream` tables directly instead of calling accessors per node.

## Dependencies on the interpreter

`>=0.29.0`: `encoding`'s `"macintosh"` codec (0.28.0). Pure computation;
no capabilities.
