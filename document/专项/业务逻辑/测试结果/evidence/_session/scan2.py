from pathlib import Path
text=Path(r'C:/Program Files (x86)/Moog/AeroTEST/TestExplorer/smartest.exe').read_bytes().decode('latin1','ignore')
idx=0
count=0
while count<20:
    i=text.find('NOT_AVAILABLE', idx)
    if i<0: break
    print(repr(text[max(0,i-80):i+80]))
    print('---')
    idx=i+1; count+=1
print('AVAILABLE contexts')
idx=0; count=0
while count<15:
    i=text.find('AVAILABLE', idx)
    if i<0: break
    frag=text[max(0,i-40):i+40]
    if 'NOT_AVAILABLE' not in frag:
        print(repr(frag)); count+=1
    idx=i+1
