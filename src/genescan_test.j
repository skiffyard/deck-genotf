# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * White-box tests of genescan.j: jennifer test src/genescan_test.j
 *
 * The documents are built here as ABIF bytes with the irregularities the
 * real ones have: an entry of 0 elements holding data, a tag name with a
 * Mac OS Roman letter, `SFIn` numbered from 2.
 */
use strings;
use testing;

/**
 * Bytes from hex, spaces ignored.
 *
 * @param s {string} the hex
 * @return {bytes} the bytes
 */
func hx(s as string) {
    return encoding.fromText("hex", strings.replace($s, " ", ""));
}

/**
 * A big-endian unsigned number.
 *
 * @param v {int} the value
 * @param size {int} bytes
 * @return {bytes} the bytes
 */
func num(v as int, size as int) {
    return binary.fromUint("be", $v, $size);
}

/**
 * A pstring, Mac OS Roman.
 *
 * @param s {bytes} the text's bytes
 * @return {bytes} the pstring
 */
func ps(s as bytes) {
    return binary.concat(num(len($s), 1), $s);
}

/**
 * Mac OS Roman bytes of text.
 *
 * @param s {string} the text
 * @return {bytes} the bytes
 */
func mac(s as string) {
    return encoding.encode("macintosh", $s);
}

/**
 * One ABIF directory entry and its data.
 *
 * @field name {bytes} the four name bytes
 * @field number {int} the tag number
 * @field type {int} the element type
 * @field size {int} the element size
 * @field count {int} the element count as written (may disagree with the data)
 * @field data {bytes} the data
 */
def struct Tag {
    name as bytes,
    number as int,
    type as int,
    size as int,
    count as int,
    data as bytes
};

/**
 * A char tag (type 2) whose count matches its data.
 *
 * @param name {string} the name
 * @param number {int} the number
 * @param data {bytes} the data
 * @return {Tag} the tag
 */
func chars(name as string, number as int, data as bytes) {
    return Tag{
        name: encoding.encode("utf-8", $name),
        number: $number,
        type: 2,
        size: 1,
        count: len($data),
        data: $data
    };
}

/**
 * A short tag.
 *
 * @param name {string} the name
 * @param number {int} the number
 * @param v {int} the value
 * @return {Tag} the tag
 */
func short(name as string, number as int, v as int) {
    return Tag{
        name: encoding.encode("utf-8", $name),
        number: $number,
        type: 4,
        size: 2,
        count: 1,
        data: num($v, 2)
    };
}

/**
 * A pString tag.
 *
 * @param name {string} the name
 * @param number {int} the number
 * @param text {bytes} the text's bytes
 * @return {Tag} the tag
 */
func pTag(name as string, number as int, text as bytes) {
    def d as bytes init ps($text);
    return Tag{
        name: encoding.encode("utf-8", $name),
        number: $number,
        type: 18,
        size: 1,
        count: len($d),
        data: $d
    };
}

/**
 * An ABIF file: 128-byte header, data, directory.
 *
 * @param tags {list of Tag} the entries
 * @return {bytes} the file
 */
func abifFile(tags as list of Tag) {
    def data as list of bytes init [];
    def at as int init 128;
    def entries as list of bytes init [];
    for (def t in $tags) {
        def where as bytes init binary.make(4);
        if (len($t.data) > 4) {
            $where = num($at, 4);
            $data[] = $t.data;
            $at = $at + len($t.data);
        } else {
            $where = binary.concat($t.data, binary.make(4 - len($t.data)));
        }
        $entries[] = binary.join([
            $t.name,
            num($t.number, 4),
            num($t.type, 2),
            num($t.size, 2),
            num($t.count, 4),
            num(len($t.data), 4),
            $where,
            binary.make(4)
        ]);
    }
    # "ABIF", version 1.01, then the directory's own entry (name, number,
    # type 1023, element size 28, count, size, offset, handle), padded to 128
    def header as bytes init binary.join([
        encoding.encode("utf-8", "ABIF"),
        hx("0065"),
        encoding.encode("utf-8", "tdir"),
        num(1, 4),
        num(1023, 2),
        num(28, 2),
        num(len($tags), 4),
        num(28 * len($tags), 4),
        num($at, 4),
        binary.make(4),
        binary.make(94)
    ]);
    return binary.join([$header, binary.join($data), binary.join($entries)]);
}

/**
 * A sheet column: a u16 count, then pstrings.
 *
 * @param cells {list of bytes} the cells' bytes
 * @return {bytes} the column
 */
func columnOf(cells as list of bytes) {
    def parts as list of bytes init [num(len($cells), 2)];
    for (def c in $cells) {
        $parts[] = ps($c);
    }
    return binary.join($parts);
}

/**
 * A column definition with its code at offset 16.
 *
 * @param code {string} the code
 * @return {bytes} the definition
 */
func definition(code as string) {
    return binary.join([hx("0000 0003 0000 0002 0000 0001 0000 0038"), mac($code), binary.make(8)]);
}

/**
 * The sheet tags: 2 rows, 3 columns, a NAME of 0 elements holding data.
 *
 * @return {list of Tag} the tags
 */
func sheetTags() {
    def name as bytes init binary.concat(hx("0d"), mac("Sheet 28.01. µL"));
    return [
        short("SSSz", 1, 2),
        short("SSSz", 2, 3),
        Tag{
            name: encoding.encode("utf-8", "NAME"),
            number: 1,
            type: 2,
            size: 1,
            count: 0,
            data: $name
        },
        chars("SSTx", 1, columnOf([binary.concat(hx("0a"), mac("A1 µ")), mac("B1")])),
        chars("SSTx", 2, columnOf([mac("Sample A"), mac("")])),
        chars("SSTx", 3, columnOf([mac("ok")])),
        chars("SCFD", 1, definition("SmIn")),
        chars("SCFD", 2, definition("SSNM")),
        chars("SCFD", 3, definition("µG°C"))
    ];
}

