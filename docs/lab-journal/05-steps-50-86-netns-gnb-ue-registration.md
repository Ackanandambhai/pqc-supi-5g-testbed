5G STANDALONE NETWORK LABORATORY
Detailed Technical Work Documentation — Steps 50 to 86
Project: Implementation and Troubleshooting of a 5G Standalone Network Using Open5GS and UERANSIM
Work date: 20 November 2026
Documentation date: 23 November 2026
Operating system: Ubuntu Linux
5G Core: Open5GS 2.8.0
RAN simulator: UERANSIM 3.3.0
Scope: Network namespace, virtual Ethernet networking, persistent configuration, AMF/UPF integration, gNB connectivity, UE registration, PDU session testing, and PFCP troubleshooting.

1. INTRODUCTION
This document records the work performed during the implementation and troubleshooting of a simulated 5G Standalone (SA) network.
The laboratory uses Open5GS to implement the 5G Core and UERANSIM to simulate the 5G base station (gNB) and User Equipment (UE).
Both Open5GS and UERANSIM operate on the same Ubuntu machine.
The work documented here focuses on Steps 50–86, culminating in successful gNB connectivity and UE registration, followed by identification of a PFCP configuration mismatch that prevented PDU session establishment.
Record accuracy: Commands explicitly preserved in the earlier documentation are identified as recorded commands. Additional commands are presented as configuration or verification references where the original individual command transcript is unavailable. Recorded output summaries are not represented as verbatim terminal transcripts.
2. OBJECTIVES
The objectives of this work were:
Establish an isolated network environment for UERANSIM.
Configure virtual Ethernet communication between the RAN and 5G Core.
Configure appropriate IP addresses for NGAP and GTP-U communication.
Make the isolated network configuration persistent.
Verify Open5GS network service dependencies.
Establish SCTP connectivity between gNB and AMF.
Complete the NGAP NG Setup procedure.
Register a simulated UE with the 5G Core.
Establish an IPv4 PDU session.
Investigate errors in session establishment.
Identify the root cause of the SMF–UPF communication failure.
3. LABORATORY ENVIRONMENT
3.1 Software components
Component
Software / Configuration
Host operating system
Ubuntu Linux
5G Core
Open5GS 2.8.0
gNB simulator
UERANSIM 3.3.0
UE simulator
UERANSIM 3.3.0
Database
MongoDB
Service management
systemd
Network isolation
Linux network namespace
Network configuration
iproute2
Packet protocols
SCTP, NGAP, NAS, PFCP, GTP-U

3.2 Network parameters
Parameter
Value
Network namespace
ran
Host virtual interface
veth-ran
RAN virtual interface
veth-ran-ns
Host virtual IP
10.10.0.1/24
RAN virtual IP
10.10.0.2/24
Host LAN IP
172.31.132.17
MCC
999
MNC
70
TAC
1
Slice SST
1
Subscriber IMSI
999700000000001
DNN
internet
AMF NGAP endpoint
10.10.0.1:38412
UPF GTP-U endpoint
10.10.0.1:2152
PFCP port
8805

3.3 Logical architecture
                  Ubuntu Host
+--------------------------------------------------+
|                                                  |
|              Open5GS 5G Core                     |
|                                                  |
|     AMF             SMF             UPF          |
|      |               |               |           |
|      | NGAP          | PFCP          | GTP-U     |
|      |               |               |           |
|      +---------------+---------------+           |
|                      |                           |
|              veth-ran                            |
|              10.10.0.1/24                        |
|                      |                           |
|              Virtual Ethernet                    |
|                      |                           |
|  +--------------------------------------------+  |
|  |          Network Namespace: ran            |  |
|  |                                            |  |
|  |       veth-ran-ns                          |  |
|  |       10.10.0.2/24                         |  |
|  |             |                              |  |
|  |         UERANSIM gNB                       |  |
|  |             |                              |  |
|  |         UERANSIM UE                        |  |
|  |                                            |  |
|  +--------------------------------------------+  |
+--------------------------------------------------+
4. STEPS 50–60: RAN NETWORK ISOLATION AND VIRTUAL ETHERNET CONFIGURATION
Date: 20 November 2026
4.1 Purpose
Open5GS and UERANSIM were installed on the same machine.
The network configuration needed to provide separate IP endpoints for the gNB and the 5G Core while allowing communication between them.
A Linux network namespace was used to isolate the RAN network stack.
A virtual Ethernet pair connected the namespace to the host.
4.2 Network namespace configuration
Namespace name:
ran
The namespace provides a separate environment for network interfaces, routing tables, and network sockets.
The intended separation was:
Host namespace:
    Open5GS AMF
    Open5GS SMF
    Open5GS UPF

