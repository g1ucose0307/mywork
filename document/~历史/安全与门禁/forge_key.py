#!/usr/bin/env python3
# MAC -> Product Key -> Activation Key
# 依据: PK[i] = MAC[i] ^ K1[i];  Activation 后4字节 A[2..5] = MAC[2..5] ^ K1[2..5] ^ K2[2..5]
import sys
import re

K1 = bytes.fromhex("3D 78 97 E9 A1 55")
K2 = bytes.fromhex("55 3D 78 97 E9 A1")


def parse_mac(s: str) -> bytes:
    h = re.sub(r"[^0-9A-Fa-f]", "", s)
    if len(h) != 12:
        raise ValueError("MAC 必须是 6 字节 / 12 位十六进制")
    return bytes.fromhex(h)


def product_key(mac: bytes) -> bytes:
    return bytes(m ^ k for m, k in zip(mac, K1))


def activation_key(mac: bytes) -> bytes:
    a = bytearray(6)
    a[0] = a[1] = 0x00          # 前 2 字节任意,不参与判定
    for i in range(2, 6):       # 后 4 字节才是真正被校验的部分
        a[i] = mac[i] ^ K1[i] ^ K2[i]
    return bytes(a)


def fmt(b: bytes) -> str:
    return "-".join(f"{b[i]:02X}{b[i + 1]:02X}" for i in (0, 2, 4))


def main() -> None:
    if len(sys.argv) != 2:
        print(f"用法: {sys.argv[0]} AA:BB:CC:DD:EE:FF", file=sys.stderr)
        sys.exit(1)
    mac = parse_mac(sys.argv[1])
    print(f"MAC           : {fmt(mac)}")
    print(f"Product Key   : {fmt(product_key(mac))}")
    print(f"Activation Key: {fmt(activation_key(mac))}")


if __name__ == "__main__":
    main()
