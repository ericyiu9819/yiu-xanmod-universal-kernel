#!/usr/bin/env bash
set -euo pipefail

KERNEL_TREE="${1:-/root/xanmod-yiu-build/linux}"

if [[ ! -d "$KERNEL_TREE/net/ipv4" ]]; then
  echo "kernel tree not found: $KERNEL_TREE" >&2
  exit 1
fi

cd "$KERNEL_TREE"

cp net/ipv4/tcp_bbr.c net/ipv4/tcp_yiu_xanmod.c

perl -0pi -e '
  s/#define BBR_VERSION\s+3/#define BBR_VERSION\t\t3\n#define YIU_XANMOD_VERSION\t2/;

  s/static const int bbr_pacing_margin_percent = 1;/static const int bbr_pacing_margin_percent = 1;/;
  s/static const int bbr_startup_pacing_gain = BBR_UNIT \* 277 \/ 100 \+ 1;/static const int bbr_startup_pacing_gain = BBR_UNIT * 29 \/ 10;/;
  s/static const int bbr_startup_cwnd_gain = BBR_UNIT \* 2;/static const int bbr_startup_cwnd_gain = BBR_UNIT * 9 \/ 4;/;
  s/static const int bbr_drain_gain = BBR_UNIT \* 1000 \/ 2885;/static const int bbr_drain_gain = BBR_UNIT * 7 \/ 20;/;
  s/static const int bbr_cwnd_gain  = BBR_UNIT \* 2;/static const int bbr_cwnd_gain  = BBR_UNIT * 9 \/ 4;/;
  s/static const int bbr_pacing_gain\[\] = \{\n\tBBR_UNIT \* 5 \/ 4,\t\/\* UP: probe for more available bw \*\/\n\tBBR_UNIT \* 91 \/ 100,\t\/\* DOWN: drain queue and\/or yield bw \*\/\n\tBBR_UNIT,\t\t\/\* CRUISE: try to use pipe w\/ some headroom \*\/\n\tBBR_UNIT,\t\t\/\* REFILL: refill pipe to estimated 100% \*\/\n\};/static const int bbr_pacing_gain[] = {\n\tBBR_UNIT * 4 \/ 3,\t\/* UP: balanced bandwidth probe *\/\n\tBBR_UNIT * 4 \/ 5,\t\/* DOWN: drain queue after probe *\/\n\tBBR_UNIT,\t\t\/* CRUISE: hold model rate *\/\n\tBBR_UNIT,\t\t\/* REFILL: return to model rate *\/\n};/s;
  s/static const int bbr_extra_acked_gain = BBR_UNIT;/static const int bbr_extra_acked_gain = BBR_UNIT * 11 \/ 10;/;
  s/static const u32 bbr_beta = BBR_UNIT \* 30 \/ 100;/static const u32 bbr_beta = BBR_UNIT * 25 \/ 100;/;
  s/static const u32 bbr_loss_thresh = BBR_UNIT \* 2 \/ 100;\s+\/\* 2% loss \*\//static const u32 bbr_loss_thresh = BBR_UNIT * 3 \/ 100;  \/* 3% loss *\//;
  s/static const u32 bbr_inflight_headroom = BBR_UNIT \* 15 \/ 100;/static const u32 bbr_inflight_headroom = BBR_UNIT * 12 \/ 100;/;
  s/static const u32 bbr_bw_probe_cwnd_gain = 1;/static const u32 bbr_bw_probe_cwnd_gain = 1;/;
  s/static const u32 bbr_bw_probe_base_us = 2 \* USEC_PER_SEC;\s+\/\* 2 secs \*\//static const u32 bbr_bw_probe_base_us = 1500 * USEC_PER_MSEC;  \/* 1.5 sec *\//;
  s/static const u32 bbr_bw_probe_rand_us = 1 \* USEC_PER_SEC;\s+\/\* 1 secs \*\//static const u32 bbr_bw_probe_rand_us = 750 * USEC_PER_MSEC;  \/* 0.75 sec *\//;

  s/\bbbr_sndbuf_expand\b/yiu_xanmod_sndbuf_expand/g;
  s/\bbbr_tso_segs\b/yiu_xanmod_tso_segs/g;
  s/\bbbr_cwnd_event\b/yiu_xanmod_cwnd_event/g;
  s/\bbbr_main\b/yiu_xanmod_main/g;
  s/\bbbr_init\b/yiu_xanmod_init/g;
  s/\bbbr_skb_marked_lost\b/yiu_xanmod_skb_marked_lost/g;
  s/\bbbr_undo_cwnd\b/yiu_xanmod_undo_cwnd/g;
  s/\bbbr_ssthresh\b/yiu_xanmod_ssthresh/g;
  s/\bbbr_set_state\b/yiu_xanmod_set_state/g;
  s/\btcp_bbr_cong_ops\b/tcp_yiu_xanmod_cong_ops/g;
  s/\btcp_bbr_check_kfunc_ids\b/tcp_yiu_xanmod_check_kfunc_ids/g;
  s/\btcp_bbr_kfunc_set\b/tcp_yiu_xanmod_kfunc_set/g;
  s/\bbbr_register\b/yiu_xanmod_register/g;
  s/\bbbr_unregister\b/yiu_xanmod_unregister/g;
  s/\.name\s+= "bbr"/.name\t\t= "yiu_xanmod"/;
  s/Provision 3 \* cwnd since BBR may slow-start even during recovery\./Provision 3 * cwnd for balanced high-BDP virtio\/KVM paths./;
  s/return 3;/return 3;/;
  s/MODULE_DESCRIPTION\("TCP BBR \(Bottleneck Bandwidth and RTT\)"\);/MODULE_DESCRIPTION("YIU XanMod TCP balanced throughput congestion control");/;
  s/MODULE_VERSION\(__stringify\(BBR_VERSION\)\);/MODULE_VERSION("yiu-xanmod-2-balanced");/;
' net/ipv4/tcp_yiu_xanmod.c

grep -q '#define YIU_XANMOD_VERSION' net/ipv4/tcp_yiu_xanmod.c
grep -q 'static const int bbr_startup_pacing_gain = BBR_UNIT \* 29 / 10;' net/ipv4/tcp_yiu_xanmod.c
grep -q 'static const int bbr_pacing_gain\[\] = {' net/ipv4/tcp_yiu_xanmod.c
grep -q 'BBR_UNIT \* 4 / 3' net/ipv4/tcp_yiu_xanmod.c
grep -q 'static const u32 bbr_loss_thresh = BBR_UNIT \* 3 / 100;' net/ipv4/tcp_yiu_xanmod.c
grep -q 'static const u32 bbr_bw_probe_base_us = 1500 \* USEC_PER_MSEC;' net/ipv4/tcp_yiu_xanmod.c
grep -q '.name.*"yiu_xanmod"' net/ipv4/tcp_yiu_xanmod.c
grep -q 'MODULE_VERSION("yiu-xanmod-2-balanced")' net/ipv4/tcp_yiu_xanmod.c

if ! grep -q 'TCP_CONG_YIU_XANMOD' net/ipv4/Kconfig; then
  sed -i '/config TCP_CONG_BBR/i\
config TCP_CONG_YIU_XANMOD\
\ttristate "YIU XanMod TCP"\
\tdefault n\
\thelp\
\
\t  YIU XanMod TCP is a BBRv3-derived congestion control variant tuned\
\t  in C for KVM/virtio VPS throughput, long-flow recovery, and fq pacing.\
' net/ipv4/Kconfig
fi

if ! grep -q 'DEFAULT_YIU_XANMOD' net/ipv4/Kconfig; then
  sed -i '/config DEFAULT_BBR/i\
\tconfig DEFAULT_YIU_XANMOD\
\t\tbool "YIU XanMod" if TCP_CONG_YIU_XANMOD=y\
' net/ipv4/Kconfig
  sed -i '/default "bbr" if DEFAULT_BBR/i\
\tdefault "yiu_xanmod" if DEFAULT_YIU_XANMOD' net/ipv4/Kconfig
fi

grep -q 'tcp_yiu_xanmod.o' net/ipv4/Makefile ||
  sed -i '/tcp_bbr.o/a obj-$(CONFIG_TCP_CONG_YIU_XANMOD) += tcp_yiu_xanmod.o' net/ipv4/Makefile
