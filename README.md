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
- To scroll with a mouse or trackpad when using UTM, make sure **Capture input devices** is selected. This sends input to the `usb-mouse` device instead of `usb-tablet`.

### Generic System Images (GSI)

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
[If you choose to install Google apps](https://wiki.lineageos.org/gapps/#installation), they must be installed immediately after a factory reset (or at first boot) via recovery. Additionally, you need to first [bypass signature verification in recovery](#bypassing-signature-verification-in-recovery).

Follow the [instructions to install an update package](#usage). Use the [Google apps package for the **Mobile**, **ARM64** variant](https://wiki.lineageos.org/gapps/#downloads) on `arm64` builds.

For the `x86_64` virtual machine image, you may need to additionally resize the `product` partition while in `fastbootd`
```shell
fastboot -s tcp:$HOST_IP resize-logical-partition product 1610612736
```

To complete the resizing for the `x86_64` image, boot back into **LineageOS Recovery** and use
```shell
adb -s $HOST_IP:5555 shell e2fsck -fy /dev/block/mapper/product
adb -s $HOST_IP:5555 shell resize2fs /dev/block/mapper/product
```

### Installing Magisk

To install [Magisk](https://github.com/topjohnwu/Magisk/releases/latest), download [`boot_arm64only.img`](https://github.com/jqssun/android-lineage-qemu/releases/latest/download/boot_arm64only.img) or [`boot_x86_64.img`](https://github.com/jqssun/android-lineage-qemu/releases/latest/download/boot_x86_64.img) from releases, and patch it on a running instance of this LineageOS build following the [instructions](https://topjohnwu.github.io/Magisk/install.html#patching-images). Pull the patched image `magisk_patched*.img` from the device, [put the device in `fastbootd`](#bypassing-signature-verification-in-recovery), then run
```shell
fastboot -s tcp:$HOST_IP flash boot magisk_patched*.img
```

## Building

All releases are built using [Actions](https://github.com/features/actions). Current releases can also be attested using [GitHub CLI](https://github.com/cli/cli).

```shell
gh attestation verify *.zip -R jqssun/android-lineage-qemu
```

This repository provides the build script to compile LineageOS on the latest Ubuntu, and assumes you already have root access via `sudo` with `apt` and `git` in your `$PATH`. It may also work with other Linux distributions, but these configurations are not tested.

To build these images yourself via CI (e.g. GitHub Actions), fork this repository, then go to **Actions**, select **Build**, and select **Run workflow**. Under **Runner**, you can either use a GitHub-hosted runner by entering `ubuntu-latest`, or `self-hosted` for your own hardware.

## Development

To run the virtual machine via `qemu-system-*`, you may use these commands in the directory containing the extracted `LineageOS_on_*.utm` from `UTM-VM-lineage-*.zip`. This assumes you are using `qemu` installed via `Homebrew`, `nix-darwin` (macOS), `Procursus` (iOS), or your distribution's repositories (Linux).

Run the following to set the platform-agnostic `QEMU_OPTS` first, and then apply the platform-specific [`DARWIN_QEMU_OPTS`](#running-on-macos-or-ios) or [`LINUX_QEMU_OPTS`](#running-on-linux) accordingly before starting the virtual machine via `qemu-system-*`. Graphical output will appear on the `virtio-gpu-*` device. You can switch to this display by selecting **View** in the menu bar after boot selection.

```shell
read -r -d '' QEMU_OPTS << EOM
    -m 2048 \
    -smp 2 \
    -device virtio-blk-pci,drive=vda,bootindex=0 \
    -device virtio-blk-pci,drive=vdb,bootindex=1 \
    -drive if=pflash,unit=1,file=$(find ./LineageOS_on_*.utm/Data/efi_vars.fd) \
    -drive file=$(find ./LineageOS_on_*.utm/Data/vda.qcow2),if=none,id=vda,discard=unmap,detect-zeroes=unmap \
    -drive file=$(find ./LineageOS_on_*.utm/Data/vdb.qcow2),if=none,id=vdb,discard=unmap,detect-zeroes=unmap \
    -device virtio-net-pci,netdev=net0 \
    -netdev user,id=net0,hostfwd=tcp:0.0.0.0:5555-:5555,hostfwd=tcp:0.0.0.0:5554-:5554 \
    -device usb-tablet,bus=usb-bus.0 \
    -device usb-mouse,bus=usb-bus.0 \
    -device usb-kbd,bus=usb-bus.0 \
    -device virtio-serial \
    -device virtio-rng-pci \
    -chardev stdio,mux=on,id=charconsole \
    -serial chardev:charconsole
EOM
```

### Running on macOS or iOS

Set `DARWIN_QEMU_OPTS` for macOS or iOS:
```shell
VMF_CODE=$(find /opt/homebrew/Cellar/qemu /nix/store/*-qemu-*/share -name "edk2-$(uname -m | sed 's/arm64/aarch64/')-code.fd" 2>/dev/null)
read -r -d '' DARWIN_QEMU_OPTS << EOM
    -device virtio-gpu-pci \
    -display cocoa,show-cursor=on \
    -device intel-hda \
    -device hda-output,audiodev=audio0 \
    -audiodev coreaudio,id=audio0 \
    -drive if=pflash,unit=0,file=$VMF_CODE,file.locking=off,format=raw,readonly=on \
    -device nec-usb-xhci,id=usb-bus \
    -device qemu-xhci,id=usb-controller-0 \
    $QEMU_OPTS
EOM
```
- For faster Hypervisor framework (HVF) acceleration on Mac (Apple silicon), use:
```shell
qemu-system-aarch64 -machine virt -accel hvf $DARWIN_QEMU_OPTS
```
- For slower cross-architecture emulation, use:
```shell
qemu-system-aarch64 -machine virt -cpu max,pauth-impdef=on -accel tcg,tb-size=1024,thread=multi $DARWIN_QEMU_OPTS
```
- For faster Hypervisor framework (HVF) acceleration on Mac (Intel), use:
```shell
qemu-system-x86_64 -machine q35 -vga none -cpu host -accel hvf $DARWIN_QEMU_OPTS
```

### Running on Linux

Set `LINUX_QEMU_OPTS` for Linux:
```shell
VMF_CODE=$(find /usr/share/ -name $([ "$(uname -m)" = "x86_64" ] && echo OVMF_CODE_4M || echo AAVMF_CODE).fd 2>/dev/null)
read -r -d '' LINUX_QEMU_OPTS << EOM
    -device virtio-gpu-pci -display sdl,gl=off \
    -drive if=pflash,unit=0,file=$VMF_CODE,file.locking=off,format=raw,readonly=on \
    -device qemu-xhci,id=usb-bus \
    $QEMU_OPTS
EOM
```
If your device supports OpenGL acceleration, use `-device virtio-gpu-gl-pci -display sdl,gl=on` instead of `-device virtio-gpu-pci -display sdl,gl=off`.
- For faster KVM acceleration via Virtualization Host Extensions (VHEs) on ARM64 Linux, use:
```shell
qemu-system-aarch64 -machine virt,gic-version=3,highmem=off -cpu host -accel kvm $LINUX_QEMU_OPTS
```
- For slower cross-architecture emulation, use:
```shell
qemu-system-aarch64 -machine virt -cpu max,pauth-impdef=on -accel tcg,tb-size=1024,thread=multi $LINUX_QEMU_OPTS
```
- For faster KVM acceleration on x86_64 Linux, use:
```shell
qemu-system-x86_64 -machine q35 -vga none -cpu host -accel kvm $LINUX_QEMU_OPTS
```

## Install images

Extract `system.img` from the `*-system.zip` and `vendor.img` from the
`*-vendor.zip`, then copy both to `/etc/waydroid-extra/images/` on the Waydroid
host. Reinitializing Waydroid can erase existing container data; back it up.
