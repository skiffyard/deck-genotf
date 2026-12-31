# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * White-box tests of gmtable.j: jennifer test src/gmtable_test.j
 *
 * The tables are built here from the column layouts of real exports, with
 * invented values: a GeneMapper ID-X Genotypes table, a GeneMapper 4
 * table with the columns in another order (heights before sizes, as some
 * table settings export them), a reduced table with only sample name,
 * marker, alleles and heights, a Sizing table with size-standard peaks,
 * and a Peak Scanner sizing table. testTheRealExports reads the
 * GeneMapper exports in testdata/gmtable (see its README); jvc runs the
 * overlays from a copy of src/ alone, where it then returns at once.
 */
use binary;
use testing;
use time;

/**
 * A table's bytes: cells joined by tabs, lines ended by `eol`.
 *
 * @param rows {list of list of string} the lines' cells, header first
 * @param eol {string} the line end
 * @return {bytes} the table
 */
func tsv(rows as list of list of string, eol as string) {
    def lines as list of string init [];
    for (def r in $rows) {
        $lines[] = strings.join($r, "\t") + $eol;
    }
    return encoding.encode("utf-8", strings.join($lines, ""));
}

/**
 * A GeneMapper ID-X Genotypes table, every line ended by a tab as
 * GeneMapper writes it: a heterozygote, a homozygote, an off-ladder
 * allele, an empty marker, two injections of one sample.
 *
 * @return {bytes} the table
 */
func idxTable() {
    def h as list of string init [
        "Sample File",
        "Sample Name",
        "Run Name",
        "Panel",
        "Marker",
        "Dye",
        "Allele 1",
        "Allele 2",
        "Allele 3",
        "Size 1",
        "Size 2",
        "Size 3",
        "Height 1",
        "Height 2",
        "Height 3",
        "Peak Area 1",
        "Peak Area 2",
        "Peak Area 3",
        "Data Point 1",
        "Data Point 2",
        "Data Point 3",
        "AN",
        "GQ",
        "UD1",
        ""
    ];
    return tsv(
        [
            $h,
            [
                "A01_S1.fsa",
                "S1",
                "Run_1",
                "Panel_v1",
                "D3S1358",
                "B",
                "15",
                "16",
                "",
                "118.32",
                "122.41",
                "",
                "1523",
                "1388",
                "",
                "12011.0",
                "10876.0",
                "",
                "2210",
                "2262",
                "",
                "0.0",
                "0.9871",
                "",
                ""
            ],
            [
                "A01_S1.fsa",
                "S1",
                "Run_1",
                "Panel_v1",
                "TH01",
                "G",
                "9.3",
                "",
                "",
                "186.05",
                "",
                "",
                "2967",
                "",
                "",
                "23415.0",
                "",
                "",
                "3121",
                "",
                "",
                "0.0",
                "0.95",
                "",
                ""
            ],
            [
                "A01_S1.fsa",
                "S1",
                "Run_1",
                "Panel_v1",
                "vWA",
                "B",
                "17",
                "OL",
                "",
                "170.2",
                "173.97",
                "",
                "988",
                "210",
                "",
                "7766.0",
                "1640.0",
                "",
                "2890",
                "2941",
                "",
                "0.0",
                "0.5",
                "check",
                ""
            ],
            [
                "A01_S1.fsa",
                "S1",
                "Run_1",
                "Panel_v1",
                "AMEL",
                "G",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "-2.0",
                "0.0",
                "",
                ""
            ],
            [
                "B01_S1.fsa",
                "S1",
                "Run_1",
                "Panel_v1",
                "D3S1358",
                "B",
                "15",
                "16",
                "",
                "118.3",
                "122.45",
                "",
                "1402",
                "1290",
                "",
                "11002.0",
                "10002.0",
                "",
                "2209",
                "2261",
                "",
                "0.0",
                "0.9871",
                "",
                ""
            ]
        ],
        "\r\n");
}

