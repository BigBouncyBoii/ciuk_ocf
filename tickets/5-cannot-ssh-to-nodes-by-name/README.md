# Ticket #5 — [P3] Cannot SSH to any of our nodes by name

SSH from management worked by IP address, but users could not reach the workload manager, login node or either compute node by its team short name. This was a duplicate of [ticket #4](../4-compute-node-unreachable-by-hostname/README.md).

## Cause and repair

Management had lost both ways of looking up the team names. Its static `/etc/resolv.conf` pointed to public DNS at `8.8.8.8` with the cluster search domain commented out. Its `/etc/hosts` contained only loopback entries. The login node still had the expected block of team aliases.

At 10:17:53 UTC the team restored the resolver symlink, its SELinux context and the private DNS settings as recorded in #4. At 10:26:54 UTC we backed up management’s hosts file to `/etc/hosts.before-ciuk-shortcuts-*` and appended the team block from login, preserving the existing entries.

## Verification

From management, `getent hosts <name>` returned the addresses below. Each name reached port 22 and returned the banner `SSH-2.0-OpenSSH_8.7`.

| Short name | Private address |
| --- | --- |
| ucluster-too-wlm | 10.8.1.169 |
| ucluster-too-login | 10.8.1.219 |
| ucluster-too-compute01 | 10.8.1.211 |
| ucluster-too-compute02 | 10.8.1.58 |

The team also verified ping and SSH connectivity. Name resolution survived both the 10:29 UTC management reboot and the 10:46 UTC full-cluster reboot on 4 December 2026. The internal FreeScout note on #4 records the shared fix. Closure of #5 still needs confirmation.

AI assistance was used for diagnosis, verification and documentation.
