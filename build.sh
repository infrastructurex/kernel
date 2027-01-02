#!/usr/bin/env sh

CONFIG=/build/linux/.config
SOURCE=$(cat /build/source)

# The versions of the compiler and its tools may differ, as Alpine updates them
options() {
  grep -vE '^CONFIG_(CC_VERSION_TEXT|GCC_VERSION|AS_VERSION|LD_VERSION)=' "$1"
}
options /build/committed.config > /tmp/committed.config
options $CONFIG > /tmp/generated.config
if ! diff /tmp/committed.config /tmp/generated.config; then
  echo "kernel-$ARCH0.config doesn't match the options in config/ and the kernel version: run update-config.sh"
  exit 1
fi


echo Building kernel ...
cd /build/linux || exit 1
for patch in ../patches/*.patch; do
  echo "Applying $patch ..."
  patch -p1 < "$patch" || exit 1
done
make -j"$(nproc)" || exit 1

if [ -f arch/arm64/boot/Image.gz ]; then
  cp arch/arm64/boot/Image.gz bzImage
fi
if [ -f arch/arm64/boot/vmlinuz.efi ]; then
  cp arch/arm64/boot/vmlinuz.efi bzImage
fi

mkdir /export
find /build/linux -name bzImage -exec cp "{}" /export  \;

if grep -q 'CONFIG_MODULES=y' $CONFIG; then
  INSTALL_MOD_PATH=/export make modules_install
  rm -Rf /export/lib/modules/*/build
  rm -Rf /export/lib/modules/*/source
fi


echo Packaging kernel ...
cd /export || exit 1
mv bzImage kernel
cp /build/LICENSE .
echo "Source  : $SOURCE" > /export/SOURCE
echo "Version : $VERSION" >> /export/SOURCE
echo "Package : https://github.com/infrastructurex/kernel/releases/download/$TAG/kernel-$ARCH0-$TAG.tar.gz" >> /export/SOURCE
tar -czvf /kernel.tar.gz *