RAN namespace:
    UERANSIM gNB
    UERANSIM UE
Configuration reference commands
The following commands describe the namespace and interface setup. The original record confirms the resulting configuration but does not preserve every initial command execution.
sudo ip netns add ran
Description: Creates the ran network namespace.
sudo ip link add veth-ran type veth peer name veth-ran-ns
Description: Creates two connected virtual Ethernet interfaces.
sudo ip link set veth-ran-ns netns ran
Description: Moves one end of the virtual Ethernet pair into the RAN namespace.
4.3 IP address configuration
The established IP allocation was:
veth-ran:
    10.10.0.1/24

veth-ran-ns:
    10.10.0.2/24
Configuration reference:
sudo ip addr add 10.10.0.1/24 dev veth-ran

sudo ip link set veth-ran up

sudo ip netns exec ran ip addr add 10.10.0.2/24 dev veth-ran-ns

sudo ip netns exec ran ip link set veth-ran-ns up

sudo ip netns exec ran ip link set lo up
Descriptions:
Assign the host-side virtual address.
Activate the host-side virtual interface.
Assign the namespace-side virtual address.
Activate the namespace-side interface.
Enable loopback networking inside the namespace.
These commands are reference commands for the verified topology, not independently recovered terminal entries for particular step numbers.
4.4 Connectivity verification
Recorded command:
sudo ip netns exec ran ping -c 4 10.10.0.1
Description:
The command sends four ICMP Echo Requests from the RAN namespace to the host virtual interface.
Recorded result:
Namespace-to-host ping successful
The historical record confirms successful connectivity but does not retain the individual ping response lines or RTT statistics.
4.5 Result
The RAN namespace and virtual Ethernet link were operational.
Communication between 10.10.0.2 and 10.10.0.1 was verified.
The resulting isolated network was suitable for connecting the UERANSIM gNB to Open5GS.
5. STEPS 61–72: NETWORK PERSISTENCE AND OPEN5GS INTEGRATION
Date: 20 November 2026
5.1 Problem identified
The ran namespace and virtual Ethernet interfaces had disappeared following a system or network reset.
Linux network namespaces and virtual Ethernet interfaces created manually are not automatically restored after a reboot.
Consequently, the AMF and UPF could start before their required virtual network interface was available.
This could prevent the services from binding to the configured IP addresses.
5.2 Solution implemented
A persistent network setup mechanism was introduced.
The recorded components were:
/usr/local/sbin/setup-5g-network.sh
/etc/systemd/system/5g-network.service
Additional systemd ordering drop-ins were introduced for the AMF and UPF.
5.3 Network setup script
Recorded file:
/usr/local/sbin/setup-5g-network.sh
Purpose:
Restore the network namespace and virtual Ethernet connectivity during system startup.
The script was responsible for the network environment required by the simulated RAN.
The original complete script contents were not preserved in the available daily documentation.
5.4 systemd service
Recorded file:
/etc/systemd/system/5g-network.service
Purpose:
Integrate the network setup process into the Ubuntu startup sequence.
The service was intended to prepare the isolated network before Open5GS AMF and UPF startup.
5.5 Service verification
Recorded command:
sudo systemctl status 5g-network.service
Description:
Displays the systemd unit state, startup information, and recent service messages.
Recorded result:
The persistent network configuration was established, and the namespace-to-host connectivity test succeeded.
The complete systemctl status output was not retained in the historical record.
5.6 AMF and UPF service dependencies
The AMF and UPF required the virtual network to exist before their configured IP addresses could be used.
systemd ordering drop-ins were therefore introduced for these services.
Purpose:
Ensure that the 5G network initialization occurs before the dependent core services start.
5.7 Open5GS AMF configuration
Configuration file:
/etc/open5gs/amf.yaml
Verified NGAP endpoint:
IP address: 10.10.0.1
Port: 38412
Transport: SCTP
The AMF receives NGAP signaling from the gNB over the N2 interface.
5.8 Open5GS UPF configuration
Configuration file:
/etc/open5gs/upf.yaml
Verified GTP-U endpoint:
IP address: 10.10.0.1
Port: 2152
Transport: UDP
The UPF handles user-plane data packets transported through GTP-U.
5.9 Host network preservation
The existing college network and proxy configuration were preserved.
The isolated RAN networking changes were not intended to replace the host's normal default route or interfere with its external network access.
5.10 Result
The isolated network was operational and a startup restoration mechanism was configured.
The AMF and UPF were prepared to communicate with UERANSIM through the virtual network.
6. STEPS 73–79: gNB CONFIGURATION AND NGAP CONNECTION
Date: 20 November 2026
6.1 Objective
Start the simulated gNB inside the RAN namespace and establish connectivity with the Open5GS AMF.
The gNB needed to use the same PLMN, TAC, and supported network slice as the AMF.
6.2 gNB configuration
Configuration file:
~/UERANSIM/config/open5gs-gnb.yaml
Relevant configuration parameters:
mcc: '999'
mnc: '70'
tac: 1

