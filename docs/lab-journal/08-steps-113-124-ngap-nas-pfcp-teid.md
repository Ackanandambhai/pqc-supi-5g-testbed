5G STANDALONE NETWORK IMPLEMENTATION
Experimental Documentation — Part 3
NGAP, NAS, PFCP, GTP-U, and User-Plane Connectivity Verification
Experiment Date: 23 November 2026
Operating System: Ubuntu Linux
5G Core Network: Open5GS
Radio Access Network Simulator: UERANSIM
Packet Analysis Tool: Wireshark / TShark
Experiment Type: 5G Standalone (SA) Network Simulation
Document Coverage: Steps 113–124

1. INTRODUCTION
This document presents the experimental implementation, packet capture, protocol analysis, and verification performed during Steps 113–124 of the Open5GS and UERANSIM 5G Standalone network project.
The primary objective was to investigate how the 5G control plane establishes a UE session and how the resulting control-plane configuration enables user-plane packet forwarding.
The experiments focused on the following protocols:
NGAP — Next Generation Application Protocol
NAS — Non-Access Stratum
PFCP — Packet Forwarding Control Protocol
GTP-U — GPRS Tunnelling Protocol User Plane
ICMP — Internet Control Message Protocol
The work also included examination of Packet Detection Rules (PDR), Forwarding Action Rules (FAR), QoS Enforcement Rules (QER), Usage Reporting Rules (URR), and GTP-U Tunnel Endpoint Identifiers (TEIDs).
The experiments were performed on a single Ubuntu host using Open5GS network functions and UERANSIM's simulated UE and gNB.

2. EXPERIMENTAL NETWORK CONFIGURATION
2.1 Network Components
Component
Software / Interface
IP Address
Simulated UE
UERANSIM
Dynamically assigned
gNB
UERANSIM
10.10.0.2
AMF
Open5GS
10.10.0.1
SMF PFCP endpoint
Open5GS
127.0.0.4
UPF PFCP endpoint
Open5GS
172.31.132.17
UPF GTP-U endpoint
Open5GS
10.10.0.1
UPF tunnel
ogstun
10.45.0.1
UE tunnel
uesimtun0
10.45.0.x
SGW-C
Open5GS
127.0.0.3
SGW-U
Open5GS
127.0.0.6

The UE was assigned different addresses during separate PDU sessions.
For the final PFCP and GTP-U experiments, the UE address was:
10.45.0.5
2.2 Network Identifiers
Parameter
Value
MCC
999
MNC
70
TAC
1
Network Slice SST
1
DNN
internet
UE SUPI
imsi-999700000000001
NGAP Port
SCTP 38412
PFCP Port
UDP 8805
GTP-U Port
UDP 2152

2.3 Network Architecture
                    5G CONTROL PLANE

                       Open5GS AMF
                       10.10.0.1
                           |
                           | 5G Core Signaling
                           |
                       Open5GS SMF
                       127.0.0.4
                           |
                           | PFCP
                           | UDP 8805
                           |
                       Open5GS UPF
                      172.31.132.17


                      5G USER PLANE

                       UERANSIM UE
                        10.45.0.5
                            |
                            | Simulated Radio Link
                            |
                       UERANSIM gNB
                        10.10.0.2
                            |
                            | GTP-U
                            | UDP 2152
                            |
                        Open5GS UPF
                         10.10.0.1
                            |
                            | ogstun
                            |
                         Data Network

3. STEP 113 — CAPTURE NGAP SIGNALING DURING UE REGISTRATION
Date: 23 November 2026
3.1 Objective
To capture NGAP signaling exchanged between the UERANSIM gNB and Open5GS AMF during fresh UE registration and PDU session establishment.
NGAP carries signaling between the gNB and AMF over the N2 interface.
3.2 Procedure
The running UE was stopped before starting the packet capture.
A TShark capture was initiated on the veth-ran interface.
Command
sudo timeout 40 tshark \
-i veth-ran \
-f "sctp port 38412" \
-w /tmp/5g-ngap-registration.pcap
While the capture was running, the UE was restarted.
sudo ip netns exec ran \
"$HOME/UERANSIM/build/nr-ue" \
-c "$HOME/UERANSIM/config/open5gs-ue.yaml"
The capture was saved for subsequent analysis.
Packet Analysis Command
tshark -r "$HOME/5g-ngap-registration.pcap" \
-Y "ngap" \
-T fields \
-E header=y \
-e frame.number \
-e ip.src \
-e ip.dst \
-e ngap.procedureCode
3.3 Actual Results
The capture contained:
Total captured frames: 28
NGAP packets: 11
Saved PCAP size: approximately 4.7 KB
The decoded NGAP procedure codes were:
Frame  Source IP    Destination IP  Procedure Code

