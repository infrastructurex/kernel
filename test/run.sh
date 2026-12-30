#!/usr/bin/env bash
# Boots /kernel.tar.gz in QEMU and evaluates the result of checks.sh. Runs in Docker, see ../test.sh
set -e -o pipefail
arch=$1

tar -xzf /kernel.tar.gz -C /tmp kernel

case "$arch" in
  x64) console=ttyS0 ;;
  arm64) console=ttyAMA0 ;;
  *) echo "Unknown architecture: $arch"; exit 1 ;;
esac

# Like the builder of our disk images: the kernel only knows the command line in this placeholder (efi-cmdline.patch)
python3 - "console=$console root=/dev/vda ro init=/checks.sh panic=-1" <<'PYTHON'
import re, sys
kernel = open('/tmp/kernel', 'rb').read()
placeholders = re.findall(b'X{1000,}', kernel)
assert len(placeholders) == 1, f'Expected one placeholder for the command line, but found {len(placeholders)}'
command_line = sys.argv[1].encode().ljust(len(placeholders[0]), b'\0')
open('/tmp/kernel', 'wb').write(kernel.replace(placeholders[0], command_line))
PYTHON

# Emulation is much slower, but enough for these checks
accel=tcg
if [ -w /dev/kvm ] && { [ "$arch-$(uname -m)" = x64-x86_64 ] || [ "$arch-$(uname -m)" = arm64-aarch64 ]; }; then
  accel=kvm
fi
echo "Booting the $arch kernel ($accel) ..."

# Two NUMA nodes, like large instances, each with its own socket: the kernel warns about a socket split over two nodes
args=(-accel "$accel" -smp 2,sockets=2 -m 1G -nographic -no-reboot -nic none
  -object memory-backend-ram,id=m0,size=512M -object memory-backend-ram,id=m1,size=512M
  -numa node,nodeid=0,cpus=0,memdev=m0 -numa node,nodeid=1,cpus=1,memdev=m1
  -drive file=/disk.img,format=raw,if=virtio,snapshot=on -kernel /tmp/kernel)
if [ "$arch" = x64 ]; then
  qemu=(qemu-system-x86_64 -machine q35 -cpu max -bios /usr/share/ovmf/OVMF.fd)
else
  cpu=neoverse-v1
  [ "$accel" = tcg ] || cpu=host
  qemu=(qemu-system-aarch64 -machine "virt,gic-version=3" -cpu "$cpu" -bios /usr/share/qemu-efi-aarch64/QEMU_EFI.fd)
fi
timeout 300 "${qemu[@]}" "${args[@]}" < /dev/null | tr -d '\r' > /tmp/log || echo "QEMU failed or timed out"

grep '^CHECK' /tmp/log || true
if grep -q '^CHECK done' /tmp/log && ! grep -q '^CHECK FAIL' /tmp/log; then
  echo "The $arch kernel works"
else
  echo "The $arch kernel doesn't work. Last output:"
  tail -40 /tmp/log
  exit 1
fi
