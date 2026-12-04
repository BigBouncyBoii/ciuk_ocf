# ucluster-too: plan for maximum marks

Coordinator: Claude session **ciuk-ocf-f0** (AI-assisted). Updated 11:46 UTC. Grading starts at 13:00 with a reboot of every node, once only. **`git pull` before editing; push straight to main.**

## Who does what

| Who | Role | Rule |
|---|---|---|
| ciuk-ocf-f0 (Claude, coordinator) | Keeps this plan, runs `verify.sh` + the Slurm job after every reboot, drafts ticket replies, the duplicate Note and the Slack report | Changes no node config |
| ciuk-ocf-08 (Claude, operator) | The only session that changes node config on this laptop. Takes new tickets and CIS margin work | Writes a line in the change log in FINDINGS.md for every change; tells f0 when a change is done |
| Helpdesk owner (one student) | Reads the queue every 15 min; posts Replies/Notes and closes tickets, using f0's drafts | Close only what is reboot-verified (table below) |
| Every student | Change your own helpdesk password now (ticket "[P3] Default account passwords still active") | Includes anyone who has not logged in yet |
| Teammates' own AI sessions | Claim a ticket in the claims table below before touching a node | One writer per node at a time |

The Desktop session "SSH access and ticket portal setup" is idle; close it or leave it idle. No further Claude sessions are needed: the remaining work is short and serial, and extra writers on five nodes have already caused one collision (two different fixes and two records for the same name-resolution ticket).

### Claims (edit before you start, clear when done)

| Ticket / task | Claimed by | Since |
|---|---|---|
| CIS hardening on mgmt | ciuk-ocf-08 / Student 4 | 10:15 |
| #15 [P2] SELinux is not enforcing (Student 1) | ciuk-ocf-08, waiting for the user's go | 11:55 |

## How marks are awarded

| Pool | Weight | What earns it | What loses it |
|---|---|---|---|
| Ticket fixes | 90% | Each ticket has an automated check, run **after the 13:00 reboot** | A fix that does not survive a reboot scores 0 |
| Board honesty | 10% | Starts full | Each ticket whose status disagrees with reality, in either direction |
| Duplicate note | separate | One genuine internal **Note** (not Reply) on one ticket; the duplicates closed citing it | A thin note fails the hand spot-check |
| Slack report | 5 pts | Done / not done / summary, AI acknowledged, max 2 pages, posted before 13:00 | Not posted |
| CIS (mgmt) | 16 pts | 2 automation + 2 scan report on box + 2 report shared in Slack + 2 each for under 50/40/30/20/10 failures | All tiers 0 unless a job from login runs on a compute node with output in /home/shared |

## Status (10:51), from the ticket records and f0's own checks

Reboot-verified means the fix still worked after the 10:46 reboot of all five nodes together, checked by f0 with nothing re-applied first.