1      10.10.0.2    10.10.0.1       15
2      10.10.0.1    10.10.0.2       4
3      10.10.0.2    10.10.0.1       46
4      10.10.0.1    10.10.0.2       4
5      10.10.0.2    10.10.0.1       46
6      10.10.0.1    10.10.0.2       14
7      10.10.0.2    10.10.0.1       14
9      10.10.0.2    10.10.0.1       46,46
10     10.10.0.1    10.10.0.2       4
11     10.10.0.1    10.10.0.2       29
13     10.10.0.2    10.10.0.1       29
3.4 Protocol Interpretation
Procedure Code
NGAP Procedure
15
Initial UE Message
4
Downlink NAS Transport
46
Uplink NAS Transport
14
Initial Context Setup
29
PDU Session Resource Setup

The capture demonstrates that the gNB and AMF exchanged NGAP signaling during UE registration and session establishment.
3.5 Result
Status: SUCCESS
NGAP signaling was successfully captured and decoded.

4. STEP 114 — ANALYZE NAS REGISTRATION AND AUTHENTICATION MESSAGES
Date: 23 November 2026
4.1 Objective
To identify NAS messages transported inside NGAP packets during UE registration and authentication.
NAS provides signaling between the UE and the 5G Core Network.
4.2 Command
tshark -r \
"$HOME/5G _work proof/5g-ngap-registration.pcap" \
-Y "nas-5gs" \
-T fields \
-E header=y \
-E separator=, \
-e frame.number \
-e ip.src \
-e ip.dst \
-e ngap.procedureCode \
-e nas-5gs.mm.message_type \
-e nas-5gs.sm.message_type
4.3 Actual Output
frame.number,ip.src,ip.dst,ngap.procedureCode,nas-5gs.mm.message_type,nas-5gs.sm.message_type

1,10.10.0.2,10.10.0.1,15,0x41,
2,10.10.0.1,10.10.0.2,4,0x56,
3,10.10.0.2,10.10.0.1,46,0x57,
4,10.10.0.1,10.10.0.2,4,0x5d,
5,10.10.0.2,10.10.0.1,46,,
6,10.10.0.1,10.10.0.2,14,,
9,10.10.0.2,10.10.0.1,"46,46",,
10,10.10.0.1,10.10.0.2,4,,
11,10.10.0.1,10.10.0.2,29,,
4.4 NAS Message Interpretation
Message Type
NAS Message
Direction
0x41
Registration Request
UE → AMF
0x56
Authentication Request
AMF → UE
0x57
Authentication Response
UE → AMF
0x5D
Security Mode Command
AMF → UE

These messages establish the initial registration, authentication, and security-control signaling sequence.
Some later NAS messages were protected and therefore did not expose their inner message types in the decoded output.
4.5 Result
Status: SUCCESS
The Registration Request, Authentication Request, Authentication Response, and Security Mode Command were identified.

5. STEP 115 — ANALYZE NAS SECURITY HEADER TYPES
Date: 23 November 2026
5.1 Objective
To investigate the transition from plain NAS signaling to security-protected NAS signaling.
5.2 Command
tshark -r \
"$HOME/5G _work proof/5g-ngap-registration.pcap" \
-Y "nas-5gs" \
-T fields \
-E header=y \
-E separator=, \
-e frame.number \
-e ngap.procedureCode \
-e nas-5gs.security_header_type \
-e nas-5gs.mm.message_type \
-e nas-5gs.sm.message_type
5.3 Actual Results
Frame  NGAP Procedure  Security Header  NAS Message

1      15              0                0x41
2      4               0                0x56
3      46              0                0x57
4      4               3,0              0x5d
5      46              4                -
6      14              2                -
9      46,46           2,2              -
10     4               2                -
11     29              2                -
5.4 Security Header Interpretation
Security Header Type
Meaning
0
Plain NAS message
1
Integrity protected
2
Integrity protected and ciphered
3
Integrity protected with new security context
4
Integrity protected and ciphered with new security context

The initial registration and authentication messages used plain NAS security headers.
The subsequent signaling included security header types 3, 4, and 2.
This demonstrates a transition to security-protected NAS signaling.
The capture shows the security header types but does not independently establish that every cryptographic integrity check was successful.
5.5 Result
Status: SUCCESS
NAS security header transitions were successfully identified.

