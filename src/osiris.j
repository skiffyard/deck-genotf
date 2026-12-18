# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * NCBI OSIRIS analysis reports: the `.oar` file OSIRIS's analysis writes
 * for a folder of sample files, and the `.oer` file its review window
 * saves after edits. Both are XML of one schema
 * (`OsirisAnalysisReport-2.0.xsd` in OSIRIS's sources), read with the
 * core `xml` library.
 *
 * What is read: the heading (OSIRIS version, kit, ILS channel, the loci of
 * each channel); per sample its file name, sample name, type, notices,
 * and per locus the allele calls (size, height, area, off-ladder state)
 * with the calls they replaced, and per channel the artifacts OSIRIS
 * flagged. Notices (OSIRIS's alerts) are message numbers; `messages` maps
 * each to its text. Lab and standard settings, sample QC values, reviews,
 * acceptances and export specifications are not read.
 *
 * Every failure is `Error{kind: "genotf"}`: bytes that are no UTF-8 XML,
 * a root other than `OsirisAnalysisReport`, a required element missing, a
 * number or boolean that does not parse, a notice whose message is
 * missing. A document too large or deep for `xml` throws its "limit".
 *
 * @module osiris
 * @example
 *   import "@skiffyard/genotf/osiris.j" as osiris;
 *
 *   def r as osiris.Report init osiris.open("GlobalFilerHID.oar");
 *   for (def s in $r.samples) {
 *       for (def l in $s.loci) {
 *           io.printf("%s %s %d calls\n", $s.name, $l.name, len($l.alleles));
 *       }
 *   }
 */
use convert;
use encoding;
use fs;
use lists;
use maps;
use math;
use strings;
use xml;

import "./genotf.j" as genotf;

def const ROOT as string init "OsirisAnalysisReport";

/**
 * A notice's message: what OSIRIS reports about a sample, channel, locus,
 * allele or artifact.
 *
 * @field number {int} its number, which notices refer to
 * @field text {string} its text, with the data OSIRIS appended
 *   (`"Stutter with displacement(s):  -1"`)
 * @field name {string} its message-book name (`smStutter`), `""` when not written
 * @field hidden {bool} whether OSIRIS hides it
 * @field enabled {bool} whether it is in force (a user can disable one)
 * @field critical {bool} whether it is critical
 */
export def struct Message {
    number as int,
    text as string,
    name as string,
    hidden as bool,
    enabled as bool,
    critical as bool
};

/**
 * An allele call at a locus.
 *
 * @field id {int} the peak's id, unique in the file; an artifact entry with the same id is the same
 *   peak
 * @field name {string} the allele (`"15"`, `"X"`, `"OL"`)
 * @field sizeBp {float} size, bp (`BPS`)
 * @field meanBp {float} the size from the mean ladder, bp (`meanbps`); -1.0 when not written
 * @field height {int} height, RFU, rounded
 * @field area {float} peak area; -1.0 when not written
 * @field time {float} the peak's time, seconds; -1.0 when not written
 * @field fit {float} the curve fit; -1.0 when not written
 * @field offLadder {string} `"true"`, `"false"`, `"accepted"` (off-ladder, accepted by the lab
 *   settings), or `""` when not written
 * @field count {int} how many alleles the peak stands for: 2 for a homozygote's single peak, else 1
 * @field disabled {bool} whether a user disabled the call
 * @field interLocus {string} the adjacent locus, for a call between two loci; `""` else
 * @field notices {list of int} its notices' message numbers
 */
export def struct Allele {
    id as int,
    name as string,
    sizeBp as float,
    meanBp as float,
    height as int,
    area as float,
    time as float,
    fit as float,
    offLadder as string,
    count as int,
    disabled as bool,
    interLocus as string,
    notices as list of int
};

/**
 * A locus of a sample.
 *
 * @field name {string} the locus (`D3S1358`, `AMEL`)
 * @field notices {list of int} its notices' message numbers
 * @field alleles {list of Allele} the calls in force
 * @field edited {list of Allele} calls a user's edits replaced (`OldAllele`), oldest first; empty
 *   in an unedited report
 * @field notes {string} the user's notes, `""` for none
 */
export def struct Locus {
    name as string,
    notices as list of int,
    alleles as list of Allele,
    edited as list of Allele,
    notes as string
};

/**
 * The call an artifact peak would make (or makes) at a locus.
 *
 * @field name {string} the allele name, or the nearest one for an artifact
 * @field offLadder {string} `"true"`, `"false"`, `"accepted"`, or `""` when not written
 * @field sizeBp {float} size, bp
 * @field locus {string} the locus
 * @field location {int} 0 inside the locus, -1 left of it, 1 right of it (extended locus)
 */
export def struct ArtifactCall {
    name as string,
    offLadder as string,
    sizeBp as float,
    locus as string,
    location as int
};

/**
 * A peak OSIRIS flagged in a channel: an artifact (pull-up, stutter,
 * spike, ...), or a called allele with notices.
 *
 * @field id {int} the peak's id; an allele call with the same id is the same peak
 * @field level {int} the highest priority of its notices (1 is the most severe); 0 for an allele
 * @field height {int} height, RFU, rounded
 * @field meanBp {float} its size from the mean ladder, bp
 * @field area {float} peak area; -1.0 when not written
 * @field time {float} the peak's time, seconds
 * @field fit {float} the curve fit; -1.0 when not written
 * @field label {string} its notices' texts, one per line, as OSIRIS labels the peak
 * @field disabled {bool} whether a user disabled it
 * @field notices {list of int} its notices' message numbers
 * @field calls {list of ArtifactCall} the allele it is or resembles, at up to two loci
 */
export def struct Artifact {
    id as int,
    level as int,
    height as int,
    meanBp as float,
    area as float,
    time as float,
    fit as float,
    label as string,
    disabled as bool,
    notices as list of int,
    calls as list of ArtifactCall
};

/**
 * A channel of a sample, as far as OSIRIS reports on it.
 *
 * @field number {int} the channel, from 1
 * @field notices {list of int} its notices' message numbers
 * @field artifacts {list of Artifact} its flagged peaks
 */
export def struct Channel {
    number as int,
    notices as list of int,
    artifacts as list of Artifact
};

/**
 * A sample: one sample file.
 *
 * @field name {string} the sample file's name without path and extension
 * @field sampleName {string} the sample name stored in the file, `""` when not written
 * @field type {string} `"Sample"`, `"Ladder"`, `"+Control"`, `"-Control"` (`"Unknown"` after an
 *   analysis failure)
 * @field runStart {string} the run's start as OSIRIS wrote it, `""` when not written
 * @field positiveControl {string} the positive control's name, for a positive control; `""` else
 * @field notices {list of int} the sample's notices' message numbers
 * @field ilsNotices {list of int} the internal lane standard's notices
 * @field channels {list of Channel} the channels with notices or artifacts
 * @field loci {list of Locus} its loci, kit order
 * @field notes {string} the user's sample notes, `""` for none
 */
export def struct Sample {
    name as string,
    sampleName as string,
    type as string,
    runStart as string,
    positiveControl as string,
    notices as list of int,
    ilsNotices as list of int,
    channels as list of Channel,
    loci as list of Locus,
    notes as string
};

/**
 * A channel of the kit, from the heading.
 *
 * @field number {int} the channel, from 1
 * @field dye {string} the dye's name, `""` when not written
 * @field loci {list of string} its loci, in size order
 */
export def struct Dye {
    number as int,
    dye as string,
    loci as list of string
};

/**
 * A decoded report.
 *
 * @field version {string} the OSIRIS version that wrote it (`"2.16 for Linux"`)
 * @field fullVersion {string} its full name (`"OSIRIS 2.16 for Linux"`), `""` when not written
 * @field fileName {string} the report's path when OSIRIS wrote it
 * @field creationTime {int} when it was written, seconds since 1970 (UTC)
 * @field kit {string} the kit (marker set)
 * @field ils {string} the internal lane standard, `""` when not written
 * @field ilsChannel {int} the ILS's channel
 * @field dyes {list of Dye} the kit's channels and their loci
 * @field samples {list of Sample} the samples, file order
 * @field notices {list of int} the notices about the whole folder
 * @field messages {map of int to Message} every notice's message, by number
 */
export def struct Report {
    version as string,
    fullVersion as string,
    fileName as string,
    creationTime as int,
    kit as string,
    ils as string,
    ilsChannel as int,
    dyes as list of Dye,
    samples as list of Sample,
    notices as list of int,
    messages as map of int to Message
};

/**
 * Whether bytes look like an OSIRIS report: the root element
 * `OsirisAnalysisReport` within the first 1024 bytes.
 *
 * @param data {bytes} the bytes
 * @return {bool} whether they look like a report
 */
export func isReport(data as bytes) as bool {
    def head as bytes init $data[0..math.min(len($data), 1024)];
    def text as string init "";
    try {
        $text = encoding.decode("utf-8", $head);
    } catch (e) {
        # a multi-byte character cut at 1024 is not decodable either
        if ($e.kind != "encoding") {
            throw $e;
        }
        return false;
    }
    return strings.contains($text, "<" + ROOT + ">") or strings.contains($text, "<" + ROOT + " ");
}

/**
 * Decode an OSIRIS report (`.oar` or `.oer`).
 *
 * @param data {bytes} the file's bytes
 * @return {Report} its heading, samples and messages
 * @throws {Error} kind "genotf" for bytes that are no OSIRIS report or break its schema; "limit"
 *   from `xml` for an oversized document
 * @example
 *   def r as osiris.Report init osiris.read(fs.readBytes("run.oar"));
 */
export func read(data as bytes) as Report {
    def root as xml.Value init decode($data);
    def rootTag as string init xml.tag($root);
    if ($rootTag != ROOT) {
        fail("not an OSIRIS report: the root element is <{$rootTag}>");
    }
    def r as Report init Report{
        version: text1($root, "Version"),
        fullVersion: text0($root, "FullVersion"),
        fileName: "",
        creationTime: 0,
        kit: "",
        ils: "",
        ilsChannel: 0,
        dyes: [],
        samples: [],
        notices: [],
        messages: messagesOf($root)
    };
    def h as xml.Value init one($root, "Heading");
    $r.fileName = text1($h, "FileName");
    $r.creationTime = int1($h, "CreationTime");
    $r.kit = text1($h, "MarkerSet");
    $r.ilsChannel = int1($h, "ILSchannelNr");
    if (xml.has($h, "RuntimeSettings")) {
        $r.ils = text0(xml.get($h, "RuntimeSettings"), "ls");
    }
    for (def c in xml.findAll($h, "Channel")) {
        def d as Dye init Dye{
            number: int1($c, "ChannelNr"),
            dye: text0($c, "ChannelName"),
            loci: []
        };
        for (def l in xml.findAll($c, "LocusName")) {
            $d.loci[] = strings.trim(xml.text($l));
        }
        $r.dyes[] = $d;
    }
    for (def s in xml.findAll(one($root, "Table"), "Sample")) {
        $r.samples[] = sampleOf($s, $r.messages);
    }
    if (xml.has($root, "DirectoryAlerts")) {
        $r.notices = numbers(xml.get($root, "DirectoryAlerts"), $r.messages);
    }
    return $r;
}

/**
 * Read and decode an OSIRIS report.
 *
 * @param path {string} the file
 * @return {Report} its heading, samples and messages
 * @throws {Error} kind "genotf" as `read`
 */
export func open(path as string) as Report {
    return read(fs.readBytes($path));
}

/**
 * The texts of notices, in the order given.
 *
 * @param r {Report} the report
 * @param numbers {list of int} message numbers (`Sample.notices`, `Allele.notices`, ...)
 * @return {list of string} their texts
 * @throws {Error} kind "genotf" for a number the report has no message for
 * @example
 *   io.printf("%v\n", osiris.texts($r, $r.samples[0].notices));
 */
export func texts(r as Report, numbers as list of int) as list of string {
    def out as list of string init [];
    for (def n in $numbers) {
        if (not maps.has($r.messages, $n)) {
            fail("the report has no message {$n}");
        }
        $out[] = $r.messages[$n].text;
    }
    return $out;
}

/**
 * The alleles each sample shows, per locus: the input of a
 * `@deckyard/forensicgenetics` `Mixture` or `Profile`. Ladders are left
 * out; so are disabled calls, off-ladder calls (`offLadder` `"true"`;
 * `"accepted"` ones count) and loci without calls.
 *
 * @param r {Report} the report
 * @return {list of genotf.Typing} one per sample that is no ladder, file order; `file` is the
 *   sample file's name
 * @example
 *   for (def ty in osiris.typings($r)) {
 *       io.printf("%s %v\n", $ty.sample, $ty.loci);
 *   }
 */
export func typings(r as Report) as list of genotf.Typing {
    def out as list of genotf.Typing init [];
    for (def s in $r.samples) {
        if ($s.type == "Ladder") {
            continue;
        }
        def name as string init $s.sampleName;
        if ($name == "") {
            $name = $s.name;
        }
        def ty as genotf.Typing init genotf.Typing{sample: $name, file: $s.name, loci: {}};
        for (def l in $s.loci) {
            def names as list of string init [];
            for (def a in $l.alleles) {
                if ($a.disabled or $a.offLadder == "true" or $a.name == "" or
                    lists.contains($names, $a.name)) {
                    continue;
                }
                $names[] = $a.name;
            }
            if (len($names) > 0) {
                $ty.loci[$l.name] = $names;
            }
        }
        $out[] = $ty;
    }
    return $out;
}

func fail(message as string) {
    throw Error{kind: "genotf", message: $message};
}

# The root element of UTF-8 XML bytes; malformed text is a "genotf" error,
# a reached cap stays "limit".
func decode(data as bytes) {
    def b as bytes init $data;
    if (len($b) >= 3 and $b[0..3] == encoding.fromText("hex", "efbbbf")) {
        $b = $b[3..];
    }
    try {
        return xml.decode(encoding.decode("utf-8", $b));
    } catch (e) {
        if ($e.kind != "encoding" and $e.kind != "xml") {
            throw $e;
        }
        fail("not an OSIRIS report: {$e.message}");
    }
}

# The one child element of a tag; missing or repeated is an error.
func one(n as xml.Value, tag as string) {
    def found as list of xml.Value init xml.findAll($n, $tag);
    if (len($found) != 1) {
        def parent as string init xml.tag($n);
        fail("<{$parent}> has {len($found)} <{$tag}> elements, not 1");
    }
    return $found[0];
}

# The trimmed text of a required child.
func text1(n as xml.Value, tag as string) {
    return strings.trim(xml.text(one($n, $tag)));
}

# The trimmed text of an optional child, "" without it.
func text0(n as xml.Value, tag as string) {
    if (not xml.has($n, $tag)) {
        return "";
    }
    return text1($n, $tag);
}

func int1(n as xml.Value, tag as string) {
    return intOf(text1($n, $tag), $tag);
}

func intOf(s as string, tag as string) {
    try {
        return convert.toInt($s);
    } catch (e) {
        if ($e.kind != "convert") {
            throw $e;
        }
    }
    fail("<{$tag}> '{$s}' is no whole number");
}

func realOf(s as string, tag as string) {
    try {
        return convert.toFloat($s);
    } catch (e) {
        if ($e.kind != "convert") {
            throw $e;
        }
    }
    fail("<{$tag}> '{$s}' is no number");
}

# A required number.
func real1(n as xml.Value, tag as string) {
    return realOf(text1($n, $tag), $tag);
}

# An optional number, -1.0 without it.
func real0(n as xml.Value, tag as string) {
    if (not xml.has($n, $tag)) {
        return -1.0;
    }
    return real1($n, $tag);
}

# A height: a number of RFU, rounded.
func rfu(n as xml.Value) {
    def v as float init real1($n, "RFU");
    if ($v < -9007199254740992.0 or $v > 9007199254740992.0) {
        fail("<RFU> {$v} is out of range");
    }
    return math.round($v);
}

# An optional xs:boolean, the default without it.
func bool0(n as xml.Value, tag as string, dflt as bool) {
    if (not xml.has($n, $tag)) {
        return $dflt;
    }
    def s as string init text1($n, $tag);
    if ($s == "true" or $s == "1") {
        return true;
    }
    if ($s == "false" or $s == "0") {
        return false;
    }
    fail("<{$tag}> '{$s}' is no boolean");
}

# The MessageNumber children of an element, each checked against the
# report's messages.
func numbers(n as xml.Value, messages as map of int to Message) {
    def out as list of int init [];
    def parent as string init xml.tag($n);
    for (def m in xml.findAll($n, "MessageNumber")) {
        def k as int init intOf(strings.trim(xml.text($m)), "MessageNumber");
        if (not maps.has($messages, $k)) {
            fail("notice {$k} in <{$parent}> has no message");
        }
        $out[] = $k;
    }
    return $out;
}

# The numbers under an optional child, [] without it.
func numbers0(n as xml.Value, tag as string, messages as map of int to Message) {
    if (not xml.has($n, $tag)) {
        return [];
    }
    return numbers(one($n, $tag), $messages);
}

func notes0(n as xml.Value, tag as string) {
    if (not xml.has($n, $tag)) {
        return "";
    }
    return text0(one($n, $tag), "Text");
}

func messagesOf(root as xml.Value) {
    def out as map of int to Message init {};
    if (not xml.has($root, "Messages")) {
        return $out;
    }
    for (def m in xml.findAll(one($root, "Messages"), "Message")) {
        def msg as Message init Message{
            number: int1($m, "MessageNumber"),
            text: text1($m, "Text"),
            name: text0($m, "MsgName"),
            hidden: bool0($m, "Hidden", false),
            enabled: bool0($m, "Enabled", true),
            critical: bool0($m, "Critical", true)
        };
        if (maps.has($out, $msg.number)) {
            fail("message {$msg.number} appears twice");
        }
        $out[$msg.number] = $msg;
    }
    return $out;
}

func sampleOf(s as xml.Value, messages as map of int to Message) {
    def out as Sample init Sample{
        name: text1($s, "Name"),
        sampleName: text0($s, "SampleName"),
        type: text1($s, "Type"),
        runStart: text0($s, "RunStart"),
        positiveControl: text0($s, "PositiveControl"),
        notices: numbers0($s, "SampleAlerts", $messages),
        ilsNotices: numbers0($s, "ILSAlerts", $messages),
        channels: [],
        loci: [],
        notes: notes0($s, "SampleNotes")
    };
    if (xml.has($s, "ChannelAlerts")) {
        for (def c in xml.findAll(one($s, "ChannelAlerts"), "Channel")) {
            def ch as Channel init Channel{
                number: int1($c, "ChannelNr"),
                notices: numbers($c, $messages),
                artifacts: []
            };
            for (def a in xml.findAll($c, "Artifact")) {
                $ch.artifacts[] = artifactOf($a, $messages);
            }
            $out.channels[] = $ch;
        }
    }
    for (def l in xml.findAll($s, "Locus")) {
        def locus as Locus init Locus{
            name: text1($l, "LocusName"),
            notices: numbers0($l, "LocusAlerts", $messages),
            alleles: [],
            edited: [],
            notes: notes0($l, "Notes")
        };
        for (def a in xml.findAll($l, "Allele")) {
            $locus.alleles[] = alleleOf($a, $messages, true);
        }
        for (def a in xml.findAll($l, "OldAllele")) {
            $locus.edited[] = alleleOf($a, $messages, false);
        }
        $out.loci[] = $locus;
    }
    return $out;
}

# An allele call; the notices of a replaced one (`OldAllele`) may name
# messages the report kept only as old ones, so they are not checked.
func alleleOf(a as xml.Value, messages as map of int to Message, check as bool) {
    def notices as list of int init [];
    if ($check) {
        $notices = numbers($a, $messages);
    } else {
        for (def m in xml.findAll($a, "MessageNumber")) {
            $notices[] = intOf(strings.trim(xml.text($m)), "MessageNumber");
        }
    }
    def count as int init 1;
    if (xml.has($a, "Count")) {
        $count = int1($a, "Count");
    }
    return Allele{
        id: int1($a, "Id"),
        name: text1($a, "Name"),
        sizeBp: real1($a, "BPS"),
        meanBp: real0($a, "meanbps"),
        height: rfu($a),
        area: real0($a, "PeakArea"),
        time: real0($a, "Time"),
        fit: real0($a, "Fit"),
        offLadder: offLadder0($a),
        count: $count,
        disabled: bool0($a, "Disabled", false),
        interLocus: text0($a, "InterLocus"),
        notices: $notices
    };
}

func offLadder0(n as xml.Value) {
    def v as string init text0($n, "OffLadder");
    if ($v != "" and $v != "true" and $v != "false" and $v != "accepted") {
        fail("<OffLadder> '{$v}' is none of true, false, accepted");
    }
    return $v;
}

func artifactOf(a as xml.Value, messages as map of int to Message) {
    def out as Artifact init Artifact{
        id: int1($a, "Id"),
        level: int1($a, "Level"),
        height: rfu($a),
        meanBp: real1($a, "meanbps"),
        area: real0($a, "PeakArea"),
        time: real1($a, "Time"),
        fit: real0($a, "Fit"),
        label: text0($a, "Label"),
        disabled: bool0($a, "Disabled", false),
        notices: numbers($a, $messages),
        calls: []
    };
    for (def c in xml.findAll($a, "Allele")) {
        def location as int init 0;
        if (xml.has($c, "Location")) {
            $location = int1($c, "Location");
        }
        $out.calls[] = ArtifactCall{
            name: text1($c, "Name"),
            offLadder: offLadder0($c),
            sizeBp: real1($c, "BPS"),
            locus: text1($c, "Locus"),
            location: $location
        };
    }
    return $out;
}
