#!/bin/bash
set -e

# Create namespace if missing
ip netns list | grep -q '^ran ' || ip netns add ran

# Create veth pair if missing
if ! ip link show veth-ran &>/dev/null; then
    ip link add veth-ran type veth peer name veth-ran-ns
    ip link set veth-ran-ns netns ran
fi

# Configure host interface
ip addr replace 10.10.0.1/24 dev veth-ran
ip link set veth-ran up

# Configure namespace interfaces
ip -n ran addr replace 10.10.0.2/24 dev veth-ran-ns
ip -n ran link set lo up
ip -n ran link set veth-ran-ns up

echo "5G virtual network ready"