6. STEP 116 — VERIFY PFCP ASSOCIATION BETWEEN SMF AND UPF
Date: 23 November 2026
6.1 Objective
To verify PFCP communication between the Session Management Function and User Plane Function.
PFCP is used by the SMF to control packet processing and forwarding behavior in the UPF.
6.2 Commands
echo "=== STEP 116: VERIFY PFCP ASSOCIATION ==="

echo "=== PFCP UDP SOCKETS ==="

sudo ss -lunp | grep ':8805'

echo "=== SMF PFCP ASSOCIATION LOGS ==="

sudo journalctl -u open5gs-smfd \
--no-pager -n 100 \
| grep -Ei 'PFCP|associated|session'

echo "=== UPF PFCP LOGS ==="

sudo journalctl -u open5gs-upfd \
--no-pager -n 100 \
| grep -Ei 'PFCP|associated|session'
6.3 Actual UDP Socket Results
127.0.0.4:8805       open5gs-smfd
172.31.132.17:8805   open5gs-upfd
127.0.0.6:8805       open5gs-sgwud
127.0.0.3:8805       open5gs-sgwcd
The SMF and UPF were listening on their configured PFCP endpoints.
6.4 Actual Association Logs
SMF:
Nov 23 15:03:13
[smf] INFO: PFCP associated [172.31.132.17]:8805
UPF:
Nov 23 15:03:13
[upf] INFO: PFCP associated [127.0.0.4]:8805
6.5 Session Lifecycle Events
The logs also showed successful session creation and removal.
Time
SMF Session Count
UPF Session Count
15:26:14
Added: 1
Added: 1
15:28:48
Removed: 0
Removed: 0
15:28:49
Added: 1
Added: 1
15:33:10
Removed: 0
Removed: 0
15:33:11
Added: 1
Added: 1

The session removal logs included the UE identifier:
imsi-999700000000001
The UE received different IP addresses during different PDU sessions.
6.6 Result
Status: SUCCESS
The SMF and UPF established a PFCP association and demonstrated session lifecycle activity.

7. STEP 117 — CAPTURE PFCP SIGNALING
Date: 23 November 2026
7.1 Objective
To capture PFCP packets exchanged between the SMF and UPF.
Because both network functions run on the same Ubuntu host, the loopback interface was selected for packet capture.
7.2 Capture Command
sudo timeout 40 tshark \
-i lo \
-f "udp port 8805" \
-w /tmp/5g-pfcp-session.pcap
7.3 Actual Capture Output
Capturing on 'Loopback: lo'
24
The capture was saved to:
/home/user/5g-pfcp-session.pcap
File size:
2.6 KB
7.4 Analysis Command
tshark -r "$HOME/5g-pfcp-session.pcap" \
-Y "pfcp" \
-T fields \
-E header=y \
-e frame.number \
-e ip.src \
-e ip.dst \
-e pfcp.msg_type
7.5 Actual Findings
The capture contained 24 PFCP packets.
Message Type
Description
Count
1
Heartbeat Request
12
2
Heartbeat Response
12
50
Session Establishment Request
0
51
Session Establishment Response
0

The capture contained heartbeat exchanges between:
SMF 127.0.0.4
       ↕
UPF 172.31.132.17
It also contained PFCP heartbeats between the SGW-C and SGW-U components.
7.6 Interpretation
The heartbeat exchanges confirmed PFCP peer communication.
However, the capture did not include session establishment signaling.
A fresh UE session was therefore required to observe PFCP Session Establishment Request and Response messages.
7.7 Result
Status: PARTIALLY SUCCESSFUL
PFCP heartbeats were captured successfully, but session establishment was not captured in this attempt.

8. STEP 118 — VERIFY CURRENT UE SESSION STATUS
Date: 23 November 2026
8.1 Objective
To determine whether the simulated UE was running and whether a PDU session interface existed.
8.2 Commands
echo "=== STEP 118: VERIFY CURRENT UE SESSION ==="

echo "=== UE PROCESS ==="
pgrep -af 'nr-ue'

echo "=== UE TUNNEL INTERFACE ==="
sudo ip netns exec ran ip -4 addr show uesimtun0

echo "=== RECENT SMF SESSION EVENTS ==="

sudo journalctl -u open5gs-smfd \
--since "10 minutes ago" \
--no-pager \
| grep -E 'SMF-Sessions|UE SUPI|Removed Session'
8.3 Actual Output
UE process:
No output
UE tunnel interface:
Device "uesimtun0" does not exist.
Recent SMF session events:
No matching output
8.4 Interpretation
The UE process was not running.
The absence of uesimtun0 was consistent with the inactive simulated UE.
No new session establishment occurred during the earlier PFCP capture.
The experiment therefore proceeded by starting a fresh PFCP capture before launching the UE.
8.5 Result
Status: DIAGNOSIS COMPLETED
The inactive UE state was identified.

