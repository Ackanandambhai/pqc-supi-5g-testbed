# Configuration changes from the defaults

Only these lines differ from the stock Open5GS 2.8.0 and UERANSIM configs. Each change, why it was needed, and the step where it was made.

## Open5GS (`configs/open5gs/`)

| File | Section | Default | Now | Why | Step |
| --- | --- | --- | --- | --- | --- |
| `amf.yaml` | `ngap.server.address` | 127.0.0.5 | 10.10.0.1 | First moved to LAN IP 172.31.132.17, then to the host side of the veth so the gNB in the `ran` namespace can reach N2 | 3, 61-72 |
| `upf.yaml` | `gtpu.server.address` | 127.0.0.7 | 10.10.0.1 | Same move for N3; also removes the UDP 2152 clash with the gNB on 172.31.132.17 | 5, 44, 61-72 |
| `upf.yaml` | `pfcp.server.address` | 127.0.0.7 | 172.31.132.17 | Moved with the first LAN change | 5 |
| `smf.yaml` | `pfcp.client.upf.address` | 127.0.0.7 | 172.31.132.17 | SMF still pointed at the old UPF address, so PFCP association failed and every PDU session was rejected with `NETWORK_FAILURE` | 86-88 |
| `udm.yaml` | `hnet` | (stock) | 6 home-network keys, IDs 1-6 (scheme 1 = X25519, scheme 2 = P-256) | Ships with the package; enables SUCI de-concealment for ECIES Profile A/B. Key files are **not** in this repo | thesis baseline |

The pre-change files are kept in `configs/open5gs/originals/` (`amf.yaml.before-ran-netns`, `upf.yaml.before-ran-netns`, `smf.yaml.before-pfcp-fix`).

## UERANSIM (`configs/ueransim/`, patch: `ueransim-config-changes.patch`)

| File | Key | Default | Now | Why |
| --- | --- | --- | --- | --- |
| `open5gs-gnb.yaml` | `ngapIp`, `gtpIp` | 127.0.0.1 | 10.10.0.2 | gNB's own address inside the `ran` namespace |
| `open5gs-gnb.yaml` | `amfConfigs.address` | 127.0.0.5 | 10.10.0.1 | AMF NGAP address on the host side of the veth |
| `open5gs-ue.yaml` | `default-nssai` | `sst: 1, sd: 1` | `sst: 1` | The Open5GS slice has no SD; a mismatching SD breaks slice selection |
| `open5gs-ue.yaml` | `protectionScheme` | 0 | 0 (unchanged) | Null scheme: the MSIN travels in clear. The thesis baseline changes this to 1 and 2 |

Apply the patch to a fresh clone:

```bash
git clone https://github.com/aligungr/UERANSIM.git && cd UERANSIM
git checkout f0059d43be34103056f4d211c21da64ebfd0b157
git apply /path/to/repo/configs/ueransim/ueransim-config-changes.patch
```

## Runtime network state (not in any config file)

Re-created by `scripts/setup-5g-network.sh` (at boot through `5g-network.service`) and `scripts/ue-data-path.sh` (after the UE starts):

- `ran` namespace, veth pair `veth-ran` 10.10.0.1/24 and `veth-ran-ns` 10.10.0.2/24
- `net.ipv4.ip_forward = 1`
- `iptables -t nat POSTROUTING -s 10.45.0.0/16 -o eno1 -j MASQUERADE`
- Two `DOCKER-USER` ACCEPT rules for the UE subnet (Docker sets the FORWARD policy to DROP)
- Default route in the namespace via `uesimtun0`
