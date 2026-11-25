5G CORE NETWORK IMPLEMENTATION USING OPEN5GS AND UERANSIM
EXPERIMENTAL IMPLEMENTATION AND VERIFICATION REPORT
Documentation Date: 21 November 2026
Project: Implementation, Configuration, Testing, and Protocol Analysis of a 5G Standalone Network Using Open5GS and UERANSIM
Operating System: Ubuntu Linux
Implementation Environment: Single-host 5G SA laboratory with Linux network namespace isolation
Core Network: Open5GS 2.8.0
Radio Access Network Simulator: UERANSIM 3.3.0
Protocol Analysis Tool: TShark / Wireshark
Documentation Coverage: Steps 87–105
Continuation: Previous implementation documentation ending at Step 86

1. OBJECTIVE OF THE WORK
The objective of this phase was to complete and verify the communication between the simulated 5G User Equipment (UE), gNodeB (gNB), and Open5GS 5G Core Network.
The major tasks performed were:
Identify and resolve the PFCP association failure between SMF and UPF.
Establish a successful PDU session for the simulated UE.
Verify the allocation of an IPv4 address to the UE.
Test communication between the UE and the UPF gateway.
Configure IP forwarding, NAT, and firewall rules for external connectivity.
Investigate restrictions affecting external network access.
Capture and analyze GTP-U packets between the gNB and UPF.
Identify GTP-U header fields, including outer IP addresses, inner IP addresses, and TEIDs.
Save the captured traffic as a PCAP file.
Verify the saved packet capture as experimental evidence.
This phase builds upon the earlier installation and configuration of Open5GS, MongoDB, UERANSIM, and the isolated Linux network namespace.

2. EXISTING 5G NETWORK CONFIGURATION
The following configuration was established during the previous implementation stages.
2.1 Core network components
The Open5GS implementation includes:
AMF — Access and Mobility Management Function
SMF — Session Management Function
UPF — User Plane Function
AUSF — Authentication Server Function
UDM — Unified Data Management
UDR — Unified Data Repository
NRF — Network Repository Function
PCF — Policy Control Function
Other Open5GS components were installed as part of the core network environment.
2.2 Simulated RAN components
UERANSIM provides:
Simulated 5G UE
Simulated 5G gNodeB
RRC and NAS signaling simulation
NGAP communication with AMF
GTP-U communication with UPF
Virtual UE network interface
The implementation does not use physical radio hardware.
2.3 Network configuration
Parameter
Value
MCC
999
MNC
70
PLMN
99970
TAC
1
Network slice SST
1
DNN/APN
internet
UE IMSI
999700000000001
gNB namespace
ran
gNB-side IP
10.10.0.2
Host-side virtual interface IP
10.10.0.1
UE IP
10.45.0.2
UPF gateway IP
10.45.0.1
AMF NGAP port
SCTP 38412
UPF GTP-U port
UDP 2152
PFCP port
UDP 8805
External interface
eno1
Host external interface IP
172.31.132.17

2.4 Network architecture
Simulated UE
(10.45.0.2)
|
| Simulated 5G radio interface
|
UERANSIM gNB
(10.10.0.2)
|
| NGAP signaling — SCTP 38412
|
Open5GS AMF
(10.10.0.1)
|
| 5G Core control-plane communication
|
Open5GS SMF
|
| PFCP — UDP 8805
|
Open5GS UPF
|
| GTP-U user-plane interface — UDP 2152
|
UE Data Network Gateway
(10.45.0.1)
|
| IP forwarding and NAT
|
Ubuntu External Interface
eno1 — 172.31.132.17
|
|
College Network
The gNB and UE simulator processes run within the ran namespace. Open5GS runs on the Ubuntu host.

3. STEP 87 — CORRECTION OF SMF–UPF PFCP CONFIGURATION
3.1 Problem identified
During the earlier implementation, UE authentication and registration were successful, but the PDU session establishment procedure failed.
The UE received:
PDU Session Establishment Reject [NETWORK_FAILURE]
The SMF logs reported:
[pfcp] WARNING: No Reponse. Give up!
[smf] WARNING: Retry association with peer failed [127.0.0.7]:8805
[smf] ERROR: No UPFs are PFCP associated that are suited to RR
[smf] ERROR: No associated UPF
3.2 Root cause
The SMF configuration contained:
pfcp:
  server:
    - address: 127.0.0.4
  client:
    upf:
      - address: 127.0.0.7
However, the UPF PFCP server was configured to use:
pfcp:
  server:
    - address: 172.31.132.17
Therefore, the SMF attempted to establish a PFCP association with an incorrect UPF address.
3.3 Command executed
sudo cp -a /etc/open5gs/smf.yaml /etc/open5gs/smf.yaml.before-pfcp-fix && \
sudo sed -i '/^  pfcp:/,/^  gtpc:/ s/address: 127.0.0.7/address: 172.31.132.17/' /etc/open5gs/smf.yaml && \
sudo grep -A7 '^  pfcp:' /etc/open5gs/smf.yaml
3.4 Actual output
pfcp:
  server:
    - address: 127.0.0.4
  client:
    upf:
      - address: 172.31.132.17
gtpc:
  server:
3.5 Explanation
The command performed three operations:
Created a backup of the existing SMF configuration.
Replaced the incorrect UPF PFCP address.
Displayed the updated configuration for verification.
The SMF's local PFCP address remained unchanged.
3.6 Result
Status: SUCCESS
The SMF configuration was corrected to reference the actual UPF PFCP address.

