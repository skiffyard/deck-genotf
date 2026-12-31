# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * Classic Mac OS alias records (the Alias Manager's `AliasRecord`, version
 * 2): how Genotyper documents and GeneScan projects refer to their sample
 * files. An alias names a file by volume, folder IDs and name, and usually
 * carries extras such as the full path.
 *
 * Fixed part, offsets from the record's start: user type (4), record size
 * (2), version 2 (2), kind (2, 0 = file), volume name (Str27 in 28 bytes),
 * volume creation date (4), file system (2), drive type (2), parent folder
 * ID (4), file name (Str63 in 64 bytes, at 50), file number (4), file
 * creation date (4), file type (4, at 122), creator (4, at 126), then
 * levels, volume attributes and reserved bytes up to 150. Extras follow:
 * a signed `u16` type, a `u16` length, the data padded to even length,
 * until type -1. Type 0 is the parent folder's name, type 2 the full path.
 *
 * Text is Mac OS Roman. A record written by a Windows port of the software
 * keeps its fixed fields little-endian: the version field tells, and the
 * extras are read in whichever order fits.
 *
 * Every failure is `Error{kind: "genotf"}`.
 *
 * @module macalias
 * @example
 *   import "@skiffyard/genotf/macalias.j" as macalias;
 *
 *   def a as macalias.Alias init macalias.read($data, $at);
 *   io.printf("%s (%s)\n", $a.fileName, $a.path);
 */
use binary;
use encoding;
use io;

/** Bytes of an alias record's fixed part, before the extras. */
export def const FIXED_SIZE as int init 150;

/**
 * A decoded alias record.
 *
 * @field size {int} the record's size in bytes
 * @field kind {int} 0 for a file, 1 for a folder
 * @field volume {string} the volume's name
 * @field fileName {string} the target's name; leading control characters removed (classic Mac names
 *   may begin with one)
 * @field fileType {string} the target's file type, four characters (`RSLT`, `FSAm`); `""` when not
 *   text
 * @field creator {string} the target's creator code, four characters (`ABI2`); `""` when not text
 * @field folder {string} the parent folder's name (extra type 0); `""` without it
 * @field path {string} the full path, folders separated by `:` (extra type 2); `""` without it
 * @field byteOrder {string} `"be"` (Mac) or `"le"` (a Windows port's fixed fields)
 */
export def struct Alias {
    size as int,
    kind as int,
    volume as string,
    fileName as string,
    fileType as string,
    creator as string,
    folder as string,
    path as string,
    byteOrder as string
};

/**
 * Whether an alias record starts at a position: version 2 in either byte
 * order, a plausible size inside the bytes, a volume name that fits.
 *
 * @param data {bytes} the bytes
 * @param at {int} the position
 * @return {bool} whether an alias record starts there
 */
export func isAlias(data as bytes, at as int) as bool {
    return orderAt($data, $at) != "";
}

/**
 * Read the alias record at a position.
 *
 * @param data {bytes} the bytes holding it
 * @param at {int} where the record starts
 * @return {Alias} the alias
 * @throws {Error} kind "genotf" when no alias record starts there
 * @example
 *   def a as macalias.Alias init macalias.read($data, $at);
 */
export func read(data as bytes, at as int) as Alias {
    def order as string init orderAt($data, $at);
    if ($order == "") {
        throw Error{kind: "genotf", message: io.sprintf("no Mac alias record at byte %d", $at)};
    }
    def size as int init binary.readUint($order, $data, $at + 4, 2);
    def a as Alias init Alias{
        size: $size,
        kind: binary.readUint($order, $data, $at + 8, 2),
        volume: pstr($data, $at + 10, 27),
        fileName: stripLeadingControls(pstr($data, $at + 50, 63)),
        fileType: osType($data, $at + 122),
        creator: osType($data, $at + 126),
        folder: "",
        path: "",
        byteOrder: $order
    };
    def stop as int init $at + $size;
    for (def o in [$order, otherOrder($order)]) {
        if (extrasFit($data, $at + FIXED_SIZE, $stop, $o)) {
            $a.folder = extra($data, $at + FIXED_SIZE, $stop, $o, 0);
            $a.path = extra($data, $at + FIXED_SIZE, $stop, $o, 2);
            break;
        }
    }
    return $a;
}

