# UCLuster Too | CIUK26 Cluster Support Challenge

Bobby, Eric, James and Ada · 4 December 2026

We closed all 16 tickets. After all five cluster nodes rebooted at 12:11 UTC, we submitted jobs 33 and 34 from the login node. They ran on the two compute nodes and wrote their output to the shared home directory. SELinux was enforcing on all five nodes. On management, 239 of 244 security checks passed.

## What we completed

**Getting jobs running (#2, #3, #11).** Slurm could not recognise the compute nodes under their default hostnames. We gave them persistent names that matched the scheduler, restricted access to the Munge key used to authenticate jobs, and made the shared home directory writable again. The post-reboot jobs tested all three fixes together.

**Restoring access and administration (#4, #5, #6, #7, #9, #10).** Users could reach nodes by IP but could not SSH by name from management. We restored private DNS and the local hostname entries. Ticket #10 covered the WLM case already reported in #5. We also replaced the default passwords on all six helpdesk accounts, removed a package exclusion so Ansible could be installed, and restored clock synchronisation.

**Restoring monitoring (#1, #12, #13, #14).** Alertmanager, Loki and Prometheus each had an invalid time setting in its own configuration. Correcting the three values restored the services. Prometheus collected fresh metrics from all six team hosts. For the missing authentication logs, we gave Promtail read access to the affected file and traced a new event all the way to Loki.

**Hardening the cluster (#8, #15, #16).** We built the CIS Level 1 checklist for Amazon Linux 2023 and automated the changes on management. Failures fell from 101 to seven after the first rehearsal reboot. That reboot showed that cloud-init reset a log file’s permissions. We fixed that and restricted execution from the temporary directory. At 12:14 UTC, a fresh scan found **five failures** without rerunning the fixes. We also corrected file labels before enabling SELinux across the cluster. When #16 reported another Alertmanager crash, we verified that it was ready with zero restarts after reboot and closed the ticket.

## What remains

Five CIS checks still fail. Two recommend disabling services used for shared storage. The others concern SELinux restrictions on individual services, password retries and remote syslog. Log forwarding from the four non-management nodes and Alertmanager’s Slack notification settings remain follow-up work.

We used AI tools to help diagnose faults, write and check scripts, and prepare this report.
