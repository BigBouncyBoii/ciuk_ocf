#set page(
  paper: "a4",
  margin: (top: 11mm, bottom: 11mm, left: 12mm, right: 12mm),
  footer: context [
    #line(length: 100%, stroke: 0.4pt + rgb("#CBD5E1"))
    #v(-4pt)
    #grid(
      columns: (1fr, auto),
      text(size: 7pt, fill: rgb("#64748B"))[Team UCLuster Too · CIUK 2026 OCF Cluster Support Challenge · 4 December 2026],
      text(size: 7pt, font: "IBM Plex Mono", fill: rgb("#64748B"))[Page #counter(page).display("1 / 1", both: true)],
    )
  ],
)
#set text(font: "IBM Plex Sans", size: 8.3pt, fill: rgb("#1E293B"))
#set par(leading: 0.52em, spacing: 0.45em)

#let navy = rgb("#0F172A")
#let slate = rgb("#334155")
#let muted = rgb("#64748B")
#let teal = rgb("#0D9488")
#let teal-bg = rgb("#F0FDFA")
#let border = rgb("#CBD5E1")
#let card-bg = rgb("#F8FAFC")
#let amber-bg = rgb("#FFFBEB")
#let amber-bd = rgb("#F59E0B")
#let green = rgb("#059669")

#let section-head(num, title) = {
  v(4pt)
  grid(
    columns: (auto, 1fr),
    column-gutter: 6pt,
    align: horizon,
    box(fill: navy, radius: 2pt, inset: (x: 5pt, y: 2pt))[
      #text(fill: white, size: 7.5pt, weight: "bold", font: "IBM Plex Mono")[#num]
    ],
    text(size: 10pt, weight: "bold", fill: navy)[#title],
  )
  v(-2pt)
  line(length: 100%, stroke: 0.8pt + teal)
  v(3pt)
}

#let badge(label, bg: rgb("#E2E8F0"), fg: navy) = box(
  fill: bg,
  radius: 2pt,
  inset: (x: 3.5pt, y: 1.2pt),
  baseline: 1pt,
)[#text(font: "IBM Plex Mono", size: 6.9pt, weight: "bold", fill: fg)[#label]]

#let code(s) = text(font: "IBM Plex Mono", size: 7.3pt, fill: rgb("#0F172A"))[#s]

// ======================== PAGE 1 ========================
#block(
  width: 100%,
  fill: navy,
  radius: 5pt,
  inset: (x: 12pt, y: 9pt),
)[
  #grid(
    columns: (1fr, auto),
    align: (left + horizon, right + horizon),
    [
      #text(fill: rgb("#5EEAD4"), font: "IBM Plex Mono", size: 7.2pt, weight: "bold")[
        ON-CALL SHIFT HANDOVER & INCIDENT DOSSIER · CIUK 2026 OCF CLUSTER SUPPORT CHALLENGE
      ]
      #v(1pt)
      #text(fill: white, size: 15.5pt, weight: "bold")[Team UCLuster Too — Final Operations Report]
      #v(1pt)
      #text(fill: rgb("#CBD5E1"), size: 8pt)[
        4 December 2026 · 10:00–13:00 UTC · Crew: Bobby Ta, Eric Huang, James Wang, Ada Ge · 5× AL2023 Nodes
      ]
    ],
    box(
      fill: rgb("#134E4A"),
      stroke: 0.8pt + rgb("#2DD4BF"),
      radius: 4pt,
      inset: (x: 8pt, y: 5pt),
    )[
      #align(center)[
        #text(fill: rgb("#5EEAD4"), font: "IBM Plex Mono", size: 6.8pt, weight: "bold")[CLUSTER STATUS] \
        #text(fill: white, font: "IBM Plex Mono", size: 10pt, weight: "bold")[ALL GREEN]
      ]
    ],
  )
]

#v(5pt)

