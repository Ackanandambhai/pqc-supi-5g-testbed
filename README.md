# PQC SUPI Protection in 5G: Open5GS + UERANSIM Testbed

M.Tech (Information Security) thesis work, MNNIT Allahabad.
**Thesis:** Evaluation and Analysis of a Post-Quantum Cryptography SUPI Protection Scheme in 5G.

This repository holds the 5G Standalone testbed used for the thesis: configurations, setup scripts, packet captures, measurement results and a step-by-step lab journal (Steps 1-127, Oct-Nov 2026).

## Why this matters

A 5G phone sends its identity in the first, unencrypted registration message, concealed as a **SUCI** with ECIES (X25519 or P-256). A large quantum computer running Shor's algorithm breaks both curves, so recorded SUCIs could be de-concealed later (*harvest now, decrypt later*). The thesis replaces the ECIES key agreement with a post-quantum KEM (ML-KEM, FIPS 203) and evaluates the cost.

The testbed already shows the problem. The UE uses `protectionScheme: 0`, and our own capture exposes the MSIN:

```
$ python3 scripts/capture/decode-suci.py evidence/pcap/5g-ngap-registration.pcap
  MCC / MNC        : 999 / 70
  Protection scheme: 0 = null scheme (NO protection)
  Scheme output    : 5 bytes: 0000000010
  -> MSIN in clear : 0000000001   SUPI = imsi-999700000000001
```

## Testbed

```
 ran namespace (UERANSIM 3.3.0)            Ubuntu host (Open5GS 2.8.0)
 +---------------------------+            +----------------------------------------+
 | UE  uesimtun0 10.45.0.x   |  N1 (NAS)  | AMF  NGAP 10.10.0.1:38412  -- SBI --  AUSF/UDM/NRF/PCF
 |   | Uu (simulated)        | - - - - -> |  | SBI HTTP/2 :7777                    |
 | gNB 10.10.0.2 (veth)      |  N2 NGAP   | SMF  PFCP 127.0.0.4:8805               |
 |                           | ---------> |  | N4 PFCP                             |
 |                           |  N3 GTP-U  | UPF  GTP-U 10.10.0.1:2152 -- N6 --> ogstun 10.45.0.1 -> NAT eno1
 +---------------------------+ ---------> +----------------------------------------+
```

| Item | Value |
| --- | --- |
| Host | HP EliteDesk 800 G1, Intel i7-4770 (8 threads), Ubuntu 24.04.5, kernel 6.8.0-146 |
| Core | Open5GS 2.8.0, MongoDB 8.0.32, WebUI on :9999 |
| RAN | UERANSIM 3.3.0, upstream commit `f0059d43` (configs changed only) |
| PLMN / TAC / slice / DNN | 999-70 / 1 / SST 1 / `internet` |
| Test subscriber | `imsi-999700000000001` (UERANSIM default test K/OPc) |
| Analysis | TShark / Wireshark 4.6.6, iperf3 3.16 |

## Results so far

| Experiment | Result | Evidence |
| --- | --- | --- |
| gNB NG Setup, UE registration with 5G-AKA | Success | `evidence/pcap/5g-ngap-registration.pcap` |
| NAS security transition | Header types 0 -> 3 -> 4 -> 2 | same file |
| PFCP association + session establishment/modification | Accepted (4 PDR, 3 FAR, 1 QER, 1 URR) | `5g-pfcp-new-session.pcap` |
| GTP-U TEIDs match PFCP F-TEIDs | UL 0x0000896a, DL 0x00000002 | `5g-gtpu-pfcp-verification.pcap` |
| UE -> UPF ping (20 packets) | 0% loss, avg RTT 1.883 ms | `evidence/results/5g-ue-upf-ping-results.txt` |
| HTTPS from UE via campus proxy | HTTP 200, TCP handshake inside GTP-U | `5g-https-gtpu.pcap`, `5g-https-gtpu-report.csv` |
| TCP throughput, 1 stream, 20 s | UL 781 Mbps, DL 691 Mbps (repeat UL: 779 Mbps) | `evidence/results/*throughput*.txt` |

All numbers come from a simulated RAN on one PC and are not 5G radio performance. External ICMP is blocked by the campus network; HTTPS works through the proxy.

## Repository layout

| Path | Contents |
| --- | --- |
| `configs/open5gs/` | Working Open5GS YAML files; `originals/` holds the versions before each fix |
| `configs/ueransim/` | gNB and UE configs + a patch against upstream UERANSIM |
| `scripts/` | Namespace setup, UE data path (NAT/routes), gNB/UE start, config installer |
| `scripts/capture/` | Registration capture, NAS listing, GTP-U TEIDs, iperf3, SUCI decoder |
| `systemd/` | `5g-network.service` and AMF/UPF ordering drop-ins |
| `evidence/` | PCAPs and result files, indexed in `evidence/README.md` |
| `docs/` | Rebuild guide, config changes, tool installation, thesis roadmap, lab journal |
| `environment/` | OS, kernel, CPU and package versions of the lab PC |

## Quick start (on a prepared machine)

```bash
sudo ./scripts/install-configs.sh        # once: configs + 5g-network.service
sudo ./scripts/start-gnb.sh              # terminal 1
sudo ./scripts/start-ue.sh               # terminal 2
sudo ./scripts/ue-data-path.sh eno1      # terminal 3: NAT + UE default route
sudo ip netns exec ran ping -I uesimtun0 -c 4 10.45.0.1
```

Full rebuild from a clean Ubuntu: [`docs/reproduce.md`](docs/reproduce.md).

## Not in this repository (on purpose)

Private keys (`/etc/open5gs/tls/*.key`, `/etc/open5gs/hnet/*.key`), the MongoDB dump, proxy credentials (`/etc/apt/apt.conf.d/95proxies`, Docker `proxy.conf`), raw Open5GS logs (~98 MB) and the UERANSIM source tree. See `.gitignore`.

## Roadmap

Dec 2026 baseline with ECIES Profile A/B · Jan 2027 ML-KEM benchmarks and scheme design · Feb implementation in UERANSIM + Open5GS SIDF · Mar evaluation · Apr thesis. Details: [`docs/thesis-roadmap.md`](docs/thesis-roadmap.md).
