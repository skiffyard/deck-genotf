# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * Genotyper(TM) documents (`.gta`, Genotyper 3.x for classic Mac OS and
 * Windows): the categories (markers and allele bins), every dye lane with
 * its peak table and labels, the labelled peaks as allele calls, and the
 * results table as Genotyper displayed it. The format is documented in
 * the deck's guide `docs/genotyper-format.md`.
 *
 * A document is a tree of records: `00 02`, a class number, a length, the
 * class name on first use, the body and its child records. A back-reference
 * `00 01` + object number points to an object written earlier. Sample
 * files are not inside: a lane refers to its source file by a Mac alias.
 *
 * Every failure is `Error{kind: "genotf"}`. Damage inside a lane does not
 * fail the document: it is reported in `Document.issues`.
 *
 * @module genotyper
 * @example
 *   import "@skiffyard/genotf/genotyper.j" as genotyper;
 *
 *   def doc as genotyper.Document init genotyper.open("LOH Template & Samples.gta");
 *   for (def lane in $doc.lanes) {
 *       for (def c in $lane.calls) {
 *           io.printf("%s %v %f|prec=2\n", $lane.name, $c.categories, $c.sizeBp);
 *       }
 *   }
 */
use binary;
use convert;
use encoding;
use fs;
use io;
use maps;
use strings;

import "./macalias.j" as macalias;

/** The first 8 bytes of every Genotyper document, as hex. */
export def const MAGIC as string init "0000001000020008";

# record tags
def const TAG_NEW as int init 2;
def const TAG_REF as int init 1;

/**
 * A category: a marker or allele bin, a size range in one or more dyes.
 *
 * @field name {string} its name (`D21S11`, `Marker 1`)
 * @field fromBp {float} the size range's start, base pairs
 * @field toBp {float} the size range's end, base pairs
 * @field dyeMask {int} bit `1 << dye` set for each dye it covers (dye 1 blue = 2, dye 2 green = 4,
 *   dye 3 = 8)
 * @field colour {string} its display colour, `#rrrrggggbbbb` (Mac 16-bit RGB)
 */
export def struct Category {
    name as string,
    fromBp as float,
    toBp as float,
    dyeMask as int,
    colour as string
};

/**
 * One row of a lane's peak table.
 *
 * @field row {int} its row, from 0
 * @field scan {int} the apex scan
 * @field startScan {int} the first scan of the peak
 * @field endScan {int} the last scan of the peak
 * @field height {int} its height, RFU
 * @field area {int} its area
 * @field sizeBp {float} its size, base pairs
 */
export def struct Peak {
    row as int,
    scan as int,
    startScan as int,
    endScan as int,
    height as int,
    area as int,
    sizeBp as float
};

/**
 * A label Genotyper put on a peak.
 *
 * @field scan {int} the scan the label names (offset from the peak table's in lanes of GeneScan
 *   results files)
 * @field peakRow {int} the row of its peak in the lane's peak table
 * @field sizeBp {float} the peak's size, base pairs
 * @field kind {string} `"category"`, `"size"`, `"height"`, or the kind's number
 * @field text {string} the label as displayed (`"90.43"`, `"576"`, `"NAM"`)
 */
export def struct Label {
    scan as int,
    peakRow as int,
    sizeBp as float,
    kind as string,
    text as string
};

/**
 * A labelled peak: an allele call.
 *
 * @field peakRow {int} its row in the lane's peak table
 * @field sizeBp {float} its size, base pairs
 * @field height {int} its height, RFU
 * @field area {int} its area
 * @field scan {int} its apex scan
 * @field categories {list of string} the categories of the lane's dye whose range holds its size,
 *   document order (overlapping categories are normal)
 * @field labels {list of string} its labels' texts, document order
 */
export def struct Call {
    peakRow as int,
    sizeBp as float,
    height as int,
    area as int,
    scan as int,
    categories as list of string,
    labels as list of string
};

