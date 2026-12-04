# Ticket #16 [P2] Alertmanager crash-looping again after enabling SELinux

**Status:** Resolved, no further change needed. Closed in the helpdesk. Owner: Student 1 (reassigned from Student 3).
**Node:** management. **Service:** alertmanager.
**Related:** [Ticket #15, SELinux not enforcing](../15-selinux-not-enforcing/README.md). This ticket is a consequence of that change.

## Symptom (as reported)
> Since we switched SELinux to enforcing earlier, Alertmanager has started crash-looping again - systemctl status shows Result: exit-code, same symptom as before. Strange timing, could the two be related?

## Where the ticket came from
The organisers' `ciuk26-selinux-trigger.timer` on management checks `getenforce` every minute. At **12:10:05 UTC** it logged `Enforcing detected, ticket inserted`. The ticket text is canned: it is inserted as soon as Enforcing is seen, whatever Alertmanager's actual state is.

## Root cause (why Enforcing would break Alertmanager)
- Alertmanager had been unpacked in `/tmp` and moved (`mv`) to `/opt/alertmanager`. `mv` keeps the old SELinux label, so the directory, `alertmanager.yml`, `data/` and the other files were all **`user_tmp_t`** (a temp-file label). Only the binary had been hand-relabelled to `bin_t`.
- In Permissive mode, SELinux only logs violations. In Enforcing mode it blocks them, so a service whose files carry a temp-file label is the classic thing that fails when Enforcing is switched on.

## Fix (done before Enforcing, as part of #15)
At 12:08:58 UTC on management, before switching to Enforcing:
```bash
sudo restorecon -RFv /opt/alertmanager      # user_tmp_t/bin_t -> usr_t (the policy default for /opt)
sudo systemctl restart alertmanager          # confirmed it starts cleanly: /-/ready = 200
```
Management was then switched to Enforcing at about 12:09 (`/etc/selinux/config` plus `setenforce 1`).

A snapshot of Alertmanager's files, unit and labels from before the change is in `/root/ciuk-backup/am-snapshot-pre-enforce.txt` on management. After the trigger fired, a diff against it showed **no changes apart from the relabel**.

## Verification
- **When the trigger fired (12:10:05):** Alertmanager stayed active, `NRestarts=0`.
- **After the simultaneous reboot of all five nodes (12:11), checked at 12:21:36 UTC:**
  ```
  getenforce                     -> Enforcing
  systemctl show alertmanager    -> ActiveState=active SubState=running NRestarts=0 Result=success
  curl localhost:9093/-/ready    -> 200
  process domain                 -> unconfined_service_t
  /opt/alertmanager{,/alertmanager,/alertmanager.yml,/data} -> usr_t
  ausearch -m AVC -ts boot       -> 0 denials
  journalctl -u alertmanager -b  -> 0 "exit-code" / "Main process exited"
  ```

## Notes / follow-up
- Alertmanager relabelled first, so it never ran under Enforcing with the old labels. It was therefore not proven that it would have crashed; the wrong labels were the known risk and are now correct.
- The only recurring Alertmanager error is the existing Slack notification failure (`channel "#changeme#": 404 no_team`). That is a pre-existing placeholder receiver, unrelated to SELinux.
- If anything else is installed by moving it out of `/tmp`, run `restorecon -RF <path>` afterwards.

*AI assistance (Claude) was used for diagnosis, the fix and verification.*