linkIp: 127.0.0.1
ngapIp: 10.10.0.2
gtpIp: 10.10.0.2

amfConfigs:
  - address: 10.10.0.1
    port: 38412

slices:
  - sst: 1
This is a relevant configuration excerpt for the recorded topology, not a verified complete snapshot of the historical YAML file.
Parameter descriptions
mcc and mnc identify the mobile network.
tac identifies the tracking area.
linkIp is used for UERANSIM's simulated radio link communication.
ngapIp is the gNB's local NGAP signaling address.
gtpIp is the gNB's local GTP-U endpoint address.
amfConfigs specifies the AMF connection destination.
slices specifies the supported network slice.
6.3 Starting the gNB
Recorded command:
sudo ip netns exec ran "$HOME/UERANSIM/build/nr-gnb" -c "$HOME/UERANSIM/config/open5gs-gnb.yaml"
Description:
Starts the simulated gNB inside the isolated RAN namespace using the Open5GS-compatible configuration.
The -c argument explicitly supplies the configuration file.
6.4 Observed result
The recorded gNB logs confirmed:
SCTP connection to AMF 10.10.0.1:38412
NG Setup successful
These lines summarize the recorded outcome rather than reproduce the exact original log formatting.
6.5 NGAP communication
The gNB and AMF communicate using NGAP over SCTP.
The connection establishment process includes:
Establishing SCTP connectivity.
Sending the NG Setup Request.
Validating the gNB configuration.
Receiving the NG Setup Response.
A successful NG Setup indicates that the gNB has established its N2 signaling connection to the AMF.
6.6 Result
The simulated gNB connected successfully to the Open5GS AMF.
The NGAP NG Setup procedure completed.
The 5G control-plane connection between the RAN and Core was operational.
7. STEPS 80–85: UE CONFIGURATION, REGISTRATION AND PDU SESSION TESTING
Date: 20 November 2026
7.1 Objective
Start a simulated UE, register it with the 5G Core, and establish an IPv4 PDU session.
7.2 UE configuration
Configuration file:
~/UERANSIM/config/open5gs-ue.yaml
Relevant recorded parameters:
supi: 'imsi-999700000000001'

mcc: '999'
mnc: '70'

protectionScheme: 0

opType: 'OPC'

amf: '8000'

gnbSearchList:
  - 127.0.0.1

sessions:
  - type: 'IPv4'
    apn: 'internet'
    slice:
      sst: 1

configured-nssai:
  - sst: 1

default-nssai:
  - sst: 1