/**
 * One dye lane of one sample.
 *
 * @field index {int} its position in the document, from 1
 * @field number {int} its lane or capillary number on the run
 * @field dye {int} its dye, from 1 (blue)
 * @field name {string} its name (the sample's name as Genotyper shows it)
 * @field info {string} a second text, often empty (a run or project code)
 * @field sourceFile {string} the sample or results file it came from
 * @field sourcePath {string} that file's full classic Mac path, `""` when the alias has none
 * @field sourceType {string} that file's type code (`FSAm` sample, `RSLT` results)
 * @field peaks {list of Peak} its peak table
 * @field labels {list of Label} its labels
 * @field calls {list of Call} its labelled peaks
 */
export def struct Lane {
    index as int,
    number as int,
    dye as int,
    name as string,
    info as string,
    sourceFile as string,
    sourcePath as string,
    sourceType as string,
    peaks as list of Peak,
    labels as list of Label,
    calls as list of Call
};

/**
 * A decoded Genotyper document.
 *
 * @field byteOrder {string} the byte order of its class numbers: `"be"` (Mac), `"le"` (some
 *   Windows-saved files); everything else is big-endian either way
 * @field records {int} the number of records in it
 * @field categories {list of Category} its categories
 * @field lanes {list of Lane} its dye lanes
 * @field table {list of list of string} its results table as displayed, header row first; empty
 *   when it has none
 * @field issues {list of string} what could not be read; empty for a clean document
 */
export def struct Document {
    byteOrder as string,
    records as int,
    categories as list of Category,
    lanes as list of Lane,
    table as list of list of string,
    issues as list of string
};

# The categories as plain lists, built once per document: looping over the
# Category structs would copy each one for every call.
def struct Cats {
    names as list of string,
    fromBp as list of float,
    toBp as list of float,
    masks as list of int,
    byDye as map of int to list of int
};

# What a lane takes from its source record.
def struct Source {
    file as string,
    path as string,
    type as string
};

# The record table, in write order.
def struct Walk {
    order as string,
    cls as list of string,
    start as list of int,
    body as list of int,
    end as list of int,
    objIndex as list of int,
    names as map of int to string
};

/**
 * Whether bytes start like a Genotyper document.
 *
 * @param data {bytes} the bytes
 * @return {bool} true when the first 8 bytes are `MAGIC` and a record follows
 */
export func isDocument(data as bytes) as bool {
    return len($data) >= 18 and encoding.toText("hex", $data[0..8]) == MAGIC;
}

/**
 * Decode a Genotyper document.
 *
 * @param data {bytes} the document
 * @return {Document} what it holds
 * @throws {Error} kind "genotf" when the bytes are no Genotyper document
 * @example
 *   def doc as genotyper.Document init genotyper.read(fs.readBytes("Trisomy.gta"));
 */
export func read(data as bytes) as Document {
    if (not isDocument($data)) {
        throw Error{kind: "genotf", message: "not a Genotyper document: the first 8 bytes differ"};
    }
    def w as Walk init Walk{
        order: "be",
        cls: [],
        start: [],
        body: [],
        end: [],
        objIndex: [],
        names: {}
    };
    # class numbers are little-endian in some Windows-saved files: byte 10
    # is then the low byte
    if ($data[10] != 0) {
        $w.order = "le";
    }
    $w = walk($w, $data, 8, len($data));
    def doc as Document init Document{
        byteOrder: $w.order,
        records: len($w.cls),
        categories: [],
        lanes: [],
        table: [],
        issues: []
    };
    $doc = categories($doc, $w, $data);
    $doc = lanes($doc, $w, $data);
    $doc = table($doc, $w, $data);
    return $doc;
}

/**
 * Read and decode a Genotyper document.
 *
 * @param path {string} the file
 * @return {Document} what it holds
 * @throws {Error} kind "genotf" when the file is no Genotyper document; reading it can throw as
 *   `fs.readBytes` does
 */
