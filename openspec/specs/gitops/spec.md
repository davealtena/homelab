# gitops Specification

## Purpose
The cluster state is declared in Git and reconciled by Flux; the host by comin.

## Requirements

### Requirement: Flux from Forgejo
Flux SHALL reconcile `kubernetes/` from Forgejo dave/homelab; GitHub is a read-only push-mirror of main.

#### Scenario: Merge to main
- **WHEN** a PR is squash-merged on Forgejo
- **THEN** Flux applies it after reconciliation and GitHub receives the mirror

### Requirement: App structure
Each app SHALL have ks.yaml plus app/{ocirepository,helmrelease,kustomization}.yaml, a pinned chart tag, schema headers, and be listed in its namespace kustomization.yaml.

#### Scenario: New app
- **WHEN** an app is added
- **THEN** flux:diff renders it and CI flate passes

### Requirement: Host via comin
The NixOS host (phobos) SHALL apply nixos/ from Forgejo through comin within about 2 minutes of a merge; k3s minor is pinned by k3sMinor.

#### Scenario: Host change
- **WHEN** nixos/ changes on main
- **THEN** comin switches the system and the NixOS Eval check has passed beforehand

## Decisions
- Forgejo is primary since 2026-10-26 (ADR-0004). Cold rebuild needs the GitHub mirror as temporary sync.url.
