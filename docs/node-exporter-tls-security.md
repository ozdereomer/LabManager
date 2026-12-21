# Node Exporter and TLS Security

## Overview

LabManager uses an authenticated and encrypted connection
between Prometheus and Node Exporter.

Production deployment verified on December 8, 2026.

## Production Components

| Component | Version |
|---|---|
| Node Exporter | 1.13.1 |
| Prometheus | 3.16.0 |
| TLS minimum version | TLS 1.2 |
| Client authentication | Mutual TLS |

Node Exporter uses the official digest-pinned image:

    prom/node-exporter@sha256:7296504d4ada44b7d7ab4431e27e9f9900d8488f8d55842f4b12ae2704e16dfe

Prometheus uses the locally built security-verified image:

    labmanager-prometheus:3.16.0-security-verified

## Network Security

- Node Exporter listens on 172.20.0.1:9100.
- Prometheus scrapes the exporter using HTTPS.
- Client certificates are required and verified.
- The server certificate contains the expected IP SAN.
- UFW restricts access through the monitoring bridge.
- No Docker published port is required.
- Prometheus retains its existing persistent data volume.

The monitoring bridge and gateway must be reviewed
if the Docker monitoring network is recreated.

## Container Hardening

Node Exporter runs with:

- UID and GID 65534.
- Read-only container root filesystem.
- All Linux capabilities dropped.
- No-new-privileges enabled.
- Docker seccomp filtering.
- 256 MiB memory limit.
- One CPU limit.
- 128 PID limit.
- Restricted temporary filesystem.
- Read-only certificate and metric mounts.

Host networking, host PID namespace and host filesystem
access remain necessary for the selected monitoring design.

The host root mount uses read-only rslave propagation.
Recursive read-only enforcement is not guaranteed for
every dynamically propagated submount.

## Certificate Infrastructure

The deployment uses a dedicated certificate authority
and separate server and client certificates.

Production directories:

| Directory | Purpose |
|---|---|
| /etc/labmanager-monitoring/node-exporter-pki | Protected PKI storage |
| /etc/labmanager-monitoring/node-exporter-tls | Server TLS files |
| /etc/labmanager-monitoring/prometheus-node-exporter-tls | Client TLS files |

The CA private key is not mounted into either container.

Runtime TLS directories use root:nogroup ownership
and mode 0750. Runtime TLS files use mode 0440.

The protected PKI directory uses root ownership
and mode 0700.

Private keys must never be committed to Git.

## Certificate Expiration

Verified on December 8, 2026.

| Certificate | Expiration date | Remaining days |
|---|---|---:|
| CA | December 2, 2031 | 1820.5 |
| Server | December 3, 2027 | 360.5 |
| Client | December 3, 2027 | 360.5 |

These values are historical verification results,
not dynamically updated expiration information.

## Automated Certificate Monitoring

Repository files:

- deploy/scripts/collect-certificate-metrics.sh
- deploy/systemd/labmanager-certificate-check.service
- deploy/systemd/labmanager-certificate-check.timer

The installed script is owned by root:

    /usr/local/libexec/labmanager/collect-certificate-metrics.sh

The service does not execute a user-writable
repository script directly.

The timer runs daily at 05:00 Europe/Istanbul.

Persistent scheduling allows missed calendar
executions to run after the timer becomes active again.

The service uses filesystem restrictions,
private networking, capability removal,
and no-new-privileges.

## Certificate Metrics

Metrics are written atomically to:

    /var/lib/labmanager/metrics/labmanager_tls.prom

The metric file uses root:root ownership and mode 0644.

| Metric | Series |
|---|---:|
| labmanager_tls_certificate_expiry_timestamp_seconds | 3 |
| labmanager_tls_certificate_valid | 3 |
| labmanager_tls_check_success | 1 |
| labmanager_tls_check_timestamp_seconds | 1 |

The collector validates certificate trust, validity,
server IP identity, certificate purpose and CA consistency.

A readable but invalid certificate is represented
by a validity metric of zero.

A collection failure is represented by a
collection success metric of zero when the
collector can publish its result.

The script uses file locking and atomic replacement
to prevent concurrent writes from corrupting metrics.

## Certificate Alerts

