# Ticket #3 [P2] Cannot write to shared home directory

**Status:** Fixed, verified after reboot. Closed in helpdesk with reply (Student 1).
**Nodes touched:** ucluster-too-management (13.40.220.4 / 10.8.1.166)

## Symptom
Nobody could write to the shared home: `touch /home/shared/x` on login gave `Read-only file system`. Slurm jobs with their output in `/home/shared` started, then died immediately with `WTERMSIG 53`, because slurmstepd could not open the output file. The pre-queued `grading-…` jobs 1–3 failed the same way.

## Root cause
The NFS server on the management node exported the share read-only. In `/etc/exports`:

```
/export/home_shared *(ro,sync,no_subtree_check)
```

The clients (login, compute01, compute02) mount it from `/etc/fstab` as `10.8.1.166:/export/home_shared /home/shared nfs4 defaults`. That part was fine.

## Fix
On management:

```bash
sudo cp -a /etc/exports /etc/exports.bak-ciuk26
sudo sed -i 's#^\(/export/home_shared[[:space:]]\+\*\)(ro,#\1(rw,#' /etc/exports
sudo exportfs -ra
```

Result: `/export/home_shared *(rw,sync,no_subtree_check)`. The change persists because it is in `/etc/exports` and `nfs-server` is enabled.

## Verification
- Writing to `/home/shared` from login works.
- Jobs 7 and 8 ran on compute01 and compute02, and `/home/shared/test-7.out` and `test-8.out` contain the compute hostnames.
- Rebooted management (the NFS server) plus wlm and both compute nodes. Afterwards `nfs-server` was active, all clients had `/home/shared` mounted `rw`, and jobs 9 and 10 completed with their output in the shared home.

## Notes / follow-ups
- The export is still open to `*`. Restricting it to the cluster subnet (`10.8.1.0/24`) would be tighter. Worth doing alongside the CIS hardening ticket.
- Backup of the original file: `/etc/exports.bak-ciuk26` on management.
- AI assistance (Claude) was used for diagnosis and for running these changes.