// KPI Scorecard
#grid(
  columns: (1fr, 1fr, 1fr, 1fr),
  column-gutter: 6pt,
  ..((
    ("16 / 16", "TICKETS CLOSED", "0 open · board matched"),
    ("101 → 5", "CIS LEVEL 1 FAILS", "239/244 pass (98.0%) · <10 tier"),
    ("5 / 5", "SELINUX ENFORCING", "0 AVC denials · 0 failed units"),
    ("3× FULL", "5-NODE REBOOTS", "10:46, 12:11 & 12:39 UTC"),
  ).map(((big, lbl, sub)) => block(
    width: 100%,
    fill: card-bg,
    stroke: 0.6pt + border,
    radius: 4pt,
    inset: (x: 7pt, y: 5.5pt),
  )[
    #text(font: "IBM Plex Mono", size: 6.5pt, weight: "bold", fill: teal)[#lbl] \
    #text(size: 13pt, weight: "bold", fill: navy)[#big] \
    #text(size: 6.9pt, fill: muted)[#sub]
  ]))
)

#section-head("01", "What We Completed — All 16 Tickets Resolved & Reboot-Verified")

#set table(
  stroke: (x: none, y: 0.4pt + rgb("#E2E8F0")),
  inset: (x: 5pt, y: 3.8pt),
  fill: (col, row) => if row == 0 { rgb("#F1F5F9") } else { none },
)

