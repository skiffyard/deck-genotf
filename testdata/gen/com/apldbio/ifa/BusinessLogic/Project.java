// SPDX-License-Identifier: LGPL-3.0-only
// SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
package com.apldbio.ifa.BusinessLogic;
import java.io.*;
import java.util.*;
/** Test stand-in: custom data [0] version, [1] name, ..., then the samples. */
public class Project implements Externalizable {
    private static final long serialVersionUID = 1L;
    String name; ArrayList<Sample> samples;
    public Project() {}
    public Project(String name, ArrayList<Sample> samples) { this.name = name; this.samples = samples; }
    public void writeExternal(ObjectOutput out) throws IOException {
        out.writeInt(7);
        out.writeObject(name);
        out.writeObject("tester");
        out.writeObject(samples);
    }
    public void readExternal(ObjectInput in) {}
}
