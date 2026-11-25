5G STANDALONE NETWORK IMPLEMENTATION
EXPERIMENTAL DOCUMENTATION — PART 4
TCP Uplink and Downlink Throughput Measurement Using iPerf3
Experiment Date: 23 November 2026
Operating System: Ubuntu Linux
5G Core Network: Open5GS 2.8.0
Radio Access Network Simulator: UERANSIM
Network Architecture: 5G Standalone (SA)
Performance Measurement Tool: iPerf3
Document Coverage: Steps 125–126
Previous Documentation: Part 3 — Steps 113–124

1. INTRODUCTION
This document describes the experimental work performed during Steps 125–126 of the Open5GS and UERANSIM 5G Standalone network implementation.
The previous experimental phase successfully demonstrated:
UE registration and NAS signaling.
NGAP communication between the gNB and AMF.
PFCP association between the SMF and UPF.
PFCP session establishment and modification.
Configuration of PDR, FAR, QER, and URR rules.
GTP-U tunnel establishment and TEID verification.
Bidirectional user-plane communication.
UE-to-UPF connectivity with zero packet loss.
After verifying these functions, the next objective was to evaluate the data-transfer performance of the simulated 5G network.
The iPerf3 tool was selected to measure TCP throughput in both uplink and downlink directions.
The experiments were conducted using the established PDU session between the simulated UE and Open5GS UPF.

2. OBJECTIVES
The main objectives of Steps 125–126 were:
Install and configure iPerf3.
Establish an iPerf3 server on the UPF-side tunnel interface.
Measure TCP uplink throughput from UE to UPF.
Measure TCP downlink throughput from UPF to UE.
Record total data transfer and TCP retransmissions.
Compare uplink and downlink performance.
Compare measured throughput against configured PFCP maximum bit rates.
Save experimental results for future analysis and documentation.

3. EXPERIMENTAL NETWORK CONFIGURATION
3.1 Network Components
Component
Interface
IP Address
Simulated UE
uesimtun0
10.45.0.5
UERANSIM gNB
GTP-U interface
10.10.0.2
Open5GS UPF
GTP-U interface
10.10.0.1
Open5GS UPF
ogstun
10.45.0.1
Open5GS SMF
PFCP interface
127.0.0.4
Open5GS UPF
PFCP interface
172.31.132.17

3.2 Network Parameters
Parameter
Configuration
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
GTP-U Port
UDP 2152
PFCP Port
UDP 8805
iPerf3 Port
TCP 5201
UE Tunnel MTU
1400 bytes
UPF Tunnel MTU
1400 bytes

3.3 Network Architecture
                    5G USER PLANE

                     UERANSIM UE
                      10.45.0.5
                          |
                          |
                    uesimtun0
                          |
                          |
                    Simulated RAN
                          |
                          v
                     UERANSIM gNB
                      10.10.0.2
                          |
                          |
                   GTP-U Encapsulation
                     UDP Port 2152
                          |
                          v
                     Open5GS UPF
                      10.10.0.1
                          |
                          |
                   GTP-U Decapsulation
                          |
                          v
                     UPF ogstun
                      10.45.0.1
                          |
                          |
                     iPerf3 Server
                      TCP Port 5201
The iPerf3 client was executed inside the ran network namespace.
The iPerf3 server was executed on the Ubuntu host and bound to the UPF tunnel address.

4. STEP 125.1 — INSTALLATION AND VERIFICATION OF IPERF3
Date: 23 November 2026
4.1 Objective
To install iPerf3 for measuring TCP throughput through the simulated 5G network.
iPerf3 is a network performance measurement tool that can generate TCP or UDP traffic and report throughput, transfer volume, and related performance metrics.
4.2 Installation Command
sudo apt update

sudo apt install -y iperf3
4.3 Installation Configuration Prompt
During installation, Ubuntu displayed the following configuration dialog:
Configuring iperf3

Choose this option if Iperf3 should start
automatically as a daemon, now and at boot time.

Start Iperf3 as a daemon automatically?

             <Yes>       <No>
