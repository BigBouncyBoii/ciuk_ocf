# Duplicate and related tickets

Tickets #4, #5 and #10 were three reports of one hostname lookup problem on management. SSH by IP worked in all three cases. Ticket #5 covered login, WLM and both compute nodes. Tickets #4 and #10 reported the compute and WLM cases individually. The team restored management’s private DNS settings and local hostname entries, then verified SSH by name after reboot. The shared fix is counted once and documented in the internal Note on #4. [#4](tickets/4-compute-node-unreachable-by-hostname/README.md) · [#5](tickets/5-cannot-ssh-to-nodes-by-name/README.md) · [#10](tickets/10-ssh-wlm-fails-to-resolve/README.md)

| Tickets | Why they’re separate |
| --- | --- |
| [#2 Slurm jobs pending](tickets/2-slurm-jobs-stuck-in-pending/README.md) and #4/#5/#10 SSH by name | In #2, each compute node’s own hostname had to match the name Slurm expected before it could register. The SSH tickets concerned how management looked up those nodes’ addresses. |
| #2 Slurm jobs pending and [#3 shared home](tickets/3-cannot-write-to-shared-home/README.md) | In #2, jobs waited for compute nodes to register. In #3, jobs started but failed when writing output because management exported the shared directory read-only. |
| [#12 Loki restarting](tickets/12-loki-keeps-restarting/README.md) and [#13 auth log missing](tickets/13-auth-log-not-reaching-loki/README.md) | In #12, Loki could not start. In #13, other logs were arriving, but Promtail lacked permission to read one file, `/var/log/secure`. |
| [#14 Prometheus](tickets/14-prometheus-wont-start/README.md), [#1 Alertmanager](tickets/1-alertmanager-crash-loop/README.md) and #12 Loki | All three restarted repeatedly after rejecting an invalid duration. Each service needed a separate configuration change. Prometheus’s scrape interval became `15s`, Alertmanager’s repeat interval became `1h`, and Loki’s chunk idle period became `5m`. |

AI assistance was used to compile this comparison from the team’s ticket records.
