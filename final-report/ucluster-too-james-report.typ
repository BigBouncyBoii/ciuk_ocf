#set page(
  paper: "a4",
  margin: (top: 12mm, bottom: 12mm, left: 14mm, right: 14mm),
  footer: context [
    #line(length: 100%, stroke: 0.4pt + rgb("#CBD5E1"))
    #v(-4pt)
    #grid(
      columns: (1fr, auto),
      text(size: 7.2pt, fill: rgb("#64748B"))[UCLuster Too · CIUK26 Cluster Support Challenge · 4 December 2026],
      text(size: 7.2pt, font: "IBM Plex Mono", fill: rgb("#64748B"))[Page #counter(page).display("1 / 1", both: true)],
    )
  ],
)
#set text(font: "IBM Plex Sans", size: 9.2pt, fill: rgb("#1E293B"))
#set par(leading: 0.62em, spacing: 0.7em, justify: false)

#let navy = rgb("#0F172A")
#let muted = rgb("#64748B")
#let teal = rgb("#0D9488")
#let border = rgb("#CBD5E1")
#let card-bg = rgb("#F8FAFC")
#let green = rgb("#059669")

#let section-head(title) = {
  v(5pt)
  text(size: 11.2pt, weight: "bold", fill: navy)[#title]
  v(-4pt)
  line(length: 100%, stroke: 0.9pt + teal)
  v(4pt)
}

// Header Banner (James's exact title & byline)
#block(
  width: 100%,
  fill: navy,
  radius: 6pt,
  inset: (x: 14pt, y: 11pt),
)[
  #grid(
    columns: (1fr, auto),
    align: (left + horizon, right + horizon),
    [
      #text(fill: white, size: 15.5pt, weight: "bold")[UCLuster Too | CIUK26 Cluster Support Challenge]
      #v(2pt)
      #text(fill: rgb("#CBD5E1"), size: 8.8pt)[Bobby, Eric, James and Ada · 4 December 2026]
    ],
    box(
      fill: rgb("#134E4A"),
      stroke: 0.8pt + rgb("#2DD4BF"),
      radius: 4pt,
      inset: (x: 9pt, y: 5.5pt),
    )[
      #align(center)[
        #text(fill: rgb("#5EEAD4"), font: "IBM Plex Mono", size: 6.8pt, weight: "bold")[STATUS] \
        #text(fill: white, font: "IBM Plex Mono", size: 10pt, weight: "bold")[16 / 16 CLOSED]
      ]
    ],
  )
]

#v(6pt)

// Executive Summary Callout (James's exact opening paragraph)
#block(
  width: 100%,
  fill: card-bg,
  stroke: (left: 3pt + teal, rest: 0.5pt + border),
  radius: 4pt,
  inset: (x: 11pt, y: 8pt),
)[
  We closed all 16 tickets. After all five cluster nodes rebooted at 12:11 UTC, we submitted jobs 33 and 34 from the login node. They ran on the two compute nodes and wrote their output to the shared home directory. SELinux was enforcing on all five nodes. On management, 239 of 244 security checks passed.
]

#v(6pt)

// Cluster Architecture & Ticket Fault Map Diagram
#block(
  width: 100%,
  fill: white,
  stroke: 0.6pt + border,
  radius: 5pt,
  inset: (x: 8pt, y: 7pt),
)[
  #text(font: "IBM Plex Mono", size: 7.4pt, weight: "bold", fill: teal)[CLUSTER ARCHITECTURE & TICKET MAP]
  #v(3pt)
  #align(center)[
    #image("cluster-fault-map.svg", width: 100%)
  ]
]

#section-head("What we completed")

*Getting jobs running (\#2, \#3, \#11).* Slurm could not recognise the compute nodes under their default hostnames. We gave them persistent names that matched the scheduler, restricted access to the Munge key used to authenticate jobs, and made the shared home directory writable again. The post-reboot jobs tested all three fixes together.

*Restoring access and administration (\#4, \#5, \#6, \#7, \#9, \#10).* Users could reach nodes by IP but could not SSH by name from management. We restored private DNS and the local hostname entries. Ticket \#10 covered the WLM case already reported in \#5. We also replaced the default passwords on all six helpdesk accounts, removed a package exclusion so Ansible could be installed, and restored clock synchronisation.

*Restoring monitoring (\#1, \#12, \#13, \#14).* Alertmanager, Loki and Prometheus each had an invalid time setting in its own configuration. Correcting the three values restored the services. Prometheus collected fresh metrics from all six team hosts. For the missing authentication logs, we gave Promtail read access to the affected file and traced a new event all the way to Loki.

*Hardening the cluster (\#8, \#15, \#16).* We built the CIS Level 1 checklist for Amazon Linux 2023 and automated the changes on management. Failures fell from 101 to seven after the first rehearsal reboot. That reboot showed that cloud-init reset a log file’s permissions. We fixed that and restricted execution from the temporary directory. At 12:14 UTC, a fresh scan found *five failures* without rerunning the fixes. We also corrected file labels before enabling SELinux across the cluster. When \#16 reported another Alertmanager crash, we verified that it was ready with zero restarts after reboot and closed the ticket.

// Compact CIS progress bar visual
#v(2pt)
#block(
  width: 100%,
  fill: card-bg,
  stroke: 0.6pt + border,
  radius: 4pt,
  inset: (x: 10pt, y: 6pt),
)[
  #grid(
    columns: (98pt, 1fr, 118pt),
    row-gutter: 4.5pt,
    column-gutter: 8pt,
    align: (left + horizon, horizon, right + horizon),
    [#text(size: 7.8pt, weight: "bold")[CIS Baseline]],
    box(width: 100%, height: 7.5pt, fill: rgb("#FEE2E2"), radius: 3pt)[
      #box(width: 58.6%, height: 7.5pt, fill: rgb("#F59E0B"), radius: 3pt)[]
    ],
    [#text(font: "IBM Plex Mono", size: 7.4pt)[143/244 · *101 fail* (58.6%)]],

    [#text(size: 7.8pt, weight: "bold")[10:46 Reboot]],
    box(width: 100%, height: 7.5pt, fill: rgb("#FEE2E2"), radius: 3pt)[
      #box(width: 97.1%, height: 7.5pt, fill: teal, radius: 3pt)[]
    ],
    [#text(font: "IBM Plex Mono", size: 7.4pt)[237/244 · *7 fail* (97.1%)]],

    [#text(size: 7.8pt, weight: "bold", fill: green)[12:14 Clean Scan]],
    box(width: 100%, height: 7.5pt, fill: rgb("#FEE2E2"), radius: 3pt)[
      #box(width: 98.0%, height: 7.5pt, fill: green, radius: 3pt)[]
    ],
    [#text(font: "IBM Plex Mono", size: 7.4pt, weight: "bold", fill: green)[239/244 · 5 fail (98.0%)]],
  )
]

#section-head("What remains")

Five CIS checks still fail. Two recommend disabling services used for shared storage. The others concern SELinux restrictions on individual services, password retries and remote syslog. Log forwarding from the four non-management nodes and Alertmanager’s Slack notification settings remain follow-up work.

#v(5pt)
#block(
  width: 100%,
  fill: rgb("#EFF6FF"),
  stroke: (left: 3pt + rgb("#2563EB"), rest: 0.5pt + rgb("#BFDBFE")),
  radius: 4pt,
  inset: (x: 10pt, y: 6.5pt),
)[
  #text(size: 8.6pt, fill: rgb("#1E293B"))[
    We used AI tools to help diagnose faults, write and check scripts, and prepare this report.
  ]
]
