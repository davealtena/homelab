# Home Operations — Agent Guide

Single-node home Kubernetes cluster, GitOps with Flux. Node: `phobos`, cluster
`society`, running on NixOS + k3s. This file is the source of truth for AI agents
working in this repo (Claude Code reads it via `CLAUDE.md`, which imports it).
General, stack-agnostic working standards live in the user's global config and
also apply. For a system-level overview (hardware, GitOps flow, what runs where)
see `docs/architecture.md`.

## Layout

```
kubernetes/
├── apps/<namespace>/<app>/   # applications (Flux-managed)
└── flux/                     # Flux entrypoint; flux/ks.yaml defines the
│                             #   `phobos-apps` Kustomization (path ./apps,
│                             #   substituteFrom cluster-settings)
.forgejo/workflows/           # CI on Forgejo Actions (flux-diff, labeler, tofu-validate); PR reviews by Kritika (`dev/kritika`, `.kritika.yaml`)
nixos/                        # NixOS flake for the phobos host (k3s, Cilium, networking)
infrastructure/<name>/        # OpenTofu root modules (none right now; `tofu:fmt` validates each). The edge VPS lives in dave/deimos
.mise.toml                    # mise: pinned tools (yq, flate) + ops tasks (bootstrap, flux, kubernetes, tofu)
```

## Stack

| Area          | Tool                                                              |
| ------------- | ---------------------------------------------------------------- |
| Host          | NixOS 26.05 flake → single-node k3s (flannel/kube-proxy/servicelb/traefik/local-storage disabled); host GitOps via comin |
| GitOps        | Flux (flux-operator + OCIRepository-sourced Helm charts)         |
| CI            | Forgejo Actions (in-cluster runner, k8s jobs) + renovate-operator; Git source of truth is Forgejo `dave/homelab`, GitHub is a push-mirror |
| Charts        | bjw-s `app-template` for most apps                              |
| Network       | Cilium (kube-proxy replacement, L2 announcements), Envoy Gateway, external-dns, Cloudflare Tunnel |
| Storage       | OpenEBS hostpath (`openebs-hostpath`, default; all app state on local NVMe); csi-driver-nfs → Synology NFS (`nfs-csi-sc`, bulk/shared only: media, kopiur repo, Paperless consume) |
| Backups       | kopiur → Kopia repository on the Synology (`/volume1/kopiur`); CNPG via `pg_dumpall` stream source; second copy = Synology Hyper Backup |
| Secrets       | External Secrets + 1Password (ClusterSecretStore `onepassword`); nothing secret lives in Git |
| Observability | Metrics: kube-prometheus-stack (Prometheus/Alertmanager); Logs: VictoriaLogs; Dashboards: Grafana (grafana-operator); badges: kromgo |

## App conventions

Each app: `kubernetes/apps/<ns>/<app>/ks.yaml` + `.../app/{ocirepository,helmrelease,kustomization}.yaml` (+ `externalsecret.yaml` when secrets are needed; optional `app/resources/`).

- YAML LSP schema header right under `---`, e.g. `# yaml-language-server: $schema=https://k8s-schemas.bjw-s.dev/...`.
- `OCIRepository.spec.ref.tag` pinned to an explicit version (Renovate bumps via PR).
- `HelmRelease.spec.chartRef` → the OCIRepository; app-template apps configure `values.controllers/containers/service/route/persistence`.
- `ExternalSecret` pulls from 1Password (`remoteRef.key: <1pw item>`) via ClusterSecretStore `onepassword`, consumed via `envFrom: secretRef` or `valueFrom`.
- `ks.yaml`: `metadata.name: &app <name>` (no `metadata.namespace`: the namespace `kustomization.yaml` sets `namespace: <ns>`), `targetNamespace`, `sourceRef.namespace: flux-system`, `healthChecks`, `wait: true`, `dependsOn` entries always carry `namespace:` (cross-namespace).
- New app → also add its `ks.yaml` to the namespace `kustomization.yaml`. See the `add-app` skill.

## Common operations

