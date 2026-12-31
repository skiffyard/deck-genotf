# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * White-box tests of genemapper.j: jennifer test src/genemapper_test.j
 *
 * PROJECT_FIXTURE is a GeneMapper-shaped project written by the JDK from
 * invented values (testdata/gen/GmFixture.java, embedded by
 * testdata/gen/embed.j): two samples; Sample A with AMEL X / Y and D3S1358
 * 15, a 16 a user deleted (both history entries share one Peak) and a
 * dropped 14; a negative control with an empty AMEL.
 */
use compress;
use testing;

def const PROJECT_FIXTURE as string init
    "H4sIAAAAAAAC/5SVz08bRxTHv2vWYChyLYqqIhV1VdEfqtrVWkDVS1WMbYFVcBE2akgiWRN7MAvr3WFmwAuHCO65" +
    "JLccIkXKNeKWc1AuyTlSlGvyB0T5F6LdNcbeNTZ+B2tm/ObN533fm9kVatN1whjlC7phGBjWnn9CvKkCUAXHT1Wn" +
    "oRNm1e6Zjm7uEH35UJg2FWLNqZtVfYM7e7QqAQCAMgm4zN87JjFZpkJqLQ+JUUmFpFxwfLNHjoh+KE1Lz3BOjtdM" +
    "Id2zt7OPX5MnI1AKUIV5Ql0GIOYHiwmOuf4gJdJgFu3mSABIAlAkkhkjXQl89B1BJOaMlv3R46dlaf/wuEQi2Kll" +
    "JBIbxKZW5SjdVBQmOH7vj5WxiXUsTLFJqw6vRWUaGSaEOLRkrxAHuA8VAPw5XNZeuZLvt/6HrBO+T/l1RyQk1Mx6" +
    "fs2fKKxX/AHlyVgWDZdHBaBKKLe8aJ4QU35fiANLL5sNKiRpsJ+/e/dGKb2kMa8t4jaxHeFyJK8aKEck3d07U/7d" +
    "ljMj7aoDAFwAkEit5rc2C6VyIVvJF1cKxXwz9c/n8+mTjyvnS2UAAATHjwP6nJL9bvpfASQBxBGypUcXnVO4TOKX" +
    "qzuprRZyWiCHliWWZdp1LWPVHW7K3UZzHJcW6KNIjGU5JZLWXF/1b9uybQeyeb8zoaS9te870tw6BQD4vrN9yB8a" +
    "IXJvww9RKG9Zc10WtgBx6rJnxnLzpfT84l+RtlGCle6EYunFG2Q08Td79n5i6c7TXhkpkYweaENlFGnsEOGfgwk/" +
    "tE6+e0PC/y+GIewE8ob69UAS6lYpv9lMAd1InrPBJFI5alFJtf8Y5USajt2z+wKnWqTag4q5MFCqNtft05tJVUZI" +
    "KhYlZm5gfrDRzk/A18tGulKk9azklvcN8BzGL1/4ZJHWtVcvtKxjS+5Y3n9f+S+8N5rseGeTA9/cTj1aV8EbTkdu" +
    "QXtr2FopfBkA0daEs8gHAAA=";

/**
 * The fixture project's bytes.
 *
 * @return {bytes} the project
 */
func fixture() {
    return compress.unpack("gzip", encoding.fromText("base64", PROJECT_FIXTURE));
}

func testAProject() {
    def p as Project init read(fixture());
    testing.assertEqual([$p.header, $p.name], ["GeneMapper4.000", "Test Project"]);
    testing.assertEqual(len($p.samples), 2);
    def s as Sample init $p.samples[0];
    testing.assertEqual([$s.file, $s.name, $s.panel], ["A01_Sample.fsa", "Sample A", "Panel_v1"]);
    testing.assertEqual(len($s.markers), 2);
    testing.assertEqual($p.samples[1].name, "Neg µ Control");
    testing.assertEqual($p.samples[1].markers[0].calls, []);
}

func testCallsHistoryAndDropped() {
    def m as list of Marker init read(fixture()).samples[0].markers;
    testing.assertEqual($m[0].name, "AMEL");
    testing.assertEqual(
        $m[0].calls[0],
        Allele{
            name: "X",
            sizeBp: 80.0,
            height: 1200,
            quality: 0.99,
            origin: "HEURISTIC_ENGINE",
            operation: "GeneMapper HID Allele Calling Algorithm",
            status: "Created"
        });
    testing.assertEqual($m[0].history, []);
    def d3 as Marker init $m[1];
    testing.assertEqual($d3.name, "D3S1358");
    testing.assertEqual(len($d3.calls), 1);
    testing.assertEqual([$d3.calls[0].name, $d3.calls[0].height], ["15", 900]);
    testing.assertEqual(len($d3.history), 2);
    testing.assertEqual(
        [$d3.history[1].origin, $d3.history[1].operation, $d3.history[1].status],
        ["USER", "Delete Operation", "Deleted"]);
    # the deletion record refers back to the same Peak
    testing.assertEqual([$d3.history[0].height, $d3.history[1].height], [95, 95]);
    testing.assertEqual(
        [$d3.dropped[0].name, $d3.dropped[0].sizeBp, $d3.dropped[0].height],
        ["14", 106.0, 80]);
    testing.assertEqual([$d3.dropped[0].operation, $d3.dropped[0].status], ["", ""]);
}

