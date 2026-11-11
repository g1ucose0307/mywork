import datetime, hashlib, json, pathlib, socket, struct
root=pathlib.Path(__file__).parent
files=[pathlib.Path(r'D:\DE-evidence\P2-NATIVE-SESSION-20261028-162337\original_native_session.pcap'),root/'original_native_session.pcap']
out=[]
for p in files:
 b=p.read_bytes();i=24;matches=[]
 while i<len(b):
  s,us,n,o=struct.unpack_from('<IIII',b,i);i+=16;ip=b[i:i+n];i+=n
  assert n==o==len(ip)
  h=(ip[0]&15)*4
  if ip[9]!=17:continue
  sp,dp,l,_=struct.unpack_from('!HHHH',ip,h);v=ip[h+8:h+l]
  if b'RTFE key is INVALID' in v:
   matches.append({'at':datetime.datetime.fromtimestamp(s+us/1e6,datetime.timezone(datetime.timedelta(hours=8))).isoformat(),'src':socket.inet_ntoa(ip[12:16]),'sport':sp,'dst':socket.inet_ntoa(ip[16:20]),'dport':dp,'length':len(v),'message_offset':v.index(b'RTFE key is INVALID'),'payload_sha256':hashlib.sha256(v).hexdigest(),'header_hex':v[:12].hex()})
 out.append({'pcap':str(p),'sha256':hashlib.sha256(b).hexdigest(),'matches':matches})
(root/'alert-analysis.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(out,ensure_ascii=False,indent=2))
