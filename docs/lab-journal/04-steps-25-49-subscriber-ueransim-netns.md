5G Core Network Setup Using Open5GS and UERANSIM
Continuation of Previous Documentation
Documentation period: 10 October 2026 – 19 November 2026
Environment Details
Component
Configuration
Operating System
Ubuntu 24.04.5 LTS
Kernel
6.8.0-146-generic
Open5GS
2.8.0
MongoDB
8.0.32
UERANSIM
GitHub source build
Web Browser
Firefox
WebUI Port
9999
AMF NGAP Port
38412
UPF GTP-U Port
2152
MCC
999
MNC
70
TAC
1
SST
1
DNN
internet


Part 8: Open5GS WebUI Administrator Password Troubleshooting
Step 25: Open the Open5GS WebUI
Open Firefox and navigate to:
http://localhost:9999
Log in using the administrator account.
Navigate to:
Account → Change Password
Attempt to change the administrator password using the WebUI.
Problem encountered:
The page became stuck after clicking Save.
The same issue occurred in:
Firefox Private Browsing.
Normal Firefox browsing.
Therefore, Private Browsing was not the apparent cause.
Step 26: Inspect the WebUI browser error
Open Firefox Developer Tools:
F12
Select the Console tab.
The following error appeared:
Uncaught DOMException:
The operation failed for an operation-specific reason
The error persisted during the password-change investigation.
The exact JavaScript source responsible for this error was not identified.
Step 27: Change the administrator password directly through Node.js
Instead of continuing to use the stuck WebUI form, the administrator password was updated through the existing Open5GS account model.
The procedure used:
Node.js.
Mongoose.
The Open5GS account model.
MongoDB database named open5gs.
Command used:
read -rsp "New admin password: " NEWPASS
printf '\n'
read -rsp "Confirm new password: " CONFIRM
printf '\n'

if [ -z "$NEWPASS" ] || [ "$NEWPASS" != "$CONFIRM" ]; then
    echo "Passwords are empty or do not match. No changes made."
else
    cd /usr/lib/node_modules/open5gs &&
    NEW_ADMIN_PASSWORD="$NEWPASS" /usr/bin/node -e '
const mongoose = require("mongoose");
const Account = require("./server/models/account");

(async () => {
  try {
    await mongoose.connect("mongodb://127.0.0.1/open5gs");

    const account = await Account.findOne({ username: "admin" });
    if (!account) throw new Error("Admin account not found");

    await new Promise((resolve, reject) => {
      account.setPassword(process.env.NEW_ADMIN_PASSWORD, err =>
        err ? reject(err) : resolve()
      );
    });

    await account.save();
    console.log("Administrator password updated successfully.");
  } catch (err) {
    console.error("Password update failed:", err.message);
    process.exitCode = 1;
  } finally {
    await mongoose.disconnect().catch(() => {});
  }
})();
'
fi

unset NEWPASS CONFIRM
Explanation:
Accepts the new password through a hidden terminal prompt.
Requests password confirmation.
Checks whether both passwords match.
Connects to MongoDB.
Locates the administrator account.
Uses the account model's setPassword() method.
Saves the updated account.
Disconnects from MongoDB.
Successful output:
Administrator password updated successfully.
Result: Password update completed successfully.
Step 28: Verify administrator login
After the password update:
Open http://localhost:9999.
Log out of the WebUI.
Log in again using username admin.
Enter the newly configured password.
Result: The password-update operation succeeded.
The browser-side DOMException was not independently resolved. The direct account-model update provided a workaround.

Part 9: Open5GS Subscriber Configuration
Step 29: Open the Subscriber section
Navigate to:
Open5GS WebUI → Subscriber
Select the option to add a subscriber.
A subscriber profile is required for UERANSIM to authenticate the simulated UE with the 5G Core.
Step 30: Configure subscriber identity and authentication
The following test subscriber information was prepared:
Parameter
Value
IMSI
999700000000001
MCC
999
MNC
70
Authentication Key (K)
465B5CE8B199B49FAA5F0A2EE238A6BC
Operator Code (OPc)
E8ED289DEBA952E4283B54E88E6183CA
AMF authentication field
8000

These are test credentials for the simulated UE.
Important: The AMF authentication field 8000 is different from the Open5GS AMF network function.
Step 31: Configure Network Slice
The subscriber slice was configured as follows:
Parameter
Value
SST
1
SD
Unset
Default indicator
Enabled, if available

