#!/bin/sh
# The init of the test VM: tries what our VMs need of the kernel, especially what only shows once it is used.

export PATH=/usr/sbin:/usr/bin:/sbin:/bin
mount -t proc proc /proc
mount -t sysfs sys /sys
mount -t tmpfs tmp /tmp
mount -t tmpfs run /run
ip link set lo up

check() {
  if output=$(sh -c "$2" 2>&1); then
    echo "CHECK ok   $1"
  else
    echo "CHECK FAIL $1: $(echo "$output" | tail -1)"
  fi
}

echo "CHECK kernel $(uname -r) $(uname -m)"

check "command line" 'grep -q "init=/checks.sh" /proc/cmdline'
check "NUMA nodes" '[ "$(ls -d /sys/devices/system/node/node[0-9]* | wc -l)" = 2 ]'
check "memory details of processes" 'grep -q Pss /proc/self/smaps_rollup'
check "pressure stall information" 'for f in cpu memory io; do grep -q "^full .*total=" /proc/pressure/$f || exit 1; done'
check "overlays force writes unless told otherwise" '[ "$(cat /sys/module/overlay/parameters/skip_sync)" = N ]'
check "core dumps" 'cd /tmp && echo /tmp/core > /proc/sys/kernel/core_pattern && ulimit -c unlimited &&
  { sleep 9 & p=$!; sleep 0.2; kill -SEGV $p; wait $p; ls /tmp/core*; }'
check "time namespaces" 'unshare --time true'
check "BPF only for root" '[ "$(cat /proc/sys/kernel/unprivileged_bpf_disabled)" = 2 ]'
if [ "$(uname -m)" = x86_64 ]; then
  check "32-bit programs" /elf32
fi

check "BBR by default, CUBIC available" 'grep -qx bbr /proc/sys/net/ipv4/tcp_congestion_control &&
  grep -q cubic /proc/sys/net/ipv4/tcp_available_congestion_control'
check "policy routing" 'ip rule add fwmark 7 table 100 && ip -6 rule add fwmark 7 table 100'
check "socket details" 'ss -tin && ss -uan'
check "WireGuard" 'ip link add wg0 type wireguard && wg show wg0'
check "simulated network faults" 'ip link add d0 type dummy && ip link set d0 up &&
  tc qdisc add dev d0 root netem delay 50ms loss 1%'
check "BPF on incoming packets" 'tc qdisc add dev d0 clsact'

for iptables in iptables-legacy ip6tables-legacy iptables-nft ip6tables-nft; do
  check "$iptables CT" "$iptables -t raw -A PREROUTING -p udp -j CT --notrack"
  check "$iptables owner, limit, LOG" "$iptables -A OUTPUT -m owner --uid-owner 5 -m limit --limit 5/min -j LOG"
  check "$iptables TCPMSS" \
    "$iptables -t mangle -A FORWARD -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu"
  check "$iptables REJECT" "$iptables -A INPUT -p tcp --dport 9 -j REJECT"
  check "$iptables MASQUERADE" "$iptables -t nat -A POSTROUTING -j MASQUERADE"
done
cat > /tmp/rules.nft <<'NFT'
table inet test {
  chain a {
    type filter hook prerouting priority 0;
    ct state established accept
    fib daddr type local accept
    limit rate 5/second log prefix "x" reject
  }
  chain b {
    type nat hook prerouting priority -100;
    tcp dport 80 redirect to :8080
  }
  chain c {
    type nat hook output priority -100;
    meta l4proto tcp dnat ip to numgen random mod 2 map { 0 : 10.0.0.1, 1 : 10.0.0.2 }
  }
}
NFT
check "nftables" 'nft -f /tmp/rules.nft'

for image in vfat.img iso.img gzip.sqfs xz.sqfs zstd.sqfs lz4.sqfs lzo.sqfs; do
  check "mount $image" "mount -o loop,ro /img/$image /mnt && grep -q hi /mnt/f && umount /mnt"
done
check "MBR partitions" 'loop=$(losetup -f) && losetup -r -P $loop /img/mbr.img && grep -q "${loop#/dev/}p1" /proc/partitions'

check "no kernel warnings" '! dmesg | grep -E "BUG:|Oops|WARNING:|Call trace|Call Trace"'
echo "CHECK done"
poweroff -f
