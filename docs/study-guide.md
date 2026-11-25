# Study guide: registration, authentication and packet flow in this testbed

How the 5G SA testbed works, explained with its own captures and logs. File names refer to `evidence/`. The architecture diagram is in the [README](../README.md#testbed) and the registration sequence in [docs/README.md](README.md).

The one sentence to remember: **the control plane decides (who you are, are you allowed, which tunnel to use); the user plane carries (your packets inside GTP-U tunnels).** In 5G these are separate: AMF and SMF decide, UPF carries.

## 1. Network functions and interfaces

| Function | Full name | Job in one line | Seen in this testbed as |
| --- | --- | --- | --- |
| UE | User Equipment | The phone; holds SUPI, key K, OPc | `nr-ue`, `uesimtun0` = 10.45.0.x |
| gNB | Next-generation NodeB | Base station; relays NAS, builds GTP-U tunnels | `nr-gnb`, 10.10.0.2 |
| AMF | Access and Mobility Management Function | Front door: registration, NAS security, mobility | NGAP on 10.10.0.1:38412 |
| AUSF | Authentication Server Function | Runs 5G-AKA, checks RES* | HTTP/2 SBI |
| UDM | Unified Data Management | Subscriber profile, authentication vectors; **its SIDF de-conceals SUCI to SUPI** | HTTP/2 SBI |
| UDR | Unified Data Repository | Database behind UDM/PCF | MongoDB `open5gs` |
| SMF | Session Management Function | Creates PDU sessions, assigns UE IP, programs the UPF | PFCP from 127.0.0.4:8805 |
| UPF | User Plane Function | Forwards user packets, enforces rules | PFCP 172.31.132.17:8805, GTP-U 10.10.0.1:2152, `ogstun` 10.45.0.1 |
| PCF | Policy Control Function | QoS policy (the 1 Gbps AMBR) | HTTP/2 SBI |
| NRF | NF Repository Function | NFs register and discover each other | HTTP/2 SBI |

| Interface | Between | Protocol stack (top to bottom) | Port | Evidence |
| --- | --- | --- | --- | --- |
| Uu (simulated) | UE - gNB | Real 5G: RRC/PDCP/RLC/MAC/PHY. UERANSIM: its RLS protocol over UDP | UDP 4997 | gNB logs |
| N1 | UE - AMF | NAS-5GS, carried inside RRC then NGAP | - | `5g-ngap-registration.pcap` |
| N2 | gNB - AMF | NGAP / SCTP / IP | SCTP 38412 | same |
| N3 | gNB - UPF | User IP / GTP-U / UDP / IP | UDP 2152 | `5g-gtpu-*.pcap` |
| N4 | SMF - UPF | PFCP / UDP / IP | UDP 8805 | `5g-pfcp-*.pcap` |
| N6 | UPF - data network | Plain IP, then NAT on `eno1` | - | Steps 93-101, 109 |
| SBI | core NF - core NF | JSON / HTTP/2 / TCP / IP | TCP 7777 | not captured yet |

## 2. Protocol stacks, layer by layer

### Control plane

| Layer | UE (N1) | gNB - AMF (N2) | SMF - UPF (N4) | NF - NF (SBI) |
| --- | --- | --- | --- | --- |
| Application | **NAS-5GS** (5GMM + 5GSM) | **NGAP** (carries NAS) | **PFCP** | JSON over **HTTP/2** |
| Transport | (RRC over radio) | **SCTP** 38412 | **UDP** 8805 | **TCP** 7777 |
| Network | - | 10.10.0.2 - 10.10.0.1 | 127.0.0.4 - 172.31.132.17 | 127.0.0.x |
| Link | radio (simulated) | `veth-ran` | `lo` | `lo` |

### User plane

| Layer | UE - gNB | gNB - UPF (N3) | UPF - Internet (N6) |
| --- | --- | --- | --- |
| Application | ICMP / HTTPS / iperf3 | (same) | (same) |
| Inner IP | 10.45.0.x | **inner** 10.45.0.x | after NAT: 172.31.132.17 |
| Tunnel | SDAP / PDCP (real radio) | **GTP-U**, TEID + QFI | none |
| Transport | - | **UDP** 2152 | - |
| Outer IP | - | **outer** 10.10.0.2 - 10.10.0.1 | `eno1` |

### Why each transport

- **NGAP over SCTP:** reliable, ordered, multi-stream (one slow UE does not block others), multi-homing.
- **PFCP over UDP:** simple request/response with its own sequence numbers and retries. `No Reponse. Give up!` in the SMF log is PFCP's retry timer expiring.
- **GTP-U over UDP:** user data must be fast; the UE's own TCP handles reliability end to end.
- **SBI over HTTP/2:** the 5G core is a Service-Based Architecture; NFs are web services found through the NRF.

### Three layers of addressing on N3

In Step 105, `ip.src` showed two values, `10.10.0.2,10.45.0.2`:

1. **Outer IP** (10.10.0.2 to 10.10.0.1): the tunnel endpoints. Routers only look at this.
2. **TEID** (0x0000b1cd uplink): which UE session the packet belongs to.
3. **Inner IP** (10.45.0.2 to 10.45.0.1): the UE's own packet, untouched.

## 3. Registration and authentication, frame by frame

`evidence/pcap/5g-ngap-registration.pcap` (11 NGAP messages) holds a complete registration.

**Phase 0, NG Setup:** when `nr-gnb` starts it sends NG Setup Request (NGAP code 21) with PLMN 999/70, TAC 1, SST 1. The AMF answers only if these match `amf.yaml`. Not in this capture because the gNB was already connected (see `evidence/logs/key-events.md`).

| Frame | Direction | NGAP (code) | NAS message (type) | Security header | What happens |
| --- | --- | --- | --- | --- | --- |
| 1 | gNB to AMF | Initial UE Message (15) | Registration Request (0x41) | 0 plain | UE sends its **SUCI**, security capabilities, requested slice |
| 2 | AMF to gNB | Downlink NAS Transport (4) | Authentication Request (0x56) | 0 plain | RAND, AUTN, ngKSI, ABBA |
| 3 | gNB to AMF | Uplink NAS Transport (46) | Authentication Response (0x57) | 0 plain | UE returns RES* |
| 4 | AMF to gNB | Downlink NAS Transport (4) | Security Mode Command (0x5D) | 3 | AMF picks NIA/NEA, replays UE capabilities |
| 5 | gNB to AMF | Uplink NAS Transport (46) | Security Mode Complete (0x5E)* | 4 | Everything protected from here |
| 6 | AMF to gNB | Initial Context Setup (14) | Registration Accept (0x42)* | 2 | K_gNB to the gNB, 5G-GUTI to the UE |
| 7 | gNB to AMF | Initial Context Setup Response (14) | - | - | Radio security set up |
| 9 | gNB to AMF | 2 x Uplink NAS Transport (46, 46) | Registration Complete (0x43)* + PDU Session Establishment Request (0xC1)* | 2, 2 | Registration ends; session requested on DNN `internet` |
| 10 | AMF to gNB | Downlink NAS Transport (4) | Configuration Update Command (0x54)* | 2 | Time zone, network name |
| 11 | AMF to gNB | PDU Session Resource Setup Request (29) | PDU Session Establishment Accept (0xC2)* | 2 | UE IP + UPF tunnel endpoint |
| 13 | gNB to AMF | PDU Session Resource Setup Response (29) | - | - | gNB's own tunnel endpoint |

\* Inferred from the standard Open5GS sequence: these NAS messages are ciphered and TShark hides their type. Frames 8 and 12 are SCTP acknowledgements. Confirm with `scripts/capture/nas-messages.sh`, which turns on Wireshark's NEA0 null-cipher decoding (Open5GS default `ciphering_order` starts with NEA0).

### 5G-AKA inside the core (frames 1-3)

UE and home network share **K** and **OPc**; neither is ever sent.

1. **AMF to AUSF to UDM** (HTTP/2): the UDM's **SIDF** de-conceals SUCI to SUPI.
2. **UDM** builds an authentication vector with MILENAGE: RAND, AUTN (SQN xor AK, AMF field 8000, MAC), XRES*, K_AUSF.
3. **AUSF** keeps XRES*, sends RAND, AUTN and HXRES* (a hash) to the AMF.
4. **UE** checks the MAC in AUTN, proving the **network is genuine** (mutual authentication), and checks SQN freshness.
5. **UE** returns RES*; AMF compares HRES* with HXRES*, AUSF compares RES* with XRES*.
6. **Key hierarchy:** K to CK, IK to K_AUSF to K_SEAF to K_AMF to K_NASint, K_NASenc and K_gNB.

**Resynchronisation (20 Nov):** the UE's SQN did not match the UDM's. The UE sent Authentication Failure, cause #21 Synch failure, with AUTS; the UDM reset its SQN and the retry succeeded. The AMF log shows exactly this (`key-events.md`).

**Why header types change:** 0 (plain) then 3, 4, 2. Before frame 4 no keys exist, so frame 1 must be plain. That is why the permanent identity has to be concealed in a SUCI.

## 4. PDU session: how a tunnel gets built

1. UE to AMF: PDU Session Establishment Request (DNN `internet`, IPv4, SST 1), NGAP frame 9.
2. AMF to SMF (HTTP/2 `Nsmf_PDUSession_CreateSMContext`); SMF gets subscription data from UDM and policy from PCF.
3. SMF assigns an IP from `10.45.0.0/16`.
4. SMF to UPF: **PFCP Session Establishment Request** (type 50, `5g-pfcp-new-session.pcap` frame 7): 4 PDRs, 3 FARs, 1 QER, 1 URR.
5. UPF to SMF: Response (51, frame 8), cause accepted, with the **UPF uplink F-TEID 10.10.0.1 / 0x0000896a**.
6. AMF to gNB: PDU Session Resource Setup Request (code 29) with the UPF TEID.
7. gNB back to SMF: the **gNB downlink F-TEID 10.10.0.2 / 0x00000002**.
8. SMF to UPF: **PFCP Session Modification** (52/53, frames 9-10): FAR 1 changes from BUFF to FORW, outer header 10.10.0.2 / TEID 0x2.

Downlink is buffered until step 8 because the UPF does not know the gNB's TEID earlier. Hence two PFCP exchanges.

| Rule | Meaning | Values in this session |
| --- | --- | --- |
| PDR | Which packets match | PDR 1: from Core to UE 10.45.0.5 (downlink). PDR 2: from Access, QFI 1 (uplink). PDR 3/4: control-plane helpers |
| FAR | What to do with them | FAR 1: buffer, later forward to gNB. FAR 2: forward to Core. FAR 3: forward to SMF (127.0.0.4, TEID 0x4) |
| QER | QoS | UL/DL MBR 1,000,000 kbps = 1 Gbps, QFI 1 |
| URR | Usage reporting | URR 1 created |

FAR 3 sends some control packets to the SMF, which is why `open5gs-smfd` listens on 127.0.0.4:2152.

| Direction | Announced in PFCP | Seen in GTP-U (`5g-gtpu-pfcp-verification.pcap`) | Chosen by |
| --- | --- | --- | --- |
| Uplink | 0x0000896a @ 10.10.0.1 | 0x0000896a | UPF (receiver) |
| Downlink | 0x00000002 @ 10.10.0.2 | 0x00000002 | gNB (receiver) |

**The receiver always chooses the TEID.** Each new session gets fresh TEIDs (21 Nov: 0xb1cd / 0x1).

## 5. One ping, byte by byte

Every GTP-U frame of the ping test is 142 bytes:

| Layer (outermost first) | Bytes | Fields |
| --- | --- | --- |
| Ethernet | 14 | veth MACs |
| Outer IPv4 | 20 | 10.10.0.2 to 10.10.0.1, UDP |
| UDP | 8 | dst port 2152 |
| GTP-U header | 8 | version 1, type 0xFF (G-PDU), length, TEID |
| GTP-U optional fields | 4 | sequence, N-PDU, next extension 0x85 |
| PDU Session Container | 4 | PDU type, QFI 1 |
| Inner IPv4 | 20 | 10.45.0.2 to 10.45.0.1, ICMP |
| ICMP header | 8 | Echo Request |
| ICMP data | 56 | default ping payload |
| **Total** | **142** | 58 bytes tunnel overhead + 84-byte user packet |

Journey: `ping` writes into the TUN device, `nr-ue` sends it to `nr-gnb` over RLS, the gNB adds GTP-U/UDP/outer IP, the UPF matches PDR 2, applies QER 1, follows FAR 2, and the packet appears on `ogstun`. Replies match PDR 1 and FAR 1. Internet traffic is then NATed on `eno1` by the MASQUERADE rule.

- **ping 8.8.8.8 fails, HTTPS works:** the host itself gets no ICMP reply either; the campus network blocks outbound ICMP. HTTPS through the proxy returns 200 and its TCP handshake is visible inside GTP-U (`5g-https-gtpu-report.csv`).
- **MTU 1400:** the tunnel adds up to 44 bytes, so 1400 leaves margin under Ethernet's 1500.
- **Throughput:** UL 781 / DL 691 Mbps are limited by one PC's CPU (user-space GTP-U in UERANSIM and the UPF), not by the 1 Gbps QER, and are not 5G radio performance.

## 6. Link to the thesis: PQC SUPI protection

- **SUPI** = permanent identity, `imsi-999700000000001`. **SUCI** = SUPI type, MCC/MNC, routing indicator, protection scheme ID, home-network public key ID and **scheme output** (the concealed MSIN).
- Only the home network's **SIDF** (in the UDM) can turn a SUCI back into a SUPI.
- This testbed uses scheme 0, so the MSIN travels in clear: `python3 scripts/capture/decode-suci.py evidence/pcap/5g-ngap-registration.pcap`.

| Scheme ID | Name | Key agreement | Ephemeral key in SUCI | Quantum-safe |
| --- | --- | --- | --- | --- |
| 0 | Null | none | 0 B | no protection |
| 1 | ECIES Profile A | X25519 | 32 B | No (Shor) |
| 2 | ECIES Profile B | ECDH P-256 | 33 B | No (Shor) |

Both profiles then use KDF (ANSI X9.63, SHA-256), AES-128-CTR and a 64-bit HMAC-SHA-256 tag (TS 33.501 Annex C).

**Why quantum matters:** Shor's algorithm breaks elliptic-curve discrete logs; SUCIs sent in the first unencrypted message can be recorded now and de-concealed later; the home-network key is long-lived. 5G-AKA itself is symmetric (only weakened by Grover), so **SUCI concealment is the public-key part that quantum breaks.**

**PQC scheme:** replace ECDH with ML-KEM (FIPS 203, Aug 2024), optionally hybrid with X25519. Size and evaluation plan: [thesis-roadmap.md](thesis-roadmap.md).

## 7. Likely questions

| Question | Short answer | Evidence |
| --- | --- | --- |
| Why a network namespace? | gNB and UPF both wanted UDP 2152 on 172.31.132.17; the namespace gives the RAN its own IP stack | Step 44; journal 04-05 |
| Control plane vs user plane? | CP sets up (NAS, NGAP, PFCP, SBI); UP carries data (GTP-U); 5G separates them (CUPS) | 20 Nov: registration OK, session failed |
| Why SCTP for NGAP? | Multi-streaming, message boundaries, multi-homing, reliability | `sctp LISTEN 10.10.0.1:38412` |
| What is a TEID, who assigns it? | 32-bit tunnel ID in GTP-U; the receiver assigns it | 0x896a from UPF, 0x2 from gNB |
| Why two PFCP exchanges? | UPF needs the gNB TEID, known only after PDU Session Resource Setup; FAR 1 buffers until then | PFCP frames 7-10 |
| How is 5G-AKA mutual? | UE checks MAC in AUTN, network checks RES*; both from K | NGAP frames 2-3; resync on 20 Nov |
| Why is the first NAS message plain? | No security context exists yet; hence the SUCI | Header 0 on frame 1 |
| SUPI vs SUCI? | SUPI permanent; SUCI concealed and fresh, de-concealed only by the home SIDF | `decode-suci.py` output |
| Why is ECIES not quantum-safe? | Elliptic-curve discrete log is solved by Shor's algorithm | thesis roadmap |
| Why not a bigger curve? | Shor breaks every curve size in polynomial time; only a different hard problem (lattices) helps | - |
| What does PQC cost in the SUCI? | About 17-35x larger SUCI, larger USIM key, more computation | thesis roadmap |
| Is 781 Mbps real 5G speed? | No; CPU-bound software on one PC with a simulated radio | Steps 125-126 |
| Why did ping 8.8.8.8 fail? | Campus blocks outbound ICMP; NAT proven by capture on `eno1` | Steps 96, 101, 109 |
| What is QFI? | QoS Flow Identifier in the GTP-U extension header; links packets to a QoS flow and its QER | QFI 1, QER 1 |
