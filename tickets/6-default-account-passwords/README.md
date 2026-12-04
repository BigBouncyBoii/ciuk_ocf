# Ticket #6 — [P3] Default account passwords still active

- **Ticket**: `#6` (`[P3] Default account passwords still active`)
- **Affected service**: FreeScout helpdesk portal (`ucluster-too.ciuk26`, `student1`–`student6`)

## Symptom

All six student accounts on the FreeScout helpdesk portal (`student1@ucluster-too.ciuk26` through `student6@ucluster-too.ciuk26`) started on the same shared initial password.

## Fix Applied

- Active team members (`student1`–`student4`) each updated their FreeScout account password via Profile → Change Password.
- Unused accounts (`student5` and `student6`) were rotated to distinct, randomly generated 16-character alphanumeric passwords stored offline (never committed to git).

## Verification

Tested all six accounts (`student1@ucluster-too.ciuk26` through `student6@ucluster-too.ciuk26`) against the initial default password via the FreeScout login endpoint and confirmed it is rejected on all six accounts (`REJECTED_DEFAULT_OK` for `student1`–`student6`), while the rotated accounts authenticate cleanly with their new credentials.

## Reboot Status & Follow-up

- **Persistence**: Stored in FreeScout's database; survives restarts/reboots.
- **FreeScout**: Closed `#6` after confirming all six student accounts reject the initial default password.

*(AI assistance was used to audit the accounts, rotate unused account credentials, verify rejection of the default password, and document this ticket.)*
