# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * White-box tests of genotyper.j: jennifer test src/genotyper_test.j
 *
 * Documents are built from bytes here (`sampleDocument`), so the tests need
 * no Genotyper file. With the environment variable GENOTF_SAMPLES naming a
 * folder of the Genotyper 3.7 tutorial documents, `testTutorialDocuments`
 * also checks them; those files are not part of the repository.
 */
use os;
use path;
use testing;
use time;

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
 * An unsigned number as bytes.
 *
 * @param v {int} the value
 * @param size {int} bytes
 * @param order {string} "be" or "le"
 * @return {bytes} the bytes
 */
func num(v as int, size as int, order as string) {
    return binary.fromUint($order, $v, $size);
}

/**
 * A pstring, Mac OS Roman.
 *
 * @param s {string} the text
 * @return {bytes} the length byte and the text
 */
func ps(s as string) {
    def t as bytes init encoding.encode("macintosh", $s);
    return binary.concat(num(len($t), 1, "be"), $t);
}

/**
 * A record: `00 02`, class number, length (from the length field on), class
 * name (`""` after the class's first record), body.
 *
 * @param cid {int} the class number
 * @param name {string} the class name, or ""
 * @param body {bytes} the body and child records
 * @param order {string} the class number's byte order
 * @return {bytes} the record
 */
func rec(cid as int, name as string, body as bytes, order as string) {
    def nm as bytes init ps($name);
    return binary.join([
        hx("0002"),
        num($cid, 4, $order),
        num(4 + len($nm) + len($body), 4, "be"),
        $nm,
        $body
    ]);
}

/**
 * The head of a list record's body.
 *
 * @param code {string} the list's four-character code
 * @param count {int} its item count
 * @return {bytes} the head
 */
func listHead(code as string, count as int) {
    return binary.join([
        hx("0004 0002 0000 0006 0001"),
        encoding.encode("utf-8", $code),
        hx("01"),
        num($count, 4, "be")
    ]);
}

/**
 * A category body.
 *
 * @param name {string} its name
 * @param range {string} hex of its two doubles
 * @param mask {int} its dye mask
 * @return {bytes} the body
 */
func category(name as string, range as string, mask as int) {
    return binary.join([
        hx("0001 0001 0006"),
        ps($name),
        hx("01"),
        hx($range),
        num($mask, 2, "be"),
        binary.make(15),
        hx("0000 64af 11b0"),
        binary.make(20)
    ]);
}

/**
 * A fixed-size Str field of an alias.
 *
 * @param name {bytes} the name's bytes
 * @param room {int} the field's size
 * @return {bytes} the field
 */
func strField(name as bytes, room as int) {
    return binary.join([num(len($name), 1, "be"), $name, binary.make($room - 1 - len($name))]);
}

/**
 * A Mac alias record of a sample file (version 2, big-endian), with a
 * full-path extra when `fullPath` is not empty.
 *
 * @param fileName {bytes} the file name's bytes
 * @param fullPath {string} the full path, or ""
 * @return {bytes} the alias
 */
func sampleAlias(fileName as bytes, fullPath as string) {
    def extras as list of bytes init [];
    def folder as bytes init encoding.encode("macintosh", "Run");
    $extras[] = binary.join([
        num(0, 2, "be"),
        num(len($folder), 2, "be"),
        $folder,
        binary.make(len($folder) % 2)
    ]);
    if ($fullPath != "") {
        def p as bytes init encoding.encode("macintosh", $fullPath);
        $extras[] = binary.join([
            num(2, 2, "be"),
            num(len($p), 2, "be"),
            $p,
            binary.make(len($p) % 2)
        ]);
    }
    $extras[] = hx("ffff 0000");
    def tail as bytes init binary.join($extras);
    return binary.join([
        num(0, 4, "be"),
        num(150 + len($tail), 2, "be"),
        num(2, 2, "be"),
        num(0, 2, "be"),
        strField(encoding.encode("macintosh", "Disk"), 28),
        binary.make(4),
        hx("4244"),
        binary.make(6),
        strField($fileName, 64),
        binary.make(8),
        encoding.encode("utf-8", "FSAmGSA "),
        binary.make(20),
        $tail
    ]);
}

/**
 * A source record body (TFileFragSample) holding an alias.
 *
 * @param alias {bytes} the alias
 * @return {bytes} the body
 */