9. STEP 119 — CAPTURE PFCP SESSION ESTABLISHMENT AND MODIFICATION
Date: 23 November 2026
9.1 Objective
To capture PFCP session establishment and modification messages generated during fresh UE registration and PDU session creation.
9.2 Capture Command
sudo rm -f /tmp/5g-pfcp-new-session.pcap

sudo timeout 40 tshark \
-i lo \
-f "udp port 8805" \
-w /tmp/5g-pfcp-new-session.pcap
The UE was started while the capture was active.
sudo ip netns exec ran \
"$HOME/UERANSIM/build/nr-ue" \
-c "$HOME/UERANSIM/config/open5gs-ue.yaml"
9.3 Actual Capture Output
Capturing on 'Loopback: lo'
34
A total of 34 packets were captured.
The PCAP was saved as:
/home/user/5g-pfcp-new-session.pcap
9.4 Analysis Command
tshark -r "$HOME/5g-pfcp-new-session.pcap" \
-Y "pfcp.msg_type == 50 || pfcp.msg_type == 51 || pfcp.msg_type == 52 || pfcp.msg_type == 53" \
-T fields \
-E header=y \
-e frame.number \
-e ip.src \
-e ip.dst \
-e pfcp.msg_type
9.5 Actual Results
frame.number  ip.src         ip.dst         pfcp.msg_type

7             127.0.0.4      172.31.132.17  50
8             172.31.132.17  127.0.0.4      51
9             127.0.0.4      172.31.132.17  52
10            172.31.132.17  127.0.0.4      53
9.6 Protocol Interpretation
Frame
Message
Direction
7
Session Establishment Request
SMF → UPF
8
Session Establishment Response
UPF → SMF
9
Session Modification Request
SMF → UPF
10
Session Modification Response
UPF → SMF

This sequence demonstrates that the SMF requested session establishment, received a response, and subsequently modified the session.
9.7 Result
Status: SUCCESS
PFCP session establishment and modification messages were captured.

10. STEP 120 — ANALYZE PFCP SESSION RULES
Date: 23 November 2026
10.1 Objective
To inspect the PDR, FAR, QER, and URR information elements exchanged during PFCP session establishment.
10.2 Command
tshark -r "$HOME/5g-pfcp-new-session.pcap" \
-Y "pfcp.msg_type == 50 || pfcp.msg_type == 51 || pfcp.msg_type == 52 || pfcp.msg_type == 53" \
-V \
| grep -Ei \
'Frame [0-9]+:|Message Type:|Cause:|Create PDR|Create FAR|Create QER|Create URR|Update PDR|Update FAR|Update QER|PDR ID|FAR ID|QER ID|Source Interface|Destination Interface|Apply Action|F-TEID|UE IP Address'
10.3 Actual Session Establishment Request
Frame 7 contained:
PFCP Session Establishment Request (50)
The SMF requested creation of:
Four Packet Detection Rules
Three Forwarding Action Rules
One QoS Enforcement Rule
One Usage Reporting Rule
10.4 PDR Configuration
PDR ID
Source Interface
FAR ID
QER ID
1
Core
1
1
2
Access
2
1
3
CP-function
1
Not shown
4
Access
3
Not shown

10.5 FAR Configuration
FAR ID
Initial Destination
1
Not specified in initial creation
2
Core
3
CP-function

FAR 1 was subsequently updated during session modification.
10.6 Session Establishment Response
Frame 8 contained:
Message Type: PFCP Session Establishment Response (51)
Cause: Request accepted(success) (1)
The UPF returned the following F-TEIDs:
PDR
TEID
IP Address
2
0x0000896a
10.10.0.1
3
0x0000f4d6
10.10.0.1
4
0x0000896a
10.10.0.1

10.7 Session Modification
Frame 9 contained:
Message Type: PFCP Session Modification Request (52)
Update FAR: 1
Destination Interface: Access
Frame 10 contained:
Message Type: PFCP Session Modification Response (53)
Cause: Request accepted(success) (1)
10.8 Result
Status: SUCCESS
The UPF accepted the session establishment and modification requests.
The capture confirmed creation and modification of packet-processing rules.

11. STEP 121 — DETAILED PFCP FORWARDING AND QoS ANALYSIS
Date: 23 November 2026
11.1 Objective
To examine the actual forwarding actions, QoS parameters, UE IP address, and GTP-U tunnel identifiers configured through PFCP.
11.2 Command
echo "=== STEP 121: DETAILED PFCP RULE INSPECTION ==="

