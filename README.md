# kernel
The Linux kernel of our VMs, on AWS, Azure, GCP and QEMU, for x64 and arm64.

It is the kernel of [kernel.org](https://www.kernel.org) with three patches and only the options our VMs need, without
modules:

| Files | Purpose |
|---|---|
| [config](config) | The options we chose, and why. Start with [common.config](config/common.config), which explains the other files |
| `kernel-x64.config`, `kernel-arm64.config` | The full configs the kernels are built with, generated from these options |
| [efi-cmdline.patch](patches/efi-cmdline.patch) | Reserves space for the kernel command line inside the kernel, instead of taking it from the firmware. The command line is written there when a disk image is built |
| [clocksource-watchdog.patch](patches/clocksource-watchdog.patch) | Linux's own [fix](https://git.kernel.org/torvalds/c/a4c1fbf82c) of a deadlock that sometimes stops an x64 VM with several CPUs from booting. To be removed when upgrading to a version that includes it: 7.3.11 and 7.4 don't |
| [overlay-skip-sync.patch](patches/overlay-skip-sync.patch) | Adds `overlay.skip_sync`, which turns off forced writes for all overlays, like their `volatile` option does for one. On a disk that doesn't outlive the VM, they only slow down e.g. Docker builds, which unmount an overlay after each step. Off by default |

To change options or upgrade the kernel (`VERSION` in the `Dockerfile`), run `./update-config.sh` and review what changed in
the full configs. New options are off, even those Linux enables by default, until they are added to `config`.

To build a kernel locally: `./x64.sh` or `./arm64.sh`. `./test.sh x64` or `./test.sh arm64` then boots it in QEMU and tries
what our VMs need of it ([test/checks.sh](test/checks.sh)).

A push to `main` that changes the kernel builds and tests it, then publishes a release, which says in `SOURCE` which kernel
it was built from.

## License
Copyright 2026 InfrastructureX GmbH

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