- Reconcile: `flux reconcile source git flux-system` then `flux reconcile kustomization <name> -n <ns>` or `flux reconcile hr <name> -n <ns>`. Flux Kustomizations live in their app namespace (bjw-s layout); only `phobos-apps` is in `flux-system`.
- Status: `flux get kustomizations -A`, `flux get hr -A`.
- mise tasks (`mise tasks` lists them): `mise run bootstrap:*` (nixos/cilium/onepassword/flux), `flux:*` (reconcile, diff, build/apply/delete-ks), `kubernetes:*`, `tofu:*`. Bootstrap reads chart versions from the OCIRepository manifests, so it never drifts from Flux.
- Local render/diff: `mise run flux:diff` (same `flate` check as CI) or `mise run flux:build-ks <ks-name>`.
- Host changes: edit `nixos/`, open a PR (the `NixOS Eval` check evaluates the system); after merge **comin** on phobos polls Forgejo and switches within ~2 min (`journalctl -u comin`, metrics :4243). `mise run bootstrap:nixos` is the manual fallback (first install, or when comin itself is broken). Kubernetes minor = `k3sMinor` in `nixos/modules/k3s.nix` (Renovate PR, one minor at a time); nixpkgs patch level = weekly flake.lock PR.
- Prefer GitOps over live `kubectl` changes; if a live change is needed for triage, reconcile it back into Git.
- Git: `origin` is Forgejo (`https://git.altena.io/dave/homelab`, API token in 1Password `forgejo`); PRs are opened/merged there (squash). GitHub `davealtena/homelab` is a read-only push-mirror of `main` — never push to it directly.

## Repo-specific notes

Non-obvious "why is it like this" facts you can't infer from a single file:

- **Cilium is bootstrapped imperatively then adopted by Flux.** CNI must exist before Flux; the running values live in `apps/kube-system/cilium/app/helm-values.yaml` and are re-installed by `mise run bootstrap:cilium`. L2 announcements advertise the Envoy gateway LB IPs (.130/.131) on the LAN.
- **csi-driver-nfs has fsGroupPolicy disabled** (`feature.enableFSGroupPolicy: false`). NFS + kubelet's recursive fsGroup chown chokes on special files; apps run as their own UID and the restored data already owns the right UID. The CSIDriver object is immutable — changing this needs a delete + recreate.
- **Flux postBuild `substituteFrom`** (cluster-settings) runs envsubst over every manifest. Shell `${VAR}` in a manifest (e.g. a CronJob script) must be escaped as `$${VAR}` or Flux replaces it with an empty string.
- **Flux reads Git from Forgejo, which Flux itself deploys.** On a cold rebuild Forgejo does not exist yet: temporarily set `sync.url` in `apps/flux-system/flux-operator/instance/helm-values.yaml` to the GitHub mirror, bootstrap, then switch back once `dev/forgejo` is up (the mirror is always current: `sync_on_commit`).
- **Forgejo Actions runner uses the k8s plugin**, the controller and every job (a Kubernetes Job) live in their own namespace `forgejo-runner`, Forgejo itself in `dev` (bjw-s layout) (image `ghcr.io/bjw-s-labs/forgejo-runner`); only the `ubuntu-latest` label exists, there is no Docker/DinD. Workflows `uses:` full `https://github.com/...@<sha>` refs. The runner is registered with a shared secret (`forgejo-cli actions register`), uuid/token in 1Password `forgejo-runner`.
- **1Password Connect credentials are the only out-of-band secret.** `security/onepassword-secret` is created by `mise run bootstrap:onepassword` from the vault itself (before Flux, so External Secrets can start) (document `onepassword-connect-credentials` + item `onepassword-connect`). `OP_SESSION` must be the base64-encoded credentials file, not the raw JSON — Connect fails with `illegal base64 data` otherwise.
- **Backups are kopiur** (`apps/system/kopiur`): ClusterRepository `nas` on the Synology NFS export `/volume1/kopiur`; apps opt in via `components/kopiur/backup` (policy + schedule + Restore + PVC with `dataSourceRef`, deploy-or-restore) or `components/kopiur/policy` (backup-only for chart-owned PVCs) with `postBuild.substitute` (`APP`, `KOPIUR_CLAIM`, `KOPIUR_CAPACITY`, `KOPIUR_MOVER_UID/GID`, `KOPIUR_SCHEDULE`, `KOPIUR_IGNORE`). `copyMethod: Direct` (no CSI snapshots on hostpath). CNPG is dumped via a kopiur stream source (`pg_dumpall`), no CronJob. Cutover of an existing PVC is snapshot-gated: snapshot → suspend HR + Kustomization → delete deployment, finished mover jobs and PVC → reconcile → populator restores → resume.

