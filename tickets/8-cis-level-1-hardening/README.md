# Ticket #8 — [P3] CIS Level 1 hardening on the management VM

- **Ticket**: `#8` (`[P3] CIS Level 1 hardening on the management VM`)
- **Affected nodes / services**: `management` (`ucluster-too-management`, `10.8.1.166`)
- **Target SCAP Profile**: `xccdf_org.ssgproject.content_profile_cis_server_l1` (CIS Amazon Linux 2023 Benchmark for Level 1 - Server)

## Symptom / Requirement

Implement CIS Level 1 Server hardening on the `management` VM using OpenSCAP content built specifically for Amazon Linux 2023 from the latest upstream release (not the distro's packaged content, which omits this profile), minimize failed checks, share the scan report in `#ucluster-too`, and keep end-to-end Slurm job submission and `/home/shared` NFS working across reboots.

## Implementation & Evidence

- **Upstream SCAP Content**: Cloned and built latest official `ComplianceAsCode/content` release **`v0.1.83`** from source specifically for `al2023` (`./build_product al2023` → `ssg-al2023-ds.xml`).
- **Reusable Automation** (stored under `/home/ec2-user/cis-hardening/` on `management`):
  - `build_scap_content.sh` — reproducible upstream `ComplianceAsCode/content` (`al2023`) builder.
  - `harden.sh` — modular, idempotent, reboot-persistent hardening script covering 14 areas (unused kernel module blacklists in `/etc/modprobe.d/`, `/dev/shm` `nodev,nosuid,noexec`, package cleanup + `cronie`/`aide`, AIDE audit rules + cron + initialized DB, cron/at permissions, coredump restrictions, login banners, `chronyd -u chrony`, `journald`/`rsyslog` hardening preserving `loki` ACL, `sudoers` `use_pty`/`logfile`/`timestamp_timeout=5` preserving `ec2-user` NOPASSWD, account/umask/`TMOUT`/root password/`chage`/`sugroup`, PAM `pwquality`/`faillock`/`pwhistory`, SSH hardening drop-in `/etc/ssh/sshd_config.d/00-cis-hardening.conf` + host key perms, and 24 persistent `sysctl` settings).
  - `scan.sh` — reusable OpenSCAP scan runner & pass/fail summary script.
  - `baseline-report.html`, `baseline-results.xml`, `cis-report.html`, `cis-results.xml`, `README.md`.

## Scan Results (Post-Reboot)

| Scan | Pass | Fail | Not Applicable | Not Selected |
| --- | ---: | ---: | ---: | ---: |
| Baseline (`v0.1.83`) | 143 | **101** | 16 | 97 |
| Post-hardening (`10:30:02 UTC`, after `10:29:39 UTC` reboot) | **238** | **6** | 16 | 97 |

### Intentional Exclusions (6 Remaining Failures)

1. `service_nfs_disabled` — required so `management` exports `/export/home_shared` over NFS.
2. `service_rpcbind_disabled` — required by the NFS server stack.
3. `selinux_confinement_of_daemons` — custom monitoring/cluster/AWS daemons (`grafana`, `promtail`, `munged`, `amazon-ssm-agent`, `acpid`). (`selinux_state` is `notselected` in AL2023 CIS L1, so SELinux stayed `Permissive`.)
4. `mount_option_tmp_noexec` — kept executable so temporary helper/build scripts do not break.
5. `accounts_password_pam_retry` — `retry=3` is configured in `/etc/pam.d/system-auth` and `/etc/security/pwquality.conf`, while the upstream OVAL rule additionally expects `authselect` PAM symlinks not used by default on AL2023.
6. `rsyslog_remote_loghost` — logs are shipped via Promtail → Loki rather than remote syslog.

## Verification

- **Post-reboot scan**: `management` rebooted at `10:29:39 UTC`; post-hardening `cis-report.html` generated at `10:30:02 UTC` confirming **238 pass / 6 fail** (97.5% compliance, well under the `< 10` tier).
- **Services**: All 14 services `active` on `management` (`sshd`, `nfs-server`, `rpcbind`, `prometheus`, `alertmanager`, `loki`, `grafana-server`, `node_exporter`, `promtail`, `munge`, `chronyd`, `crond`, `rsyslog`, `auditd`), plus DNS resolution via `systemd-resolved`.
- **End-to-end Slurm gate**: Submitted real `sbatch --wait` job (Job ID `11`) from `login`, executed on `ucluster-too-compute01`, wrote output cleanly to `/home/shared/`.

## Reboot Status & Follow-up

- **Reboot tested**: Yes (`management` rebooted at `10:29:39 UTC` prior to final verification scan and Slurm E2E check).
- **FreeScout**: Closed `#8`.
- **Slack**: Upload `cis-report.html` to `#ucluster-too` for the Slack report deliverable.

*(AI assistance was used to build the hardening automation, run verification, and document this fix.)*
