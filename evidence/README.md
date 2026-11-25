# Experimental evidence

Captured on the lab PC between 21 and 23 November 2026. Open the PCAPs in Wireshark, or use the scripts in `scripts/capture/`.

## Packet captures (`pcap/`)

| File | Step | Interface / filter | What it proves |
| --- | --- | --- | --- |
| `5g-gtpu-capture.pcap` | 104-105 | `veth-ran`, UDP 2152 | 8 GTP-U packets (4 UL, 4 DL) of a UE ping; UL TEID 0x0000b1cd, DL TEID 0x00000001 |
| `5g-https-gtpu.pcap` | 110 | `veth-ran`, UDP 2152 | 29 GTP-U packets carrying the UE's TCP/HTTPS session to the campus proxy |
| `5g-ngap-registration.pcap` | 113-115 | `veth-ran`, SCTP 38412 | Fresh registration: 11 NGAP messages, NAS Registration / Authentication / Security Mode; **SUCI with null scheme, MSIN in clear** |
| `5g-pfcp-session.pcap` | 117 | `lo`, UDP 8805 | 24 PFCP heartbeats (SMF-UPF and SGW-C-SGW-U) |
| `5g-pfcp-new-session.pcap` | 119-121 | `lo`, UDP 8805 | PFCP Session Establishment (50/51) and Modification (52/53); PDR/FAR/QER/URR rules; UE IP 10.45.0.5 |
| `5g-gtpu-pfcp-verification.pcap` | 122 | `veth-ran`, UDP 2152 | GTP-U TEIDs 0x0000896a / 0x00000002, identical to the PFCP F-TEIDs |

## Results (`results/`)

| File | Step | Result |
| --- | --- | --- |
| `5g-https-gtpu-report.csv` | 111 | 29 GTP-U/TCP packet records: times, inner/outer IPs, ports, TCP flags, TEIDs |
| `5g-ue-upf-ping-results.txt` | 124 | 20/20 replies, 0% loss, RTT min/avg/max 1.043/1.883/2.250 ms |
| `5g-uplink-throughput.txt` | 125.3 | 1.82 GBytes in 20 s, 781 Mbps, 1,150 retransmissions |
| `5g-downlink-throughput.txt` | 125.4 | 1.61 GBytes in 20 s, 691 Mbps, 1,502 retransmissions |
| `5g-tcp-retransmission-test.txt` | 127 | Repeat uplink with congestion window: 779 Mbps, 1,140 retransmissions, cwnd 93-150 KBytes |

## Logs (`logs/`)

| File | What it shows |
| --- | --- |
| `key-events.md` | Verbatim Open5GS log lines for each milestone: gNB N2 accepted, null-scheme SUCI `suci-0-999-70-0000-0-0-0000000001`, Synch failure and Registration complete, PFCP failures to 127.0.0.7, PFCP associated after the fix, UE IPs 10.45.0.2 and 10.45.0.5 |

## Reproduce a check

```bash
python3 scripts/capture/decode-suci.py evidence/pcap/5g-ngap-registration.pcap
./scripts/capture/nas-messages.sh evidence/pcap/5g-ngap-registration.pcap
tshark -r evidence/pcap/5g-gtpu-pfcp-verification.pcap -Y gtp -T fields -e ip.src -e ip.dst -e gtp.teid
```

Limitations: simulated radio (UERANSIM), single host, short single-stream tests. Do not read RTT or throughput as 5G air-interface performance.
