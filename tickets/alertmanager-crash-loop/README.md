# Alertmanager crash loop on the management node

On 4 December 2026, `alertmanager.service` on the management node exited every five seconds. The systemd journal recorded 496 automatic restarts. Each startup failed while Alertmanager was loading `/opt/alertmanager/alertmanager.yml`, with the error `not a valid duration string: "1"`.

Line 9 specified `repeat_interval: 1` without a time unit. The corrected setting, `repeat_interval: 1h`, sets a one-hour interval for repeat notifications. Alertmanager loaded the corrected file and stayed running.

## Verification

At 10:23:40 UTC on 4 December 2026, the following checks ran on the management node.

| Command | Observed result |
| --- | --- |
| `sudo -u prometheus /opt/alertmanager/amtool check-config /opt/alertmanager/alertmanager.yml` | Configuration check succeeded. |
| `systemctl show alertmanager -p ActiveState -p SubState -p NRestarts -p UnitFileState -p ActiveEnterTimestamp` | Active and running since 10:21:23 UTC, zero automatic restarts, enabled at boot. |
| `curl -fsS http://127.0.0.1:9093/-/ready` | Returned `OK`. |

These checks verified recovery from the crash loop. The FreeScout ticket number is still to be added; the team plan records the ticket as closed by Student 3.

## Reboot status

The fix (file changed 10:20:50 UTC) survived both reboots of management, at 10:29:39 and 10:46:48 UTC. Each time `alertmanager` came up at boot with 0 restarts and `/-/ready` returned `OK` (checked 10:42 and 10:52). The journal of the 09:34 boot confirms the original fault: 534 scheduled restarts, each logging "Loading configuration file failed".