The selected option was:
<No>
4.4 Explanation
The automatic daemon option was disabled because the throughput experiments required manual control over the iPerf3 server.
This configuration provides the following advantages:
The server runs only when required.
Unnecessary background services are avoided.
The server can be started with a specific IP address and port.
The experiment can be repeated under controlled conditions.
4.5 Installation Verification
Command:
iperf3 --version
This command displays the installed iPerf3 version.
The exact version output was not recorded in the shared terminal results.
However, the subsequent successful iPerf3 experiments confirm that the tool was installed and operational.
4.6 Result
Status: SUCCESS
iPerf3 was successfully installed and used for network performance testing.

5. STEP 125.2 — START THE IPERF3 SERVER
Date: 23 November 2026
5.1 Objective
To configure an iPerf3 server on the UPF-side tunnel interface.
The server was bound to the IP address:
10.45.0.1
This address belongs to the Open5GS UPF ogstun interface.
5.2 Command
Executed in Terminal 1:
iperf3 -s -B 10.45.0.1 -p 5201
5.3 Command Explanation
Option
Description
iperf3
Launches iPerf3
-s
Starts server mode
-B 10.45.0.1
Binds the server to the UPF tunnel IP
-p 5201
Configures TCP port 5201

5.4 Expected Server Output
-----------------------------------------------------------
Server listening on 5201
-----------------------------------------------------------
The server was kept running during the throughput experiments.
The exact server-terminal output was not provided, but the successful client connections confirmed that the server was reachable.
5.5 Result
Status: SUCCESS
The iPerf3 server accepted connections from the simulated UE.

6. STEP 125.3 — MEASURE 5G UPLINK TCP THROUGHPUT
Date: 23 November 2026
Experiment Time: Approximately 17:23 IST
6.1 Objective
To measure TCP throughput from the simulated UE to the UPF-side iPerf3 server.
The traffic direction was:
UE → gNB → UPF → iPerf3 Server
6.2 Command
Executed in Terminal 2:
sudo ip netns exec ran \
iperf3 -c 10.45.0.1 \
-B 10.45.0.5 \
-p 5201 \
-t 20 \
-i 1 \
| tee "$HOME/5g-uplink-throughput.txt"
6.3 Command Explanation
Command / Option
Purpose
sudo
Execute with administrator privileges
ip netns exec ran
Run the command inside the RAN network namespace
iperf3
Start the performance measurement tool
-c 10.45.0.1
Connect to the UPF-side server
-B 10.45.0.5
Bind the client to the UE tunnel IP
-p 5201
Use TCP port 5201
-t 20
Run the test for 20 seconds
-i 1
Display results every second
tee
Display and save the output

6.4 Explanation of IP Addresses
10.45.0.5 — UE IP Address
This address was dynamically assigned to the simulated UE during PDU session establishment.
Interface:
uesimtun0
Function:
Source IP address for uplink traffic
10.45.0.1 — UPF Tunnel IP Address
This address belongs to the Open5GS UPF tunnel interface.
Interface:
ogstun
Function:
Destination IP address for uplink traffic
10.10.0.2 — gNB GTP-U Address
This address is used by the gNB for GTP-U communication.
It is not explicitly included in the iPerf3 command.
10.10.0.1 — UPF GTP-U Address
This address is used by the UPF for GTP-U communication with the gNB.
The distinction between 10.45.0.1 and 10.10.0.1 is important.
The first address is associated with the UPF's UE-facing tunnel network.
The second address is the UPF's GTP-U endpoint on the N3 user-plane interface.
6.5 Actual Connection Output
Connecting to host 10.45.0.1, port 5201

[  5] local 10.45.0.5 port 46537
connected to 10.45.0.1 port 5201
This confirmed that the simulated UE successfully established a TCP connection to the iPerf3 server.
6.6 Actual Uplink Throughput Results
Time Interval (seconds)
Transfer (MBytes)
Throughput (Mbps)
Retransmissions
0–1
92.4
774
48
1–2
93.6
785
55
2–3
93.6
785
61
3–4
95.2
799
85
4–5
94.6
794
35
5–6
93.8
786
44
6–7
91.5
768
63
7–8
91.1
764
44
8–9
89.5
751
71
9–10
94.0
789
85
10–11
93.1
781
25
11–12
94.1
790
53
12–13
94.0
789
54
13–14
94.8
795
40
14–15
93.5
784
55
15–16
93.8
786
55
16–17
92.4
775
51
17–18
93.4
783
58
18–19
91.4
767
87
19–20
92.4
775
81

