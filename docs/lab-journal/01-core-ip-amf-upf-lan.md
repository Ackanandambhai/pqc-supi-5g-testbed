
user@hp-HP-EliteDesk-800-G1-SFF:~$ ip -br addr
lo               UNKNOWN        127.0.0.1/8 ::1/128 
eno1             UP             172.31.132.17/22 
docker0          DOWN           172.17.0.1/16 
ogstun           UP             10.45.0.1/16 2001:db8:cafe::1/48 fe80::231f:dd17:96ee:5b3/64 
user@hp-HP-EliteDesk-800-G1-SFF:~$ sudo grep -A8 -B2 "ngap:" /etc/open5gs/amf.yaml
[sudo] password for user: 
      scp:
        - uri: http://127.0.0.200:7777
  ngap:
    server:
      - address: 127.0.0.5
  metrics:
    server:
      - address: 127.0.0.5
        port: 9090
  guami:
    - plmn_id:
--
################################################################################
#  o Listen on address available in `eth0` interface
#  ngap:
#    server:
#      - dev: eth0
#
################################################################################
# 3GPP Specification
################################################################################
#  o GUAMI
#  guami:


1. Find Core IP                 ← NOW
2. Configure AMF NGAP
3. Configure UPF GTP-U
4. Configure PLMN/TAC/NSSAI
5. Restart AMF/UPF/NRF
6. Check Open5GS logs
7. Configure NAT/IP forwarding
8. Install/configure MongoDB + WebUI
9. Add UE subscriber
10. Install UERANSIM
11. Configure gNB
12. Configure UE
13. Start gNB
14. Start UE
15. Verify PDU session + Internet




sudo grep -A8 -B2 "gtpu:" /etc/open5gs/upf.yaml
[sudo] password for user: 
#      smf:     #  UPF PFCP Client try to associate SMF PFCP Server
#        - address: 127.0.0.4
  gtpu:
    server:
      - address: 127.0.0.7
  session:
    - subnet: 10.45.0.0/16
      gateway: 10.45.0.1
    - subnet: 2001:db8:cafe::/48
      gateway: 2001:db8:cafe::1
  metrics:
--
################################################################################
#  o Override SGW-U GTP-U address to be advertised inside S1AP messages 
#  gtpu:
#    server:
#      - dev: ens3
#        advertise: upf1.5gc.mnc001.mcc001.3gppnetwork.org
#
#  o User Plane IP Resource information
#  gtpu:
#    server:
#      - address:
#        - 127.0.0.7
#        - ::1
#        teid_range_indication: 4
#        teid_range: 10
#        network_instance: internet
#        source_interface: 0



07-oct 2026

Open5GS LAN Configuration – Step-by-Step
1. System LAN IP
Command
ip -br addr

Result
eno1 UP 172.31.132.17/22

LAN IP: 172.31.132.17

2. Check AMF NGAP Configuration
Command
sudo grep -A5 -B2 "ngap:" /etc/open5gs/amf.yaml

Initial Result
ngap:
  server:
    - address: 127.0.0.5

Meaning: AMF NGAP was initially listening on localhost.

3. Change AMF NGAP to LAN IP
Command
sudo sed -i 's/address: 127.0.0.5/address: 172.31.132.17/' /etc/open5gs/amf.yaml

Verify
sudo grep -A3 "ngap:" /etc/open5gs/amf.yaml

Result
ngap:
  server:
    - address: 172.31.132.17

Purpose: Allows the AMF NGAP interface to listen on the machine's LAN IP.

4. Check UPF GTP-U Configuration
Command
sudo grep -A5 -B2 "gtpu:" /etc/open5gs/upf.yaml

Initial Result
gtpu:
  server:
    - address: 127.0.0.7

Meaning: UPF GTP-U was initially listening on localhost.

5. Change UPF GTP-U to LAN IP
Command
sudo sed -i 's/address: 127.0.0.7/address: 172.31.132.17/' /etc/open5gs/upf.yaml

Verify
sudo grep -A5 "gtpu:" /etc/open5gs/upf.yaml

Result
gtpu:
  server:
    - address: 172.31.132.17

Purpose: Allows the UPF GTP-U interface to listen on the LAN IP.

6. Restart AMF
Command
sudo systemctl restart open5gs-amfd

Result
No output.
Meaning: AMF restarted successfully.

7. Restart UPF
Command
sudo systemctl restart open5gs-upfd

Result
No output.
Meaning: UPF restarted successfully.

8. Check AMF Status
Command
sudo systemctl status open5gs-amfd --no-pager

Result
Active: active (running)

Status: AMF is running correctly.

9. Check UPF Status
Command
sudo systemctl status open5gs-upfd --no-pager

Result
Active: active (running)

Status: UPF is running correctly.

10. Verify Open5GS Network Listeners
Command
sudo ss -lntup | grep 172.31.132.17

Result
udp  172.31.132.17:8805   open5gs-upfd
udp  172.31.132.17:2152   open5gs-upfd
tcp  172.31.132.17:7777   open5gs-amfd
tcp  172.31.132.17:9090   open5gs-amfd

Important Ports
2152  → GTP-U (UPF)
8805  → PFCP (UPF)
7777  → AMF SBI
9090  → AMF Metrics


11. Verify AMF NGAP SCTP Listener
Command
sudo ss -lnp | grep 38412

Result
sctp LISTEN
172.31.132.17:38412
open5gs-amfd

Meaning: AMF is listening for NGAP connections from the gNB.
UERANSIM gNB
      |
      | NGAP / SCTP
      | 172.31.132.17:38412
      v
Open5GS AMF

The following message also appeared:
RTNETLINK answers: Invalid argument

This did not prevent the SCTP listener from appearing. The important result is:
172.31.132.17:38412
open5gs-amfd


Current Configuration Summary
Machine LAN IP
    |
    +-- 172.31.132.17
            |
            +-- AMF NGAP
            |      SCTP : 38412
            |
            +-- UPF GTP-U
            |      UDP : 2152
            |
            +-- UPF PFCP
                   UDP : 8805

Current Status
AMF              → active (running) ✅
UPF              → active (running) ✅
AMF NGAP         → 172.31.132.17:38412 ✅
UPF GTP-U        → 172.31.132.17:2152  ✅
UPF PFCP         → 172.31.132.17:8805  ✅

Next Step
Next, check the Open5GS PLMN, TAC and GUAMI configuration so that the UERANSIM gNB configuration can match the 5G Core.
Next command:
sudo grep -A20 "^guami:" /etc/open5gs/amf.yaml