SST 1 represents the default slice used in this lab.
Step 32: Configure Session Information
The subscriber Session Configuration was prepared using these values:
Parameter
Value
Capability
Disabled, if mandatory and not already configured
Vulnerability
Disabled, if mandatory and not already configured
Session-AMBR Downlink
1 Gbps
Session-AMBR Uplink
1 Gbps
UE IPv4 Address
Leave blank
UE IPv6 Address
Leave blank
SMF IPv4 Address
Leave blank
SMF IPv6 Address
Leave blank
DNN/APN
internet
Session Type
IPv4

Explanation:
Session-AMBR defines the aggregate maximum bit rate for the subscriber session.
Leaving the UE address fields blank allows dynamic IP allocation.
IPv4 was selected for the initial lab setup.
The subscriber's DNN must match the UE configuration.
Status: Subscriber parameters were prepared for the Open5GS WebUI. The subsequent UE configuration uses the same subscriber identity and authentication credentials.

Part 10: UERANSIM Installation
Step 33: Install UERANSIM dependencies
UERANSIM is used to simulate:
5G User Equipment (UE).
5G gNodeB (gNB).
Before compiling UERANSIM, the required development packages were installed.
Command:
sudo apt update

sudo apt install -y git cmake make gcc g++ libsctp-dev lksctp-tools iproute2 libssl-dev
Installed package versions and status:
Package
Status
Git
Already installed
Make
Already installed
GCC
Already installed
G++
Already installed
IPRoute2
Already installed
OpenSSL development libraries
Already installed
CMake
Installed
libsctp-dev
Installed
lksctp-tools
Installed

CMake version installed through Ubuntu:
3.28.3
Result: All required build dependencies were installed successfully.
Note: The reference installation procedure suggested installing CMake through Snap. However, this was unnecessary because the Ubuntu repository provided CMake 3.28.3, which satisfies the UERANSIM build requirement.
Step 34: Download UERANSIM source code
UERANSIM was downloaded from its official GitHub repository.
Command:
git clone https://github.com/aligungr/UERANSIM.git
Repository:
https://github.com/aligungr/UERANSIM
Successful output:
Cloning into 'UERANSIM'...
Receiving objects: 100%
Resolving deltas: 100%
Result: Source code downloaded successfully into:
~/UERANSIM
Step 35: Compile UERANSIM
Navigate to the repository directory and compile the source code.
Command:
cd ~/UERANSIM && make -j4
Explanation:
cd ~/UERANSIM: Opens the UERANSIM source directory.
make: Starts compilation.
-j4: Allows up to four parallel compilation jobs.
Result: UERANSIM compiled successfully.
The build generated the executables required to simulate the 5G gNB and UE.
Expected executable locations:
~/UERANSIM/build/nr-gnb
~/UERANSIM/build/nr-ue
Step 36: Identify UERANSIM configuration files
Command:
ls -1 ~/UERANSIM/config
Output:
custom-gnb.yaml
custom-ue.yaml
free5gc-gnb.yaml
free5gc-ue.yaml
open5gs-gnb.yaml
open5gs-ue.yaml
For this lab, the Open5GS example configuration files were selected:
open5gs-gnb.yaml
open5gs-ue.yaml

Part 11: Configure the UERANSIM gNB
Step 37: Inspect the gNB configuration
Command:
cat ~/UERANSIM/config/open5gs-gnb.yaml
The original configuration contained:
mcc: '999'
mnc: '70'

nci: '0x000000010'
idLength: 32
tac: 1

linkIp: 127.0.0.1
ngapIp: 127.0.0.1
gtpIp: 127.0.0.1

amfConfigs:
  - address: 127.0.0.5
    port: 38412

slices:
  - sst: 1

ignoreStreamIds: true
cellAccessType: nr
Step 38: Update the gNB IP configuration
The Open5GS AMF and UPF were previously configured with the host IP:
172.31.132.17
The gNB configuration was initially updated to use this address.
Command:
sed -i \
  -e 's/^ngapIp: 127.0.0.1/ngapIp: 172.31.132.17/' \
  -e 's/^gtpIp: 127.0.0.1/gtpIp: 172.31.132.17/' \
  -e 's/address: 127.0.0.5/address: 172.31.132.17/' \
  ~/UERANSIM/config/open5gs-gnb.yaml
