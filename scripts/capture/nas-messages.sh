#!/bin/bash
# Lists every NAS-5GS message in a capture, including those protected with the
# NEA0 null cipher (Open5GS default ciphering_order starts with NEA0).
# Usage: ./nas-messages.sh capture.pcap
PCAP="${1:?usage: $0 capture.pcap}"
tshark -r "$PCAP" -o nas-5gs.null_decipher:TRUE -Y nas-5gs \
    -T fields -E header=y -E separator=, \
    -e frame.number -e ngap.procedureCode -e nas-5gs.security_header_type \
    -e nas-5gs.mm.message_type -e nas-5gs.sm.message_type
