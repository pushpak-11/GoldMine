#!/usr/bin/env bash
# goldmine.sh - safe xray-based automation for one domain
# Usage:
#   ./goldmine.sh <domain>
#   ./goldmine.sh -d <domain> -p <parallel> -t <timeout_seconds> -b <base_dir>
# Examples:
#   ./goldmine.sh forgeglobal.com
#   ./goldmine.sh -d forgeglobal.com -p 2 -t 1800 -b /root
set -euo pipefail
IFS=$'\n\t'

# ---------- Defaults (change if you want) ----------
PARALLEL=1                # number of concurrent xray scans (safe default 1)
TIMEOUT=1800              # per-host timeout in seconds (30 minutes default)
BASE_DIR="/root"          # base output directory (will create BASE_DIR/<domain>/...)
XRAY_WORKDIR="/root/xray" # folder that contains xray.yaml/module.xray.yaml/plugin.xray.yaml
NUCLEI_TEMPLATES="/root/cent-nuclei-templates" # update if your templates live elsewhere
HTTPX_THREADS=30

# ---------- CLI parsing ----------
DOMAIN=""
HOSTS_FILE=""
while getopts "d:f:p:t:b:h" opt; do
  case "${opt}" in
    d) DOMAIN="${OPTARG}" ;;
    f) HOSTS_FILE="${OPTARG}" ;;
    p) PARALLEL="${OPTARG}" ;;
    t) TIMEOUT="${OPTARG}" ;;
    b) BASE_DIR="${OPTARG}" ;;
    *) echo "Usage: $0 -d domain [-f hosts_file] [-p parallel] [-t timeout] [-b base_dir]"; exit 1 ;;
  esac
done
shift $((OPTIND-1))