| Alert | Condition | Severity | Duration |
|---|---|---|---|
| LabManagerTLSCertificateExpiringSoon | Less than 30 days remaining | warning | 5m |
| LabManagerTLSCAExpiringSoon | Less than 90 days remaining | warning | 5m |
| LabManagerTLSCertificateInvalid | Certificate validation fails | critical | 1m |
| LabManagerTLSCertificateCheckFailed | Collection fails | critical | 1m |
| LabManagerTLSCertificateCheckStale | Check older than 26 hours | warning | 5m |
| LabManagerTLSCertificateMetricsMissing | Required metrics missing | critical | 5m |

All certificate alerts use the component label tls.

Existing Alertmanager severity-based routing is reused.

Missing-metric alerts require a reachable Node Exporter.

Rule file:

    deploy/prometheus/rules/certificate-alerts.yml

Test file:

    deploy/prometheus/tests/certificate-alerts.test.yml

## Operational Verification

Inspect the timer:

    systemctl status labmanager-certificate-check.timer --no-pager

Run a manual certificate check:

    sudo systemctl start labmanager-certificate-check.service

Inspect service logs:

    sudo journalctl -u labmanager-certificate-check.service -n 30 --no-pager

Inspect the generated public metrics:

    sudo cat /var/lib/labmanager/metrics/labmanager_tls.prom

Validate production Prometheus configuration:

    sudo docker exec prometheus /bin/promtool check config /etc/prometheus/prometheus.yml

Run the repository alert tests:

    sudo bash deploy/scripts/test-prometheus-alerts.sh

The test runner also supports selecting an existing
local Prometheus image through LABMANAGER_PROMETHEUS_TEST_IMAGE.

## Verified Results

| Verification | Result |
|---|---|
| Certificate collector test scenarios | 14/14 passed |
| Certificate metric series | 8/8 available |
| Certificate alert scenarios | 29/29 passed |
| Certificate alert assertions | 51/51 passed |
| Complete Prometheus alert rules | 23 validated |
| Complete Prometheus test scenarios | 143/143 passed |
| Complete Prometheus alert assertions | 217/217 passed |
| Certificate notification routes | 6/6 passed |
| Production scrape targets | 3/3 up |
| Production alert rule health | 23/23 healthy |
| Active alerts at verification | 0 |
| Textfile collector errors | 0 |
| Prometheus restarts during alert reload | 0 |

The complete Prometheus regression was executed
using the production security-verified image.

## Certificate Renewal Policy

Certificate renewal is currently manual.

Begin renewal before the corresponding expiration
warning threshold is reached.

During renewal:

1. Verify the current certificate inventory.
2. Prepare replacement certificates and protected keys.
3. Verify the certificate chain, purpose and IP SAN.
4. Verify private key and certificate correspondence.
5. Back up the existing runtime configuration securely.
6. Deploy the replacement files with correct permissions.
7. Verify live mutual TLS authentication.
8. Run the certificate collector manually.
9. Confirm Prometheus target and alert health.

CA rotation requires coordinated trust changes
on both sides of the mutual TLS connection.

A complete certificate renewal rehearsal has
not yet been performed.

## Rollback and Recovery

The certificate alert integration backup is stored at:

    /var/backups/labmanager/certificate-alerts/20261208T092508Z

The backup contains the previous Prometheus configuration,
existing alert rules, container baseline and checksums.

Restore the previous configuration while preserving
the bind-mounted configuration file inode.

Validate the restored configuration with promtool
before sending SIGHUP to Prometheus.

Preserve the Prometheus persistent data volume.

A configuration formatting failure during installation
was successfully rolled back before the production reload.

A full post-reload rollback rehearsal has not been performed.

## Known Limitations

- Automatic certificate renewal is not implemented.
- The first naturally scheduled timer execution
  was not yet observed at verification time.
- Live certificate-specific email delivery was not tested.
- Daily certificate validation does not independently
  verify live TLS handshakes or private key correspondence.
- Early collector failures may prevent metric publication.
  Stale and missing-metric alerts provide additional coverage.
- The CA private key remains on the same physical host.
- Configuration backups are stored on the same host.
- Host networking and host filesystem visibility
  increase the exporter trust boundary.
- Remote GitHub Actions execution of the new tests
  has not yet been verified.
- Exact alert threshold boundaries and missing-metric
  recovery are not independently covered by every test.
- Container image vulnerability results are point-in-time
  findings and do not guarantee future vulnerability status.
