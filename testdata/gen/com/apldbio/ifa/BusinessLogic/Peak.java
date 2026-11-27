// SPDX-License-Identifier: LGPL-3.0-only
// SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
package com.apldbio.ifa.BusinessLogic;
import java.io.*;
/** Test stand-in: [0] two ints, then doubles; the third double is the height. */
public class Peak implements Externalizable {
    private static final long serialVersionUID = 1L;
    int dye; double height;
    public Peak() {}
    public Peak(int dye, double height) { this.dye = dye; this.height = height; }
    public void writeExternal(ObjectOutput out) throws IOException {
        out.writeInt(14); out.writeInt(dye);
        out.writeDouble(0.0); out.writeDouble(0.0); out.writeDouble(height);
        out.writeDouble(0.0);
    }
    public void readExternal(ObjectInput in) {}
}
