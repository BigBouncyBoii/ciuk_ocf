# Ticket #5 — [P3] Cannot SSH to any of our nodes by name

- **Ticket**: `#5` (`[P3] Cannot SSH to any of our nodes by name`)
- **Status**: Duplicate of Ticket `#4` — see [`../4-compute-node-unreachable-by-hostname/README.md`](../4-compute-node-unreachable-by-hostname/README.md) for the full root cause, fix, and verification.

## Symptom

Unable to SSH from `management` into `wlm`, `login`, or either compute node by cluster short name (only by IP address).

## Underlying Cause & Fix

Exact same fault as Ticket `#4`: `/etc/resolv.conf` on `management` was a static file pointing to `8.8.8.8` with `search ucluster-too.ciuk26.ocf` commented out instead of symlinking to `/run/systemd/resolve/resolv.conf`. Restoring the symlink and restarting `systemd-resolved` restored short-name and FQDN resolution for `ucluster-too-wlm`, `ucluster-too-login`, `ucluster-too-compute01`, and `ucluster-too-compute02`.

## Verification

Verified `getent hosts`, `ping -c1`, and `ssh` by short name from `management` to `ucluster-too-wlm`, `ucluster-too-login`, `ucluster-too-compute01`, and `ucluster-too-compute02`.

## Reboot Status & Follow-up

- **Reboot tested**: Pending coordinated `management` reboot (after Ticket `#8`).
- **FreeScout**: Close `#5` as a duplicate referencing the internal **Note** on Ticket `#4` once reboot-verified.

*(AI assistance was used to diagnose, verify, and document this fix.)*