The command completed without errors.
Step 39: Verify gNB configuration
Command:
grep -nE "^(mcc|mnc|nci|tac|linkIp|ngapIp|gtpIp):|address:|port:|sst:" ~/UERANSIM/config/open5gs-gnb.yaml
Verified output:
1:mcc: '999'
2:mnc: '70'
4:nci: '0x000000010'
6:tac: 1
8:linkIp: 127.0.0.1
9:ngapIp: 172.31.132.17
10:gtpIp: 172.31.132.17
14:  - address: 172.31.132.17
15:    port: 38412
19:  - sst: 1
Result: The gNB configuration was updated and verified.
Important: These IP values are the initial configuration. They will be changed to the virtual-network addresses as part of the same-host namespace architecture described later.

Part 12: Configure the UERANSIM UE
Step 40: Inspect the UE configuration
Command:
cat ~/UERANSIM/config/open5gs-ue.yaml
The UE configuration contained the following identity and authentication information:
supi: 'imsi-999700000000001'

mcc: '999'
mnc: '70'

protectionScheme: 0

key: '465B5CE8B199B49FAA5F0A2EE238A6BC'

op: 'E8ED289DEBA952E4283B54E88E6183CA'

opType: 'OPC'

amf: '8000'
These values were matched against the test subscriber profile.
Step 41: Verify subscriber and UE parameter matching
Parameter
Open5GS Subscriber
UERANSIM UE
IMSI
999700000000001
imsi-999700000000001
MCC
999
999
MNC
70
70
K
Matching test key
Matching test key
OPc
Matching test OPc
Matching test OPc
AMF authentication field
8000
8000
DNN
internet
internet
Session type
IPv4
IPv4
SST
1
1

Result: The UE identity and authentication parameters were aligned with the subscriber values.
Step 42: Correct the UE default NSSAI configuration
The original UE configuration contained:
default-nssai:
  - sst: 1
    sd: 1
However, the Open5GS configuration being used did not specify an SD value.
Therefore, the unnecessary SD entry was removed.
Command:
cp ~/UERANSIM/config/open5gs-ue.yaml \
   ~/UERANSIM/config/open5gs-ue.yaml.bak &&

sed -i '/^default-nssai:/,/^integrity:/ {
  /^[[:space:]]*sd:/d;
}' ~/UERANSIM/config/open5gs-ue.yaml
Result: Backup created and configuration updated.
Backup location:
~/UERANSIM/config/open5gs-ue.yaml.bak
Step 43: Verify UE slice and session configuration
Command:
grep -A4 -E "^(sessions|configured-nssai|default-nssai):" \
~/UERANSIM/config/open5gs-ue.yaml
Verified output:
sessions:
  - type: 'IPv4'
    apn: 'internet'
    slice:
      sst: 1

configured-nssai:
  - sst: 1

default-nssai:
  - sst: 1
Result: The UE configuration now uses SST 1 without an SD value.

Part 13: Investigate GTP-U Port Conflict
Step 44: Check UDP port 2152
Before starting the simulated gNB, the GTP-U port was checked.
Command:
sudo ss -lunp | grep ':2152'
Observed output:
UNCONN 0 0 127.0.0.4:2152
users:(("open5gs-smfd",pid=3319,fd=17))

UNCONN 0 0 172.31.132.17:2152
users:(("open5gs-upfd",pid=3321,fd=9))

UNCONN 0 0 127.0.0.6:2152
users:(("open5gs-sgwud",pid=3318,fd=7))
Analysis:
The Open5GS UPF was already listening on:
172.31.132.17:2152
The gNB was also configured to use:
172.31.132.17
This created a potential UDP socket binding conflict because both processes would attempt to use the same local IP and port.
The Open5GS SMF and SGW-U were also listening on their respective loopback addresses.
Decision: Do not start the gNB using the existing host IP configuration. First, establish an isolated RAN network namespace.

Part 14: Configure a Dedicated Linux Network Namespace
Step 45: Check existing network namespaces
Command:
sudo ip netns list
Result: Empty output.
No existing network namespaces were present.
Step 46: Back up Open5GS AMF and UPF configurations
Before modifying the Open5GS network configuration, backups were created.
Command:
sudo cp -a /etc/open5gs/amf.yaml \
/etc/open5gs/amf.yaml.before-ran-netns &&