func testReadAndCell() {
    def t as Table init read(idxTable());
    testing.assertEqual($t.kind, "genotypes");
    testing.assertEqual(len($t.columns), 24);
    testing.assertEqual($t.columns[23], "UD1");
    testing.assertEqual(len($t.rows), 5);
    testing.assertEqual(cell($t, 2, "UD1"), "check");
    testing.assertEqual(cell($t, 4, "Sample File"), "B01_S1.fsa");
    testing.assertThrowsArgs("cell", [$t, 0, "Allele 9"], "genotf");
    testing.assertThrowsArgs("cell", [$t, 5, "Marker"], "genotf");
}

func testGenotypes() {
    def gs as list of Genotype init genotypes(read(idxTable()));
    testing.assertEqual(len($gs), 5);
    def g as Genotype init $gs[0];
    testing.assertEqual(
        [$g.sampleFile, $g.sampleName, $g.panel, $g.marker, $g.dye],
        ["A01_S1.fsa", "S1", "Panel_v1", "D3S1358", "B"]);
    testing.assertEqual(
        $g.peaks,
        [
            Peak{
                allele: "15",
                sizeBp: 118.32,
                height: 1523,
                area: 12011.0,
                dataPoint: 2210,
                offLadder: false
            },
            Peak{
                allele: "16",
                sizeBp: 122.41,
                height: 1388,
                area: 10876.0,
                dataPoint: 2262,
                offLadder: false
            }
        ]);
    testing.assertEqual($g.fields, {"Run Name": "Run_1", "AN": "0.0", "GQ": "0.9871", "UD1": ""});
    # a homozygote has one peak; empty numbers leave none behind
    testing.assertEqual(len($gs[1].peaks), 1);
    testing.assertEqual($gs[2].peaks[1].allele, "OL");
    testing.assertEqual($gs[2].peaks[1].offLadder, true);
    testing.assertEqual($gs[3].peaks, []);
}

func testColumnsInAnotherOrder() {
    # GeneMapper 4, heights before sizes, `?` for a peak in no bin, 1063.0
    # for a height, quoted panel, no trailing tab
    def b as bytes init tsv(
        [
            [
                "Marker",
                "Sample Name",
                "Height 2",
                "Height 1",
                "Allele 1",
                "Allele 2",
                "Size 1",
                "Size 2",
                "Sample File",
                "Panel"
            ],
            [
                "APY_45",
                "F1",
                "1831",
                "1063.0",
                "225",
                "?",
                "225.04",
                "227.2",
                "C11_F1.fsa",
                '"P1,P2"'
            ]
        ],
        "\n");
    def t as Table init read($b);
    def g as Genotype init genotypes($t)[0];
    testing.assertEqual(
        [$g.marker, $g.sampleName, $g.sampleFile, $g.panel, $g.dye],
        ["APY_45", "F1", "C11_F1.fsa", "P1,P2", ""]);
    testing.assertEqual(
        $g.peaks,
        [
            Peak{
                allele: "225",
                sizeBp: 225.04,
                height: 1063,
                area: -1.0,
                dataPoint: -1,
                offLadder: false
            },
            Peak{
                allele: "?",
                sizeBp: 227.2,
                height: 1831,
                area: -1.0,
                dataPoint: -1,
                offLadder: true
            }
        ]);
    testing.assertEqual($g.fields, {});
}

