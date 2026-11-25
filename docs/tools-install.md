# Supporting tools (Git, Wireshark, Docker, TShark, iperf3)

Installed on the lab PC behind the campus proxy. Replace `USERNAME:PASSWORD` with your own credentials and never commit them.

```bash
export http_proxy="http://USERNAME:PASSWORD@172.31.100.14:3128"
export https_proxy="$http_proxy"
```

## Git + Wireshark (stable PPA)

```bash
curl -I https://api.launchpad.net                      # proxy test
sudo -E add-apt-repository ppa:wireshark-dev/stable
sudo apt update
sudo apt install --only-upgrade git wireshark
sudo apt install -y net-tools
git --version; wireshark --version
```

## Docker Engine (Ubuntu noble)

```bash
sudo apt install -y ca-certificates curl gnupg
sudo install -m 0755 -d /etc/apt/keyrings
sudo -E curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu noble stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list
sudo -E apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

Docker proxy (`/etc/systemd/system/docker.service.d/proxy.conf`, kept out of git):

```ini
[Service]
Environment="HTTP_PROXY=http://USERNAME:PASSWORD@172.31.100.14:3128"
Environment="HTTPS_PROXY=http://USERNAME:PASSWORD@172.31.100.14:3128"
Environment="NO_PROXY=localhost,127.0.0.1"
```

```bash
sudo systemctl daemon-reload && sudo systemctl restart docker
sudo docker run hello-world
```

Docker sets the iptables FORWARD policy to DROP. That is why the UE needs the `DOCKER-USER` rules in `scripts/ue-data-path.sh`.

## TShark and iperf3

```bash
sudo apt install -y tshark iperf3     # answer "No" to the iperf3 daemon prompt
tshark --version; iperf3 --version
```

## AMF PLMN / TAC check

```bash
sudo grep -nE "mcc:|mnc:|tac:" /etc/open5gs/amf.yaml   # ignore lines starting with #
```

Expected: MCC 999, MNC 70, TAC 1 (PLMN 99970). They must match `configs/ueransim/open5gs-gnb.yaml`.