6.7 Actual Final Uplink Output
[ ID] Interval           Transfer     Bitrate         Retr

[  5] 0.00-20.00 sec 1.82 GBytes 781 Mbits/sec 1150 sender

[  5] 0.00-20.00 sec 1.82 GBytes 781 Mbits/sec      receiver
6.8 Uplink Performance Summary
Parameter
Measured Value
Test duration
20 seconds
Total data transferred
1.82 GBytes
Sender throughput
781 Mbps
Receiver throughput
781 Mbps
Minimum one-second throughput
751 Mbps
Maximum one-second throughput
799 Mbps
TCP retransmissions
1,150

6.9 Interpretation
The experiment successfully transferred approximately 1.82 GBytes of TCP data from the simulated UE to the UPF-side server.
The measured average uplink throughput was 781 Mbps.
The one-second throughput values ranged from 751 Mbps to 799 Mbps.
The sender reported 1,150 TCP retransmissions during the test.
TCP retransmissions can occur due to packet loss, congestion, reordering, or processing limitations.
The retransmission count alone does not identify the underlying cause.
6.10 Result
Status: SUCCESS
Measured uplink throughput:
781 Mbps

7. STEP 125.4 — MEASURE 5G DOWNLINK TCP THROUGHPUT
Date: 23 November 2026
Experiment Time: Approximately 17:31 IST
7.1 Objective
To measure TCP throughput from the UPF-side server to the simulated UE.
The traffic direction was:
iPerf3 Server → UPF → gNB → UE
7.2 Command
echo "=== STEP 125.4: DOWNLINK THROUGHPUT TEST ==="

sudo ip netns exec ran \
iperf3 -c 10.45.0.1 \
-B 10.45.0.5 \
-p 5201 \
-t 20 \
-i 1 \
-R \
| tee "$HOME/5g-downlink-throughput.txt"
7.3 Explanation of Reverse Mode
The additional option was:
-R
This enables reverse mode.
In normal mode, the iPerf3 client sends data to the server.
In reverse mode, the iPerf3 server sends data to the client.
Therefore:
Normal Mode:

UE → UPF


Reverse Mode:

UPF → UE
The UE still initiates the TCP connection, but the bulk data flows from the server to the client.
7.4 Actual Connection Output
=== STEP 125.4: DOWNLINK THROUGHPUT TEST ===

Connecting to host 10.45.0.1, port 5201

Reverse mode, remote host 10.45.0.1 is sending

[  5] local 10.45.0.5 port 56313
connected to 10.45.0.1 port 5201
7.5 Actual Downlink Throughput Results
Time Interval (seconds)
Transfer (MBytes)
Throughput (Mbps)
0–1
79.6
668
1–2
82.6
693
2–3
81.6
685
3–4
81.6
685
4–5
81.9
687
5–6
82.6
693
6–7
81.8
686
7–8
82.8
694
8–9
82.2
690
9–10
84.0
705
10–11
81.5
684
11–12
82.4
691
12–13
84.2
707
13–14
84.2
707
14–15
83.4
699
15–16
83.8
703
16–17
82.1
689
17–18
82.0
688
18–19
84.5
709
19–20
79.1
664

7.6 Actual Final Downlink Output
[ ID] Interval           Transfer     Bitrate         Retr

[  5] 0.00-20.00 sec 1.61 GBytes 692 Mbits/sec 1502 sender

[  5] 0.00-20.00 sec 1.61 GBytes 691 Mbits/sec      receiver

