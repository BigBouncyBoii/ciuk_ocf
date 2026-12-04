# UCLuster Too — CIUK26 Cluster Support Challenge Report (Draft, 12:21 UTC)

**Team:** UCLuster Too (Bobby, Eric, James, Ada) | **Date:** 4 December 2026 | **Cluster:** 5× Amazon Linux 2023 nodes (`management`, `login`, `wlm`, `compute01`, `compute02`)

---

## Shift Scorecard

- **Tickets Resolved:** 15 / 16 closed (`#1`–`#15`); `#16` (`Alertmanager crash-looping again after enabling SELinux`, triggered at `12:10 UTC`) verified healthy post-reboot and pending final closure
- **CIS Level 1 (`management`):** 101 -> **5 failures** (**239 / 244 passing, 98.0%** — top `<10` tier, reboot-verified `12:14 UTC` with zero re-apply)
- **Reboot Verification:** Full 5-node simultaneous reboots completed at **10:46 UTC** and **12:11 UTC** with zero failed systemd units and `SELinux=Enforcing` across all 5 nodes
- **End-to-End Slurm + NFS:** Verified real `sbatch` jobs submitted from `login`, executed across `compute01`/`compute02` (Jobs `33` & `34` post-`12:11` reboot), writing cleanly to `/home/shared`

---

## 1. What We Completed

### HPC Scheduling & Shared Storage (`#2`, `#3`, `#11`)
- **#2 [P1] Slurm jobs stuck in pending:** Compute nodes booted with EC2 default hostnames (`ip-10-8-1-*`), preventing `slurmd` from matching `NodeName`. Set persistent hostnames (`ucluster-too-compute01`, `ucluster-too-compute02`) with `preserve_hostname: true` and verified E2E jobs on both nodes.
- **#3 [P2] Cannot write to shared home directory:** `/etc/exports` on `management` exported `/export/home_shared` read-only (`ro`). Switched to `rw`, reloaded `exportfs -ra`, and verified write access from login and compute nodes across reboots.
- **#11 [P1] Munge key permissions:** `/etc/munge/munge.key` on `wlm` had mode `0444` (world-readable), causing `munged` to refuse startup. Restricted permissions to `0400` and verified `munge -n | unmunge` after reboot.

### Monitoring & Logging Stack (`#1`, `#12`, `#13`, `#14`)
*Recurring pattern: broken duration syntax in `/opt/` configs (each a separate service/fix) and missing log read permissions.*
- **#1 [P3] Alertmanager crash-loop:** `repeat_interval: 1` (missing unit) in `/opt/alertmanager/alertmanager.yml` -> `1h`; validated with `amtool`.
- **#12 [P3] Loki crash-loop:** `chunk_idle_period: not-a-duration` in `/opt/loki/loki-local-config.yml` -> `5m`; verified `/ready` returns `200`.
- **#14 [P3] Prometheus won't start:** `scrape_interval: 15` (missing unit) in `/opt/prometheus/prometheus.yml` -> `15s`; validated with `promtool`. *(Spotted proactively during our initial 5-node read-only sweep before the ticket arrived.)*
- **#13 [P3] Auth log not reaching Loki:** Promtail runs as `loki` and got `permission denied` on `/var/log/secure`. Granted minimal read-only ACL (`setfacl -m u:loki:r-- /var/log/secure`) plus a persistent `logrotate` postrotate hook; confirmed live `sshd`/`sudo` entries arriving in Loki without disturbing CIS compliance.

### Networking, Time, Tooling & Access (`#4`, `#5`, `#10`, `#6`, `#7`, `#9`)
- **#4 / #5 / #10 [P3] Hostname & SSH resolution (only true duplicates):** Static `/etc/resolv.conf` pointed at `8.8.8.8` instead of VPC DNS and local team aliases were missing. Restored the `systemd-resolved` symlink (`10.8.0.2`) and `/etc/hosts` block. Documented the shared root cause in an internal **Note** on `#4` and closed duplicates `#5` and `#10` referencing it.
- **#6 [P3] Default account passwords:** Rotated all six FreeScout accounts (`student1`–`student6`) and verified the default password is rejected across every account.
- **#7 [P3] Need Ansible on management:** Removed `exclude=ansible ansible-core` from `/etc/dnf/dnf.conf` and installed `ansible` / `ansible-core` (`2.15.3`).
- **#9 [P3] Management clock won't sync:** Replaced unreachable `server 192.0.2.1` in `/etc/chrony.conf` with the stock AL2023 config (`sourcedir /run/chrony.d` -> Amazon Time Sync `169.254.169.123`).