# Support positional domain
if [ -z "${DOMAIN}" ] && [ $# -ge 1 ]; then
  DOMAIN="$1"
fi

if [ -z "${DOMAIN}" ] && [ -z "${HOSTS_FILE}" ]; then
  echo "[!] Provide domain (positional or -d) or hosts file (-f)."
  echo "Usage: $0 -d domain [-p parallel] [-t timeout] [-b base_dir]"
  exit 1
fi

# ---------- Tool detection ----------
# Prefer wrapper xray_run_from_config, then local binary, then /usr/local/bin/xray
XRAY_CMD=""
if command -v xray_run_from_config >/dev/null 2>&1; then
  XRAY_CMD="xray_run_from_config"
elif [ -x "${XRAY_WORKDIR}/xray_linux_amd64" ]; then
  XRAY_CMD="${XRAY_WORKDIR}/xray_linux_amd64"
elif command -v xray >/dev/null 2>&1; then
  XRAY_CMD="xray"
else
  echo "[!] No xray binary found. Place xray in ${XRAY_WORKDIR} as 'xray_linux_amd64' or install to PATH."
  exit 2
fi

# Check other tools
for t in subfinder assetfinder amass httpx nuclei anew sort sed awk xargs; do
  if ! command -v "${t}" >/dev/null 2>&1 && [ "${t}" != "anew" ]; then
    echo "[!] Warning: ${t} not found in PATH. Install it for full functionality."
  fi
done
# If anew missing, fallback to simple append+sort-uniq functions
HAVE_ANEW=1
if ! command -v anew >/dev/null 2>&1; then
  HAVE_ANEW=0
  echo "[!] note: 'anew' not found — script will use fallback file appends (may produce duplicates)."
fi

# ---------- Prepare directories ----------
if [ -n "${HOSTS_FILE}" ]; then
  if [ ! -f "${HOSTS_FILE}" ]; then
    echo "[!] Hosts file not found: ${HOSTS_FILE}"
    exit 2
  fi
  PROJECT_DIR="$(dirname "$(realpath "${HOSTS_FILE}")")/goldmine_project"
  mkdir -p "${PROJECT_DIR}"
  cp "${HOSTS_FILE}" "${PROJECT_DIR}/alive.txt"
  DOMAIN="$(basename "${PROJECT_DIR}")"
else
  PROJECT_DIR="${BASE_DIR}/${DOMAIN}"
  mkdir -p "${PROJECT_DIR}"
fi

SUBS_FILE="${PROJECT_DIR}/subs.txt"
ALIVE_FILE="${PROJECT_DIR}/alive.txt"
XRAY_OUTDIR="${PROJECT_DIR}/xray"
NUC_OUTDIR="${PROJECT_DIR}/nuclei"

mkdir -p "${XRAY_OUTDIR}" "${NUC_OUTDIR}"

echo "[*] Project dir: ${PROJECT_DIR}"
echo "[*] Using xray command: ${XRAY_CMD}"
echo "[*] Parallelism: ${PARALLEL}, timeout(per-host): ${TIMEOUT}s"
echo "[*] Xray config workdir: ${XRAY_WORKDIR}"

# ---------- Helpers ----------
append_unique() {
  # usage: append_unique srcfile dstfile
  src="$1"; dst="$2"
  if [ "${HAVE_ANEW}" -eq 1 ]; then
    cat "${src}" | anew "${dst}" || true
  else
    # fallback: append then uniq
    cat "${src}" >> "${dst}" || true
    sort -u -o "${dst}" "${dst}" || true
  fi
}

safe_hostname() {
  # make filename-safe from URL
  echo "$1" | sed 's#https\?://##; s#[/:?#]#_#g; s/[^A-Za-z0-9_.-]/_/g'
}

# ---------- Subdomain enumeration (if not using hosts file) ----------
if [ -z "${HOSTS_FILE}" ]; then
  echo "[*] Enumerating subdomains for ${DOMAIN}..."
  : > "${SUBS_FILE}" || true
  # run tools but do not fail script if a tool not present
  if command -v subfinder >/dev/null 2>&1; then
    subfinder -d "${DOMAIN}" -silent | ( [ "${HAVE_ANEW}" -eq 1 ] && anew "${SUBS_FILE}" || cat >> "${SUBS_FILE}") || true
  fi
  if command -v assetfinder >/dev/null 2>&1; then
    assetfinder -subs-only "${DOMAIN}" | ( [ "${HAVE_ANEW}" -eq 1 ] && anew "${SUBS_FILE}" || cat >> "${SUBS_FILE}") || true
  fi
  if command -v amass >/dev/null 2>&1; then
    amass enum -passive -d "${DOMAIN}" | ( [ "${HAVE_ANEW}" -eq 1 ] && anew "${SUBS_FILE}" || cat >> "${SUBS_FILE}") || true
  fi
  # cleanup
  if [ -f "${SUBS_FILE}" ]; then
    sort -u "${SUBS_FILE}" -o "${SUBS_FILE}" || true
  fi
fi

# ---------- Probe alive hosts ----------
if [ ! -s "${ALIVE_FILE}" ]; then
  if [ -f "${SUBS_FILE}" ] && [ -s "${SUBS_FILE}" ]; then
    echo "[*] Probing hosts with httpx..."
    if command -v httpx >/dev/null 2>&1; then
      # prefer httpx with threads and output only the URL column
      httpx -silent -mc 200,301,302,403,401,204 -threads "${HTTPX_THREADS}" -list "${SUBS_FILE}" | awk '{print $1}' | sort -u > "${ALIVE_FILE}" || true
    else
      # fallback: treat subs file as alive
      cp "${SUBS_FILE}" "${ALIVE_FILE}" || true
      echo "[!] httpx missing: assuming all subs are alive (not ideal)."
    fi
  else
    echo "[!] No subs found; please check enumeration output: ${SUBS_FILE}"
  fi
fi

if [ ! -s "${ALIVE_FILE}" ]; then
  echo "[!] No alive hosts found at ${ALIVE_FILE}. Exiting."
  exit 0
fi

echo "[*] Found $(wc -l < "${ALIVE_FILE}") alive hosts."

# ---------- Xray scan function ----------
scan_one() {
  host="$1"
  domain="$2"
  safe="$(safe_hostname "${host}")"
  outfile="${XRAY_OUTDIR}/${safe}_$(date +%Y%m%d_%H%M%S).html"
  echo "[*] Scanning ${host} -> ${outfile}"

  # run inside XRAY_WORKDIR so configs are found
  (
    cd "${XRAY_WORKDIR}" || { echo "[!] Cannot cd to ${XRAY_WORKDIR}"; exit 1; }

    # pick the binary (if wrapper present, prefer that)
    # use exec form with timeout/nice/ionice to control resources
    if command -v xray_run_from_config >/dev/null 2>&1 && [ "${XRAY_CMD}" = "xray_run_from_config" ]; then
      timeout "${TIMEOUT}" nice -n 10 ionice -c2 -n7 xray_run_from_config webscan --basic-crawler "${host}" --plugins xss,sqldet,xxe,ssrf,cmd-injection,path-traversal --html-output "${outfile}" || echo "[!] xray failed for ${host}"
    else
      timeout "${TIMEOUT}" nice -n 10 ionice -c2 -n7 "${XRAY_CMD}" webscan --basic-crawler "${host}" --plugins xss,sqldet,xxe,ssrf,cmd-injection,path-traversal --html-output "${outfile}" || echo "[!] xray failed for ${host}"
    fi
  )
  # small sleep to avoid burst
  sleep 1
}

export -f scan_one safe_hostname
export XRAY_WORKDIR XRAY_CMD TIMEOUT

# ---------- Run Xray scans (controlled concurrency) ----------
echo "[*] Starting xray scans (parallel=${PARALLEL})..."
# Use xargs to control concurrency
cat "${ALIVE_FILE}" | sed -e '/^\s*$/d' | xargs -n1 -P"${PARALLEL}" -I{} bash -c 'scan_one "{}" "'"${DOMAIN}"'"' || true

echo "[*] Xray scans done. Reports in ${XRAY_OUTDIR}"

# ---------- Run nuclei scans (optional) ----------
if command -v nuclei >/dev/null 2>&1 && [ -d "${NUCLEI_TEMPLATES}" ]; then
  echo "[*] Running nuclei (tags: ssl,network; severity: info,unknown)..."
  cat "${ALIVE_FILE}" | nuclei -t "${NUCLEI_TEMPLATES}" -es info,unknown -etags ssl,network -o "${NUC_OUTDIR}/nuclei_$(date +%Y%m%d_%H%M%S).txt" || echo "[!] nuclei had issues"
  echo "[*] nuclei output: ${NUC_OUTDIR}"
else
  echo "[*] nuclei not run: binary or templates missing (binary: $(command -v nuclei || echo "not found"))"
fi

echo "[*] All tasks finished for ${DOMAIN}."
