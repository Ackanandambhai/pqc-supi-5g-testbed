# Documentation

| Document | Read it when |
| --- | --- |
| [study-guide.md](study-guide.md) | You want to understand registration, 5G-AKA, PFCP, GTP-U and the SUCI, explained with this testbed's captures |
| [progress-review-2026-11-27.md](progress-review-2026-11-27.md) | You are preparing the 3rd-semester review: slide outline, checklist, strongest evidence |
| [reproduce.md](reproduce.md) | You want to rebuild the testbed from a clean Ubuntu 24.04 |
| [config-changes.md](config-changes.md) | You want to know which config lines changed from the defaults, and why |
| [tools-install.md](tools-install.md) | You need Git, Wireshark, Docker, TShark or iperf3 behind the campus proxy |
| [thesis-roadmap.md](thesis-roadmap.md) | You want the PQC SUPI problem, proposed scheme, metrics and Dec 2026 - Apr 2027 plan |
| [lab-journal/](lab-journal/README.md) | You want the full day-by-day record, Steps 1-126, with outputs and fixes |

## How a registration flows through the testbed

```mermaid
sequenceDiagram
  participant UE
  participant gNB
  participant AMF
  participant AUSF/UDM
  participant SMF
  participant UPF
  gNB->>AMF: NG Setup (PLMN 999-70, TAC 1, SST 1)
  UE->>AMF: Registration Request with SUCI (plain NAS, frame 1)
  AMF->>AUSF/UDM: Authenticate SUCI (SIDF de-conceals to SUPI)
  AUSF/UDM-->>AMF: RAND, AUTN, HXRES*
  AMF->>UE: Authentication Request
  UE->>AMF: Authentication Response (RES*)
  AMF->>UE: Security Mode Command (NAS keys on)
  UE->>AMF: Security Mode Complete
  AMF->>gNB: Initial Context Setup + Registration Accept
  UE->>AMF: Registration Complete + PDU Session Establishment Request
  AMF->>SMF: Create SM context (DNN internet)
  SMF->>UPF: PFCP Session Establishment (PDR/FAR/QER/URR)
  UPF-->>SMF: Accepted, UL F-TEID 0x0000896a
  AMF->>gNB: PDU Session Resource Setup (UPF TEID, UE IP)
  gNB-->>AMF: Response (DL F-TEID 0x00000002)
  SMF->>UPF: PFCP Session Modification (FAR 1: buffer to forward)
  UE->>UPF: User data in GTP-U tunnels
```

The SUCI in the first message is where the thesis applies: today it uses the null scheme or ECIES, and the thesis evaluates a post-quantum replacement.
