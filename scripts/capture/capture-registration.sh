#!/bin/bash
# Captures one fresh UE registration on every interface at once:
# NGAP (SCTP 38412), PFCP (UDP 8805), GTP-U (UDP 2152) and SBI HTTP/2 (TCP 7777).
# Stop the UE first, run this, then start the UE within the capture window.
# Usage: ./capture-registration.sh [seconds] [output.pcap]
set -e
SECS="${1:-40}"
OUT="${2:-$HOME/5g-full-registration-$(date +%Y%m%d-%H%M%S).pcap}"
TMP=/tmp/$(basename "$OUT")

sudo -v
echo "Capturing for $SECS s -> $OUT. Start the UE now: sudo ./scripts/start-ue.sh"
sudo -n timeout "$SECS" tshark -i any \
    -f "sctp port 38412 or udp port 8805 or udp port 2152 or tcp port 7777" \
    -w "$TMP" || true   # timeout exits 124, which is expected

sudo cp "$TMP" "$OUT"
sudo chown "$(id -u):$(id -g)" "$OUT"
echo "Saved $OUT"
echo
echo "NGAP procedures:"
tshark -r "$OUT" -Y ngap -T fields -e frame.number -e ip.src -e ip.dst -e ngap.procedureCode
echo
echo "PFCP messages:"
tshark -r "$OUT" -Y pfcp -T fields -e frame.number -e ip.src -e ip.dst -e pfcp.msg_type | grep -vE "\s(1|2)$" || true