4. STEP 88 — RESTARTING SMF AND VERIFYING PFCP ASSOCIATION
4.1 Objective
Apply the updated SMF configuration and verify communication between the SMF and UPF.
4.2 Command executed
sudo systemctl restart open5gs-smfd && \
sleep 3 && \
systemctl is-active open5gs-smfd open5gs-upfd && \
sudo tail -n 40 /var/log/open5gs/smf.log | grep -iE 'associated|association|pfcp|upf|error|warning'
4.3 Actual output
active
active

11/21 09:07:53.690: [smf] INFO: PFCP associated [172.31.132.17]:8805
Additional logs showed successful associations with other 5G Core functions, including AMF, UDM, and PCF.
4.4 Explanation
The SMF uses PFCP to manage forwarding behavior in the UPF.
A successful PFCP association allows the SMF to control user-plane sessions through the UPF.
The message:
PFCP associated [172.31.132.17]:8805
confirmed that the previously observed PFCP association problem was resolved.
4.5 Result
Status: SUCCESS
Both SMF and UPF were active, and PFCP association was successfully established.

5. STEP 89 — VERIFICATION OF PDU SESSION CREATION
5.1 Objective
Verify that the SMF successfully created a PDU session and allocated an IP address to the UE.
5.2 Command executed
sudo tail -n 60 /var/log/open5gs/smf.log | grep -iE 'session|establish|created|error|fail|IPv4'
5.3 Actual output
11/21 09:13:30.955: [smf] INFO: [Added] Number of SMF-Sessions is now 1

11/21 09:13:30.972: [smf] INFO: UE SUPI[imsi-999700000000001] DNN[internet] IPv4[10.45.0.2] IPv6[]
5.4 Explanation
The first message indicates that the SMF created a session context.
The second message identifies:
Subscriber IMSI: 999700000000001
DNN: internet
Assigned IPv4 address: 10.45.0.2
This confirmed that the session-management procedure had progressed beyond the earlier failure.
5.5 Result
Status: SUCCESS
The SMF successfully created the UE session and allocated IPv4 address 10.45.0.2.

6. STEP 90 — VERIFICATION OF THE UE NETWORK INTERFACE
6.1 Objective
Confirm that UERANSIM created the virtual interface associated with the established PDU session.
6.2 Command executed
sudo ip netns exec ran ip -br addr
6.3 Actual output
lo               UNKNOWN        127.0.0.1/8 ::1/128

uesimtun0        UNKNOWN        10.45.0.2/24 fe80::fcb6:577c:4cbe:b35e/64

veth-ran-ns@if5  UP             10.10.0.2/24 fe80::98b7:4bff:feaf:f15f/64
6.4 Explanation
Three interfaces were observed.
lo: Loopback interface within the namespace.
uesimtun0: Virtual UE tunnel interface created by UERANSIM.
veth-ran-ns: Virtual Ethernet interface connecting the namespace to the Ubuntu host.
The presence of 10.45.0.2/24 on uesimtun0 confirmed that the UE had activated its data-session interface.
The UNKNOWN operational state is normal for some virtual tunnel interfaces and does not, by itself, indicate a failure.
6.5 Result
Status: SUCCESS
The UE virtual network interface was created successfully.

7. STEP 91 — UE-TO-UPF GATEWAY CONNECTIVITY TEST
7.1 Objective
Verify communication between the simulated UE and the UPF gateway.
7.2 Command executed
sudo ip netns exec ran ping -I uesimtun0 -c 4 10.45.0.1
7.3 Actual output
PING 10.45.0.1 (10.45.0.1) from 10.45.0.2 uesimtun0: 56(84) bytes of data.

64 bytes from 10.45.0.1: icmp_seq=1 ttl=64 time=0.940 ms
64 bytes from 10.45.0.1: icmp_seq=2 ttl=64 time=1.46 ms
64 bytes from 10.45.0.1: icmp_seq=3 ttl=64 time=1.57 ms
64 bytes from 10.45.0.1: icmp_seq=4 ttl=64 time=1.99 ms

--- 10.45.0.1 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3061ms

rtt min/avg/max/mdev = 0.940/1.488/1.987/0.372 ms
7.4 Analysis
Metric
Value
Transmitted packets
4
Received packets
4
Packet loss
0%
Minimum RTT
0.940 ms
Average RTT
1.488 ms
Maximum RTT
1.987 ms

7.5 Explanation
The ping was generated through the UE tunnel interface.
The successful replies demonstrated connectivity between the simulated UE and the UPF gateway.
This provided initial evidence that the 5G user-plane communication path was functioning.
7.6 Result
Status: SUCCESS
Internal UE-to-UPF gateway connectivity was verified with zero packet loss.

8. STEP 92 — INITIAL EXTERNAL CONNECTIVITY TEST
8.1 Objective
Determine whether the UE could communicate with an external network destination.
8.2 Command executed
sudo ip netns exec ran ping -I uesimtun0 -c 4 -W 2 8.8.8.8
8.3 Actual output
PING 8.8.8.8 (8.8.8.8) from 10.45.0.2 uesimtun0: 56(84) bytes of data.

--- 8.8.8.8 ping statistics ---
4 packets transmitted, 0 received, 100% packet loss, time 3108ms
8.4 Analysis
Internal 5G connectivity was successful, but external ICMP connectivity failed.
Possible causes included:
Missing default route
Missing NAT configuration
Firewall restrictions
External network restrictions
8.5 Result
Status: EXTERNAL CONNECTIVITY FAILED
Further investigation was required.

9. STEP 93 — INSPECTION OF IP FORWARDING, NAT, AND HOST ROUTING
9.1 Objective
Determine whether the Ubuntu host was configured to forward and translate UE traffic.
9.2 Commands executed
echo "=== IPv4 Forwarding ==="
sysctl net.ipv4.ip_forward

echo "=== NAT Rules ==="
sudo iptables -t nat -S POSTROUTING

