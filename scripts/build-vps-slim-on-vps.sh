#!/usr/bin/env bash
set -euo pipefail

KERNEL_TREE="${1:-/root/xanmod-yiu-build/linux}"
BASE_CONFIG="${2:-/root/xanmod-yiu-build/config-vps-base}"
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
JOBS="${JOBS:-$(nproc)}"

if [[ ! -d "$KERNEL_TREE/net/ipv4" ]]; then
  echo "kernel tree not found: $KERNEL_TREE" >&2
  exit 1
fi

if [[ ! -f "$BASE_CONFIG" ]]; then
  echo "base config not found: $BASE_CONFIG" >&2
  exit 1
fi

"$PROJECT_DIR/scripts/apply-yiu-xanmod.sh" "$KERNEL_TREE"

cd "$KERNEL_TREE"
cp "$BASE_CONFIG" .config

scripts/config --set-str LOCALVERSION -yiu-xanmod-vps2
scripts/config --disable LOCALVERSION_AUTO
scripts/config --enable TCP_CONG_ADVANCED
scripts/config --enable TCP_CONG_BBR
scripts/config --enable TCP_CONG_YIU_XANMOD
scripts/config --enable DEFAULT_YIU_XANMOD
scripts/config --disable DEFAULT_BBR
scripts/config --set-str DEFAULT_TCP_CONG yiu_xanmod
scripts/config --enable NET_SCH_FQ
scripts/config --set-str DEFAULT_NET_SCH fq
scripts/config --enable DEFAULT_FQ

# KVM/virtio VPS boot path.
scripts/config --enable PCI
scripts/config --enable VIRTIO
scripts/config --enable VIRTIO_PCI
scripts/config --enable VIRTIO_PCI_LEGACY
scripts/config --enable VIRTIO_BLK
scripts/config --enable VIRTIO_NET
scripts/config --enable SCSI_VIRTIO
scripts/config --enable BLK_DEV_INITRD
scripts/config --enable DEVTMPFS
scripts/config --enable DEVTMPFS_MOUNT
scripts/config --enable EXT4_FS
scripts/config --enable OVERLAY_FS
scripts/config --enable TMPFS
scripts/config --enable PROC_FS
scripts/config --enable SYSFS

# Keep server networking essentials.
scripts/config --enable INET
scripts/config --enable IPV6
scripts/config --enable NETFILTER
scripts/config --enable NF_TABLES
scripts/config --enable IP_NF_IPTABLES
scripts/config --enable IP_NF_FILTER
scripts/config --enable IP_NF_MANGLE
scripts/config --enable IP6_NF_IPTABLES
scripts/config --enable IP6_NF_FILTER
scripts/config --enable IP6_NF_MANGLE
scripts/config --enable NETFILTER_XTABLES
scripts/config --enable NETFILTER_XT_TARGET_MASQUERADE
scripts/config --enable NETFILTER_XT_MATCH_MARK
scripts/config --enable NETFILTER_XT_MATCH_ADDRTYPE
scripts/config --enable NETFILTER_XT_MATCH_CONNTRACK

# Remove broad desktop/laptop/hardware areas that a virtio VPS does not need.
scripts/config --disable DRM
scripts/config --disable FB
scripts/config --disable FRAMEBUFFER_CONSOLE
scripts/config --disable BACKLIGHT_CLASS_DEVICE
scripts/config --disable VGA_CONSOLE
scripts/config --disable SOUND
scripts/config --disable SND
scripts/config --disable MEDIA_SUPPORT
scripts/config --disable WLAN
scripts/config --disable WIRELESS
scripts/config --disable CFG80211
scripts/config --disable MAC80211
scripts/config --disable BT
scripts/config --disable NFC
scripts/config --disable USB
scripts/config --disable HID
scripts/config --disable INPUT_JOYSTICK
scripts/config --disable INPUT_TABLET
scripts/config --disable INPUT_TOUCHSCREEN
scripts/config --disable I2C
scripts/config --disable SPI
scripts/config --disable GPIO_CDEV
scripts/config --disable PINCTRL
scripts/config --disable LEDS_CLASS
scripts/config --disable HWMON
scripts/config --disable THERMAL
scripts/config --disable KVM
scripts/config --disable XEN
scripts/config --disable XEN_PV
scripts/config --disable XEN_PVHVM
scripts/config --disable HYPERV
scripts/config --disable NET_9P
scripts/config --disable 9P_FS
scripts/config --disable NFS_FS
scripts/config --disable NFSD
scripts/config --disable CIFS
scripts/config --disable SMB_SERVER
scripts/config --disable BTRFS_FS
scripts/config --disable XFS_FS
scripts/config --disable F2FS_FS
scripts/config --disable CEPH_FS
scripts/config --disable OCFS2_FS
scripts/config --disable GFS2_FS
scripts/config --disable JFS_FS
scripts/config --disable REISERFS_FS
scripts/config --disable NILFS2_FS
scripts/config --disable DEBUG_KERNEL
scripts/config --disable DEBUG_FS
scripts/config --disable DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
scripts/config --disable DEBUG_INFO_DWARF5
scripts/config --disable KALLSYMS_ALL

make olddefconfig

echo "--- slim config check ---"
grep -E 'LOCALVERSION|TCP_CONG_YIU_XANMOD|DEFAULT_TCP_CONG|DEFAULT_YIU_XANMOD|VIRTIO_(NET|BLK|PCI)|SCSI_VIRTIO|EXT4_FS|OVERLAY_FS|NET_SCH_FQ|DEFAULT_FQ|DRM=|SND=|WLAN=|BT=|USB=|XEN=|KVM=' .config || true

make -j"$JOBS" bindeb-pkg KDEB_PKGVERSION=1

rm -rf "$PROJECT_DIR/artifacts"
mkdir -p "$PROJECT_DIR/artifacts"
find .. -maxdepth 1 -type f \( -name 'linux-image-*-yiu-xanmod-vps2*_amd64.deb' -o -name 'linux-headers-*-yiu-xanmod-vps2*_amd64.deb' \) -exec cp -f {} "$PROJECT_DIR/artifacts/" \;
(cd "$PROJECT_DIR/artifacts" && sha256sum linux-*.deb > SHA256SUMS)