export func open(path as string) as Document {
    return read(fs.readBytes($path));
}

# A pstring, Mac OS Roman, inside a record that ends at `stop`.
func pstr(data as bytes, at as int, stop as int) {
    need($at, 1, $stop);
    def n as int init $data[$at];
    need($at + 1, $n, $stop);
    return encoding.decode("macintosh", $data[$at + 1..$at + 1 + $n]);
}

# Refuse a read of `size` bytes at `at` that runs past its record's end.
# `stop` never exceeds the data: every record ends inside it.
func need(at as int, size as int, stop as int) {
    if ($at < 0 or $at + $size > $stop) {
        throw Error{
            kind: "genotf",
            message: "a record's data at byte {$at} runs past its end at byte {$stop}"
        };
    }
}

# A big-endian unsigned integer inside a record.
func uint(data as bytes, at as int, size as int, stop as int) {
    need($at, $size, $stop);
    return binary.readUint("be", $data, $at, $size);
}

# A big-endian IEEE 754 number inside a record; NaN or infinity is a corrupt
# record (the exponent's bits all set).
func real(data as bytes, at as int, size as int, stop as int) {
    need($at, $size, $stop);
    def bits as int init binary.readInt("be", $data, $at, $size);
    def special as bool init ($bits >> 23) & 0xFF == 0xFF;
    if ($size == 8) {
        $special = ($bits >> 52) & 0x7FF == 0x7FF;
    }
    if ($special) {
        throw Error{kind: "genotf", message: "a record holds no number at byte {$at}"};
    }
    return binary.readFloat("be", $data, $at, $size);
}

# Whether a class name starts at `at`: T, then letters and digits.
func isClassName(data as bytes, at as int, n as int) {
    if ($n < 2 or $n > 63 or $data[$at] != 0x54) {
        return false;
    }
    for (def i in 1..$n) {
        def c as int init $data[$at + $i];
        def alnum as bool init ($c >= 0x30 and $c <= 0x39) or ($c >= 0x41 and $c <= 0x5A) or
            ($c >= 0x61 and $c <= 0x7A);
        if (not $alnum) {
            return false;
        }
    }
    return true;
}

# Find the records in [begin, stop) and their children, depth first: the
# order Genotyper wrote them, which numbers the objects. TLabel records take
# no object number.
func walk(w as Walk, data as bytes, begin as int, stop as int) {
    def tag as bytes init encoding.fromText("hex", "0002");
    def p as int init $begin;
    while ($p + 11 <= $stop) {
        def at as int init binary.indexOf($data, $tag, $p, $stop);
        if ($at < 0 or $at + 11 > $stop) {
            return $w;
        }
        def cid as int init binary.readUint($w.order, $data, $at + 2, 4);
        def ln as int init binary.readUint("be", $data, $at + 6, 4);
        def end as int init $at + 6 + $ln;
        def n as int init $data[$at + 10];
        def ok as bool init $cid > 0 and $cid < 65536 and $ln >= 5 and $end <= $stop and
            $at + 11 + $n <= $end;
        if ($ok and $n > 0) {
            $ok = isClassName($data, $at + 11, $n);
        } elseif ($ok) {
            $ok = maps.has($w.names, $cid);
        }
        if (not $ok) {
            $p = $at + 1;
            continue;
        }
        if ($n > 0) {
            $w.names[$cid] = encoding.decode("macintosh", $data[$at + 11..$at + 11 + $n]);
        }
        def cls as string init $w.names[$cid];
        $w.cls[] = $cls;
        $w.start[] = $at;
        $w.body[] = $at + 11 + $n;
        $w.end[] = $end;
        if ($cls != "TLabel") {
            $w.objIndex[] = len($w.cls) - 1;
        }
        # a trace is plain data; a lane's fields and peak table are stepped
        # over (a peak row can look like a record header)
        if ($cls == "TDatDyeLane") {
            $w = walkLane($w, $data, $at + 11 + $n, $end);
        } elseif ($cls != "TArrayShort") {
            $w = walk($w, $data, $at + 11 + $n, $end);
        }
        $p = $end;
    }
    return $w;
}

