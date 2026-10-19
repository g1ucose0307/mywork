"""判据 A（Python 版）：用 GetAdaptersInfo 枚举适配器顺序 —— 与 fcsdll.dll 完全相同的取 MAC 路径。
只读：不写文件、不改配置、不需要管理员权限。

用法：
    python _getadapters.py
    OBSERVED_PK=AABB-CCDD-EEFF python _getadapters.py

本机实测值（实测 Product Key、生效网卡 MAC 前缀）不写进仓库，改由环境变量传入：
    OBSERVED_PK      你实测到的 Product Key，形如 AABB-CCDD-EEFF
    SIBLING_PREFIX   生效网卡所在前缀，形如 AA-BB-CC-DD-EE
"""
import ctypes
import ctypes.wintypes as w
import os

PLACEHOLDER_PK = 'XXXX-XXXX-XXXX'
PLACEHOLDER_PREFIX = 'XX-XX-XX-XX-XX'

OBSERVED = os.environ.get('OBSERVED_PK', PLACEHOLDER_PK)                 # 你实测到的 Product Key
SIBLING_PREFIX = os.environ.get('SIBLING_PREFIX', PLACEHOLDER_PREFIX)    # 生效卡所在前缀
K1_55 = bytes.fromhex('3D7897E9A155')
K1_57 = bytes.fromhex('3D7897E9A157')


class IP_ADDR_STRING(ctypes.Structure):
    pass


IP_ADDR_STRING._fields_ = [
    ('Next', ctypes.POINTER(IP_ADDR_STRING)),
    ('IpAddress', ctypes.c_char * 16),
    ('IpMask', ctypes.c_char * 16),
    ('Context', w.DWORD),
]


class IP_ADAPTER_INFO(ctypes.Structure):
    pass


IP_ADAPTER_INFO._fields_ = [
    ('Next', ctypes.POINTER(IP_ADAPTER_INFO)),
    ('ComboIndex', w.DWORD),
    ('AdapterName', ctypes.c_char * 260),
    ('Description', ctypes.c_char * 132),
    ('AddressLength', w.UINT),
    ('Address', ctypes.c_ubyte * 8),
    ('Index', w.DWORD),
    ('Type', w.UINT),
    ('DhcpEnabled', w.UINT),
    ('CurrentIpAddress', ctypes.POINTER(IP_ADDR_STRING)),
    ('IpAddressList', IP_ADDR_STRING),
    ('GatewayList', IP_ADDR_STRING),
    ('DhcpServer', IP_ADDR_STRING),
    ('HaveWins', w.BOOL),
    ('PrimaryWinsServer', IP_ADDR_STRING),
    ('SecondaryWinsServer', IP_ADDR_STRING),
    ('LeaseObtained', ctypes.c_uint32),
    ('LeaseExpires', ctypes.c_uint32),
]


def fmt(b):
    s = ''.join('%02X' % x for x in b)
    return s[:4] + '-' + s[4:8] + '-' + s[8:]


def macfmt(b):
    return '-'.join('%02X' % x for x in b)


def pk(mac, k1):
    return fmt([mac[i] ^ k1[i] for i in range(6)])


BUF = 65536
size = w.ULONG(BUF)
buf = ctypes.create_string_buffer(BUF)
rc = ctypes.WinDLL('iphlpapi').GetAdaptersInfo(
    ctypes.cast(buf, ctypes.POINTER(IP_ADAPTER_INFO)), ctypes.byref(size))
if rc != 0:
    raise SystemExit('GetAdaptersInfo rc=%d needed=%d' % (rc, size.value))

items = []
p = ctypes.cast(buf, ctypes.POINTER(IP_ADAPTER_INFO))
while p:
    a = p.contents
    mac = bytes(a.Address[:6])
    items.append((mac, a.AddressLength, a.Index,
                  a.Description.decode('latin1', 'replace')))
    p = a.Next

print('\nGetAdaptersInfo 枚举顺序（越靠后越"生效"）：')
for i, (mac, alen, idx, desc) in enumerate(items):
    tag = '  <== 最后一项，getProductKey 实际采用' if i == len(items) - 1 else ''
    print('  [%d] %-20s len=%d ifIndex=%-4d PK(K1[5]=55)=%s  %s%s'
          % (i, macfmt(mac), alen, idx, pk(mac, K1_55), desc[:55], tag))

last_mac, _, _, last_desc = items[-1]
print('\n生效 MAC（链表最后一项）  : %s   (%s)' % (macfmt(last_mac), last_desc[:55]))
print('若 K1[5]=55 的 Product Key: %s' % pk(last_mac, K1_55))
print('若 K1[5]=57 的 Product Key: %s' % pk(last_mac, K1_57))
print('你实测到的 Product Key    : %s' % OBSERVED)
print()
if OBSERVED == PLACEHOLDER_PK:
    print('=> 未提供实测值，跳过比对。用 OBSERVED_PK=<你的Product Key> 重新运行即可。')
elif pk(last_mac, K1_55) == OBSERVED:
    print('=> 与 K1[5]=55 吻合：文档常量无问题，差异来自"取到哪块网卡"')
elif pk(last_mac, K1_57) == OBSERVED:
    print('=> 与 K1[5]=57 吻合：该机器的 fcsdll.dll 末字节与 2022R1.2 包不同（文档常量需按版本勘误）')
else:
    print('=> 两个都对不上：取 MAC 时的适配器集合/顺序与现在不同')

sib = [it for it in items if macfmt(it[0]).startswith(SIBLING_PREFIX)]
print('\n前缀为 %s 的适配器（同板成对地址）：' % SIBLING_PREFIX)
if sib:
    for mac, alen, idx, desc in sib:
        print('  %s  len=%d  %s' % (macfmt(mac), alen, desc))
else:
    print('  （无）')
