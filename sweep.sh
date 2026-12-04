#!/bin/bash
# Read-only health sweep of one node. Usage: ssh -F ssh_config <alias> 'bash -s' < sweep.sh
echo "===== $(hostname) / hostnamectl: $(hostnamectl --static 2>/dev/null) / up $(uptime -p)"
echo "--- /etc/hostname: $(cat /etc/hostname)"
echo "--- failed units"; systemctl --failed --no-legend --no-pager
echo "--- key services"
for s in slurmctld slurmd munge slurmdbd nfs-server rpcbind prometheus alertmanager loki grafana-server grafana node_exporter chronyd sshd firewalld; do
  st=$(systemctl is-active $s 2>/dev/null); en=$(systemctl is-enabled $s 2>/dev/null)
  [ "$en" != "" ] && [ "$en" != "not-found" ] && printf '  %-15s %-10s %s\n' "$s" "$st" "$en"
done
echo "--- custom units in /etc/systemd/system"; ls /etc/systemd/system/*.service 2>/dev/null; ls -d /etc/systemd/system/*.d 2>/dev/null
echo "--- mounts (nfs/home)"; findmnt -t nfs,nfs4 --noheadings; grep -v '^#' /etc/fstab | grep -v '^$'
echo "--- exports"; cat /etc/exports 2>/dev/null; ls /etc/exports.d/ 2>/dev/null
echo "--- disk"; df -h -x tmpfs -x devtmpfs | head -20
echo "--- /etc/hosts"; grep -v '^#' /etc/hosts
echo "--- time"; timedatectl | grep -E 'synchronized|Time zone'
echo "--- slurm"; command -v sinfo >/dev/null && { sinfo -N -l 2>&1 | head; scontrol show config 2>/dev/null | grep -E 'ClusterName|SlurmctldHost|SlurmdSpoolDir|StateSaveLocation' ; }
echo "--- slurm.conf location"; ls -la /etc/slurm/ /usr/local/etc/slurm* /opt/slurm/etc 2>/dev/null | head -30
echo "--- recent errors"; journalctl -p err -b --no-pager -n 25 2>/dev/null | tail -25