## Conventions reminder

- Conventional commits + `--signoff` (`-s`).
- When adding/changing an app, copy the structure and schema headers of a nearby existing app rather than inventing fields.
- Verify against authoritative docs / proven references before hand-rolling config; cite the source.

## PR Review Standards

Instructions for the AI PR reviewer, Kritika (`apps/dev/kritika`): it reads `.kritika.yaml`,
this file as context, the PR and the repository, and runs commands in a gVisor-sandboxed runner.
For dependency-bot PRs (Renovate) the description embeds upstream release notes/changelogs — use them to judge whether a bump is breaking. Routine bumps
auto-merge and are skipped; only **gated** bot PRs reach the reviewer (majors +
cluster-critical charts, labeled `review/required`). Be quiet unless there's a real
problem; only `critical`/`high` fail the check. Default to silence over nitpicking.

**Flag (high-value, evaluable from the diff):**

- **Leaked secrets** → `critical`. Any plaintext credential/token/key/password added
  inline. Secrets MUST come from `external-secrets` (1Password). An
  `ExternalSecret`/`*SecretStore` reference is correct, not a leak.
- **Security/privilege relaxations** → `high`. `privileged: true`, `hostNetwork`/`hostPID`,
  dropping a `securityContext`/`readOnlyRootFilesystem`, loosening a Pod Security
  Admission label (e.g. `restricted` → `privileged`), or broad RBAC (`cluster-admin`,
  `*` verbs/resources) — unless the diff/commit gives a clear reason.
- **Broken GitOps structure** → `high`. A new app missing its `ks.yaml` (or not wired
  into the namespace `kustomization.yaml`), a HelmRelease/OCIRepository with an unpinned
  version/tag, or a missing/wrong schema header. Note: Actions pinned by commit SHA
  (e.g. `uses: https://github.com/actions/foo@abc1234 # v2`) is correct and intentional —
  Renovate is configured with `helpers:pinGitHubActionDigests`. Never flag SHA-pinned Actions.
- **Breaking / data-loss changes** → `high` (or `critical` for data loss). Removing or
  renaming a resource others depend on, API-version or CRD changes, deleting a PVC, or
  changing a StorageClass / reclaim policy.
- **Correctness bugs in changed lines** → severity to taste. YAML that won't parse,
  wrong namespace/selector, typo'd image ref.

**Do NOT flag (known-good here — avoids false positives):**

- Internal `*.svc.cluster.local` URLs, ClusterIP endpoints, or private RFC1918 IPs.
- "This won't take effect" — changes apply via Flux after merge; that's expected.
- Missing CPU/memory limits or requests — a style preference here, not a blocker.
- `install.crds: CreateReplace` or `upgrade.crds: CreateReplace` on a HelmRelease — this
  is the standard pattern here for charts that ship CRDs (kube-prometheus-stack, cert-manager,
  etc.). Do not flag it as a downtime or conflict risk.
- CRD availability concerns when a chart installs its own CRDs (`crds.enabled: true` or
  `install.crds: CreateReplace`). If the chart itself brings the CRD, it is always present
  by the time the CR is applied.
- Removing stale configuration (old paths, unused references, obsolete keys) — this is
  cleanup, not a security or correctness issue. Specifically: removing a `key_file` pointing
  to a non-existent path is safe cleanup, not secret exposure.
- Soft runtime dependencies between services (e.g. "X needs Y to be running first"). Flux
  `dependsOn` handles hard ordering; soft dependencies like a metrics scrape endpoint being
  unavailable temporarily are not blocking issues.
- A finding you immediately contradict in the same sentence (e.g. "X is missing — but the
  PR already adds it"). If the diff fixes the issue, do not raise it as a finding.

## Specs and context

- `openspec/specs/` holds what the cluster does today (gitops, secrets, storage-backup, network-access, observability); `openspec/changes/` holds proposed work. Config and workflow: `openspec/config.yaml`.
- Changes that also touch deimos or the Synology live in `~/git/home/infra/docs/openspec`, not here.
