# UniFi AP radio config (OpenTofu)

Pins the 5GHz channel of both U7 Pros and enables the minimum-RSSI kick, so
"auto" can't put both APs on ch36 again. WLAN settings (fast roaming) are not
managed here: `unifi_wlan` needs the PSK in state.

Secrets and AP MACs come from 1Password via `op run` (`.env.op`): item
`Homelab/unifi` with fields `username`, `password`, `ap_meterkast_mac`,
`ap_overloop_mac`. The controller is only reachable on the LAN, so run from the
LAN, not CI (CI only does fmt + validate).

```
mise run tofu:unifi-plan
mise run tofu:unifi-apply
```
