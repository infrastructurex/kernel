#!/usr/bin/env sh

# Runs in Docker, see update-config.sh

CONFIG_ALL=/build/all.config
cd /build/config || exit 1
cat common.config "$ARCH0.config" > "$CONFIG_ALL"
for platform in aws azure gcp qemu; do
  cat "$platform.config" >> "$CONFIG_ALL"
  if [ -f "$platform-$ARCH0.config" ]; then
    cat "$platform-$ARCH0.config" >> "$CONFIG_ALL"
  fi
done

cd /build/linux || exit 1
# Leaves out everything not listed or needed by a listed option, also new options that are on by default
KCONFIG_ALLCONFIG=$CONFIG_ALL make allnoconfig || exit 1

# Options that don't exist (anymore), or lack one they depend on, are silently ignored
ignored=$(grep '^CONFIG_' "$CONFIG_ALL" | sort -u | grep -vxFf .config)
if [ -n "$ignored" ]; then
  echo "These options of config/ have no effect on $ARCH0:"
  echo "$ignored"
  exit 1
fi
