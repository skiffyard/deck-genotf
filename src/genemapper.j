# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
# pragma-jennifer-version: >=0.29.0

/**
 * GeneMapper(TM) projects (`.ser`, GeneMapper ID / ID-X): the samples, and
 * per sample and marker the allele calls with their sizes and peak
 * heights, the edit history (calls a user deleted or added) and the peaks
 * the caller dropped. A project is a 64-byte `GeneMapper...` header and a
 * Java serialization stream, decoded with `@skiffyard/javaser`; GeneMapper's
 * classes are Externalizable.
 *
 * What is read, as positions in each object's custom data: `Sample` [1]
 * file, [4] name, [5] panel; `MarkerResult` [1] marker, [5] the calls in
 * force, [6] the edit history, [22] the dropped peaks (each an
 * `ArrayList` of `Allele`); `Allele` [1] name, [4] origin, [5] quality and
 * size (two doubles), [6] its `Peak`, [8] operation, [12] status; `Peak`
 * [0] the third double is the height.
 *
 * Every failure is `Error{kind: "genotf"}`, except what `@skiffyard/javaser`
 * throws for a broken stream (kind "javaser" or "limit") and kind "limit" for
 * samples that share too many objects.
 *
 * @module genemapper
 * @example
 *   import "@skiffyard/genotf/genemapper.j" as genemapper;
 *
 *   def p as genemapper.Project init genemapper.open("Reference Profile Project.ser");
 *   for (def s in $p.samples) {
 *       for (def m in $s.markers) {
 *           io.printf("%s %s %d\n", $s.name, $m.name, len($m.calls));
 *       }
 *   }
 */
use binary;
use encoding;
use fs;
use lists;
use maps;
use math;

import "@skiffyard/javaser/" as javaser;

def const CLASS_PREFIX as string init "com.apldbio.ifa.BusinessLogic.";

# The nodes all samples' walks may visit together. A stream decoded with
# javaser's defaults holds no more, so only shared objects can reach it.
def const MAX_WALKED as int init 2000000;

# javaser node kinds (indexes of `javaser.typeOf`'s names)
def const K_OBJECT as int init 1;
def const K_ARRAY as int init 2;
def const K_STRING as int init 3;
def const K_BLOCK as int init 7;

/**
 * An allele: a call, an entry of the edit history, or a dropped peak.
 *
 * @field name {string} the allele (`"15"`, `"X"`, `"OL"`)
 * @field sizeBp {float} its size, base pairs
 * @field height {int} its peak's height, RFU; -1 without a peak
 * @field quality {float} the quality value GeneMapper stored
 * @field origin {string} who made it: `"HEURISTIC_ENGINE"`, `"USER"`
 * @field operation {string} how: the algorithm, or `"Delete Operation"`; `""` when not recorded
 * @field status {string} `"Created"`, `"Deleted"`, `"Edited"`, or `""`
 */
export def struct Allele {
    name as string,
    sizeBp as float,
    height as int,
    quality as float,
    origin as string,
    operation as string,
    status as string
};

/**
 * One marker of one sample.
 *
 * @field name {string} the marker (`D3S1358`, `AMEL`)
 * @field calls {list of Allele} the calls in force
 * @field history {list of Allele} the edit history: the original call and its deletion record, for
 *   each call a user deleted
 * @field dropped {list of Allele} peaks the caller considered and dropped (under threshold,
 *   filtered)
 */
export def struct Marker {
    name as string,
    calls as list of Allele,
    history as list of Allele,
    dropped as list of Allele
};

/**
 * One sample.
 *
 * @field file {string} its sample file's name
 * @field name {string} its name
 * @field panel {string} the panel it was analysed with
 * @field markers {list of Marker} its markers, project order
 */
export def struct Sample {
    file as string,
    name as string,
    panel as string,
    markers as list of Marker
};

/**
 * A decoded project.
 *
 * @field header {string} the text of its 64-byte header (`GeneMapper4.000`)
 * @field name {string} the project's name
 * @field samples {list of Sample} its samples, project order
 */
export def struct Project {
    header as string,
    name as string,
    samples as list of Sample
};

# A sample's MarkerResult nodes, and how many nodes finding them took.
def struct Under {
    markers as list of int,
    walked as int
};

/**
 * Whether bytes are a GeneMapper project: a `GeneMapper` header and a Java
 * serialization stream at byte 64.
 *
 * @param data {bytes} the bytes
 * @return {bool} whether they are a project
 */
export func isProject(data as bytes) as bool {
    if (len($data) < 68) {
        return false;
    }
    return $data[0..10] == encoding.encode("utf-8", "GeneMapper") and
        $data[64..68] == encoding.fromText("hex", "aced0005");
}

