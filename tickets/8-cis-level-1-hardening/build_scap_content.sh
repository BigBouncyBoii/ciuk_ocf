#!/usr/bin/env bash
# Build upstream ComplianceAsCode/content SCAP datastream for Amazon Linux 2023.
# Pulls the latest (or specified) official release tag from GitHub and compiles
# ssg-al2023-ds.xml containing xccdf_org.ssgproject.content_profile_cis_server_l1.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="${SCRIPT_DIR}/scap-content"
WORK_DIR="${WORK_DIR:-/tmp/cac-build}"
RELEASE_TAG="${1:-}"

if [[ -z "${RELEASE_TAG}" ]]; then
  RELEASE_TAG="$(curl -fsSL https://api.github.com/repos/ComplianceAsCode/content/releases/latest \
    | python3 -c 'import sys, json; print(json.load(sys.stdin)["tag_name"])')"
fi

echo "[*] Target ComplianceAsCode/content release: ${RELEASE_TAG}"
echo "[*] Ensuring build dependencies are installed..."
sudo dnf install -y openscap-scanner openscap-utils cmake ninja-build git python3-pip libxml2 libxslt

mkdir -p "${WORK_DIR}" "${OUT_DIR}"
if [[ ! -d "${WORK_DIR}/venv" ]]; then
  python3 -m venv "${WORK_DIR}/venv"
  "${WORK_DIR}/venv/bin/pip" install --quiet pyyaml jinja2
fi

if [[ ! -d "${WORK_DIR}/content/.git" ]]; then
  git clone --depth 1 --branch "${RELEASE_TAG}" \
    https://github.com/ComplianceAsCode/content.git "${WORK_DIR}/content"
else
  git -C "${WORK_DIR}/content" fetch --depth 1 origin "refs/tags/${RELEASE_TAG}:refs/tags/${RELEASE_TAG}"
  git -C "${WORK_DIR}/content" checkout -f "${RELEASE_TAG}"
fi

echo "[*] Building al2023 SCAP datastream..."
(
  cd "${WORK_DIR}/content"
  export PATH="${WORK_DIR}/venv/bin:${PATH}"
  ./build_product al2023 -j "$(nproc)"
)

cp -f "${WORK_DIR}/content/build/ssg-al2023-ds.xml" "${OUT_DIR}/ssg-al2023-ds.xml"
echo "${RELEASE_TAG}" > "${OUT_DIR}/VERSION"
echo "[+] Built ${OUT_DIR}/ssg-al2023-ds.xml (${RELEASE_TAG})"
