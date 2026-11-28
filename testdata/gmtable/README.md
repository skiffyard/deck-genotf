<!-- SPDX-License-Identifier: LGPL-3.0-only -->
<!-- SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev> -->

# GeneMapper Genotypes tables

`testTheRealExports` in `src/gmtable_test.j` reads these files. jvc runs
the overlays from a copy of `src/` alone, where this directory is missing;
the test then returns at once, and the other tests build their tables in
code.

They are GeneMapper™ 4 exports of microsatellite genotyping of
anemonefish (*Amphiprion clarkii*, `APCL`, and *Premnas biaculeatus*,
`PRBI`) sampled in the Philippines in 2008, the data of Pinsky et al.
2010 (Evolution, doi:10.1111/j.1558-5646.2010.01003.x): no human data.

| File | Original name | Shape | Licence |
|---|---|---|---|
| `AFG16_PRBI_Genotypes_090724.txt` | `Genotyping/Analysis/Genotyping/AFG16_PRBI Genotypes 090724.txt` | as GeneMapper writes it: every line ended by a tab, `Run Name`, `?` alleles | MIT, Copyright (c) 2020 Malin Pinsky |
| `AFG45_PRBI_Genotypes_090629.txt` | `Genotyping/Analysis/Genotyping/AFG45_PRBI Genotypes 090629.txt` | no `Run Name` column | MIT, Copyright (c) 2020 Malin Pinsky |
| `AFG19_Genotypes_Table_090208.txt` | `Genotyping/Analysis/Genotyping/AFG19 Genotypes Table 090208.txt` | saved again by a spreadsheet: no trailing tab, `FALSE`, whole numbers, quoted panels | MIT, Copyright (c) 2020 Malin Pinsky |

Source: <https://github.com/pinskylab/PhilippinesAnemonefish2008>,
branch `main`, fetched 2026-11-27, unchanged but renamed (spaces to `_`).
The repository's licence:

```text
MIT License

Copyright (c) 2020 Malin Pinsky

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

SHA-256:

```text
b72fded3aa8a966839810e86fed6d7d8fc3f5fa7ad39f2398d9bddc887333331  AFG16_PRBI_Genotypes_090724.txt
d5a7956919632afe33ed04dbe373238236cb623422556e9ef855316cb99a36ea  AFG45_PRBI_Genotypes_090629.txt
366bcbd6cf91a36385ee92d930bd35e33331dbf18645f232cc9c4e01c62706e9  AFG19_Genotypes_Table_090208.txt
```