iperf Done.
7.7 Downlink Performance Summary
Parameter
Measured Value
Test duration
20 seconds
Total data transferred
1.61 GBytes
Sender throughput
692 Mbps
Receiver throughput
691 Mbps
Minimum one-second throughput
664 Mbps
Maximum one-second throughput
709 Mbps
TCP retransmissions
1,502

7.8 Interpretation
The downlink test successfully transferred approximately 1.61 GBytes of TCP data.
The receiver-reported throughput was 691 Mbps.
The sender-reported throughput was 692 Mbps.
The small difference between sender and receiver throughput is consistent with differences in measurement timing and reporting.
The sender reported 1,502 TCP retransmissions.
The retransmission count was higher than that observed during the uplink experiment.
Further packet-level analysis would be required to determine the cause.
7.9 Result
Status: SUCCESS
Measured downlink throughput:
691 Mbps

8. COMPARISON OF UPLINK AND DOWNLINK THROUGHPUT
8.1 Experimental Comparison
Parameter
Uplink
Downlink
Test duration
20 seconds
20 seconds
Data transferred
1.82 GBytes
1.61 GBytes
Sender throughput
781 Mbps
692 Mbps
Receiver throughput
781 Mbps
691 Mbps
Minimum interval throughput
751 Mbps
664 Mbps
Maximum interval throughput
799 Mbps
709 Mbps
TCP retransmissions
1,150
1,502

8.2 Throughput Difference
The throughput difference was calculated using receiver-reported values.
Formula:
Throughput Difference = Uplink Throughput − Downlink Throughput
Calculation:
781 − 691 = 90 Mbps
Result:
The uplink throughput exceeded the downlink throughput by 90 Mbps.
8.3 Percentage Difference
Formula:
Percentage Reduction = [(Uplink − Downlink) / Uplink] × 100
Calculation:
[(781 − 691) / 781] × 100
= 11.52%
Result:
The downlink throughput was approximately 11.52% lower than the uplink throughput.
8.4 Retransmission Comparison
Uplink retransmissions:
1150
Downlink retransmissions:
1502
Difference:
1502 − 1150 = 352
The downlink test recorded 352 more TCP retransmissions than the uplink test.
This indicates different TCP retransmission behavior during the two tests.
However, it does not prove that retransmissions alone caused the throughput difference.

9. COMPARISON WITH PFCP QoS CONFIGURATION
9.1 Previously Verified QoS Parameters
During Step 121, the PFCP Session Establishment Request contained the following QER configuration:
QER ID: 1

UL MBR: 1000000 kbps

DL MBR: 1000000 kbps

QFI: 1
These values correspond to configured maximum bit rates of:
Uplink MBR: 1000 Mbps

Downlink MBR: 1000 Mbps
9.2 Uplink Comparison
Configured uplink MBR:
1000 Mbps
Measured uplink throughput:
781 Mbps
Calculation:
(781 / 1000) × 100 = 78.1%
Result:
Measured uplink throughput was 78.1% of the configured uplink MBR.
9.3 Downlink Comparison
Configured downlink MBR:
1000 Mbps
Measured downlink throughput:
691 Mbps
Calculation:
(691 / 1000) × 100 = 69.1%
Result:
Measured downlink throughput was 69.1% of the configured downlink MBR.
9.4 Summary
Parameter
Uplink
Downlink
Configured MBR
1000 Mbps
1000 Mbps
Measured throughput
781 Mbps
691 Mbps
Throughput / MBR
78.1%
69.1%

9.5 Interpretation
Both measured throughput values were below the configured maximum bit rates.
However, this observation alone does not establish that the QER rate limits were enforced.
The observed throughput may also depend on:
CPU processing capacity.
UERANSIM implementation overhead.
Open5GS UPF processing.
GTP-U encapsulation and decapsulation.
Linux network stack behavior.
TCP congestion control.
Socket buffering and packet scheduling.
Additional experiments would be required to isolate these factors.

10. STEP 126 — VERIFY AND PRESERVE THROUGHPUT RESULTS
Date: 23 November 2026
Experiment Time: Approximately 17:41 IST
10.1 Objective
To verify that the uplink and downlink throughput results were saved correctly and to preserve copies in the project evidence directory.
10.2 Verification Command
echo "=== STEP 126: VERIFY THROUGHPUT RESULTS ==="

