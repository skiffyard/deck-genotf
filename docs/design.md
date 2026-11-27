<!-- SPDX-License-Identifier: LGPL-3.0-only -->
<!-- SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev> -->

# Design

## Scope

Reading the analysis files of the Applied Biosystems™ fragment-analysis
software family - Genotyper™ documents now; GeneScan™ projects, sample
sheets and injection lists, and GeneMapper™ projects to come - into plain
values. One deck for the family, one module per format, so a program that
reads one format uses one namespace. The sample files themselves are ABIF,
a published format with its own deck (`@deckyard/abif`). No writing.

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
  missing peak, goes to `Document.issues`; the rest is read. A file that is
  not a Genotyper document fails.
- **Calls group labels by peak row**, not by scan (offset in lanes of
  GeneScan results files), and get the categories of the lane's dye.
- **Text is Mac OS Roman**, decoded with the `encoding` library's
  `"macintosh"` codec (Jennifer 0.28.0); the deck carries no table.
- **Aliases by Apple's layout**, with a fallback for records the layout
  does not fit (Windows ports): the full path found by its extra.

## Errors

`Error{kind: "genotf"}` for bytes that are not the format asked for and for
alias records that are not there, and for a record whose data runs past its
end or holds a NaN or infinite number. Problems inside a Genotyper document
that leave the records intact are data (`Document.issues`), not errors.

## Security and limits

The reader only reads: lengths are checked against the record and file they
sit in before use, and walking stops at a record's end. Records nest a few
levels deep; the walk recurses per level, not per record.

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

Checked outside the suite: the 7 Genotyper tutorial documents and the
GeneMapper ID-X example project, and real documents of each kind, whose
results agree with what other readers and the documents' own tables show.

## Known limitations and open questions

- Macro step parameters, the statistics record and the trailer are not
  decoded; several fixed fields are unknown.
- `genescan` needs `@deckyard/abif` 0.3.0 (lenient parsing) and
  `genemapper` needs `@mplx/javaser`; until both are released, `vendor/`
  is filled from the sibling checkouts by hand and CI cannot fetch them.
- GeneScan projects: only the sample files are read; panels, analysis
  parameters and the size standard are user-defined structures not
  decoded.
- GeneMapper: only the fields listed in the module are read; positions in
  custom data were worked out from GeneMapper ID-X projects of two
  versions (headers `GeneMapper1.200` and `4.000`) and could move in
  others.

## Dependencies on decks

`@deckyard/abif` `^0.3.0` (the lenient parse) for `genescan`;
`@mplx/javaser` `^0.1.0` for `genemapper`. `genemapper` reads the
`javaser.Stream` tables directly instead of calling accessors per node:
each call into a module rebuilds a `Stream` argument (about 9 ms for a
38,000-node project).

## Dependencies on the interpreter

`>=0.28.0`, for `encoding`'s `"macintosh"` codec (M29). Pure computation;
no capabilities.
