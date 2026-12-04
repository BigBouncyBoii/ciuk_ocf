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
| Post-hardening (`10:30:02 UTC`, after `10:29:39 UTC` reboot, **but `harden.sh` re-run at 10:29:52 first**) | 238 | 6 | 16 | 97 |
| Rehearsal (`10:47:29 UTC`, after the `10:46:48 UTC` reboot, **no re-apply**; `rehearsal-results.xml`) | **237** | **7** | | |

The 10:30 scan does not prove persistence: `harden.sh` was replaced at 10:29:51 and re-run 13 s after boot, rewriting about 30 files in `/etc`. The 10:47 scan is the real persistence test. `sudo` logs show only `oscap` ran after that boot. It found the six exclusions below plus `rsyslog_files_groupownership`. Seven failures is still under the 10 tier. Cause of the seventh: cloud-init resets the group of its own log files at every boot. ciuk-ocf-08 added `/etc/cloud/cloud.cfg.d/99_cis_logperms.cfg` (`syslog_fix_perms: root:root`) and a matching step in `harden.sh` at 10:50 UTC. That change has not yet been through a reboot. The repo copy of `harden.sh` predates it, so copy the 10:50:52 version back from management.

### Intentional Exclusions (6 of the 7 failures after the 10:46 reboot)

1. `service_nfs_disabled` — required so `management` exports `/export/home_shared` over NFS.
2. `service_rpcbind_disabled` — required by the NFS server stack.
3. `selinux_confinement_of_daemons` — custom monitoring/cluster/AWS daemons (`grafana`, `promtail`, `munged`, `amazon-ssm-agent`, `acpid`). (`selinux_state` is `notselected` in AL2023 CIS L1, so SELinux stayed `Permissive`.)
4. `mount_option_tmp_noexec` — kept executable so temporary helper/build scripts do not break.
5. `accounts_password_pam_retry` — `retry=3` is configured in `/etc/pam.d/system-auth` and `/etc/security/pwquality.conf`, while the upstream OVAL rule additionally expects `authselect` PAM symlinks not used by default on AL2023.
6. `rsyslog_remote_loghost` — logs are shipped via Promtail → Loki rather than remote syslog.

## Verification

- **Post-reboot scan**: `rehearsal-report.html`, taken at `10:47:29 UTC` after the `10:46:48 UTC` reboot with nothing re-applied, shows **237 pass / 7 fail**. The earlier `cis-report.html` (238/6, `10:30:02 UTC`) followed a `harden.sh` re-run, so it does not prove persistence.
- **Services**: All 14 services `active` on `management` (`sshd`, `nfs-server`, `rpcbind`, `prometheus`, `alertmanager`, `loki`, `grafana-server`, `node_exporter`, `promtail`, `munge`, `chronyd`, `crond`, `rsyslog`, `auditd`), plus DNS resolution via `systemd-resolved`.
- **End-to-end Slurm gate**: Submitted real `sbatch --wait` job (Job ID `11`) from `login`, executed on `ucluster-too-compute01`, wrote output cleanly to `/home/shared/`.

## Reboot Status & Follow-up

- **Reboot tested**: Yes, by the 10:46:48 UTC reboot of all five nodes with no re-apply (7 failures, see above). Slurm jobs 16 and 17 then ran on compute01 and compute02 at 10:48:25. Before that, `/etc/fstab`, `sudoers` and the sshd drop-in rewritten at 10:29:52 had been checked with `findmnt --verify`, `visudo -c` and `sshd -t` (all clean).
- **FreeScout**: Closed `#8`.
- **Slack**: Upload the report from the most recent scan taken after a reboot with no re-apply (now `rehearsal-report.html`; after 12:15, that reboot's scan) to `#ucluster-too`, with "101 to N failures".
