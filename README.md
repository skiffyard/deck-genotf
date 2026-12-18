# @skiffyard/genotf

[![test](https://github.com/skiffyard/deck-genotf/actions/workflows/test.yml/badge.svg)](https://github.com/skiffyard/deck-genotf/actions/workflows/test.yml)
[![Documentation](https://img.shields.io/badge/docs-github%20pages-blue)](https://skiffyard.github.io/deck-genotf/)
[![release](https://img.shields.io/github/v/release/skiffyard/deck-genotf)](https://github.com/skiffyard/deck-genotf/releases/latest)

`genotf` stands for *genotyping file format*. The deck reads the file formats
of the Applied Biosystems™ fragment-analysis software family in
[Jennifer](https://jennifer-lang.dev/),
without the software and without a classic Mac: Genotyper™ documents
(`.gta`) with categories, dye lanes, allele calls and results tables;
GeneScan™ and ABI PRISM™ 310 sample sheets, injection lists and projects;
GeneMapper™ projects (`.ser`) with samples, allele calls, sizes, peak
heights and edit history; the Genotypes and Sizing tables GeneMapper and
Peak Scanner™ export, read by column name. It also reads the analysis
reports (`.oar`, `.oer`) of NCBI's public-domain
[OSIRIS](https://github.com/ncbi/osiris).

This deck is part of [Skiffyard](https://github.com/skiffyard), small community decks for [Jennifer](https://jennifer-lang.dev/).

The Genotyper format is documented in
[the Genotyper format](https://skiffyard.github.io/deck-genotf/genotyper-format.html)
guide. Sample files are ABIF, read by [`@deckyard/abif`](https://github.com/deckyard/deck-abif): `.fsa`, and
`.hid` only where its traces and peak tables are plain (element type 4);
the encrypted `.hid` data (types 28 to 34) is not readable.

Genotyper and GeneScan are discontinued: GeneMapper replaced them in the
early 2000s, and no new documents of theirs are expected. The `genotyper`
and `genescan` modules read existing archives - for review, migration or
comparison with a re-analysis of the original sample files. GeneMapper ID-X
is current; its project format may still change with new versions.

**[Documentation](https://skiffyard.github.io/deck-genotf/)**

## Install

```sh
jvc add @skiffyard/genotf
```

This vendors the deck to `vendor/skiffyard/genotf/`. Without `jvc`, unpack the
`src/` subtree of a release archive (`skiffyard-genotf-<version>.tar.gz`) there.

## Usage

```jennifer
import "@skiffyard/genotf/genotyper.j" as genotyper;

def doc as genotyper.Document init genotyper.open("LOH Template & Samples.gta");
for (def lane in $doc.lanes) {
    for (def c in $lane.calls) {
        io.printf("%s %v %f|prec=2 %d\n", $lane.name, $c.categories, $c.sizeBp, $c.height);
    }
}
```

## Requirements

Jennifer 0.29.0 or newer (`compress.packWith` in the fixture generator),
and the decks `@deckyard/abif` 0.3.0 and `@skiffyard/javaser` 0.2.0, which `jvc`
installs. Pure computation: no network, no capabilities.

## Development

```sh
tools/check-all.sh                   # the full gate, as CI runs it
jennifer test src/genotf_test.j      # the test overlay
tools/check-docs.sh                  # docs against the code
tools/pack.sh dist                   # build the release archive
```

## Trademarks

Applied Biosystems™, ABI PRISM™, Genotyper™, GeneScan™, GeneMapper™ and
Peak Scanner™ are trademarks of Thermo Fisher Scientific Inc. or its
subsidiaries; Mac OS is a trademark of Apple Inc. Other product and company
names may be trademarks of their respective owners. They are used only to
describe the files this deck reads.
This deck is an independent project, not affiliated with, sponsored or
endorsed by Thermo Fisher Scientific or Apple.

## Licence

LGPL-3.0-only, see [LICENSE](LICENSE). Copyright (C) 2026 mplx &lt;mplx@jennifer-lang.dev&gt;.

`tools/check-headers.sh` checks every source file's SPDX header against
`deck.toml`.
