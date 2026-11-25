#!/bin/bash
# Gives the simulated UE a working data path to the outside network.
# Re-creates the runtime rules from Steps 94-98 (they are lost on reboot).
# Run AFTER the UE is up (uesimtun0 must exist in the "ran" namespace).
#
# Usage: sudo ./ue-data-path.sh [external-interface] [ue-subnet]
set -e

EXT_IF="${1:-eno1}"
UE_SUBNET="${2:-10.45.0.0/16}"

# 1. Kernel IP forwarding
sysctl -w net.ipv4.ip_forward=1 >/dev/null

# 2. Source NAT for UE traffic leaving the external interface (Step 94)
iptables -t nat -C POSTROUTING -s "$UE_SUBNET" -o "$EXT_IF" -j MASQUERADE 2>/dev/null || \
iptables -t nat -A POSTROUTING -s "$UE_SUBNET" -o "$EXT_IF" -j MASQUERADE

# 3. Docker sets FORWARD policy to DROP, so allow UE traffic in DOCKER-USER (Step 98)
if iptables -L DOCKER-USER -n >/dev/null 2>&1; then
    CHAIN=DOCKER-USER
else
    CHAIN=FORWARD
fi
iptables -C "$CHAIN" -s "$UE_SUBNET" -o "$EXT_IF" -j ACCEPT 2>/dev/null || \
iptables -I "$CHAIN" 1 -s "$UE_SUBNET" -o "$EXT_IF" -j ACCEPT
iptables -C "$CHAIN" -d "$UE_SUBNET" -i "$EXT_IF" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT 2>/dev/null || \
iptables -I "$CHAIN" 2 -d "$UE_SUBNET" -i "$EXT_IF" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# 4. Default route inside the RAN namespace through the UE tunnel (Step 97)
if ip -n ran link show uesimtun0 >/dev/null 2>&1; then
    ip -n ran route replace default dev uesimtun0
    echo "UE default route set via uesimtun0"
else
    echo "uesimtun0 not found: start the UE first, then re-run this script" >&2
fi

echo "UE data path ready (NAT on $EXT_IF for $UE_SUBNET, forwarding chain: $CHAIN)"
