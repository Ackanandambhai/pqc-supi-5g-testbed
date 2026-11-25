5G Core Network Setup Using Open5GS and UERANSIM
Part 2: MongoDB, WebUI Installation, and Troubleshooting
Operating System: Ubuntu 24.04.5 LTS
 Open5GS Version: 2.8.0
 Node.js Version: 18.19.1
 npm Version Used for WebUI Installation: 10.9.9
 MongoDB Version: 8.0.32
 Machine LAN IP: 172.31.132.17
Step 1: Install MongoDB prerequisites
Command:
sudo apt-get install -y gnupg curl
Purpose:
gnupg handles repository signing keys.
curl downloads files from URLs.
These tools are required to configure the official MongoDB repository.
Expected result: The packages are installed or reported as already up to date.
Step 2: Add the MongoDB repository signing key
Command:
curl -fsSL https://www.mongodb.org/static/pgp/server-8.0.asc | sudo gpg --dearmor --yes -o /usr/share/keyrings/mongodb-server-8.0.gpg
Purpose: Downloads MongoDB's signing key and stores it in the system keyring directory. APT uses this key to verify packages from the MongoDB repository.
Expected result: No output if successful.
Step 3: Add the MongoDB APT repository
Command:
echo "deb [ arch=amd64 signed-by=/usr/share/keyrings/mongodb-server-8.0.gpg ] https://repo.mongodb.org/apt/ubuntu noble/mongodb-org/8.0 multiverse" | sudo tee /etc/apt/sources.list.d/mongodb-org-8.0.list
Purpose: Adds the official MongoDB 8.0 repository for Ubuntu 24.04, whose codename is noble.
Expected result: The repository entry is printed in the terminal.
Step 4: Update APT and install MongoDB
Commands:
sudo apt-get update
sudo apt-get install -y mongodb-org
Purpose: Refreshes the package index and installs MongoDB's server and related packages.
Installed version: MongoDB 8.0.32.
Important: The MongoDB installation succeeded, but the service initially failed to start because of a compatibility issue with the original Linux kernel.
Step 5: Troubleshoot the MongoDB kernel compatibility issue
Initially, the system was running:
uname -r
Output:
7.0.0-34-generic
MongoDB's startup logs reported a known incompatibility between the installed MongoDB version and Linux kernels 6.19 and newer.
Resolution: Install the Ubuntu generic 6.8 kernel.
Command:
sudo apt install linux-generic
Purpose: Installs the Ubuntu generic kernel packages, including the kernel image, modules, and headers.
The installed kernel included:
6.8.0-146-generic
Step 6: Configure GRUB to boot the compatible kernel
First, locate the installed kernel's GRUB entries:
sudo grep -n "6.8.0-146" /boot/grub/grub.cfg
Then configure GRUB to select the installed kernel from the Advanced options menu:
sudo sed -i 's/^GRUB_DEFAULT=.*/GRUB_DEFAULT="Advanced options for Ubuntu>Ubuntu, with Linux 6.8.0-146-generic"/' /etc/default/grub
Update GRUB:
sudo update-grub
Purpose: Configures the bootloader to select the specified kernel by default.
Important: Kernel and GRUB settings are system-specific. Confirm that the target kernel exists before applying similar changes on another machine.
Reboot the computer:
sudo reboot
After rebooting, check the active kernel:
uname -r
Expected output:
6.8.0-146-generic
Step 7: Start and enable MongoDB
Start MongoDB:
sudo systemctl start mongod
Check its status:
sudo systemctl status mongod --no-pager
Enable MongoDB to start automatically at boot:
sudo systemctl enable mongod
Expected result:
Active: active (running)
Result: MongoDB was running successfully on the compatible kernel and enabled for automatic startup.

Part 3: Install Node.js and Prepare the Open5GS WebUI
Step 8: Install Node.js, npm, and Git
Command:
sudo apt install nodejs npm
Check the Node.js version:
node --version
Output:
v18.19.1
Check the npm version:
npm --version
Output:
9.2.0
Check Git:
git --version
Output:
git version 2.43.0
Purpose: Node.js runs the WebUI, npm installs its dependencies and builds the application, and Git is useful for source-code operations.
Step 9: Understand the college proxy configuration
The machine uses a college proxy:
Proxy address: 172.31.100.14
Proxy port: 3128
The proxy requires authentication.
Security note: Do not store proxy passwords in shared Google Docs. Commands below that require authentication should use your authorized proxy credentials.
To check whether proxy environment variables are set without printing their values:
for v in http_proxy https_proxy; do
  value=$(printenv "$v")
  if [ -n "$value" ]; then
    printf '%s: configured\n' "$v"
  else
    printf '%s: NOT configured\n' "$v"
  fi
done
During troubleshooting, malformed quotation marks were found in the proxy URL. These prevented curl from parsing the address correctly.
Resolution: Reset the proxy variables using ordinary single quotes around each URL. For example, use this format, substituting your authorized credentials:
export http_proxy='http://USERNAME:PASSWORD@172.31.100.14:3128'
export https_proxy='http://USERNAME:PASSWORD@172.31.100.14:3128'
export ftp_proxy='http://USERNAME:PASSWORD@172.31.100.14:3128'
Do not type additional quotation marks inside the URL.
Step 10: Test access to the npm registry
Initially, npm returned:
npm ERR! code E407
407 Proxy Authentication Required
However, after correcting the proxy URL, curl successfully reached the npm registry.
Test command:
curl -I https://registry.npmjs.org/yargs-parser/-/yargs-parser-4.2.1.tgz
Successful response included:
HTTP/1.1 200 Connection established

