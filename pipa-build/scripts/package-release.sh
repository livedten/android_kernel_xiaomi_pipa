#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

if [[ $# -ne 3 ]]; then
    printf 'Usage: %s <stock-boot.img> <build-directory> <new-release-directory>\n' "$0" >&2
    exit 2
fi

script_dir=$(dirname "$(realpath "$0")")
stock_boot=$(realpath "$1")
build_dir=$(realpath "$2")
release_dir=$(realpath -m "$3")
release=$(cat "$build_dir/include/config/kernel.release")
if [[ ! "$release" =~ ^([0-9]+\.[0-9]+\.[0-9]+)-pipa-(r[0-9]+)$ ]]; then
    printf 'Unexpected kernel release: %s\n' "$release" >&2
    exit 1
fi
artifact="pipa-${BASH_REMATCH[1]}-${BASH_REMATCH[2]}"

if [[ -e "$release_dir" || -L "$release_dir" ]]; then
    printf 'Use a new release directory: %s\n' "$release_dir" >&2
    exit 1
fi

image="$build_dir/arch/arm64/boot/Image"
mkdir -- "$release_dir"
(
    cd "$release_dir"
    cp -- "$image" "$artifact-Image"
    python3 "$script_dir/repack-test-boot.py" "$stock_boot" "$build_dir" "$artifact-boot.img" --stock-ramdisk

    python3 - "$artifact-boot.img" "$artifact-Image" <<'PY'
from pathlib import Path
import struct
import sys

boot = Path(sys.argv[1]).read_bytes()
image = Path(sys.argv[2]).read_bytes()
kernel_size = struct.unpack_from("<I", boot, 8)[0]
if boot[:8] != b"ANDROID!" or kernel_size != len(image) or boot[4096:4096 + kernel_size] != image:
    raise SystemExit("Packaged boot image does not contain the release Image")
PY

    sha256sum "$artifact-boot.img" "$artifact-Image" > SHA256SUMS.txt
    sha256sum -c SHA256SUMS.txt
)