func testWhatIsNoProject() {
    testing.assertEqual(isProject(fixture()), true);
    testing.assertEqual(isProject(fixture()[0..60]), false);
    testing.assertEqual(
        isProject(binary.concat(encoding.encode("utf-8", "GeneMapper"), binary.make(70))),
        false);
    testing.assertThrowsArgs("read", [binary.make(100)], "genotf");
}

func testOpen() {
    def dir as string init fs.makeTempDir("", "genotf-test-");
    defer fs.removeAll($dir);
    fs.writeBytes($dir + "/p.ser", fixture());
    testing.assertEqual(len(open($dir + "/p.ser").samples), 2);
}

func testACorruptByteThrowsNoRuntimeError() {
    # any byte set to 0x00 or 0xFF: the project reads, or the error is the
    # module's kind or `@skiffyard/javaser`'s, never a runtime error (a huge or
    # non-finite double must not reach math.round)
    def d as bytes init fixture();
    for (def i in 0..len($d)) {
        for (def v in [0, 127, 255]) {
            def c as bytes init $d;
            $c[$i] = $v;
            try {
                read($c);
            } catch (e) {
                testing.assertTrue($e.kind == "genotf" or $e.kind == "javaser");
            }
        }
    }
}

/**
 * A class description without fields, Externalizable, block data.
 *
 * @param name {string} the class name
 * @return {bytes} the description
 */
func classDesc(name as string) {
    return binary.join([
        encoding.fromText("hex", "72"),
        binary.fromUint("be", len($name), 2),
        encoding.encode("utf-8", $name),
        binary.make(8),
        encoding.fromText("hex", "0c00007870")
    ]);
}

/**
 * An object whose custom data are the given items.
 *
 * @param desc {bytes} its class description, or a reference to one
 * @param items {list of bytes} the items
 * @return {bytes} the object
 */
func object(desc as bytes, items as list of bytes) {
    def hex as bytes init encoding.fromText("hex", "7378");
    return binary.join([$hex[0..1], $desc, binary.join($items), $hex[1..]]);
}

/**
 * A reference to an object written earlier.
 *
 * @param handle {int} its number, from 0
 * @return {bytes} the reference
 */
func refTo(handle as int) {
    return binary.join([
        encoding.fromText("hex", "71"),
        binary.fromUint("be", 0x7E0000 + $handle, 4)
    ]);
}

/**
 * Text items.
 *
 * @param n {int} how many
 * @return {list of bytes} the strings
 */
func texts(n as int) {
    def out as list of bytes init [];
    for (def i in 0..$n) {
        $out[] = encoding.fromText("hex", "74000161");
    }
    return $out;
}

/**
 * A project of top-level objects.
 *
 * @param objects {list of bytes} the objects
 * @return {bytes} the project
 */
func projectOf(objects as list of bytes) {
    return binary.join([
        encoding.encode("utf-8", "GeneMapper4.000"),
        binary.make(49),
        encoding.fromText("hex", "aced0005"),
        binary.join($objects)
    ]);
}

/**
 * Samples that all refer to one object of 1,000 texts, and to one object
 * holding a MarkerResult when `marker` is set. Handles: 0 and 1 the first
 * sample's class and object, 2 and 3 the shared object's.
 *
 * @param samples {int} how many
 * @param marker {bool} whether the shared object holds a MarkerResult
 * @return {bytes} the project
 */
func sharingProject(samples as int, marker as bool) {
    def items as list of bytes init texts(1000);
    if ($marker) {
        $items[] = object(classDesc(CLASS_PREFIX + "MarkerResult"), texts(2));
    }
    def objects as list of bytes init [
        object(classDesc(CLASS_PREFIX + "Sample"), [object(classDesc("Shared"), $items)])
    ];
    for (def i in 1..$samples) {
        $objects[] = object(refTo(0), [refTo(3)]);
    }
    return projectOf($objects);
}

func testSharedObjectsAreWalkedOnce() {
    def opts as javaser.Options init javaser.defaults();
    $opts.offset = 64;
    # what the samples share holds no marker: each walk stays at its sample
    def s as javaser.Stream init javaser.decodeWith(sharingProject(3, false), $opts);
    def samples as list of int init objectsOf($s, CLASS_PREFIX + "Sample");
    testing.assertEqual(len($samples), 3);
    def leads as map of int to bool init leadsToMarkers($s, $samples);
    testing.assertEqual(len($leads), 0);
    testing.assertEqual(markersUnder($s, $samples[2], $leads, 100).walked, 1);
    # a marker the samples share belongs to each of them, and only the way
    # to it is walked: sample, shared object, marker
    def b as bytes init sharingProject(3, true);
    for (def one in read($b).samples) {
        testing.assertEqual(len($one.markers), 1);
        testing.assertEqual($one.markers[0].name, "a");
    }
    $s = javaser.decodeWith($b, $opts);
    $samples = objectsOf($s, CLASS_PREFIX + "Sample");
    $leads = leadsToMarkers($s, $samples);
    testing.assertEqual(markersUnder($s, $samples[1], $leads, 3).walked, 3);
    testing.assertThrowsArgs("markersUnder", [$s, $samples[1], $leads, 2], "limit");
}

func testAnAlleleListWithoutContent() {
    # custom item 5 is an object that wrote nothing, where a list has its size
    def items as list of bytes init texts(5);
    $items[] = object(classDesc("E"), []);
    def b as bytes init projectOf([
        object(
            classDesc(CLASS_PREFIX + "Sample"),
            [object(classDesc(CLASS_PREFIX + "MarkerResult"), $items)])
    ]);
    testing.assertThrowsArgs("read", [$b], "genotf");
}
