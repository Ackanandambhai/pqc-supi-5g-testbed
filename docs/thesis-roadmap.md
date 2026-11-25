# Thesis roadmap: Evaluation and Analysis of a PQC SUPI Protection Scheme

**Status (25 Nov 2026):** testbed complete and verified; 3rd-semester progress review on 27 Nov 2026; thesis due April 2027.

## Problem

The SUCI in the first Registration Request is protected with ECIES (TS 33.501 Annex C): Profile A uses X25519, Profile B uses P-256. Shor's algorithm breaks both, and SUCIs recorded today can be de-concealed once a large quantum computer exists. The home-network key pair is long-lived and shared by millions of SIMs.

## Proposed scheme

Replace the ECDH step with ML-KEM (FIPS 203), optionally as a hybrid with X25519:

1. UE: `(ct, ss) = ML-KEM.Encaps(pk_HN)`
2. UE: `K_enc || K_mac = KDF(ss)`, AES-CTR on the MSIN, HMAC-SHA-256 tag
3. SUCI scheme output = `ct || ciphertext || tag`, with a new protection scheme ID
4. SIDF (UDM): `ss = ML-KEM.Decaps(sk_HN, ct)`, check the tag, decrypt -> SUPI

## Expected size impact (to be replaced by measured values)

| Scheme | Public key in USIM | Key material per SUCI | Scheme output for a 5-byte MSIN |
| --- | --- | --- | --- |
| Null (current testbed) | - | - | 5 B (measured) |
| ECIES Profile A | 32 B | 32 B | ~45 B |
| ML-KEM-512 | 800 B | 768 B | ~781 B |
| ML-KEM-768 | 1,184 B | 1,088 B | ~1,101 B |
| ML-KEM-1024 | 1,568 B | 1,568 B | ~1,581 B |
| Hybrid X25519 + ML-KEM-768 | 1,216 B | 1,120 B | ~1,133 B |

## Plan

| Month | Phase | Work | Deliverable |
| --- | --- | --- | --- |
| Dec 2026 | Baseline | Generate own `hnet` keys, set `protectionScheme` 1 and 2 with `homeNetworkPublicKey`/`homeNetworkPublicKeyId` in the UE; capture registration for schemes 0/1/2 incl. SBI (TCP 7777); literature review | Baseline sizes and times; literature chapter draft |
| Jan 2027 | Benchmarks + design | liboqs benchmarks of ML-KEM-512/768/1024 and hybrid vs X25519/P-256; fix the SUCI format and scheme ID | Benchmark results; design chapter |
| Feb 2027 | Implementation | New scheme in the UERANSIM UE (C++) and the Open5GS UDM SIDF (C) | Working PQC registration |
| Mar 2027 | Evaluation | SUCI and NGAP sizes, encaps/decaps time, registration latency, UDM load with many UEs; security analysis | Results chapter |
| Apr 2027 | Writing | Thesis, final presentation, optional paper | Final thesis |

Fallback if February slips: a standalone SUCI encode/decode prototype with liboqs plus the benchmarks.

## Metrics

SUCI length · Registration Request and NGAP Initial UE Message length · UE encapsulation time · SIDF decapsulation time · Initial UE Message -> Registration Complete time · UDM CPU under load · NIST security category.

## Limitation

UERANSIM simulates the radio, so RRC segmentation and air-interface delay cannot be measured; message sizes are used to reason about them.