/**
 * Decode a GeneMapper project.
 *
 * @param data {bytes} the project
 * @return {Project} its samples, markers and alleles
 * @throws {Error} kind "genotf" when the bytes are no GeneMapper project or a marker's allele list
 *   is no list; kind "limit" when finding the samples' markers takes more than 2,000,000 steps; what
 *   `@skiffyard/javaser` throws for a broken stream
 * @example
 *   def p as genemapper.Project init genemapper.read(fs.readBytes("project.ser"));
 */
export func read(data as bytes) as Project {
    if (not isProject($data)) {
        throw Error{
            kind: "genotf",
            message: "not a GeneMapper project: no GeneMapper header and stream"
        };
    }
    def opts as javaser.Options init javaser.defaults();
    $opts.offset = 64;
    def s as javaser.Stream init javaser.decodeWith($data, $opts);
    def p as Project init Project{header: headerText($data), name: "", samples: []};
    def projects as list of int init objectsOf($s, CLASS_PREFIX + "Project");
    if (len($projects) > 0) {
        $p.name = textAt($s, customOf($s, $projects[0]), 1);
    }
    def samples as list of int init objectsOf($s, CLASS_PREFIX + "Sample");
    def leads as map of int to bool init leadsToMarkers($s, $samples);
    def walked as int init 0;
    for (def n in $samples) {
        def under as Under init markersUnder($s, $n, $leads, MAX_WALKED - $walked);
        $walked = $walked + $under.walked;
        $p.samples[] = sample($s, $n, $under.markers);
    }
    return $p;
}

/**
 * Read and decode a GeneMapper project.
 *
 * @param path {string} the file
 * @return {Project} its samples, markers and alleles
 * @throws {Error} kind "genotf" when the file is no GeneMapper project
 */
export func open(path as string) as Project {
    return read(fs.readBytes($path));
}

# A big-endian double; NaN or infinity is a broken project (the exponent's
# bits all set).
func real(b as bytes, at as int) {
    if (((binary.readInt("be", $b, $at, 8) >> 52) & 0x7FF) == 0x7FF) {
        throw Error{kind: "genotf", message: "a GeneMapper number at byte {$at} is not finite"};
    }
    return binary.readFloat("be", $b, $at, 8);
}

# A peak height, stored as a double: within 2^53 either way, where a double
# still holds every whole number.
func height(v as float) {
    if ($v < -9007199254740992.0 or $v > 9007199254740992.0) {
        throw Error{kind: "genotf", message: "a GeneMapper peak height of {$v} is out of range"};
    }
    return math.round($v);
}

func headerText(data as bytes) {
    def end as int init binary.indexOf($data[0..64], binary.make(1));
    if ($end < 0) {
        $end = 64;
    }
    return encoding.decode("macintosh", $data[0..$end]);
}

# Every object of a class, in stream order. The Stream's tables are read
# directly: a call into javaser per node would rebuild the Stream each time.
func objectsOf(s as javaser.Stream, cls as string) {
    def out as list of int init [];
    for (def n in 0..len($s.kinds)) {
        if ($s.kinds[$n] == K_OBJECT and $s.classNames[$s.classOf[$n]] == $cls) {
            $out[] = $n;
        }
    }
    return $out;
}

# Whether a node is of a kind that has children: javaser lists them for
# objects and arrays only.
func hasChildren(s as javaser.Stream, n as int) {
    return $s.kinds[$n] == K_OBJECT or $s.kinds[$n] == K_ARRAY;
}

# An object's custom data (what writeExternal wrote), in order.
func customOf(s as javaser.Stream, n as int) {
    def out as list of int init [];
    if ($s.kinds[$n] != K_OBJECT) {
        return $out;
    }
    for (def i in 0..len($s.children[$n])) {
        if ($s.names[$n][$i] == "" and $s.owners[$n][$i] >= 0) {
            $out[] = $s.children[$n][$i];
        }
    }
    return $out;
}

# The text of custom item i, "" when it is missing or no string.
func textAt(s as javaser.Stream, c as list of int, i as int) {
    if ($i >= len($c) or $s.kinds[$c[$i]] != K_STRING) {
        return "";
    }
    return $s.texts[$c[$i]];
}

# The bytes of a block node.
func blockOf(s as javaser.Stream, n as int) {
    def seg as list of int init $s.segments[$n];
    def parts as list of bytes init [];
    for (def k in 0..len($seg) // 2) {
        $parts[] = $s.data[$seg[2 * $k]..$seg[2 * $k] + $seg[2 * $k + 1]];
    }
    return binary.join($parts);
}

func isA(s as javaser.Stream, n as int, short as string) {
    return $s.kinds[$n] == K_OBJECT and $s.classNames[$s.classOf[$n]] == CLASS_PREFIX + $short;
}

func sample(s as javaser.Stream, n as int, results as list of int) {
    def c as list of int init customOf($s, $n);
    def out as Sample init Sample{
        file: textAt($s, $c, 1),
        name: textAt($s, $c, 4),
        panel: textAt($s, $c, 5),
        markers: []
    };
    for (def m in $results) {
        $out.markers[] = marker($s, $m);
    }
    return $out;
}

