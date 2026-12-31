# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * Tables exported from GeneMapper(TM) (GeneMapper, GeneMapper ID, ID-X)
 * and Peak Scanner(TM): the Genotypes table, one row per sample and
 * marker, and the Sizing table, one row per peak. Both are tab-delimited
 * text with a header row. Which columns there are, and in what order,
 * depends on the user's table settings and the program's version, so every
 * column is found by its header name:
 *
 * - numbered columns (`Allele 1`, `Size 1`, `Height 1`, `Peak Area 1`,
 *   `Data Point 1`, ...) become one `Peak` per number;
 * - `Sample File` (or `Sample File Name`), `Sample Name`, `Panel`,
 *   `Marker`, `Dye`, and in a sizing table `Dye/Sample Peak`, `Allele`,
 *   `Size`, `Height`, `Area` (or `Area in Point`), `Data Point`, are
 *   fields;
 * - every other column (`Run Name`, the quality flags `ADO` `AE` ... `GQ`,
 *   user columns `UD1` ...) is kept in `fields` under its name, as text.
 *
 * An empty number cell reads as -1 (-1.0). `OL` (off-ladder, the HID
 * analysis) and `?` (outside every bin, the other analyses) are kept as
 * allele names and set `offLadder`. Text is UTF-8, or Windows-1252 when it
 * is not valid UTF-8. A cell in double quotes (`"B,1"`) is unquoted.
 *
 * Every failure is `Error{kind: "genotf"}`: no header, a duplicate or
 * empty column name, a row with another number of cells than the header,
 * a number cell that is no number.
 *
 * @module gmtable
 * @example
 *   import "@skiffyard/genotf/gmtable.j" as gmtable;
 *
 *   def t as gmtable.Table init gmtable.open("Genotypes Table.txt");
 *   for (def g in gmtable.genotypes($t)) {
 *       io.printf("%s %s %d peaks\n", $g.sampleName, $g.marker, len($g.peaks));
 *   }
 */
use convert;
use encoding;
use fs;
use lists;
use maps;
use math;
use strings;

import "./genotf.j" as genotf;

# column names, with the alternatives GeneMapper and Peak Scanner use
def const FILE_COLUMNS as list of string init [
    "Sample File",
    "Sample File Name",
    "Sample Filename"
];
def const DYE_PEAK_COLUMNS as list of string init ["Dye/Sample Peak", "Dye, Sample Peak"];
def const AREA_COLUMNS as list of string init ["Area", "Area in Point", "Area (Data Point)"];

# the numbered columns a genotype's peaks are made of
def const PEAK_COLUMNS as list of string init [
    "Allele",
    "Size",
    "Height",
    "Peak Area",
    "Area",
    "Data Point"
];

/**
 * An exported table, as text.
 *
 * @field kind {string} `"genotypes"` (a `Marker` and an `Allele 1` column), `"sizing"` (a
 *   `Dye/Sample Peak` column), or `""`
 * @field columns {list of string} the header names, file order; a trailing empty name (the tab
 *   GeneMapper ends each line with) is dropped
 * @field rows {list of list of string} the cells, one list per row, one cell per column, unquoted
 */
export def struct Table {
    kind as string,
    columns as list of string,
    rows as list of list of string
};

/**
 * One peak of a genotype: the cells of one number (`Allele 2`, `Size 2`,
 * ...).
 *
 * @field allele {string} the allele name (`"15"`, `"X"`, `"OL"`, `"?"`), `""` when empty
 * @field sizeBp {float} size, bp; -1.0 when empty or not exported
 * @field height {int} height, RFU; -1 when empty or not exported
 * @field area {float} peak area; -1.0 when empty or not exported
 * @field dataPoint {int} the scan of the apex; -1 when empty or not exported
 * @field offLadder {bool} whether the allele is `OL` or `?`
 */
export def struct Peak {
    allele as string,
    sizeBp as float,
    height as int,
    area as float,
    dataPoint as int,
    offLadder as bool
};

