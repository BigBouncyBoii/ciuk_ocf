# Ticket #9 [P3] Management node's clock won't sync

**Status:** Fixed, verified after reboots (10:46 and 12:11 UTC). Closed in the helpdesk. Assigned to Student 3; this record was added by Student 1.
**Node:** management (ucluster-too-management, 10.8.1.166). **Service:** chronyd.

## Symptom (as reported)
> chronyc tracking on the management node shows "Not synchronised". Not causing obvious problems yet, but our log timestamps and Slurm's own scheduling could drift if this sits unfixed.

## Root cause
`/etc/chrony.conf` on management had been edited at **09:44:57 UTC today**. That was an injected fault: the organisers' setup key logged in at 09:44. Two changes, compared with the AL2023 default still on the other nodes:

| Change | Effect |
|---|---|
| Added `server 192.0.2.1 iburst` | `192.0.2.0/24` is TEST-NET-1, a reserved, unroutable range, so chronyd's only configured server could never answer. |
| Removed `sourcedir /run/chrony.d` | That directory is where AL2023 supplies its real time sources: `link-local-ipv4.sources` (the Amazon Time Sync Service at 169.254.169.123) and `amazon-pool.sources` (`pool time.aws.com`). Without it, chronyd had no reachable source. |

Evidence: `diff` of the original (kept in `/root/ciuk-backup/chrony.conf`, mtime 09:44:57) against the current file:
```
1a2
> sourcedir /run/chrony.d
53d53
< server 192.0.2.1 iburst
```
wlm, login and both compute nodes still had the default config and were synchronised to 169.254.169.123.

## Fix
On management (10:30 UTC):
```bash
sudo cp -a /etc/chrony.conf /root/ciuk-backup/chrony.conf     # keep the faulty original
# restore the AL2023 default (copied from wlm): brings back `sourcedir /run/chrony.d`, drops `server 192.0.2.1`
sudo install -m 0644 <wlm's /etc/chrony.conf> /etc/chrony.conf
sudo systemctl restart chronyd                                 # chronyd is enabled, so this persists
```

## Verification
Checked at 12:37 UTC, 25 minutes after the 12:11 reboot of all five nodes:
```
chronyc tracking   -> Reference ID A9FEA97B (169.254.169.123), System time 0.0000003 s fast, Leap status Normal
chronyc sources    -> ^* 169.254.169.123 (selected), plus time.aws.com pool servers as candidates
timedatectl        -> System clock synchronized: yes, NTP service: active
systemctl is-enabled chronyd -> enabled
```
It was also synchronised after the earlier 10:46 reboot.

## Notes
- The current `/etc/chrony.conf` is identical in content to wlm's default.
- Accurate clocks matter beyond log timestamps: munge credentials expire after a few minutes, so large clock skew between nodes would make Slurm authentication fail.

*AI assistance (Claude) was used for diagnosis, the fix and verification.*
