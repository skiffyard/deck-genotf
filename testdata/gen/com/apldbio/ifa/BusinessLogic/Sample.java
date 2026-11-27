// SPDX-License-Identifier: LGPL-3.0-only
// SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
package com.apldbio.ifa.BusinessLogic;
import java.io.*;
import java.util.*;
/** Test stand-in: [1] file, [4] name, [5] panel, [8] the analysis record. */
public class Sample implements Externalizable {
    private static final long serialVersionUID = 1L;
    String file, name, panel; ArrayList<MarkerResult> markers;
    public Sample() {}
    public Sample(String file, String name, String panel, ArrayList<MarkerResult> markers) {
        this.file = file; this.name = name; this.panel = panel; this.markers = markers;
    }
    public void writeExternal(ObjectOutput out) throws IOException {
        out.writeInt(14); out.writeInt(1);                         // [0]
        out.writeObject(file);                                     // [1]
        out.writeObject("00000000-0000-0000-0000-000000000001");   // [2]
        out.writeInt(5);                                           // [3]
        out.writeObject(name);                                     // [4]
        out.writeObject(panel);                                    // [5]
        out.writeBoolean(true);                                    // [6]
        out.writeObject(null);                                     // [7]
        out.writeObject(new AnalysisRecord(markers));              // [8]
    }
    public void readExternal(ObjectInput in) {}
}
