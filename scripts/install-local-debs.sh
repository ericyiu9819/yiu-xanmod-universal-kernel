#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

cd "$PROJECT_DIR/artifacts"
sha256sum -c SHA256SUMS
dpkg -i linux-image-*-yiu-xanmod*_amd64.deb linux-headers-*-yiu-xanmod*_amd64.deb

cat >/etc/sysctl.d/zzzz-yiu-xanmod.conf <<'SYSCTL'
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=yiu_xanmod
SYSCTL

sysctl --system
update-grub || true

