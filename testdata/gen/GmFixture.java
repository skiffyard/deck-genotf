// SPDX-License-Identifier: LGPL-3.0-only
// SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
//
// Writes a small GeneMapper-shaped project for the genemapper tests: a
// 64-byte header, then a Java serialization stream of Externalizable
// classes named as GeneMapper's are, writing their data in the order
// GeneMapper's writeExternal does for the fields genemapper.j reads. All
// values are invented; no GeneMapper code or data is involved.
//
//   javac -d /tmp/gm GmFixture.java com/apldbio/ifa/BusinessLogic/*.java
//   java -cp /tmp/gm GmFixture /tmp/gm/project.ser
//
// testdata/gen/embed.j turns the file into the constant in
// src/genemapper_test.j.
import com.apldbio.ifa.BusinessLogic.*;
import java.io.*;
import java.util.*;

public class GmFixture {
    public static void main(String[] args) throws Exception {
        Peak px = new Peak(5, 1200.0), py = new Peak(5, 1100.0);
        Peak p15 = new Peak(1, 900.0), p16 = new Peak(1, 95.0), p14 = new Peak(1, 80.0);
        Allele x = new Allele("X", 80.0, 0.99, px, "HEURISTIC_ENGINE", "GeneMapper HID Allele Calling Algorithm", "Created");
        Allele y = new Allele("Y", 86.0, 0.99, py, "HEURISTIC_ENGINE", "GeneMapper HID Allele Calling Algorithm", "Created");
        Allele a15 = new Allele("15", 110.5, 0.97, p15, "HEURISTIC_ENGINE", "GeneMapper HID Allele Calling Algorithm", "Created");
        Allele a16 = new Allele("16", 114.5, 0.5, p16, "HEURISTIC_ENGINE", "GeneMapper HID Allele Calling Algorithm", "Created");
        Allele d16 = new Allele("16", 114.5, 0.0, p16, "USER", "Delete Operation", "Deleted");
        Allele a14 = new Allele("14", 106.0, 0.0, p14, "HEURISTIC_ENGINE", null, null);

        MarkerResult amel = new MarkerResult("AMEL", list(x, y), null, null);
        MarkerResult d3 = new MarkerResult("D3S1358", list(a15), list(a16, d16), list(a14));
        Sample s1 = new Sample("A01_Sample.fsa", "Sample A", "Panel_v1", list(amel, d3));
        Sample s2 = new Sample("B01_NegCtrl.fsa", "Neg µ Control", "Panel_v1",
            list(new MarkerResult("AMEL", list(), null, null)));
        Project project = new Project("Test Project", list(s1, s2));

        try (FileOutputStream file = new FileOutputStream(args[0])) {
            byte[] header = new byte[64];
            byte[] name = "GeneMapper4.000".getBytes("US-ASCII");
            System.arraycopy(name, 0, header, 0, name.length);
            file.write(header);
            ObjectOutputStream out = new ObjectOutputStream(file);
            out.writeInt(4);
            out.writeObject(project);
            out.close();
        }
    }

    @SafeVarargs
    static <T> ArrayList<T> list(T... items) {
        return new ArrayList<>(Arrays.asList(items));
    }
}