echo "=== Default Route ==="
ip route show default
9.3 Actual output
=== IPv4 Forwarding ===
net.ipv4.ip_forward = 1

=== NAT Rules ===
-P POSTROUTING ACCEPT
-A POSTROUTING -s 172.17.0.0/16 ! -o docker0 -j MASQUERADE

=== Default Route ===
default via 172.31.132.1 dev eno1 proto static metric 20100
9.4 Findings
IPv4 forwarding was enabled.
The host default route used:
Gateway: 172.31.132.1
Interface: eno1
However, the existing NAT configuration only contained a rule for Docker's network.
No NAT rule was present for the UE subnet 10.45.0.0/16.
9.5 Result
Status: MISSING UE NAT RULE IDENTIFIED

10. STEP 94 — CONFIGURATION OF NAT FOR UE TRAFFIC
10.1 Objective
Allow the Ubuntu host to translate UE source addresses when forwarding packets through the external interface.
10.2 Commands executed
sudo iptables -t nat -C POSTROUTING -s 10.45.0.0/16 -o eno1 -j MASQUERADE 2>/dev/null || \
sudo iptables -t nat -A POSTROUTING -s 10.45.0.0/16 -o eno1 -j MASQUERADE

sudo iptables -t nat -S POSTROUTING
10.3 Actual output
-P POSTROUTING ACCEPT

-A POSTROUTING -s 172.17.0.0/16 ! -o docker0 -j MASQUERADE

-A POSTROUTING -s 10.45.0.0/16 -o eno1 -j MASQUERADE
10.4 Explanation
The new rule applies source NAT to traffic originating from the UE address range.
For example:
Original source:
10.45.0.2
Translated source on eno1:
172.31.132.17
This translation allows the host to forward private UE traffic using its external interface address.
The existing Docker NAT rule was preserved.
10.5 Result
Status: SUCCESS
The UE NAT rule was installed.

11. STEP 95 — EXTERNAL CONNECTIVITY RETEST
11.1 Objective
Determine whether adding NAT resolved the external connectivity failure.
11.2 Command executed
sudo ip netns exec ran ping -I uesimtun0 -c 4 -W 2 8.8.8.8
11.3 Actual result
4 packets transmitted, 0 received, 100% packet loss, time 3057ms
11.4 Explanation
The NAT rule alone did not resolve the connectivity issue.
Further inspection of the forwarding firewall and UE routing configuration was necessary.
11.5 Result
Status: EXTERNAL ICMP STILL UNAVAILABLE

12. STEP 96 — FIREWALL AND UE ROUTING DIAGNOSIS
12.1 Objective
Inspect the Ubuntu firewall, verify direct host connectivity, and check the routing table inside the UE namespace.
12.2 Commands executed
echo "=== FORWARD CHAIN ==="
sudo iptables -L FORWARD -n -v

echo "=== HOST INTERNET TEST ==="
ping -c 3 -W 2 8.8.8.8

echo "=== UE ROUTING TABLE ==="
sudo ip netns exec ran ip route
12.3 Actual output
=== FORWARD CHAIN ===
Chain FORWARD (policy DROP 8 packets, 672 bytes)

 pkts bytes target         prot opt in out source      destination
    8   672 DOCKER-USER    0    --  *  *   0.0.0.0/0   0.0.0.0/0
    8   672 DOCKER-FORWARD 0    --  *  *   0.0.0.0/0   0.0.0.0/0
Host connectivity test:
PING 8.8.8.8 (8.8.8.8) 56(84) bytes of data.

--- 8.8.8.8 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss, time 2087ms
UE routing table:
10.10.0.0/24 dev veth-ran-ns proto kernel scope link src 10.10.0.2

10.45.0.0/24 dev uesimtun0 proto kernel scope link src 10.45.0.2
12.4 Findings
Two local configuration issues were identified:
The firewall FORWARD chain had a DROP policy.
The UE namespace did not contain a default route.
Additionally, the Ubuntu host itself could not receive ICMP replies from 8.8.8.8.
This suggested that external ICMP restrictions might also exist outside the 5G environment.
12.5 Result
Status: ROUTING AND FIREWALL ISSUES IDENTIFIED

13. STEP 97 — CONFIGURATION OF THE UE DEFAULT ROUTE
13.1 Objective
Configure the UE namespace to send external traffic through the simulated UE tunnel.
13.2 Commands executed
sudo ip netns exec ran ip route replace default dev uesimtun0

sudo ip netns exec ran ip route get 8.8.8.8
13.3 Actual output
8.8.8.8 dev uesimtun0 src 10.45.0.2 uid 0
    cache
13.4 Explanation
The route ensures that traffic to destinations outside the directly connected networks uses uesimtun0.
The route was configured only inside the ran namespace.
The Ubuntu host's default route and college network settings were not modified.
13.5 Result
Status: SUCCESS
The UE default route was successfully configured.

14. STEP 98 — CONFIGURATION OF FIREWALL FORWARDING RULES
14.1 Objective
Allow traffic from the UE subnet to reach the external interface and permit corresponding return traffic.
14.2 Commands executed
sudo iptables -C DOCKER-USER -s 10.45.0.0/16 -o eno1 -j ACCEPT 2>/dev/null || \
sudo iptables -I DOCKER-USER 1 -s 10.45.0.0/16 -o eno1 -j ACCEPT

sudo iptables -C DOCKER-USER -d 10.45.0.0/16 -i eno1 -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT 2>/dev/null || \
sudo iptables -I DOCKER-USER 2 -d 10.45.0.0/16 -i eno1 -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

