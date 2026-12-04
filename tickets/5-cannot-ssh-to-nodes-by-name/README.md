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

- **Reboot tested**: Yes. Both changes were on disk before the 10:29:39 reboot (`/etc/resolv.conf` symlink 10:17:53, `/etc/hosts` block 10:26:54), and names still resolved after it and after the 10:46:48 reboot of all five nodes.
- **Second change**: a teammate also restored the missing team block in management's `/etc/hosts`, recorded in [`../ssh-short-names/README.md`](../ssh-short-names/README.md). See #4 for why both were needed.
- **FreeScout**: Close `#5` as a duplicate referencing the internal **Note** on Ticket `#4` once reboot-verified.
