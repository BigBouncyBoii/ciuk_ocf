#!/bin/bash
# Usage: ssh -F ssh_config <alias> "bash -s" < verify.sh   (on Windows use the Windows OpenSSH ssh.exe so the agent key works)
# Read-only post-reboot verification. Changes nothing.
echo "===== $(hostname) | $(uptime -p) | selinux=$(getenforce)"
echo "failed: $(systemctl --failed --no-legend --no-pager | awk '{print $2}' | tr '\n' ' ')"
for s in slurmctld slurmd munge nfs-server prometheus alertmanager loki grafana-server node_exporter promtail chronyd firewalld; do
  en=$(systemctl is-enabled $s 2>/dev/null)
  [ -n "$en" ] && [ "$en" != "not-found" ] && printf '  %-14s %-9s %-8s restarts=%s\n' $s "$(systemctl is-active $s)" "$en" "$(systemctl show -p NRestarts --value $s)"
done
echo "home_shared: $(findmnt -n -o SOURCE,OPTIONS /home/shared 2>/dev/null | cut -c1-60 || echo NOT-MOUNTED)"
grep home_shared /etc/fstab
echo "time: $(timedatectl show -p NTPSynchronized --value)  munge: $(sudo stat -c %a /etc/munge/munge.key)"
