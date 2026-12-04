# Ticket #8 — CIS Level 1 hardening on the management node

**5 rules failed in the final scan, down from 101 before hardening.** Of the 244 rules that passed or failed, 239 passed (98.0%). OpenSCAP’s own score was 94.65 out of 100. The judges use the failure count. Five meets their highest tier if their independent scan also finds fewer than ten failures and a Slurm job can still run and write its output to shared storage.

## What we changed and tested

The management node runs Amazon Linux 2023. Its packaged security checks omit the CIS Level 1 Server profile, so we built that profile from the upstream ComplianceAsCode project. We saved reusable scripts on the node to apply the settings and repeat the scan.

Reboot testing caught a change that initially looked fixed. Each time the node started, cloud-init reset the group that owned its log files. We changed cloud-init’s settings so the logs kept the required ownership. We also updated the mount settings for `/tmp` to prevent programs stored there from running directly. Both checks passed after the next reboot.

We restarted all five nodes at 12:11 UTC. At 12:14 UTC we ran the final scan without reapplying the hardening settings. SELinux was enforcing on all five nodes, all 14 management services we checked were active, and shared storage was writable. We submitted Slurm jobs 33 and 34 from the login node. They finished on the two compute nodes and wrote their output to `/home/shared`.

## Why five rules still failed

1. **NFS file sharing.** The rule calls for disabling the NFS server. The management node uses NFS to provide `/home/shared`. Switching it off would prevent users from reading their job output on the login node.
2. **The rpcbind service.** The NFS services on this node use rpcbind. We kept it enabled so shared storage would come back after a reboot.
3. **SELinux restrictions on background services.** SELinux was enforcing, but nine processes, including Prometheus and Alertmanager, still ran without service-specific restrictions. Applying tighter restrictions would need testing to make sure monitoring still worked.
4. **Retries when choosing a new password.** We configured the password-quality checks to allow three attempts. The scan also checks for a tool called `authselect`, which this node does not use. Changing how the node manages authentication could disrupt SSH and administrator access.
5. **Forwarding logs to a remote syslog server.** Promtail already sends cluster logs to Loki. The rule specifically checks whether rsyslog forwards logs to a remote syslog server. The cluster has no such destination configured.

## Scan report

The final HTML report is saved on the management node at `/home/ec2-user/cis-hardening/final-post-reboot-report.html`. Upload to the team Slack channel (`#ucluster-too`) is unconfirmed.

*We used AI assistance for the hardening scripts and this write-up.*
