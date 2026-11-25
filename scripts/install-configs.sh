#!/bin/bash
# Copies the repo's Open5GS configs into /etc/open5gs (backing up the current ones)
# and installs the 5G virtual-network service. Run from a fresh Open5GS 2.8.0 install.
# Usage: sudo ./install-configs.sh
set -e
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
STAMP=$(date +%Y%m%d-%H%M%S)

# 1. Back up and install Open5GS configs
mkdir -p "/etc/open5gs/backup-$STAMP"
cp -a /etc/open5gs/*.yaml "/etc/open5gs/backup-$STAMP/"
for f in amf smf upf udm; do
    install -m 644 "$REPO_DIR/configs/open5gs/$f.yaml" "/etc/open5gs/$f.yaml"
done
echo "Installed amf/smf/upf/udm.yaml (old files in /etc/open5gs/backup-$STAMP)"

# 2. Virtual network script + service + ordering drop-ins
install -m 755 "$REPO_DIR/scripts/setup-5g-network.sh" /usr/local/sbin/setup-5g-network.sh
install -m 644 "$REPO_DIR/systemd/5g-network.service" /etc/systemd/system/5g-network.service
for svc in open5gs-amfd open5gs-upfd; do
    mkdir -p "/etc/systemd/system/$svc.service.d"
    install -m 644 "$REPO_DIR/systemd/$svc.service.d/5g-network.conf" "/etc/systemd/system/$svc.service.d/5g-network.conf"
done
systemctl daemon-reload
systemctl enable --now 5g-network.service

# 3. Restart the core functions that changed
systemctl restart open5gs-amfd open5gs-smfd open5gs-upfd open5gs-udmd
systemctl is-active open5gs-amfd open5gs-smfd open5gs-upfd open5gs-udmd