/**
 * One row of a Genotypes table: a sample at a marker.
 *
 * @field sampleFile {string} the sample file (`A01_Sample.fsa`), `""` without the column
 * @field sampleName {string} the sample name, `""` without the column
 * @field panel {string} the panel, `""` without the column
 * @field marker {string} the marker
 * @field dye {string} the dye letter (`B`, `G`, `Y`, `R`, `P`), `""` without the column
 * @field peaks {list of Peak} its peaks, by number; numbers whose cells are all empty are left out
 * @field fields {map of string to string} every other column, by header name
 */
export def struct Genotype {
    sampleFile as string,
    sampleName as string,
    panel as string,
    marker as string,
    dye as string,
    peaks as list of Peak,
    fields as map of string to string
};

/**
 * One row of a Sizing table (GeneMapper's, or Peak Scanner's): a peak.
 *
 * @field dye {string} the dye letter, from `Dye/Sample Peak`
 * @field peak {int} the peak's number in its dye, from `Dye/Sample Peak`
 * @field sizeStandard {bool} whether the peak is one the size standard was matched to
 *   (`Dye/Sample Peak` ends in `*`: `"R,1     *"`)
 * @field sampleFile {string} the sample file, `""` without the column
 * @field sampleName {string} the sample name, `""` without the column
 * @field marker {string} the marker, `""` when the peak is in none or without the column
 * @field allele {string} the allele, `""` when none or without the column
 * @field sizeBp {float} size, bp; -1.0 when empty
 * @field height {int} height, RFU; -1 when empty
 * @field area {float} area; -1.0 when empty
 * @field dataPoint {int} the scan of the apex; -1 when empty
 * @field offLadder {bool} whether the allele is `OL` or `?`
 * @field fields {map of string to string} every other column, by header name
 */
export def struct SizedPeak {
    dye as string,
    peak as int,
    sizeStandard as bool,
    sampleFile as string,
    sampleName as string,
    marker as string,
    allele as string,
    sizeBp as float,
    height as int,
    area as float,
    dataPoint as int,
    offLadder as bool,
    fields as map of string to string
};

/**
 * Parse an exported table.
 *
 * @param data {bytes} the file's bytes
 * @return {Table} its header and cells
 * @throws {Error} kind "genotf" for no header, an empty or duplicate column name, or a row whose
 *   cell count differs from the header's
 * @example
 *   def t as gmtable.Table init gmtable.read(fs.readBytes("export.txt"));
 */
export func read(data as bytes) as Table {
    def lines as list of string init linesOf(textOf($data));
    if (len($lines) == 0 or $lines[0] == "") {
        fail("no header row");
    }
    def header as list of string init cellsOf($lines[0]);
    def width as int init len($header);
    def trailing as bool init $width > 1 and $header[$width - 1] == "";
    if ($trailing) {
        $width = $width - 1;
    }
    def t as Table init Table{kind: "", columns: $header[0..$width], rows: []};
    def seen as map of string to bool init {};
    for (def name in $t.columns) {
        if ($name == "") {
            fail("an empty column name in the header");
        }
        if (maps.has($seen, $name)) {
            fail("column '{$name}' appears twice in the header");
        }
        $seen[$name] = true;
    }
    for (def i in 1..len($lines)) {
        def cells as list of string init cellsOf($lines[$i]);
        if (len($cells) != len($header)) {
            fail("line {$i + 1} has {len($cells)} cells, the header {len($header)}");
        }
        if ($trailing and $cells[$width] != "") {
            fail("line {$i + 1} has a cell under no column");
        }
        $t.rows[] = $cells[0..$width];
    }
    if (firstOf($t.columns, DYE_PEAK_COLUMNS) >= 0) {
        $t.kind = "sizing";
    } elseif (lists.contains($t.columns, "Marker") and lists.contains($t.columns, "Allele 1")) {
        $t.kind = "genotypes";
    }
    return $t;
}

/**
 * Read and parse an exported table.
 *
 * @param path {string} the file
 * @return {Table} its header and cells
 * @throws {Error} kind "genotf" as `read`
 */
export func open(path as string) as Table {
    return read(fs.readBytes($path));
}

