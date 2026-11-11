import collections,hashlib,json,pathlib,socket,struct
root=pathlib.Path(__file__).parent
p=pathlib.Path(r'D:\DE-evidence\P2-NATIVE-SESSION-20261028-162337\original_native_session.pcap')
b=p.read_bytes();h=hashlib.sha256(b).hexdigest();assert h=='ab415c9b417034c1dfd57ad5a982574314620850f157ce38b6ae3e8c81695050'
i=24;rows=[]
while i<len(b):
 s,us,n,o=struct.unpack_from('<IIII',b,i);i+=16;ip=b[i:i+n];i+=n;assert len(ip)==n==o
 ih=(ip[0]&15)*4
 if ip[9]!=17:continue
 sp,dp,ln,_=struct.unpack_from('!HHHH',ip,ih)
 if socket.inet_ntoa(ip[12:16])!='10.30.208.220' or sp!=49484 or socket.inet_ntoa(ip[16:20])!='10.30.208.200' or dp!=8501:continue
 v=ip[ih+8:ih+ln]; seq,typ,mark,plen=struct.unpack_from('!IIHH',v);assert typ==2 and plen==len(v)-12
 rows.append({'seq':seq,'mark':mark,'len':plen,'body':v[12:]})
assert i==len(b) and len(rows)==973
seqs=[r['seq'] for r in rows];assert len(set(seqs))==len(seqs)
groups=[];current=[];errors=[]
for r in rows:
 m=r['mark']
 if m==0:
  if current:errors.append({'seq':r['seq'],'reason':'standalone while partial'});current=[]
  groups.append([r])
 elif m==1:
  if current:errors.append({'seq':r['seq'],'reason':'new start while partial'})
  current=[r]
 elif m==2:
  if not current:errors.append({'seq':r['seq'],'reason':'continuation without start'})
  else:current.append(r)
 elif m==3:
  if not current:errors.append({'seq':r['seq'],'reason':'end without start'})
  else:current.append(r);groups.append(current);current=[]
 else:errors.append({'seq':r['seq'],'reason':'unknown marker'})
if current:errors.append({'seq':current[0]['seq'],'reason':'unfinished at capture end'})
patterns=collections.Counter('/'.join(str(x['mark']) for x in g) for g in groups)
transitions=collections.Counter(str((a['mark'],b['mark'])) for a,b in zip(rows,rows[1:]))
out={'pcap_sha256':h,'flow':'10.30.208.220:49484 -> 10.30.208.200:8501 UDP type 2','records':len(rows),'sequence_min':min(seqs),'sequence_max':max(seqs),'gaps':sorted(set(range(min(seqs),max(seqs)+1))-set(seqs)),'ordered':seqs==sorted(seqs),'marker_count':dict(collections.Counter(str(r['mark']) for r in rows)),'group_patterns':dict(patterns),'reconstructed_groups':len(groups),'errors_under_candidate_rule':errors,'transitions':dict(transitions),'first_fragment_groups':[{'sequence':[r['seq'] for r in g],'markers':[r['mark'] for r in g],'lengths':[r['len'] for r in g],'combined_length':sum(r['len'] for r in g),'combined_sha256':hashlib.sha256(b''.join(r['body'] for r in g)).hexdigest()} for g in groups if len(g)>1][:8],'interpretation':'The 0-alone,1-first,2-middle,3-last model is a candidate derived from this one capture; it is not a complete protocol spec. No injected or loss/reorder tests.'}
(root/'fragment-analysis.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(out,ensure_ascii=False,indent=2))