tshark -r "$HOME/5g-pfcp-new-session.pcap" \
-Y "frame.number == 7" \
-V \
| grep -Ei \
'Create PDR|Create FAR|Create QER|Create URR|PDR ID|FAR ID|QER ID|URR ID|Source Interface|Destination Interface|Apply Action|FORW|DROP|BUFF|NOCP|DUPL|F-TEID|TEID:|UE IP Address|IPv4 Address|Gate Status|MBR|GBR|QFI|Outer Header Creation|Network Instance|Precedence'

tshark -r "$HOME/5g-pfcp-new-session.pcap" \
-Y "frame.number == 9" \
-V \
| grep -Ei \
'Update FAR|FAR ID|Apply Action|FORW|DROP|BUFF|NOCP|Destination Interface|Outer Header Creation|TEID:|IPv4 Address'
11.3 Actual UE and Session Information
UE IPv4 Address: 10.45.0.5

Network Instance: internet

QFI: 0x01
The session was associated with the internet DNN.
11.4 Packet Detection Rules
PDR 1
PDR ID: 1
Precedence: 65535
Source Interface: Core
Network Instance: internet
UE IPv4 Address: 10.45.0.5
FAR ID: 1
URR ID: 1
QER ID: 1
This rule identifies matching traffic arriving from the core-network side.
PDR 2
PDR ID: 2
Precedence: 65535
Source Interface: Access
Network Instance: internet
QFI: 1
FAR ID: 2
QER ID: 1
This rule is associated with access-side traffic.
PDR 3
PDR ID: 3
Precedence: 255
Source Interface: CP-function
FAR ID: 1
PDR 4
PDR ID: 4
Precedence: 255
Source Interface: Access
Network Instance: internet
FAR ID: 3
11.5 Initial FAR 1 Configuration
The initial PFCP Session Establishment Request contained:
FAR ID: 1

NOCP: True
BUFF: True
FORW: False
DROP: False
Interpretation:
Notification to the control-plane function was enabled.
Buffering was enabled.
Forwarding was disabled.
Dropping was disabled.
This represented the initial packet-handling state for traffic matching FAR 1.
11.6 FAR 2 Configuration
FAR ID: 2

FORW: True
DROP: False

Destination Interface: Core
Network Instance: internet
FAR 2 instructed the UPF to forward matching packets toward the core/data-network side.
11.7 FAR 3 Configuration
FAR ID: 3

FORW: True
DROP: False

Destination Interface: CP-function

Outer Header Creation:
TEID: 0x00000004
IPv4 Address: 127.0.0.4
This rule configured forwarding toward the control-plane function.
11.8 FAR 1 Modification
During PFCP Session Modification, FAR 1 was updated.
Actual output:
FAR ID: 1

NOCP: False
BUFF: False
FORW: True
DROP: False

Destination Interface: Access

Outer Header Creation:

TEID: 0x00000002
IPv4 Address: 10.10.0.2
This is a significant result.
The SMF changed FAR 1 from buffering behavior to forwarding behavior and supplied the gNB tunnel endpoint.
The UPF was instructed to send matching downlink packets to:
Destination IP: 10.10.0.2

GTP-U TEID: 0x00000002
11.9 QoS Enforcement Rule
The QER configuration contained:
QER ID: 1

UL MBR: 1000000
DL MBR: 1000000

QFI: 0x01
PFCP MBR values are expressed in kilobits per second.
Therefore:
UL MBR = 1,000,000 kbps = 1 Gbps

DL MBR = 1,000,000 kbps = 1 Gbps
These values represent configured maximum bit rates.
They do not represent measured throughput.
A Gate Status information element was present, but its detailed gate values were not included in the filtered output.
11.10 Usage Reporting Rule
The session establishment request included:
Create URR

URR ID: 1
This confirmed that a usage-reporting rule was created.
The complete usage-reporting parameters were not extracted in this experiment.
11.11 Result
Status: SUCCESS
The PFCP capture demonstrated how the SMF configured packet detection, forwarding actions, QoS enforcement, and usage reporting in the UPF.

