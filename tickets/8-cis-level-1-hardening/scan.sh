#!/usr/bin/env bash
# Run OpenSCAP CIS Amazon Linux 2023 Level 1 - Server evaluation and print summary.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DS_FILE="${SCRIPT_DIR}/scap-content/ssg-al2023-ds.xml"
PROFILE="xccdf_org.ssgproject.content_profile_cis_server_l1"
PREFIX="${1:-cis}"
RESULTS_XML="${SCRIPT_DIR}/${PREFIX}-results.xml"
REPORT_HTML="${SCRIPT_DIR}/${PREFIX}-report.html"

if [[ ! -f "${DS_FILE}" ]]; then
  echo "[!] SCAP datastream not found at ${DS_FILE}; run ./build_scap_content.sh first." >&2
  exit 1
fi

echo "[*] Scanning with profile ${PROFILE}..."
sudo oscap xccdf eval \
  --profile "${PROFILE}" \
  --results "${RESULTS_XML}" \
  --report "${REPORT_HTML}" \
  "${DS_FILE}" >/dev/null 2>&1 || true

sudo chown "$(id -u):$(id -g)" "${RESULTS_XML}" "${REPORT_HTML}"
chmod 0644 "${RESULTS_XML}" "${REPORT_HTML}"

python3 - "${RESULTS_XML}" << 'PYEOF'
import sys
import xml.etree.ElementTree as ET
from collections import Counter

tree = ET.parse(sys.argv[1])
root = tree.getroot()
ns = {"x": "http://checklists.nist.gov/xccdf/1.2"}

titles = {
    r.get("id"): (r.find("x:title", ns).text if r.find("x:title", ns) is not None else "")
    for r in root.findall(".//x:Rule", ns)
}
counts = Counter()
fails = []
for rr in root.findall(".//x:TestResult/x:rule-result", ns):
    rid = rr.get("idref")
    res = rr.find("x:result", ns).text
    counts[res] += 1
    if res in ("fail", "error", "unknown"):
        short = rid.replace("xccdf_org.ssgproject.content_rule_", "")
        fails.append((res, short, titles.get(rid, "")))

print(
    f"Summary: pass={counts['pass']} fail={counts['fail']} "
    f"notapplicable={counts['notapplicable']} notselected={counts['notselected']}"
)
if fails:
    print(f"\nRemaining failures ({len(fails)}):")
    for i, (res, short, title) in enumerate(sorted(fails), 1):
        print(f"  {i:2d}. [{res}] {short} :: {title}")
PYEOF

echo "[+] Results: ${RESULTS_XML}"
echo "[+] Report:  ${REPORT_HTML}"
