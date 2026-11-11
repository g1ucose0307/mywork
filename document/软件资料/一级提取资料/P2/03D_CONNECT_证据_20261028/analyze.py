import collections, datetime, hashlib, json, pathlib, socket, struct

root = pathlib.Path(__file__).parent
meta = json.loads((root / 'capture.json').read_text(encoding='utf-8-sig'))
data = (root / 'original_native_session.pcap').read_bytes()
assert hashlib.sha256(data).hexdigest() == meta['file']['sha256']
assert struct.unpack_from('<IHHIIII', data)[-1] == 101
pos = 24
packets, udp = [], []
while pos < len(data):
    sec, us, n, original = struct.unpack_from('<IIII', data, pos); pos += 16
    b = data[pos:pos+n]; pos += n
    assert len(b) == n == original and b[0] >> 4 == 4 and struct.unpack_from('!H', b, 2)[0] == n
    packets.append(b); h = (b[0] & 15) * 4
    if b[9] != 17: continue
    sp, dp, ln, _ = struct.unpack_from('!HHHH', b, h)
    pay = b[h+8:h+ln]
    assert len(pay) == ln-8
    row = {'time': datetime.datetime.fromtimestamp(sec+us/1e6, datetime.timezone(datetime.timedelta(hours=8))).isoformat(), 'src': socket.inet_ntoa(b[12:16]), 'sport': sp, 'dst': socket.inet_ntoa(b[16:20]), 'dport': dp, 'length': len(pay), 'hex': pay.hex(), 'sha256': hashlib.sha256(pay).hexdigest()}
    if len(pay) >= 12 and (sp in (8500,8501,9100,9102) or dp in (8500,8501,9100,9102)):
        row['header'] = {'sequence_u32_be': struct.unpack_from('!I', pay)[0], 'kind_u32_be': struct.unpack_from('!I', pay,4)[0], 'field8_u16_be': struct.unpack_from('!H',pay,8)[0], 'field10_u16_be': struct.unpack_from('!H',pay,10)[0]}
    udp.append(row)
assert pos == len(data) and len(packets) == meta['record_count']
neg = [r for r in udp if r['sport'] in (9000,9001) or r['dport'] in (9000,9001)]
for r in neg: r['ascii_escaped'] = bytes.fromhex(r['hex']).decode('ascii',errors='backslashreplace')
flows = collections.Counter((r['src'],r['sport'],r['dst'],r['dport']) for r in udp)
session = [r for r in udp if r.get('header')]
summary = {'pcap_sha256':meta['file']['sha256'],'record_count':len(packets),'unique_full_ip_packets':len(set(packets)), 'udp_flow_counts':[{'src':k[0],'sport':k[1],'dst':k[2],'dport':k[3],'records':v} for k,v in flows.items()], 'negotiation':neg,'session_first_40':session[:40], 'session_kind_counts':dict(collections.Counter(str((r['src'],r['sport'],r['dst'],r['dport'],r['header']['kind_u32_be'],r['length'])) for r in session)), 'scope':'Counts are captured IPv4 records; duplicates and host capture artifacts possible. Field meanings require independent validation.'}
(root/'analysis.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps({'records':len(packets),'unique':len(set(packets)),'negotiation':neg,'session_kind_counts':summary['session_kind_counts']},ensure_ascii=False,indent=2))