/**
 * The full path inside bytes that hold an alias the fixed layout does not
 * fit (Windows ports of the software wrote such records): the last tagged
 * extra of type 2 (`00 02`, a `u16` length, text) whose text is printable
 * and contains a `:`.
 *
 * @param data {bytes} the bytes
 * @param from {int} where to start looking
 * @param stop {int} where to stop
 * @return {string} the path, `""` when none is found
 */
export func findPath(data as bytes, from as int, stop as int) as string {
    def found as string init "";
    if ($stop - $from < 4) {
        return $found;
    }
    for (def k in $from..$stop - 4) {
        if ($data[$k] != 0 or $data[$k + 1] != 2) {
            continue;
        }
        def n as int init binary.readUint("be", $data, $k + 2, 2);
        if ($n < 3 or $k + 4 + $n > $stop) {
            continue;
        }
        def printable as bool init true;
        def colon as bool init false;
        # in place: a copy per candidate would make the scan quadratic
        for (def i in $k + 4..$k + 4 + $n) {
            def c as int init $data[$i];
            if ($c < 0x20 or $c == 0x7F) {
                $printable = false;
                break;
            }
            if ($c == 0x3A) {
                $colon = true;
            }
        }
        if ($printable and $colon) {
            $found = encoding.decode("macintosh", $data[$k + 4..$k + 4 + $n]);
        }
    }
    return $found;
}

# The byte order of an alias record at `at`, "" when there is none.
func orderAt(data as bytes, at as int) {
    if ($at < 0 or $at + FIXED_SIZE > len($data)) {
        return "";
    }
    for (def order in ["be", "le"]) {
        def size as int init binary.readUint($order, $data, $at + 4, 2);
        def version as int init binary.readUint($order, $data, $at + 6, 2);
        def kind as int init binary.readUint($order, $data, $at + 8, 2);
        def volume as int init $data[$at + 10];
        def fits as bool init $size >= FIXED_SIZE and $at + $size <= len($data);
        if ($version == 2 and $kind <= 1 and $volume <= 27 and $fits) {
            return $order;
        }
    }
    return "";
}

func otherOrder(order as string) {
    if ($order == "be") {
        return "le";
    }
    return "be";
}

# Whether the extras from `from` parse cleanly up to type -1 within `stop`.
func extrasFit(data as bytes, from as int, stop as int, order as string) {
    def p as int init $from;
    while ($p + 4 <= $stop) {
        def type as int init binary.readInt($order, $data, $p, 2);
        def n as int init binary.readUint($order, $data, $p + 2, 2);
        if ($type == -1) {
            return true;
        }
        if ($type < -1 or $type > 64 or $p + 4 + $n > $stop) {
            return false;
        }
        $p = $p + 4 + $n + $n % 2;
    }
    return false;
}

# The text of the extra of a type, "" without it.
func extra(data as bytes, from as int, stop as int, order as string, wanted as int) {
    def p as int init $from;
    while ($p + 4 <= $stop) {
        def type as int init binary.readInt($order, $data, $p, 2);
        def n as int init binary.readUint($order, $data, $p + 2, 2);
        if ($type == -1) {
            return "";
        }
        if ($type == $wanted) {
            return encoding.decode("macintosh", $data[$p + 4..$p + 4 + $n]);
        }
        $p = $p + 4 + $n + $n % 2;
    }
    return "";
}

# A pstring of at most `max` characters, Mac OS Roman.
func pstr(data as bytes, at as int, max as int) {
    def n as int init $data[$at];
    if ($n > $max) {
        $n = $max;
    }
    return encoding.decode("macintosh", $data[$at + 1..$at + 1 + $n]);
}

# A four-character code as text, "" when it is not printable.
func osType(data as bytes, at as int) {
    for (def i in 0..4) {
        if ($data[$at + $i] < 0x20 or $data[$at + $i] == 0x7F) {
            return "";
        }
    }
    return encoding.decode("macintosh", $data[$at..$at + 4]);
}

func stripLeadingControls(s as string) {
    def k as int init 0;
    while ($k < len($s) and $s[$k..$k + 1] < " ") {
        $k = $k + 1;
    }
    return $s[$k..];
}