func testAReducedTable() {
    # sample name, marker, six alleles and heights, a byte-order mark, CRLF
    def h as list of string init ["Sample Name", "Marker"];
    for (def n in 1..7) {
        $h[] = "Allele {$n}";
    }
    for (def n in 1..7) {
        $h[] = "Height {$n}";
    }
    $h[] = "ADO";
    $h[] = "";
    def b as bytes init binary.concat(
        encoding.fromText("hex", "efbbbf"),
        tsv(
            [
                $h,
                [
                    "mix1",
                    "D2S1338",
                    "17",
                    "19",
                    "20",
                    "23",
                    "",
                    "",
                    "460",
                    "1310",
                    "702",
                    "1009",
                    "",
                    "",
                    "false",
                    ""
                ],
                [
                    "mix1",
                    "AMEL",
                    "X",
                    "Y",
                    "",
                    "",
                    "",
                    "",
                    "2136",
                    "1015",
                    "",
                    "",
                    "",
                    "",
                    "false",
                    ""
                ]
            ],
            "\r\n"));
    def gs as list of Genotype init genotypes(read($b));
    testing.assertEqual($gs[0].sampleName, "mix1");
    testing.assertEqual($gs[0].sampleFile, "");
    testing.assertEqual(len($gs[0].peaks), 4);
    def unsized as Peak init Peak{
        allele: "23",
        sizeBp: -1.0,
        height: 1009,
        area: -1.0,
        dataPoint: -1,
        offLadder: false
    };
    testing.assertEqual($gs[0].peaks[3], $unsized);
    testing.assertEqual($gs[1].fields, {"ADO": "false"});
    def ty as list of genotf.Typing init typings($gs);
    testing.assertEqual(
        $ty,
        [
            genotf.Typing{
                sample: "mix1",
                file: "",
                loci: {"D2S1338": ["17", "19", "20", "23"], "AMEL": ["X", "Y"]}
            }
        ]);
}

func testTypings() {
    def ty as list of genotf.Typing init typings(genotypes(read(idxTable())));
    # two injections of S1 stay apart; OL and the empty AMEL are left out
    testing.assertEqual(len($ty), 2);
    testing.assertEqual(
        $ty[0],
        genotf.Typing{
            sample: "S1",
            file: "A01_S1.fsa",
            loci: {"D3S1358": ["15", "16"], "TH01": ["9.3"], "vWA": ["17"]}
        });
    testing.assertEqual($ty[1].file, "B01_S1.fsa");
    testing.assertEqual(typings([]), []);
}

func testSizing() {
    def b as bytes init tsv(
        [
            [
                "Dye/Sample Peak",
                "Sample File Name",
                "Marker",
                "Allele",
                "Size",
                "Height",
                "Area",
                "Data Point",
                ""
            ],
            ['"B,1"', "A01_S1.fsa", "D3S1358", "OL", "101.05", "144", "2144", "1821", ""],
            ['"B,2"', "A01_S1.fsa", "", "", "111.84", "148", "820", "1914", ""],
            ['"R,1     *"', "A01_S1.fsa", "", "", "112.0", "1026", "5686", "1775", ""],
            ['"R,34"', "A01_S1.fsa", "", "", "", "413", "6213", "8473", ""]
        ],
        "\r\n");
    def t as Table init read($b);
    testing.assertEqual($t.kind, "sizing");
    def ps as list of SizedPeak init sizing($t);
    testing.assertEqual(len($ps), 4);
    testing.assertEqual(
        $ps[0],
        SizedPeak{
            dye: "B",
            peak: 1,
            sizeStandard: false,
            sampleFile: "A01_S1.fsa",
            sampleName: "",
            marker: "D3S1358",
            allele: "OL",
            sizeBp: 101.05,
            height: 144,
            area: 2144.0,
            dataPoint: 1821,
            offLadder: true,
            fields: {}
        });
    testing.assertEqual([$ps[2].dye, $ps[2].peak, $ps[2].sizeStandard], ["R", 1, true]);
    testing.assertEqual([$ps[3].sizeBp, $ps[3].peak], [-1.0, 34]);
    testing.assertThrowsArgs("genotypes", [$t], "genotf");
    testing.assertThrowsArgs("sizing", [read(idxTable())], "genotf");
}