func source(alias as bytes) {
    return binary.join([
        hx("0002"),
        encoding.encode("utf-8", "FSAmGSA "),
        hx("0101 0000"),
        num(len($alias), 4, "be"),
        $alias
    ]);
}

/**
 * The lane fields and peak table that follow a lane's source.
 *
 * @param number {int} the lane number
 * @param dye {int} the dye
 * @param name {string} the lane name
 * @param rows {bytes} the peak rows
 * @return {bytes} the fields and the table
 */
func laneFields(number as int, dye as int, name as string, rows as bytes) {
    def nm as bytes init ps($name);
    def info as bytes init ps("U19");
    return binary.join([
        num(1, 4, "be"),
        num($number, 2, "be"),
        num($dye, 2, "be"),
        binary.make(12),
        hx("01"),
        num(len($nm), 4, "be"),
        $nm,
        hx("01"),
        num(len($info), 4, "be"),
        $info,
        hx("0101"),
        num(len($rows), 4, "be"),
        $rows
    ]);
}

/**
 * A peak-table row.
 *
 * @param scan {int} apex scan
 * @param height {int} height
 * @param size {string} hex of the size as a 32-bit float
 * @return {bytes} the row
 */
func peakRow(scan as int, height as int, size as string) {
    return binary.join([
        num($scan, 4, "be"),
        num($scan - 5, 4, "be"),
        num($scan + 5, 4, "be"),
        binary.make(4),
        num($height, 2, "be"),
        num(10 * $height, 4, "be"),
        binary.make(4),
        hx($size)
    ]);
}

/**
 * A label body.
 *
 * @param size {string} hex of the size as a double
 * @param scan {int} the scan
 * @param kind {int} 0 category, 4 size, 5 height
 * @param text {string} the label text
 * @param row {int} its peak row
 * @return {bytes} the body
 */
func labelBody(size as string, scan as int, kind as int, text as string, row as int) {
    return binary.join([
        hx("0003 01"),
        hx($size),
        hx("01"),
        num($scan, 4, "be"),
        num($kind, 2, "be"),
        ps($text),
        binary.make(3),
        num($row, 4, "be"),
        binary.make(7)
    ]);
}

/**
 * A trace record.
 *
 * @param o {string} class number byte order
 * @param first {bool} the class's first record
 * @return {bytes} the record
 */
func trace(o as string, first as bool) {
    def name as string init "";
    if ($first) {
        $name = "TArrayShort";
    }
    return rec(
        54,
        $name,
        binary.join([hx("0001 0000 0001 01"), num(8, 4, "be"), hx("0001 0002 0003 0004")]),
        $o);
}

/**
 * The test document: 3 categories, 4 lanes, a results table.
 *
 * Objects in write order: 1 TLstCategory, 2-4 TDatCategory, 5 TLstDyeLane,
 * 6 lane 1, 7 its source S1, 8 trace, 9 TLabelList (its TLabels take no
 * number), 10 lane 2 (refers to 7), 11 trace, 12 TLabelList, 13 lane 3,
 * 14 source S2, 15 trace, 16 TLabelList, 17 lane 4 (refers to 14). Lane 2's
 * peak table holds a row that looks like a record header: counting it
 * would make 14 point elsewhere.
 *
 * @param o {string} the class numbers' byte order
 * @return {bytes} the document
 */
