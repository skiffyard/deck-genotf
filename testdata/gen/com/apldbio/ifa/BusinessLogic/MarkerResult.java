// SPDX-License-Identifier: LGPL-3.0-only
// SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
package com.apldbio.ifa.BusinessLogic;
import java.io.*;
import java.util.*;
/** Test stand-in: [1] marker, [5] calls, [6] edit history, [22] dropped peaks. */
public class MarkerResult implements Externalizable {
    private static final long serialVersionUID = 1L;
    String marker; ArrayList<Allele> calls, history, dropped;
    public MarkerResult() {}
    public MarkerResult(String marker, ArrayList<Allele> calls, ArrayList<Allele> history, ArrayList<Allele> dropped) {
        this.marker = marker; this.calls = calls; this.history = history; this.dropped = dropped;
    }
    public void writeExternal(ObjectOutput out) throws IOException {
        out.writeInt(8);              // [0]
        out.writeObject(marker);      // [1]
        out.writeInt(1);              // [2]
        out.writeObject(null);        // [3]
        out.writeObject(null);        // [4]
        out.writeObject(calls);       // [5]
        out.writeObject(history);     // [6]
        for (int i = 7; i < 22; i++) {
            out.writeObject(null);    // [7] .. [21]
        }
        out.writeObject(dropped);     // [22]
    }
    public void readExternal(ObjectInput in) {}
}
