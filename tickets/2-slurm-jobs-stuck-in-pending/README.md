# Ticket #2 [P1] Slurm jobs stuck in pending

**Status:** Fixed, verified after reboot. Closed in helpdesk with reply (Student 1).
**Nodes touched:** ucluster-too-compute01 (3.8.206.190 / 10.8.1.211), ucluster-too-compute02 (18.175.201.198 / 10.8.1.58)

## Symptom
`sbatch` jobs sat in `PD` indefinitely. `sinfo` showed both compute nodes as `unk*` (`UNKNOWN+NOT_RESPONDING`). SSH into the nodes looked normal.

## Root cause
Both compute nodes still had their default AWS hostnames (`ip-10-8-1-211…` and `ip-10-8-1-58…`). `slurmd` works out which node it is by matching the hostname against the `NodeName=` entries in `/opt/slurm/etc/slurm.conf`, which list `ucluster-too-compute01/02`. With no match it exited, and systemd restarted it in a loop (more than 530 restarts):

```
slurmd: fatal: Unable to determine this slurmd's NodeName
```

Because neither `slurmd` ever registered, `slurmctld` marked both nodes not responding and could not schedule anything.

Ruled out: the munge key is identical on wlm and both computes; munge, slurmctld and slurmd are all enabled; `/etc/hosts` already maps the correct names to the correct IPs; nothing on the nodes resets the hostname at boot.

## Fix
On each compute node:

```bash
sudo hostnamectl set-hostname ucluster-too-compute0N        # writes /etc/hostname
printf 'preserve_hostname: true\n' | sudo tee /etc/cloud/cloud.cfg.d/99_preserve_hostname.cfg
sudo systemctl restart slurmd
```

The cloud-init drop-in is a safeguard so cloud-init never puts the AWS default hostname back.

## Verification
- `sinfo` shows `debug* up 2 idle ucluster-too-compute[01-02]`.
- Test jobs ran on compute01 and compute02.
- Rebooted wlm, management and both compute nodes. Afterwards the hostnames were still correct, slurmd/slurmctld/munge were active, the nodes were `idle`, and new jobs (9, 10) ran on both nodes with their output in `/home/shared`.

## Notes
- The `(InvalidAccount)` reason that briefly shows in `squeue` is a side effect, not a fault. Slurm 24.05.3 defaults to `PriorityType=priority/multifactor`, and `AccountingStorageType` is unset, so the main scheduler logs "has invalid account". The backfill scheduler then starts the job. Jobs 12-14 each waited 26-28 s. `slurm.conf` has not changed since the 3 Dec build. Remaining risk: a grading check with a timeout under about 30 s.
- Re-verified after the 10:46:48 UTC reboot of all five nodes: both nodes `idle`, and jobs 16 and 17 ran on compute01 and compute02 at 10:48:25.
- Getting jobs to finish end to end also needed the NFS fix in [`../3-cannot-write-to-shared-home/README.md`](../3-cannot-write-to-shared-home/README.md) (helpdesk #3).
