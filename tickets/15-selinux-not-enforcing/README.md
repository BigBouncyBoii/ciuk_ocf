# Ticket #15 [P2] SELinux is not enforcing

**Status:** Fixed and verified after a simultaneous reboot of all five nodes (12:11 UTC). Owner: Student 1.
**Nodes:** login, management, wlm, compute01, compute02 (`targeted` policy). The helpdesk VM was not changed; see follow-ups.

## Symptom (as reported)
> SELinux is only running in permissive mode across every node in our cluster - it's enabled, but nothing's actually being blocked. Compliance needs it switched to enforcing everywhere, and it needs to survive a reboot.

## Root cause / evidence
- `/etc/selinux/config` had `SELINUX=permissive` on all five nodes. `getenforce` showed `Permissive`, and the policy was loaded (`selinux=1` on the kernel command line).
- Read-only checks before changing anything:
  - **No AVC denials since boot on any node** (`ausearch -m AVC,USER_AVC -ts boot`, `audit2allow` empty). Nothing in normal operation was being logged as "would block".
  - Slurm, munge and the monitoring daemons all run in `unconfined_service_t`, so enforcing does not restrict them.
  - `nfs_export_all_rw` is on, and clients see `/home/shared` as `nfs_t`, so NFS is unaffected.
- **Mislabelled files that would cause trouble under enforcing**, found with `restorecon -Rn`:
  - `/opt/alertmanager/**` on management was `user_tmp_t`: the tarball was extracted in `/tmp` and moved. This is what the organisers' `ciuk26-selinux-trigger` relies on ("Alertmanager breaks once SELinux is enforcing").
  - `/usr/local/bin/node_exporter` was `user_tmp_t` on every node. It ran as `init_t` instead of a service domain.
  - `/opt/slurm/sbin/*` was `usr_t` (policy default `bin_t`).
  - SSH host keys were `etc_t` (policy default `sshd_key_t`), and a few other minor ones.

## Fix
Per node, in this order: compute01, then a test job; compute02, wlm, login, then tests; management last. Script: `restorecon` + config + `setenforce` + health check.

```bash
sudo cp -a /etc/selinux/config /root/ciuk-backup/selinux-config.<HHMM>     # backup
sudo restorecon -RF /usr/local/bin /opt/slurm                              # all nodes
sudo restorecon -RFv /opt/alertmanager /usr/local/bin/node_exporter        # management, then restart alertmanager node_exporter
sudo restorecon -R /etc/ssh /etc/cloud/cloud.cfg.d /opt/loki/var /home/ec2-user/.ssh
sudo sed -i 's/^SELINUX=.*/SELINUX=enforcing/' /etc/selinux/config         # persistent
sudo setenforce 1                                                          # live
```

On management, a pre-change snapshot of Alertmanager's files, unit and labels is in `/root/ciuk-backup/am-snapshot-pre-enforce.txt`, along with `alertmanager.yml.pre-enforce`.

## Verification
- **Live, after each node switched:** `getenforce` = Enforcing; all enabled services active; 0 AVC denials since the switch.
- **Slurm:** jobs pinned to each compute node (28, 29, 30) and one submitted from login (32) ran under Enforcing, with output written to `/home/shared/selinux-test/`.
- **Management:** Prometheus `:9090/-/ready`, Alertmanager `:9093/-/ready`, Loki `:3100/ready` and Grafana `:3000/api/health` all returned 200. NFS export still `rw`.
- **Organiser trigger:** fired at 12:10:05 (`Enforcing detected, ticket inserted`). Alertmanager **stayed up** (0 restarts, files unchanged), because its labels had already been corrected.
- **Reboot test:** all five nodes rebooted together at 12:11:34 and were back by 12:12:50. Afterwards:
  - `getenforce` = Enforcing on all five, no failed units, **0 AVC denials since boot**.
  - Every service active, `/home/shared` mounted rw on all clients, monitoring endpoints 200.
  - `sinfo` both nodes idle. Jobs 33 and 34 ran on compute01 and compute02 under Enforcing, with output in `/home/shared/selinux-test/post-reboot-*.out`.

## Follow-ups
- The organiser trigger inserted a follow-on ticket ("Alertmanager ... after enabling SELinux"). Alertmanager is healthy under Enforcing; close that ticket with a reference to this one.
- The **helpdesk VM** is still Permissive. It runs FreeScout in Docker; switching it was left out to avoid breaking the ticket portal close to grading. Decide as a team.
- If anything new is installed by moving files out of `/tmp`, run `restorecon -RF <path>` afterwards, or it will keep `user_tmp_t`.

*AI assistance (Claude) was used for diagnosis and for applying and verifying this change.*
