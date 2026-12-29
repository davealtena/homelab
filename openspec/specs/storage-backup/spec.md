# storage-backup Specification

## Purpose
App state lives on local NVMe and is backed up to the Synology; the Synology holds bulk data.

## Requirements

### Requirement: Storage tiers
App state SHALL use `openebs-hostpath` on NVMe; `nfs-csi-sc` (Synology) is for bulk/shared data only (media, kopiur repo, Paperless consume).

#### Scenario: New app PVC
- **WHEN** an app stores state
- **THEN** it uses openebs-hostpath and opts into kopiur backup

### Requirement: kopiur backups
Apps SHALL opt in via components/kopiur/backup (deploy-or-restore PVC) or components/kopiur/policy; the repository is ClusterRepository `nas` on /volume1/kopiur; CNPG is dumped with pg_dumpall via a stream source.

#### Scenario: Restore on fresh PVC
- **WHEN** an app PVC is created empty
- **THEN** the populator restores the latest snapshot

### Requirement: Deimos mirror
CronJob `deimos-backup` (system) SHALL pull the deimos restic repository daily at 05:30 Europe/Amsterdam over read-only SFTP to NFS 192.168.1.200:/volume1/deimos-backup, key from 1Password `deimos`.

#### Scenario: Pull
- **WHEN** the job runs
- **THEN** the share mirrors the VPS repository; see infra spec backup-strategy

## Open
- No off-site copy yet (Hyper Backup to a Hetzner Storage Box is the plan).
