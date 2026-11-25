# 3rd-semester progress review, 27 November 2026

**Purpose:** a progress check, not a final defence. Show that the testbed works, that every protocol in it is understood, and that there is a clear plan to April 2027.

## Slide outline (12 slides)

1. **Title:** Evaluation and Analysis of a Post-Quantum Cryptography SUPI Protection Scheme in 5G; Pankaj Kumar, M.Tech (Information Security), MNNIT Allahabad
2. **Problem:** SUPI privacy, IMSI catchers, SUCI with ECIES; Shor's algorithm breaks ECIES (harvest now, decrypt later)
3. **Objectives:** build a 5G SA testbed, baseline the current schemes, then design, implement and evaluate a PQC (ML-KEM) scheme
4. **Testbed:** architecture diagram from the README, with versions (Open5GS 2.8.0, UERANSIM 3.3.0, Ubuntu 24.04)
5. **Work done:** installation, kernel fix for MongoDB, namespace design, PFCP fix, NAT; one line each, with dates
6. **Registration and 5G-AKA:** frame table from the study guide (NGAP + NAS, security header 0, 3, 4, 2)
7. **PDU session and PFCP:** PDR/FAR/QER and the TEID match table
8. **User plane:** 142-byte GTP-U breakdown, HTTPS inside GTP-U, ping 0% loss / 1.883 ms, iperf3 781 / 691 Mbps (simulated)
9. **Problem made visible:** `decode-suci.py` output and the AMF log line `suci-0-999-70-0000-0-0-0000000001`: the MSIN is readable
10. **Proposed PQC scheme:** ML-KEM replacing ECDH in the SUCI; size table
11. **Plan to April:** roadmap table from `thesis-roadmap.md`
12. **Challenges and lessons:** kernel/MongoDB, proxy, port conflict, PFCP mismatch, ICMP blocked by campus

## Before the review

- [ ] Make the slides with screenshots from your own PCAPs and logs
- [ ] Draw the architecture and the registration flow from memory
- [ ] Run `decode-suci.py` and, if the lab is up, `nas-messages.sh` on the registration capture
- [ ] Run `ue-data-path.sh` after the UE starts, in case a live demo is asked for
- [ ] Answer every question in the study guide (Section 7) aloud once

## Strongest evidence to show

| Claim | Show |
| --- | --- |
| Identity travels unprotected today | `decode-suci.py` output; AMF log SUCI line |
| Registration and authentication work | NGAP/NAS frame table; `Registration complete` log line |
| Control plane programs the user plane | PFCP TEIDs = GTP-U TEIDs (0x896a / 0x2) |
| Real application traffic flows | TCP handshake inside GTP-U, HTTP 200 |
| You can debug the system | PFCP failure: about 110,000 SMF error lines, fixed by one line in `smf.yaml` on 21 Nov |
