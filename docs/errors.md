# Errors

Every failure is `Error{kind: "genotf"}`, except what the
dependencies throw for broken input (`"abif"` or `"limit"` under `genescan`, `"javaser"`
or `"limit"` under `genemapper`, `"limit"` from `xml` under `osiris`) and
kind `"limit"` for a sample sheet of more than 1,000,000 cells or a GeneMapper
project whose samples share too many objects.
Damage inside one lane does not fail the document: `Document.issues` lists
it, and the other lanes are read.
