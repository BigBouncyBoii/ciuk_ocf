# Ticket #14 — [P3] Prometheus won't start

The reporter saw Prometheus on management repeatedly exit and reported that metric collection had stopped. The team had traced the startup failure to line 4 of `/opt/prometheus/prometheus.yml`. Prometheus rejected `scrape_interval: 15` because the duration had no unit. At 10:27 UTC the team changed it to `15s`, validated the file with `promtool check config` and restarted the service.

## Verification on 4 December 2026

| Check on management | Result |
| --- | --- |
| `systemctl show prometheus -p NRestarts -p ActiveState -p ActiveEnterTimestamp -p UnitFileState` | Enabled and active at 11:34 UTC, with zero automatic restarts since the 10:46 UTC cluster reboot. |
| `curl -fsS http://localhost:9090/-/ready` | Returned `Prometheus Server is Ready.` |
| `curl -fsS 'http://localhost:9090/api/v1/targets?state=active'` | Fresh successful scrapes for management, login, WLM, both compute nodes and helpdesk. Both localhost targets were also up. The other 62 targets were outside the team subnet and reported down. |

The latest check required no service change. The team recorded #14 as Closed at 11:45 UTC with an internal Note. A short closing Reply was still outstanding at that check.

AI assistance was used for diagnosis, verification and documentation.
