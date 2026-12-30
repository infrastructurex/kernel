# A 32-bit program, for x64
FROM --platform=linux/386 alpine:3.23.4 AS elf32-amd64
RUN apk add --no-cache gcc musl-dev
RUN echo 'int main(void) { return 0; }' > /elf32.c && gcc -static -o /elf32 /elf32.c

# Not used there, and arm64 machines can't run its compiler
FROM alpine:3.23.4 AS elf32-arm64
RUN touch /elf32

FROM elf32-$TARGETARCH AS elf32


# The disk of the VM, for the architecture of the kernel
FROM alpine:3.23.4 AS root
RUN apk add --no-cache iproute2 iproute2-ss iproute2-tc nftables iptables iptables-legacy wireguard-tools-wg \
    util-linux util-linux-misc squashfs-tools dosfstools mtools xorriso sfdisk losetup
COPY --from=elf32 /elf32 /elf32
# Images of the file systems and partition tables to mount
RUN mkdir /img /content && echo hi > /content/f \
    && for c in gzip xz zstd lz4 lzo; do mksquashfs /content /img/$c.sqfs -comp $c -quiet || exit 1; done \
    && truncate -s 34M /img/vfat.img && mkfs.vfat /img/vfat.img && mcopy -i /img/vfat.img /content/f ::f \
    && xorriso -as mkisofs -J -R -o /img/iso.img /content \
    && truncate -s 8M /img/mbr.img && echo '2048,4096,83' | sfdisk --label dos /img/mbr.img
COPY checks.sh /checks.sh

FROM --platform=$BUILDPLATFORM alpine:3.23.4 AS disk
RUN apk add --no-cache e2fsprogs
COPY --from=root / /root-fs
RUN truncate -s 400M /disk.img && mkfs.ext4 -q -d /root-fs /disk.img


# QEMU, for the architecture of this machine
FROM --platform=$BUILDPLATFORM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
    qemu-system-x86 ovmf qemu-system-arm qemu-efi-aarch64 ipxe-qemu python3-minimal && rm -rf /var/lib/apt/lists/*
COPY --from=disk /disk.img /disk.img
COPY run.sh /run.sh
ENTRYPOINT ["/run.sh"]