sudo iptables -L DOCKER-USER -n -v
14.3 Actual output
Chain DOCKER-USER (1 references)

 pkts bytes target  prot opt in   out  source         destination
    0     0 ACCEPT  0    --  *    eno1 10.45.0.0/16   0.0.0.0/0
    0     0 ACCEPT  0    --  eno1 *    0.0.0.0/0      10.45.0.0/16 ctstate RELATED,ESTABLISHED
14.4 Explanation
The first rule permits outgoing UE traffic through eno1.
The second rule permits established or related return traffic.
The rules were inserted into the existing DOCKER-USER chain without changing the default FORWARD policy.
14.5 Result
Status: SUCCESS
The firewall rules were installed.

15. STEP 99 — VERIFICATION OF FIREWALL AND NAT PACKET COUNTERS
15.1 Objective
Generate UE traffic and determine whether packets reach the firewall and NAT stages.
15.2 Commands executed
echo "=== UE EXTERNAL PING ==="
sudo ip netns exec ran ping -I uesimtun0 -c 4 -W 2 8.8.8.8

echo "=== FIREWALL COUNTERS ==="
sudo iptables -L DOCKER-USER -n -v

echo "=== NAT COUNTERS ==="
sudo iptables -t nat -L POSTROUTING -n -v
15.3 Actual output
External ping:
4 packets transmitted, 0 received, 100% packet loss, time 3104ms
Firewall counters:
Chain DOCKER-USER (1 references)

 pkts bytes target prot opt in   out  source         destination
    4   336 ACCEPT 0    --  *    eno1 10.45.0.0/16   0.0.0.0/0
    0     0 ACCEPT 0    --  eno1 *    0.0.0.0/0      10.45.0.0/16 ctstate RELATED,ESTABLISHED
NAT counters:
Chain POSTROUTING (policy ACCEPT 1148 packets, 81348 bytes)

 pkts bytes target     prot opt in out      source         destination
    0     0 MASQUERADE 0    --  *  !docker0  172.17.0.0/16 0.0.0.0/0
    1    84 MASQUERADE 0    --  *  eno1      10.45.0.0/16 0.0.0.0/0
15.4 Analysis
Four packets matched the outgoing firewall rule.
The NAT rule also recorded a matching packet.
The lower NAT counter is consistent with Linux connection tracking, which can reuse NAT mappings for subsequent packets in the same flow.
The return-traffic rule did not record matching packets.
15.5 Result
Status: LOCAL FORWARDING AND NAT RULE MATCHING VERIFIED
External ICMP replies were still not received.

16. STEP 100 — INITIAL EXTERNAL INTERFACE PACKET CAPTURE
16.1 Objective
Determine whether UE traffic could be observed on the external network interface.
16.2 Command executed
sudo timeout 15 tshark -i eno1 -f "icmp and host 8.8.8.8" -n
16.3 Actual output
Running as user "root" and group "root". This could be dangerous.

Capturing on 'eno1'

0 packets captured
16.4 Explanation
No packets were captured during this attempt.
However, the UE ping had not been confirmed to run simultaneously with the capture.
Therefore, this result was insufficient to conclude that packets were blocked.
16.5 Result
Status: INCONCLUSIVE
A synchronized capture was required.

17. STEP 101 — SYNCHRONIZED CAPTURE OF EXTERNAL TRAFFIC
17.1 Objective
Capture traffic on eno1 while simultaneously generating packets from the UE.
17.2 Commands executed
sudo timeout 12 tshark -i eno1 \
-f "icmp and host 8.8.8.8" -n &
CAPTURE_PID=$!

sleep 2

sudo ip netns exec ran ping -I uesimtun0 -c 4 -W 2 8.8.8.8

wait "$CAPTURE_PID"
17.3 Actual output
Running as user "root" and group "root". This could be dangerous.

Capturing on 'eno1'

PING 8.8.8.8 (8.8.8.8) from 10.45.0.2 uesimtun0: 56(84) bytes of data.

1 0.000000000 172.31.132.17 → 8.8.8.8 ICMP 98 Echo (ping) request id=0x1f2a, seq=1/256, ttl=63

2 1.028865589 172.31.132.17 → 8.8.8.8 ICMP 98 Echo (ping) request id=0x1f2a, seq=2/512, ttl=63

3 2.052800221 172.31.132.17 → 8.8.8.8 ICMP 98 Echo (ping) request id=0x1f2a, seq=3/768, ttl=63

4 3.077183771 172.31.132.17 → 8.8.8.8 ICMP 98 Echo (ping) request id=0x1f2a, seq=4/1024, ttl=63

--- 8.8.8.8 ping statistics ---
4 packets transmitted, 0 received, 100% packet loss, time 3077ms

4 packets captured
The background capture ended with:
Exit 124
17.4 Analysis
This capture confirmed that the packets originating from the UE reached the Ubuntu external interface.
The original UE source IP was:
10.45.0.2
After source NAT, TShark observed:
172.31.132.17
The destination remained:
8.8.8.8
The observed TTL of 63 was consistent with the packet being forwarded through a router.
No ICMP Echo Replies were captured.
17.5 Explanation of Exit 124
The timeout utility terminates a command after the configured duration.
Exit status 124 indicates that the time limit was reached.
It does not mean that packet capture failed.
17.6 Result
Status: SUCCESSFUL VERIFICATION OF OUTGOING TRAFFIC
The local 5G user-plane forwarding, firewall processing, and NAT path were verified through the external interface.
External ICMP response delivery remained unavailable.

18. STEP 102 — CAPTURE OF GTP-U TRAFFIC
18.1 Objective
Capture GTP-U packets exchanged between the simulated gNB and the UPF.
18.2 Commands executed
sudo timeout 12 tshark -i veth-ran \
-f "udp port 2152" \
-n &
CAPTURE_PID=$!