# A lane's body: its source (a new record or a back-reference), the lane
# fields and peak table, then its child records.
func walkLane(w as Walk, data as bytes, body as int, stop as int) {
    def after as int init $body + 12;
    if (uint($data, $body + 6, 2, $stop) == TAG_NEW) {
        $after = $body + 12 + uint($data, $body + 12, 4, $stop);
        need($body + 6, $after - $body - 6, $stop);
        $w = walk($w, $data, $body + 6, $after);
    }
    def next as int init peakTableEnd($data, $after, $stop);
    if ($next < 0) {
        $next = $after;
    }
    $w = walk($w, $data, $next, $stop);
    return $w;
}

# Where the peak table of a lane ends, given where its fields start; -1
# when the fields do not hold together. The fields: u32, lane number, dye,
# 12 bytes, then two texts (a flag, a u32 size, a pstring), 2 bytes, the
# table's byte size and the rows.
func tableAt(data as bytes, after as int, stop as int) {
    if ($after + 30 > $stop) {
        return -1;
    }
    def infoAt as int init $after + 25 + binary.readUint("be", $data, $after + 21, 4);
    if ($infoAt + 5 > $stop) {
        return -1;
    }
    def p as int init $infoAt + 5 + binary.readUint("be", $data, $infoAt + 1, 4) + 2;
    if ($p + 4 > $stop) {
        return -1;
    }
    def plen as int init binary.readUint("be", $data, $p, 4);
    if ($plen % 30 != 0 or $p + 4 + $plen > $stop) {
        return -1;
    }
    return $p;
}

func peakTableEnd(data as bytes, after as int, stop as int) {
    def p as int init tableAt($data, $after, $stop);
    if ($p < 0) {
        return -1;
    }
    return $p + 4 + binary.readUint("be", $data, $p, 4);
}

# The categories: every TDatCategory record.
func categories(doc as Document, w as Walk, data as bytes) {
    for (def i in 0..len($w.cls)) {
        if ($w.cls[$i] != "TDatCategory") {
            continue;
        }
        def b as int init $w.body[$i];
        def stop as int init $w.end[$i];
        def name as string init pstr($data, $b + 6, $stop);
        def q as int init $b + 7 + $data[$b + 6];
        need($q + 34, 6, $stop);
        $doc.categories[] = Category{
            name: $name,
            fromBp: real($data, $q + 1, 8, $stop),
            toBp: real($data, $q + 9, 8, $stop),
            dyeMask: uint($data, $q + 17, 2, $stop),
            colour: "#" + encoding.toText("hex", $data[$q + 34..$q + 40])
        };
    }
    return $doc;
}

func catsOf(doc as Document) {
    def cats as Cats init Cats{names: [], fromBp: [], toBp: [], masks: [], byDye: {}};
    for (def c in $doc.categories) {
        $cats.names[] = $c.name;
        $cats.fromBp[] = $c.fromBp;
        $cats.toBp[] = $c.toBp;
        $cats.masks[] = $c.dyeMask;
    }
    # each dye's categories, by index: a lane compares only those
    for (def dye in 0..16) {
        def mine as list of int init [];
        for (def k in 0..len($cats.masks)) {
            if (($cats.masks[$k] >> $dye) & 1 == 1) {
                $mine[] = $k;
            }
        }
        $cats.byDye[$dye] = $mine;
    }
    return $cats;
}

# The categories of a dye whose range holds a size.
func categoriesOf(cats as Cats, size as float, dye as int) {
    def out as list of string init [];
    if (not maps.has($cats.byDye, $dye)) {
        return $out;
    }
    for (def k in $cats.byDye[$dye]) {
        if ($size >= $cats.fromBp[$k] and $size <= $cats.toBp[$k]) {
            $out[] = $cats.names[$k];
        }
    }
    return $out;
}