func testASampleSheet() {
    def b as bytes init abifFile(sheetTags());
    testing.assertEqual(kindOf($b), "sample-sheet");
    def s as Sheet init readSheet($b);
    testing.assertEqual($s.name, "Sheet 28.01. µL");
    testing.assertEqual($s.codes, ["SmIn", "SSNM", "µG°C"]);
    testing.assertEqual($s.rows, [["A1 µ", "Sample A", "ok"], ["B1", "", ""]]);
}

func testAnInjectionList() {
    def tags as list of Tag init sheetTags();
    $tags[] = pTag("SMPL", 1, binary.concat(hx("0a"), mac("Sample A")));
    $tags[] = pTag("SMPL", 2, mac("B1"));
    $tags[] = pTag("CMNT", 2, mac("second"));
    $tags[] = pTag("CMNT", 1, mac("first"));
    # a tag name with a Mac OS Roman letter, as 310 injection lists have
    $tags[] = Tag{name: hx("53885072"), number: 1, type: 4, size: 2, count: 1, data: num(7, 2)};
    def b as bytes init abifFile($tags);
    testing.assertEqual(kindOf($b), "injection-list");
    def l as InjectionList init readInjectionList($b);
    testing.assertEqual($l.samples, ["Sample A", "B1"]);
    testing.assertEqual($l.comments, ["first", "second"]);
    testing.assertEqual(len($l.sheet.rows), 2);
    testing.assertThrowsArgs("readInjectionList", [abifFile(sheetTags())], "genotf");
}

/**
 * A Mac alias of a sample file (version 2, big-endian), with a path.
 *
 * @param name {bytes} the file name's bytes
 * @return {bytes} the alias
 */
func aliasOf(name as bytes) {
    def p as bytes init mac("Disk:Run:28.01.:" + "sample");
    def tail as bytes init binary.join([
        num(2, 2),
        num(len($p), 2),
        $p,
        binary.make(len($p) % 2),
        hx("ffff 0000")
    ]);
    return binary.join([
        binary.make(4),
        num(150 + len($tail), 2),
        num(2, 2),
        num(0, 2),
        ps(mac("Disk")),
        binary.make(23),
        binary.make(12),
        ps($name),
        binary.make(63 - len($name)),
        binary.make(8),
        hx("8c465341"),
        mac("GSA "),
        binary.make(20),
        $tail
    ]);
}

func testAProject() {
    def tags as list of Tag init [short("NumF", 1, 2)];
    def n as int init 2;
    for (def name in [binary.concat(hx("0a"), mac("1-290100")), mac("2-290100")]) {
        def d as bytes init binary.concat(binary.make(22), aliasOf($name));
        $tags[] = Tag{
            name: encoding.encode("utf-8", "SFIn"),
            number: $n,
            type: 1024,
            size: len($d),
            count: 1,
            data: $d
        };
        $n = $n + 1;
    }
    $tags[] = Tag{
        name: encoding.encode("utf-8", "PLst"),
        number: 5,
        type: 1024,
        size: 0,
        count: 1,
        data: binary.make(0)
    };
    def b as bytes init abifFile($tags);
    testing.assertEqual(kindOf($b), "project");
    def p as Project init readProject($b);
    testing.assertEqual(len($p.samples), 2);
    testing.assertEqual(
        $p.samples[0],
        SampleFile{
            fileName: "1-290100",
            path: "Disk:Run:28.01.:sample",
            fileType: "åFSA",
            creator: "GSA "
        });
    testing.assertEqual($p.samples[1].fileName, "2-290100");
    testing.assertThrowsArgs("readProject", [abifFile(sheetTags())], "genotf");
}

func testKindsAndRefusals() {
    testing.assertEqual(kindOf(abifFile([short("DATA", 1, 5)])), "sample");
    testing.assertEqual(kindOf(abifFile([short("TUBE", 1, 5)])), "");
    testing.assertThrowsArgs("readSheet", [abifFile([short("DATA", 1, 5)])], "genotf");
    def tags as list of Tag init sheetTags();
    $tags[3] = chars("SSTx", 1, hx("0002 05 4142"));
    testing.assertThrowsArgs("readSheet", [abifFile($tags)], "genotf");
}

func testSheetsLargerThanTheirData() {
    # more rows than the fullest column has cells
    def tags as list of Tag init sheetTags();
    $tags[0] = short("SSSz", 1, 3);
    testing.assertThrowsArgs("readSheet", [abifFile($tags)], "genotf");
    # 100 empty columns of 65,535 stated rows, in 3 KB
    $tags = [short("SSSz", 1, 65535), short("SSSz", 2, 100)];
    for (def c in 1..101) {
        $tags[] = chars("SSTx", $c, columnOf([]));
    }
    testing.assertThrowsArgs("readSheet", [abifFile($tags)], "limit");
    # one row stated, columns that hold more cells than a sheet may have
    $tags = [short("SSSz", 1, 1), short("SSSz", 2, 16)];
    for (def c in 1..17) {
        $tags[] = chars("SSTx", $c, binary.concat(num(65535, 2), binary.make(65535)));
    }
    testing.assertThrowsArgs("readSheet", [abifFile($tags)], "limit");
}
