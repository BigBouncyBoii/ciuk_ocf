# ucluster-too: findings and change log

Sweep at 10:24 UTC, read-only. Raw output in `sweeps/`.

## Faults found

| # | Node | Symptom | Root cause | Proposed fix | Status |
|---|------|---------|-----------|--------------|--------|
| 1 | mgmt | `prometheus` crash-loops (restart counter 560+) | `/opt/prometheus/prometheus.yml` line 4: `scrape_interval: 15` has no unit | `15s`, check with `promtool check config` | fixed, reboot-verified 10:30 |
| 2 | mgmt | `loki` crash-loops | `/opt/loki/loki-local-config.yml` line 13: `chunk_idle_period: not-a-duration` | a real duration (`5m`) | fixed, reboot-verified 10:29 and 10:46 (`/ready` 200) |
| 3 | mgmt | `System clock synchronized: no` | `/etc/chrony.conf` has `server 192.0.2.1 iburst` (TEST-NET, unreachable); other nodes sync to Amazon Time Sync | restore the AL2023 default chrony.conf (compare with wlm) | fixed (wlm's file), synced after reboot |
| 4 | mgmt | job output can't be written to the shared home | `/etc/exports`: `/export/home_shared *(ro,...)` | `rw`, then `exportfs -ra` | fixed, rw on all clients after reboot; Slurm job output written |
| 5 | wlm | `munge` failed at boot 09:34 (started by hand 09:38) | `/etc/munge/munge.key` is `0444`; munged refuses a group/world-readable key | `chmod 0400`; check the key's mode on every node | fixed, 0400 on all nodes after reboot |
| 6 | c01/c02 | `slurmd` "Unable to determine this slurmd's NodeName" until 10:22 | hostname was the EC2 default `ip-10-8-1-*` | fixed at ~10:23 (`ucluster-too-compute0N`, `preserve_hostname: true`) | fixed, survived 10:29 reboot |
| 7 | login, mgmt | hostname is still `ip-10-8-1-*` | probably cosmetic; Slurm only needs compute names to match | leave unless a ticket asks | note |

| 8 | mgmt | `alertmanager` crash-loop | `repeat_interval: 1` (no unit) | `1h` | fixed, see tickets/1-alertmanager-crash-loop |
| 9 | mgmt | names don't resolve (#4, #5) | static `/etc/resolv.conf` pointing at 8.8.8.8 | symlink to systemd-resolved; `/etc/hosts` block added too | fixed, resolves after reboot |
| 10 | mgmt | CIS L1 | baseline 101 failures | `~/cis-hardening/harden.sh` | 6 failures after reboot (10:30 scan) |

Post-reboot status checked 10:30-10:38 UTC with `verify.sh` and a Slurm job from login (jobs 12, 13). See PLAN.md.

## Things not to touch

- `ciuk26-selinux-trigger.timer` on mgmt is the organizers' mechanism. When SELinux goes Enforcing it raises a ticket: "Alertmanager crash-looping again after enabling SELinux". Correction (10:42): CIS L1 does **not** need Enforcing. `selinux_state` is not selected in the AL2023 cis_server_l1 profile, and the 10:30 scan reached 6 failures in Permissive. Stay Permissive unless a ticket asks. If one does: `restorecon` alone labels /opt binaries `usr_t`, so add `semanage fcontext -a -t bin_t` rules for the /opt service binaries first, then `restorecon -Rv /opt`, then reboot to test.
- The helpdesk database credentials visible in that script: never use them to edit tickets.

## Change log

(time UTC, node, change, who). Backups of every file I changed are in `/root/ciuk-backup/` on that node.

- 10:27 mgmt: prometheus.yml `scrape_interval: 15` -> `15s`; promtool OK; restarted. (Claude, for this user)
- 10:27 mgmt: loki `chunk_idle_period: not-a-duration` -> `5m`; `-verify-config` OK; restarted. (Claude)
- 10:27 mgmt: /etc/exports `ro` -> `rw`; `exportfs -ra`; write from login OK. (Claude)
- 10:27 wlm: `chmod 0400 /etc/munge/munge.key`; `munge -n | unmunge` Success. (Claude)
- ~10:29 wlm + mgmt rebooted by a teammate: all of the above held (munge up at boot, prometheus/loki 0 restarts, export rw).
- 10:33 mgmt: /etc/chrony.conf replaced with wlm's copy (restores `sourcedir /run/chrony.d`, drops `server 192.0.2.1`); synchronized: yes. The file had been changed at 09:44 today, an injected fault. (Claude)
- 10:42 mgmt: read-only audit of every fix (Claude, audit session). One command was not read-only: `sudo sysctl --system` reloaded the saved kernel settings, the same as a boot does, so the live values did not change. Found: #7 and the clock were fixed after the 10:29 reboot. The 10:30 CIS scan followed a `harden.sh` re-run. DNS alone now resolves every `ucluster-too-*` name. Ticket records corrected. 10:55: on compute02, touched and removed `/home/shared/.audit-<pid>` (write test); test job 18 from login, pinned to compute02, wrote `/home/shared/e2e/audit-18.out`. Job 17 (10:48) left no output file but ran with no slurmd error, after `/home/shared` mounted at 10:47:04, so there is no mount race.
- before 10:46 (logged as "~11:05") mgmt: pre-reboot checks of the files harden.sh changed after the 10:29 boot (fstab, sshd drop-in, sudoers, sysctl.conf, PAM, modprobe.d and more). `findmnt --verify` clean, `sshd -t` OK, `visudo -c` OK. The `sysctl -p /etc/sysctl.conf` load test returned rc=0; it re-applied the values harden.sh had already set, so nothing changed. The only fstab change is `/dev/shm` `nodev,nosuid,noexec`, already live. Login: no file in /etc changed since its 09:34 boot. (Claude, 08)
- 10:50 (logged as "~11:15"; file times 10:50:18 and 10:50:52) mgmt, CIS `rsyslog_files_groupownership` (the 7th failure after the 10:46 reboot): `/var/log/cloud-init.log` was back to `root:adm`. cloud-init re-applies ownership of its own logs at every boot (default `syslog_fix_perms` tries syslog:adm, then root:adm), undoing harden.sh's one-off `chgrp`. Added `/etc/cloud/cloud.cfg.d/99_cis_logperms.cfg` with `syslog_fix_perms: root:root` (merged cloud-init config confirms it), ran `chgrp root` on both cloud-init logs (loki ACL kept), and the single-rule oscap eval now passes. Added the same step to `~/cis-hardening/harden.sh` before `rsyslogd -N1`; `bash -n` OK, backup in `/root/ciuk-backup/harden.sh.pre-logperms`. harden.sh was not re-run. Proving it survives a reboot needs the next reboot. (Claude, 08)
- Teammates: compute hostnames (~10:23, ticket P1 Student 1), mgmt /etc/hosts Ansible block (10:26), dnf.conf + ansible install (10:31), Alertmanager (10:21, closed by Student 3), `~/cis-hardening` on mgmt (10:26).
- ~11:28 mgmt, ticket #13 (Student 3 / James): `setfacl -m u:loki:r-- /var/log/secure` and the same grant in the postrotate block of `/etc/logrotate.d/rsyslog`. Checked by f0 at 11:36: no denial since 11:28:37, sshd and sudo lines in Loki, CIS still 6. A `harden.sh` re-run keeps it (`chmod 0640` leaves the ACL mask at `r--`). Not yet reboot-tested; due at 12:15.
- 12:09 mgmt, CIS `mount_option_tmp_noexec` (Student 4 / Gemini): backed up `/etc/fstab` -> `/root/ciuk-backup/fstab.pre-tmp-noexec` and `~/cis-hardening/harden.sh` -> `/root/ciuk-backup/harden.sh.pre-tmp-noexec`; added `tmpfs /tmp tmpfs defaults,nodev,nosuid,noexec 0 0` to `/etc/fstab` (`findmnt --verify` clean), remounted `/tmp` with `nodev,nosuid,noexec`, and patched `harden_dev_shm()` in `~/cis-hardening/harden.sh` (`bash -n` OK, not re-run; synced to repo along with 08's 10:50 cloud-init fix). Full oscap scan at 12:09:59 (`post-tmp-results.xml` / `post-tmp-report.html`): **239 pass / 5 fail** (`accounts_password_pam_retry`, `rsyslog_remote_loghost`, `selinux_confinement_of_daemons`, `service_rpcbind_disabled`, `service_nfs_disabled`); `ansible --version` and `sudo` OK. Not yet reboot-tested; due at 12:15.

## Ticket map (10:35)

| Ticket | Owner | State on cluster | Board |
|---|---|---|---|
| [P1] Slurm jobs stuck in pending | Student 1 | fixed (srun -N2 OK, sbatch output in /home/shared); compute reboot not yet tested | open |
| [P2] Cannot write to shared home directory | unassigned | fixed (Claude) | open: close it |
| [P3] Management node's clock won't sync | unassigned | fixed (Claude) | open: close it |
| [P3] ssh wlm fails to resolve | unassigned | fixed (teammate /etc/hosts); same fault as below | open: close it, cite the Note |
| [P3] Compute node unreachable by hostname | Student 4 | fixed (same fault) | open: close it, cite the Note |
| [P3] Cannot SSH to any of our nodes by name | Student 3 | fixed (same fault) | closed |
| [P3] Need Ansible on the management node | Student 4 | fixed (ansible-core 2.15.3 installed) | open: close it |
| [P3] Default account passwords still active | Student 4 | each student changes their own | open |
| [P3] CIS Level 1 hardening | Student 4 | in progress (`~/cis-hardening`) | open |
| [P3] Alertmanager service failing to start | Student 3 | running | closed |
| (none yet) Prometheus / Loki crash-loop, wlm munge key | n/a | fixed ahead of their tickets | expect these to arrive later |
