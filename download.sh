#!/usr/bin/env sh

VERSION_MAJOR=$(echo "$VERSION" | cut -d . -f 1)
SOURCE=https://cdn.kernel.org/pub/linux/kernel/v"$VERSION_MAJOR".x/linux-"$VERSION".tar.xz

echo Downloading kernel "$VERSION" ...
cd /build || exit 1
wget "$SOURCE" || exit 1
echo Extracting kernel "$VERSION" ...
tar -xJf linux-"$VERSION".tar.xz || exit 1
mv linux-"$VERSION" linux
echo "$SOURCE" > source
