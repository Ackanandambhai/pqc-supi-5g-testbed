5G Standalone Network Implementation — Experimental Documentation (Part 2)
Project: End-to-End 5G SA Network Implementation Using Open5GS and UERANSIM
Platform: Ubuntu Linux
Continuation: Steps 106–112 (following the previous Steps 87–105 documentation)
Implementation: Single-host 5G core, simulated gNB, simulated UE, network namespace, and authenticated college proxy

1. Objective
The objective of this phase was to verify that the simulated 5G User Equipment (UE) could communicate with an external HTTPS server through the Open5GS user plane.
The experiments focused on:
Verifying authenticated proxy configuration.
Testing HTTPS connectivity from the Ubuntu host.
Establishing TCP connectivity from the simulated UE to the proxy.
Accessing an external HTTPS website through the 5G user plane.
Capturing and analyzing GTP-U packets carrying application traffic.
Exporting packet-level evidence to CSV.
Preparing to capture NGAP and NAS control-plane signaling.
2. Existing Network Configuration
The following configuration was established during the previous implementation phase.
Component
Configuration
5G Core
Open5GS 2.8.0
gNB and UE simulator
UERANSIM 3.3.0
Network namespace
ran
UE tunnel interface
uesimtun0
UE IP address
10.45.0.2
UPF tunnel gateway
10.45.0.1
gNB transport IP
10.10.0.2
AMF/UPF transport IP
10.10.0.1
Host external interface
eno1
Host external IP
172.31.132.17
College proxy
172.31.100.14:3128
PLMN
MCC 999, MNC 70
TAC
1
Network slice
SST 1
Data Network Name
internet

The UE had already completed registration and PDU session establishment. GTP-U communication with the UPF gateway was also previously verified.

Step 106 — Verify Proxy Environment Configuration
Objective
Confirm that the Ubuntu system had the required authenticated proxy configuration for accessing external internet services.
Command
env | grep -i proxy | sed -E 's#(https?://)[^/@]+:[^/@]+@#\1***:***@#g'
Observed output
no_proxy=localhost,127.0.0.1,::1
ftp_proxy=http://***:***@172.31.100.14:3128
https_proxy=http://***:***@172.31.100.14:3128
http_proxy=http://***:***@172.31.100.14:3128
Explanation
The environment variables specify the proxy used for HTTP and HTTPS connections. The proxy requires authentication, and credentials were masked before displaying the configuration.
Result
SUCCESS: Authenticated proxy configuration was present.

Step 107 — Verify HTTPS Connectivity from the Ubuntu Host
Objective
Determine whether the host operating system could access an external HTTPS website through the college proxy.
Command
curl -I -L \
--connect-timeout 10 \
--max-time 20 \
https://example.com
Observed output
HTTP/1.1 200 Connection established
HTTP/2 200
Explanation
The proxy accepted the connection and established an HTTPS tunnel. The external website returned a successful HTTP response.
This test verified host connectivity only; it did not yet demonstrate the simulated UE's data path.
Result
SUCCESS: Ubuntu host HTTPS connectivity through the college proxy was verified.

Step 108 — Verify TCP Connectivity from the Simulated 5G UE
Objective
Test whether the simulated UE could establish a TCP connection to the college proxy through its 5G data interface.
Command
sudo ip netns exec ran \
curl --noproxy '*' \
--interface uesimtun0 \
-v \
--connect-timeout 10 \
--max-time 15 \
telnet://172.31.100.14:3128
Observed output
* Trying 172.31.100.14:3128...
* socket successfully bound to interface 'uesimtun0'
* Connected to 172.31.100.14 (172.31.100.14) port 3128
* Time-out
* Closing connection
curl: (28) Time-out
Explanation
The successful interface binding confirmed that the TCP socket used uesimtun0.
The Connected to message confirmed successful TCP connection establishment with the proxy.
The subsequent timeout occurred because the test did not send a complete HTTP proxy request. Therefore, the timeout did not invalidate the successful TCP connection.
Result
SUCCESS: TCP connectivity from the simulated UE to the college proxy was established.

