#!/bin/bash
export _JAVA_OPTIONS="-Xmx25g"
export LZ4_COMPRESSION_LEVEL=9
export ANDROID_QUIET_BUILD=true
export CCACHE_EXEC=/usr/bin/ccache
export PYTHONDONTWRITEBYTECODE=true
export BUILD_ENFORCE_SELINUX=1
export DEBIAN_FRONTEND=noninteractive
ccache -M 50G
cd lineage
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs --no-clone-bundle --depth=1
repo sync -j 4 --fail-fast --force-sync --no-clone-bundle
source build/envsetup.sh
sed -i 's#</resources>#<integer name="config_defaultRefreshRate">0</integer><integer name="config_defaultPeakRefreshRate">1000</integer>\n</resources>#' device/virt/virt-common/overlays/overlay/frameworks/base/core/res/res/values/config.xml
sed -i 's/^BOARD_KERNEL_IMAGE_NAME := Image$/BOARD_KERNEL_CMDLINE += arm64.nobti\n&/' device/virt/virtio_arm64/BoardConfig.mk
sed -i 's/^# Camera$/&\nTARGET_SUPPORTS_EXTERNAL_CAMERAS := true/' device/virt/virt-common/virt-common.mk
sed -i 's/context=u:object_r:firmware_file:s0/context=u:object_r:firmware_mnt_file:s0/' device/virt/virt-common/configs/init/init.virt.rc
sed -i 's#^firmware_directories /vendor/firmware_mnt$#&/#' device/virt/virt-common/configs/init/ueventd.virt.rc
sed -i '$a allow kernel firmware_mnt_file:system firmware_load;' device/virt/virt-common/sepolicy/vendor/kernel.te
sed -i '/^ro\.boot\.wifi_mac_prefix=/d' device/virt/virt-common/configs/properties/vendor.prop
sed -i -E 's/^(\s*BOARD_(SYSTEM|SYSTEM_EXT|PRODUCT)IMAGE_EXTFS_INODE_COUNT := ).*/\1-1/' device/virt/virt-common/BoardConfigVirtCommon.mk
for p in ../../patches/*.patch; do patch -p1 < "$p"; done
export ROOMSERVICE_BRANCHES="lineage-24.0 lineage-23.2"
# build recovery images
breakfast virtio_x86_64 userdebug
m recoveryimage
mv out/target/product/virtio_x86_64/recovery.img ../../recovery_x86_64-userdebug.img
breakfast virtio_arm64only userdebug
m recoveryimage
mv out/target/product/virtio_arm64only/recovery.img ../../recovery_arm64only-userdebug.img
#build ota update
breakfast virtio_x86_64 user
m vm-utm-zip otapackage
mv out/target/product/virtio_x86_64/boot.img ../../boot_x86_64.img
mv out/target/product/virtio_x86_64/recovery.img ../../recovery_x86_64.img
breakfast virtio_arm64only user
m vm-utm-zip otapackage
mv out/target/product/virtio_arm64only/boot.img ../../boot_arm64only.img
mv out/target/product/virtio_arm64only/recovery.img ../../recovery_arm64only.img
#build packages UTM
breakfast virtio_arm64only_go user 
m vm-utm-zip