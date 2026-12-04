# Ticket #7 — [P3] Need Ansible on the management node

- **Ticket**: `#7` (`[P3] Need Ansible on the management node`)
- **Affected nodes / services**: `management` (`ucluster-too-management`, `10.8.1.166`), `/etc/dnf/dnf.conf`, `dnf`

## Symptom

Installing Ansible on the management node via `dnf` failed with `No matching Packages to list` even though the package is available in the enabled `amazonlinux` repository.

## Root Cause & Evidence

- `rpm -V dnf-data` flagged `/etc/dnf/dnf.conf` as modified (`S.5....T. c /etc/dnf/dnf.conf`).
- `/etc/dnf/dnf.conf` contained `exclude=ansible ansible-core` under `[main]` (confirmed by `dnf config-manager --dump`), filtering both packages out of `amazonlinux`.
- Running `dnf list --disableexcludes=all '*ansible*'` confirmed `ansible` and `ansible-core` were present in `amazonlinux`. All other cluster nodes had stock `/etc/dnf/dnf.conf` files without the exclude line.

## Fix Applied

On `management`:

```bash
sudo sed -i '/^exclude=ansible ansible-core$/d' /etc/dnf/dnf.conf
sudo restorecon /etc/dnf/dnf.conf
sudo dnf install -y ansible
```

Installed `ansible-8.3.0-1.amzn2023.0.1.noarch`, `ansible-core-2.15.3-1.amzn2023.0.11.x86_64`, and `sshpass-1.09-6.amzn2023.0.1.x86_64`. Checked cron, systemd units/timers, `/etc/profile.d`, and `cloud-init` scripts to verify nothing re-adds the exclusion on reboot.

## Verification (Post-Reboot)

The fix was applied after the 10:29 reboot (`/etc/dnf/dnf.conf` changed 10:31:12, `ansible-core` installed 10:31:25 UTC), so the checks below were first run without a reboot. After the full-cluster reboot at 10:46:48 UTC, the first three checks were repeated with the same results (no `exclude=` line, both packages installed, `ansible-playbook [core 2.15.3]`):

| Command | Observed result |
| --- | --- |
| `grep -n exclude /etc/dnf/dnf.conf` | No `exclude=` line present. |
| `rpm -qa '*ansible*'` | `ansible-core-2.15.3-1.amzn2023.0.11.x86_64`, `ansible-8.3.0-1.amzn2023.0.1.noarch`. |
| `ansible --version` & `ansible-playbook --version` | `ansible [core 2.15.3]`. |
| `ansible localhost -c local -m ping` | `localhost \| SUCCESS => {"changed": false, "ping": "pong"}`. |

## Reboot Status & Follow-up

- **Reboot tested**: Yes, by the 10:46:48 UTC reboot of all five nodes. (An earlier version of this record cited the 10:29 reboot, but the fix came after it.)
- **FreeScout**: Closed `#7` with verification summary.
