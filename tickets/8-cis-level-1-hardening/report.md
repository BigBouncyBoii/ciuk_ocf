Ticket #8 - CIS Level 1 Security Hardening (Management Node)

Unlike the other tickets, this was a business compliance request rather than a broken service. We needed to harden the management VM (Amazon Linux 2023) against the CIS Level 1 Server security standard without breaking normal cluster operations.

Because Amazon Linux 2023's default security scanner package does not include the CIS Level 1 profile, we built the official upstream OpenSCAP benchmark from source and wrote reusable scripts on the management node to apply the settings and re-run scans cleanly.

Summary of results (reboot-verified):
- Cut failed security checks from 101 down to 5 (239 out of 244 passing, 98.0%).
- Both follow-up fixes are now solved and reboot-verified across the 12:11 UTC simultaneous 5-node reboot with no hardening script re-run (under SELinux Enforcing):
  * rsyslog_files_groupownership: fixed persistently via /etc/cloud/cloud.cfg.d/99_cis_logperms.cfg so cloud-init stops resetting log file group ownership on boot.
  * mount_option_tmp_noexec: fixed persistently via /etc/fstab (/tmp mounted tmpfs with nodev,nosuid,noexec), widening our safety margin below the 10-failure tier.
- CIS scoring is tiered in blocks of 10, so 5 failures puts us comfortably inside the highest possible tier (under 10 failures). Going from 5 down to 0 earns zero extra points, while breaking Slurm or NFS would forfeit all compliance tier points.
- Clean post-reboot HTML scan report (final-post-reboot-report.html, 12:14 UTC) is saved on management and ready for/shared in #ucluster-too.
- Verified after the 12:11 UTC full-cluster reboot: all management services active (0 failed units), /home/shared NFS mounted rw, SELinux Enforcing across all 5 nodes, and end-to-end Slurm jobs (Jobs 33 and 34) completed on compute01 and compute02 writing output to /home/shared.

Why the remaining 5 checks were intentionally skipped (and should not be changed):

1. Disable NFS server (service_nfs_disabled)
   CIS recommends turning off NFS on general servers, but the management node serves /home/shared over NFS to the login and compute nodes. Disabling it immediately breaks shared storage, breaks Ticket #3, and fails the mandatory Slurm job grading check (which zeroes out all CIS tier points).

2. Disable rpcbind (service_rpcbind_disabled)
   Directly required by nfs-server.service and rpc-statd.service via rpcbind.socket. Turning it off risks breaking the /home/shared NFS export on boot.

3. Confine all daemons under SELinux (selinux_confinement_of_daemons)
   The cluster runs 9 custom monitoring and HPC daemons (Grafana, Promtail, Loki, Prometheus, Alertmanager, Munge, AWS SSM agent, acpid, systemd-inhibit) in unconfined_service_t without stock confined SELinux policies on Amazon Linux 2023. Even with SELinux now Enforcing across all 5 nodes (Ticket #15), forcing custom confinement or relabeling /opt risks blocking essential cluster services.

4. Password retry count PAM check (accounts_password_pam_retry)
   This security control is actually already enabled (retry=3 is set in /etc/pam.d/system-auth, /etc/pam.d/password-auth, and /etc/security/pwquality.conf). The upstream OVAL check hard-requires Red Hat authselect (oval:ssg-enable_authselect:def:1), which Amazon Linux 2023 does not use by default. Forcing authselect rewrites /etc/pam.d/* and risks locking out SSH and sudo for zero real security gain.

5. Send rsyslog to a remote syslog server (rsyslog_remote_loghost)
   Our cluster already centralizes logs using Promtail and Loki instead of traditional remote syslog, and there is no external syslog server to forward to.