12. STEP 122 — VERIFY PFCP AND GTP-U TEID CORRELATION
Date: 23 November 2026
12.1 Objective
To verify that the GTP-U tunnel identifiers observed in actual user-plane packets matched the identifiers configured through PFCP.
This experiment connects the control-plane configuration to actual user-plane traffic.
12.2 GTP-U Capture Command
sudo timeout 20 tshark \
-i veth-ran \
-f "udp port 2152" \
-w /tmp/5g-gtpu-pfcp-verification.pcap
During the capture, ICMP traffic was generated from the UE.
sudo ip netns exec ran \
ping -I uesimtun0 -c 4 10.45.0.1
12.3 Initial Permission Error
The first attempt to read the PCAP returned:
tshark: You don't have permission to read the file
"/tmp/5g-gtpu-pfcp-verification.pcap".
The file had been created by a privileged capture process.
The ownership was corrected.
sudo chown "$(id -u):$(id -g)" \
/tmp/5g-gtpu-pfcp-verification.pcap
The file then became readable.
Actual file information:
-rw------- 1 user user 1.8K Nov 23 16:36
/tmp/5g-gtpu-pfcp-verification.pcap
12.4 GTP-U Analysis Command
tshark -r /tmp/5g-gtpu-pfcp-verification.pcap \
-Y "gtp" \
-T fields \
-E header=y \
-e frame.number \
-e ip.src \
-e ip.dst \
-e gtp.teid
12.5 Actual Results
The output contained eight GTP-U packets.
Frame  Outer Source  Outer Destination  TEID

1      10.10.0.2     10.10.0.1         0x0000896a
2      10.10.0.1     10.10.0.2         0x00000002
3      10.10.0.2     10.10.0.1         0x0000896a
4      10.10.0.1     10.10.0.2         0x00000002
5      10.10.0.2     10.10.0.1         0x0000896a
6      10.10.0.1     10.10.0.2         0x00000002
7      10.10.0.2     10.10.0.1         0x0000896a
8      10.10.0.1     10.10.0.2         0x00000002
The decoded inner packet addresses were:
Uplink:
10.45.0.5 → 10.45.0.1

Downlink:
10.45.0.1 → 10.45.0.5
12.6 Uplink Verification
The PFCP Session Establishment Response supplied:
UPF GTP-U IP: 10.10.0.1

TEID: 0x0000896a
The captured uplink GTP-U packets used:
Source: 10.10.0.2
Destination: 10.10.0.1

TEID: 0x0000896a
The identifiers matched exactly.
12.7 Downlink Verification
The PFCP Session Modification Request supplied:
gNB GTP-U IP: 10.10.0.2

TEID: 0x00000002
The captured downlink packets used:
Source: 10.10.0.1
Destination: 10.10.0.2

TEID: 0x00000002
The identifiers matched exactly.
12.8 Summary
Direction
PFCP TEID
Observed GTP-U TEID
Result
Uplink
0x0000896a
0x0000896a
MATCH
Downlink
0x00000002
0x00000002
MATCH

The eight packets comprised:
Four uplink packets
Four downlink packets
12.9 Result
Status: SUCCESS
The experiment demonstrated that actual GTP-U packets used the tunnel identifiers established through PFCP.
This provided direct packet-level evidence connecting SMF control-plane configuration to UPF user-plane forwarding.

13. STEP 123 — PRESERVE EXPERIMENTAL EVIDENCE
Date: 23 November 2026
13.1 Objective
To organize and preserve packet captures for future protocol analysis, project documentation, and demonstration.
13.2 Proposed Evidence-Saving Commands
mkdir -p "$HOME/5G _work proof"

cp /tmp/5g-gtpu-pfcp-verification.pcap \
"$HOME/5G _work proof/5g-gtpu-pfcp-verification.pcap"

cp "$HOME/5g-pfcp-new-session.pcap" \
"$HOME/5G _work proof/5g-pfcp-new-session.pcap"

ls -lh "$HOME/5G _work proof/"*.pcap
13.3 Evidence Files
File
Purpose
5g-ngap-registration.pcap
NGAP and NAS signaling
5g-pfcp-session.pcap
PFCP heartbeat analysis
5g-pfcp-new-session.pcap
PFCP session establishment and modification
5g-gtpu-pfcp-verification.pcap
GTP-U tunnel and TEID verification

The NGAP capture had previously been accessed from the evidence folder.
The PFCP and GTP-U captures were also successfully saved and analyzed at their original locations.
Verification note: The final output of the Step 123 copy commands was not provided, so the presence of every file in the evidence folder has not been independently confirmed.
13.4 Result
Status: EVIDENCE FILES GENERATED; FINAL FOLDER VERIFICATION PENDING

14. STEP 124 — VERIFY UE-TO-UPF CONNECTIVITY AND RTT
Date: 23 November 2026
14.1 Objective
To measure packet delivery, packet loss, and round-trip time between the simulated UE and the UPF tunnel endpoint.
This experiment evaluates the operational connectivity of the simulated 5G user plane.
14.2 Command
echo "=== STEP 124: 5G USER-PLANE CONNECTIVITY TEST ==="

echo "=== VERIFY UE PROCESS ==="
pgrep -af 'nr-ue' || true

