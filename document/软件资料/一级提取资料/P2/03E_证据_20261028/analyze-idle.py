import collections,hashlib,json,pathlib,socket,statistics,struct
root=pathlib.Path(__file__).parent
p=root/'original_native_session.pcap';b=p.read_bytes();m=json.loads((root/'capture.json').read_text(encoding='utf-8-sig'))
assert hashlib.sha256(b).hexdigest()==m['file']['sha256']
i=24;flows=collections.defaultdict(list);count=0
while i<len(b):
 s,us,n,o=struct.unpack_from('<IIII',b,i);i+=16;ip=b[i:i+n];i+=n;assert n==o==len(ip);count+=1
 h=(ip[0]&15)*4
 if ip[9]!=17:continue
 sp,dp,ln,_=struct.unpack_from('!HHHH',ip,h);v=ip[h+8:h+ln]
 src,dst=socket.inet_ntoa(ip[12:16]),socket.inet_ntoa(ip[16:20])
 if src not in ('10.30.208.200','10.30.208.220') or dst not in ('10.30.208.200','10.30.208.220') or len(v)<12:continue
 if not (sp in (8500,8501,9100,9102) or dp in (8500,8501,9100,9102)):continue
 seq,typ,x,y=struct.unpack_from('!IIHH',v)
 flows[str((src,sp,dst,dp))].append({'t':s+us/1e6,'seq':seq,'type':typ,'field8':x,'field10':y,'length':len(v),'body_hex':v[12:].hex()})
assert count==m['record_count']
out={'source_sha256':m['file']['sha256'],'record_count':count,'flows':{}}
for k,rows in flows.items():
 intervals=[round(rows[j]['t']-rows[j-1]['t'],4) for j in range(1,len(rows))]
 out['flows'][k]={'count':len(rows),'types':dict(collections.Counter(r['type'] for r in rows)),'bodies':dict(collections.Counter(r['body_hex'] for r in rows)),'first_sequence':rows[0]['seq'],'last_sequence':rows[-1]['seq'],'interval_seconds_min_median_max':[min(intervals),statistics.median(intervals),max(intervals)] if intervals else None,'first_three':rows[:3]}
(root/'idle-analysis.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(out,ensure_ascii=False,indent=2))