/**
 * The cell of a row under a column.
 *
 * @param t {Table} the table
 * @param row {int} the row, from 0
 * @param name {string} the column's header name
 * @return {string} the cell
 * @throws {Error} kind "genotf" when the table has no such column or row
 */
export func cell(t as Table, row as int, name as string) as string {
    def j as int init lists.indexOf($t.columns, $name);
    if ($j < 0) {
        fail("no column '{$name}'");
    }
    if ($row < 0 or $row >= len($t.rows)) {
        fail("no row {$row}");
    }
    return $t.rows[$row][$j];
}

/**
 * The rows of a Genotypes table.
 *
 * @param t {Table} a table of kind "genotypes"
 * @return {list of Genotype} one per row, file order
 * @throws {Error} kind "genotf" for another kind of table, or a number cell that is no number
 * @example
 *   def gs as list of gmtable.Genotype init gmtable.genotypes(gmtable.open("Genotypes Table.txt"));
 */
export func genotypes(t as Table) as list of Genotype {
    if ($t.kind != "genotypes") {
        fail("not a Genotypes table (no Marker and Allele 1 columns)");
    }
    # column index per peak column name, and the numbers that occur: walking
    # every number up to the highest would cost far more than the columns
    def slots as map of string to int init {};
    def others as list of int init [];
    def seen as map of int to bool init {};
    def named as list of string init ["Sample Name", "Panel", "Marker", "Dye"];
    for (def j in 0..len($t.columns)) {
        def name as string init $t.columns[$j];
        def n as int init numberOf($name);
        def base as string init "";
        if ($n > 0) {
            $base = $name[0..len($name) - len(convert.toString($n)) - 1];
        }
        if ($n > 0 and lists.contains(PEAK_COLUMNS, $base)) {
            $slots[$name] = $j;
            $seen[$n] = true;
        } elseif (not lists.contains($named, $name) and not lists.contains(FILE_COLUMNS, $name)) {
            $others[] = $j;
        }
    }
    def numbered as list of int init lists.sort(maps.keys($seen));
    def fileAt as int init firstOf($t.columns, FILE_COLUMNS);
    def out as list of Genotype init [];
    for (def i in 0..len($t.rows)) {
        def r as list of string init $t.rows[$i];
        def g as Genotype init Genotype{
            sampleFile: "",
            sampleName: column($t, $r, "Sample Name"),
            panel: column($t, $r, "Panel"),
            marker: column($t, $r, "Marker"),
            dye: column($t, $r, "Dye"),
            peaks: [],
            fields: {}
        };
        if ($fileAt >= 0) {
            $g.sampleFile = $r[$fileAt];
        }
        for (def n in $numbered) {
            def p as Peak init Peak{
                allele: slot($slots, $r, "Allele {$n}"),
                sizeBp: real(slot($slots, $r, "Size {$n}"), $i, "Size {$n}"),
                height: whole(slot($slots, $r, "Height {$n}"), $i, "Height {$n}"),
                area: -1.0,
                dataPoint: whole(slot($slots, $r, "Data Point {$n}"), $i, "Data Point {$n}"),
                offLadder: false
            };
            $p.offLadder = isOffLadder($p.allele);
            def area as string init slot($slots, $r, "Peak Area {$n}");
            def areaName as string init "Peak Area {$n}";
            if ($area == "") {
                $area = slot($slots, $r, "Area {$n}");
                $areaName = "Area {$n}";
            }
            $p.area = real($area, $i, $areaName);
            if ($p.allele != "" or $p.sizeBp != -1.0 or $p.height != -1 or $p.area != -1.0 or
                $p.dataPoint != -1) {
                $g.peaks[] = $p;
            }
        }
        for (def j in $others) {
            $g.fields[$t.columns[$j]] = $r[$j];
        }
        $out[] = $g;
    }
    return $out;
}

/**
 * The rows of a Sizing table, GeneMapper's or Peak Scanner's.
 *
 * @param t {Table} a table of kind "sizing"
 * @return {list of SizedPeak} one per row, file order
 * @throws {Error} kind "genotf" for another kind of table, a `Dye/Sample Peak` cell that is no
 *   `dye,number` pair, or a number cell that is no number
 * @example
 *   def ps as list of gmtable.SizedPeak init gmtable.sizing(gmtable.open("Sizing Table.txt"));
 */
