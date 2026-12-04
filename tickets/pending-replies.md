# Replies ready for tickets that haven't arrived yet

These faults were fixed before their tickets appeared in FreeScout. When one arrives, paste its reply, set the status to **Closed**, and move the text into `tickets/<number>-<slug>/README.md` as AGENTS.md describes.

The format follows Student 1's replies on #2, #3 and #9:

```
Fixed - root cause: <one sentence>.

<What exactly was wrong: file, value, error message, why it broke.>

Change: <exact change>; backup in <path>; restarted <service> (enabled).

Verified after a reboot of <node> (<time> UTC): <observed results>.

AI assistance (Claude) was used for <what>.
```

For a duplicate: start with **Duplicate of #N - closing. Root cause and fix are in the internal note on ticket #N.**, add one paragraph of summary and a "Verified..." line, and make sure the internal note on #N is a real **Note**, not a Reply.

Evidence below was checked at 10:55 UTC. Every node except login was rebooted at 10:29.

---

## Prometheus crash-looping / not starting (management)

> Fixed - root cause: a duration in /opt/prometheus/prometheus.yml had no unit, so Prometheus refused to load its config.
>
> Line 4 read scrape_interval: 15 instead of 15s. Prometheus exited on every start with "not a valid duration string: \"15\"" (exit 2), and systemd's Restart=always had it crash-looping (over 600 restarts).
>
> Change: set scrape_interval: 15s; promtool check config passes; original backed up in /root/ciuk-backup/prometheus.yml; restarted prometheus (enabled).
>
> Verified after a reboot of management (10:29 UTC): prometheus active with 0 restarts, /-/ready returns 200, and the running config reports scrape_interval: 15s.
>
> AI assistance (Claude) was used for diagnosis and applying this fix.

## Loki crash-looping / not starting (management)

> Fixed - root cause: /opt/loki/loki-local-config.yml contained an invalid duration, so Loki couldn't parse its config.
>
> Line 13 read chunk_idle_period: not-a-duration. Loki exited on every start with "cannot unmarshal !!str `not-a-d...` into time.Duration", and Restart=always kept it crash-looping.
>
> Change: set chunk_idle_period: 5m; loki -verify-config reports "config is valid"; original backed up in /root/ciuk-backup/loki-local-config.yml; restarted loki (enabled).
>
> Verified after a reboot of management (10:29 UTC): loki active with 0 restarts and /ready returns 200. Right after a start it briefly returns 503 "Ingester not ready" while the ingester joins its ring, which is normal.
>
> AI assistance (Claude) was used for diagnosis and applying this fix.

## munge failing at boot on wlm (or "Slurm auth errors after reboot")

> Fixed - root cause: /etc/munge/munge.key on wlm had mode 0444, and munged refuses to start with a key other users can read.
>
> At boot (09:34) munge failed with "Keyfile is insecure: /etc/munge/munge.key should not be readable or writable by group (perms=0444)". Without munge, slurmctld can't authenticate the compute nodes. The other four nodes had the correct 0400.
>
> Change: chmod 0400 /etc/munge/munge.key (owner munge:munge, same as the other nodes). The mode is stored on disk, so it persists.
>
> Verified after a reboot of wlm (10:29 UTC): munge started at boot with no errors, munge -n | unmunge returns Success, a credential made on compute01 decodes on wlm, and sinfo shows both compute nodes idle.
>
> AI assistance (Claude) was used for diagnosis and applying this fix.
