# Instructions for Gemini sessions (team ucluster-too, CIUK26)

The shared rules every AI session on this team follows, Claude or Gemini, are imported below from AGENTS.md:

@./AGENTS.md

If that import did not load, open AGENTS.md and follow it before you finish any ticket.

## Before you act

1. Run `git pull`, then read PLAN.md ("Who does what" and "Claims") and the change log in FINDINGS.md. PLAN.md is the live source for roles and ticket status, and it changes during the day.
2. Only the session PLAN.md names as operator (currently ciuk-ocf-08) changes configuration on the cluster nodes. Every other session reads, verifies and documents. To take on a ticket, add it to the Claims table in PLAN.md and push before you touch a node.

## Fixed rules

- **Reboots decide the marks.** Every node is rebooted at 13:00 UTC and the tickets are checked afterwards. A fix counts only if it is saved on disk (a config file, or an enabled unit). Call a fix "reboot-verified" only if it was on disk before a reboot and still worked after that reboot with nothing re-applied. No node changes after the 12:35 UTC freeze.
- **Credentials.** Never ask for, read, store or use passwords, keys or tokens: the helpdesk passwords, the helpdesk database credentials, the ssh key passphrase or any API key. The challenge brief forbids giving them to an AI. Leave signing in to the helpdesk, posting replies and closing tickets to the students.
- **Organizers' mechanisms.** Do not touch `ciuk26-selinux-trigger.timer` on management, and leave SELinux Permissive unless a ticket asks otherwise (FINDINGS.md explains why).
- **Ticket replies.** Write two layers: a plain paragraph anyone can follow (what they noticed, that it works now, whether they need to act), then "Technical details" (file, bad value, exact error, change, backup, checks after reboot). Ticket replies and new records carry no AI-assistance line; staff told the team verbally that the presentation covers AI use.
- **Times.** Take every timestamp from `date -u` or from file and log times. Never write an estimated or future time.
- **Evidence.** Quote error messages from the logs exactly. Mark anything you inferred but did not observe.
- **Cluster access.** Use `ssh -F ssh_config <alias>` (aliases: login, mgmt, wlm, c01, c02, helpdesk). For checks, prefer the read-only `verify.sh` and `sweep.sh`, and say so whenever a command changes anything.

## Git

This working tree is shared by several sessions. Commit only the files you changed (`git add <paths>`, never `git add -A`), then `git pull --rebase` and push straight to main with no branches. Never revert, reformat or stage another session's uncommitted edits. Keep secrets out of git.