Authentication keys are omitted from this documentation.
The UE configuration must match the subscriber authentication information stored in Open5GS.
7.3 Starting the UE
Recorded command:
sudo ip netns exec ran "$HOME/UERANSIM/build/nr-ue" -c "$HOME/UERANSIM/config/open5gs-ue.yaml"
Description:
Starts the UERANSIM UE inside the RAN namespace.
The UE searches for the configured simulated gNB and initiates the registration process.
7.4 Initial UE connection
The UE selected the configured cell and established simulated RRC signaling with the gNB.
The registration procedure then continued through the gNB toward the AMF.
7.5 Authentication resynchronization
An authentication sequence-number mismatch was observed during the initial registration attempt.
The network performed authentication resynchronization.
After resynchronization, authentication completed and the UE successfully registered.
Recorded result:
UE registration successful
This is a summary of the observed registration result.
7.6 Registration verification
Successful registration established that:
The UE could communicate with the gNB.
The gNB could forward NAS signaling toward the AMF.
The subscriber authentication procedure completed.
The UE was registered with the 5G Core.
However, successful registration does not itself confirm that an IPv4 PDU session or user-plane tunnel is available.
7.7 PDU session establishment attempt
The UE attempted to establish a PDU session with:
DNN: internet
PDU session type: IPv4
Slice SST: 1
The requested session required SMF selection, UPF selection, PFCP session establishment, and user-plane tunnel configuration.
7.8 PDU session error
The UE received:
PDU Session Establishment Reject
Cause: NETWORK_FAILURE
The session was not established.
The UE could register with the network but could not obtain a functioning user-plane data session.
7.9 SMF log inspection
Recorded command:
sudo tail -n 100 /var/log/open5gs/smf.log | grep -iE 'error|warn|fail|pfcp|session|upf'
Description:
Reads recent SMF log messages and filters for session-establishment errors, PFCP communication, UPF association, and warnings.
7.10 Recorded errors
The SMF logs contained the following messages:
No Reponse. Give up!
This error was associated with the PFCP peer at:
127.0.0.7:8805
Additional recorded errors:
No UPFs are PFCP associated that are suited to RR

No associated UPF
7.11 Error analysis
The errors indicated that the SMF did not have a suitable associated UPF.
The SMF requires PFCP connectivity to the UPF to establish a user-plane session.
Without PFCP association, the SMF could not complete the requested session setup.
7.12 Result
UE registration succeeded.
PDU session establishment failed with NETWORK_FAILURE.
The investigation identified PFCP communication as the primary area requiring further diagnosis.
8. STEP 86: SMF–UPF PFCP ADDRESS MISMATCH
Date: 20 November 2026
8.1 Objective
Determine why the SMF could not associate with the UPF.
8.2 Configuration inspection
Recorded command:
sudo grep -A20 -B3 -E '^    pfcp:|^    gtpc:' /etc/open5gs/smf.yaml
Description:
Displays the PFCP and GTP-C sections of the SMF configuration, including surrounding lines.
This allows the configured PFCP server and client addresses to be inspected.
8.3 Observed configuration
The SMF was configured to contact:
PFCP peer:
127.0.0.7:8805
However, the UPF PFCP listener was operating at:
172.31.132.17:8805
8.4 Configuration comparison
Parameter
SMF configuration
UPF listener
PFCP IP
127.0.0.7
172.31.132.17
PFCP port
8805
8805
Address match
No
No

8.5 Root cause
The SMF was sending PFCP messages to an IP address where the UPF was not listening.
Consequently:
The SMF could not complete PFCP association.
No suitable associated UPF was available for the requested session.
The SMF could not establish the required user-plane forwarding rules.
PDU session establishment failed.
The UE received NETWORK_FAILURE.
8.6 Resolution identified
The SMF PFCP client configuration needed to be corrected so that its UPF peer address matched the actual UPF PFCP listener.
The correction was not performed during Step 86.
It was carried out the following day, 21 November 2026, beginning at Step 87.
8.7 Result
The root cause of the PDU session failure was identified as an SMF–UPF PFCP peer address mismatch.
9. END-OF-DAY RESULTS
Date: 20 November 2026
Test
Result
RAN network namespace
Working
Virtual Ethernet connection
Working
Namespace-to-host ping
Successful
Persistent network restoration
Configured
AMF NGAP connection
Successful
SCTP association
Successful
NG Setup
Successful
UE authentication
Successful after resynchronization
UE registration
Successful
PFCP association
Failed
PDU session
Rejected
PDU rejection cause
NETWORK_FAILURE
UE data tunnel
Not yet established
Root cause
PFCP peer address mismatch

