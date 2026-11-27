// SPDX-License-Identifier: LGPL-3.0-only
// SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
package com.apldbio.ifa.BusinessLogic;
import java.io.*;
import java.util.*;
/** Test stand-in: [1] the analysis result. */
public class AnalysisRecord implements Externalizable {
    private static final long serialVersionUID = 1L;
    ArrayList<MarkerResult> markers;
    public AnalysisRecord() {}
    public AnalysisRecord(ArrayList<MarkerResult> markers) { this.markers = markers; }
    public void writeExternal(ObjectOutput out) throws IOException {
        out.writeInt(3);
        out.writeObject(new AnalysisResult(markers));
    }
    public void readExternal(ObjectInput in) {}
}
