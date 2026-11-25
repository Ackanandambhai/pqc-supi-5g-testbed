#!/bin/bash
# Uplink and downlink TCP throughput through the 5G user plane (Steps 125-126).
# Starts an iperf3 server on the UPF tunnel IP, runs the client from the UE.
# Usage: ./iperf-throughput.sh [seconds] [results-dir]
set -e
SECS="${1:-20}"
DIR="${2:-$HOME/5g-results}"
UPF_IP=10.45.0.1
UE_IP=$(sudo ip -n ran -4 -o addr show uesimtun0 | awk '{print $4}' | cut -d/ -f1)
[ -n "$UE_IP" ] || { echo "uesimtun0 not found: start the UE first" >&2; exit 1; }
mkdir -p "$DIR"; STAMP=$(date +%Y%m%d-%H%M%S)

iperf3 -s -B "$UPF_IP" -p 5201 -D --pidfile /tmp/iperf3-5g.pid
sleep 1
trap 'kill "$(cat /tmp/iperf3-5g.pid)" 2>/dev/null || true' EXIT

echo "== Uplink (UE $UE_IP -> UPF $UPF_IP)"
sudo ip netns exec ran iperf3 -c "$UPF_IP" -B "$UE_IP" -p 5201 -t "$SECS" -i 1 | tee "$DIR/uplink-$STAMP.txt"
echo "== Downlink (UPF -> UE, reverse mode)"
sudo ip netns exec ran iperf3 -c "$UPF_IP" -B "$UE_IP" -p 5201 -t "$SECS" -i 1 -R | tee "$DIR/downlink-$STAMP.txt"

grep -hE "sender|receiver" "$DIR"/*-"$STAMP".txt
