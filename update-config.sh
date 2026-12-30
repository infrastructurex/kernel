#!/usr/bin/env bash
# Generates kernel-x64.config and kernel-arm64.config from the options in config/. Run it after changing them or the
# kernel version, and commit the result. The build fails if they don't match.
set -e
cd "$(dirname "$0")"
docker buildx build --build-arg ARCH0=x64 --platform=linux/amd64 --target config --output type=local,dest=. .
docker buildx build --build-arg ARCH0=arm64 --platform=linux/arm64 --target config --output type=local,dest=. .
