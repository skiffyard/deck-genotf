# @mplx/genotf

[![test](https://github.com/mplx/deck-genotf/actions/workflows/test.yml/badge.svg)](https://github.com/mplx/deck-genotf/actions/workflows/test.yml)
[![Documentation](https://img.shields.io/badge/docs-github%20pages-blue)](https://mplx.github.io/deck-genotf/)
[![release](https://img.shields.io/github/v/release/mplx/deck-genotf)](https://github.com/mplx/deck-genotf/releases/latest)

Read **geno**typing **f**ile formats of the Applied Biosystems™
fragment-analysis software family in [Jennifer](https://jennifer-lang.dev/),
without the software and without a classic Mac: Genotyper™ documents
(`.gta`) with categories, dye lanes, allele calls and results tables;
GeneScan™ and ABI PRISM™ 310 sample sheets, injection lists and projects;
GeneMapper™ projects (`.ser`) with samples, allele calls, sizes, peak
heights and edit history.

The formats are unpublished; what the deck reads is documented in its
guides. Sample files are ABIF, a publicly documented format read by
[`@deckyard/abif`](https://github.com/deckyard/deck-abif): `.fsa`, and
`.hid` only where its traces and peak tables are plain (element type 4);
the encrypted `.hid` data (types 28 to 34) is not readable.

Genotyper and GeneScan are discontinued: GeneMapper replaced them in the
early 2000s, and no new documents of theirs are expected. The `genotyper`
and `genescan` modules read existing archives - for review, migration or
comparison with a re-analysis of the original sample files. GeneMapper ID-X
is current; its project format may still change with new versions.

**[Documentation](https://mplx.github.io/deck-genotf/)**

## Install

```sh
jvc add @mplx/genotf
```

This vendors the deck to `vendor/<scope>/genotf/`. Without `jvc`, unpack the
`src/` subtree of a release archive (`<scope>-genotf-<version>.tar.gz`) there.

## Usage

```jennifer
import "@mplx/genotf/genotyper.j" as genotyper;

def doc as genotyper.Document init genotyper.open("LOH Template & Samples.gta");
for (def lane in $doc.lanes) {
    for (def c in $lane.calls) {
        io.printf("%s %v %f|prec=2 %d\n", $lane.name, $c.categories, $c.sizeBp, $c.height);
    }
}
```

## Requirements

Jennifer 0.28.0 or newer (the `encoding` library's Mac OS Roman codec),
and the decks `@deckyard/abif` 0.3.0 and `@mplx/javaser` 0.1.0, which `jvc`
installs. Pure computation: no network, no capabilities.

## Development

```sh
tools/check-all.sh                   # the full gate, as CI runs it
jennifer test src/genotf_test.j      # the test overlay
tools/check-docs.sh                  # docs against the code
tools/pack.sh dist                   # build the release archive
```

## Trademarks

Applied Biosystems™, ABI PRISM™, Genotyper™, GeneScan™ and GeneMapper™ are trademarks
of Thermo Fisher Scientific Inc. or its subsidiaries; Mac OS is a trademark
of Apple Inc. They are used only to describe the files this deck reads.
This deck is an independent project, not affiliated with, sponsored or
endorsed by Thermo Fisher Scientific or Apple.

## Licence

LGPL-3.0-only, see [LICENSE](LICENSE). Copyright (C) 2026 mplx &lt;mplx@jennifer-lang.dev&gt;.

`tools/check-headers.sh` checks every source file's SPDX header against
`deck.toml`.

## Trademarks

<!-- Name the third-party brands the deck works with and their owners, put ™ after the first prose use of each brand in every doc (never in code, URLs or headings), or delete this section if the deck names none. -->

Brand™ and Product™ are trademarks of Owner Inc. Other product and company
names may be trademarks of their respective owners. They are used only to
identify the products this deck works with. This deck is an independent
project, not affiliated with, sponsored or endorsed by Owner Inc.