echo
echo "=== UPLINK RESULTS ==="

grep -E "sender|receiver" \
"$HOME/5g-uplink-throughput.txt"

echo
echo "=== DOWNLINK RESULTS ==="

grep -E "sender|receiver" \
"$HOME/5g-downlink-throughput.txt"

echo
echo "=== VERIFY RESULT FILES ==="

ls -lh \
"$HOME/5g-uplink-throughput.txt" \
"$HOME/5g-downlink-throughput.txt"
10.3 Actual Verification Output
=== STEP 126: VERIFY THROUGHPUT RESULTS ===

=== UPLINK RESULTS ===

[  5]   0.00-20.00  sec  1.82 GBytes   781 Mbits/sec  1150             sender
[  5]   0.00-20.00  sec  1.82 GBytes   781 Mbits/sec                  receiver

=== DOWNLINK RESULTS ===

[  5]   0.00-20.00  sec  1.61 GBytes   692 Mbits/sec  1502             sender
[  5]   0.00-20.00  sec  1.61 GBytes   691 Mbits/sec                  receiver
10.4 Original Result Files
Actual output:
-rw-rw-r-- 1 user user 1.9K Nov 23 17:31
/home/user/5g-downlink-throughput.txt

-rw-rw-r-- 1 user user 2.0K Nov 23 17:23
/home/user/5g-uplink-throughput.txt
Both result files were successfully created.
10.5 Evidence Preservation
The files were copied to the project evidence directory.
Commands:
mkdir -p "$HOME/5G _work proof"

cp "$HOME/5g-uplink-throughput.txt" \
"$HOME/5G _work proof/"

cp "$HOME/5g-downlink-throughput.txt" \
"$HOME/5G _work proof/"
10.6 Evidence Verification
Command:
ls -lh "$HOME/5G _work proof/"*throughput*
Actual output:
-rw-rw-r-- 1 user user 1.9K Nov 23 17:41
/home/user/5G _work proof/5g-downlink-throughput.txt

-rw-rw-r-- 1 user user 2.0K Nov 23 17:41
/home/user/5G _work proof/5g-uplink-throughput.txt
10.7 Verified Evidence Files
Filename
Size
Status
5g-uplink-throughput.txt
2.0 KB
SAVED
5g-downlink-throughput.txt
1.9 KB
SAVED

Evidence directory:
/home/user/5G _work proof/
10.8 Result
Status: SUCCESS
Both throughput result files were verified and successfully preserved.

11. COMPLETE RESULTS — STEPS 125–126
Step
Experiment
Result
Status
125.1
iPerf3 installation
Tool operational
SUCCESS
125.2
iPerf3 server configuration
Server reachable
SUCCESS
125.3
Uplink throughput
781 Mbps
SUCCESS
125.4
Downlink throughput
691 Mbps
SUCCESS
126
Evidence verification
Both files preserved
SUCCESS


12. COMBINED RESULTS FROM PREVIOUS EXPERIMENTS
The following table combines the most important results from Steps 113–126.
Experiment
Actual Result
NGAP signaling
Successfully captured
NAS authentication signaling
Successfully decoded
NAS security header analysis
Completed
PFCP association
Established
PFCP session establishment
Accepted
PFCP session modification
Accepted
PDR configuration
4 PDRs
FAR configuration
3 FARs
QER configuration
1 QER
URR configuration
1 URR
Uplink GTP-U TEID
0x0000896a
Downlink GTP-U TEID
0x00000002
UE-to-UPF packet loss
0%
UE-to-UPF average RTT
1.883 ms
Uplink TCP throughput
781 Mbps
Downlink TCP throughput
691 Mbps
Uplink TCP retransmissions
1150
Downlink TCP retransmissions
1502


