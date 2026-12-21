#
# SPDX-License-Identifier: Apache-2.0
#
# OrangeFox / TWRP for the OnePlus Nord CE6 (prado, CPH2805)
#

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)

# TWRP common configuration
$(call inherit-product, vendor/twrp/config/common.mk)

# Device
$(call inherit-product, device/oneplus/prado/device.mk)

PRODUCT_DEVICE := prado
PRODUCT_NAME := twrp_prado
PRODUCT_BRAND := OnePlus
PRODUCT_MODEL := CPH2805
PRODUCT_MANUFACTURER := OnePlus
PRODUCT_RELEASE_NAME := prado
