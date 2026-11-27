# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.28.0

/**
 * White-box tests of genotf.j: jennifer test src/genotf_test.j
 */
use binary;
use testing;

func testFormatOf() {
    testing.assertEqual(
        formatOf(encoding.fromText("hex", "0000001000020008000200000025000002b40c")),
        "genotyper");
    testing.assertEqual(formatOf(encoding.fromText("hex", "0000001000020008")), "");
    testing.assertEqual(formatOf(encoding.fromText("hex", "4142494600650074646972")), "abif");
    def gm as bytes init binary.concat(
        encoding.encode("utf-8", "GeneMapper4.000"),
        binary.make(49));
    testing.assertEqual(
        formatOf(binary.concat($gm, encoding.fromText("hex", "aced0005"))),
        "genemapper");
    testing.assertEqual(formatOf($gm), "");
    testing.assertEqual(formatOf(encoding.fromText("hex", "aced00057372")), "java-serialization");
    testing.assertEqual(formatOf(binary.make(0)), "");
}
