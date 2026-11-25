#!/usr/bin/env python3
"""Decode the SUCI in the first plain NAS Registration Request of a pcap.

Needs no Wireshark: it finds the NAS bytes 7e 00 41 (plain 5GMM, Registration Request)
and decodes the 5GS mobile identity that follows (3GPP TS 24.501 9.11.3.4).

With protection scheme 0 (null scheme) the MSIN is readable in clear. With scheme 1/2
(ECIES Profile A/B) the scheme output is ciphertext. A PQC scheme will make it much larger.

Usage: python3 decode-suci.py capture.pcap
"""
import sys

SCHEMES = {0: "null scheme (NO protection)", 1: "ECIES Profile A (X25519)", 2: "ECIES Profile B (P-256)"}


def bcd(data: bytes) -> str:
    return "".join(f"{b & 0xF:x}{b >> 4:x}" for b in data).replace("f", "")


def main(path: str) -> None:
    raw = open(path, "rb").read()
    pos = raw.find(bytes.fromhex("7e0041"))
    if pos < 0:
        sys.exit("No plain Registration Request (7e 00 41) found in this capture.")
    length = int.from_bytes(raw[pos + 4:pos + 6], "big")
    ident = raw[pos + 6:pos + 6 + length]
    if ident[0] & 0x07 != 1:
        sys.exit(f"Identity type {ident[0] & 7} is not a SUCI (1); maybe a 5G-GUTI re-registration.")
    p = ident[1:4]
    mcc = f"{p[0] & 15}{p[0] >> 4}{p[1] & 15}"
    mnc = f"{p[2] & 15}{p[2] >> 4}" + ("" if p[1] >> 4 == 15 else str(p[1] >> 4))
    scheme = ident[6] & 0x0F
    output = ident[8:]
    print(f"Registration Request at byte offset {pos}")
    print(f"5GS mobile identity ({length} bytes): {ident.hex(' ')}")
    print(f"  SUPI format      : {'IMSI' if (ident[0] >> 4) & 7 == 0 else 'NAI'}")
    print(f"  MCC / MNC        : {mcc} / {mnc}")
    print(f"  Routing indicator: {bcd(ident[4:6])}")
    print(f"  Protection scheme: {scheme} = {SCHEMES.get(scheme, 'unknown / custom (e.g. PQC)')}")
    print(f"  HN public key ID : {ident[7]}")
    print(f"  Scheme output    : {len(output)} bytes: {output.hex()}")
    if scheme == 0:
        print(f"  -> MSIN in clear : {bcd(output)}   SUPI = imsi-{mcc}{mnc}{bcd(output)}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "evidence/pcap/5g-ngap-registration.pcap")
