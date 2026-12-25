import re,sys
s=open('paper1_eid.tex').read()
t=s[s.index('%%TEXT-START'):s.index('%%TEXT-END')]
parts=re.split(r'\\section\*\{(Methods|Results|Discussion)\}',t)
names=['Intro']+parts[1::2]; bodies=[parts[0]]+parts[2::2]
def wc(x):
    x=re.sub(r'\\url\{[^}]*\}','URL',x); x=re.sub(r'\\citep\{[^}]*\}','',x); x=re.sub(r'%%\S+','',x); x=re.sub(r'\\subsection\*\{([^}]*)\}',r'\1',x); x=re.sub(r'\\text\w+\{([^}]*)\}',r'\1',x); x=re.sub(r'\\[a-zA-Z]+','',x); return len(x.split())
tot=0
for n,b in zip(names,bodies):
    paras=[p for p in b.split('\n\n') if p.strip()]
    print(n, wc(b)+(1 if n!='Intro' else 0), [wc(p) for p in paras]); tot+=wc(b)+(1 if n!='Intro' else 0)
print('TOTAL',tot)