13. TECHNICAL DISCUSSION
13.1 Successful User-Plane Data Transfer
The experiments confirmed that the simulated UE could transmit and receive TCP data through the established 5G PDU session.
The iPerf3 client was bound to the UE tunnel IP address, while the server was bound to the UPF tunnel IP address.
This configuration allowed traffic to traverse the simulated UE, gNB, and UPF user-plane path.
13.2 Uplink and Downlink Performance
The measured uplink throughput was 781 Mbps.
The measured downlink throughput was 691 Mbps.
The uplink performed approximately 13.0% higher than the downlink when the difference is expressed relative to the downlink value.
Alternatively, the downlink was approximately 11.52% lower than the uplink when the difference is expressed relative to the uplink value.
Both statements describe the same 90 Mbps difference using different reference values.
13.3 TCP Retransmissions
The uplink test recorded 1,150 TCP retransmissions.
The downlink test recorded 1,502 TCP retransmissions.
The higher downlink retransmission count may be associated with packet drops, buffering, congestion-control behavior, or software processing limitations.
The cause cannot be determined from iPerf3 summary statistics alone.
13.4 Software-Based Network Performance
The measured throughput values represent the performance of the simulated network running on the Ubuntu host.
The experiment does not include a physical radio interface.
Therefore, the measurements should not be interpreted as commercial 5G radio throughput.
13.5 Relationship Between PFCP and Throughput
The previous PFCP experiments confirmed the configuration of forwarding rules and maximum bit rates.
The throughput experiments demonstrated that the established user-plane path was capable of transferring TCP data at hundreds of megabits per second.
Together, these experiments connect 5G session configuration, packet forwarding, and application-level data-transfer performance.

14. EXPERIMENTAL LIMITATIONS
The following limitations apply:
The network used simulated UE and gNB components.
All major network functions operated on a single Ubuntu host.
No physical 5G radio hardware was involved.
The throughput measurements used TCP rather than UDP.
Each throughput test lasted 20 seconds.
The experiments used a single TCP stream.
TCP retransmissions were observed but their causes were not isolated.
The experiments did not independently verify enforcement of PFCP maximum bit rates.
The measurements were not repeated across multiple independent trials.
CPU utilization and system resource consumption were not measured during these tests.
These limitations should be considered when interpreting the performance results.

15. FINAL CONCLUSION
The experiments performed during Steps 125–126 successfully demonstrated TCP throughput measurement and experimental evidence preservation in the Open5GS and UERANSIM 5G Standalone network.
The iPerf3 server was configured on the UPF tunnel address, and the iPerf3 client was executed inside the UE network namespace.
The uplink experiment successfully transferred approximately 1.82 GBytes of TCP data over 20 seconds, achieving a receiver-reported throughput of 781 Mbps.
The downlink experiment successfully transferred approximately 1.61 GBytes of TCP data over 20 seconds, achieving a receiver-reported throughput of 691 Mbps.
The uplink throughput exceeded the downlink throughput by 90 Mbps.
TCP retransmissions were observed in both directions, with 1,150 retransmissions in the uplink test and 1,502 in the downlink test.
Both experimental result files were verified and preserved in the project evidence directory.
The principal achievement of this experimental phase was the successful measurement and comparison of uplink and downlink TCP throughput through the simulated 5G user plane.
Together with the previous NGAP, NAS, PFCP, GTP-U, and connectivity experiments, these results demonstrate an operational end-to-end simulated 5G SA environment suitable for further protocol analysis and controlled performance evaluation.

16. NEXT EXPERIMENTAL PHASE
Step 127 — TCP Retransmission and Packet-Level Performance Analysis
The next experiment will investigate TCP behavior using TShark and Wireshark.
The planned analysis includes:
Capturing TCP traffic during an iPerf3 experiment.
Identifying TCP retransmissions.
Examining duplicate acknowledgments.
Analyzing TCP sequence and acknowledgment behavior.
Comparing packet-level observations with iPerf3 retransmission statistics.
Investigating possible causes of throughput differences.
This will extend the project from throughput measurement to detailed transport-layer performance analysis.

END OF EXPERIMENTAL DOCUMENTATION — PART 4
Covered Steps: 125–126
Experiment Date: 23 November 2026
Next Step: 127 — TCP Retransmission Analysis

