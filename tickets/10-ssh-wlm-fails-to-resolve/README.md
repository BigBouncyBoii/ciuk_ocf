# Ticket #10 — [P3] ssh wlm fails to resolve

This is the WLM-specific duplicate of [ticket #5](../5-cannot-ssh-to-nodes-by-name/README.md), which already reported the same SSH failure for WLM, login and both compute nodes. From management, SSH worked by IP but failed to resolve the WLM hostname.

Management was using public DNS and was missing the local team aliases. The team restored private DNS and the `/etc/hosts` aliases under #4. The cluster short name for the workload manager is `ucluster-too-wlm`.

After the 10:29 UTC management reboot, `getent hosts ucluster-too-wlm` returned `10.8.1.169` and `ssh ucluster-too-wlm` connected. The team verified name resolution again after the 10:46 UTC cluster reboot. The FreeScout closure references the shared root-cause note on [ticket #4](../4-compute-node-unreachable-by-hostname/README.md).

AI assistance was used in preparing this report.
