#!/bin/bash
# SPDX-License-Identifier: GPL-2.0
#
# reVeniR 2.0 slim kernel build script - Xiaomi Mi 9 (cepheus)
# Based on the LineageOS sm8150 kernel; built and flashed outside of a ROM
# build, so this script does the steps a LineageOS build would do for the
# kernel and dtbo, and packs both into an AnyKernel3 zip.
#
# Usage: ./build.sh [clean]
#
# Needs clang/lld 19 plus aarch64 and arm32 GNU binutils, e.g. on Ubuntu 24.04:
#   apt install clang-19 lld-19 llvm-19 flex bison bc libssl-dev zip python3 \
#       binutils-aarch64-linux-gnu gcc-arm-linux-gnueabi device-tree-compiler
#
# The result is $ZIP_DIR/reVeniR-<ver>-slim-cepheus-A16-KSUN-<ksun>-<date>.zip
#
# "slim": the LineageOS kernel without its large backports from newer kernels
# (BPF, SELinux/LSM, clone3). It carries only what crDroid 12 needs on 4.14.

set -e

# Version of this kernel and of the parts it carries
REVENIR_VER="${REVENIR_VER:-2.0}"
VARIANT="slim"
ANDROID_VER="A16"
# Names the KernelSU-Next manager release users have to install (UAPI 5).
# The kernel itself reports the tag of its checkout, v3.4.0-legacy.
KSUN_VER="3.4.2"

# KernelSU-Next: official legacy commit plus two patches: the file_wrapper
# reference fix from upstream and fewer routine log messages (partly from
# upstream, see the patch). Version (33314) and tag (v3.4.0-legacy) come from
# the git history of the checkout and are unchanged by the patches.
KSU_COMMIT="465490a26667ba4cf00b3be975a7e28e53978829"

DEFCONFIG="cepheus_defconfig"
KERNEL_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="${OUT_DIR:-$KERNEL_DIR/out}"
# AnyKernel3 template (tools/, META-INF/), not part of this repo. Its
# anykernel.sh is replaced by anykernel/anykernel.sh from this repo.
ANYKERNEL_DIR="${ANYKERNEL_DIR:-$HOME/anykernel}"
ZIP_DIR="${ZIP_DIR:-$KERNEL_DIR/..}"
LLVM_BIN="${LLVM_BIN:-/usr/lib/llvm-19/bin}"

BUILD_DATE="${BUILD_DATE:-$(date +%Y%m%d)}"
ZIP_NAME="reVeniR-${REVENIR_VER}-${VARIANT}-cepheus-${ANDROID_VER}-KSUN-${KSUN_VER}-${BUILD_DATE}.zip"
KERNEL_STRING="reVeniR ${REVENIR_VER} ${VARIANT} - Xiaomi Mi 9 (cepheus), Android 16, LineageOS 4.14 base, KernelSU-Next legacy 33314 (use manager ${KSUN_VER})"

export PATH="$LLVM_BIN:$PATH"

# The kernel version (uname) stays neutral: 4.14.357-openela-perf, built by
# build-user@build-host. Only the kernel log names the build, in one line at
# boot ("reVeniR 2.0-slim-<commit>"), which apps cannot read.
REVENIR_BUILD="${REVENIR_VER}-${VARIANT}-$(git -C "$KERNEL_DIR" rev-parse --short=10 HEAD 2>/dev/null || echo local)"

# The dtc in the 4.14 tree cannot parse the xiaomi overlay sources. A LineageOS
# build passes its own dtc for the same reason; use the one of the system.
DTC_EXT="${DTC_EXT:-$(command -v dtc || true)}"
[ -n "$DTC_EXT" ] || { echo "dtc not found; install device-tree-compiler"; exit 1; }

MAKE_ARGS=(
	-j"$(nproc)"
	O="$OUT_DIR"
	ARCH=arm64
	SUBARCH=arm64
	LLVM=1
	LLVM_IAS=1
	CROSS_COMPILE=aarch64-linux-gnu-
	CROSS_COMPILE_ARM32=arm-linux-gnueabi-
	KBUILD_BUILD_USER="${KBUILD_BUILD_USER:-build-user}"
	KBUILD_BUILD_HOST="${KBUILD_BUILD_HOST:-build-host}"
	REVENIR_BUILD="$REVENIR_BUILD"
	DTC_EXT="$DTC_EXT"
)

cd "$KERNEL_DIR"

# KernelSU-Next: official legacy commit
if [ ! -f KernelSU-Next/kernel/Kbuild ]; then
	echo "-- fetching KernelSU-Next $KSU_COMMIT"
	rm -rf KernelSU-Next
	git clone https://github.com/KernelSU-Next/KernelSU-Next.git KernelSU-Next
	git -C KernelSU-Next checkout -q "$KSU_COMMIT"
fi
# An existing checkout is reused, so make sure it is the expected commit
if [ "$(git -C KernelSU-Next rev-parse HEAD 2>/dev/null)" != "$KSU_COMMIT" ]; then
	echo "KernelSU-Next is not at $KSU_COMMIT; remove KernelSU-Next/ and run again"
	exit 1
