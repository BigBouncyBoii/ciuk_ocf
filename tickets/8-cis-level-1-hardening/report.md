# Ticket #8 — CIS Level 1 Security Hardening (Management Node)

Unlike the other tickets, this was a business compliance request rather than a broken service. We needed to harden the management VM (Amazon Linux 2023) against the CIS Level 1 Server security standard without breaking normal cluster operations.

Because Amazon Linux 2023's default security scanner package does not include the CIS Level 1 profile, we built the official upstream OpenSCAP benchmark (`ComplianceAsCode/content` `v0.1.83`) from source and wrote reusable scripts under `/home/ec2-user/cis-hardening/` on the management node to apply the settings and re-run scans cleanly.

## Summary of results

- Cut failed security checks from **101** down to **6** (**238 out of 244 passing, 97.5%**).
- CIS scoring is tiered in blocks of 10, so 6 failures already puts us in the highest possible tier (under 10 failures). Going from 6 down to 0 earns zero extra points, while breaking Slurm or NFS would forfeit all compliance tier points.
- Shared the HTML scan report in `#ucluster-too`.
- Verified that all management services, shared NFS storage, and end-to-end Slurm jobs survive a full cluster reboot. (Our `10:46 UTC` reboot showed 1 extra failure because `cloud-init` resets its log file permissions on boot; we added a persistent `/etc/cloud/cloud.cfg.d/99_cis_logperms.cfg` fix pending verification in the final reboot.)

## Why the remaining 6 checks were intentionally skipped

1. **Disable NFS server (`service_nfs_disabled`)**
   CIS recommends turning off NFS on general servers, but the management node serves `/home/shared` over NFS to the login and compute nodes. Disabling it immediately breaks shared storage and fails the mandatory Slurm job grading check.

2. **Disable rpcbind (`service_rpcbind_disabled`)**
   Required by the NFS server stack. Turning it off breaks the `/home/shared` NFS export.

3. **Confine all daemons under SELinux (`selinux_confinement_of_daemons`)**
   The cluster runs custom monitoring and HPC daemons (`grafana`, `promtail`, `munged`, `amazon-ssm-agent`, `acpid`) that do not ship with confined SELinux policies on Amazon Linux 2023. Forcing confinement risks blocking essential cluster services.

4. **Block running executables in `/tmp` (`mount_option_tmp_noexec`)**
   Mounting `/tmp` with `noexec` can break temporary build tools, installers, and helper scripts (including Ansible and package tasks). Since we are already well under the 10-failure top tier, the risk outweighs the benefit.

5. **Password retry count PAM check (`accounts_password_pam_retry`)**
   This security control is actually already enabled (`retry=3` is set in `/etc/pam.d/system-auth` and `/etc/security/pwquality.conf`). The scanner only reports a failure because the upstream check expects Red Hat `authselect` symlinks that Amazon Linux 2023 does not use by default. Rewiring PAM to satisfy the check risks breaking logins and `sudo` for no real security gain.

6. **Send rsyslog to a remote syslog server (`rsyslog_remote_loghost`)**
   Our cluster already centralizes logs using Promtail and Loki instead of traditional remote syslog, and there is no external syslog server to forward to.