echo "=== VERIFY UE INTERFACE ==="
sudo ip netns exec ran ip -4 addr show uesimtun0

echo "=== VERIFY UPF INTERFACE ==="
ip -4 addr show ogstun

echo "=== TEST UE TO UPF CONNECTIVITY ==="

sudo ip netns exec ran \
ping -I uesimtun0 \
-c 20 \
-i 0.2 \
10.45.0.1 \
| tee "$HOME/5g-ue-upf-ping-results.txt"

echo "=== VERIFY SAVED RESULTS ==="

ls -lh "$HOME/5g-ue-upf-ping-results.txt"
14.3 UE Interface Verification
Actual output:
6: uesimtun0:
<POINTOPOINT,PROMISC,NOTRAILERS,UP,LOWER_UP>

mtu 1400

inet 10.45.0.5/24 scope global uesimtun0
This confirmed that the UE tunnel interface was active.
14.4 UPF Interface Verification
Actual output:
3: ogstun:
<POINTOPOINT,MULTICAST,NOARP,UP,LOWER_UP>

mtu 1400

inet 10.45.0.1/16
This confirmed that the UPF tunnel interface was active.
14.5 ICMP Connectivity Test
The test sent 20 ICMP Echo Requests from the UE to the UPF tunnel address.
Source:
10.45.0.5
Destination:
10.45.0.1
Actual RTT measurements:
ICMP Sequence
RTT (ms)
1
1.04
2
1.18
3
1.40
4
1.58
5
2.20
6
2.11
7
2.25
8
2.20
9
2.21
10
2.25
11
2.04
12
1.19
13
1.95
14
1.73
15
2.08
16
1.93
17
1.87
18
2.23
19
2.11
20
2.11

14.6 Actual Ping Statistics
--- 10.45.0.1 ping statistics ---

20 packets transmitted
20 received
0% packet loss
time 3813ms

rtt min/avg/max/mdev =
1.043/1.883/2.250/0.383 ms
14.7 Performance Results
Metric
Measured Value
Packets transmitted
20
Packets received
20
Packet loss
0%
Minimum RTT
1.043 ms
Average RTT
1.883 ms
Maximum RTT
2.250 ms
RTT mdev
0.383 ms
Test duration
3.813 seconds

14.8 Result File
The results were saved to:
/home/user/5g-ue-upf-ping-results.txt
Actual file verification:
-rw-rw-r-- 1 user user 1.4K
Nov 23 17:01
/home/user/5g-ue-upf-ping-results.txt
14.9 Interpretation
The test demonstrated reliable bidirectional ICMP connectivity between the simulated UE and the UPF tunnel endpoint.
All 20 ICMP Echo Requests received replies.
The measured average RTT was 1.883 ms.
The measured RTT represents local simulated network processing, including UERANSIM and Open5GS components.
It must not be interpreted as physical 5G radio latency because the experiment did not use real radio hardware.
14.10 Result
Status: SUCCESS
The UE-to-UPF connectivity test achieved 0% packet loss with an average RTT of 1.883 ms.

15. COMPLETE EXPERIMENTAL RESULTS
The following table summarizes Steps 113–124.
Step
Experiment
Main Result
Status
113
NGAP capture
11 NGAP packets
SUCCESS
114
NAS message analysis
Registration, authentication, security signaling identified
SUCCESS
115
NAS security analysis
Plain and protected NAS header types identified
SUCCESS
116
PFCP association
SMF–UPF association verified
SUCCESS
117
Initial PFCP capture
24 heartbeat packets
PARTIAL
118
UE status verification
Inactive UE identified
COMPLETED
119
Fresh PFCP capture
Session establishment and modification captured
SUCCESS
120
PFCP rule analysis
4 PDRs, 3 FARs, 1 QER, 1 URR
SUCCESS
121
Detailed PFCP analysis
Forwarding and QoS configuration verified
SUCCESS
122
GTP-U TEID verification
Uplink and downlink TEIDs matched
SUCCESS
123
Evidence preservation
Evidence files generated; folder copy proposed
VERIFICATION PENDING
124
UE-to-UPF connectivity
20/20 replies, 0% loss
SUCCESS


16. CONTROL-PLANE AND USER-PLANE CORRELATION
One of the most important outcomes of these experiments was the correlation between PFCP signaling and GTP-U forwarding.
The SMF configured the UPF using PFCP.
The UPF subsequently processed user-plane traffic using the configured tunnel identifiers.
16.1 Control-Plane Sequence
                 SMF                      UPF
                  |                        |
                  | Session Establishment  |
                  | Request (50)           |
                  |----------------------->|
                  |                        |
                  | Response (51)          |
                  | Request Accepted       |
                  |<-----------------------|
                  |                        |
                  | Session Modification   |
                  | Request (52)           |
                  |----------------------->|
                  |                        |
                  | Response (53)          |
                  | Request Accepted       |
                  |<-----------------------|
                  |                        |
