#!/bin/bash
# Pings the UPF from the UE while capturing GTP-U, then prints outer/inner IPs and TEIDs
# (Steps 102-105 and 122). Compare the TEIDs with the PFCP F-TEIDs of the same session.
# Usage: ./gtpu-teids.sh [output.pcap]
set -e
OUT="${1:-$HOME/5g-gtpu-$(date +%Y%m%d-%H%M%S).pcap}"
TMP=/tmp/$(basename "$OUT")

sudo -v
sudo -n timeout 12 tshark -i veth-ran -f "udp port 2152" -w "$TMP" &
CAP=$!
sleep 2
sudo -n ip netns exec ran ping -I uesimtun0 -c 4 10.45.0.1
wait "$CAP" || true
sudo cp "$TMP" "$OUT"; sudo chown "$(id -u):$(id -g)" "$OUT"

tshark -r "$OUT" -Y gtp -T fields -E header=y -E separator=, \
    -e frame.number -e ip.src -e ip.dst -e udp.dstport -e gtp.message -e gtp.teid
