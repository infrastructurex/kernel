#!/usr/bin/env bash
# Boots a kernel in QEMU and checks that what our VMs need of it works.
# Usage: ./test.sh x64|arm64 [kernel.tar.gz], by default the one built by ./x64.sh or ./arm64.sh
set -e
cd "$(dirname "$0")"
arch=$1
kernel=$(realpath "${2:-build/$arch/kernel.tar.gz}")
case "$arch" in
  x64) platform=linux/amd64 ;;
  arm64) platform=linux/arm64 ;;
  *) echo "Usage: ./test.sh x64|arm64 [kernel.tar.gz]"; exit 1 ;;
esac

image=kernel-test-$arch
docker buildx build --load --platform="$platform" -t "$image" test
kvm=()
[ ! -e /dev/kvm ] || kvm=(--device /dev/kvm)
# The image is for the architecture of this machine, though its platform says otherwise
docker run --rm "${kvm[@]}" -v "$kernel:/kernel.tar.gz:ro" "$image" "$arch"
