# network-access Specification

## Purpose
Services are reachable on the LAN and over VPN only; nothing is exposed to the internet from home.

## Requirements

### Requirement: No external ingress
The cluster SHALL NOT expose services to the internet; Cloudflare is used for DNS and cert-manager DNS-01 only.

#### Scenario: External probe
- **WHEN** a homelab hostname is resolved from outside the VPN
- **THEN** no public record answers (wildcard *.altena.io removed 2026-10-27)

### Requirement: LAN entry
Cilium L2 announcements SHALL advertise the Envoy Gateway LB IPs (.130/.131); ingress is via Envoy Gateway with external-dns.

#### Scenario: Gateway IP
- **WHEN** a client on the LAN requests a route
- **THEN** it reaches Envoy Gateway on the announced IP

## Decisions
- Hetzner edge for public exposure (ADR-0003) is not deployed; deimos hosts only Fleur's site.