sleep 2

sudo ip netns exec ran ping -I uesimtun0 -c 4 10.45.0.1

wait "$CAPTURE_PID"
18.3 Actual output
Capturing on 'veth-ran'

PING 10.45.0.1 (10.45.0.1) from 10.45.0.2 uesimtun0: 56(84) bytes of data.

64 bytes from 10.45.0.1: icmp_seq=1 ttl=64 time=0.883 ms

1 0.000000000 10.45.0.2 → 10.45.0.1 GTP/ICMP 142 Echo (ping) request

2 0.000099749 10.45.0.1 → 10.45.0.2 GTP/ICMP 142 Echo (ping) reply

64 bytes from 10.45.0.1: icmp_seq=2 ttl=64 time=0.736 ms

3 1.060600847 10.45.0.2 → 10.45.0.1 GTP/ICMP 142 Echo (ping) request

4 1.060702822 10.45.0.1 → 10.45.0.2 GTP/ICMP 142 Echo (ping) reply

64 bytes from 10.45.0.1: icmp_seq=3 ttl=64 time=1.22 ms

5 2.084727805 10.45.0.2 → 10.45.0.1 GTP/ICMP 142 Echo (ping) request

6 2.084873255 10.45.0.1 → 10.45.0.2 GTP/ICMP 142 Echo (ping) reply

64 bytes from 10.45.0.1: icmp_seq=4 ttl=64 time=1.80 ms

7 3.086375752 10.45.0.2 → 10.45.0.1 GTP/ICMP 142 Echo (ping) request

8 3.086625269 10.45.0.1 → 10.45.0.2 GTP/ICMP 142 Echo (ping) reply

--- 10.45.0.1 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3086ms

rtt min/avg/max/mdev = 0.736/1.160/1.802/0.409 ms

8 packets captured
18.4 Analysis
Parameter
Result
Captured GTP-U packets
8
Uplink packets
4
Downlink packets
4
Packet loss
0%
Average RTT
1.160 ms
Capture interface
veth-ran
GTP-U port
UDP 2152

18.5 Explanation
The capture demonstrated that the ICMP packets were encapsulated in GTP-U.
The displayed source and destination addresses represented the inner IP packets decoded by TShark.
The actual GTP-U tunnel used the outer gNB and UPF IP addresses.
18.6 Result
Status: SUCCESS
Bidirectional GTP-U communication was verified.

19. STEP 103 — ANALYSIS OF GTP-U HEADERS AND TEID
19.1 Objective
Extract the actual GTP-U tunnel information, including:
Outer source and destination addresses
Inner source and destination addresses
UDP destination port
GTP-U message type
Tunnel Endpoint Identifier (TEID)
19.2 Initial command executed
sudo timeout 12 tshark -i veth-ran \
-f "udp port 2152" \
-Y "gtp" \
-T fields \
-e ip.src \
-e ip.dst \
-e udp.dstport \
-e gtp.message \
-e gtp.teid \
-e ip.src#2 \
-e ip.dst#2 &
CAPTURE_PID=$!

sleep 2

sudo ip netns exec ran ping -I uesimtun0 -c 4 10.45.0.1

wait "$CAPTURE_PID"
19.3 Initial problem
The background capture process attempted to request a sudo password.
The terminal reported:
[sudo] password for user:

[1]+ Stopped sudo timeout 12 tshark ...
The ping still succeeded:
4 packets transmitted, 4 received, 0% packet loss

rtt min/avg/max/mdev = 0.782/1.724/2.126/0.550 ms
However, the capture did not produce the required header output.
19.4 Corrective action
Sudo authentication was performed before starting the background capture.
The -n option was used to prevent sudo from requesting interactive input.
19.5 Corrected commands executed
sudo -v

sudo -n timeout 12 tshark -i veth-ran \
-f "udp port 2152" \
-Y "gtp" \
-T fields \
-e ip.src \
-e ip.dst \
-e udp.dstport \
-e gtp.message \
-e gtp.teid &
CAPTURE_PID=$!

sleep 2

sudo -n ip netns exec ran ping -I uesimtun0 -c 4 10.45.0.1

wait "$CAPTURE_PID"
19.6 Actual output
10.10.0.2,10.45.0.2    10.10.0.1,10.45.0.1    2152    0xff    0x0000b1cd

10.10.0.1,10.45.0.1    10.10.0.2,10.45.0.2    2152    0xff    0x00000001
The same uplink/downlink pattern repeated four times.
Final statistics:
4 packets transmitted, 4 received, 0% packet loss

rtt min/avg/max/mdev = 0.915/1.448/1.861/0.348 ms

8 packets captured
19.7 Verified GTP-U header values
Parameter
Uplink
Downlink
Outer source
10.10.0.2
10.10.0.1
Outer destination
10.10.0.1
10.10.0.2
Inner source
10.45.0.2
10.45.0.1
Inner destination
10.45.0.1
10.45.0.2
UDP destination port
2152
2152
Message type
0xff
0xff
TEID
0x0000b1cd
0x00000001

19.8 Explanation of GTP-U
GTP-U stands for GPRS Tunnelling Protocol — User Plane.
In a 5G standalone network, GTP-U is used on the N3 interface between the gNB and UPF.
It encapsulates user IP packets inside GTP-U messages.
The GTP-U packet structure can be represented as:
Outer IPv4 Header
        |
UDP Header
        |
GTP-U Header
        |
Inner IPv4 Header
        |
