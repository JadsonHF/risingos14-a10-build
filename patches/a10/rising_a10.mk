# RisingOS 1.4 Elysium - Galaxy A10 (SM-A105M, exynos7885)
# Copiado para device/samsung/a10/rising_a10.mk pelo scripts/build.sh.
# O generate_product_makefiles.py da Eureka procuraria vendor/rising/config/rising.mk,
# mas na RisingOS 1.4 o vendor fica em vendor/lineage (config/rising.mk e
# incluido pelo config/common.mk). Por isso o produto e manual aqui.

# Vanilla primeiro: sem GMS, sem mini-GApps (o gerador da Eureka ligaria
# TARGET_USES_MINI_GAPPS := true; aqui fica desligado de proposito).
WITH_GMS := false
TARGET_USES_MINI_GAPPS := false

# A10 tem 2 GB de RAM: sem blur, sem Face Unlock.
TARGET_ENABLE_BLUR := false
TARGET_FACE_UNLOCK_SUPPORTED := false

RISING_MAINTAINER := Jadson
RISING_CHIPSET := Exynos7885

# Device
$(call inherit-product, device/samsung/a10/full_a10.mk)

# RisingOS common (vendor/lineage/config/common.mk inclui config/rising.mk
# e config/version.mk = 1.4 Elysium FINAL no commit pinado)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

PRODUCT_NAME := rising_a10
PRODUCT_DEVICE := a10
PRODUCT_BRAND := samsung
PRODUCT_MODEL := SM-A105M
PRODUCT_MANUFACTURER := samsung

TARGET_BOOT_ANIMATION_RES := 720
