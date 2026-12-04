# Ticket #11 [P1] Munge key permissions look wrong

**Status:** Fixed, verified after reboots (10:46 and 12:11 UTC). Closed in the helpdesk. Owner: Student 1.
**Nodes:** wlm (the fault); all five checked. **Service:** munge, and through it Slurm authentication.

## Symptom (as reported)
The munge key on the controller (wlm) was readable by any user. It should be locked down to the munge user only.

## Root cause
- `/etc/munge/munge.key` on wlm had mode **0444** (world-readable). The other four nodes already had 0400.
- `munged` refuses to start with a group- or world-readable key. At the 09:34 boot it stopped with:
  `Keyfile is insecure: "/etc/munge/munge.key" should not be readable or writable by group (perms=0444)`
  munge was then started by hand at 09:38. Without that manual start, Slurm on wlm could not authenticate the compute nodes after a reboot.

## Was the key actually exposed?
No. Ordinary users could not have read it, so the key was **not rotated**.
- To open a file you need execute (`x`) permission on every directory in its path. `/etc/munge` is **0700 munge:munge**.
- That directory's ctime is `2026-12-03 12:15:29`, the cluster build time. Its mode has not changed since, so it was 0700 all day.
- The key has link count 1 (no hard links elsewhere) and there are no ACLs on the directory.
- The only login account, `ec2-user`, has sudo anyway.

So the 0444 was a real misconfiguration, and it broke munge at boot, but in practice the key stayed unreadable to non-root users.

## Fix
On wlm (applied at 10:27:45 UTC, the key's ctime):
```bash
sudo chmod 0400 /etc/munge/munge.key       # owner stays munge:munge
```
The key itself is unchanged and identical on all five nodes.

## Verification
After the 12:11 UTC reboot of all five nodes:

| Node | key | /etc/munge | munge | "insecure" errors this boot | key md5 |
|---|---|---|---|---|---|
| login | 0400 munge:munge | 0700 munge:munge | active, enabled | 0 | 6e7856d6 |
| management | 0400 munge:munge | 0700 munge:munge | active, enabled | 0 | 6e7856d6 |
| wlm | 0400 munge:munge | 0700 munge:munge | active, enabled | 0 | 6e7856d6 |
| compute01 | 0400 munge:munge | 0700 munge:munge | active, enabled | 0 | 6e7856d6 |
| compute02 | 0400 munge:munge | 0700 munge:munge | active, enabled | 0 | 6e7856d6 |

```bash
sudo stat -c '%a %U:%G' /etc/munge /etc/munge/munge.key
munge -n | ssh ucluster-too-wlm unmunge     # from compute01 -> STATUS: Success (0)
```
Slurm end to end: jobs 33 and 34 from login ran on compute01 and compute02 after the reboot, with output in `/home/shared`.

## Follow-up
None needed. If the key is ever redistributed, copy it root-to-root straight into `/etc/munge/` (never through `/home/shared`), then run `chown munge:munge` and `chmod 0400`.

*AI assistance (Claude) was used for diagnosis and verification.*