User Payload
For this experiment, the user payload was ICMP traffic.
19.9 Explanation of TEID
TEID stands for Tunnel Endpoint Identifier.
It is a 32-bit field in the GTP-U header.
The receiving endpoint uses the TEID to identify the appropriate tunnel context.
Observed uplink TEID:
0x0000b1cd
Observed downlink TEID:
0x00000001
The different values reflect the tunnel endpoint identifiers used in each direction.
These values are assigned during tunnel establishment and are not universal constants.
19.10 Result
Status: SUCCESS
The GTP-U tunnel addresses, message type, UDP port, and TEIDs were successfully identified.

20. STEP 104 — SAVING GTP-U TRAFFIC AS A PCAP FILE
20.1 Objective
Preserve the captured GTP-U traffic for later analysis, demonstrations, and project documentation.
20.2 Initial command executed
sudo -v

sudo -n timeout 12 tshark -i veth-ran \
-f "udp port 2152" \
-w "$HOME/5g-gtpu-capture.pcap" &
CAPTURE_PID=$!

sleep 2

sudo -n ip netns exec ran ping -I uesimtun0 -c 4 10.45.0.1

wait "$CAPTURE_PID"

sudo tshark -r "$HOME/5g-gtpu-capture.pcap" -c 8
20.3 Initial error
tshark: The file to which the capture would be saved
("/home/user/5g-gtpu-capture.pcap")
could not be opened: Permission denied.
The ping itself succeeded:
4 packets transmitted, 4 received, 0% packet loss

rtt min/avg/max/mdev = 0.949/1.331/2.073/0.442 ms
The final read attempt reported:
tshark: The file "/home/user/5g-gtpu-capture.pcap" doesn't exist.
20.4 Cause
TShark could not create the output file at the selected location because of a file permission restriction.
The failure was related to file creation rather than the 5G network.
20.5 Corrected commands executed
sudo -v

sudo -n timeout 12 tshark -i veth-ran \
-f "udp port 2152" \
-w /tmp/5g-gtpu-capture.pcap &
CAPTURE_PID=$!

sleep 2

sudo -n ip netns exec ran ping -I uesimtun0 -c 4 10.45.0.1

wait "$CAPTURE_PID"

sudo cp /tmp/5g-gtpu-capture.pcap "$HOME/5g-gtpu-capture.pcap"

sudo chown "$(id -u):$(id -g)" "$HOME/5g-gtpu-capture.pcap"

tshark -r "$HOME/5g-gtpu-capture.pcap" -c 8
20.6 Actual output
Capturing on 'veth-ran'

PING 10.45.0.1 (10.45.0.1) from 10.45.0.2 uesimtun0: 56(84) bytes of data.

64 bytes from 10.45.0.1: icmp_seq=1 ttl=64 time=0.707 ms
64 bytes from 10.45.0.1: icmp_seq=2 ttl=64 time=1.44 ms
64 bytes from 10.45.0.1: icmp_seq=3 ttl=64 time=1.21 ms
64 bytes from 10.45.0.1: icmp_seq=4 ttl=64 time=1.61 ms

--- 10.45.0.1 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3024ms

rtt min/avg/max/mdev = 0.707/1.240/1.607/0.338 ms

8 packets captured
Saved file verification:
1 0.000000000 10.45.0.2 → 10.45.0.1 GTP/ICMP 142 Echo (ping) request

2 0.000116680 10.45.0.1 → 10.45.0.2 GTP/ICMP 142 Echo (ping) reply

3 1.020897026 10.45.0.2 → 10.45.0.1 GTP/ICMP 142 Echo (ping) request

4 1.020996189 10.45.0.1 → 10.45.0.2 GTP/ICMP 142 Echo (ping) reply

5 2.022449151 10.45.0.2 → 10.45.0.1 GTP/ICMP 142 Echo (ping) request

6 2.022570124 10.45.0.1 → 10.45.0.2 GTP/ICMP 142 Echo (ping) reply

7 3.023737133 10.45.0.2 → 10.45.0.1 GTP/ICMP 142 Echo (ping) request

8 3.023978025 10.45.0.1 → 10.45.0.2 GTP/ICMP 142 Echo (ping) reply
20.7 Saved file
File name:
5g-gtpu-capture.pcap
Location:
/home/user/5g-gtpu-capture.pcap
The file can be opened using Wireshark for graphical packet inspection.
20.8 Result
Status: SUCCESS
A PCAP file containing eight GTP-U packets was successfully created and verified.

21. STEP 105 — EXTRACTION OF GTP-U HEADERS FROM SAVED PCAP
21.1 Objective
Verify that the saved PCAP contains the expected tunnel information and can be used independently of a live capture.
21.2 Command executed
tshark -r "$HOME/5g-gtpu-capture.pcap" \
-Y "gtp" \
-T fields \
-E header=y \
-E separator=, \
-E quote=d \
-e frame.number \
-e ip.src \
-e ip.dst \
-e udp.dstport \
-e gtp.message \
-e gtp.teid
21.3 Actual output
frame.number,ip.src,ip.dst,udp.dstport,gtp.message,gtp.teid
"1","10.10.0.2,10.45.0.2","10.10.0.1,10.45.0.1","2152","0xff","0x0000b1cd"
"2","10.10.0.1,10.45.0.1","10.10.0.2,10.45.0.2","2152","0xff","0x00000001"
"3","10.10.0.2,10.45.0.2","10.10.0.1,10.45.0.1","2152","0xff","0x0000b1cd"
"4","10.10.0.1,10.45.0.1","10.10.0.2,10.45.0.2","2152","0xff","0x00000001"
"5","10.10.0.2,10.45.0.2","10.10.0.1,10.45.0.1","2152","0xff","0x0000b1cd"
"6","10.10.0.1,10.45.0.1","10.10.0.2,10.45.0.2","2152","0xff","0x00000001"
"7","10.10.0.2,10.45.0.2","10.10.0.1,10.45.0.1","2152","0xff","0x0000b1cd"
"8","10.10.0.1,10.45.0.1","10.10.0.2,10.45.0.2","2152","0xff","0x00000001"
21.4 Analysis
The saved capture contained eight packets.
Four packets represented uplink communication from the gNB toward the UPF.
Four packets represented downlink communication from the UPF toward the gNB.
The tunnel information was consistent across all four request–reply exchanges.
Uplink
Outer Source IP:      10.10.0.2
Outer Destination IP: 10.10.0.1