16.2 User-Plane Sequence
UPLINK

UE: 10.45.0.5
       |
       v
gNB: 10.10.0.2
       |
       | GTP-U
       | TEID: 0x0000896a
       v
UPF: 10.10.0.1
       |
       v
Data Network


DOWNLINK

Data Network
       |
       v
UPF: 10.10.0.1
       |
       | GTP-U
       | TEID: 0x00000002
       v
gNB: 10.10.0.2
       |
       v
UE: 10.45.0.5
16.3 Verification
Direction
Configured TEID
Captured TEID
Uplink
0x0000896a
0x0000896a
Downlink
0x00000002
0x00000002

Both tunnel identifiers matched.
This provides strong evidence that the UPF was forwarding packets using the tunnel configuration established by the control plane.

17. TECHNICAL OBSERVATIONS
17.1 NGAP Signaling
The gNB and AMF successfully exchanged registration, NAS transport, initial context setup, and PDU session resource setup signaling.
17.2 NAS Security
The capture demonstrated the transition from plain NAS signaling to security-protected NAS signaling.
17.3 PFCP Association
The SMF and UPF established a PFCP association and exchanged heartbeat messages.
17.4 Session Establishment
The UPF accepted PFCP Session Establishment and Session Modification requests.
17.5 Forwarding Rules
The SMF configured four PDRs, three FARs, one QER, and one URR.
17.6 Downlink Forwarding Transition
FAR 1 initially specified buffering and notification behavior.
It was later modified to forward packets toward the gNB.
17.7 Tunnel Identifier Verification
The uplink and downlink GTP-U TEIDs exactly matched the identifiers supplied through PFCP.
17.8 Network Reliability
The final connectivity test achieved:
Packet Loss: 0%

Average RTT: 1.883 ms
These results indicate successful operation of the simulated UE-to-UPF user-plane path during the test.

18. LIMITATIONS
The experiments were conducted using software-based 5G network simulation.
The following limitations should be considered:
No physical 5G radio interface was used.
The UE and gNB were simulated using UERANSIM.
Open5GS and UERANSIM operated on a single Ubuntu host.
RTT measurements reflect the local simulated network rather than over-the-air 5G latency.
The QoS MBR values represent configuration parameters rather than measured throughput.
The ICMP experiment used 20 packets and therefore represents a short connectivity test.
The PFCP capture confirmed rule configuration but did not independently measure QoS enforcement effectiveness.
Detailed NAS cryptographic validation was outside the scope of these packet captures.
The final evidence-folder copy operation requires verification.

19. FINAL CONCLUSION
The experiments performed during Steps 113–124 successfully demonstrated the operation of major control-plane and user-plane mechanisms in a simulated 5G Standalone network.
NGAP packet analysis confirmed signaling between the gNB and AMF.
NAS packet analysis identified registration, authentication, and security-control messages.
PFCP packet analysis demonstrated session establishment, session modification, and configuration of packet detection, forwarding, QoS, and usage-reporting rules.
The UPF accepted both the PFCP Session Establishment and Session Modification requests.
GTP-U packet analysis demonstrated that actual uplink and downlink packets used the tunnel identifiers configured through PFCP.
The final connectivity experiment successfully transmitted 20 ICMP packets from the UE to the UPF tunnel endpoint, with zero packet loss and an average round-trip time of 1.883 ms.
The principal achievement of this experimental phase was the successful verification of the relationship between 5G control-plane session configuration and actual user-plane packet forwarding.
The results provide a foundation for subsequent experiments involving throughput, QoS enforcement, packet delay, traffic analysis, and 5G network performance evaluation.

20. NEXT EXPERIMENTAL PHASE
Step 125 — 5G User-Plane Throughput Measurement
The next phase will use iPerf3 to evaluate TCP data transfer through the simulated 5G user plane.
Planned measurements include:
Uplink throughput
Downlink throughput
Total data transferred
TCP retransmissions
Throughput variation over time
The resulting measurements can be compared with the QoS parameters configured through PFCP.
This will extend the current work from protocol and connectivity verification to quantitative network performance evaluation.

END OF EXPERIMENTAL DOCUMENTATION — PART 3
Covered Steps: 113–124
Experiment Date: 23 November 2026
Next Step: 125 — iPerf3 Throughput Measurement

