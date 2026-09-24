from pathlib import Path
text=Path(r'C:/Program Files (x86)/Moog/AeroTEST/TestExplorer/smartest.exe').read_bytes().decode('latin1','ignore')
out=[]
for token in ['YESNO','ENABLED','NOT_AVAILABLE','SmarTESTRtfeConfig','Node Number','hw_config']:
    i=text.find(token)
    out.append(token+' idx='+str(i))
    if i>=0:
        frag=text[max(0,i-60):i+80]
        frag=''.join(ch if 32<=ord(ch)<127 else '.' for ch in frag)
        out.append(frag)
Path(r'C:/Users/Geng/Desktop/test/test/evidence/_session/scan2_out.txt').write_text('\n'.join(out), encoding='utf-8')
print('wrote', len(out))
