# observability Specification

## Purpose
Metrics, logs, dashboards and phone alerts for the cluster.

## Requirements

### Requirement: Stack
Metrics SHALL use kube-prometheus-stack, logs VictoriaLogs, dashboards Grafana (grafana-operator).

#### Scenario: Scrape targets
- **WHEN** Prometheus targets are listed
- **THEN** Cilium, Envoy Gateway, cert-manager and Flux controllers are scraped

### Requirement: Alerts via Pushover
Alertmanager SHALL send to Pushover using ExternalSecret `alertmanager-secret` (1Password item `Pushover`).

#### Scenario: Firing alert
- **WHEN** an alert fires
- **THEN** a Pushover notification is sent

### Requirement: Daily PR digest
CronJob `pr-digest` (system) SHALL send one Pushover message daily at 08:00 Europe/Amsterdam listing open non-draft PRs of dave/* (count plus first 5), linking to https://git.altena.io/pulls, and stay silent when there are none.

#### Scenario: Open PRs
- **WHEN** there are open PRs at 08:00
- **THEN** one notification arrives with the count and titles
