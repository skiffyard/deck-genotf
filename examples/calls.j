#!/usr/bin/env -S jennifer run
# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.28.0

/**
 * calls example - print the allele calls of a Genotyper document as tab
 * separated text: lane, dye, sample file, categories, size, height, labels.
 *
 *   jennifer run examples/calls.j DOCUMENT
 *
 * Any Genotyper document works (the Genotyper 3.x tutorial documents ship
 * with the software). Problems inside the document go to stderr.
 */

use fs;
use io;
use os;
use strings;

import "../src/genotf.j" as genotf;
import "../src/genotyper.j" as genotyper;

if (len(os.ARGS) < 2) {
    io.eprintf("usage: jennifer run examples/calls.j DOCUMENT\n");
    exit 2;
}
def data as bytes init fs.readBytes(os.ARGS[1]);
if (genotf.formatOf($data) != "genotyper") {
    io.eprintf("%s: not a Genotyper document\n", os.ARGS[1]);
    exit 1;
}
def doc as genotyper.Document init genotyper.read($data);
io.printf("lane\tdye\tsource\tcategories\tsize\theight\tlabels\n");
for (def lane in $doc.lanes) {
    for (def c in $lane.calls) {
        io.printf(
            "%s\t%d\t%s\t%s\t%f|prec=2\t%d\t%s\n",
            $lane.name,
            $lane.dye,
            $lane.sourceFile,
            strings.join($c.categories, "|"),
            $c.sizeBp,
            $c.height,
            strings.join($c.labels, " / "));
    }
}
for (def issue in $doc.issues) {
    io.eprintf("%s\n", $issue);
}
