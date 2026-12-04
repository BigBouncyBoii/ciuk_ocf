# Ticket #13 — Auth log not reaching Loki

On 4 December 2026, Promtail on management was active and configured to collect `/var/log/secure`, but auth and sudo events from that file were missing in Loki. Its journal showed `open /var/log/secure: permission denied`. Promtail ran as `loki`, and the root-owned file had no ACL entry granting that account access.

Applied `setfacl -m u:loki:r-- /var/log/secure` and added the same file-specific grant to the existing rsyslog post-rotation hook. The file retained its root ownership and its restriction on access by other users.

| Verification on management | Observed result |
| --- | --- |
| `getfacl -cp /var/log/secure` | Reported `user:loki:r--` and `other::---`. |
| `sudo -u loki test -r /var/log/secure` and `sudo -u loki test -w /var/log/secure` | Read test succeeded and write test failed. |
| `logrotate -d /etc/logrotate.conf` | Configuration dry run succeeded. |
| `logger -p authpriv.notice -t ciuk-verification "$marker"`, followed by a Loki range query for the unique marker with `{filename="/var/log/secure"}` | Loki returned the new event. |

Verification used the running services. A reboot and an actual log rotation were untested. FreeScout closure is pending confirmation.

AI assistance was used for diagnosis, repair, verification and documentation.
