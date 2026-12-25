# Software environment

## Analysis

| Component | Version |
|---|---|
| R | 4.6.1 (Linux) and 4.6.2 (Windows 11) for the model fits; 4.6.2 (Linux) for the final scoring and figures |
| CmdStan | 2.40.0 |
| cmdstanr | 0.9.0 |
| data.table | 1.18.6.1 |
| ggplot2 | 4.0.3 |
| patchwork | 1.3.2 |
| posterior | 1.7.1 |
| jsonlite | 2.0.0 |
| scales | 1.4.0 |

R-INLA was used only in the stage 1 pilot (scripts 07 and 08), which compared it with Stan and chose Stan (decision E1 in `analysis/stage1/PILOT_NOTES.md`). It is not needed for any result in the manuscript.

Windows needs Rtools45 to compile the Stan models. The figures use the Arial font.

## Manuscript build

| Component | Version |
|---|---|
| pdfTeX | 3.141592653-2.6-1.40.25 (TeX Live 2023) |
| pandoc | 2.12 |
| Python | 3 with python-docx |

`manuscript/build_eid.sh` compiles the PDF reading copies with pdfLaTeX and BibTeX, then converts the main text to Word with pandoc, the citation style `eid.csl` and the reference document `eid_reference.docx`, and fixes the table layout with `fix_docx_tables.py`.

## Computing

The model fits ran on a Linux laptop, a 24-core Linux workstation, a cloud computing service and a 20-core Windows 11 desktop. The queue runner in `analysis/remote/` resumes from saved files, so the results do not depend on the machine.