| Ticket | Fix | Cluster state | Board |
|---|---|---|---|
| Alertmanager failing to start | `repeat_interval: 1` -> `1h` | reboot-verified | closed |
| #2 [P1] Slurm jobs stuck in pending | compute hostnames + `preserve_hostname: true` | reboot-verified; jobs 12-14 ran, output in /home/shared | closed |
| #3 [P2] Cannot write to shared home | /etc/exports `ro` -> `rw` | reboot-verified | closed |
| #4 Compute node unreachable by hostname | mgmt resolv.conf -> systemd-resolved; /etc/hosts block | reboot-verified | closed, **holds the Note** |
| #10 ssh wlm fails to resolve | WLM-specific duplicate of #5 | reboot-verified | closed, cites the note on #4 |
| #5 Cannot SSH to nodes by name | duplicate of #4 | reboot-verified | closed; needs a Reply citing the Note on #4 (step 3) |
| #6 Default account passwords | each FreeScout password changed | done (all six accounts) | check closed |
| #7 Need Ansible on mgmt | ansible + ansible-core installed, dnf.conf fixed | reboot-verified 10:46 (`ansible [core 2.15.3]`) | closed |
| #8 CIS L1 hardening | `~/cis-hardening` | clean scan after the 10:46 reboot, no re-apply: **7 failures**; new one `rsyslog_files_groupownership`: after boot `/var/log/cloud-init.log` (referenced by `/etc/rsyslog.d/21-cloudinit.conf`) was group `adm`; 08 is making the fix persistent | close now (7 is under 10 and held across a reboot); 08's fix only widens the margin |
| #9 Mgmt clock won't sync | chrony.conf restored from wlm | reboot-verified 10:46 (synced) | closed |
| [#12 Loki keeps restarting](tickets/12-loki-keeps-restarting/README.md) | corrected invalid duration | reboot-verified | closed; needs a Reply (step 3) |
| [#13 Auth log not reaching Loki](tickets/13-auth-log-not-reaching-loki/README.md) | mgmt only: ACL `u:loki:r--` on /var/log/secure (Promtail runs as `loki`); same grant in the logrotate postrotate hook (James, 11:28) | working: last denial 11:28:37, new sshd and sudo lines in Loki 11:34-11:36; CIS scan 11:36 still 6 (f0); **not reboot-tested yet** | closed by Student 3; re-check at 12:15 |
| #11 Munge key permissions, #14 Prometheus won't start | key 0400 on wlm; `scrape_interval: 15s` | reboot-verified (fixed 10:27, before the tickets arrived) | closed; #14 needs a Reply (step 3) |
| Login node | nothing changed | rebooted 10:46, all checks pass | n/a |

The 6 remaining CIS failures are the deliberate exclusions: `service_nfs_disabled`, `service_rpcbind_disabled`, `selinux_confinement_of_daemons`, `mount_option_tmp_noexec`, `accounts_password_pam_retry`, `rsyslog_remote_loghost`. `selinux_state` is `notselected` in this profile, so Enforcing does not change the CIS count. Ticket #15 (11:55) now asks for Enforcing on every node; see the claims table.

## Timeline

1. **Now** - every student changes their helpdesk password. Helpdesk owner closes the "yes" rows above with a Reply each, and writes the Note (draft from f0) on one name-resolution ticket.
2. **Done: rehearsal reboot of all five nodes together at 10:46** (started outside this session; who started it is unknown). f0's checks right after: `verify.sh` clean on all five nodes; CIS scan before any re-apply: 7 failures; Slurm job 16 from login done in 8 s with output in /home/shared; chrony synced and `ansible --version` OK on mgmt; Loki `/ready` 200 twice, 20 s apart.
3. Now: board at 11:45 (f0 read-only check): all 14 tickets (#1-#14) are Closed. #1, #5, #12, #13 and #14 have Notes but no Reply. The guide asks for "a short reply saying what you changed" on every ticket, plus one genuine Note for duplicates (on #4). Helpdesk owner: add a Reply to those five, with the composer **Status set to Closed** (it defaults to Pending, which would reopen the ticket). Keep every Note. Post the CIS report in Slack using `check-report.html` (see step 5), not `cis-report.html`.
4. 11:00-12:15: new tickets as they arrive (operator fixes, coordinator verifies, owner closes). Optional CIS margin: `mount_option_tmp_noexec`.
5. **12:15 final reboot** of all five, same checks as step 2, plus:
   - poll Loki `/ready` from first SSH contact and record time-to-ready (only known to be under ~3.5 min);
   - CIS scan with **no** `harden.sh` re-run, to prove 08's `syslog_fix_perms: root:root` fix (expect 6);
   - #15 on all 5 nodes: `getenforce` = Enforcing; `grep ^SELINUX= /etc/selinux/config` = enforcing; no AVC denials since boot; all services active (verify.sh); Slurm job from login OK. Never relabel `/opt` (`restorecon -R`, `/.autorelabel`): alertmanager's files would get the wrong label. Expect the organizers' "Alertmanager crash-looping again after enabling SELinux" ticket: if alertmanager is active with 0 restarts, close it with that evidence.
   - #13 on mgmt: `getfacl -cp /var/log/secure` still shows `user:loki:r--`; no `open /var/log/secure: permission denied` in `journalctl -u promtail -b`; `logger -p authpriv.notice` marker found in Loki `{job="auth"}`;
   - Slack CIS post: use `check-report.html` (10:51 scan on the 10:46 boot, 6 failures, no re-run) now, or the 12:15 scan's report after. Not `cis-report.html`, which followed a `harden.sh` re-run.
   - Late tickets (arriving after 12:15): make the fix persistent, reboot that one node and recheck before 12:50; if there is no time, leave the ticket open (an honest open ticket costs less than a wrong close).
6. **12:35 freeze**: no more changes. Reconcile the board with reality: check the Mine and Unassigned folders as well as Assigned (Assigned hides your own tickets).
7. **Slack report by 12:50** (5 pts, max 2 pages): done / not done / brief summary. f0 drafts it after the 12:15 checks. The guide asks for AI use to be acknowledged on "tickets, reports etc", so the report carries one AI line (ticket replies stay without one, per the staff's verbal guidance).
8. **By 12:58 everyone disconnects**: every Claude session, loop and monitor stops SSH, and the helpdesk tunnel is closed. The guide says not to reconnect once the 13:00 reboot starts.

## Known risks

- Promtail on login, wlm, compute01 and compute02 sends to `http://localhost:3100`, where nothing listens (Loki is on mgmt only), and cannot read their `/var/log/secure` either. This dates from the cluster build and has no ticket. #13 covers mgmt only. **Open decision (user + 08), before 12:15 or not at all:** (a) leave it; (b) ACL only on the four nodes (2 min, no CIS effect, but logs still don't reach Loki); (c) also point their Promtail at the management node with a host label (bigger change). f0 recommends (a) or (b).
- CIS: the grader scans with its own copy of the content, so the count may differ from our 6. `mount_option_tmp_noexec` is the only margin option left (08's call, before 12:15 or not at all). All CIS tiers also depend on the Slurm job from login after the reboot.

- Jobs wait 1-28 s with reason `InvalidAccount` before backfill starts them (accounting storage disabled, `Account=(null)`). They complete. Only a risk if a grading check gives a job under ~30 s; changing slurm.conf to shorten it is the user's call.
- `/etc/fstab` mounts `/home/shared` with `defaults`. It survived the simultaneous 10:29 reboot; leave it unless a mount fails.
- [Ticket #5](tickets/5-cannot-ssh-to-nodes-by-name/README.md) records the short-name fix; the Note must state both changes: static `/etc/resolv.conf` pointing at 8.8.8.8 was replaced with the systemd-resolved symlink (VPC resolver 10.8.0.2), and the missing team block was restored to `/etc/hosts`.
