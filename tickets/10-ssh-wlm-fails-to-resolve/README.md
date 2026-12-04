# Ticket #10 — [P3] ssh wlm fails to resolve

Closed in FreeScout as a duplicate of [ticket #4](../4-compute-node-unreachable-by-hostname/README.md). This report concerned the WLM node specifically. From management, SSH worked by IP but failed to resolve the WLM hostname.

Management was using public DNS and was missing the local team aliases. The team restored private DNS and the `/etc/hosts` aliases under #4. The cluster short name for the workload manager is `ucluster-too-wlm`.

After the 10:29 UTC management reboot, `getent hosts ucluster-too-wlm` returned `10.8.1.169` and `ssh ucluster-too-wlm` connected. The team verified name resolution again after the 10:46 UTC cluster reboot. The closure references the internal note on #4.

AI assistance was used in preparing this report.
