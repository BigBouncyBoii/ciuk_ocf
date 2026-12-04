# Ticket #10 — [P3] ssh wlm fails to resolve

- **Ticket**: `#10` (`[P3] ssh wlm fails to resolve`)
- **Status**: Duplicate of Ticket `#4` (and `#5`) — see [`../4-compute-node-unreachable-by-hostname/README.md`](../4-compute-node-unreachable-by-hostname/README.md) for the full root cause, fix, and verification.

## Symptom

Attempting to SSH from `management` to the WLM node by its cluster short hostname (`ucluster-too-wlm`) failed with `Could not resolve hostname`, while connecting by IP succeeded.

## Underlying Cause & Fix

Exact same fault as Ticket `#4`: `/etc/resolv.conf` on `management` had been replaced with a static file (`8.8.8.8`, commented search domain) instead of symlinking to `/run/systemd/resolve/resolv.conf`. Restoring the symlink and restarting `systemd-resolved` (plus syncing the team `/etc/hosts` block) restored short-name resolution across all cluster nodes.

## Verification (Post-Reboot)

Verified after `management` reboot (`10:29:39 UTC`): `getent hosts ucluster-too-wlm` resolves `10.8.1.169` and `ssh` succeeds.

## Reboot Status & Follow-up

- **Reboot tested**: Yes (`10:29:39 UTC`).
- **FreeScout**: Closed `#10` as a duplicate referencing the internal **Note** on Ticket `#4`.

*(AI assistance was used to diagnose, verify, and document this fix.)*
