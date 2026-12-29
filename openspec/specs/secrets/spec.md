# secrets Specification

## Purpose
Nothing secret lives in Git: every credential comes from 1Password through External Secrets.

## Requirements

### Requirement: 1Password via External Secrets
Secrets SHALL be pulled with ExternalSecret from ClusterSecretStore `onepassword` and consumed via envFrom, valueFrom or mounted secrets.

#### Scenario: New secret
- **WHEN** an app needs a credential
- **THEN** an ExternalSecret references the 1Password item and property

### Requirement: Single out-of-band secret
Only the 1Password Connect credentials SHALL be created outside GitOps, by `mise run bootstrap:onepassword`.

#### Scenario: Cold rebuild
- **WHEN** the cluster is rebuilt
- **THEN** bootstrap:onepassword restores Connect before Flux starts External Secrets