Inner Source IP:      10.45.0.2
Inner Destination IP: 10.45.0.1

UDP Destination Port: 2152

GTP-U Message Type:   0xff

TEID:                 0x0000b1cd
Downlink
Outer Source IP:      10.10.0.1
Outer Destination IP: 10.10.0.2

Inner Source IP:      10.45.0.1
Inner Destination IP: 10.45.0.2

UDP Destination Port: 2152

GTP-U Message Type:   0xff

TEID:                 0x00000001
21.5 Significance
This experiment provides packet-level evidence of GTP-U encapsulation.
The output demonstrates the distinction between:
Outer IP header: Used for communication between the gNB and UPF.
Inner IP header: Represents the original user-plane packet.
TEID: Identifies the receiving GTP-U tunnel endpoint.
Message type: 0xff, representing a G-PDU carrying user data.
21.6 Result
Status: SUCCESS
The saved PCAP was successfully decoded, and the GTP-U header information was verified.

22. SUMMARY OF PROBLEMS ENCOUNTERED AND SOLUTIONS
Problem
Cause or finding
Solution
Result
PDU session rejected
SMF could not associate with UPF
Corrected PFCP peer address
Resolved
PFCP association failed
UPF address mismatch
Updated SMF configuration
Resolved
UE data interface unavailable earlier
PDU session had not been established
Restored SMF–UPF association
Resolved
External ping failed
Multiple possible causes
Investigated routing, NAT, firewall
Diagnosed
UE NAT missing
No MASQUERADE rule for UE subnet
Added subnet-specific NAT
Resolved
UE default route missing
No default route in namespace
Added route through uesimtun0
Resolved
Forwarding restricted
FORWARD policy DROP
Added scoped firewall rules
Local forwarding verified
External ICMP replies absent
Upstream behavior not confirmed
Captured outgoing packets
Still unresolved
Initial packet capture empty
Capture and ping not synchronized
Started capture and ping together
Resolved
Background TShark stopped
Interactive sudo password request
Used sudo -v and sudo -n
Resolved
PCAP write failed
File permission restriction
Captured in /tmp and copied file
Resolved
GTP-U header inspection needed
Default display showed inner addresses
Extracted protocol fields
Completed


23. FINAL EXPERIMENTAL RESULTS
Experiment
Observation
Status
AMF–gNB NGAP connection
Connection established previously
PASS
UE authentication
Successful
PASS
UE registration
Successful
PASS
SMF–UPF PFCP association
Associated on UDP 8805
PASS
PDU session creation
One SMF session created
PASS
UE IPv4 allocation
10.45.0.2
PASS
UE virtual interface
uesimtun0 created
PASS
UE-to-UPF gateway ping
4/4 replies
PASS
UE default routing
Route through uesimtun0
PASS
IP forwarding
Enabled
PASS
NAT configuration
Rule installed
PASS
Firewall forwarding
Packets matched rule
PASS
External interface capture
Four outgoing requests captured
PASS
External ICMP replies
No replies observed
NOT VERIFIED
GTP-U uplink
Four packets captured
PASS
GTP-U downlink
Four packets captured
PASS
GTP-U message type
0xff
PASS
Uplink TEID
0x0000b1cd
PASS
Downlink TEID
0x00000001
PASS
PCAP generation
File saved
PASS
PCAP header extraction
Eight records decoded
PASS
NGAP message-level PCAP analysis
Not yet performed
PENDING
NAS message-level analysis
Not yet performed
PENDING
PFCP message-level PCAP analysis
Not yet performed
PENDING


24. TECHNICAL DISCUSSION
24.1 Control-plane communication
The control plane is responsible for UE registration, authentication, mobility management, and session establishment.
In this experiment:
The simulated gNB established NGAP communication with the AMF.
The simulated UE completed authentication and registration.
The SMF created a PDU session.
The SMF established PFCP association with the UPF.
The UE received an IPv4 address.
The successful registration and PDU session establishment demonstrated that the core network control-plane procedures were operational.
24.2 User-plane communication
The user plane carries user traffic.
In this experiment, the UE generated ICMP Echo Requests.
The packets were carried through the simulated 5G data path.
The gNB encapsulated user-plane packets in GTP-U messages for transmission toward the UPF.
The UPF processed the GTP-U packets and delivered traffic to the configured gateway.
The corresponding replies were returned through the downlink GTP-U tunnel.
24.3 GTP-U encapsulation
The experiment confirmed that user IP packets were carried inside GTP-U.
The outer IP addresses identified the gNB and UPF tunnel endpoints.
The inner IP addresses identified the UE and destination gateway.
This distinction is important because the transport network forwards packets using the outer header while GTP-U carries the original user traffic.
24.4 Importance of PFCP
PFCP is used between SMF and UPF to establish and manage user-plane forwarding behavior.
The initial failure demonstrated that incorrect PFCP endpoint configuration can prevent PDU session establishment even when UE registration succeeds.
Correcting the SMF–UPF association was essential to completing the data-session setup.
24.5 External connectivity limitation
The experiment verified that packets originating from the UE reached the Ubuntu external interface after source NAT.
However, no replies were received from the external ICMP destination.
The Ubuntu host also failed to receive replies from the same destination.
This is consistent with possible upstream ICMP restrictions, but the experiment did not establish the exact external cause.
Therefore, successful internet connectivity must not be claimed.
The verified achievement is successful internal 5G user-plane operation and outgoing packet delivery to the external interface.
24.6 Simulation limitations
UERANSIM simulates UE and gNB functionality.
It does not provide an actual 5G physical radio interface.
Consequently, the measured ping RTT represents the simulated laboratory environment and should not be interpreted as real-world 5G radio latency.

