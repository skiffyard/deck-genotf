// SPDX-License-Identifier: LGPL-3.0-only
// SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
package com.apldbio.ifa.BusinessLogic;
import java.io.*;
/** Test stand-in: [1] name, [4] origin, [5] quality and size, [6] peak, [8] operation, [12] status. */
public class Allele implements Externalizable {
    private static final long serialVersionUID = 1L;
    String name, origin, operation, status; double size, quality; Peak peak;
    public Allele() {}
    public Allele(String name, double size, double quality, Peak peak, String origin, String operation, String status) {
        this.name = name; this.size = size; this.quality = quality; this.peak = peak;
        this.origin = origin; this.operation = operation; this.status = status;
    }
    public void writeExternal(ObjectOutput out) throws IOException {
        out.writeInt(4);                                        // [0]
        out.writeObject(name);                                  // [1]
        out.writeObject("tester");                              // [2]
        out.writeObject(new java.sql.Timestamp(0L));            // [3]
        out.writeObject(origin);                                // [4]
        out.writeDouble(quality); out.writeDouble(size);        // [5]
        out.writeObject(peak);                                  // [6]
        out.writeObject(null);                                  // [7]
        out.writeObject(operation);                             // [8]
        out.writeInt(0); out.writeInt(0); out.writeBoolean(false); // [9]
        out.writeObject(null);                                  // [10]
        out.writeInt(1);                                        // [11]
        out.writeObject(status);                                // [12]
    }
    public void readExternal(ObjectInput in) {}
}