10. PROTOCOLS USED
10.1 SCTP
Port: 38412
Purpose: Transport NGAP signaling between the gNB and AMF.
10.2 NGAP
Interface: N2
Purpose: Support gNB-to-AMF control-plane procedures, including NG Setup and UE-associated signaling.
10.3 NAS
Purpose: Carry UE registration, authentication, security, and session-management signaling between the UE and 5G Core.
NAS signaling is transported through the gNB.
10.4 PFCP
Port: UDP 8805
Interface: N4
Purpose: Allow the SMF to control the UPF and establish forwarding rules for PDU sessions.
The PFCP configuration mismatch was the main problem identified during Step 86.
10.5 GTP-U
Port: UDP 2152
Interface: N3
Purpose: Transport encapsulated user-plane packets between the gNB and UPF.
The GTP-U user-plane path was not yet validated at the end of Step 86 because PDU session establishment had failed.
11. TECHNICAL ANALYSIS
The work demonstrates the distinction between successful 5G control-plane registration and successful user-plane session establishment.
The gNB successfully connected to the AMF, and the UE completed registration.
These results confirmed that the simulated RAN and the 5G Core could exchange the required control-plane signaling.
However, the subsequent PDU session establishment procedure failed.
The SMF logs showed that the SMF could not communicate with the UPF over PFCP.
Investigation of the configuration revealed that the SMF was targeting the incorrect PFCP peer address.
This prevented UPF association and the installation of user-plane session rules.
The failure was therefore located in the 5G Core session-management and user-plane control path rather than in initial gNB connectivity or UE registration.
12. WORK PLANNED FOR THE NEXT DAY
Next work date: 21 November 2026
The following tasks were identified:
Back up the existing SMF configuration.
Correct the SMF PFCP peer address.
Restart the SMF service.
Confirm successful SMF–UPF PFCP association.
Retry UE PDU session establishment.
Verify the UE's assigned IPv4 address.
Verify creation of the UE tunnel interface.
Test connectivity to the UPF gateway.
Investigate external connectivity separately.
Capture and analyze GTP-U packets.
These activities formed the continuation beginning with Step 87.
13. FINAL CONCLUSION
Work completed on 20 November 2026, through Step 86:
The isolated RAN network was configured and verified.
A persistent network setup mechanism was established.
Open5GS AMF and UPF network endpoints were integrated with the virtual network.
The UERANSIM gNB successfully established SCTP connectivity and completed NG Setup with the AMF.
The simulated UE successfully completed authentication and 5G registration.
PDU session establishment was attempted but failed with NETWORK_FAILURE.
SMF log analysis and configuration inspection identified a mismatch between the configured PFCP peer and the actual UPF listening address.
The root cause was documented for correction during the next laboratory session.
Overall status at Step 86:
Control-plane registration: SUCCESSFUL
PFCP association: FAILED
PDU session establishment: FAILED
Root cause: IDENTIFIED
Corrective action: PENDING FOR 21 NOVEMBER 2026

14. DOCUMENTATION REFERENCES
Primary historical records:
5G_Lab_Documentation_20_Nov_2026.docx
5G_SA_Lab_Master_Documentation_Through_Step_105.docx
Protocol references:
3GPP TS 38.413 — NGAP
3GPP TS 24.501 — 5G NAS
3GPP TS 29.244 — PFCP
3GPP TS 29.281 — GTP-U
Documentation note: The original daily record preserves the main commands, configurations, errors, and verified outcomes. It does not preserve the full sequence of individually numbered Steps 50–85 or every terminal output. Accordingly, the sections above are grouped by the established work phases, with additional configuration reference commands explicitly distinguished from historically verified commands.
END OF DOCUMENT — STEPS 50–86

