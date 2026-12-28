#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

if [[ $# -ne 2 ]]; then
    printf 'Usage: %s <patched-kernel-source> <output-directory>\n' "$0" >&2
    exit 2
fi

source_dir=$(realpath "$1")
output_dir=$(realpath -m "$2")
export PATH="${LLVM_BIN:-/usr/lib/llvm-21/bin}:$PATH"

if ! clang --version | grep -q '^.*clang version 21\.' ||
   ! ld.lld --version | grep -q '^.*LLD 21\.'; then
    printf 'Clang and LLD 21 are required. Set LLVM_BIN to their bin directory.\n' >&2
    exit 2
fi

if [[ -e "$output_dir/.config" ]]; then
    printf 'Use a new output directory to avoid replacing an existing configuration: %s\n' "$output_dir" >&2
    exit 2
fi

cd "$source_dir"
export LC_ALL=C
source_epoch=${SOURCE_DATE_EPOCH:-$(git show -s --format=%ct HEAD)}
if [[ ! "$source_epoch" =~ ^[0-9]+$ ]]; then
    printf 'SOURCE_DATE_EPOCH must be a non-negative Unix timestamp.\n' >&2
    exit 2
fi
export SOURCE_DATE_EPOCH="$source_epoch"
export KBUILD_BUILD_TIMESTAMP="${KBUILD_BUILD_TIMESTAMP:-$(date -u -d "@$source_epoch" '+%a %b %e %T UTC %Y')}"
export KBUILD_BUILD_USER="${KBUILD_BUILD_USER:-pipa}"
export KBUILD_BUILD_HOST="${KBUILD_BUILD_HOST:-pipa}"
export KBUILD_BUILD_VERSION="${KBUILD_BUILD_VERSION:-1}"

debug_paths="-fdebug-compilation-dir=. -fdebug-prefix-map=$output_dir=/build/pipa"
export KCFLAGS="${KCFLAGS:+$KCFLAGS }$debug_paths"
export KAFLAGS="${KAFLAGS:+$KAFLAGS }$debug_paths"

mkdir -p "$output_dir"
make_args=(O="$output_dir" ARCH=arm64 LLVM=1 CROSS_COMPILE=aarch64-linux-gnu-)
export KBUILD_PIPA_REVISION=7
make_args+=(PIPA_POLLY_ZSTD_NATIVE=1 "CC_COMPAT=clang --target=arm-linux-gnueabi $debug_paths")

make "${make_args[@]}" vendor/pipa_stock_defconfig
# HyperOS must be able to boot with the original ramdisk and no module loader.
builtin_drivers=(
    MSM_RDBG USB_GSPCA DVB_MPQ DVB_MPQ_DEMUX LCD_CLASS_DEVICE
    QCA_CLD_WLAN QCOM_LLCC_PERFMON EXFAT_FS RMNET_PERF RMNET_SHS SERIAL_MSM_GENI
)
config="$output_dir/.config"
for driver in "${builtin_drivers[@]}"; do
    scripts/config --file "$config" --enable "$driver"
done
scripts/config --file "$config" --set-str QCA_CLD_WLAN_PROFILE qca6390 \
    --disable SERIAL_MSM_GENI_CONSOLE --disable LTO_NONE --enable LTO_CLANG --enable THINLTO
make "${make_args[@]}" olddefconfig

for driver in "${builtin_drivers[@]}"; do
    grep -Fx "CONFIG_$driver=y" "$config"
done
if grep -E '^CONFIG_[A-Z0-9_]+=m$|^CONFIG_(SERIAL_CORE_CONSOLE|SERIAL_MSM_GENI_CONSOLE|SERIAL_EARLYCON|CONSOLE_POLL)=y$' "$config"; then
    printf 'Standalone configuration unexpectedly enables a module or serial console.\n' >&2
    exit 1
fi

grep -Fx 'CONFIG_MACH_XIAOMI_PIPA=y' "$output_dir/.config"
grep -Fx 'CONFIG_CNSS_QCA6390=y' "$output_dir/.config"
grep -Fx 'CONFIG_QCA_CLD_WLAN_PROFILE="qca6390"' "$output_dir/.config"
grep -Fx 'CONFIG_MODVERSIONS=y' "$output_dir/.config"
grep -Fx 'CONFIG_LTO_CLANG=y' "$output_dir/.config"
grep -Fx 'CONFIG_THINLTO=y' "$output_dir/.config"
grep -Fx 'CONFIG_RANDOMIZE_BASE=y' "$output_dir/.config"
grep -Fx 'CONFIG_RELR=y' "$output_dir/.config"
grep -Fx 'CONFIG_LD_IS_LLD=y' "$output_dir/.config"
grep -Fx 'CONFIG_SCSI_UFS_PIPA_WRITEBOOSTER=y' "$output_dir/.config"
grep -Fx 'CONFIG_LRU_GEN=y' "$output_dir/.config"
grep -Fx 'CONFIG_LRU_GEN_ENABLED=y' "$output_dir/.config"
grep -Fx 'CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y' "$output_dir/.config"
grep -Fx 'CONFIG_CPU_IDLE_GOV_TEO=y' "$output_dir/.config"
grep -Fx 'CONFIG_TCP_CONG_BBR=y' "$output_dir/.config"
grep -Fx 'CONFIG_DEFAULT_TCP_CONG="cubic"' "$output_dir/.config"
grep -Fx 'CONFIG_NET_SCH_FQ=y' "$output_dir/.config"
grep -Fx 'CONFIG_NETFILTER_XT_TARGET_HL=y' "$config"
grep -Fx 'CONFIG_IP_NF_TARGET_TTL=y' "$config"
grep -Fx 'CONFIG_USB_UAS=y' "$output_dir/.config"
for driver in USB_SERIAL USB_SERIAL_CH341 USB_SERIAL_CP210X USB_SERIAL_FTDI_SIO; do
    grep -Fx "CONFIG_$driver=y" "$config"
done
if grep -Eq '^CONFIG_KSU=[ym]$' "$output_dir/.config"; then
    printf 'The build configuration unexpectedly enabled KernelSU.\n' >&2
    exit 1
fi

kernel_version=$(make -s --no-print-directory "${make_args[@]}" kernelversion)
make -j"${JOBS:-$(nproc)}" "${make_args[@]}" Image modules
grep -Fx "$kernel_version-pipa-r$KBUILD_PIPA_REVISION" "$output_dir/include/config/kernel.release"