HTTP/2 200
Conclusion: The authenticated proxy could access the required package archive.
Step 11: Resolve npm 9 proxy compatibility problems
Even after correcting the proxy variables, npm 9.2.0 continued returning E407.
The command below was used to test access with the existing npm installation:
npm view yargs-parser@4.2.1 version
It continued to fail.
Resolution: Install npm 10.9.9 locally in the user's home directory instead of replacing the system-wide npm installation.
Download and extract npm 10.9.9:
mkdir -p "$HOME/.local/lib/npm10" &&
curl -fsSL https://registry.npmjs.org/npm/-/npm-10.9.9.tgz -o "$HOME/.local/npm-10.9.9.tgz" &&
tar -xzf "$HOME/.local/npm-10.9.9.tgz" -C "$HOME/.local/lib/npm10" --strip-components=1 &&
node "$HOME/.local/lib/npm10/bin/npm-cli.js" --version
Expected output:
10.9.9
Purpose: Installs npm 10.9.9 locally without overwriting the Ubuntu-provided npm installation.
Step 12: Create a user-level npm wrapper
Create the local executable directory:
mkdir -p "$HOME/.local/bin"
Create the wrapper:
printf '#!/bin/sh\nexec node "%s/.local/lib/npm10/bin/npm-cli.js" "$@"\n' "$HOME" > "$HOME/.local/bin/npm"
Make it executable:
chmod +x "$HOME/.local/bin/npm"
Test the wrapper:
"$HOME/.local/bin/npm" --version
Expected output:
10.9.9
Purpose: Creates a command that runs the locally installed npm 10.9.9.
Step 13: Verify npm 10 works with sudo
Command:
sudo env "PATH=$HOME/.local/bin:$PATH" npm --version
Expected output:
10.9.9
Purpose: Ensures the installation process can use the local npm wrapper when run with administrative privileges.

Part 4: Install the Open5GS WebUI
Step 14: Run the official Open5GS WebUI installer
Command:
curl -fsSL https://open5gs.org/open5gs/assets/webui/install | sudo -E env "PATH=$HOME/.local/bin:$PATH" bash -s
Purpose:
Downloads the official Open5GS WebUI installer.
Preserves the proxy environment.
Makes the local npm 10 wrapper available to the installer.
Downloads the Open5GS v2.8.0 source code.
Installs dependencies and builds the WebUI.
Installs and starts the WebUI service.
Important: This command requires internet access and administrative privileges. Review the official installer before running it on another machine.
Step 15: Understand the installation output
The installer successfully performed these operations:
Updated the APT package index.
Downloaded the Open5GS v2.8.0 source code.
Installed WebUI dependencies.
Built the WebUI.
Moved the WebUI into /usr/lib/node_modules/open5gs.
Created the open5gs-webui.service systemd service.
Enabled and started the service.
Initialized the default administrator account.
The npm build reported:
added 813 packages
It also printed an EBADENGINE warning and reported 110 dependency vulnerabilities.
Interpretation: These warnings did not prevent the WebUI from building or the service from starting. They should not be ignored indefinitely, but avoid running npm audit fix --force on the installed application without reviewing the impact of dependency changes.
Step 16: Verify the WebUI service
Command:
sudo systemctl status open5gs-webui --no-pager
Observed result:
open5gs-webui.service - Open5GS WebUI
Loaded: loaded
Active: active (running)
The service was running under Node.js.
Its startup log reported:
Ready on http://localhost:9999
Conclusion: The Open5GS WebUI service started successfully.
Step 17: Open the WebUI in a browser
On the same Ubuntu machine, open Firefox and visit:
http://localhost:9999
The installer reported these default login credentials:
Username: admin
Password: 1423
Security requirement: Change the default password after logging in. Do not reuse the default account credentials on a network-accessible production deployment.

Part 5: Current Setup Status
As of October 9, 2026, the following components have been installed or configured:
Component
Status
Ubuntu 24.04.5 LTS
Installed
Open5GS core
Installed, version 2.8.0
AMF
Configured with LAN address 172.31.132.17
UPF
Configured with LAN address 172.31.132.17
GTP-U listener
Verified on UDP port 2152
PFCP listener
Verified on UDP port 8805
AMF NGAP listener
Verified on SCTP port 38412
IP forwarding
Enabled
NAT for UE subnet
Configured
MongoDB 8.0.32
Running on kernel 6.8.0-146-generic
Node.js 18.19.1
Installed
npm 10.9.9
Installed locally for WebUI build operations
Open5GS WebUI
Installed
WebUI systemd service
Active and enabled
WebUI address
http://localhost:9999

Remaining steps
Open the WebUI and confirm that login works.
Change the default administrator password.
Configure a subscriber in the WebUI.
Install and configure UERANSIM.
Match the PLMN and TAC between Open5GS and UERANSIM.
Start the simulated gNodeB and UE.
Verify UE registration and establish a data session.
Test connectivity through the simulated 5G network.
End of Part 2 documentation.