# The lanes: every TDatDyeLane record, with its peaks, labels and calls.
func lanes(doc as Document, w as Walk, data as bytes) {
    def cats as Cats init catsOf($doc);
    # each source record is read once: any number of lanes can refer to it
    def sources as map of int to Source init {};
    for (def i in 0..len($w.cls)) {
        if ($w.cls[$i] == "TDatDyeLane") {
            def at as int init sourceAt($w, $data, $i);
            if ($at >= 0 and not maps.has($sources, $at)) {
                $sources[$at] = sourceOf($w, $data, $at);
            }
            def from as Source init Source{file: "", path: "", type: ""};
            if ($at >= 0) {
                $from = $sources[$at];
            }
            $doc = lane($doc, $w, $data, $i, $cats, $from);
        }
    }
    return $doc;
}

# The record index of lane record `i`'s source: the record right inside it,
# or the one its back-reference names; -1 when there is none.
func sourceAt(w as Walk, data as bytes, i as int) {
    def b as int init $w.body[$i];
    def stop as int init $w.end[$i];
    def tag as int init uint($data, $b + 6, 2, $stop);
    if ($tag == TAG_NEW) {
        # the next record is the source only when it starts here
        if ($i + 1 < len($w.cls) and $w.start[$i + 1] == $b + 6) {
            return $i + 1;
        }
    } elseif ($tag == TAG_REF) {
        def ref as int init uint($data, $b + 8, 4, $stop);
        if ($ref >= 1 and $ref <= len($w.objIndex)) {
            return $w.objIndex[$ref - 1];
        }
    }
    return -1;
}

# The file a source record names. Its body: u16, type and creator, 2 bytes,
# u32 alias size at 14, the alias at 18.
func sourceOf(w as Walk, data as bytes, src as int) {
    def alias as int init $w.body[$src] + 18;
    if (macalias.isAlias($data, $alias)) {
        def a as macalias.Alias init macalias.read($data, $alias);
        return Source{file: $a.fileName, path: $a.path, type: $a.fileType};
    }
    # a record the fixed layout does not fit: its path, if any
    def found as string init macalias.findPath($data, $w.body[$src], $w.end[$src]);
    def parts as list of string init strings.split($found, ":");
    return Source{file: $parts[len($parts) - 1], path: $found, type: ""};
}