sudo cp -a /etc/open5gs/upf.yaml \
/etc/open5gs/upf.yaml.before-ran-netns
Backup files:
/etc/open5gs/amf.yaml.before-ran-netns
/etc/open5gs/upf.yaml.before-ran-netns
Result: Backup commands completed without reporting errors.
Step 47: Create the RAN network namespace
Command:
sudo ip netns add ran
Purpose:
Creates an isolated Linux network namespace named ran.
UERANSIM will run inside this namespace to separate its networking environment from the Open5GS host.
Result: Command completed without reporting errors.
Step 48: Create a virtual Ethernet pair
Command:
sudo ip link add veth-ran type veth peer name veth-ran-ns
Purpose:
Creates two connected virtual Ethernet interfaces.
Interface
Intended location
veth-ran
Ubuntu host
veth-ran-ns
ran namespace

These interfaces will provide network communication between the host and the isolated RAN environment.
Result: Command completed without reporting errors.
Step 49: Move the namespace-side interface
The next command is prepared but has not yet been confirmed as executed.
Command:
sudo ip link set veth-ran-ns netns ran
Purpose: Moves the namespace-side virtual Ethernet interface into the ran namespace.
Status: Pending execution.

Part 15: Planned Network Architecture
The following is the intended network architecture for running Open5GS and UERANSIM on the same Ubuntu machine.
Component
Planned IP
Ubuntu host veth
10.10.0.1
RAN namespace veth
10.10.0.2
Open5GS AMF NGAP endpoint
10.10.0.1
Open5GS UPF GTP-U endpoint
10.10.0.1
UERANSIM gNB NGAP
10.10.0.2
UERANSIM gNB GTP-U
10.10.0.2
Namespace
ran

The intended topology is:
                 Ubuntu Host
              172.31.132.17
                      |
       +--------------+--------------+
       |                             |
   Open5GS Core                 veth-ran
       |                         10.10.0.1
       |                             |
   +---+---+                    Virtual Ethernet
   |       |                         |
  AMF     UPF                        |
   |       |                         |
   +-------+-------------------------+
                                     |
                                  veth-ran-ns
                                   10.10.0.2
                                     |
                              RAN Namespace
                                   (ran)
                                     |
                                  UERANSIM
                                   gNB
                                     |
                                    UE
Important: This is the planned architecture, not yet a verified working connection.
Before testing registration, the following configuration changes will be required:
Assign IP addresses to both veth interfaces.
Bring up both interfaces.
Configure the namespace default route.
Configure Open5GS AMF to listen on the host-side RAN IP.
Configure Open5GS UPF GTP-U on the host-side RAN IP.
Update the UERANSIM gNB NGAP and GTP addresses.
Verify connectivity and SCTP communication.
Start the gNB.
Start the UE.
Verify UE registration and PDU session establishment.

Part 16: Current Project Status — 19 November 2026
Task
Status
Open5GS installation
Completed previously
MongoDB installation
Completed previously
Open5GS WebUI
Running
Administrator password update
Successful
Subscriber identity and authentication parameters
Configured for lab
UERANSIM dependencies
Installed
UERANSIM source download
Completed
UERANSIM compilation
Successful
gNB configuration
Initially updated and verified
UE configuration
Updated and verified
UE slice configuration
Verified
GTP-U port investigation
Completed
Open5GS AMF configuration backup
Created
Open5GS UPF configuration backup
Created
RAN namespace creation
Completed
Virtual Ethernet pair creation
Completed
Moving namespace-side veth
Pending
Assigning veth IP addresses
Pending
AMF and UPF network changes
Pending
gNB startup
Pending
UE startup
Pending
UE registration
Pending
PDU session establishment
Pending
Internet connectivity test from UE
Pending

Final Conclusion
The Open5GS installation and UERANSIM compilation stages have been completed.
The subscriber identity, authentication parameters, DNN, session type, and network slice have been prepared to match between Open5GS and UERANSIM.
During network verification, a potential GTP-U port conflict was identified because Open5GS UPF and UERANSIM gNB were configured to use the same host IP address.
To address the same-host networking issue, a dedicated Linux network namespace and virtual Ethernet pair have been created.
Current stage: RAN namespace networking configuration.
Next objective: Establish communication between the isolated UERANSIM namespace and the Open5GS AMF/UPF before starting the simulated gNB and UE.

