# Lab PC environment (captured 25 Nov 2026)

| Component | Version |
| --- | --- |
| Machine | HP EliteDesk 800 G1 SFF, Intel Core i7-4770 @ 3.40 GHz, 4 cores / 8 threads |
| OS | Ubuntu 24.04.5 LTS |
| Kernel | 6.8.0-146-generic (kernel 6.19+ breaks MongoDB 8.0.32) |
| Open5GS | 2.8.0~noble5 |
| MongoDB | 8.0.32 |
| UERANSIM | 3.3.0, commit f0059d43be34103056f4d211c21da64ebfd0b157 |
| Wireshark / TShark | 4.6.6 |
| iperf3 | 3.16 |
| CMake | 3.28.3 |
| Docker | 29.8.1 |

The raw outputs are in this folder (`kernel.txt`, `cpu.txt`, `project-packages.txt`, ...).

## Network snapshot (`network-snapshot/`)

State of the lab PC on 25 Nov 2026 with the testbed running: host and `ran` namespace interfaces, routes, iptables rules (NAT and DOCKER-USER), listening sockets (38412, 2152, 8805, 7777) and the 5g-network service status. No credentials.
