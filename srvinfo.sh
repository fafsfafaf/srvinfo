#!/usr/bin/env bash
# srvinfo — neofetch for servers. One-page snapshot: hardware, network, ASN,
# open ports, last upgrade, disk health, in JSON or pretty output.
#
#   curl -fsSL https://raw.githubusercontent.com/fafsfafaf/srvinfo/master/srvinfo.sh | bash
#   bash srvinfo.sh --json
#
set -u
VERSION="1.0.0"
JSON=0
[ "${1:-}" = "--json" ] && JSON=1

if [ -t 1 ] && [ "$JSON" -eq 0 ]; then
    B=$'\033[1m'; D=$'\033[2m'; R=$'\033[0m'
    G=$'\033[32m'; Y=$'\033[33m'; C=$'\033[36m'; M=$'\033[35m'
else B=""; D=""; R=""; G=""; Y=""; C=""; M=""; fi

has() { command -v "$1" >/dev/null 2>&1; }
hb() { awk -v b="$1" 'BEGIN{s="B KB MB GB TB"; split(s,a," "); i=1; while(b>=1024&&i<5){b/=1024;i++} printf "%.1f %s", b, a[i]}'; }

# ----- collect -----
HOST=$(hostname 2>/dev/null)
OS=$(. /etc/os-release 2>/dev/null && echo "$PRETTY_NAME" || uname -s)
KERNEL=$(uname -r)
ARCH=$(uname -m)
UPTIME=$(uptime -p 2>/dev/null | sed 's/up //')
LOAD=$(awk '{printf "%s, %s, %s", $1, $2, $3}' /proc/loadavg)
USERS=$(who 2>/dev/null | wc -l)

CPU=$(awk -F: '/model name/{print $2; exit}' /proc/cpuinfo | sed 's/^ *//')
CORES=$(nproc 2>/dev/null)
MEM_T=$(awk '/MemTotal/{print $2*1024}' /proc/meminfo)
MEM_A=$(awk '/MemAvailable/{print $2*1024}' /proc/meminfo)
MEM_PCT=$(awk -v u="$((MEM_T - MEM_A))" -v t="$MEM_T" 'BEGIN{printf "%.0f", (u/t)*100}')
DISK=$(df -B1 / 2>/dev/null | awk 'NR==2{printf "%s %s", $3, $2}')
DISK_U=$(echo "$DISK" | awk '{print $1}')
DISK_T=$(echo "$DISK" | awk '{print $2}')
DISK_PCT=$(awk -v u="$DISK_U" -v t="$DISK_T" 'BEGIN{ if(t>0) printf "%.0f", (u/t)*100; else print 0 }')

PUBIP=$(curl -fsS --max-time 3 https://api.ipify.org 2>/dev/null)
GEO=$(curl -fsS --max-time 3 "https://ipinfo.io/${PUBIP}/json" 2>/dev/null || echo "{}")
ASN=$(echo "$GEO" | grep -oE '"org":"[^"]*"' | sed 's/"org":"//; s/"//g')
CITY=$(echo "$GEO" | grep -oE '"city":"[^"]*"' | sed 's/"city":"//; s/"//g')
COUNTRY=$(echo "$GEO" | grep -oE '"country":"[^"]*"' | sed 's/"country":"//; s/"//g')

VIRT=$(systemd-detect-virt 2>/dev/null || echo none)
[ -f /.dockerenv ] && VIRT="docker"

# open listening ports
PORTS=""
if has ss; then
    PORTS=$(ss -tlnH 2>/dev/null | awk '{print $4}' | sed 's/.*://' | sort -un | head -10 | paste -sd, -)
elif has netstat; then
    PORTS=$(netstat -tlnp 2>/dev/null | awk 'NR>2{print $4}' | sed 's/.*://' | sort -un | head -10 | paste -sd, -)
fi

# last apt/dnf upgrade
LAST_UPDATE=""
if [ -f /var/log/apt/history.log ]; then
    LAST_UPDATE=$(zgrep -h 'Start-Date' /var/log/apt/history.log* 2>/dev/null | tail -1 | sed 's/Start-Date: //')
elif [ -d /var/log ] && has rpm; then
    LAST_UPDATE=$(rpm -qa --last 2>/dev/null | head -1 | awk '{print $2, $3, $4, $5, $6}')
fi

# count running services / containers
SERVICES=$(systemctl list-units --type=service --state=running --no-pager --no-legend 2>/dev/null | wc -l)
CONTAINERS=0
has docker && CONTAINERS=$(docker ps -q 2>/dev/null | wc -l)

# ----- output -----
if [ "$JSON" -eq 1 ]; then
    cat <<JSON
{
  "version": "$VERSION",
  "host": "$HOST",
  "os": "$OS",
  "kernel": "$KERNEL",
  "arch": "$ARCH",
  "uptime": "$UPTIME",
  "load": "$LOAD",
  "users_logged_in": $USERS,
  "cpu_model": "$CPU",
  "cpu_cores": $CORES,
  "memory_total_bytes": $MEM_T,
  "memory_used_pct": $MEM_PCT,
  "disk_total_bytes": ${DISK_T:-0},
  "disk_used_pct": $DISK_PCT,
  "public_ip": "$PUBIP",
  "asn_org": "$ASN",
  "location": "$CITY, $COUNTRY",
  "virtualization": "$VIRT",
  "listening_ports": "$PORTS",
  "last_update": "$LAST_UPDATE",
  "running_services": $SERVICES,
  "docker_containers": $CONTAINERS
}
JSON
    exit 0
fi

printf '\n%s ╭───────────────────────────────────────────────────────────╮%s\n' "$M" "$R"
printf '%s │%s  %ssrvinfo%s · %s · %s%s%s\n' "$M" "$R" "$B" "$R" "$HOST" "$D" "$OS" "$R"
printf '%s ╰───────────────────────────────────────────────────────────╯%s\n\n' "$M" "$R"

row() { printf '  %s%-14s%s %s\n' "$B" "$1" "$R" "$2"; }
row "OS"        "$OS · $KERNEL ($ARCH)"
row "Uptime"    "$UPTIME · load $LOAD"
row "Users"     "$USERS logged in"
row "CPU"       "$CPU ($CORES cores)"
row "Memory"    "$(hb "$((MEM_T - MEM_A))") / $(hb "$MEM_T") (${C}${MEM_PCT}%${R})"
row "Disk /"    "$(hb "$DISK_U") / $(hb "$DISK_T") (${C}${DISK_PCT}%${R})"
row "Network"   "${G}${PUBIP:-?}${R} · ${ASN:-?}"
row "Location"  "${CITY:-?}, ${COUNTRY:-?}"
row "Virt"      "$VIRT"
row "Services"  "${SERVICES} running"
[ "$CONTAINERS" -gt 0 ] && row "Docker"   "$CONTAINERS containers running"
row "Listening" "${PORTS:-none}"
[ -n "$LAST_UPDATE" ] && row "Last upgrade" "$LAST_UPDATE"
echo