func sampleDocument(o as string) {
    def cats as bytes init binary.join([
        listHead("GnCt", 3),
        rec(29, "TDatCategory", category("Alpha", "4054000000000000 4059000000000000", 2), $o),
        rec(29, "", category("Beta", "4061800000000000 4062c00000000000", 4), $o),
        rec(29, "", category("Gamma", "4055400000000000 4057c00000000000", 2), $o)
    ]);
    def lane1 as bytes init binary.join([
        hx("0001 0000 0006"),
        rec(
            140,
            "TFileFragSample",
            source(sampleAlias(encoding.encode("macintosh", "L01.fsa"), "Disk:Run:L01.fsa")),
            $o),
        laneFields(
            1,
            1,
            "Probe 1",
            binary.join([
                peakRow(380, 576, "42b50000"),
                peakRow(450, 517, "42c00000"),
                peakRow(700, 50, "42f00000")
            ])),
        trace($o, true),
        rec(
            33,
            "TLabelList",
            binary.join([
                listHead("GnLb", 3),
                rec(37, "TLabel", labelBody("4056a00000000000", 380, 4, "90.50", 0), $o),
                rec(37, "", labelBody("4056a00000000000", 380, 5, "576", 0), $o),
                rec(37, "", labelBody("4058000000000000", 450, 4, "96.00", 1), $o)
            ]),
            $o)
    ]);
    # a row whose bytes read as `00 02`, class 54, length 10, no name
    def fake as bytes init binary.join([hx("0002 0000 0036 0000 000a 0000"), binary.make(18)]);
    def lane2 as bytes init binary.join([
        hx("0001 0000 0006 0001"),
        num(7, 4, "be"),
        laneFields(2, 2, "Probe 1", binary.join([$fake, peakRow(900, 300, "43110000")])),
        trace($o, false),
        rec(
            33,
            "",
            binary.join([
                listHead("GnLb", 2),
                rec(37, "", labelBody("4062200000000000", 1250, 4, "145.00", 1), $o),
                rec(37, "", labelBody("4062200000000000", 1250, 0, "NAM", 1), $o)
            ]),
            $o)
    ]);
    def lane3 as bytes init binary.join([
        hx("0001 0000 0006"),
        rec(
            140,
            "",
            source(sampleAlias(
                binary.concat(hx("0a"), encoding.encode("macintosh", "L03•.fsa")),
                "")),
            $o),
        laneFields(3, 1, "Probe • 3", peakRow(380, 100, "42b50000")),
        trace($o, false),
        rec(
            33,
            "",
            binary.join([
                listHead("GnLb", 1),
                rec(37, "", labelBody("4056a00000000000", 380, 4, "90.50", 5), $o)
            ]),
            $o)
    ]);
    def lane4 as bytes init binary.join([
        hx("0001 0000 0006 0001"),
        num(14, 4, "be"),
        laneFields(4, 1, "Probe 3", binary.make(0)),
        trace($o, false)
    ]);
    def lanes as bytes init binary.join([
        listHead("GnDL", 4),
        rec(38, "TDatDyeLane", $lane1, $o),
        rec(38, "", $lane2, $o),
        rec(38, "", $lane3, $o),
        rec(38, "", $lane4, $o)
    ]);
    def table as bytes init binary.join([
        listHead("GnMx", 2),
        rec(
            28,
            "TDatTableRow",
            binary.join([hx("0001 0000 0002 01"), ps("Sample"), hx("00"), ps("Allele"), hx("00")]),
            $o),
        rec(
            28,
            "",
            binary.join([hx("0001 0000 0002 00"), ps("Probe 1"), hx("00"), ps("90.50"), hx("00")]),
            $o)
    ]);
    def columns as bytes init binary.join([
        listHead("GnCI", 2),
        rec(215, "TColumnInfo", ps("Sample Info"), $o),
        rec(215, "", ps("Peak 1"), $o)
    ]);
    return binary.join([
        hx(MAGIC),
        rec(30, "TLstCategory", $cats, $o),
        rec(39, "TLstDyeLane", $lanes, $o),
        rec(53, "TMatrixForView", $table, $o),
        rec(216, "TColumnInfoList", $columns, $o),
        binary.make(64)
    ]);
}

func testCategories() {
    def doc as Document init read(sampleDocument("be"));
    testing.assertEqual(len($doc.categories), 3);
    def c as Category init $doc.categories[1];
    testing.assertEqual($c.name, "Beta");
    testing.assertEqual($c.fromBp, 140.0);
    testing.assertEqual($c.toBp, 150.0);
    testing.assertEqual($c.dyeMask, 4);
    testing.assertEqual($c.colour, "#000064af11b0");
}

