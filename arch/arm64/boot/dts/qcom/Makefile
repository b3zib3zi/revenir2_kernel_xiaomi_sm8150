# SPDX-License-Identifier: GPL-2.0
ifeq ($(CONFIG_BUILD_ARM64_DT_OVERLAY),y)
	dtbo-$(CONFIG_MACH_XIAOMI_CEPHEUS) += cepheus-sm8150-overlay.dtbo

cepheus-sm8150-overlay.dtbo-base := sm8150-v2-xiaomi.dtb
endif

always		:= $(dtb-y)
subdir-y	:= $(dts-dirs)
clean-files	:= *.dtb *.dtbo
