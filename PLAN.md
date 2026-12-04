# ucluster-too: plan for maximum marks

Written 10:40 UTC by Claude session ciuk-ocf-f0 (AI-assisted). Grading starts at 13:00 with a reboot of every node, once only.

## How marks are awarded

| Pool | Weight | What earns it | What loses it |
|---|---|---|---|
| Ticket fixes | 90% | Each ticket has an automated check, run **after the 13:00 reboot** | A fix that does not survive a reboot scores 0 |
| Ticket board honesty | 10% | Starts full | Each ticket whose status disagrees with reality, in either direction: fixed but open, or closed but broken |
| Duplicate note | separate | One genuine internal **Note** (not Reply) on the ticket fixed first, other duplicates closed referencing it | A one-line note fails the hand spot-check |
| Slack report | 5 pts | Short report in team channel before 13:00: done, not done, summary, AI acknowledged. Max 2 pages | Not posted |
| CIS (mgmt) | 16 pts | 2 automation exists + 2 real scan report on box + 2 report shared in Slack + 2 each for under 50/40/30/20/10 failures | All five tiers score 0 if a Slurm job from login cannot run on a compute node and write output to /home/shared |

Rules that follow from this:

1. Every fix must be persistent (file on disk, unit enabled), then proven by a reboot.
2. Close a ticket only after its fix is reboot-verified, and close **every** ticket that is fixed, duplicates included. An open-but-fixed ticket costs marks.
3. Never leave a ticket closed if a later change broke it. Re-run `verify.sh` and the Slurm job after the last change.
4. The Slurm end-to-end job is the single most valuable check: it gates 10 CIS points and covers the NFS, munge and hostname tickets.

## State verified at 10:30-10:38 UTC, after the 10:29 reboot of mgmt, wlm, c01, c02

| Item | Result |
|---|---|
| All services on mgmt, wlm, c01, c02 | active, enabled, 0 restarts, no failed units |
| Prometheus (`scrape_interval: 15s`) | `/-/ready` OK |
| Alertmanager (`repeat_interval: 1h`) | `/-/ready` OK |
| Loki (`chunk_idle_period: 5m`) | `/ready` 200, but only about 6 minutes after boot |
| chrony on mgmt | synchronized to Amazon time servers |
| NFS export | `rw`; mounted rw on login, mgmt, c01, c02 |
| munge key | 0400 on all five nodes, same key |
| Compute hostnames | `ucluster-too-compute01/02`, survived reboot, both `idle` |
| mgmt DNS (#4, #5) | resolv.conf symlink to systemd-resolved, names resolve |
| **Slurm end to end** | jobs 12 and 13 from login ran on compute01 and compute02, output in `/home/shared/e2e/` |
| CIS scan on mgmt | 101 failures at baseline, **6** after `harden.sh` (scan at 10:30, after the reboot) |
| SELinux | Permissive on every node. `selinux_state` is not in the AL2023 CIS L1 profile |

## Next steps, in order

1. **Ticket board (now).** Open the tunnel, list every ticket. For each one in the table above, Reply with what changed and how it was verified (end with "AI assistance was used"), then Close. #4 carries the internal Note; close #5 referencing it. Map any ticket not covered here to new work.
2. **Login node reboot test.** Login has not rebooted since 09:34. Reboot it when nobody is mid-command on it, then run `verify.sh` and the Slurm job again.
3. **CIS share (2 pts).** Copy `~/cis-hardening/cis-report.html` off mgmt and post it, with the 101 to 6 summary, in the team Slack channel.
4. **Keep checking the queue** every 15 minutes for new tickets.
5. **Do not switch SELinux to Enforcing** unless a ticket asks. It earns no CIS L1 points and the organizers' timer raises an Alertmanager ticket when it happens. If a ticket does ask, use `semanage fcontext` rules for the /opt binaries, `restorecon`, then reboot to test.
6. **12:20 final reboot** of all five nodes together, mimicking grading. Then run `verify.sh` on each, the Slurm job, and a final CIS scan.
7. **12:40 freeze.** No more changes. Reconcile the board with reality, and post the Slack report before 12:55.

## Known risks (not ticket faults so far)

- Jobs show `InvalidAccount` for about 30 seconds until backfill starts them. Accounting storage is disabled; the job still completes.
- Loki `/ready` needs several minutes after boot. The log also shows `mkdir /rules: permission denied` because `ruler.rule_path` is unset. Optional fix: add `rule_path: /opt/loki/rules-temp` under `ruler:`.
- `/etc/fstab` mounts `/home/shared` with `defaults` (no `_netdev`, `nofail` or automount). It survived a simultaneous reboot at 10:29, so leave it unless a mount fails.
- Two records describe ticket #5: `tickets/5-cannot-ssh-to-nodes-by-name` (resolv.conf) and `tickets/ssh-short-names` (/etc/hosts block). Both changes are on mgmt and both are harmless; the second record should be folded into #5.
- Login and mgmt hostnames are still `ip-10-8-1-*`. Leave unless a ticket asks.
