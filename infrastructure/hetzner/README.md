# Hetzner infrastructure (OpenTofu)

Declares the Object Storage buckets this lab rents at Hetzner: the off-site
kopiur replica and, in phase 2, the OpenTofu state (ADR-0002). The edge VPS
`deimos` moved to its own repo (`dave/deimos`, see the ADR-0003 amendment).

Secrets never touch Git: OpenTofu reads them from 1Password via `op run`
(`.env.op` holds references, not values). Run everything through mise:

```
mise run tofu:init
mise run tofu:plan
mise run tofu:apply
```

## One-time bootstrap (human steps)

Hetzner has no API for account creation or for Object Storage credentials, so
these are done once in the Console.

1. **Account + project.** https://console.hetzner.cloud → project `homelab`
   (shared with deimos). Enable 2FA.
2. **Object Storage credentials.** Console → Object Storage → *Manage
   credentials* → create **two** key pairs in the same project:
   - `tofu-admin` → fields `s3_admin_access_key` / `s3_admin_secret_key`
     (used only by OpenTofu), in 1Password `Homelab/hetzner`.
   - `kopiur` → fields `s3_kopiur_access_key` / `s3_kopiur_secret_key` (used
     by the cluster via ExternalSecret).

   Hetzner keys are project-wide (Ceph RGW, no IAM), so "least privilege" here
   means separate keys you can rotate independently, not bucket scoping.
3. `mise run tofu:init && mise run tofu:apply`.
4. **Move state off your laptop** (phase 2): uncomment the `backend "s3"`
   block in `versions.tf`, fill in the bucket name from the outputs, then
   `mise run tofu:init -- -migrate-state`.

## Verifying assumptions

Object Storage locations: `fsn1`, `nbg1`, `hel1`. Bucket names are unique per
location, hence the `prefix` variable.

## Renovate

The `terraform` manager picks up `required_providers` versions in
`versions.tf`; `opentofu` itself is pinned in `.mise.toml`.
