# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.28.0

/**
 * Genotyping file formats of the Applied Biosystems(TM) fragment-analysis
 * software family, read without the software. One module per format:
 *
 * | module | reads |
 * | --- | --- |
 * | `genotyper.j` | Genotyper(TM) documents (`.gta`): categories, dye lanes, peaks, allele labels, results tables |
 * | `genescan.j` | GeneScan(TM) / 310 Data Collection documents: sample sheets, injection lists, projects (via `@deckyard/abif`) |
 * | `genemapper.j` | GeneMapper(TM) projects (`.ser`): samples, markers, allele calls, edit history (via `@mplx/javaser`) |
 * | `macalias.j` | classic Mac OS alias records, which those documents use to name their sample files |
 *
 * This entry module tells the formats apart. Sample files themselves are
 * ABIF, read by `@deckyard/abif`. The formats here are unpublished; their
 * layouts are documented in the deck's guides as far as they are known.
 *
 * Applied Biosystems, ABI PRISM, Genotyper, GeneScan and GeneMapper are trademarks of
 * Thermo Fisher Scientific Inc. or its subsidiaries. This deck is an
 * independent project, not affiliated with, sponsored or endorsed by
 * Thermo Fisher Scientific.
 *
 * @module genotf
 * @example
 *   import "@mplx/genotf/" as genotf;
 *
 *   io.printf("%s\n", genotf.formatOf(fs.readBytes("GTU000019M")));   # "genotyper"
 */
use encoding;

/**
 * What a file is, from its first bytes: `"genotyper"` (a Genotyper
 * document), `"genemapper"` (a GeneMapper project: a `GeneMapper` header
 * and a Java serialization stream at byte 64), `"abif"` (a sample file, or
 * a GeneScan or Data Collection document: read with `@deckyard/abif`),
 * `"java-serialization"`, or `""` when it is none of these.
 *
 * @param data {bytes} the file's bytes (the first 70 are enough)
 * @return {string} the format
 * @example
 *   genotf.formatOf(fs.readBytes("run.fsa"));   # "abif"
 */
export func formatOf(data as bytes) {
    if (startsWith($data, 0, "0000001000020008") and len($data) >= 18) {
        return "genotyper";
    }
    if (startsWith($data, 0, "41424946")) {
        return "abif";
    }
    if (startsWith($data, 0, "47656e654d6170706572") and startsWith($data, 64, "aced0005")) {
        return "genemapper";
    }
    if (startsWith($data, 0, "aced0005")) {
        return "java-serialization";
    }
    return "";
}

# Whether the bytes at `at` are the given hex.
func startsWith(data as bytes, at as int, hex as string) {
    def want as bytes init encoding.fromText("hex", $hex);
    if ($at + len($want) > len($data)) {
        return false;
    }
    return $data[$at..$at + len($want)] == $want;
}
