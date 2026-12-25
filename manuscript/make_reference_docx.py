# Builds eid_reference.docx: the Word styles pandoc uses, set to the EID template
# (Times New Roman 12 pt, double spaced, left aligned, first-line indent, no space
# between paragraphs, continuous line numbering; table cells in Arial 8 pt).
import docx
from docx.shared import Pt, Inches, RGBColor
from docx.enum.text import WD_LINE_SPACING, WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.oxml import OxmlElement
d = docx.Document('eid_reference.docx')
def setfont(st, name, size, bold=None, italic=None):
    st.font.name = name; st.font.size = Pt(size); st.font.color.rgb = RGBColor(0, 0, 0)
    rpr = st.element.get_or_add_rPr(); rf = rpr.find(qn('w:rFonts'))
    if rf is None: rf = OxmlElement('w:rFonts'); rpr.append(rf)
    for a in ('w:ascii', 'w:hAnsi', 'w:cs', 'w:eastAsia'): rf.set(qn(a), name)
    for a in ('w:asciiTheme', 'w:hAnsiTheme', 'w:cstheme', 'w:eastAsiaTheme'):
        if rf.get(qn(a)) is not None: del rf.attrib[qn(a)]
    if bold is not None: st.font.bold = bold
    if italic is not None: st.font.italic = italic
def spacing(st, double=True, indent=0.5):
    pf = st.paragraph_format
    pf.line_spacing_rule = WD_LINE_SPACING.DOUBLE if double else WD_LINE_SPACING.SINGLE
    pf.space_before = Pt(0); pf.space_after = Pt(0); pf.alignment = WD_ALIGN_PARAGRAPH.LEFT
    pf.first_line_indent = Inches(indent) if indent else Inches(0)
S0 = d.styles
S = {st.name: st for st in S0}
for name in ['Normal', 'Body Text', 'First Paragraph', 'Bibliography', 'Abstract', 'Title', 'Author', 'Date']:
    if name in S:
        setfont(S[name], 'Times New Roman', 12); spacing(S[name], True, 0)
for name in ['Body Text', 'First Paragraph']:
    spacing(S[name], True, 0.5)
for name in ['Heading 1', 'Heading 2', 'Heading 3']:
    setfont(S[name], 'Times New Roman', 12, bold=True, italic=(name != 'Heading 1')); spacing(S[name], True, 0)
for name in ['Compact', 'Table Caption']:
    if name in S:
        setfont(S[name], 'Arial' if name == 'Compact' else 'Times New Roman', 8 if name == 'Compact' else 12)
        spacing(S[name], name != 'Compact', 0)
# page: 1 inch margins and continuous line numbering
sec = d.sections[0]
for m in ('left_margin', 'right_margin', 'top_margin', 'bottom_margin'): setattr(sec, m, Inches(1))
ln = OxmlElement('w:lnNumType'); ln.set(qn('w:countBy'), '1'); ln.set(qn('w:restart'), 'continuous')
sp = sec._sectPr
for old in sp.findall(qn('w:lnNumType')): sp.remove(old)
pg = sp.find(qn('w:pgNumType'))
sp.insert(list(sp).index(sp.find(qn('w:cols'))) if sp.find(qn('w:cols')) is not None else len(sp), ln)
for old in sp.findall(qn('w:pgSz')): sp.remove(old)
pz = OxmlElement('w:pgSz'); pz.set(qn('w:w'), '12240'); pz.set(qn('w:h'), '15840'); sp.insert(0, pz)
d.save('eid_reference.docx')
print('reference docx written')