*HPC Scheduler & Shared Storage* #h(4pt) #badge("P1–P2 CRITICAL", bg: rgb("#FEE2E2"), fg: rgb("#991B1B"))
#v(1pt)
#table(
  columns: (48pt, 104pt, 1fr),
  align: (left, left, left),
  [*Ticket*], [*Symptom*], [*Root Cause, Persistent Fix & Post-Reboot Evidence*],
  [#badge("#2 P1")], [Slurm jobs stuck pending], [Compute nodes booted with EC2 `ip-10-8-1-*` hostnames so `slurmd` could not match `NodeName`. Set persistent hostnames (`ucluster-too-compute01/02`) + `preserve_hostname: true`. Verified Jobs 33 & 34 post-12:11 reboot.],
  [#badge("#3 P2")], [Shared home read-only], [`/etc/exports` on `mgmt` shared `/export/home_shared` as `ro`. Changed to `rw` + `exportfs -ra`. Verified `rw` mount and Slurm output files in `/home/shared` across all clients after both reboots.],
  [#badge("#11 P1")], [Munge key perms wrong], [`/etc/munge/munge.key` on `wlm` was `0444` (world-readable). Locked down to `0400` (`munge -n | unmunge` clean across all nodes after reboot). Spotted early in our 10:24 read-only sweep.],
)

#v(2pt)
*Monitoring & Logging Stack* #h(4pt) #badge("CONFIG SYNTAX & LOG ACLS", bg: rgb("#E0F2FE"), fg: rgb("#075985"))
#v(1pt)
#table(
  columns: (48pt, 104pt, 1fr),
  [*Ticket*], [*Symptom*], [*Root Cause, Persistent Fix & Post-Reboot Evidence*],
  [#badge("#1 P3")], [Alertmanager crash-loop], [`/opt/alertmanager/alertmanager.yml` had `repeat_interval: 1` (missing time unit). Changed to `1h`, checked with `amtool`, verified `/-/ready` 200 and 0 restarts post-reboot.],
  [#badge("#12 P3")], [Loki keeps restarting], [`/opt/loki/loki-local-config.yml` had `chunk_idle_period: not-a-duration`. Fixed to `5m` (caught early in 10:24 sweep). Verified `/ready` 200 and live log queries after both reboots.],
  [#badge("#14 P3")], [Prometheus won't start], [`/opt/prometheus/prometheus.yml` had `scrape_interval: 15` (no unit). Fixed to `15s` + `promtool check config` (caught early in 10:24 sweep). All 6 node scrape targets `up` post-reboot.],
  [#badge("#13 P3")], [Auth log missing in Loki], [Promtail runs as `loki` and hit `permission denied` on `/var/log/secure`. Added `setfacl -m u:loki:r-- /var/log/secure` + matching `logrotate` postrotate hook. ACL persisted across 12:11 reboot; live `sshd`/`sudo` lines reach Loki.],
)

#v(2pt)
*Networking, Time, Tooling & Access* #h(4pt) #badge("DUPLICATE NOTE ON #4", bg: teal-bg, fg: teal)
#v(1pt)
#table(
  columns: (48pt, 104pt, 1fr),
  [*Ticket*], [*Symptom*], [*Root Cause, Persistent Fix & Post-Reboot Evidence*],
  [#badge("#4/#5/#10")], [Hostname / SSH lookup _(only true duplicates)_], [`mgmt` had a static `/etc/resolv.conf` pointing at `8.8.8.8` and lacked local team aliases. Restored `systemd-resolved` symlink (`10.8.0.2`) + `/etc/hosts` block. Documented full fix in an internal *Note* on `#4`; closed `#5` & `#10` citing it.],
  [#badge("#6 P3")], [Default portal passwords], [Rotated all six FreeScout accounts (`student1`–`student6`) and confirmed the shared default password is rejected across all six logins.],
  [#badge("#7 P3")], [Cannot install Ansible], [`/etc/dnf/dnf.conf` on `mgmt` had `exclude=ansible ansible-core`. Removed exclusion and installed `ansible` / `ansible-core 2.15.3`; verified intact after reboot.],
  [#badge("#9 P3")], [Mgmt clock won't sync], [`/etc/chrony.conf` pointed at unreachable TEST-NET `192.0.2.1`. Restored stock AL2023 config (`sourcedir /run/chrony.d` → Amazon Time Sync `169.254.169.123`); verified synchronized post-reboot.],
)

#v(2pt)
*Security & SELinux Enforcement* #h(4pt) #badge("ZERO AVC DENIALS", bg: rgb("#DCFCE7"), fg: rgb("#166534"))
#v(1pt)
#table(
  columns: (48pt, 104pt, 1fr),
  [*Ticket*], [*Symptom*], [*Root Cause, Persistent Fix & Post-Reboot Evidence*],
  [#badge("#15 P2")], [SELinux not enforcing], [`restorecon -Rn` revealed `/opt/alertmanager/**` and `/usr/local/bin/node_exporter` carried `user_tmp_t` from `/tmp` extraction. Relabeled cleanly (`restorecon -RF`), set `SELINUX=enforcing` on all 5 nodes, verified across 12:11 reboot (0 AVCs, Slurm Jobs 33–34 OK).],
  [#badge("#16 P2")], [Alertmanager after SELinux], [Triggered at 12:10:05 when Enforcing activated. Because `/opt/alertmanager` was relabeled beforehand (`usr_t`), Alertmanager never crashed (`ActiveState=active`, `NRestarts=0`, `/-/ready` 200 post-12:11 reboot).],
  [#badge("#8 P3")], [CIS L1 hardening (`mgmt`)], [Built upstream `ComplianceAsCode/content` `v0.1.83` for `al2023`; cut fails *101 → 5* (`98.0%`, reboot-verified 12:14 UTC with zero re-apply). Full breakdown on Page 2.],
)

#v(4pt)
#block(
  width: 100%,
  fill: amber-bg,
  stroke: (left: 3pt + amber-bd, rest: 0.5pt + rgb("#FDE68A")),
  radius: 3pt,
  inset: (x: 8pt, y: 5.5pt),
)[
  #text(weight: "bold", fill: rgb("#92400E"))[Live Intrusion Response ("Accidental" OCF Sabotage):]
  At `12:01:18 UTC`, our live SSH/Slurm tripwire caught `ocf-admin@ciuk26` logging into `login`, creating `/home/ec2-user/heavy_job.sh` (spawning 2× `yes > /dev/null &` CPU burners), and submitting `load-test` Slurm Jobs 26 & 27 pinned to `compute01`. Within \~80 s we cancelled both jobs (`scancel -n load-test`), removed the script, confirmed compute nodes idle, and reported root cause + fix in `#ucluster-too`.
]

#pagebreak()

// ======================== PAGE 2 ========================
#section-head("02", "CIS Level 1 Hardening Deep-Dive — Ticket #8 (management)")

Because Amazon Linux 2023's packaged SCAP content omits `xccdf_org.ssgproject.content_profile_cis_server_l1`, we built the latest upstream `ComplianceAsCode/content` (`v0.1.83`) from source for `al2023` and created reusable, idempotent scripts (`build_scap_content.sh`, `harden.sh`, `scan.sh`) under `/home/ec2-user/cis-hardening/`.

// Visual progress bar card
#block(
  width: 100%,
  fill: card-bg,
  stroke: 0.6pt + border,
  radius: 4pt,
  inset: (x: 8pt, y: 6.5pt),
)[
  #grid(
    columns: (100pt, 1fr, 114pt),
    row-gutter: 5pt,
    column-gutter: 8pt,
    align: (left + horizon, horizon, right + horizon),
    [#text(size: 7.7pt, weight: "bold")[Baseline (`v0.1.83`)]],
    box(width: 100%, height: 8pt, fill: rgb("#FEE2E2"), radius: 3pt)[
      #box(width: 58.6%, height: 8pt, fill: rgb("#F59E0B"), radius: 3pt)[]
    ],
    [#text(font: "IBM Plex Mono", size: 7.3pt)[143/244 · *101 fail* (58.6%)]],

    [#text(size: 7.7pt, weight: "bold")[10:46 Clean Reboot]],
    box(width: 100%, height: 8pt, fill: rgb("#FEE2E2"), radius: 3pt)[
      #box(width: 97.1%, height: 8pt, fill: teal, radius: 3pt)[]
    ],
    [#text(font: "IBM Plex Mono", size: 7.3pt)[237/244 · *7 fail* (97.1%)]],

    [#text(size: 7.7pt, weight: "bold", fill: green)[12:14 Final Reboot]],
    box(width: 100%, height: 8pt, fill: rgb("#FEE2E2"), radius: 3pt)[
      #box(width: 98.0%, height: 8pt, fill: green, radius: 3pt)[]
    ],
    [#text(font: "IBM Plex Mono", size: 7.3pt, weight: "bold", fill: green)[239/244 · 5 fail (98.0%)]],
  )
]

#v(3pt)
*Persistence catches solved & verified (zero re-apply after 12:11 reboot):*
(1) `rsyslog_files_groupownership` — our `10:46` clean reboot surfaced a 7th failure because `cloud-init` resets its log group to `adm` on boot; fixed persistently via `/etc/cloud/cloud.cfg.d/99_cis_logperms.cfg` (`syslog_fix_perms: root:root`).
(2) `mount_option_tmp_noexec` — added `tmpfs /tmp tmpfs defaults,nodev,nosuid,noexec 0 0` to `/etc/fstab` (backed up to `/root/ciuk-backup/`) to widen our margin below `<10` from 3 to 4 rules.
The clean post-reboot HTML scan (`final-post-reboot-report.html`, 12:14 UTC) was shared in `#ucluster-too`.

#v(3pt)
*Why the Remaining 5 CIS Checks Were Intentionally Skipped* _(top tier is `<10`; breaking NFS/Slurm forfeits all 10 tier points)_:
#table(
  columns: (148pt, 1fr),
  [*Skipped CIS Rule*], [*Plain-English Operational Justification*],
  [#code("service_nfs_disabled")], [`management` exports `/export/home_shared` over NFS. Disabling `nfs-server` breaks shared storage, breaks Ticket `#3`, and fails the mandatory Slurm E2E grading check.],
  [#code("service_rpcbind_disabled")], [Directly required by `nfs-server.service` and `rpc-statd.service` via `rpcbind.socket`; turning it off risks breaking `/home/shared` NFS startup on boot.],
  [#code("selinux_confinement_of_daemons")], [9 custom `/opt/` & AWS daemons (`grafana`, `promtail`, `loki`, `prometheus`, `alertmanager`, `munged`, `amazon-ssm-agent`, `acpid`, `systemd-inhibit`) run in `unconfined_service_t` without stock AL2023 policies. Even with SELinux Enforcing (`#15`), forcing custom policies risks breaking monitoring.],
  [#code("accounts_password_pam_retry")], [`retry=3` *is* active in `/etc/pam.d/system-auth`, `password-auth`, and `pwquality.conf`. The upstream OVAL rule hard-requires Red Hat `authselect` (`oval:ssg-enable_authselect:def:1`), which AL2023 does not use by default; forcing `authselect` risks breaking SSH/sudo for zero security gain.],
  [#code("rsyslog_remote_loghost")], [Cluster logs already ship centrally via Promtail → Loki; there is no external syslog server to forward to.],
)

#v(3pt)
#section-head("03", "What We Didn't Change — Uncompleted & Deliberate Trade-Offs")

#grid(
  columns: (1fr, 1fr),
  column-gutter: 8pt,
  block(width: 100%, fill: card-bg, stroke: 0.5pt + border, radius: 3pt, inset: 7pt)[
    *Unresolved Tickets:* *None* — all 16 tickets (`#1`–`#16`) were resolved, reboot-verified, and matched against live state before the `12:35 UTC` freeze. \
    #v(3pt)
    *Helpdesk VM SELinux:* Left in `Permissive`. It hosts FreeScout in Docker (not a cluster compute/WLM node), so we avoided risking portal downtime near grading.
  ],
  block(width: 100%, fill: card-bg, stroke: 0.5pt + border, radius: 3pt, inset: 7pt)[
    *Non-Mgmt Promtail (`login`, `wlm`, `c01`, `c02`):* Base image pointed Promtail at `localhost:3100` (Loki runs on `mgmt` only) without `/var/log/secure` ACLs. Unticketed; scoped `#13` cleanly to `mgmt`. \
    #v(3pt)
    *Slurm `InvalidAccount` Backfill Wait (1–28 s):* Jobs complete cleanly (`ExitCode 0:0`); avoided risky `slurm.conf` churn. Alertmanager `#changeme#` Slack webhook left as pre-existing placeholder.
  ],
)

#v(2pt)
#section-head("04", "Cluster Architecture & Ticket Fault Map")

#align(center)[
  #image("cluster-fault-map.svg", width: 100%)
]

#v(2pt)
#section-head("05", "Shift Timeline, Summary & Lessons Learned")

#block(
  width: 100%,
  fill: rgb("#F8FAFC"),
  stroke: 0.5pt + border,
  radius: 3pt,
  inset: (x: 6pt, y: 4.5pt),
)[
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    column-gutter: 5pt,
    ..((
      ("10:24", "5-node sweep caught Loki, Prom & Munge pre-ticket"),
      ("10:46", "Rehearsal reboot #1 caught cloud-init CIS drift"),
      ("12:01", "Caught & cleared OCF load-test sabotage (~80s)"),
      ("12:11", "Simultaneous 5-node SELinux Enforcing reboot"),
      ("12:14", "Clean 239/5 CIS scan + Slurm Jobs 33 & 34 OK"),
      ("12:35", "Change freeze · 16/16 closed · 12:39 reboot #3"),
    ).map(((t, desc)) => [
      #text(font: "IBM Plex Mono", size: 7.2pt, weight: "bold", fill: teal)[#t UTC] \
      #text(size: 6.7pt, fill: slate)[#desc]
    ]))
  )
]

#v(2pt)
*Summary:* Starting with a read-only sweep across all five nodes caught three silent faults (Loki, Prometheus, WLM `munge`) ahead of their tickets and exposed the shared duration-syntax pattern early. Backing up every modified file in `/root/ciuk-backup/`, coordinating node claims in Git (`PLAN.md` / `FINDINGS.md`), and testing clean-boot persistence across three simultaneous 5-node reboots with *zero* re-apply caught the `cloud-init` CIS drift and let us pre-relabel `/opt/alertmanager` for zero-downtime SELinux Enforcing.

#v(4pt)
#block(
  width: 100%,
  fill: rgb("#EFF6FF"),
  stroke: (left: 3pt + rgb("#2563EB"), rest: 0.5pt + rgb("#BFDBFE")),
  radius: 3pt,
  inset: (x: 8pt, y: 5pt),
)[
  #text(weight: "bold", size: 7.8pt, fill: rgb("#1E3A8A"))[AI Assistance Acknowledgement:]
  #text(size: 7.7pt, fill: rgb("#1E293B"))[
    AI tools (Claude and Gemini) were used during this challenge for cluster diagnostics, drafting hardening and verification scripts, documentation, and preparing this summary report. All configuration changes were reviewed and verified by the team against live cluster state and simultaneous full-cluster reboots.
  ]
]