export func sizing(t as Table) as list of SizedPeak {
    if ($t.kind != "sizing") {
        fail("not a Sizing table (no Dye/Sample Peak column)");
    }
    def dyePeakAt as int init firstOf($t.columns, DYE_PEAK_COLUMNS);
    def fileAt as int init firstOf($t.columns, FILE_COLUMNS);
    def areaAt as int init firstOf($t.columns, AREA_COLUMNS);
    def known as list of string init [
        "Sample Name",
        "Marker",
        "Allele",
        "Size",
        "Height",
        "Data Point"
    ];
    def others as list of int init [];
    for (def j in 0..len($t.columns)) {
        def name as string init $t.columns[$j];
        if (not lists.contains($known, $name) and $j != $dyePeakAt and $j != $fileAt and
            $j != $areaAt) {
            $others[] = $j;
        }
    }
    def out as list of SizedPeak init [];
    for (def i in 0..len($t.rows)) {
        def r as list of string init $t.rows[$i];
        def dp as list of string init strings.split($r[$dyePeakAt], ",");
        if (len($dp) != 2 or strings.trim($dp[0]) == "") {
            fail("line {$i + 2}: '{$r[$dyePeakAt]}' is no dye,peak pair");
        }
        def number as string init strings.trim($dp[1]);
        def standard as bool init strings.endsWith($number, "*");
        if ($standard) {
            $number = strings.trim(strings.trimSuffix($number, "*"));
        }
        def peak as int init whole($number, $i, $t.columns[$dyePeakAt]);
        if ($peak < 1) {
            fail("line {$i + 2}: '{$r[$dyePeakAt]}' has no peak number");
        }
        def p as SizedPeak init SizedPeak{
            dye: strings.trim($dp[0]),
            peak: $peak,
            sizeStandard: $standard,
            sampleFile: "",
            sampleName: column($t, $r, "Sample Name"),
            marker: column($t, $r, "Marker"),
            allele: column($t, $r, "Allele"),
            sizeBp: real(column($t, $r, "Size"), $i, "Size"),
            height: whole(column($t, $r, "Height"), $i, "Height"),
            area: -1.0,
            dataPoint: whole(column($t, $r, "Data Point"), $i, "Data Point"),
            offLadder: false,
            fields: {}
        };
        $p.offLadder = isOffLadder($p.allele);
        if ($fileAt >= 0) {
            $p.sampleFile = $r[$fileAt];
        }
        if ($areaAt >= 0) {
            $p.area = real($r[$areaAt], $i, $t.columns[$areaAt]);
        }
        for (def j in $others) {
            $p.fields[$t.columns[$j]] = $r[$j];
        }
        $out[] = $p;
    }
    return $out;
}

/**
 * The alleles each sample file shows, per marker: the input of a
 * `@deckyard/forensicgenetics` `Mixture` or `Profile`. Rows are grouped by
 * sample file (by sample name when there is no file column), so two
 * injections of one sample stay apart. Empty and off-ladder alleles are
 * left out, and so are markers without alleles.
 *
 * @param rows {list of Genotype} rows of a Genotypes table
 * @return {list of genotf.Typing} one per sample file, first-seen order
 * @example
 *   for (def ty in gmtable.typings($rows)) {
 *       io.printf("%s %v\n", $ty.sample, $ty.loci);
 *   }
 */
export func typings(rows as list of Genotype) as list of genotf.Typing {
    def at as map of string to int init {};
    def out as list of genotf.Typing init [];
    for (def g in $rows) {
        def key as string init $g.sampleFile;
        if ($key == "") {
            $key = $g.sampleName;
        }
        if (not maps.has($at, $key)) {
            $at[$key] = len($out);
            $out[] = genotf.Typing{sample: $g.sampleName, file: $g.sampleFile, loci: {}};
        }
        def k as int init $at[$key];
        for (def p in $g.peaks) {
            if ($p.allele == "" or $p.offLadder or $g.marker == "") {
                continue;
            }
            if (not maps.has($out[$k].loci, $g.marker)) {
                $out[$k].loci[$g.marker] = [];
            }
            if (not lists.contains($out[$k].loci[$g.marker], $p.allele)) {
                $out[$k].loci[$g.marker][] = $p.allele;
            }
        }
    }
    return $out;
}

