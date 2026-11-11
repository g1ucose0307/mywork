import collections, hashlib, json, pathlib, socket, struct

root = pathlib.Path(__file__).parent
pcap = pathlib.Path(r'D:\DE-evidence\P2-NATIVE-SESSION-20261028-162337\original_native_session.pcap')
b = pcap.read_bytes()
assert hashlib.sha256(b).hexdigest() == 'ab415c9b417034c1dfd57ad5a982574314620850f157ce38b6ae3e8c81695050'
p = 24
flows = collections.defaultdict(list)
while p < len(b):
    sec, us, n, orig = struct.unpack_from('<IIII', b, p); p += 16
    ip = b[p:p+n]; p += n
    assert len(ip) == n == orig
    h = (ip[0] & 15) * 4
    if ip[9] != 17: continue
    sp, dp, ln, _ = struct.unpack_from('!HHHH', ip, h)
    data = ip[h+8:h+ln]
    src, dst = socket.inet_ntoa(ip[12:16]), socket.inet_ntoa(ip[16:20])
    if len(data) < 12: continue
    if (src, sp, dst, dp) not in [('10.30.208.200',50120,'10.30.208.220',9100),('10.30.208.220',53134,'10.30.208.200',8500),('10.30.208.220',49484,'10.30.208.200',8501),('10.30.208.200',8501,'10.30.208.220',9102)]: continue
    seq, typ, x, ln2 = struct.unpack_from('!IIHH', data)
    flows[(src,sp,dst,dp)].append({'time_us': sec * 1000000 + us, 'seq': seq, 'type': typ, 'field8':x, 'field10':ln2, 'length':len(data), 'body_length':len(data)-12, 'hex_prefix':data[:24].hex()})
assert p == len(b)
out = {'source_sha256':hashlib.sha256(b).hexdigest(),'flows':{}}
for k, rows in flows.items():
    c=collections.Counter(r['seq'] for r in rows)
    out['flows'][str(k)]={'count':len(rows),'unique_sequence':len(c),'repeated_sequences':{str(a):v for a,v in c.items() if v>1},'types':dict(collections.Counter(r['type'] for r in rows)),'field8':dict(collections.Counter(r['field8'] for r in rows)),'body_length_matches_field10':sum(r['field10']==r['body_length'] for r in rows),'first_records':rows[:12]}
for label, source, ack in [('8500',('10.30.208.200',50120,'10.30.208.220',9100),('10.30.208.220',53134,'10.30.208.200',8500)),('8501',('10.30.208.220',49484,'10.30.208.200',8501),('10.30.208.200',8501,'10.30.208.220',9102))]:
    a=collections.Counter(r['seq'] for r in flows[source]); z=collections.Counter(r['seq'] for r in flows[ack])
    out['flows'][label+'_sequence_comparison']={'source_unique':len(a),'ack_unique':len(z),'source_missing_ack':sorted(a.keys()-z.keys()),'ack_without_source':sorted(z.keys()-a.keys()),'matched_unique':len(a.keys() & z.keys()),'count_mismatches':{str(k):[a[k],z[k]] for k in a.keys() & z.keys() if a[k]!=z[k]}}
(root/'session-analysis.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(out,ensure_ascii=False,indent=2))
