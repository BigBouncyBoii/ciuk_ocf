# Replies ready for tickets that haven't arrived yet

These faults were fixed at 10:27 UTC, before their tickets appeared. When one arrives: paste the reply, set the ticket to **Closed**, and copy the text into `tickets/<number>-<slug>/README.md` as AGENTS.md describes.

Every reply below was checked against the logs and after two reboots: mgmt, wlm and both compute nodes at 10:29, then all five nodes together at 10:46. Per staff guidance (verbal), AI use is acknowledged in the team's presentation, not in each reply.

For a duplicate, reply: "Duplicate of #N, closing. Root cause, fix and verification are in the internal note on #N." Make sure the note on #N is a real **Note**, not a Reply.

---

## Prometheus crash-looping or down (management)

> Fixed. Prometheus could not load its config because one setting was missing its time unit.
>
> In /opt/prometheus/prometheus.yml, line 4 read `scrape_interval: 15`. Prometheus refused to start with `not a valid duration string: "15"`, and systemd restarted it 610 times.
>
> Change: `scrape_interval: 15s`. `promtool check config` passes. The original is backed up in /root/ciuk-backup/ on management.
>
> Verified after a full-cluster reboot at 10:46 UTC: prometheus is active and enabled, with 0 restarts, and `/-/ready` returns "Prometheus Server is Ready."

## Loki crash-looping or down (management)

> Fixed. Loki could not parse its config because one setting held text instead of a time value.
>
> In /opt/loki/loki-local-config.yml, line 13 read `chunk_idle_period: not-a-duration`. Loki exited at every start with `failed parsing config ... yaml: unmarshal errors`, and systemd restarted it 610 times.
>
> Change: `chunk_idle_period: 5m`. `loki -verify-config` reports the config as valid. The original is backed up in /root/ciuk-backup/ on management.
>
> Verified after a full-cluster reboot at 10:46 UTC: loki is active and enabled, with 0 restarts, and `/ready` returns 200.

## munge failing on wlm (or Slurm authentication errors)

> Fixed. munge refused to start on wlm because its key file was readable by every user.
>
> /etc/munge/munge.key on wlm had mode 0444. At boot munged stopped with `Keyfile is insecure: "/etc/munge/munge.key" should not be readable or writable by group (perms=0444)`. Without munge, slurmctld cannot authenticate the compute nodes. The other four nodes already had 0400.
>
> Change: `chmod 0400 /etc/munge/munge.key` (owner munge:munge, as on the other nodes).
>
> Verified after a full-cluster reboot at 10:46 UTC: munge started at boot with no errors, the key is 0400 on all five nodes, both compute nodes are idle, and a test job from login ran on compute01 and wrote its output to /home/shared.