func testAPeakScannerTable() {
    def b as bytes init tsv(
        [
            [
                "Status",
                "Sample Name",
                "Sample Type",
                "Size Standard",
                "Analysis Method",
                "Offscale",
                "Quality",
                "Dye/Sample Peak",
                "Sample File Name",
                "Size",
                "Height",
                "Area in Point",
                "Area in BP",
                "Data Point",
                "Begin Point",
                "Begin BP",
                "End Point",
                "End BP",
                "Width in Point",
                "Width in BP",
                "User Comments",
                "User Edit"
            ],
            [
                "",
                "P1",
                "Sample",
                "GS500LIZ",
                "Microsatellite Default",
                "",
                "Pass",
                '"G,3"',
                "P1_A03.fsa",
                "151.62",
                "2213",
                "19871",
                "201.31",
                "2533",
                "2521",
                "150.71",
                "2547",
                "152.67",
                "26",
                "1.96",
                "",
                ""
            ]
        ],
        "\n");
    def p as SizedPeak init sizing(read($b))[0];
    testing.assertEqual(
        [$p.dye, $p.peak, $p.sampleName, $p.sampleFile, $p.marker, $p.allele],
        ["G", 3, "P1", "P1_A03.fsa", "", ""]);
    testing.assertEqual(
        [$p.sizeBp, $p.height, $p.area, $p.dataPoint],
        [151.62, 2213, 19871.0, 2533]);
    testing.assertEqual($p.fields["Size Standard"], "GS500LIZ");
    testing.assertEqual($p.fields["Area in BP"], "201.31");
    testing.assertEqual(len($p.fields), 15);
}

func testWindows1252() {
    # "Müller" with ü as byte 0xFC: no UTF-8, read as Windows-1252
    def b as bytes init tsv([["Sample Name", "Marker", "Allele 1"], ["M", "D3", "15"]], "\n");
    $b = binary.concat($b[0..len($b) - 8], encoding.fromText("hex", "4dfc6c6c6572094433093135"));
    testing.assertEqual(genotypes(read($b))[0].sampleName, "Müller");
}

func testWhatIsNoTable() {
    testing.assertThrowsArgs("read", [binary.make(0)], "genotf");
    testing.assertThrowsArgs("read", [encoding.encode("utf-8", "\nMarker")], "genotf");
    # a duplicate or an empty name
    testing.assertThrowsArgs("read", [tsv([["Marker", "Marker"]], "\n")], "genotf");
    testing.assertThrowsArgs("read", [tsv([["Marker", "", "Allele 1"]], "\n")], "genotf");
    # a row with a cell too many or too few, a cell under the trailing tab
    testing.assertThrowsArgs(
        "read",
        [tsv([["Marker", "Allele 1"], ["D3", "15", "x"]], "\n")],
        "genotf");
    testing.assertThrowsArgs("read", [tsv([["Marker", "Allele 1"], ["D3"]], "\n")], "genotf");
    testing.assertThrowsArgs(
        "read",
        [tsv([["Marker", "Allele 1", ""], ["D3", "15", "x"]], "\n")],
        "genotf");
    # numbers that are none
    def t as Table init read(tsv([["Marker", "Allele 1", "Size 1"], ["D3", "15", "1o8.2"]], "\n"));
    testing.assertThrowsArgs("genotypes", [$t], "genotf");
    $t = read(tsv([["Marker", "Allele 1", "Height 1"], ["D3", "15", "12.5"]], "\n"));
    testing.assertThrowsArgs("genotypes", [$t], "genotf");
    $t = read(tsv([["Dye/Sample Peak", "Size"], ["B1", "100.0"]], "\n"));
    testing.assertThrowsArgs("sizing", [$t], "genotf");
    $t = read(tsv([["Dye/Sample Peak", "Size"], ["B,0", "100.0"]], "\n"));
    testing.assertThrowsArgs("sizing", [$t], "genotf");
    # a table of no known kind
    $t = read(tsv([["Sample Name", "Comment"], ["S1", "x"]], "\n"));
    testing.assertEqual($t.kind, "");
    testing.assertThrowsArgs("genotypes", [$t], "genotf");
}

func testNumberedNames() {
    testing.assertEqual(numberOf("Allele 12"), 12);
    testing.assertEqual(numberOf("Peak Area 3"), 3);
    testing.assertEqual(numberOf("UD1"), 0);
    testing.assertEqual(numberOf("Allele 01"), 0);
    testing.assertEqual(numberOf("Allele "), 0);
    testing.assertEqual(numberOf("Allele x1"), 0);
}

