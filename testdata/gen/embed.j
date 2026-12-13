# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

# Print a file as a gzip + base64 constant for a test overlay (jvc runs the
# overlays from a copy of src/ alone, so their fixtures live in src/):
#
#   jennifer run testdata/gen/embed.j NAME FILE
use compress;
use encoding;
use fs;
use io;
use os;

def packed as bytes init compress.packWith(
    "gzip",
    fs.readBytes(os.ARGS[2]),
    compress.PackOptions{level: "best"});
io.printf("def const %s as string init \"%s\";\n", os.ARGS[1], encoding.toText("base64", $packed));
