#!/bin/bash
# Starts the UERANSIM gNB inside the "ran" namespace (Step 73-79).
# Usage: sudo ./start-gnb.sh [path-to-UERANSIM]
UERANSIM_DIR="${1:-$HOME/UERANSIM}"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
exec ip netns exec ran "$UERANSIM_DIR/build/nr-gnb" -c "$REPO_DIR/configs/ueransim/open5gs-gnb.yaml"