Step 109 — Verify Authenticated HTTPS Internet Access Through the 5G UE
Objective
Verify complete HTTPS application-layer connectivity from the simulated UE to an external website through the authenticated proxy.
Command
sudo -E ip netns exec ran \
curl \
--interface uesimtun0 \
--proxy "$https_proxy" \
--connect-timeout 10 \
--max-time 30 \
--silent \
--show-error \
--output /dev/null \
--write-out '\nHTTP Status: %{http_code}\nRemote IP: %{remote_ip}\nTotal Time: %{time_total}s\n' \
https://example.com
Observed results
Test 1
HTTP Status: 200
Remote IP: 172.31.100.14
Total Time: 0.144921s
Test 2
HTTP Status: 200
Remote IP: 172.31.100.14
Total Time: 0.187123s
Explanation
The command was executed inside the ran namespace, and curl bound its network connection to the simulated UE interface.
The --proxy option selected the authenticated college proxy.
HTTP status 200 demonstrated that the request successfully reached the external HTTPS website and received a successful response.
The reported remote IP was the college proxy, not the destination website, because curl connected to the proxy.
Result
SUCCESS: Authenticated external HTTPS connectivity through the simulated 5G UE was verified in repeated tests.
Measurement limitation: The reported times are end-to-end application request durations. They must not be interpreted as 5G radio latency.

Step 110 — Capture HTTPS Application Traffic Inside GTP-U
Objective
Demonstrate that the successful HTTPS request generated bidirectional GTP-U packets between the simulated gNB and Open5GS UPF.
Commands
sudo -v

sudo rm -f /tmp/5g-https-gtpu.pcap

sudo -n timeout 15 tshark \
-i veth-ran \
-f "udp port 2152" \
-w /tmp/5g-https-gtpu.pcap &

CAPTURE_PID=$!

sleep 2

sudo -E ip netns exec ran \
curl \
--interface uesimtun0 \
--proxy "$https_proxy" \
--connect-timeout 10 \
--max-time 20 \
--silent \
--show-error \
--output /dev/null \
--write-out '\nHTTP Status: %{http_code}\nTotal Time: %{time_total}s\n' \
https://example.com

wait "$CAPTURE_PID"

sudo cp /tmp/5g-https-gtpu.pcap \
"$HOME/5g-https-gtpu.pcap"

sudo chown "$(id -u):$(id -g)" \
"$HOME/5g-https-gtpu.pcap"
Observed output
Capturing on 'veth-ran'

HTTP Status: 200
Total Time: 0.154577s

29
The capture process terminated with exit code 124, which is expected when the timeout utility stops TShark after the configured duration.
Saved evidence
/home/user/5g-https-gtpu.pcap
File size: approximately 11 KB.
Packet analysis command
tshark -r "$HOME/5g-https-gtpu.pcap" \
-Y "gtp && tcp" \
-T fields \
-E header=y \
-E separator=, \
-e frame.number \
-e ip.src \
-e ip.dst \
-e tcp.srcport \
-e tcp.dstport \
-e gtp.teid
Observed packet details
Uplink packet — Frame 1
Outer IP Source:       10.10.0.2
Outer IP Destination:  10.10.0.1
Inner IP Source:       10.45.0.2
Inner IP Destination:  172.31.100.14
TCP Source Port:       46840
TCP Destination Port:  3128
GTP-U TEID:            0x0000b1cd
Downlink packet — Frame 2
Outer IP Source:       10.10.0.1
Outer IP Destination:  10.10.0.2
Inner IP Source:       172.31.100.14
Inner IP Destination:  10.45.0.2
TCP Source Port:       3128
TCP Destination Port:  46840
GTP-U TEID:            0x00000001
Technical explanation
The outer IP addresses identify the gNB–UPF transport endpoints.
The inner IP addresses identify the original TCP communication between the UE and college proxy.
The GTP-U Tunnel Endpoint Identifier (TEID) identifies the receiving tunnel endpoint for the encapsulated user-plane packets.
The observed TEIDs were:
Uplink: 0x0000b1cd
Downlink: 0x00000001
The GTP-U message type was 0xff, representing a G-PDU (user-plane data packet).
Result
SUCCESS: A total of 29 GTP-U packets carrying TCP communication were captured, demonstrating bidirectional 5G user-plane transport during a successful HTTPS request.

