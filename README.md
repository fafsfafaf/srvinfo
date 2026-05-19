# srvinfo

> **neofetch for servers** — a one-page snapshot of any Linux box: hardware, network, ASN, open ports, last upgrade, containers. Plain bash, zero deps, JSON output.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Bash](https://img.shields.io/badge/shell-bash-1f425f.svg)](#)
[![No dependencies](https://img.shields.io/badge/deps-none-brightgreen.svg)](#)
[![Stars](https://img.shields.io/github/stars/fafsfafaf/srvinfo?style=social)](https://github.com/fafsfafaf/srvinfo/stargazers)

```bash
curl -fsSL https://raw.githubusercontent.com/fafsfafaf/srvinfo/master/srvinfo.sh | bash
```

## Demo

Recorded with [asciinema](https://asciinema.org/). View it locally:

```bash
# install asciinema if needed: pip install asciinema
asciinema play demo.cast
```

Or upload to asciinema.org for an embeddable badge:

```bash
asciinema auth      # one-time, opens browser
asciinema upload demo.cast
```

## Why

`neofetch` is for desktops with anime ASCII art. `srvinfo` is for servers — it tells you what you actually want when you SSH in:

- Who owns this IP (ASN / city / country)
- What's listening on which ports
- Memory + disk pressure at a glance
- Last `apt`/`dnf` upgrade — is this thing patched?
- Docker containers running
- Virtualization (KVM / Docker / LXC / bare metal)

All in **one screen, one second, zero installs**.

## Output

```
 ╭───────────────────────────────────────────────────────────╮
 │  srvinfo · node1 · Ubuntu 24.04 LTS
 ╰───────────────────────────────────────────────────────────╯

  OS             Ubuntu 24.04.4 LTS · 6.8.0-111-generic (x86_64)
  Uptime         2 hours, 14 minutes · load 0.12, 0.08, 0.05
  Users          1 logged in
  CPU            AMD EPYC 7502P (8 cores)
  Memory         14.1 GB / 95.9 GB (15%)
  Disk /         192.5 GB / 293.2 GB (66%)
  Network        65.21.132.180 · AS24940 Hetzner Online GmbH
  Location       Helsinki, FI
  Virt           docker
  Services       42 running
  Docker         7 containers running
  Listening      22, 80, 443, 5432, 6379, 8080
  Last upgrade   2026-05-18 03:11:42
```

## JSON output for monitoring / Ansible

```bash
bash srvinfo.sh --json
```

```json
{
  "host": "node1",
  "os": "Ubuntu 24.04.4 LTS",
  "cpu_cores": 8,
  "memory_used_pct": 15,
  "disk_used_pct": 66,
  "public_ip": "65.21.132.180",
  "asn_org": "AS24940 Hetzner Online GmbH",
  "location": "Helsinki, FI",
  "docker_containers": 7,
  "listening_ports": "22,80,443,5432,6379,8080"
}
```

## Install

One-liner (recommended):
```bash
curl -fsSL https://raw.githubusercontent.com/fafsfafaf/srvinfo/master/srvinfo.sh | bash
```

Or pin to `/usr/local/bin`:
```bash
sudo curl -fsSL https://raw.githubusercontent.com/fafsfafaf/srvinfo/master/srvinfo.sh -o /usr/local/bin/srvinfo
sudo chmod +x /usr/local/bin/srvinfo
srvinfo
```

## License

MIT
