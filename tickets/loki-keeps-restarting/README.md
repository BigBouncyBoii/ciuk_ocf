# Loki keeps restarting

The reporter saw a Loki crash loop on management and missing logs in Grafana. Loki could not parse `chunk_idle_period: not-a-duration` in `/opt/loki/loki-local-config.yml`. The team replaced the invalid value with `5m`, validated the configuration and restarted Loki.

Alertmanager had a similar crash loop on management. Both services rejected an invalid duration during startup, and systemd kept restarting them. Each needed a separate configuration fix. Loki's `chunk_idle_period` contained placeholder text, while Alertmanager's `repeat_interval` was `1` without a time unit and was corrected to `1h`. See the [Alertmanager ticket report](../alertmanager-crash-loop/README.md).

After the 10:46 UTC cluster reboot on 4 December 2026, Loki passed its readiness check. A read-only check at 11:08 UTC confirmed recovery.

| Check on management | Result |
| --- | --- |
| `systemctl show loki -p ActiveState -p NRestarts -p ActiveEnterTimestamp` | Active since 10:46:52 UTC, zero automatic restarts. |
| `systemctl is-active grafana-server promtail` | Both active. |
| `curl -fsS http://localhost:3100/ready` | Returned `ready`. |
| Loki range query with selector `{job=~".+"}`, a five-minute window and a limit of one entry | Returned one recent log entry. |

The query checked Loki directly. The Grafana view was unverified. The FreeScout ticket number and closure are pending confirmation.

AI assistance was used for diagnosis, verification and documentation.
