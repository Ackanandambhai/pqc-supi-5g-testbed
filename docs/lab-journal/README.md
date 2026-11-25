# Lab journal

Day-by-day record of the implementation, kept as written during the work (outputs, errors, fixes). Read in order.

| File | Steps | Period | Topic |
| --- | --- | --- | --- |
| [01](01-core-ip-amf-upf-lan.md) | 1-11 | 7 Oct 2026 | LAN IP, AMF NGAP and UPF GTP-U on the LAN address, listener checks |
| [02](02-mongodb-nodejs-webui.md) | 1-17 | to 9 Oct | MongoDB 8.0 + kernel 6.8 fix, Node.js, npm 10 behind the proxy, WebUI |
| [03](03-webui-admin-password.md) | 18-24 | Oct | WebUI password form hangs; change via the account model |
| [04](04-steps-25-49-subscriber-ueransim-netns.md) | 25-49 | 10 Oct - 19 Nov | Subscriber, UERANSIM build and configs, GTP-U port conflict, namespace start |
| [05](05-steps-50-86-netns-gnb-ue-registration.md) | 50-86 | 20 Nov | Namespace + veth, persistence, NG Setup, UE registration, PFCP mismatch found |
| [06](06-steps-87-105-pfcp-fix-nat-gtpu.md) | 87-105 | 21 Nov | PFCP fix, PDU session, NAT/firewall/routes, GTP-U capture and TEIDs |
| [07](07-steps-106-112-https-via-proxy.md) | 106-112 | 21-22 Nov | HTTPS from the UE through the proxy, GTP-U/TCP evidence, CSV export |
| [08](08-steps-113-124-ngap-nas-pfcp-teid.md) | 113-124 | 23 Nov | NGAP/NAS capture, NAS security headers, PFCP rules, TEID correlation, RTT |
| [09](09-steps-125-126-iperf3-throughput.md) | 125-126 | 23 Nov | iperf3 uplink/downlink throughput |

Step 127 (repeat uplink with congestion window) is in `evidence/results/5g-tcp-retransmission-test.txt`; its write-up is still to do.
