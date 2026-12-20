#!/bin/bash
set -euo pipefail
src=work/src/linux-perpetua
obj=$PWD/work/kernel
stage=$PWD/work/kernel-root
mkdir -p "$obj"
export ARCH=arm64 LOCALVERSION='' KBUILD_BUILD_USER=builder KBUILD_BUILD_HOST=bonito
export KBUILD_BUILD_TIMESTAMP
KBUILD_BUILD_TIMESTAMP="$(git -C "$src" show -s --format=%cD HEAD)"
export KBUILD_BUILD_VERSION=1
export CROSS_COMPILE=${CROSS_COMPILE-aarch64-linux-gnu-}
kmake() {
    make -C "$src" O="$obj" -j"${JOBS:-$(nproc)}" "$@"
}

cp kernel/bonito.config "$obj/.config"
kmake olddefconfig
grep -qx CONFIG_DEBUG_INFO_BTF=y "$obj/.config" || { echo "Kernel BTF requires pahole 1.22 or later." >&2; exit 1; }
kmake Image.gz qcom/sdm670-google-bonito-sdc.dtb modules
release=$(cat "$obj/include/config/kernel.release")
[[ $release == 7.3.7-perpetua-bonito ]]
rm -rf "$stage"
kmake modules_install INSTALL_MOD_PATH="$stage" INSTALL_MOD_STRIP=1
modules=$stage/lib/modules/$release
rm -f "$modules/build" "$modules/source"
depmod -b "$stage" "$release"