25. PROOF OF WORK AND EXPERIMENTAL EVIDENCE
The following evidence was generated during the implementation.
Evidence 1 — PFCP association
[smf] INFO: PFCP associated [172.31.132.17]:8805
Demonstrates: Successful SMF–UPF communication.
Evidence 2 — PDU session creation
[smf] INFO: [Added] Number of SMF-Sessions is now 1
Demonstrates: Successful creation of the UE session context.
Evidence 3 — UE IP allocation
UE SUPI[imsi-999700000000001] DNN[internet] IPv4[10.45.0.2]
Demonstrates: Successful IPv4 allocation.
Evidence 4 — UE interface
uesimtun0 UNKNOWN 10.45.0.2/24
Demonstrates: Creation of the UE virtual data interface.
Evidence 5 — Internal connectivity
4 packets transmitted, 4 received, 0% packet loss
Demonstrates: Successful UE-to-UPF gateway communication.
Evidence 6 — External interface forwarding
172.31.132.17 → 8.8.8.8 ICMP Echo Request
Demonstrates: UE traffic reached the external interface after source NAT.
Evidence 7 — GTP-U uplink
10.10.0.2,10.45.0.2
10.10.0.1,10.45.0.1
2152
0xff
0x0000b1cd
Demonstrates: GTP-U encapsulation and uplink tunnel identification.
Evidence 8 — GTP-U downlink
10.10.0.1,10.45.0.1
10.10.0.2,10.45.0.2
2152
0xff
0x00000001
Demonstrates: GTP-U downlink tunnel identification.
Evidence 9 — Saved PCAP
/home/user/5g-gtpu-capture.pcap
Demonstrates: Preservation of the captured GTP-U packets for independent inspection.
Evidence 10 — PCAP verification
8 packets captured
Demonstrates: Successful capture and decoding of four uplink and four downlink GTP-U packets.

26. REPRODUCIBILITY INFORMATION
The primary files and interfaces used in this phase were:
Item
Location or name
SMF configuration
/etc/open5gs/smf.yaml
UPF configuration
/etc/open5gs/upf.yaml
AMF configuration
/etc/open5gs/amf.yaml
SMF logs
/var/log/open5gs/smf.log
UERANSIM gNB configuration
~/UERANSIM/config/open5gs-gnb.yaml
UERANSIM UE configuration
~/UERANSIM/config/open5gs-ue.yaml
Network namespace
ran
UE interface
uesimtun0
Namespace veth interface
veth-ran-ns
Host veth interface
veth-ran
External interface
eno1
GTP-U PCAP
~/5g-gtpu-capture.pcap

The UE routing, NAT, and firewall changes performed during this phase were runtime changes. Their persistence across reboot was not established in these experiments.
The previously configured 5g-network.service provides startup configuration for the virtual namespace network.
The college network proxy settings were not modified during this phase.

27. CONCLUSION
The experimental work successfully established and verified an operational simulated 5G standalone network using Open5GS and UERANSIM.
The initial PDU session failure was traced to an incorrect PFCP peer address between the SMF and UPF.
After correcting the configuration, the SMF successfully associated with the UPF, created a PDU session, and allocated an IPv4 address to the simulated UE.
The UE successfully communicated with the UPF gateway with zero packet loss.
Further experiments verified the Linux forwarding and NAT configuration and demonstrated that UE packets reached the Ubuntu external interface.
The most significant achievement was the successful capture and analysis of bidirectional GTP-U traffic.
The captured packets confirmed:
Correct outer gNB and UPF IP addresses.
Correct inner UE and gateway IP addresses.
UDP port 2152.
GTP-U G-PDU message type.
Separate uplink and downlink TEIDs.
Successful delivery of four ICMP requests and four replies.
Successful preservation and decoding of the packet capture.
These results provide experimental evidence of the operation of the simulated 5G user plane.
Final outcome: The Open5GS–UERANSIM laboratory successfully supports UE registration, PDU session establishment, internal IP connectivity, and bidirectional GTP-U data transmission.
External internet connectivity remains unverified because ICMP replies were not received.

28. NEXT PHASE OF WORK
The next phase will focus on detailed control-plane protocol analysis.
Planned activities:
Verify the active NGAP and PFCP signaling endpoints.
Capture NGAP traffic between gNB and AMF.
Analyze NAS registration and PDU session messages carried through NGAP.
Capture PFCP association and session-management exchanges.
Correlate control-plane signaling with GTP-U tunnel establishment.
Prepare protocol sequence diagrams.
Preserve additional PCAP evidence.
Develop a complete end-to-end 5G connection-establishment and data-transmission report.
The immediate next experiment is:
Step 106 — Verification of NGAP and PFCP signaling ports.
Commands:
echo "=== NGAP / SCTP ==="
sudo ss -lnp -A sctp | grep 38412

echo "=== PFCP / UDP ==="
sudo ss -lunp | grep 8805
Status: Planned; execution output not yet recorded in this documentation.

END OF DOCUMENTATION — STEPS 87 TO 105
Project: 5G Core Network Implementation Using Open5GS and UERANSIM
Documentation Date: 21 November 2026
Implementation Status: Internal 5G SA control-plane and user-plane communication successfully verified
Next Step: 106