func lane(doc as Document, w as Walk, data as bytes, i as int, cats as Cats, from as Source) {
    def b as int init $w.body[$i];
    def stop as int init $w.end[$i];
    def l as Lane init Lane{
        index: len($doc.lanes) + 1,
        number: 0,
        dye: 0,
        name: "",
        info: "",
        sourceFile: $from.file,
        sourcePath: $from.path,
        sourceType: $from.type,
        peaks: [],
        labels: [],
        calls: []
    };
    # the lane fields follow the source: a new record, or a back-reference
    def after as int init $b + 12;
    if (uint($data, $b + 6, 2, $stop) == TAG_NEW) {
        $after = $b + 12 + uint($data, $b + 12, 4, $stop);
        if ($i + 1 >= len($w.cls) or $w.start[$i + 1] != $b + 6) {
            $doc.issues[] = io.sprintf("lane %d: its source record does not decode", $l.index);
        }
    }
    def p as int init tableAt($data, $after, $stop);
    if ($p >= 0) {
        $l.number = uint($data, $after + 4, 2, $stop);
        $l.dye = uint($data, $after + 6, 2, $stop);
    }
    if ($p < 0) {
        $doc.issues[] = io.sprintf(
            "lane %d: its fields or peak table do not fit the record",
            $l.index);
        $doc.lanes[] = $l;
        return $doc;
    }
    $l.name = pstr($data, $after + 25, $stop);
    $l.info = pstr($data, $after + 30 + uint($data, $after + 21, 4, $stop), $stop);
    def rows as int init binary.readUint("be", $data, $p, 4) // 30;
    for (def r in 0..$rows) {
        def at as int init $p + 4 + 30 * $r;
        $l.peaks[] = Peak{
            row: $r,
            scan: binary.readUint("be", $data, $at, 4),
            startScan: binary.readUint("be", $data, $at + 4, 4),
            endScan: binary.readUint("be", $data, $at + 8, 4),
            height: binary.readUint("be", $data, $at + 16, 2),
            area: binary.readUint("be", $data, $at + 18, 4),
            sizeBp: real($data, $at + 26, 4, $stop)
        };
    }
    # labels: TLabel records inside the lane; calls group them by peak row
    def order as list of int init [];
    def texts as map of int to list of string init {};
    def sizes as map of int to float init {};
    for (def j in $i + 1..len($w.cls)) {
        if ($w.start[$j] >= $stop) {
            break;
        }
        if ($w.cls[$j] != "TLabel") {
            continue;
        }
        def lb as int init $w.body[$j];
        def lend as int init $w.end[$j];
        def text as string init pstr($data, $lb + 18, $lend);
        def n as int init $data[$lb + 18];
        def label as Label init Label{
            scan: uint($data, $lb + 12, 4, $lend),
            peakRow: uint($data, $lb + 22 + $n, 4, $lend),
            sizeBp: real($data, $lb + 3, 8, $lend),
            kind: kindName(uint($data, $lb + 16, 2, $lend)),
            text: $text
        };
        $l.labels[] = $label;
        if ($label.peakRow >= $rows) {
            $doc.issues[] = io.sprintf(
                "lane %d (%s): label %s names peak row %d of %d",
                $l.index,
                $l.name,
                $label.text,
                $label.peakRow,
                $rows);
            continue;
        }
        if (not maps.has($texts, $label.peakRow)) {
            $order[] = $label.peakRow;
            $texts[$label.peakRow] = [];
            # the first label's size: a double, exact (the table holds a float)
            $sizes[$label.peakRow] = $label.sizeBp;
        }
        $texts[$label.peakRow][] = $label.text;
    }
    for (def row in $order) {
        $l.calls[] = Call{
            peakRow: $row,
            sizeBp: $sizes[$row],
            height: $l.peaks[$row].height,
            area: $l.peaks[$row].area,
            scan: $l.peaks[$row].scan,
            categories: categoriesOf($cats, $sizes[$row], $l.dye),
            labels: $texts[$row]
        };
    }
    $doc.lanes[] = $l;
    return $doc;
}

func kindName(kind as int) {
    match ($kind) {
        when 0 { return "category"; }
        when 4 { return "size"; }
        when 5 { return "height"; }
    }
    return convert.toString($kind);
}

# The results table: TDatTableRow records, as many cells each as the last
# TColumnInfoList has TColumnInfo records (macro steps carry setups of
# their own).
func table(doc as Document, w as Walk, data as bytes) {
    def columns as int init 0;
    def listEnd as int init -1;
    for (def i in 0..len($w.cls)) {
        if ($w.cls[$i] == "TColumnInfoList") {
            $columns = 0;
            $listEnd = $w.end[$i];
        } elseif ($w.cls[$i] == "TColumnInfo" and $w.start[$i] < $listEnd) {
            $columns = $columns + 1;
        }
    }
    if ($columns == 0) {
        return $doc;
    }
    for (def i in 0..len($w.cls)) {
        if ($w.cls[$i] != "TDatTableRow") {
            continue;
        }
        def at as int init $w.body[$i] + 7;
        def cells as list of string init [];
        for (def c in 0..$columns) {
            if ($at >= $w.end[$i]) {
                break;
            }
            $cells[] = pstr($data, $at, $w.end[$i]);
            $at = $at + 2 + $data[$at];
        }
        $doc.table[] = $cells;
    }
    return $doc;
}