Step 111 — Export GTP-U Packet Evidence to CSV
Objective
Create a permanent, machine-readable report containing packet timestamps, addresses, TCP ports, flags, GTP-U message types, and TEIDs.
Command
tshark -r "$HOME/5g-https-gtpu.pcap" \
-Y "gtp && tcp" \
-T fields \
-E header=y \
-E separator=, \
-E quote=d \
-e frame.number \
-e frame.time_relative \
-e ip.src \
-e ip.dst \
-e tcp.srcport \
-e tcp.dstport \
-e tcp.flags \
-e gtp.message \
-e gtp.teid \
> "$HOME/5g-https-gtpu-report.csv"
Verification
ls -lh "$HOME/5g-https-gtpu-report.csv"

tshark -r "$HOME/5g-https-gtpu.pcap" \
-Y "gtp && tcp" \
-T fields -e frame.number | wc -l

head -n 6 "$HOME/5g-https-gtpu-report.csv"
Observed output
-rw-rw-r-- 1 user user 3.3K
/home/user/5g-https-gtpu-report.csv

29
Captured TCP handshake
Frame
TCP flags
Interpretation
1
0x0002
SYN
2
0x0012
SYN-ACK
3
0x0010
ACK
4
0x0018
PSH-ACK

Explanation
Frames 1–3 establish the TCP three-way handshake between the simulated UE and the college proxy.
Frame 4 shows that the UE subsequently transmitted TCP data.
Because these packets were captured within GTP-U, the experiment confirms that TCP connection establishment and subsequent data transfer traversed the simulated 5G user plane.
Result
SUCCESS: A 3.3 KB CSV report containing 29 GTP-U/TCP packet records was generated.
Generated evidence files
~/5g-https-gtpu.pcap
~/5g-https-gtpu-report.csv
These files can be used for Wireshark inspection, experimental analysis, and academic documentation.

Step 112 — Initial NGAP Control-Plane Monitoring
Objective
Determine whether NGAP signaling was observable between the simulated gNB and Open5GS AMF while the network was already connected.
Command
sudo timeout 10 tshark \
-i veth-ran \
-f "sctp port 38412" \
-Y "ngap" \
-T fields \
-e frame.number \
-e ip.src \
-e ip.dst \
-e ngap.procedureCode
Observed output
Capturing on 'veth-ran'
0 packets captured
Explanation
The gNB and UE had already established their connections before the capture started.
NGAP messages are typically generated during signaling events such as UE registration, context setup, and PDU session procedures.
Therefore, no packets during an idle 10-second observation period is not evidence of NGAP failure.
Result
COMPLETED — NO SIGNALING OBSERVED: The monitoring command executed successfully, but no new NGAP packets occurred during the capture interval.
A fresh registration procedure is required to obtain control-plane packet evidence.

