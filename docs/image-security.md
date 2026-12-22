# Candidate image risk assessment

Updated 2026-12-22. The release gate remains closed. The workflow scans local runner images and publishes no image. A running container must be traced to its actual image ID before applying any conclusion here. Image IDs, repository digests and multi-platform index digests are different identifiers.

## Reading the scan

Each matrix job builds a candidate in an isolated runner. Trivy checks operating system packages and application dependencies at HIGH and CRITICAL severity, including records without fixes. Findings are deduplicated by package, version and advisory. The first nine distinct advisories in the annotations are examples. Read the full table in the job summary. A larger count on a different day can reflect changes in the advisory database. Treat scanner errors, missing scans and failed test jobs as incomplete.

No CVE is waived by this assessment. Require a patched image, or a reviewed decision recording affected versions, reachability evidence, mitigations, owner, expiry and a retest date. Do not remove system package metadata, exclude an advisory, or use a zero-finding comparison build to release a different image.

## Debian API and PostgreSQL

| Finding | Evidence and disposition |
|---|---|
| [CVE-2026-6653](https://security-tracker.debian.org/tracker/CVE-2026-6653) | Debian lists the trixie libxml2 package as vulnerable. The apparent version prefix hides a 2.9.14 base. No security update was listed for the scanned package. The source review found no application XML parsing route. PostgreSQL XML functionality remains a separate exposure. Inventory database extensions, privileged SQL access and import paths. Block promotion pending an approved fix or a fully tested migration decision. |
| [CVE-2026-146838](https://security-tracker.debian.org/tracker/CVE-2026-146838) | The glibc finding concerns CP1255 conversion. A UTF-8 database alone cannot prove every conversion path safe. Verify service locales and accepted import encodings. Check the next Debian security build. |
| [CVE-2026-16742](https://security-tracker.debian.org/tracker/CVE-2026-16742) | The advisory concerns systemd-homed and local managed accounts. A libsystemd0 package match alone does not establish whether the affected service is present. Confirm the executable inventory and relevant sockets on the exact image before classifying reachability. |
| [CVE-2026-154740](https://security-tracker.debian.org/tracker/CVE-2026-154740) and related SQLite records | The API uses PostgreSQL in Compose. Unit tests use SQLite. No application FTS5 query path was identified. Retain findings for the packaged library and check tools, importers and alternate database URLs before accepting risk. |
| [CVE-2026-144713](https://security-tracker.debian.org/tracker/CVE-2026-144713) and Kerberos dependencies | The proposed client policy requires SCRAM channel binding and disables GSS transport. Verify HBA methods and other clients independently. These settings do not patch packaged Kerberos libraries. |

Rebuild from a verified distribution security update when one is available. Avoid mixing unstable packages with stable PostgreSQL or transplanting shared libraries across distributions. A change of libc requires a logical migration rehearsal with independent integrity, collation and rollback checks. The Alpine comparison is limited to disposable fixtures. No production volume is mounted.

## Grafana

The pinned Grafana 13.4.0 build includes Go code in compiled binaries. Upgrading system libraries alone cannot replace this code. The c697a0e scan reported 14 HIGH or CRITICAL package matches, including Go stdlib, x/net and Tempo. Prefer a supported vendor release with the updated Go toolchain and embedded modules. Verify datasource provisioning, login, dashboards and upgrade rollback on a copy of Grafana state first.

The [Tempo query advisory](https://grafana.com/security/security-advisories/cve-2026-21728/) and [Tempo configuration advisory](https://nvd.nist.gov/vuln/detail/CVE-2026-28377) concern particular Tempo server features. Trivy reported a Go pseudo-version ending bcfe9f230c1d. Its history diverges from both v2.10.2 and v2.10.3. Comparing semantic version numbers does not establish whether both fixes were included. The supplied inventory contains no standalone Tempo service, and the repository dashboards reference Prometheus. Confirm the actual binary paths, active plugins, remote data sources and upstream fix commits before closing either record. Do not expose a live configuration endpoint for this check.

## Verification after a fix

1. Identify the build SHA, platform and image digest. Preserve the last verified image and configuration.
2. Check every candidate job, including the scanner distribution checksum, the complete findings table and all applicable tests. Never infer success from a skipped step.
3. Verify the application's authorization boundary and the actual backup identity after changes. Check a fresh authenticated dump and restore, correct ACLs and token version, TLS rejection cases, metrics and alerts.
4. Record residual risks and obtain explicit approvals for merge and production operations. Recheck deployed IDs, resource limits, health and unexpected ports after approval.
