# Post-processes paper1_eid.docx tables to the EID rules: full text width, column widths in
# proportion to content, horizontal rules only (top, below the header, bottom), Arial 8 pt.
import sys, docx
from docx.shared import Pt, Inches
from docx.oxml.ns import qn
from docx.oxml import OxmlElement
path = sys.argv[1]
d = docx.Document(path)
TOTAL = 6.5
def el(tag, **attrs):
    e = OxmlElement(tag)
    for k, v in attrs.items(): e.set(qn(k), v)
    return e
for t in d.tables:
    rows = [[c.text for c in r.cells] for r in t.rows]
    ncol = max(len(r) for r in rows)
    def need(i):
        body = max([len(r[i]) for r in rows[1:] if i < len(r)] or [0])
        head = max([len(x) for x in rows[0][i].split()] or [0]) if i < len(rows[0]) else 0
        return max(4, body + 1, head + 2)
    lens = [need(i) for i in range(ncol)]
    lens = [min(l, 60) for l in lens]
    w = [TOTAL * l / sum(lens) for l in lens]
    tblPr = t._tbl.tblPr
    for tag in ('w:tblW', 'w:tblLayout', 'w:tblBorders', 'w:tblStyle'):
        for old in tblPr.findall(qn(tag)): tblPr.remove(old)
    tblPr.append(el('w:tblW', **{'w:w': str(int(TOTAL * 1440)), 'w:type': 'dxa'}))
    tblPr.append(el('w:tblLayout', **{'w:type': 'fixed'}))
    b = el('w:tblBorders')
    for side in ('top', 'bottom'):
        b.append(el('w:' + side, **{'w:val': 'single', 'w:sz': '8', 'w:space': '0', 'w:color': '000000'}))
    for side in ('left', 'right', 'insideH', 'insideV'):
        b.append(el('w:' + side, **{'w:val': 'nil'}))
    tblPr.append(b)
    grid = t._tbl.tblGrid
    for old in grid.findall(qn('w:gridCol')): grid.remove(old)
    for wi in w: grid.append(el('w:gridCol', **{'w:w': str(int(wi * 1440))}))
    for r_i, row in enumerate(t.rows):
        for c_i, cell in enumerate(row.cells):
            cell.width = Inches(w[c_i])
            tcPr = cell._tc.get_or_add_tcPr()
            for old in tcPr.findall(qn('w:tcBorders')): tcPr.remove(old)
            if r_i == 0:
                tb = el('w:tcBorders'); tb.append(el('w:bottom', **{'w:val': 'single', 'w:sz': '4', 'w:space': '0', 'w:color': '000000'}))
                tcPr.append(tb)
            for p in cell.paragraphs:
                p.style = d.styles['Compact']
                p.paragraph_format.line_spacing = 1.0
                pr = p._p.get_or_add_pPr(); mark = pr.find(qn('w:rPr'))
                if mark is None: mark = OxmlElement('w:rPr'); pr.append(mark)
                for old in mark.findall(qn('w:sz')): mark.remove(old)
                mark.append(el('w:sz', **{'w:val': '16'}))
                p.paragraph_format.space_before = Pt(0); p.paragraph_format.space_after = Pt(0)
                p.paragraph_format.first_line_indent = Inches(0)
                for run in p.runs:
                    run.font.name = 'Arial'; run.font.size = Pt(8)
                    rpr = run._element.get_or_add_rPr(); rf = rpr.find(qn('w:rFonts'))
                    if rf is None: rf = OxmlElement('w:rFonts'); rpr.insert(0, rf)
                    for a in ('w:ascii', 'w:hAnsi', 'w:cs'): rf.set(qn(a), 'Arial')
d.save(path)
print('fixed', len(d.tables), 'tables')
