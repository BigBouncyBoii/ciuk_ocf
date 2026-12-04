# Ticket #4 — [P3] Compute node unreachable by hostname

- **Ticket**: `#4` (`[P3] Compute node unreachable by hostname`)
- **Affected nodes / services**: `management` (`ucluster-too-management`, `10.8.1.166`), `systemd-resolved`, `/etc/resolv.conf`
- **Duplicate**: Ticket `#5` (`../5-cannot-ssh-to-nodes-by-name/README.md`)

## Symptom

`ssh ucluster-too-compute01` failed to resolve the hostname from the management node, while SSH to its IP address, internet access, and `dnf` package installs still worked.

## Root Cause & Evidence

Comparing `management` against all four healthy cluster nodes (`login`, `wlm`, `compute-01`, `compute-02`):

- On the four healthy nodes, `/etc/resolv.conf` is the standard Amazon Linux 2023 symlink to `/run/systemd/resolve/resolv.conf` (`system_u:object_r:net_conf_t:s0`), populated via DHCP on `ens5` with the AWS VPC Route53 private resolver (`nameserver 10.8.0.2`) and search domain (`search ucluster-too.ciuk26.ocf`).
- On `management`, `/etc/resolv.conf` had been replaced with a static regular file containing `# search ucluster-too.ciuk26.ocf` (commented out) and `nameserver 8.8.8.8`.
- This forced `systemd-resolved` into `resolv.conf mode: foreign`, importing `8.8.8.8` and bypassing the VPC private DNS resolver. Public DNS (`8.8.8.8`) resolved external/repo domains normally, while internal `*.ucluster-too.ciuk26.ocf` short names and FQDNs failed to resolve.

## Fix Applied

On `management`:

```bash
sudo ln -sf /run/systemd/resolve/resolv.conf /etc/resolv.conf
sudo restorecon -F -v /etc/resolv.conf
sudo systemctl restart systemd-resolved
```

Checked boot persistence: `systemd-networkd` (`/usr/lib/systemd/network/80-ec2.network` with `DHCP=yes`, `UseDNS=yes`, `UseDomains=yes`) and `systemd-resolved` (`uplink` mode) are enabled, `/usr/lib/tmpfiles.d/systemd-resolve.conf` uses `L!` (does not overwrite an existing symlink), `cloud-init` has no `manage_resolv_conf` override, and no cron/timer overwrites `/etc/resolv.conf`.

## Verification

Ran on `management` (`10.8.1.166`):

| Command | Observed result |
| --- | --- |
| `ls -lZ /etc/resolv.conf` | Symlink to `/run/systemd/resolve/resolv.conf` (`system_u:object_r:net_conf_t:s0`). |
| `cat /etc/resolv.conf` | `nameserver 10.8.0.2` and `search ucluster-too.ciuk26.ocf`. |
| `resolvectl status` | `resolv.conf mode: uplink`; `ens5` has `DNS Servers: 10.8.0.2`, `DNS Domain: ucluster-too.ciuk26.ocf`. |
| `getent hosts ucluster-too-compute01 ucluster-too-compute02 ucluster-too-wlm ucluster-too-login` | Resolved `10.8.1.211`, `10.8.1.58`, `10.8.1.169`, `10.8.1.219`. |
| `ping -c1` & `ssh` by short name to all four nodes | `0% packet loss` and successful SSH connection to each node. |
| `dig +short aws.amazon.com && sudo dnf check-update -q` | External DNS and `dnf` exit `0`. |
| `sinfo` | Reaches `ucluster-too-wlm` (previously failed to resolve controller). |

## Reboot Status & Follow-up

- **Reboot tested**: Pending (holding `management` reboot until Ticket `#8` CIS Level 1 hardening completes so all management fixes are reboot-verified together).
- **FreeScout**: Post internal **Note** on `#4` documenting the shared root cause with `#5`, then close `#4` and `#5` after the `management` reboot verification passes.

*(AI assistance was used to diagnose, verify, and document this fix.)*
