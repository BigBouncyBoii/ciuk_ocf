# Replies ready for tickets that haven't arrived yet

These faults were fixed at 10:27 UTC, before their tickets appeared. When one arrives: paste the reply, set the ticket to **Closed**, and copy the text into `tickets/<number>-<slug>/README.md` as AGENTS.md describes.

Every fact below was checked against the logs and after two reboots: mgmt, wlm and both compute nodes at 10:29, then all five nodes together at 10:46. The audit session re-checked them at 10:52 UTC. The quoted error messages are copied from the journal of the 09:34 boot.

**How each reply is built (for both audiences).** The first paragraph is for anyone: what they noticed, that it works now, and whether they need to do anything, with no file paths. The second paragraph explains the cause in plain words. "Technical details" is for admins and markers: file, bad value, exact error, change, backup and evidence. These tickets haven't arrived yet, so before posting, edit the first sentence to echo the requester's own words (for example "You reported that the Grafana graphs are empty..."). If the helpdesk editor shows backticks and dashes literally, remove them; the text still reads fine without them.

**AI line.** None in replies: staff told the team verbally that the presentation covers AI use (team decision, 10:58 UTC).

For a duplicate, reply: "Duplicate of #N, closing. Root cause, fix and verification are in the internal note on #N." Make sure the note on #N is a real **Note**, not a Reply.

---

## Prometheus crash-looping or down (management)

> Monitoring is working again, and you don't need to do anything. Prometheus, the service that collects the cluster's monitoring data, has been running normally since 10:27 UTC. It holds no data from before then, while it was down, so graphs of earlier times will be empty.
>
> The cause was a typo in its settings file: a time setting said "15" without saying 15 *what*, so Prometheus refused to start.
>
> Technical details:
> - Cause: /opt/prometheus/prometheus.yml line 4 read `scrape_interval: 15`. Prometheus exited at every start with `parsing YAML file /opt/prometheus/prometheus.yml: not a valid duration string: "15"`, and systemd restarted it 610 times.
> - Change: `scrape_interval: 15s`; `promtool check config` passes. Original backed up in /root/ciuk-backup/prometheus.yml on management.
> - Checked after a reboot of all five nodes at 10:46 UTC: prometheus started at boot, is active and enabled with 0 restarts, and `/-/ready` returns "Prometheus Server is Ready."
>
> If you still see a problem, reply to this ticket.

## Loki crash-looping or down (management)

> Log search is working again, and you don't need to do anything. Loki, the service that collects and stores the cluster's system logs, has been running normally since 10:27 UTC. Logs from before then may be incomplete.
>
> The cause was a typo in its settings file: a setting that must be a length of time (such as "5 minutes") contained ordinary text instead, so Loki could not read the file and refused to start.
>
> Technical details:
> - Cause: /opt/loki/loki-local-config.yml line 13 read `chunk_idle_period: not-a-duration`. Loki exited at every start with "failed parsing config: ... line 13: cannot unmarshal !!str `not-a-d...` into time.Duration", and systemd restarted it 610 times.
> - Change: `chunk_idle_period: 5m`; `loki -verify-config` reports the config as valid. Original backed up in /root/ciuk-backup/loki-local-config.yml on management.
> - Checked after a reboot of all five nodes at 10:46 UTC: loki started at boot, is active and enabled with 0 restarts, and `/ready` returns 200.
>
> If you still see a problem, reply to this ticket.

## munge failing on wlm (or Slurm authentication errors after a reboot)

> Slurm now starts correctly on its own after a reboot, and you don't need to do anything. Jobs submitted from the login node run as normal. A new job may show as pending, with reason `InvalidAccount`, for up to about 30 seconds before it starts. That is expected on this cluster.
>
> Slurm's nodes prove their identity to each other with a shared secret key. On the scheduler node (wlm), the file holding that key could be read by every user. munge, the service that checks the key, refuses to run in that state, which is a safety feature. So after each reboot Slurm couldn't verify the compute nodes until someone started munge by hand. The file is now readable only by munge.
>
> Technical details:
> - Cause: /etc/munge/munge.key on wlm had mode 0444. At the 09:34 boot munged stopped with `Keyfile is insecure: "/etc/munge/munge.key" should not be readable or writable by group (perms=0444)`; it was started by hand at 09:38. The other four nodes already had 0400.
> - Change: `chmod 0400 /etc/munge/munge.key` (owner munge:munge, as on the other nodes). The key itself is unchanged and identical on all five nodes.
> - Checked after a reboot of all five nodes at 10:46 UTC: munge started at boot with no errors, the key is 0400 on every node, a credential made on compute01 decodes on wlm, both compute nodes are idle, and test jobs 16 and 17 from login ran on compute01 and compute02 (job 16's output is in /home/shared/e2e/).
>
> If you still see a problem, reply to this ticket.
