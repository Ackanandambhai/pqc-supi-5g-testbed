# Rebuilding the testbed from a clean Ubuntu 24.04

Condensed from the lab journal. Each step links to the journal entry with the full commands, outputs and troubleshooting.

## 0. Campus proxy (only behind an authenticated proxy)

```bash
export http_proxy='http://USERNAME:PASSWORD@172.31.100.14:3128'
export https_proxy="$http_proxy"
```

Never commit real credentials. Use `sudo -E` so `apt` and `curl` inherit them.

## 1. Open5GS 2.8.0

```bash
sudo add-apt-repository ppa:open5gs/latest
sudo apt update && sudo apt install -y open5gs
```

## 2. MongoDB 8.0 and the WebUI ([journal 02](lab-journal/02-mongodb-nodejs-webui.md))

- MongoDB 8.0.32 does not start on kernels 6.19 and newer. Boot the 6.8 generic kernel (`linux-generic`, then GRUB default).
- npm 9.2.0 fails behind the proxy with E407. Install npm 10.9.9 in `~/.local` and run the official WebUI installer with that npm on `PATH`.
- If the WebUI password form hangs, change the admin password with the Node.js command in [journal 03](lab-journal/03-webui-admin-password.md).

## 3. Subscriber ([journal 04](lab-journal/04-steps-25-49-subscriber-ueransim-netns.md))

In the WebUI (http://localhost:9999) add IMSI `999700000000001` with the K, OPc and AMF `8000` from `configs/ueransim/open5gs-ue.yaml`: SST 1, DNN `internet`, IPv4, AMBR 1 Gbps.

## 4. UERANSIM

```bash
sudo apt install -y git cmake make gcc g++ libsctp-dev lksctp-tools iproute2 libssl-dev
git clone https://github.com/aligungr/UERANSIM.git ~/UERANSIM && cd ~/UERANSIM
git checkout f0059d43be34103056f4d211c21da64ebfd0b157
make -j4
```

## 5. Configs, namespace and services ([journal 05](lab-journal/05-steps-50-86-netns-gnb-ue-registration.md), [06](lab-journal/06-steps-87-105-pfcp-fix-nat-gtpu.md))

```bash
git clone <this-repo> ~/pqc-supi-5g-testbed && cd ~/pqc-supi-5g-testbed
sudo ./scripts/install-configs.sh
```

Before running it, edit `upf.yaml` and `smf.yaml` if your LAN IP is not 172.31.132.17.

## 6. Run

```bash
sudo ./scripts/start-gnb.sh            # expect: NG Setup procedure is successful
sudo ./scripts/start-ue.sh             # expect: PDU Session establishment is successful, uesimtun0 up
sudo ./scripts/ue-data-path.sh eno1
sudo ip netns exec ran ping -I uesimtun0 -c 4 10.45.0.1
```

## 7. Verify and measure ([journal 07](lab-journal/07-steps-106-112-https-via-proxy.md), [08](lab-journal/08-steps-113-124-ngap-nas-pfcp-teid.md), [09](lab-journal/09-steps-125-126-iperf3-throughput.md))

```bash
./scripts/capture/capture-registration.sh 40    # stop the UE first, start it during the capture
./scripts/capture/gtpu-teids.sh
./scripts/capture/iperf-throughput.sh 20
```

## Common failures

| Symptom | Cause | Fix |
| --- | --- | --- |
| `mongod` fails right after install | Kernel 6.19+ | Boot kernel 6.8 |
| `npm ERR! code E407` | npm 9 + authenticated proxy | Local npm 10.9.9 |
| gNB cannot bind 2152 | UPF already on the same IP:port | Run the gNB in the `ran` namespace |
| `PDU Session Establishment Reject [NETWORK_FAILURE]` | SMF PFCP peer address is wrong | Fix `pfcp.client.upf.address` in `smf.yaml` |
| Authentication fails once, then works | SQN out of sync | Normal: Synch failure + AUTS resync |
| `ping 8.8.8.8` from UE fails | Campus blocks ICMP; or missing NAT/route | Run `ue-data-path.sh`; test HTTPS through the proxy |
| Interfaces gone after reboot | Namespace and veth are not persistent | `5g-network.service` |
