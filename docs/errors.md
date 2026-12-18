<!-- SPDX-License-Identifier: LGPL-3.0-only -->
<!-- SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev> -->

# Errors

Every failure is `Error{kind: "genotf"}`, except what the
dependencies throw for broken input (`"abif"` or `"limit"` under `genescan`, `"javaser"`
or `"limit"` under `genemapper`, `"limit"` from `xml` under `osiris`).
Damage inside one lane does not fail the document: `Document.issues` lists
it, and the other lanes are read.
