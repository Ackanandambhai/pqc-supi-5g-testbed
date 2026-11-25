# Key events from the Open5GS logs

Verbatim lines taken from `/var/log/open5gs/*.log` (backup of 25 Nov 2026), in time order. The full raw logs (~98 MB) are not in the repository.

## 20 Nov: gNB connects over N2 (NG Setup)

```
11/20 17:24:34.547: [amf] INFO: gNB-N2 accepted[10.10.0.2]:36609 in ng-path module (../src/amf/ngap-sctp.c:113)
11/20 17:24:34.552: [amf] INFO: [Added] Number of gNBs is now 1 (../src/amf/context.c:1277)
```

## 20 Nov: UE identity arrives as a null-scheme SUCI (MSIN readable)

SUCI format: `suci-<SUPI type>-<MCC>-<MNC>-<routing indicator>-<protection scheme>-<HN key ID>-<scheme output>`. Scheme `0` = null scheme, so the scheme output is the MSIN itself.

```
11/20 17:25:22.313: [amf] INFO: [suci-0-999-70-0000-0-0-0000000001] Unknown UE by SUCI (../src/amf/context.c:1934)
11/20 17:25:36.756: [amf] INFO:     SUCI[suci-0-999-70-0000-0-0-0000000001] (../src/amf/ngap-handler.c:1966)
```

## 20 Nov: SQN out of sync, resynchronised, registration succeeds

```
11/20 17:25:22.440: [gmm] WARNING: [suci-0-999-70-0000-0-0-0000000001] Authentication failure [21] (../src/amf/gmm-sm.c:2153)
11/20 17:25:22.440: [gmm] WARNING: [suci-0-999-70-0000-0-0-0000000001] Authentication failure(Synch failure[count=0]) (../src/amf/gmm-sm.c:2182)
11/20 17:25:23.000: [gmm] INFO: [imsi-999700000000001] Registration complete (../src/amf/gmm-sm.c:3165)
```

## 20-21 Nov: PDU session fails because the SMF cannot reach the UPF over PFCP

The SMF kept sending PFCP Association Setup (type 5) to the old UPF address 127.0.0.7:

```
11/20 17:25:23.037: [smf] ERROR: No UPFs are PFCP associated that are suited to RR (../src/smf/context.c:1446)
11/21 09:01:55.642: [smf] ERROR: [imsi-999700000000001:1] No associated UPF (../src/smf/npcf-handler.c:546)
11/21 09:07:47.534: [smf] WARNING: Retry association with peer failed [127.0.0.7]:8805 (../src/smf/pfcp-sm.c:101)
```

## 21 Nov: after fixing smf.yaml, PFCP associates and the session is created

```
11/21 09:07:53.690: [upf] INFO: PFCP associated [127.0.0.4]:8805 (../src/upf/pfcp-sm.c:168)
11/21 09:13:30.972: [upf] INFO: [Added] Number of UPF-Sessions is now 1 (../src/upf/context.c:212)
11/21 09:13:30.972: [smf] INFO: UE SUPI[imsi-999700000000001] DNN[internet] IPv4[10.45.0.2] IPv6[] (../src/smf/npcf-handler.c:647)
```

## 23 Nov: fresh session used for the PFCP / GTP-U / iperf3 experiments

```
11/23 16:26:25.051: [smf] INFO: UE SUPI[imsi-999700000000001] DNN[internet] IPv4[10.45.0.5] IPv6[] (../src/smf/npcf-handler.c:647)
```

## 25 Nov: configuration still healthy after reboot

```
11/25 09:30:37.424: [upf] INFO: PFCP associated [127.0.0.4]:8805 (../src/upf/pfcp-sm.c:168)
11/25 09:30:37.425: [smf] INFO: PFCP associated [172.31.132.17]:8805 (../src/smf/pfcp-sm.c:189)
```

Until the fix on 21 Nov, the SMF logs hold about 110,000 PFCP failure lines (up to about 15,700 per day while the core was running), all caused by one wrong IP address in `smf.yaml`. The last ones are on 21 Nov, before 09:07.
