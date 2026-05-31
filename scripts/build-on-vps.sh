#!/usr/bin/env bash
set -euo pipefail

KERNEL_TREE="${1:-/root/xanmod-yiu-build/linux}"
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
JOBS="${JOBS:-$(nproc)}"

if [[ ! -d "$KERNEL_TREE/net/ipv4" ]]; then
  echo "kernel tree not found: $KERNEL_TREE" >&2
  exit 1
fi

"$PROJECT_DIR/scripts/apply-yiu-xanmod.sh" "$KERNEL_TREE"

cd "$KERNEL_TREE"

cp CONFIGS/x86_64/config .config
scripts/config --enable TCP_CONG_YIU_XANMOD
scripts/config --enable DEFAULT_YIU_XANMOD
scripts/config --disable DEFAULT_BBR
scripts/config --set-str DEFAULT_TCP_CONG yiu_xanmod
scripts/config --set-str LOCALVERSION -yiu-xanmod-universal
scripts/config --disable LOCALVERSION_AUTO
scripts/config --set-val X86_64_VERSION 2
scripts/config --enable NET_SCH_FQ
scripts/config --set-str DEFAULT_NET_SCH fq
scripts/config --enable DEFAULT_FQ
scripts/config --disable DEBUG_KERNEL
scripts/config --disable DEBUG_FS
scripts/config --disable DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
scripts/config --disable DEBUG_INFO_DWARF5
scripts/config --disable KALLSYMS_ALL
make olddefconfig

make -j"$JOBS" bindeb-pkg KDEB_PKGVERSION=1

rm -rf "$PROJECT_DIR/artifacts"
mkdir -p "$PROJECT_DIR/artifacts"
find .. -maxdepth 1 -type f \( -name 'linux-image-*-yiu-xanmod-universal*_amd64.deb' -o -name 'linux-headers-*-yiu-xanmod-universal*_amd64.deb' \) -exec cp -f {} "$PROJECT_DIR/artifacts/" \;
(cd "$PROJECT_DIR/artifacts" && sha256sum linux-*.deb > SHA256SUMS)
