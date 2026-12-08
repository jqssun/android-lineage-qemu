# LineageOS 24.0 for Waydroid x86_64

This repository converts the former QEMU/UTM ARM64 build project into a
Waydroid x86_64 image build.

## Target

- LineageOS branch: `lineage-24.0`
- Android: 17 (SDK 37)
- Waydroid device tree: `WayDroid-ATV/android_device_waydroid_waydroid`
- Lunch target: `lineage_waydroid_x86_64-userdebug`
- Google Apps: none (vanilla LineageOS; no GApps packages integrated)
- Outputs: separate `system.img` and `vendor.img` ZIP archives

## Google Apps

This build is vanilla: Google Apps are not included or installed. No GApps package is downloaded or injected by this repository.

## Build requirements

The WayDroid-ATV build instructions specify approximately 300 GB of free
storage. The standard GitHub-hosted `ubuntu-24.04` runner does not provide
enough disk space. The included workflow therefore stops before source sync.

To build, configure the repository variable `WAYDROID_RUNNER_LABEL` with
the label of a Larger Runner or self-hosted runner that has at least 300 GB
free disk. If the variable is absent, the workflow uses the selected standard
`ubuntu-24.04` runner and exits at the capacity check.

## Monthly automation

The workflow runs on the first day of each month at 03:00 UTC and can also
be started manually from the Actions tab.

## Local build

On Ubuntu 24.04 with the required disk space and dependencies installed:

```bash
./build.sh
```

The script initializes LineageOS 24.0, downloads the WayDroid-ATV SDK 37
manifest fragments, applies Waydroid patches, and builds only x86_64 images.

## Manifest optimization

The upstream WayDroid-ATV manifest fragments supply the required replacement
projects. `manifests/90-prune-unrelated.xml` removes optional Qualcomm,
Cuttlefish, Pixel and non-Linux host projects.

Important x86_64 dependencies are deliberately retained:
- `device/generic/x86_64`
- x86_64 prebuilts
- WebView prebuilts
- VNDK snapshots

Blindly removing these projects can break the x86_64 product or its dependency
graph. Repo shallow sync (`--depth=1`) reduces Git history and disk usage.

## Install images

Extract `system.img` from the `*-system.zip` and `vendor.img` from the
`*-vendor.zip`, then copy both to `/etc/waydroid-extra/images/` on the Waydroid
host. Reinitializing Waydroid can erase existing container data; back it up.
