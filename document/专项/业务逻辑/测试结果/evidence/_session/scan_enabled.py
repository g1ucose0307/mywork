from pathlib import Path
import re
paths=[
 r'C:/Program Files (x86)/Moog/AeroTEST/TestExplorer/TestExplorer.exe',
 r'C:/Program Files (x86)/Moog/AeroTEST/TestExplorer/smartest.exe',
]
for p in paths:
    d=Path(p).read_bytes()
    text=d.decode('latin1','ignore')
    print('FILE', p, 'size', len(d))
    for m in sorted(set(re.findall(r'Enabled.{0,40}', text))):
        if any(k in m for k in ['NOT_AVAILABLE','AVAILABLE','ENABLED','Node']):
            print(repr(m)[:180])
    for tok in ['NOT_AVAILABLE','AVAILABLE','DISABLED','ENABLED','YES','NO']:
        print(tok, text.count(tok))
    print('---')