fi
# Patches applied on top of the pinned commit, in order. Each is applied only
# if it is not applied yet; a checkout that neither matches nor accepts a patch
# is treated as modified, and the build stops instead of changing it.
KSU_PATCHES=(KernelSU-Next-file-wrapper-leak.patch KernelSU-Next-quiet-logs.patch)
for P in "${KSU_PATCHES[@]}"; do
	if git -C KernelSU-Next apply -R --check -p1 "$KERNEL_DIR/$P" 2>/dev/null; then
		: # already applied
	elif git -C KernelSU-Next apply --check -p1 "$KERNEL_DIR/$P" 2>/dev/null; then
		echo "-- applying $P"
		git -C KernelSU-Next apply -p1 "$KERNEL_DIR/$P"
	else
		echo "KernelSU-Next: $P neither applies nor is already applied;"
		echo "the checkout looks modified. remove KernelSU-Next/ and run again"
		exit 1
	fi
done
# Refuse a non-reproducible build: tracked changes must stay within the files
# these patches touch. Untracked files are left untouched, never cleaned.
ksu_allowed=$(for P in "${KSU_PATCHES[@]}"; do git -C KernelSU-Next apply --numstat -p1 "$KERNEL_DIR/$P"; done | awk '{print $3}' | sort -u)
ksu_modified=$( { git -C KernelSU-Next diff --name-only; git -C KernelSU-Next diff --cached --name-only; } | sort -u )
ksu_unexpected=$(comm -23 <(printf '%s\n' "$ksu_modified") <(printf '%s\n' "$ksu_allowed") | sed '/^$/d')
if [ -n "$ksu_unexpected" ]; then
	echo "KernelSU-Next has unexpected local changes:"
	printf '  %s\n' $ksu_unexpected
	echo "remove KernelSU-Next/ and run again"
	exit 1
fi
if [ "$1" = "clean" ]; then
	rm -rf "$OUT_DIR"
fi

START=$(date +%s)

make "${MAKE_ARGS[@]}" "$DEFCONFIG"
make "${MAKE_ARGS[@]}"
# A ROM build uses Image-dtb. The zip needs the compressed image: if the kernel
# on the phone is compressed (reVeniR 1.x), magiskboot would compress Image-dtb
# as a whole, including the appended dtbs, which the bootloader has to find.
make "${MAKE_ARGS[@]}" Image.gz-dtb

# The hooks and backports KernelSU-Next needs are in the tree, so its Kbuild
# should not have changed any kernel source. Say so if it did.
if ! git -C "$KERNEL_DIR" diff --quiet -- fs include security kernel; then
	echo "warning: the KernelSU-Next Kbuild changed kernel sources:"
	git -C "$KERNEL_DIR" diff --stat -- fs include security kernel
fi

IMAGE="$OUT_DIR/arch/arm64/boot/Image.gz-dtb"
DTBO_SRC="$OUT_DIR/arch/arm64/boot/dts/qcom/cepheus-sm8150-overlay.dtbo"
DTBO_IMG="$OUT_DIR/dtbo.img"
[ -f "$IMAGE" ] || { echo "build failed: $IMAGE missing"; exit 1; }
[ -f "$DTBO_SRC" ] || { echo "build failed: $DTBO_SRC missing"; exit 1; }

# dtbo.img as the Android build packs it (BOARD_KERNEL_PAGESIZE 4096)
python3 scripts/mkdtboimg.py create "$DTBO_IMG" --page_size=4096 "$DTBO_SRC"
echo "-- dtbo.img: $(stat -c %s "$DTBO_IMG") bytes, sha256 $(sha256sum "$DTBO_IMG" | cut -d' ' -f1)"

if [ -d "$ANYKERNEL_DIR/tools" ]; then
	STAGE="$OUT_DIR/anykernel"
	rm -rf "$STAGE"
	mkdir -p "$STAGE"
	(cd "$ANYKERNEL_DIR" && tar --exclude=.git --exclude='*.zip' \
		--exclude='Image*' --exclude='dtbo*' -cf - .) | tar -xf - -C "$STAGE"
	sed "s|@KERNEL_STRING@|$KERNEL_STRING|" anykernel/anykernel.sh > "$STAGE/anykernel.sh"
	cp "$IMAGE" "$STAGE/Image.gz-dtb"
	cp "$DTBO_IMG" "$STAGE/dtbo.img"
	rm -f "$ZIP_DIR/$ZIP_NAME"
	(cd "$STAGE" && zip -r9 "$ZIP_DIR/$ZIP_NAME" .)
	echo "-- $ZIP_DIR/$ZIP_NAME"
else
	echo "-- no AnyKernel3 template in $ANYKERNEL_DIR, images only:"
	echo "   $IMAGE"
	echo "   $DTBO_IMG"
fi

END=$(date +%s)
echo "### build completed in $(((END - START) / 60)) min $(((END - START) % 60)) s"