3. Verified End-to-End Communication Architecture
                  APPLICATION LAYER
                  HTTPS REQUEST
                        |
                        v
                SIMULATED 5G UE
                 IP: 10.45.0.2
                 Interface: uesimtun0
                        |
                        | TCP
                        | Destination: Proxy:3128
                        v
                  UERANSIM gNB
                  IP: 10.10.0.2
                        |
                        | GTP-U / UDP 2152
                        | Uplink TEID: 0x0000b1cd
                        v
                   Open5GS UPF
                   IP: 10.10.0.1
                        |
                        | Decapsulation
                        | IP forwarding / NAT
                        v
                   Ubuntu Host
                   Interface: eno1
                        |
                        v
                   College Proxy
                 172.31.100.14:3128
                        |
                        | Authenticated HTTPS CONNECT
                        v
                  External Website
                    example.com
                        |
                        | HTTP 200 OK
                        v
                  Return Data Path
                        |
                        v
                   Open5GS UPF
                        |
                        | GTP-U / UDP 2152
                        | Downlink TEID: 0x00000001
                        v
                   UERANSIM gNB
                        |
                        v
                 SIMULATED 5G UE
Architecture clarification: UERANSIM emulates UE and gNB functions. The laboratory does not implement a physical 5G radio link. The GTP-U packet evidence specifically demonstrates the simulated N3 user-plane transport between gNB and UPF.

4. Final Experimental Results
Experiment
Outcome
Authenticated proxy configuration
Successful
Host HTTPS access
Successful
UE-to-proxy TCP connectivity
Successful
UE authenticated HTTPS request
HTTP 200
Bidirectional GTP-U transport
Verified
GTP-U packet capture
29 packets
TCP three-way handshake inside GTP-U
Verified
Uplink/downlink TEIDs
Identified
PCAP preservation
Successful
CSV export
29 records
Passive NGAP capture
No packets during idle interval
Fresh NGAP registration capture
Pending

5. Technical Achievements
The experiments establish the following:
First, the simulated UE successfully communicated with the Open5GS user plane through the configured PDU session.
Second, TCP connectivity to the college proxy was established using the UE's assigned tunnel interface.
Third, authenticated HTTPS communication succeeded, with repeated HTTP 200 responses from an external website.
Fourth, the Wireshark/TShark capture verified that both uplink and downlink TCP packets were encapsulated in GTP-U between the gNB and UPF.
Fifth, the packet capture identified the TCP three-way handshake, tunnel endpoints, TEIDs, and user-plane packet flow.
Finally, the experiment generated reusable PCAP and CSV evidence suitable for technical reporting and further protocol analysis.
6. Limitations
The following limitations should be acknowledged in academic reporting:
The experiment uses UERANSIM rather than physical UE and gNB radio hardware.
Internet access depends on the college's authenticated HTTP/HTTPS proxy.
Direct external ICMP responses were not available during earlier tests.
The observed HTTPS request duration is not a direct measurement of radio access latency.
NGAP and NAS signaling were not captured during the idle observation period.
The packet capture demonstrates TCP and GTP-U transport; it does not expose encrypted HTTPS application content.
7. Final Conclusion
The experimental implementation successfully demonstrated end-to-end application connectivity through a simulated 5G Standalone network using Open5GS and UERANSIM.
A simulated UE with IP address 10.45.0.2 established a TCP connection to the authenticated college proxy and successfully retrieved an external HTTPS response.
TShark captured 29 GTP-U packets during the experiment. Analysis confirmed bidirectional TCP traffic, the TCP three-way handshake, the uplink and downlink GTP-U tunnel identifiers, and successful packet delivery between the simulated gNB and UPF.
The results provide reproducible evidence that the 5G user-plane configuration supports real application traffic.
Overall status: Steps 106–111 successfully completed; Step 112 monitoring completed with no new signaling observed.

8. Next Experimental Phase — Step 113
Planned objective: Capture the complete 5G control-plane signaling sequence during fresh UE registration.
The next phase will investigate:
NGAP Initial UE Message.
NAS Registration Request and Registration Accept.
NAS Authentication Request and Response.
NAS Security Mode procedures.
Initial Context Setup.
PDU Session Resource Setup.
PFCP session establishment and modification signaling.
Current status: Planned; no fresh registration capture results have been supplied yet.
Successful completion will allow the project to present both control-plane and user-plane evidence for the Open5GS + UERANSIM 5G SA implementation.

End of Documentation — Part 2 (Steps 106–112)

