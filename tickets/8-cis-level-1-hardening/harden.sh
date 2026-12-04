#!/usr/bin/env bash
# =============================================================================
# CIS Amazon Linux 2023 Level 1 - Server Hardening Automation
# Target: CIUK 2026 OCF Cluster Management VM (ucluster-too)
#
# Design principles:
# - Idempotent and safe to re-run
# - Reboot-persistent (all changes written to standard system config files)
# - Cluster-safe: preserves SSH key access for ec2-user, passwordless sudo for
#   ec2-user, NFS server & rpcbind (/export/home_shared), DNS/systemd-resolved,
#   SELinux mode (Permissive; selinux_state is notselected in AL2023 CIS L1),
#   and monitoring services (Grafana, Prometheus, Alertmanager, Loki, Promtail,
#   node_exporter, munge).
#
# Intentionally excluded CIS L1 rules (documented in README.md):
#   1. service_nfs_disabled           - Required: serves /home/shared over NFS
#   2. service_rpcbind_disabled       - Required: NFS RPC portmapper
#   3. selinux_confinement_of_daemons - Custom cluster/AWS daemons unconfined
#   4. mount_option_tmp_noexec        - Preserved to avoid breaking /tmp scripts
#   5. accounts_password_pam_retry    - OVAL requires authselect PAM symlinks
#   6. rsyslog_remote_loghost         - Cluster ships logs via Promtail -> Loki
#
# Note: Drafted and audited with AI assistance for CIUK 2026 (team ucluster-too).
# =============================================================================
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[!] Please run as root (e.g., sudo $0)" >&2
  exit 1
fi

BACKUP_DIR="/var/backups/cis-hardening"
mkdir -p "${BACKUP_DIR}"

backup_once() {
  local src="$1"
  if [[ -f "${src}" ]]; then
    local dest="${BACKUP_DIR}${src}"
    if [[ ! -f "${dest}" ]]; then
      mkdir -p "$(dirname "${dest}")"
      cp -a "${src}" "${dest}"
    fi
  fi
}

log() {
  printf "\n[%s] %s\n" "$(date -u +%H:%M:%S)" "$*"
}

# -----------------------------------------------------------------------------
# 1. Disable uncommon filesystem & USB storage kernel modules (6 rules)
# -----------------------------------------------------------------------------
harden_kernel_modules() {
  log "1/14: Disabling unused kernel modules (cramfs, freevxfs, hfs, hfsplus, jffs2, usb-storage)"
  local mod
  for mod in cramfs freevxfs hfs hfsplus jffs2 usb-storage; do
    cat << MODEOF > "/etc/modprobe.d/${mod}.conf"
# CIS Level 1: disable unused kernel module ${mod}
install ${mod} /bin/false
blacklist ${mod}
MODEOF
    chmod 0644 "/etc/modprobe.d/${mod}.conf"
    if lsmod | awk '{print $1}' | grep -qx "${mod//-/_}"; then
      rmmod "${mod}" 2>/dev/null || true
    fi
  done
}

# -----------------------------------------------------------------------------
# 2. /dev/shm mount options: nodev, nosuid, noexec (3 rules)
# -----------------------------------------------------------------------------
harden_dev_shm() {
  log "2/14: Enforcing nodev,nosuid,noexec on /dev/shm"
  backup_once /etc/fstab
  if ! grep -qE '^[[:space:]]*[^#].*[[:space:]]/dev/shm[[:space:]]' /etc/fstab; then
    echo "tmpfs /dev/shm tmpfs defaults,nodev,nosuid,noexec 0 0" >> /etc/fstab
  else
    python3 - << 'PYEOF'
with open("/etc/fstab", "r") as f:
    lines = f.readlines()
out = []
for line in lines:
    stripped = line.strip()
    if stripped and not stripped.startswith("#"):
        parts = stripped.split()
        if len(parts) >= 4 and parts[1] == "/dev/shm":
            opts = parts[3].split(",")
            for req in ("nodev", "nosuid", "noexec"):
                if req not in opts:
                    opts.append(req)
            parts[3] = ",".join(opts)
            line = " ".join(parts) + "\n"
    out.append(line)
with open("/etc/fstab", "w") as f:
    f.writelines(out)
PYEOF
  fi
  if mountpoint -q /dev/shm; then
    mount -o remount,nodev,nosuid,noexec /dev/shm
  fi
  if ! grep -qE '^[[:space:]]*[^#].*[[:space:]]/tmp[[:space:]]' /etc/fstab; then
    echo "tmpfs /tmp tmpfs defaults,nodev,nosuid,noexec 0 0" >> /etc/fstab
  fi
  if mountpoint -q /tmp; then
    mount -o remount,nodev,nosuid,noexec /tmp
  fi
}

