#
# SPDX-License-Identifier: Apache-2.0
#
# OnePlus Nord CE6 (prado, CPH2805) — OrangeFox / TWRP
# All values from stock CPH2805_17.0.0.101(EX01) unless noted.
#

DEVICE_PATH := device/oneplus/prado

# Architecture (64-bit only, like stock)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := generic
TARGET_SUPPORTS_64_BIT_APPS := true

# Platform
TARGET_BOARD_PLATFORM := volcano
QCOM_BOARD_PLATFORMS += volcano
TARGET_BOOTLOADER_BOARD_NAME := volcano
TARGET_NO_BOOTLOADER := true
TARGET_USES_UEFI := true

# Kernel: the recovery partition is ramdisk-only (stock header v4,
# kernel_size 0). The bootloader uses the kernel from boot and the
# recovery-mode modules from vendor_boot (modules.load.recovery).
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_PAGESIZE := 4096
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true
BOARD_KERNEL_IMAGE_NAME := Image
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/kernel
BOARD_RAMDISK_USE_LZ4 := true

# Partitions (fixed sizes = stock payload image sizes)
BOARD_FLASH_BLOCK_SIZE := 262144
BOARD_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_DTBOIMG_PARTITION_SIZE := 25165824
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 104857600

# Dynamic partitions. Super size is derived (group + 4 MiB); confirm with
# `fastboot getvar partition-size:super` on the phone.
BOARD_SUPER_PARTITION_SIZE := 15913189376
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 15908995072
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := \
    system system_ext product vendor odm vendor_dlkm system_dlkm

BOARD_USES_METADATA_PARTITION := true
BOARD_USES_VENDOR_DLKMIMAGE := true
BOARD_USES_SYSTEM_DLKMIMAGE := true
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_ODM := odm
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm
TARGET_COPY_OUT_SYSTEM_DLKM := system_dlkm
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs

# AVB: recovery is chained at location 1 with rollback index 1 (stock).
# Never lower these (anti-rollback).
BOARD_AVB_ENABLE := true
BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 1
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1

# Recovery
TARGET_RECOVERY_DEVICE_DIRS := $(DEVICE_PATH)
# Every name the phone and its ROM zips use (stock build.prop: ro.product.device
# OP6505L1, model CPH2805, name CPH2805IN). Also in TARGET_DEVICE_ALT and
# FOX_TARGET_DEVICES (vendorsetup.sh). Only the India firmware was checked:
# add other regions' model names if their zips fail the device check.
TARGET_OTA_ASSERT_DEVICE := prado,CPH2805,CPH2805IN,CPH2807,OP6505L1
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery.fstab
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_RECOVERY_QCOM_RTC_FIX := true
BOARD_HAS_LARGE_FILESYSTEM := true
BOARD_HAS_NO_SELECT_BUTTON := true

# Decryption (FBE v2, hardware-wrapped keys, metadata encryption)
TW_INCLUDE_CRYPTO := true
TW_USE_FSCRYPT_POLICY := 2
BOARD_USES_QCOM_FBE_DECRYPTION := true
PLATFORM_VERSION := 99.87.36
PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)
PLATFORM_SECURITY_PATCH := 2099-12-31
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
BOOT_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
# These are only fallbacks: at runtime prepdecrypt and qseecomd-wrapper.sh set
# the ROM's real values (system, my_manifest) before keymint-qti starts.
# Same as the benz build verified on hardware (v13).
# KeyMint only: prado's vendor declares no HIDL keymaster, so without this
# OrangeFox falls back to '4.x' and tries keymaster services that don't exist.
OF_DEFAULT_KEYMASTER_VERSION := keymint
TW_FORCE_KEYMASTER_VER := true
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop

# Kernel modules: first-stage init already loads the ROM's vendor_boot
# modules.load.recovery (462 modules, touch included). It lacks
# adsp_loader_dlkm.ko, so /sys/kernel/boot_adsp never appears and the ADSP
# (USB-C role switch, OTG) can't start. OrangeFox loads it from the ROM's own
# vendor_dlkm, then sets twrp.modules.loaded (init.recovery.qcom.rc).
TW_LOAD_VENDOR_MODULES := "adsp_loader_dlkm.ko"
OF_LOAD_ROM_MODULES := 1

# Libraries the stock QTI decryption and boot-control blobs need that the
# recovery does not ship by default (checked with readelf against the ramdisk).
TARGET_RECOVERY_DEVICE_MODULES += \
    android.hardware.common-V2-ndk \
    libdmabufheap \
    libion
RECOVERY_LIBRARY_SOURCE_FILES += \
    $(TARGET_OUT_SHARED_LIBRARIES)/android.hardware.common-V2-ndk.so \
    $(TARGET_OUT_SHARED_LIBRARIES)/libdmabufheap.so \
    $(TARGET_OUT_SHARED_LIBRARIES)/libion.so

# Build workarounds (as in the OrangeFox reference trees)
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true

# TWRP
TW_THEME := portrait_hdpi
TW_FRAMERATE := 60
TW_BRIGHTNESS_PATH := "/sys/class/backlight/panel0-backlight/brightness"
# Max is read from max_brightness (panel: 4094). Start at the stock panel
# default level (oplus,dsi-brightness-default-level = 0x666) instead of max.
TW_DEFAULT_BRIGHTNESS := 1638
TW_EXCLUDE_APEX := true
# USB is set up through configfs in recovery/root/init.recovery.usb.rc
TW_EXCLUDE_DEFAULT_USB_INIT := true
TW_USE_TOOLBOX := true
TW_EXTRA_LANGUAGES := true
TW_INCLUDE_NTFS_3G := true
TW_INCLUDE_RESETPROP := true
TW_INCLUDE_REPACKTOOLS := true
TW_NO_EXFAT_FUSE := true
TW_USE_LEGACY_BATTERY_SERVICES := true
TW_USE_SERIALNO_PROPERTY_FOR_DEVICE_ID := true
TW_OVERRIDE_SYSTEM_PROPS := \
    "ro.build.fingerprint=ro.vendor.build.fingerprint;ro.build.version.incremental"
TARGET_USES_LOGD := true
TWRP_INCLUDE_LOGCAT := true

# OrangeFox
OF_AB_DEVICE_WITH_RECOVERY_PARTITION := 1
OF_USE_DMCTL := 1
OF_SCREEN_H := 2772
OF_STATUS_H := 110
OF_STATUS_INDENT_LEFT := 48
OF_STATUS_INDENT_RIGHT := 48
OF_CLOCK_POS := 1
OF_QUICK_BACKUP_LIST := /boot;/data;
