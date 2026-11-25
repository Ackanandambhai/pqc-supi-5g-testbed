# PQC SUPI Protection in 5G: Open5GS + UERANSIM Testbed

![Open5GS](https://img.shields.io/badge/Open5GS-2.8.0-blue) ![UERANSIM](https://img.shields.io/badge/UERANSIM-3.3.0-blue) ![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04-orange) ![5G SA](https://img.shields.io/badge/5G-Standalone-green) ![License](https://img.shields.io/badge/license-MIT-lightgrey)

**Thesis:** Evaluation and Analysis of a Post-Quantum Cryptography SUPI Protection Scheme in 5G
**Author:** Pankaj Kumar, M.Tech (Information Security)
**Institute:** Motilal Nehru National Institute of Technology (MNNIT) Allahabad, Prayagraj
**Status:** Testbed complete (Nov 2026) · thesis due April 2027

This repository holds the 5G Standalone testbed used for the thesis: configurations, setup scripts, packet captures, measurement results and a step-by-step lab journal (Steps 1-127, Oct-Nov 2026).

**Contents:** [Why this matters](#why-this-matters) · [Testbed](#testbed) · [Results](#results-so-far) · [Layout](#repository-layout) · [Quick start](#quick-start-on-a-prepared-machine) · [Roadmap](#roadmap) · [License](#license)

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

```mermaid
flowchart LR
  subgraph RAN["ran namespace · UERANSIM 3.3.0"]
    UE["UE (nr-ue)<br/>uesimtun0 10.45.0.x<br/>SUPI, K, OPc"]
    GNB["gNB (nr-gnb)<br/>10.10.0.2"]
  end
  subgraph CORE["Ubuntu host · Open5GS 2.8.0"]
    AMF["AMF<br/>NGAP 10.10.0.1:38412"]
    UDM["AUSF · UDM · NRF · PCF<br/>SIDF: SUCI → SUPI (thesis)"]
    SMF["SMF<br/>PFCP 127.0.0.4:8805"]
    UPF["UPF<br/>GTP-U 10.10.0.1:2152<br/>PFCP 172.31.132.17:8805"]
    DN["Data network<br/>ogstun 10.45.0.1 → NAT eno1"]
  end
  UE <-->|"Uu (simulated, UDP 4997)"| GNB
  UE -.->|"N1 NAS"| AMF
  GNB <-->|"N2 NGAP / SCTP"| AMF
  GNB <-->|"N3 GTP-U / UDP"| UPF
  AMF <-->|"SBI HTTP/2"| UDM
  AMF <-->|"SBI HTTP/2"| SMF
  SMF <-->|"N4 PFCP / UDP"| UPF
  UPF <-->|"N6"| DN
  style UDM fill:#dbeafe,stroke:#2563eb,stroke-width:2px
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
| `evidence/` | PCAPs, result files and key Open5GS log lines, indexed in `evidence/README.md` |
| `docs/` | Study guide, progress review, rebuild guide, config changes, tool installation, thesis roadmap, lab journal |
| `environment/` | OS, kernel, CPU and package versions; network snapshot (interfaces, routes, iptables, sockets) |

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

## License

Scripts, documentation and evidence in this repository: [MIT](LICENSE), © 2026 Pankaj Kumar, MNNIT Allahabad.
Configuration files under `configs/` are derived from [Open5GS](https://github.com/open5gs/open5gs) (AGPL-3.0) and [UERANSIM](https://github.com/aligungr/UERANSIM) (GPL-3.0) and remain under those licenses.

## Acknowledgements

MNNIT Allahabad, for the lab machine and network access. Open5GS and UERANSIM projects for the open-source 5G stack.