### Security Compliance — `#8 [P3]` CIS Level 1 Hardening (`management`)
- **Approach:** Since AL2023's packaged SCAP content omits `xccdf_org.ssgproject.content_profile_cis_server_l1`, we built upstream `ComplianceAsCode/content` **`v0.1.83`** from source for `al2023` and created reusable scripts (`build_scap_content.sh`, `harden.sh`, `scan.sh`) under `/home/ec2-user/cis-hardening/`.
- **Outcome:** Cut failures from **101** (`143/244` pass) to **5** (`239/244` pass, **98.0%**, including persistent `noexec` on `/tmp`), clearing the highest `<10` tier with a 4-rule safety margin while keeping all 14 services, NFS, and Slurm E2E healthy. HTML scan report shared in `#ucluster-too`.
- **Reboot verification (`12:14 UTC`):** Our `10:46 UTC` clean-boot scan surfaced a 7th failure because `cloud-init` resets its log file group to `adm` on boot; we added `/etc/cloud/cloud.cfg.d/99_cis_logperms.cfg` (`syslog_fix_perms: root:root`) and persistent `noexec` on `/tmp` (`/etc/fstab`). Both survived the `12:11 UTC` simultaneous 5-node reboot with zero re-apply under `SELinux=Enforcing` (**239 pass / 5 fail**, `final-post-reboot-report.html`).
- **#15 [P2] SELinux is not enforcing:** Fixed mislabeled binaries/paths (`restorecon -RF` on `/usr/local/bin`, `/opt/slurm`, `/opt/alertmanager`, `/etc/ssh`, etc.), set `SELINUX=enforcing` in `/etc/selinux/config`, and verified `Enforcing` across all 5 cluster nodes with 0 AVC denials and Slurm Jobs `33` & `34` passing after the `12:11 UTC` simultaneous reboot.

---

## 2. Active Ticket, Intentional Exclusions & Deferred Items

### Active Ticket
- **#16 [P2] Alertmanager crash-looping again after enabling SELinux:** Triggered at `12:10 UTC` when SELinux switched to Enforcing; because Alertmanager's `/opt/alertmanager` labels were corrected beforehand, Alertmanager stayed `active` with `0` restarts through the `12:11 UTC` reboot (`[confirm closed before 12:35 freeze]`).

### 5 Intentionally Skipped CIS Checks (`management`)
Because CIS scoring caps at `<10` failures and forfeits all tier points if Slurm/NFS fails, we kept five checks intentionally skipped rather than risking live cluster breakage:
1. **Disable NFS (`service_nfs_disabled`) & rpcbind (`service_rpcbind_disabled`) (2 checks):** Required to serve `/home/shared` to login and compute nodes (`nfs-server.service` depends on `rpcbind.socket`); disabling breaks shared storage and fails the mandatory Slurm grading check.
2. **SELinux daemon confinement (`selinux_confinement_of_daemons`):** 9 custom `/opt/` monitoring and HPC daemons (`grafana`, `promtail`, `loki`, `prometheus`, `alertmanager`, `munged`, `amazon-ssm-agent`, `acpid`, `systemd-inhibit`) run in `unconfined_service_t` without stock AL2023 policies.
3. **Password retry PAM check (`accounts_password_pam_retry`):** `retry=3` is already enabled in `/etc/pam.d/system-auth`, `/etc/pam.d/password-auth`, and `/etc/security/pwquality.conf`; the upstream OVAL rule hard-requires Red Hat `authselect` (`oval:ssg-enable_authselect:def:1`), which AL2023 does not use by default.
4. **Remote rsyslog server (`rsyslog_remote_loghost`):** Central logging uses Promtail -> Loki rather than remote syslog, and there is no external syslog host.

### Other Observed Items Deliberately Left Untouched
- **Non-management Promtail (`login`, `wlm`, `compute01/02`):** Shipped pointing at `localhost:3100` (Loki runs on `management` only) without `/var/log/secure` ACLs. Unticketed from the base image; left scoped to `management` (`#13`) to avoid unnecessary cross-node risk.
- **Slurm `InvalidAccount` backfill wait (1–28 s):** With accounting disabled, `sbatch` jobs briefly display `InvalidAccount` before backfill dispatches and completes them cleanly; left untouched rather than risking `slurm.conf` churn.

---

## 3. Shift Summary & Key Takeaways

An early read-only sweep across all five nodes uncovered Loki, Prometheus, and WLM `munge` faults before their tickets even landed and highlighted the recurring config-duration failure pattern. Treating **reboot persistence** as a first-class gate — rehearsing full 5-node simultaneous reboots with zero re-apply — directly caught the `cloud-init` log-permission regression on `#8` with ample time to fix it cleanly.

---

*AI Acknowledgement: AI assistance (Claude and Gemini) was used during this challenge for cluster diagnostics, drafting hardening and verification scripts, documentation, and preparing this report. All configuration changes were reviewed and verified by the team against live cluster state and full-cluster reboots.*