# The nodes with a MarkerResult below them that a sample reaches: one walk
# down from all samples, one back up from the results. What samples share
# (panel, project, settings) holds none, so no sample's own walk enters it.
func leadsToMarkers(s as javaser.Stream, samples as list of int) {
    def parents as map of int to list of int init {};
    def work as list of int init $samples;
    def queued as map of int to bool init {};
    for (def n in $samples) {
        $queued[$n] = true;
    }
    def up as list of int init [];
    def leads as map of int to bool init {};
    def next as int init 0;
    while ($next < len($work)) {
        def n as int init $work[$next];
        $next = $next + 1;
        if (isA($s, $n, "MarkerResult")) {
            $up[] = $n;
            $leads[$n] = true;
            continue;
        }
        if (not hasChildren($s, $n)) {
            continue;
        }
        for (def child in $s.children[$n]) {
            if ($child == 0) {
                continue;
            }
            if (not maps.has($queued, $child)) {
                $queued[$child] = true;
                $work[] = $child;
            }
            if (not maps.has($parents, $child)) {
                $parents[$child] = [];
            }
            $parents[$child][] = $n;
        }
    }
    $next = 0;
    while ($next < len($up)) {
        def n as int init $up[$next];
        $next = $next + 1;
        # no walk passes through another sample
        if (isA($s, $n, "Sample") or not maps.has($parents, $n)) {
            continue;
        }
        for (def parent in $parents[$n]) {
            if (not maps.has($leads, $parent)) {
                $leads[$parent] = true;
                $up[] = $parent;
            }
        }
    }
    return $leads;
}

# The MarkerResult objects inside a sample (its analysis record holds
# them), in stream order; other samples are not entered. Only nodes in
# `leads` are walked, at most `budget` of them.
func markersUnder(s as javaser.Stream, root as int, leads as map of int to bool, budget as int) {
    # a work list walked by index and never shrunk: removing items by
    # slicing would copy the list on every step
    def seen as map of int to bool init {};
    def work as list of int init [$root];
    $seen[$root] = true;
    def found as list of int init [];
    def next as int init 0;
    while ($next < len($work)) {
        def n as int init $work[$next];
        $next = $next + 1;
        if ($next > $budget) {
            throw Error{kind: "limit", message: "the project's samples share too many objects"};
        }
        if (isA($s, $n, "MarkerResult")) {
            $found[] = $n;
            continue;
        }
        if ($n != $root and isA($s, $n, "Sample")) {
            continue;
        }
        for (def child in $s.children[$n]) {
            if (maps.has($leads, $child) and not maps.has($seen, $child)) {
                $seen[$child] = true;
                $work[] = $child;
            }
        }
    }
    return Under{markers: lists.sort($found), walked: $next};
}

func marker(s as javaser.Stream, n as int) {
    def c as list of int init customOf($s, $n);
    return Marker{
        name: textAt($s, $c, 1),
        calls: alleles($s, $c, 5),
        history: alleles($s, $c, 6),
        dropped: alleles($s, $c, 22)
    };
}

# The alleles of the ArrayList at custom item i; empty when it is absent.
func alleles(s as javaser.Stream, c as list of int, i as int) {
    def out as list of Allele init [];
    if ($i >= len($c) or $s.kinds[$c[$i]] != K_OBJECT) {
        return $out;
    }
    def items as list of int init customOf($s, $c[$i]);
    if (len($items) == 0) {
        throw Error{kind: "genotf", message: "custom item {$i} of a MarkerResult is no ArrayList"};
    }
    for (def k in 1..len($items)) {
        if (isA($s, $items[$k], "Allele")) {
            $out[] = allele($s, $items[$k]);
        }
    }
    return $out;
}

func allele(s as javaser.Stream, n as int) {
    def c as list of int init customOf($s, $n);
    def a as Allele init Allele{
        name: textAt($s, $c, 1),
        sizeBp: 0.0,
        height: -1,
        quality: 0.0,
        origin: textAt($s, $c, 4),
        operation: textAt($s, $c, 8),
        status: textAt($s, $c, 12)
    };
    if (len($c) > 5 and $s.kinds[$c[5]] == K_BLOCK) {
        def b as bytes init blockOf($s, $c[5]);
        if (len($b) >= 16) {
            $a.quality = real($b, 0);
            $a.sizeBp = real($b, 8);
        }
    }
    if (len($c) > 6 and isA($s, $c[6], "Peak")) {
        def pc as list of int init customOf($s, $c[6]);
        if (len($pc) > 0 and $s.kinds[$pc[0]] == K_BLOCK) {
            def pb as bytes init blockOf($s, $pc[0]);
            if (len($pb) >= 32) {
                $a.height = height(real($pb, 24));
            }
        }
    }
    return $a;
}