func fail(message as string) {
    throw Error{kind: "genotf", message: $message};
}

# The text of a file: UTF-8 without a byte-order mark, or Windows-1252.
func textOf(data as bytes) {
    def b as bytes init $data;
    if (len($b) >= 3 and $b[0..3] == encoding.fromText("hex", "efbbbf")) {
        $b = $b[3..];
    }
    try {
        return encoding.decode("utf-8", $b);
    } catch (e) {
        if ($e.kind != "encoding") {
            throw $e;
        }
    }
    try {
        return encoding.decode("windows-1252", $b);
    } catch (e2) {
        if ($e2.kind != "encoding") {
            throw $e2;
        }
    }
    fail("the table is neither UTF-8 nor Windows-1252 text");
}

# The lines of a text, CRLF or LF, without the empty lines at its end.
func linesOf(text as string) {
    def lines as list of string init strings.split(strings.replace($text, "\r\n", "\n"), "\n");
    def n as int init len($lines);
    while ($n > 0 and $lines[$n - 1] == "") {
        $n = $n - 1;
    }
    return $lines[0..$n];
}

func cellsOf(line as string) {
    def out as list of string init [];
    for (def c in strings.split($line, "\t")) {
        $out[] = unquote($c);
    }
    return $out;
}

# A cell in double quotes without them, doubled quotes inside made single.
func unquote(c as string) {
    if (len($c) >= 2 and strings.startsWith($c, '"') and strings.endsWith($c, '"')) {
        return strings.replace($c[1..len($c) - 1], '""', '"');
    }
    return $c;
}

# The index of the first of the names among the columns, -1 for none.
func firstOf(columns as list of string, names as list of string) {
    for (def name in $names) {
        def j as int init lists.indexOf($columns, $name);
        if ($j >= 0) {
            return $j;
        }
    }
    return -1;
}

# The number a column name ends in (`Allele 12` -> 12), 0 for none.
func numberOf(name as string) {
    def sp as int init strings.lastIndexOf($name, " ");
    if ($sp < 1 or $sp == len($name) - 1) {
        return 0;
    }
    def digits as string init $name[$sp + 1..];
    for (def ch in strings.chars($digits)) {
        if (not strings.contains("0123456789", $ch)) {
            return 0;
        }
    }
    if (strings.startsWith($digits, "0") or len($digits) > 6) {
        return 0;
    }
    return convert.toInt($digits);
}

# A row's cell under a column, "" when the table has no such column.
func column(t as Table, r as list of string, name as string) {
    def j as int init lists.indexOf($t.columns, $name);
    if ($j < 0) {
        return "";
    }
    return $r[$j];
}

func slot(slots as map of string to int, r as list of string, name as string) {
    if (not maps.has($slots, $name)) {
        return "";
    }
    return $r[$slots[$name]];
}

func isOffLadder(allele as string) {
    return $allele == "OL" or $allele == "?";
}

# A number cell: -1.0 when empty.
func real(c as string, row as int, name as string) {
    if ($c == "") {
        return -1.0;
    }
    try {
        return convert.toFloat($c);
    } catch (e) {
        if ($e.kind != "convert") {
            throw $e;
        }
    }
    fail("line {$row + 2}, {$name}: '{$c}' is no number");
}

# A whole-number cell (`1063`, or `1063.0` as some exports write it): -1
# when empty.
func whole(c as string, row as int, name as string) {
    if ($c == "") {
        return -1;
    }
    def f as float init real($c, $row, $name);
    if ($f != math.floor($f) or $f < -9007199254740992.0 or $f > 9007199254740992.0) {
        fail("line {$row + 2}, {$name}: '{$c}' is no whole number");
    }
    return math.round($f);
}
