#!/bin/bash
# Starts the UERANSIM UE inside the "ran" namespace (Step 80-85).
# Usage: sudo ./start-ue.sh [path-to-UERANSIM]
UERANSIM_DIR="${1:-$HOME/UERANSIM}"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
exec ip netns exec ran "$UERANSIM_DIR/build/nr-ue" -c "$REPO_DIR/configs/ueransim/open5gs-ue.yaml"
