# Ticket #13 — Auth log not reaching Loki

On 4 December 2026, Promtail on management was active and configured to collect `/var/log/secure`, but auth and sudo events from that file were missing in Loki. Its journal showed `open /var/log/secure: permission denied`. Promtail ran as `loki`, and the root-owned file had no ACL entry granting that account access.

Applied `setfacl -m u:loki:r-- /var/log/secure` and added the same file-specific grant to the existing rsyslog post-rotation hook. The file retained its root ownership and its restriction on access by other users.

| Verification on management | Observed result |
| --- | --- |
| `getfacl -cp /var/log/secure` | Reported `user:loki:r--` and `other::---`. |
| `sudo -u loki test -r /var/log/secure` and `sudo -u loki test -w /var/log/secure` | Read test succeeded and write test failed. |
| `logrotate -d /etc/logrotate.conf` | Configuration dry run succeeded. |
| `logger -p authpriv.notice -t ciuk-verification "$marker"`, followed by a Loki range query for the unique marker with `{filename="/var/log/secure"}` | Loki returned the new event. |

## Independent check by the coordinator (11:36 UTC, management)

| Check | Observed result |
| --- | --- |
| `journalctl -u promtail -b \| grep "open /var/log/secure: permission denied" \| tail -1` | Last denial at 11:28:37; none since. |
| Loki `{job="auth"}`, last 10 min | New sshd session lines from 11:34:50. |
| Loki `{job="auth"} \|= "sudo"`, last 5 min | sudo session line from 11:36:42, found at 11:37:00. |
| `oscap xccdf eval` (CIS L1 profile, results in `/tmp/f0-cis-1136.xml`, no `harden.sh` run) | 6 failures, the same deliberate exclusions as before; the ACL added none. |
| Boot and rotation | `/var/log` is XFS, so the ACL is stored with the file. No tmpfiles or cloud-init rule touches `/var/log/secure`. It was last rotated at 09:00 today, rotates weekly, and the next logrotate run is 5 Dec 00:00. `create` is set, so the postrotate hook applies the ACL to the new file. |

Reboot test is scheduled for the team's 12:15 reboot of all nodes (see PLAN.md).

Scope notes for follow-up, not part of this ticket:
- Promtail on login, wlm, compute01 and compute02 pushes to `http://localhost:3100`, where nothing listens (Loki runs only on management). Those configs date from the cluster build (3 Dec), and those nodes' `/var/log/secure` (0660 root:root) is unreadable by `loki` too, so no node except management sends logs to Loki. The ticket reports only `/var/log/secure` missing, which matches management.
- On management, the coordinator also observed a denial on the separate `/var/log/sudo.log` created by the CIS `Defaults logfile` setting. See the follow-up below.

Verification used the running services. A reboot and an actual log rotation were untested. The team plan records ticket #13 as closed by Student 3.

## Follow-up on the separate sudo command log

At 12:31 UTC on 4 December, the management journal confirmed Promtail's `/var/log/*.log` scrape failed on `/var/log/sudo.log`. Ticket #8 enabled this dedicated sudo log. Its root-only permissions prevented the Promtail service account from reading it.

Applied `sudo setfacl -m u:loki:r-- /var/log/sudo.log`. Tests as `loki` confirmed read access and denied write access. The owning group and other users retained zero permissions. A harmless `sudo /usr/bin/true "$marker"` generated a unique command record. At 12:31:43 UTC, a Loki query filtered to `{filename="/var/log/sudo.log"}` returned that command and marker.

The ACL applies to the existing file. This follow-up was verified live. Reboot and file recreation were untested.

AI assistance was used for diagnosis, repair, verification and documentation.
