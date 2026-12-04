# [P3] Cannot SSH to any of our nodes by name

> This is the second of two changes for ticket #5 (a duplicate of #4). The full record is [`../4-compute-node-unreachable-by-hostname/README.md`](../4-compute-node-unreachable-by-hostname/README.md). The `/etc/hosts` change below (10:26:54 UTC) survived the 10:29:39 and 10:46:48 UTC reboots.

On 4 December 2026, a student reported that SSH from management worked by IP address but failed by short name for the workload manager, login node and both compute nodes.

Management's `/etc/hosts` contained only loopback entries. Comparing it with the login node's file identified the missing Ansible-managed block of team node shortcuts. We backed up management's hosts file and appended the team's block from the login node, preserving the existing entries.

## Verification

From management, `getent hosts <name>` returned the addresses below. A TCP connection to port 22 using each name returned `SSH-2.0-OpenSSH_8.7`.

| Short name | Private address |
| --- | --- |
| ucluster-too-wlm | 10.8.1.169 |
| ucluster-too-login | 10.8.1.219 |
| ucluster-too-compute01 | 10.8.1.211 |
| ucluster-too-compute02 | 10.8.1.58 |

The checks covered name resolution and SSH service reachability. User authentication and reboot persistence were untested. The FreeScout ticket number, closure and any duplicate ticket number are pending confirmation.
