# Yiu XanMod Universal Kernel

Universal XanMod-based Linux kernel package with the `yiu_xanmod` TCP congestion-control algorithm built into the kernel.

## Build Target

- Base kernel: `6.19.14-xanmod1`
- Package version: `6.19.14-yiu-xanmod-universal-xanmod1`
- Architecture: `amd64`
- CPU target: `x86-64-v2`
- Default TCP congestion control: `yiu_xanmod`
- Default queue discipline: `fq`
- EFI/UEFI support: enabled
- VirtIO network support: enabled as module

## Included Packages

The prebuilt Debian packages are in `artifacts/`:

- `linux-image-6.19.14-yiu-xanmod-universal-xanmod1_1_amd64.deb`
- `linux-headers-6.19.14-yiu-xanmod-universal-xanmod1_1_amd64.deb`
- `SHA256SUMS`

Verify before installation:

```bash
cd artifacts
sha256sum -c SHA256SUMS
```

## Install

Install on Ubuntu/Debian:

```bash
cd artifacts
sudo dpkg -i ./linux-image-6.19.14-yiu-xanmod-universal-xanmod1_1_amd64.deb \
  ./linux-headers-6.19.14-yiu-xanmod-universal-xanmod1_1_amd64.deb
```

Set network defaults:

```bash
sudo tee /etc/sysctl.d/zz-yiu-xanmod-net.conf >/dev/null <<'EOF'
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=yiu_xanmod
EOF
```

For first boot testing, prefer one-time GRUB boot instead of changing the permanent default:

```bash
sudo grub-reboot 'Advanced options for Ubuntu>Ubuntu, with Linux 6.19.14-yiu-xanmod-universal-xanmod1'
sudo reboot
```

After boot:

```bash
uname -r
sysctl net.ipv4.tcp_congestion_control net.core.default_qdisc
sysctl net.ipv4.tcp_available_congestion_control
```

Expected:

```text
6.19.14-yiu-xanmod-universal-xanmod1
net.ipv4.tcp_congestion_control = yiu_xanmod
net.core.default_qdisc = fq
```

## Safety

Keep the distribution kernel installed until the new kernel passes boot and network tests. On VPS hosts, first use `grub-reboot` for one-time boot testing so a failed boot can return to the previous kernel after a power cycle.

## Validation Snapshot

Test host `38.54.82.45` booted successfully with:

- Kernel: `6.19.14-yiu-xanmod-universal-xanmod1`
- Driver: `virtio_net`
- TCP: `yiu_xanmod`
- Queue: `fq`
- Ping: `3633` packets, `0` missing, `0` sequence gaps
- HTTPS loop: `120` OK, `0` failed
- Kernel log: no new panic/oops/lockup/RCU stall/call trace

Full raw logs are stored under `test-results/45-stability/`.