func testLanesSourcesAndPeaks() {
    for (def o in ["be", "le"]) {
        def doc as Document init read(sampleDocument($o));
        testing.assertEqual($doc.byteOrder, $o);
        testing.assertEqual($doc.issues, ["lane 3 (Probe • 3): label 90.50 names peak row 5 of 1"]);
        testing.assertEqual(len($doc.lanes), 4);
        def l1 as Lane init $doc.lanes[0];
        testing.assertEqual([$l1.index, $l1.number, $l1.dye], [1, 1, 1]);
        testing.assertEqual([$l1.name, $l1.info], ["Probe 1", "U19"]);
        testing.assertEqual(
            [$l1.sourceFile, $l1.sourcePath, $l1.sourceType],
            ["L01.fsa", "Disk:Run:L01.fsa", "FSAm"]);
        testing.assertEqual(len($l1.peaks), 3);
        testing.assertEqual(
            $l1.peaks[0],
            Peak{
                row: 0,
                scan: 380,
                startScan: 375,
                endScan: 385,
                height: 576,
                area: 5760,
                sizeBp: 90.5
            });
        # lane 2 refers back to lane 1's source; lane 4 to lane 3's, past
        # labels and a peak row that looks like a record
        testing.assertEqual($doc.lanes[1].sourceFile, "L01.fsa");
        testing.assertEqual($doc.lanes[1].dye, 2);
        testing.assertEqual($doc.lanes[3].sourceFile, "L03•.fsa");
        testing.assertEqual($doc.lanes[3].sourcePath, "");
        testing.assertEqual($doc.lanes[2].name, "Probe • 3");
        testing.assertEqual($doc.records, 30);
    }
}

func testLabelsAndCalls() {
    def doc as Document init read(sampleDocument("be"));
    def l1 as Lane init $doc.lanes[0];
    testing.assertEqual(len($l1.labels), 3);
    testing.assertEqual(
        $l1.labels[1],
        Label{scan: 380, peakRow: 0, sizeBp: 90.5, kind: "height", text: "576"});
    testing.assertEqual(len($l1.calls), 2);
    testing.assertEqual(
        $l1.calls[0],
        Call{
            peakRow: 0,
            sizeBp: 90.5,
            height: 576,
            area: 5760,
            scan: 380,
            categories: ["Alpha", "Gamma"],
            labels: ["90.50", "576"]
        });
    testing.assertEqual($l1.calls[1].categories, ["Alpha"]);
    # dye 2: only the green category, labels joined by peak row
    def c as Call init $doc.lanes[1].calls[0];
    testing.assertEqual([$c.peakRow, $c.height], [1, 300]);
    testing.assertEqual($c.categories, ["Beta"]);
    testing.assertEqual($c.labels, ["145.00", "NAM"]);
    testing.assertEqual($doc.lanes[1].labels[1].kind, "category");
    testing.assertEqual($doc.lanes[2].calls, []);
    testing.assertEqual($doc.lanes[3].peaks, []);
}

func testTable() {
    def doc as Document init read(sampleDocument("be"));
    testing.assertEqual($doc.table, [["Sample", "Allele"], ["Probe 1", "90.50"]]);
}

func testWhatIsNoDocument() {
    testing.assertEqual(isDocument(hx("00000010000200080002")), false);
    testing.assertEqual(isDocument(sampleDocument("be")), true);
    testing.assertThrowsArgs("read", [hx("4142494600650000")], "genotf");
}

func testOpen() {
    def dir as string init fs.makeTempDir("", "genotf-test-");
    defer fs.removeAll($dir);
    fs.writeBytes($dir + "/doc.gta", sampleDocument("le"));
    testing.assertEqual(len(open($dir + "/doc.gta").lanes), 4);
}

func testABrokenLaneIsAnIssue() {
    # lane 1's peak table claims 31 bytes: not a whole number of rows
    def b as bytes init sampleDocument("be");
    def at as int init binary.indexOf($b, hx("0101 0000 005a"));
    $b[$at + 5] = 0x5b;
    def doc as Document init read($b);
    testing.assertEqual(len($doc.lanes), 4);
    testing.assertEqual($doc.issues[0], "lane 1: its fields or peak table do not fit the record");
    testing.assertEqual($doc.lanes[0].peaks, []);
}

func testATruncatedDocumentKeepsWhatFits() {
    # records that run past the end are not records: a cut document reads
    # without them, or throws kind "genotf" when shorter than a header
    for (def o in ["be", "le"]) {
        def d as bytes init sampleDocument($o);
        def whole as int init read($d).records;
        for (def n in 0..len($d)) {
            if ($n % 7 != 0) {
                continue;
            }
            def kind as string init "";
            def records as int init -1;
            try {
                $records = read($d[0..$n]).records;
            } catch (e) {
                $kind = $e.kind;
            }
            if ($n < 18) {
                testing.assertEqual($kind, "genotf");
            } else {
                testing.assertEqual($kind, "");
                testing.assertTrue($records <= $whole);
            }
        }
    }
}

