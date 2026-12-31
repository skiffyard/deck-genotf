# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * GeneScan(TM) and ABI PRISM(TM) 310 Data Collection documents: sample
 * sheets, injection lists and GeneScan projects. They are ABIF containers
 * that bend the ABIF rules (entries of element size 0, of 0 elements
 * holding data, tag names with Mac OS Roman letters), so they are opened
 * with `@deckyard/abif`'s lenient parse; the tables and references inside
 * are user-defined structures the ABIF specification does not document,
 * decoded here.
 *
 * A sample sheet is a table stored column by column: `SSSz` 1 and 2 give
 * rows and columns, `SSTx` n holds column n (a `u16` count, then that many
 * pstrings) and `SCFD` n its definition, with a four-character code at
 * offset 16 (`SmIn` sample info, `SSNM` sample name, `Comm` comment, ...).
 * An injection list holds a sample sheet and the run's sample names
 * (`SMPL`) and comments (`CMNT`). A project's `SFIn` entries hold Mac
 * aliases of its sample files. Text is Mac OS Roman.
 *
 * Every failure is `Error{kind: "genotf"}`, except kind "limit" for a sheet
 * of more than a million cells and what `@deckyard/abif` throws for bytes
 * that are no ABIF file.
 *
 * @module genescan
 * @example
 *   import "@skiffyard/genotf/genescan.j" as genescan;
 *
 *   def sheet as genescan.Sheet init genescan.readSheet(fs.readBytes("SS-280100 15.22"));
 *   io.printf("%v\n", $sheet.codes);
 */
use binary;
use convert;
use encoding;
use io;
use lists;
use math;

import "@deckyard/abif/" as abif;
import "./macalias.j" as macalias;

# the cells a sample sheet may have
def const MAX_CELLS as int init 1000000;

/**
 * A sample sheet: a table, row by row.
 *
 * @field name {string} the sheet's name text (`NAME` 1), control characters at its ends removed
 * @field codes {list of string} each column's four-character code (`SmIn`, `SSNM`, `MobF`, ...)
 * @field rows {list of list of string} the cells, one list per row, one cell per column; leading
 *   control characters removed
 */
export def struct Sheet {
    name as string,
    codes as list of string,
    rows as list of list of string
};

/**
 * An injection list: the run's sample sheet, and its sample names and
 * comments in tag-number order.
 *
 * @field sheet {Sheet} its sample sheet
 * @field samples {list of string} the sample names (`SMPL`)
 * @field comments {list of string} the comments (`CMNT`)
 */
export def struct InjectionList {
    sheet as Sheet,
    samples as list of string,
    comments as list of string
};

/**
 * A sample file a project lists.
 *
 * @field fileName {string} its name
 * @field path {string} its full classic Mac path, `""` when the alias has none
 * @field fileType {string} its type code (`FSAm`)
 * @field creator {string} its creator code
 */
export def struct SampleFile {
    fileName as string,
    path as string,
    fileType as string,
    creator as string
};

/**
 * A GeneScan project.
 *
 * @field samples {list of SampleFile} its sample files, in `SFIn` order
 */
export def struct Project {
    samples as list of SampleFile
};

/**
 * What an ABIF file holds: `"sample-sheet"`, `"injection-list"`,
 * `"project"`, `"sample"` (a run: traces under `DATA`), or `""`.
 *
 * @param data {bytes} the file
 * @return {string} its kind
 * @throws {Error} what `@deckyard/abif` throws for bytes that are no ABIF file
 */
export func kindOf(data as bytes) as string {
    return kindOfFile(open($data));
}

/**
 * Read a sample sheet (`SS-...`), or the sheet inside an injection list.
 *
 * @param data {bytes} the file
 * @return {Sheet} the table
 * @throws {Error} kind "genotf" when the file holds no sample sheet or the sheet does not decode
 *   (more rows than its fullest column has cells, a cell past its column's end); kind "limit" for a
 *   sheet of more than a million cells; what `@deckyard/abif` throws for bytes that are no ABIF file
 */
export func readSheet(data as bytes) as Sheet {
    def f as abif.File init open($data);
    return sheetOf($f);
}

/**
 * Read an injection list (`InjL-...`).
 *
 * @param data {bytes} the file
 * @return {InjectionList} its sheet, sample names and comments
 * @throws {Error} kind "genotf" when the file is no injection list or its sheet does not decode;
 *   kind "limit" for a sheet of more than a million cells; what `@deckyard/abif` throws for bytes
 *   that are no ABIF file
 */
export func readInjectionList(data as bytes) as InjectionList {
    def f as abif.File init open($data);
    if (kindOfFile($f) != "injection-list") {
        throw Error{
            kind: "genotf",
            message: "not an injection list: no SMPL entries beside a sample sheet"
        };
    }
    return InjectionList{
        sheet: sheetOf($f),
        samples: texts($f, "SMPL"),
        comments: texts($f, "CMNT")
    };
}

/**
 * Read a GeneScan project (`GeneScan® Project-...`): its sample files.
 *
 * @param data {bytes} the file
 * @return {Project} the project
 * @throws {Error} kind "genotf" when the file is no project; what `@deckyard/abif` throws for bytes
 *   that are no ABIF file
 */
export func readProject(data as bytes) as Project {
    def f as abif.File init open($data);
    if (kindOfFile($f) != "project") {
        throw Error{kind: "genotf", message: "not a GeneScan project: no SFIn entries"};
    }
    def out as Project init Project{samples: []};
    for (def n in numbers($f, "SFIn")) {
        def d as bytes init abif.raw($f, "SFIn", $n);
        def found as bool init false;
        for (def k in 0..64) {
            if (macalias.isAlias($d, $k)) {
                def a as macalias.Alias init macalias.read($d, $k);
                $out.samples[] = SampleFile{
                    fileName: $a.fileName,
                    path: $a.path,
                    fileType: $a.fileType,
                    creator: $a.creator
                };
                $found = true;
                break;
            }
        }
        if (not $found) {
            throw Error{kind: "genotf", message: io.sprintf("SFIn %d holds no Mac alias", $n)};
        }
    }
    return $out;
}

