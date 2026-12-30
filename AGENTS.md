# AGENTS.md

This file provides guidance to coding agents (Claude Code reads it through `CLAUDE.md`, Codex directly) when working with
code in this repository. Read [README.md](README.md) first: it explains the files, and how to change options and build.

This repository is public, so that customers can review what runs on their machines. Nothing in it, including comments and
commit messages, may reveal anything internal.

## Releases
A push to `main` that changes the kernel publishes a public release, whose number is that of the workflow run. Commit and
push only when asked.

## Options
- **Change `config/`, never the full configs** (`kernel-x64.config`, `kernel-arm64.config`), which `./update-config.sh`
  generates. The build fails if they don't match.
- **Say in a comment why an option is needed**, and which platform or instances need it, also for options left out on
  purpose. Check it against the kernel's source or the documentation of the platform: customers read it.

## Upgrades
After changing `VERSION` in the `Dockerfile` and running `./update-config.sh`, review the full configs:
- **Options not listed in `config/` are silently off**, also new ones that Linux turns on by default. Look for those worth
  adding.
- **New errata of the arm64 cores** listed in `config/arm64.config` are such options. They are in the kernel's
  `Documentation/arch/arm64/silicon-errata.rst`.
- **An option can change the default of another:** adding CUBIC made it replace BBR as the default congestion control.

## Tests
- **`./update-config.sh` and the build fail if an option in `config/` has no effect**, e.g. because it was renamed. An option
  that only exists on one architecture therefore belongs in a file of that architecture.
- **`./test.sh` boots the kernel in QEMU.** Add a check to `test/checks.sh` for a new option whose feature could be broken
  without anyone noticing. A check must not depend on the machine, as QEMU emulates the CPU where there is no KVM.
- What needs our operating system, Docker images or a cloud is tested where the kernel is used, not here.

## Local builds
- **`./x64.sh` takes a few minutes, but `./arm64.sh` about an hour on an x64 machine**, as it is emulated. For tests,
  cross-compile arm64 in an Ubuntu container instead: `gcc-aarch64-linux-gnu`, and `bsdextrautils` for `hexdump`, then
  `make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-`. Its compiler isn't the one of the release.
- **Booted through UEFI, the kernel ignores the command line QEMU passes it**, because of `efi-cmdline.patch`. Write it over
  the placeholder of 1024 `X` in the image instead, padded with zeros. arm64 can only be booted this way, as it needs ACPI.