func testACorruptByteThrowsOnlyGenotf() {
    # any single byte set to 0x00, 0x7F, 0x80 or 0xFF: the document still reads,
    # or the error is the module's own kind, never a runtime error from a read
    # past a record (0x7F / 0xFF bytes also make NaN or infinite numbers)
    for (def o in ["be", "le"]) {
        def d as bytes init sampleDocument($o);
        for (def i in 0..len($d)) {
            for (def v in [0, 127, 128, 255]) {
                def c as bytes init $d;
                $c[$i] = $v;
                try {
                    read($c);
                } catch (e) {
                    # the position in the compared text names the failing byte
                    testing.assertEqual("byte {$i} = {$v}: " + $e.kind, "byte {$i} = {$v}: genotf");
                }
            }
        }
    }
}

func testTutorialDocuments() {
    if (not os.hasEnv("GENOTF_SAMPLES")) {
        return null;
    }
    def dir as string init os.getEnv("GENOTF_SAMPLES");
    def loh as Document init open(path.join($dir, "LOH Example/LOH Template & Samples.gta"));
    testing.assertEqual($loh.byteOrder, "le");
    testing.assertEqual(len($loh.lanes), 22);
    def calls as int init 0;
    for (def l in $loh.lanes) {
        $calls = $calls + len($l.calls);
    }
    testing.assertEqual($calls, 183);
    testing.assertEqual($loh.lanes[0].name, "1N");
    testing.assertEqual($loh.lanes[0].calls[0].height, 576);
    testing.assertEqual($loh.lanes[0].sourceFile, "GSA Results File Example•L01");
    def triPath as string init path.join($dir, "Trisomy Example", "Trisomy Template & Samples.gta");
    def tri as Document init open($triPath);
    testing.assertEqual(
        $tri.table[1],
        ["Tri21 C D21S11", "D21S11", "650", "800", "760", "3", "Triplozygous Trisomy"]);
    testing.assertEqual($tri.lanes[0].sourceType, "RSLT");
    testing.assertEqual($tri.issues, []);
}

func testASourceThatIsNoRecord() {
    # the lane announces a new source whose class number is unknown and
    # unnamed; the record after the lane names a path of its own
    def other as bytes init rec(
        3,
        "TOther",
        binary.join([binary.make(4), hx("0002 0005"), encoding.encode("utf-8", "HD:f1")]),
        "be");
    def lane as bytes init binary.join([
        hx("0001 0000 0006"),
        rec(9, "", binary.make(4), "be"),
        laneFields(3, 2, "Probe 1", peakRow(380, 576, "42b50000"))
    ]);
    def doc as Document init read(
        binary.join([hx(MAGIC), rec(2, "TDatDyeLane", $lane, "be"), $other]));
    testing.assertEqual($doc.issues, ["lane 1: its source record does not decode"]);
    def l as Lane init $doc.lanes[0];
    testing.assertEqual([$l.sourceFile, $l.sourcePath, $l.sourceType], ["", "", ""]);
    # the rest of the lane is read
    testing.assertEqual([$l.number, $l.dye, len($l.peaks)], [3, 2, 1]);
    testing.assertEqual($l.name, "Probe 1");
}

/**
 * How long a document takes whose lanes all refer to one large source
 * record without an alias.
 *
 * @param lanes {int} how many lanes
 * @return {int} milliseconds
 */
func sharedSourceMs(lanes as int) {
    def junk as bytes init binary.make(0);
    def step as bytes init hx("0002 ffff 01");
    for (def i in 0..100000) {
        $junk[] = $step[$i % 5];
    }
    def parts as list of bytes init [hx(MAGIC), rec(1, "TDatSrc", $junk, "be")];
    for (def i in 0..$lanes) {
        def name as string init "";
        if ($i == 0) {
            $name = "TDatDyeLane";
        }
        $parts[] = rec(2, $name, hx("0001 0000 0006 0001 0000 0001"), "be");
    }
    def d as bytes init binary.join($parts);
    def start as time.Time init time.now();
    testing.assertEqual(len(read($d).lanes), $lanes);
    return time.milliseconds(time.sub(time.now(), $start));
}

func testASharedSourceIsReadOnce() {
    def one as int init sharedSourceMs(1);
    testing.assertTrue(sharedSourceMs(100) < 10 * $one + 500);
}
