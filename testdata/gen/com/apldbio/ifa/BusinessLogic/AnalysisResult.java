// SPDX-License-Identifier: LGPL-3.0-only
// SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
package com.apldbio.ifa.BusinessLogic;
import java.io.*;
import java.util.*;
/** Test stand-in: [3] the marker results. */
public class AnalysisResult implements Externalizable {
    private static final long serialVersionUID = 1L;
    ArrayList<MarkerResult> markers;
    public AnalysisResult() {}
    public AnalysisResult(ArrayList<MarkerResult> markers) { this.markers = markers; }
    public void writeExternal(ObjectOutput out) throws IOException {
        out.writeInt(3);
        out.writeObject(new ArrayList<Object>());
        out.writeObject(null);
        out.writeObject(markers);
    }
    public void readExternal(ObjectInput in) {}
}
