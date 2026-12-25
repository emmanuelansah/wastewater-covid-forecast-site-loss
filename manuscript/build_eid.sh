#!/bin/bash
# Builds the EID submission files from paper1_eid.tex and paper1_eid_appendix.tex:
#   paper1_eid.pdf          reading copy (LaTeX), with the figures after the legends
#   paper1_eid.docx         submission manuscript (Word, EID template layout, no figures)
#   paper1_eid_appendix.pdf appendix
# Figures for upload are in figures_eid/ (600 dpi TIFF, one file per panel).
set -e
cd "$(dirname "$0")"
for f in paper1_eid paper1_eid_appendix; do
  pdflatex -interaction=nonstopmode $f.tex > /dev/null || true
  bibtex $f > /dev/null || true
  pdflatex -interaction=nonstopmode $f.tex > /dev/null || true
  pdflatex -interaction=nonstopmode $f.tex > /dev/null || true
  grep -E "^!|undefined" $f.log || true
done
python3 - <<'P'
import re, subprocess
s = open('paper1_eid.tex').read()
s = re.sub(r'%%REVIEW-FIGS-START.*?%%REVIEW-FIGS-END', '', s, flags=re.S)
s = re.sub(r'\\makeatletter.*?\\makeatother', '', s, flags=re.S)
s = s.replace('\\renewcommand{\\refname}{References}\n\\bibliographystyle{vancouver}\n\\bibliography{references}',
              '\\section*{References}\n\nREFSHERE\n')
for m in ['\\RaggedRight', '\\doublespacing', '\\linenumbers', '\\clearpage', '\\bigskip', '\\footnotesize', '\\normalsize']:
    s = s.replace(m + '\n', '\n').replace(m, '')
open('_eid_word.tex', 'w').write(s)
md = subprocess.run(['pandoc', '_eid_word.tex', '-f', 'latex', '-t', 'markdown', '--wrap=none'],
                    capture_output=True, text=True, check=True).stdout
md = md.replace('REFSHERE', '::: {#refs}\n:::')
open('_eid_word.md', 'w').write(md)
subprocess.run(['pandoc', '_eid_word.md', '-o', 'paper1_eid.docx', '--citeproc', '--bibliography=references.bib',
                '--csl=eid.csl', '--reference-doc=eid_reference.docx'], check=True)
P
rm -f _eid_word.tex
python3 fix_docx_tables.py paper1_eid.docx
echo built
