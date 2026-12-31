# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * White-box tests of macalias.j: jennifer test src/macalias_test.j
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
 * A fixed-size Str field.
 *
 * @param name {bytes} the text's bytes
 * @param room {int} the field's size
 * @return {bytes} the field
 */
func strField(name as bytes, room as int) {
    return binary.join([num(len($name), 1, "be"), $name, binary.make($room - 1 - len($name))]);
}

/**
 * An alias record: fixed fields in `order`, extras big-endian.
 *
 * @param order {string} the fixed fields' byte order
 * @param fileName {bytes} the file name's bytes
 * @param extras {bytes} the extras, ending in type -1
 * @return {bytes} the record
 */
func alias(order as string, fileName as bytes, extras as bytes) {
    return binary.join([
        hx("52534c54"),
        num(150 + len($extras), 2, $order),
        num(2, 2, $order),
        num(0, 2, $order),
        strField(encoding.encode("macintosh", "Tsunami 330-Q"), 28),
        binary.make(4),
        hx("4244"),
        binary.make(6),
        strField($fileName, 64),
        binary.make(8),
        encoding.encode("utf-8", "RSLTABI2"),
        binary.make(20),
        $extras
    ]);
}

/**
 * A tagged extra.
 *
 * @param type {int} its type
 * @param text {string} its text
 * @return {bytes} the extra, padded to even length
 */
func extraOf(type as int, text as string) {
    def t as bytes init encoding.encode("macintosh", $text);
    return binary.join([num($type, 2, "be"), num(len($t), 2, "be"), $t, binary.make(len($t) % 2)]);
}

func testReadAMacAlias() {
    def extras as bytes init binary.join([
        extraOf(0, "5.18 Ch21STR  5/18/92"),
        hx("0001 0004 0000 0001"),
        extraOf(2, "Tsunami 330-Q:Genotyper:5.18 Ch21STR Results"),
        hx("ffff 0000")
    ]);
    def b as bytes init binary.concat(
        hx("cafe"),
        alias("be", encoding.encode("macintosh", "5.18 Ch21STR Results"), $extras));
    testing.assertEqual(isAlias($b, 2), true);
    testing.assertEqual(isAlias($b, 0), false);
    def a as Alias init read($b, 2);
    testing.assertEqual($a.size, 150 + len($extras));
    testing.assertEqual([$a.kind, $a.byteOrder], [0, "be"]);
    testing.assertEqual($a.volume, "Tsunami 330-Q");
    testing.assertEqual($a.fileName, "5.18 Ch21STR Results");
    testing.assertEqual([$a.fileType, $a.creator], ["RSLT", "ABI2"]);
    testing.assertEqual($a.folder, "5.18 Ch21STR  5/18/92");
    testing.assertEqual($a.path, "Tsunami 330-Q:Genotyper:5.18 Ch21STR Results");
}

func testAWindowsAliasAndOddNames() {
    # fixed fields little-endian, the name led by a line feed and holding a
    # Mac OS Roman bullet, no path extra
    def name as bytes init binary.concat(hx("0a"), encoding.encode("macintosh", "GSA•L01"));
    def a as Alias init read(alias("le", $name, hx("ffff 0000")), 0);
    testing.assertEqual($a.byteOrder, "le");
    testing.assertEqual($a.fileName, "GSA•L01");
    testing.assertEqual([$a.folder, $a.path], ["", ""]);
}

func testWhatIsNoAlias() {
    testing.assertEqual(isAlias(binary.make(200), 0), false);
    testing.assertEqual(isAlias(binary.make(10), 0), false);
    testing.assertEqual(isAlias(binary.make(200), -1), false);
    testing.assertThrowsArgs("read", [binary.make(200), 0], "genotf");
}

func testFindAPathWithoutTheLayout() {
    def b as bytes init binary.join([
        binary.make(9),
        hx("0002 000f"),
        encoding.encode("utf-8", "Howdy:LOH:L01ab"),
        hx("0002 0002 4142")
    ]);
    testing.assertEqual(findPath($b, 0, len($b)), "Howdy:LOH:L01ab");
    testing.assertEqual(findPath(binary.make(40), 0, 40), "");
    # too short for an extra
    testing.assertEqual(findPath(binary.make(10), 5, 7), "");
}

func testFindPathTakesTheLastCandidate() {
    # one cut short, one with a control character, one without a colon, two
    # paths, and a length that runs past the end
    def b as bytes init binary.join([
        hx("0002 0005"),
        encoding.encode("utf-8", "A:B"),
        hx("0002 0004"),
        encoding.encode("utf-8", "A:"),
        hx("1f41 0002 0003"),
        encoding.encode("utf-8", "ABC"),
        hx("0002 0003"),
        encoding.encode("utf-8", "C:D"),
        hx("0002 0004"),
        encoding.encode("macintosh", "E:Fµ"),
        hx("0002 ffff 413a 42")
    ]);
    testing.assertEqual(findPath($b, 0, len($b)), "E:Fµ");
    testing.assertEqual(findPath($b, 0, len($b) - 8), "C:D");
}