# The file, parsed leniently.
func open(data as bytes) {
    return abif.parseWith($data, abif.ParseOptions{lenient: true});
}

# What the file holds; tags are looked for by name, whatever their numbers
# (a project's SFIn entries start at 2).
func kindOfFile(f as abif.File) {
    if (hasName($f, "SFIn")) {
        return "project";
    }
    if (abif.has($f, "SSSz", 1) and hasName($f, "SSTx")) {
        if (hasName($f, "SMPL")) {
            return "injection-list";
        }
        return "sample-sheet";
    }
    if (abif.has($f, "DATA", 1)) {
        return "sample";
    }
    return "";
}

# Whether any entry has the tag name.
func hasName(f as abif.File, name as string) {
    return lists.contains($f.names, $name);
}

# The numbers of a tag's entries, ascending.
func numbers(f as abif.File, name as string) {
    def out as list of int init [];
    for (def i in 0..len($f.names)) {
        if ($f.names[$i] == $name) {
            $out[] = $f.numbers[$i];
        }
    }
    return lists.sort($out);
}

# A tag's texts in number order, Mac OS Roman.
func texts(f as abif.File, name as string) {
    def out as list of string init [];
    for (def n in numbers($f, $name)) {
        $out[] = stripControls(abif.textAs($f, $name, $n, "macintosh"));
    }
    return $out;
}

# A short tag's value.
func shortOf(f as abif.File, name as string, number as int) {
    def d as bytes init abif.raw($f, $name, $number);
    if (len($d) < 2) {
        throw Error{kind: "genotf", message: io.sprintf("%s %d is not a number", $name, $number)};
    }
    return binary.readUint("be", $d, len($d) - 2, 2);
}

func sheetOf(f as abif.File) {
    if (not abif.has($f, "SSSz", 1) or not abif.has($f, "SSSz", 2)) {
        throw Error{kind: "genotf", message: "no sample sheet: SSSz 1 and 2 are missing"};
    }
    def rows as int init shortOf($f, "SSSz", 1);
    def cols as int init shortOf($f, "SSSz", 2);
    checkCells($rows * $cols);
    def sheet as Sheet init Sheet{name: "", codes: [], rows: []};
    if (abif.has($f, "NAME", 1)) {
        $sheet.name = stripControls(encoding.decode("macintosh", abif.raw($f, "NAME", 1)));
    }
    def columns as list of list of string init [];
    def fullest as int init 0;
    def cells as int init 0;
    for (def c in 1..$cols + 1) {
        if (not abif.has($f, "SSTx", $c)) {
            throw Error{
                kind: "genotf",
                message: io.sprintf("the sheet has %d columns but no SSTx %d", $cols, $c)
            };
        }
        def cellsOf as list of string init column(abif.raw($f, "SSTx", $c), $c);
        $fullest = math.max($fullest, len($cellsOf));
        $cells = $cells + len($cellsOf);
        checkCells($cells);
        $columns[] = $cellsOf;
        def code as string init "";
        if (abif.has($f, "SCFD", $c)) {
            def d as bytes init abif.raw($f, "SCFD", $c);
            if (len($d) >= 20) {
                $code = encoding.decode("macintosh", $d[16..20]);
            }
        }
        $sheet.codes[] = $code;
    }
    if ($rows > $fullest) {
        throw Error{
            kind: "genotf",
            message: io.sprintf(
                "the sheet has %d rows but its fullest column %d cells",
                $rows,
                $fullest)
        };
    }
    for (def r in 0..$rows) {
        def row as list of string init [];
        for (def col in $columns) {
            if ($r < len($col)) {
                $row[] = $col[$r];
            } else {
                $row[] = "";
            }
        }
        $sheet.rows[] = $row;
    }
    return $sheet;
}

# Refuse a sheet of more than MAX_CELLS cells: the row count and columns that
# share their data make far more cells than the file has bytes.
func checkCells(n as int) {
    if ($n > MAX_CELLS) {
        throw Error{
            kind: "limit",
            message: io.sprintf("the sheet has more than %d cells", MAX_CELLS)
        };
    }
}

# One column: a u16 count, then that many pstrings.
func column(d as bytes, c as int) {
    if (len($d) < 2) {
        throw Error{kind: "genotf", message: io.sprintf("SSTx %d is too short for a column", $c)};
    }
    def n as int init binary.readUint("be", $d, 0, 2);
    def p as int init 2;
    def out as list of string init [];
    for (def i in 0..$n) {
        if ($p >= len($d) or $p + 1 + $d[$p] > len($d)) {
            throw Error{
                kind: "genotf",
                message: io.sprintf(
                    "SSTx %d: cell %d runs past the column's %d bytes",
                    $c,
                    $i + 1,
                    len($d))
            };
        }
        $out[] = stripControls(encoding.decode("macintosh", $d[$p + 1..$p + 1 + $d[$p]]));
        $p = $p + 1 + $d[$p];
    }
    return $out;
}

# Text without control characters at its ends (GeneScan writes names led
# by a line feed, and pads with NULs).
func stripControls(s as string) {
    def a as int init 0;
    def b as int init len($s);
    while ($a < $b and convert.toCodepoint($s[$a..$a + 1]) < 32) {
        $a = $a + 1;
    }
    while ($b > $a and convert.toCodepoint($s[$b - 1..$b]) < 32) {
        $b = $b - 1;
    }
    return $s[$a..$b];
}
