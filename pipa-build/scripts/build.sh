#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

if [[ $# -ne 2 ]]; then
    printf 'Usage: %s <patched-kernel-source> <output-directory>\n' "$0" >&2
    exit 2
fi

source_dir=$(realpath "$1")
output_dir=$(realpath -m "$2")
export PATH="${LLVM_BIN:-/usr/lib/llvm-18/bin}:$PATH"

if [[ -e "$output_dir/.config" ]]; then
    printf 'Use a new output directory to avoid replacing an existing configuration: %s\n' "$output_dir" >&2
    exit 2
fi

cd "$source_dir"
mkdir -p "$output_dir"
make_args=(O="$output_dir" ARCH=arm64 LLVM=1 CROSS_COMPILE=aarch64-linux-gnu-)
thinlto="${PIPA_THINLTO:-0}"
local_version=
if [[ "${PIPA_POLLY:-0}" == 1 ]]; then
    thinlto=1
    local_version=-polly
    make_args+=(PIPA_POLLY=1)
elif [[ "$thinlto" == 1 ]]; then
    local_version=-thinlto
fi
if [[ -n "$local_version" ]]; then
    make_args+=(LOCALVERSION="$local_version")
fi

make "${make_args[@]}" vendor/pipa_stock_defconfig
scripts/config --file "$output_dir/.config" \
    --module QCA_CLD_WLAN --set-str QCA_CLD_WLAN_PROFILE qca6390 --module EXFAT_FS
if [[ "$thinlto" == 1 ]]; then
    scripts/config --file "$output_dir/.config" --disable LTO_NONE --enable LTO_CLANG --enable THINLTO
fi
make "${make_args[@]}" olddefconfig

grep -Fx 'CONFIG_MACH_XIAOMI_PIPA=y' "$output_dir/.config"
grep -Fx 'CONFIG_CNSS_QCA6390=y' "$output_dir/.config"
grep -Fx 'CONFIG_QCA_CLD_WLAN=m' "$output_dir/.config"
grep -Fx 'CONFIG_QCA_CLD_WLAN_PROFILE="qca6390"' "$output_dir/.config"
grep -Fx 'CONFIG_EXFAT_FS=m' "$output_dir/.config"
grep -Fx 'CONFIG_MODVERSIONS=y' "$output_dir/.config"
if [[ "$thinlto" == 1 ]]; then
    grep -Fx 'CONFIG_LTO_CLANG=y' "$output_dir/.config"
    grep -Fx 'CONFIG_THINLTO=y' "$output_dir/.config"
else
    grep -Fx 'CONFIG_LTO_NONE=y' "$output_dir/.config"
fi
grep -Fx 'CONFIG_SCSI_UFS_PIPA_WRITEBOOSTER=y' "$output_dir/.config"
grep -Fx 'CONFIG_LRU_GEN=y' "$output_dir/.config"
grep -Fx 'CONFIG_LRU_GEN_ENABLED=y' "$output_dir/.config"
grep -Fx 'CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y' "$output_dir/.config"
grep -Fx 'CONFIG_CPU_IDLE_GOV_TEO=y' "$output_dir/.config"
grep -Fx 'CONFIG_TCP_CONG_BBR=y' "$output_dir/.config"
grep -Fx 'CONFIG_DEFAULT_TCP_CONG="cubic"' "$output_dir/.config"
grep -Fx 'CONFIG_NET_SCH_FQ=y' "$output_dir/.config"
if grep -Eq '^CONFIG_KSU=[ym]$' "$output_dir/.config"; then
    printf 'The build configuration unexpectedly enabled KernelSU.\n' >&2
    exit 1
fi

make -j"${JOBS:-$(nproc)}" "${make_args[@]}" Image modules
