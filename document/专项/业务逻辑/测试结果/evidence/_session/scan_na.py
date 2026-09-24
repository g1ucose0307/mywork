from pathlib import Path
text=Path(r'C:/Program Files (x86)/Moog/AeroTEST/SmarTEST Hardware Emulators/RTFE/ntsim_sbc.exe').read_bytes().decode('latin1','ignore')
out=[]
i=0; n=0
while n<10:
    i=text.find('NOT_AVAILABLE', i)
    if i<0: break
    frag=text[max(0,i-80):i+80]
    frag=''.join(ch if 32<=ord(ch)<127 else '.' for ch in frag)
    out.append(frag)
    n+=1; i+=1
Path(r'C:/Users/Geng/Desktop/test/test/evidence/_session/scan_na.txt').write_text('\n---\n'.join(out), encoding='utf-8')
print('n', n)
