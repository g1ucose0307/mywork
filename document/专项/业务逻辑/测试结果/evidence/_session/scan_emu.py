from pathlib import Path
text=Path(r'C:/Program Files (x86)/Moog/AeroTEST/SmarTEST Hardware Emulators/RTFE/ntsim_sbc.exe').read_bytes().decode('latin1','ignore')
out=[]
for token in ['NOT_AVAILABLE','AVAILABLE','Enabled','SmarTESTRtfeConfig','YES','NO']:
    count=text.count(token)
    out.append(f'{token} count={count}')
idx=text.find('SmarTESTRtfeConfig')
out.append('SmarTESTRtfeConfig idx='+str(idx))
if idx>=0:
    frag=text[idx:idx+400]
    frag=''.join(ch if 32<=ord(ch)<127 else '.' for ch in frag)
    out.append(frag)
# nearby Enabled enum
i=0
n=0
while n<8:
    i=text.find('Enabled', i)
    if i<0: break
    frag=text[max(0,i-40):i+80]
    frag=''.join(ch if 32<=ord(ch)<127 else '.' for ch in frag)
    if 'Node' in frag or 'NOT_AVAILABLE' in frag or 'IP' in frag:
        out.append(frag); n+=1
    i+=1
Path(r'C:/Users/Geng/Desktop/test/test/evidence/_session/scan_emu.txt').write_text('\n'.join(out), encoding='utf-8')
print('ok')