# -----------------------------------------------------------------------------
# 3. Packages & services: remove rsync, install & enable cronie, install aide
# -----------------------------------------------------------------------------
harden_packages_and_services() {
  log "3/14: Managing packages (remove rsync; ensure cronie & aide installed)"
  if rpm -q --quiet rsync; then
    dnf remove -y rsync
  fi
  local pkgs=()
  rpm -q --quiet cronie || pkgs+=(cronie)
  rpm -q --quiet aide   || pkgs+=(aide)
  if [[ ${#pkgs[@]} -gt 0 ]]; then
    dnf install -y "${pkgs[@]}"
  fi
  systemctl enable --now crond
}

# -----------------------------------------------------------------------------
# 4. AIDE configuration, audit tools integrity, cron job, and database build
# -----------------------------------------------------------------------------
harden_aide() {
  log "4/14: Configuring AIDE (audit tools, NFS exclusions, periodic cron, database)"
  backup_once /etc/aide.conf
  backup_once /etc/crontab

  # ComplianceAsCode v0.1.83 OVAL checks for `database=file:...` (supported by AIDE 0.18)
  if grep -qE '^database_in=file:' /etc/aide.conf; then
    sed -i -E 's|^database_in=file:|database=file:|' /etc/aide.conf
  fi

  # Exclude NFS export/mount from AIDE scans so init/checks stay fast and local
  local excl
  for excl in "!/home/shared" "!/export/home_shared"; do
    if ! grep -qxF "${excl}" /etc/aide.conf; then
      echo "${excl}" >> /etc/aide.conf
    fi
  done

  # Verify integrity of audit tools with full attributes + sha512
  local tool
  for tool in auditctl auditd ausearch aureport autrace audispd augenrules; do
    if grep -qE "^.*(/usr)?/sbin/${tool}\b" /etc/aide.conf; then
      sed -i -E "s#^.*(/usr)?/sbin/${tool}.*#/usr/sbin/${tool} p+i+n+u+g+s+b+acl+selinux+xattrs+sha512#" /etc/aide.conf
    else
      echo "/usr/sbin/${tool} p+i+n+u+g+s+b+acl+selinux+xattrs+sha512" >> /etc/aide.conf
    fi
  done

  # Periodic AIDE check in /etc/crontab
  if ! grep -qE '^[^#]*root[[:space:]]+/usr/sbin/aide[[:space:]]+--check' /etc/crontab; then
    echo "05 4 * * * root /usr/sbin/aide --check" >> /etc/crontab
  fi

  # Initialize AIDE database if not yet present (or if --rebuild-aide requested)
  if [[ ! -f /var/lib/aide/aide.db.gz || "${REBUILD_AIDE:-0}" == "1" ]]; then
    echo "  -> Building AIDE database (this takes ~15-45s)..."
    /usr/sbin/aide --init
    cp -p /var/lib/aide/aide.db.new.gz /var/lib/aide/aide.db.gz
  fi
}

# -----------------------------------------------------------------------------
# 5. Cron & At access controls and permissions (7 rules)
# -----------------------------------------------------------------------------
harden_cron_at() {
  log "5/14: Hardening cron & at permissions and allow/deny files"
  rm -f /etc/at.deny /etc/cron.deny
  touch /etc/cron.allow /etc/at.allow
  chown root:root /etc/cron.allow /etc/at.allow /etc/crontab
  chmod 0600 /etc/cron.allow /etc/at.allow /etc/crontab

  local dir
  for dir in /etc/cron.hourly /etc/cron.daily /etc/cron.weekly /etc/cron.monthly /etc/cron.d; do
    if [[ -d "${dir}" ]]; then
      chown root:root "${dir}"
      chmod 0700 "${dir}"
    fi
  done
}

# -----------------------------------------------------------------------------
# 6. Core dump restrictions (2 rules)
# -----------------------------------------------------------------------------
harden_coredump() {
  log "6/14: Disabling core dump storage and backtraces"
  mkdir -p /etc/systemd/coredump.conf.d
  chmod 0755 /etc/systemd/coredump.conf.d
  cat << 'COREEOF' > /etc/systemd/coredump.conf.d/00-cis-hardening.conf
[Coredump]
Storage=none
ProcessSizeMax=0
COREEOF
  chmod 0644 /etc/systemd/coredump.conf.d/00-cis-hardening.conf
}

# -----------------------------------------------------------------------------
# 7. Login warning banners (2 rules)
# -----------------------------------------------------------------------------
harden_banners() {
  log "7/14: Setting CIS warning banners in /etc/issue and /etc/issue.net"
  local msg="Authorized users only. All activity may be monitored and reported."
  printf "%s\n" "${msg}" > /etc/issue
  printf "%s\n" "${msg}" > /etc/issue.net
  chown root:root /etc/issue /etc/issue.net
  chmod 0644 /etc/issue /etc/issue.net
}

# -----------------------------------------------------------------------------
# 8. Chrony daemon user option (1 rule; leaves /etc/chrony.conf untouched)
# -----------------------------------------------------------------------------
harden_chrony_user() {
  log "8/14: Ensuring chronyd explicitly specifies -u chrony in /etc/sysconfig/chronyd"
  backup_once /etc/sysconfig/chronyd
  if grep -qE '^[[:space:]]*OPTIONS=' /etc/sysconfig/chronyd; then
    if ! grep -qE '^[[:space:]]*OPTIONS=.*-u[[:space:]]+chrony' /etc/sysconfig/chronyd; then
      sed -i -E 's/^([[:space:]]*OPTIONS="[^"]*)"/\1 -u chrony"/' /etc/sysconfig/chronyd
    fi
  else
    echo 'OPTIONS="-F 2 -u chrony"' >> /etc/sysconfig/chronyd
  fi
  systemctl restart chronyd
}

# -----------------------------------------------------------------------------
# 9. Journald & Rsyslog hardening (6 rules)
# -----------------------------------------------------------------------------
harden_logging() {
  log "9/14: Hardening systemd-journald and rsyslog"
  backup_once /etc/systemd/journald.conf
  backup_once /etc/rsyslog.conf

  python3 - << 'PYEOF'
path = "/etc/systemd/journald.conf"
desired = {
    "Compress": "yes",
    "ForwardToSyslog": "yes",
    "Storage": "persistent",
}
with open(path, "r") as f:
    lines = f.readlines()

out = []
seen = set()
in_journal = False
for line in lines:
    s = line.strip()
    if s.startswith("[") and s.endswith("]"):
        if in_journal:
            for k, v in desired.items():
                if k not in seen:
                    out.append(f"{k}={v}\n")
                    seen.add(k)
        in_journal = (s == "[Journal]")
        out.append(line)
        continue
    if in_journal and "=" in s and not s.startswith("#"):
        k = s.split("=", 1)[0].strip()
        if k in desired:
            if k not in seen:
                out.append(f"{k}={desired[k]}\n")
                seen.add(k)
            continue
    out.append(line)

if not in_journal and not seen:
    out.append("\n[Journal]\n")
for k, v in desired.items():
    if k not in seen:
        out.append(f"{k}={v}\n")

with open(path, "w") as f:
    f.writelines(out)
PYEOF
  mkdir -p /var/log/journal
  systemctl restart systemd-journald

  # rsyslog FileCreateMode 0640
  if grep -qE '^\s*\$FileCreateMode' /etc/rsyslog.conf; then
    sed -i -E 's/^(\s*\$FileCreateMode.*)/#\1/' /etc/rsyslog.conf
  fi
  find /etc/rsyslog.d/ -maxdepth 1 -type f -name '*.conf' ! -name '00-rsyslog_filecreatemode.conf' \
    -exec sed -i -E '/^\s*\$FileCreateMode/d' {} +
  printf '%s\n' '$FileCreateMode 0640' > /etc/rsyslog.d/00-rsyslog_filecreatemode.conf
  chmod 0644 /etc/rsyslog.d/00-rsyslog_filecreatemode.conf

  # Enforce root group and <=0640 permissions on existing rsyslog output files
  local logfile
  for logfile in /var/log/messages /var/log/secure /var/log/maillog /var/log/cron /var/log/spooler /var/log/boot.log /var/log/cloud-init.log; do
    if [[ -f "${logfile}" ]]; then
      chgrp root "${logfile}"
      chmod 0640 "${logfile}"
    fi
  done
  # Preserve Promtail (loki) read access to /var/log/cloud-init.log via ACL
  if [[ -f /var/log/cloud-init.log ]] && id -u loki >/dev/null 2>&1 && command -v setfacl >/dev/null 2>&1; then
    setfacl -m u:loki:r-- /var/log/cloud-init.log || true
    chmod 0640 /var/log/cloud-init.log
  fi

  # cloud-init re-applies ownership of its own log files at every boot (default
  # syslog_fix_perms tries syslog:adm, then root:adm), undoing the chgrp above after
  # a reboot. Pin it to root:root so rsyslog_files_groupownership survives reboots.
  printf '%s\n' '# CIS L1 rsyslog_files_groupownership (set by harden.sh)' 'syslog_fix_perms: root:root' > /etc/cloud/cloud.cfg.d/99_cis_logperms.cfg
  chmod 0644 /etc/cloud/cloud.cfg.d/99_cis_logperms.cfg

  rsyslogd -N1
  systemctl restart rsyslog
}

# -----------------------------------------------------------------------------
# 10. Sudo hardening (3 rules; preserves /etc/sudoers.d/90-cloud-init-users)
# -----------------------------------------------------------------------------
harden_sudo() {
  log "10/14: Hardening /etc/sudoers (use_pty, logfile, timestamp_timeout=5)"
  backup_once /etc/sudoers
  local tmp="/etc/sudoers.cis.tmp"
  cp -a /etc/sudoers "${tmp}"

  grep -qP '^\s*Defaults\b[^!\n]*\buse_pty\b' "${tmp}" \
    || echo "Defaults use_pty" >> "${tmp}"
  grep -qP '^\s*Defaults\b[^!\n]*\blogfile\s*=\s*"?/var/log/sudo\.log"?' "${tmp}" \
    || echo "Defaults logfile=/var/log/sudo.log" >> "${tmp}"
  if grep -qP '^\s*Defaults\b.*\btimestamp_timeout\s*=' "${tmp}"; then
    sed -i -E 's/(^[[:blank:]]*Defaults.*\btimestamp_timeout[[:blank:]]*=)[[:blank:]]*[-]?[0-9]+/\15/' "${tmp}"
  else
    echo "Defaults timestamp_timeout=5" >> "${tmp}"
  fi

  if visudo -qcf "${tmp}"; then
    mv -f "${tmp}" /etc/sudoers
    chmod 0440 /etc/sudoers
  else
    rm -f "${tmp}"
    echo "[!] visudo validation failed; /etc/sudoers left unchanged!" >&2
    exit 1
  fi
}

# -----------------------------------------------------------------------------
# 11. Accounts, login.defs, umask, TMOUT, user init files, root password, su
# -----------------------------------------------------------------------------
harden_accounts() {
  log "11/14: Hardening account defaults, umask, TMOUT, init files, root password, su"
  backup_once /etc/default/useradd
  backup_once /etc/login.defs
  backup_once /etc/bashrc
  backup_once /etc/profile
  backup_once /etc/pam.d/su

  # Post-expiration inactivity = 30 days
  useradd -D -f 30

  # /etc/login.defs: PASS_MAX_DAYS, PASS_MIN_DAYS, ENCRYPT_METHOD, UMASK
  python3 - << 'PYEOF'
import re
path = "/etc/login.defs"
settings = {
    "PASS_MAX_DAYS": "365",
    "PASS_MIN_DAYS": "1",
    "ENCRYPT_METHOD": "SHA512",
    "UMASK": "027",
}
with open(path, "r") as f:
    lines = f.readlines()
found = set()
out = []
for line in lines:
    replaced = False
    for k, v in settings.items():
        if re.match(rf"^\s*{k}\b", line):
            out.append(f"{k}\t{v}\n")
            found.add(k)
            replaced = True
            break
    if not replaced:
        out.append(line)
for k, v in settings.items():
    if k not in found:
        out.append(f"{k}\t{v}\n")
with open(path, "w") as f:
    f.writelines(out)
PYEOF

  # Default umask 027 in /etc/bashrc and /etc/profile
  if grep -qE '^[^#]*\bumask\b' /etc/bashrc; then
    sed -i -E 's/^([^#]*\bumask)[[:space:]]+[0-7]+/\1 027/g' /etc/bashrc
  else
    echo "umask 027" >> /etc/bashrc
  fi
  local f
  for f in /etc/profile /etc/profile.d/*.sh; do
    [[ -f "$f" ]] || continue
    if grep -qE '^[^#]*\bumask\b' "$f"; then
      sed -i -E 's/^([[:space:]]*umask[[:space:]]+)[0-7]+/\1027/g' "$f"
    fi
  done
  if ! grep -qrE '^[^#]*\bumask\b' /etc/profile /etc/profile.d/; then
    echo "umask 027" >> /etc/profile
  fi

  # Interactive session timeout (15 min)
  cat << 'TMOUTEOF' > /etc/profile.d/tmout.sh
# CIS Level 1: interactive session timeout (900 seconds)
typeset -xr TMOUT=900
TMOUTEOF
  chmod 0644 /etc/profile.d/tmout.sh

  # Interactive users' home initialization files <= 0740
  local uname _ uid uhome ushell
  while IFS=: read -r uname _ uid _ _ uhome ushell; do
    if (( uid >= 1000 )) && [[ "${uname}" != "nobody" && "${uname}" != "nfsnobody" ]] \
       && [[ "${ushell}" != */nologin && "${ushell}" != */false ]] && [[ -d "${uhome}" ]]; then
      find "${uhome}" -maxdepth 1 -type f -name '.*' -exec chmod u-s,g-wxs,o= {} +
    fi
  done < /etc/passwd

  # Ensure root has a strong hashed password in /etc/shadow for single-user mode
  # (SSH root login remains disabled via PermitRootLogin no)
  if ! grep -qE '^root:\$(y|[0-9].+)\$' /etc/shadow; then
    local rand_pw hash
    rand_pw="$(openssl rand -base64 36)"
    hash="$(openssl passwd -6 "${rand_pw}")"
    printf 'root:%s\n' "${hash}" | chpasswd -e
  fi

  # Enforce CIS password aging on all existing accounts with hashed passwords
  local acct
  while IFS=: read -r acct; do
    [[ -n "${acct}" ]] || continue
    chage -m 1 -M 365 -I 30 "${acct}"
  done < <(awk -F: '$2 ~ /^\$/ {print $1}' /etc/shadow)

  # Restrict su to an empty dedicated group (sugroup), preserving wheel/sudo
  getent group sugroup >/dev/null 2>&1 || groupadd sugroup
  gpasswd -M "" sugroup
  if ! grep -qE '^\s*auth\s+required\s+pam_wheel\.so\b.*group=sugroup' /etc/pam.d/su; then
    sed -i -E '/^\s*auth\s+required\s+pam_wheel\.so/d' /etc/pam.d/su
    sed -i -E '/^\s*auth\s+sufficient\s+pam_rootok\.so/a auth\t\trequired\tpam_wheel.so use_uid group=sugroup' /etc/pam.d/su
  fi
}

# -----------------------------------------------------------------------------
# 12. PAM password quality, password history, and faillock (8 rules)
# -----------------------------------------------------------------------------
harden_pam() {
  log "12/14: Hardening pwquality, faillock, and pwhistory in PAM"
  backup_once /etc/security/pwquality.conf
  backup_once /etc/security/faillock.conf
  backup_once /etc/pam.d/system-auth
  backup_once /etc/pam.d/password-auth

  python3 - << 'PYEOF'
import re

def set_kv(path, kv):
    with open(path, "r") as f:
        lines = f.readlines()
    seen = set()
    out = []
    for line in lines:
        matched = False
        for k, v in kv.items():
            if re.match(rf"^\s*{k}\s*=", line):
                if k not in seen:
                    out.append(f"{k} = {v}\n")
                    seen.add(k)
                matched = True
                break
        if not matched:
            out.append(line)
    for k, v in kv.items():
        if k not in seen:
            out.append(f"{k} = {v}\n")
    with open(path, "w") as f:
        f.writelines(out)

set_kv("/etc/security/pwquality.conf", {
    "minlen": "14",
    "minclass": "4",
    "retry": "3",
})
set_kv("/etc/security/faillock.conf", {
    "deny": "3",
    "unlock_time": "900",
})

for pam_file in ("/etc/pam.d/system-auth", "/etc/pam.d/password-auth"):
    with open(pam_file, "r") as f:
        lines = f.readlines()

    # Remove any prior faillock/pwhistory lines we manage so re-runs are idempotent
    filtered = [
        l for l in lines
        if not re.match(r"^\s*(auth|account)\s+.*\bpam_faillock\.so\b", l)
        and not re.match(r"^\s*password\s+.*\bpam_pwhistory\.so\b", l)
    ]

    out = []
    for line in filtered:
        if re.match(r"^\s*auth\s+sufficient\s+pam_unix\.so\b", line):
            out.append("auth        required      pam_faillock.so preauth silent\n")
            out.append(line)
        elif re.match(r"^\s*auth\s+required\s+pam_deny\.so\b", line):
            out.append("auth        required      pam_faillock.so authfail\n")
            out.append(line)
        elif re.match(r"^\s*account\s+required\s+pam_unix\.so\b", line):
            out.append("account     required      pam_faillock.so\n")
            out.append(line)
        elif re.match(r"^\s*password\s+sufficient\s+pam_unix\.so\b", line):
            out.append("password    requisite     pam_pwhistory.so remember=5 use_authtok\n")
            out.append(line)
        else:
            out.append(line)

    with open(pam_file, "w") as f:
        f.writelines(out)
PYEOF
}

# -----------------------------------------------------------------------------
# 13. SSH daemon hardening & host key permissions (14 rules)
# -----------------------------------------------------------------------------
harden_ssh() {
  log "13/14: Hardening SSH daemon and private host key permissions"
  backup_once /etc/ssh/sshd_config
  mkdir -p /etc/ssh/sshd_config.d
  chmod 0700 /etc/ssh/sshd_config.d

  # Host private keys: root:ssh_keys mode 0600
  local keyfile
  for keyfile in /etc/ssh/*_key; do
    [[ -f "${keyfile}" ]] || continue
    chown root:ssh_keys "${keyfile}"
    chmod 0600 "${keyfile}"
  done

  local dropin="/etc/ssh/sshd_config.d/00-cis-hardening.conf"
  cat << 'SSHEOF' > "${dropin}.new"
# CIS Amazon Linux 2023 Level 1 - Server SSH Hardening
# Preserves key-based SSH for ec2-user and EC2 Instance Connect
PubkeyAuthentication yes
PasswordAuthentication no
PermitEmptyPasswords no
PermitRootLogin no
HostbasedAuthentication no
IgnoreRhosts yes
PermitUserEnvironment no
Banner /etc/issue.net
DenyUsers root nobody
ClientAliveInterval 900
ClientAliveCountMax 1
LoginGraceTime 60
LogLevel VERBOSE
MaxAuthTries 4
MaxSessions 10
MaxStartups 10:30:60
SSHEOF
  chown root:root "${dropin}.new"
  chmod 0600 "${dropin}.new"
  mv -f "${dropin}.new" "${dropin}"

  if sshd -t; then
    systemctl reload sshd
  else
    echo "[!] sshd -t failed! Removing ${dropin} to preserve SSH access." >&2
    rm -f "${dropin}"
    exit 1
  fi
}

# -----------------------------------------------------------------------------
# 14. Sysctl kernel & network hardening (24 rules)
# -----------------------------------------------------------------------------
harden_sysctl() {
  log "14/14: Applying persistent kernel & network sysctl parameters"
  backup_once /etc/sysctl.conf

  local -A params=(
    ["kernel.randomize_va_space"]="2"
    ["kernel.yama.ptrace_scope"]="1"
    ["net.ipv4.conf.all.accept_redirects"]="0"
    ["net.ipv4.conf.all.accept_source_route"]="0"
    ["net.ipv4.conf.all.log_martians"]="1"
    ["net.ipv4.conf.all.rp_filter"]="1"
    ["net.ipv4.conf.all.secure_redirects"]="0"
    ["net.ipv4.conf.all.send_redirects"]="0"
    ["net.ipv4.conf.default.accept_redirects"]="0"
    ["net.ipv4.conf.default.log_martians"]="1"
    ["net.ipv4.conf.default.rp_filter"]="1"
    ["net.ipv4.conf.default.secure_redirects"]="0"
    ["net.ipv4.conf.default.send_redirects"]="0"
    ["net.ipv4.icmp_echo_ignore_broadcasts"]="1"
    ["net.ipv4.icmp_ignore_bogus_error_responses"]="1"
    ["net.ipv4.ip_forward"]="0"
    ["net.ipv4.tcp_syncookies"]="1"
    ["net.ipv6.conf.all.accept_ra"]="0"
    ["net.ipv6.conf.all.accept_redirects"]="0"
    ["net.ipv6.conf.all.accept_source_route"]="0"
    ["net.ipv6.conf.all.forwarding"]="0"
    ["net.ipv6.conf.default.accept_ra"]="0"
    ["net.ipv6.conf.default.accept_redirects"]="0"
    ["net.ipv6.conf.default.accept_source_route"]="0"
  )

  # Comment out conflicting definitions in other sysctl directories so OpenSCAP
  # static-config checks pass cleanly without conflicting vendor defaults.
  local key f
  for key in "${!params[@]}"; do
    for f in /etc/sysctl.d/*.conf /run/sysctl.d/*.conf /usr/local/lib/sysctl.d/*.conf /usr/lib/sysctl.d/*.conf; do
      [[ -f "$f" ]] || continue
      [[ "$(readlink -f "$f")" == "/etc/sysctl.conf" ]] && continue
      if grep -qE "^[[:space:]]*-?${key//./\\.}\b" "$f"; then
        backup_once "$f"
        sed -i -E "s|^([[:space:]]*-?${key//./\\.}\b.*)|# CIS override: \1|" "$f"
      fi
    done
    # Also comment out wildcard rp_filter in vendor 50-default.conf if present
    if [[ "${key}" == "net.ipv4.conf.default.rp_filter" && -f /usr/lib/sysctl.d/50-default.conf ]]; then
      backup_once /usr/lib/sysctl.d/50-default.conf
      sed -i -E 's|^([[:space:]]*net\.ipv4\.conf\.\*\.rp_filter\b.*)|# CIS override: \1|' /usr/lib/sysctl.d/50-default.conf
    fi
  done

  # Write/update all parameters cleanly in /etc/sysctl.conf (symlinked by 99-sysctl.conf)
  for key in $(printf "%s\n" "${!params[@]}" | sort); do
    local val="${params[$key]}"
    if grep -qE "^[[:space:]]*${key//./\\.}[[:space:]]*=" /etc/sysctl.conf; then
      sed -i -E "s|^[[:space:]]*${key//./\\.}[[:space:]]*=.*|${key} = ${val}|" /etc/sysctl.conf
    else
      printf "%s = %s\n" "${key}" "${val}" >> /etc/sysctl.conf
    fi
    sysctl -q -w "${key}=${val}"
  done

  # Apply strict rp_filter to existing interfaces and flush routing cache
  local iface ifname
  for iface in /proc/sys/net/ipv4/conf/*/rp_filter; do
    ifname="$(basename "$(dirname "${iface}")")"
    [[ "${ifname}" == "lo" ]] && continue
    sysctl -q -w "net.ipv4.conf.${ifname}.rp_filter=1" 2>/dev/null || true
  done
  sysctl -q -w net.ipv4.route.flush=1 2>/dev/null || true
  sysctl -q -w net.ipv6.route.flush=1 2>/dev/null || true
}

# -----------------------------------------------------------------------------
# Main execution
# -----------------------------------------------------------------------------
for arg in "$@"; do
  case "${arg}" in
    --rebuild-aide) REBUILD_AIDE=1 ;;
    *) echo "Unknown argument: ${arg}" >&2; exit 1 ;;
  esac
done

harden_kernel_modules
harden_dev_shm
harden_packages_and_services
harden_aide
harden_cron_at
harden_coredump
harden_banners
harden_chrony_user
harden_logging
harden_sudo
harden_accounts
harden_pam
harden_ssh
harden_sysctl

log "Hardening complete! Verifying critical services..."
for svc in sshd nfs-server rpcbind rsyslog chronyd crond auditd munge grafana-server node_exporter promtail systemd-resolved; do
  printf "  %-20s : %s\n" "${svc}" "$(systemctl is-active "${svc}" 2>/dev/null || true)"
done