func testOpen() {
    def dir as string init fs.makeTempDir("", "genotf-test-");
    defer fs.removeAll($dir);
    fs.writeBytes($dir + "/t.txt", idxTable());
    testing.assertEqual(len(open($dir + "/t.txt").rows), 5);
}

func testTheRealExports() {
    if (not fs.isDir("testdata/gmtable")) {
        return null;
    }
    # GeneMapper 4 (2009), every line ended by a tab, `?` for peaks in no bin
    def gs as list of Genotype init genotypes(open("testdata/gmtable/" +
        "AFG16_PRBI_Genotypes_090724.txt"));
    testing.assertEqual(len($gs), 64);
    testing.assertEqual(
        $gs[0].peaks[0],
        Peak{
            allele: "248",
            sizeBp: 248.57,
            height: 31725,
            area: 221622.0,
            dataPoint: 3832,
            offLadder: false
        });
    testing.assertEqual($gs[0].fields["GQ"], "1.0");
    def peaks as int init 0;
    def off as int init 0;
    for (def g in $gs) {
        for (def p in $g.peaks) {
            $peaks = $peaks + 1;
            if ($p.offLadder) {
                $off = $off + 1;
            }
        }
    }
    testing.assertEqual([$peaks, $off], [59, 31]);
    testing.assertEqual(len(typings($gs)), 24);
    # no Run Name column
    $gs = genotypes(open("testdata/gmtable/AFG45_PRBI_Genotypes_090629.txt"));
    testing.assertEqual(len($gs), 272);
    testing.assertEqual(maps.has($gs[0].fields, "Run Name"), false);
    testing.assertEqual(len(typings($gs)), 96);
    # saved again by a spreadsheet: no trailing tab, FALSE, whole numbers,
    # quoted panels, sizes without allele names
    $gs = genotypes(open("testdata/gmtable/AFG19_Genotypes_Table_090208.txt"));
    testing.assertEqual(len($gs), 352);
    testing.assertEqual($gs[28].panel, "NNG_013,NNG_028,ACH_A11,ACH_D1");
    testing.assertEqual(
        $gs[28].peaks[0],
        Peak{
            allele: "",
            sizeBp: 263.6,
            height: 6809,
            area: 37971.0,
            dataPoint: 4523,
            offLadder: false
        });
    testing.assertEqual($gs[28].fields["ADO"], "FALSE");
}

func testACorruptByteThrowsOnlyGenotf() {
    # any byte of a table set to another: it reads, or the error is the
    # module's kind, never a runtime error
    def d as bytes init idxTable();
    for (def i in 0..len($d)) {
        for (def v in [9, 10, 34, 44, 255]) {
            def c as bytes init $d;
            $c[$i] = $v;
            try {
                def t as Table init read($c);
                if ($t.kind == "genotypes") {
                    typings(genotypes($t));
                }
            } catch (e) {
                testing.assertEqual($e.kind, "genotf");
            }
        }
    }
}

/**
 * How long the genotypes of a two-peak table take.
 *
 * @param last {int} the number its second peak's columns end in
 * @return {int} milliseconds
 */
func genotypesMs(last as int) {
    def rows as list of list of string init [["Marker", "Allele 1", "Allele {$last}"]];
    for (def i in 0..3) {
        $rows[] = ["m{$i}", "1", "2"];
    }
    def t as Table init read(tsv($rows, "\n"));
    def start as time.Time init time.now();
    def gs as list of Genotype init genotypes($t);
    def ms as int init time.milliseconds(time.sub(time.now(), $start));
    testing.assertEqual(len($gs), 3);
    testing.assertEqual([$gs[2].peaks[0].allele, $gs[2].peaks[1].allele], ["1", "2"]);
    return $ms;
}

func testAHighColumnNumberCostsNothing() {
    # a row costs its columns, not every number up to the highest
    def near as int init genotypesMs(2);
    testing.assertTrue(genotypesMs(99999) < 50 * $near + 500);
}
