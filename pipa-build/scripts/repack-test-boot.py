#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
import argparse
import gzip
import os
from pathlib import Path
import stat
import struct
import subprocess
import tempfile


PAGE = 4096
GKI_HEADER_SIZE = 1580
MODULES = (
    "drivers/char/rdbg.ko",
    "drivers/soc/qcom/llcc_perfmon.ko",
    "drivers/video/backlight/lcd.ko",
    "drivers/media/usb/gspca/gspca_main.ko",
    "drivers/media/platform/msm/dvb/adapter/mpq-adapter.ko",
    "drivers/media/platform/msm/dvb/demux/mpq-dmx-hw-plugin.ko",
    "fs/exfat/exfat.ko",
    "techpack/data/drivers/rmnet/perf/rmnet_perf.ko",
    "techpack/data/drivers/rmnet/shs/rmnet_shs.ko",
    "drivers/staging/qcacld-3.0/wlan.ko",
)


def align(size, step=4):
    return (size + step - 1) // step * step


def cpio_entries(raw):
    pos = 0
    while pos + 110 <= len(raw):
        if raw[pos:pos + 6] != b"070701":
            raise ValueError(f"Unsupported cpio header at byte {pos}")
        fields = tuple(int(raw[pos + 6 + i * 8:pos + 14 + i * 8], 16) for i in range(13))
        name_end = pos + 110 + fields[11]
        name = raw[pos + 110:name_end - 1].decode()
        start = align(name_end)
        end = start + fields[6]
        if raw[name_end - 1:name_end] != b"\0" or end > len(raw):
            raise ValueError(f"Invalid cpio entry: {name}")
        yield name, fields[0], raw[start:end], pos
        if name == "TRAILER!!!":
            if any(raw[align(end):]):
                raise ValueError("Extra cpio content after the trailer")
            return
        pos = align(end)
    raise ValueError("Missing cpio trailer")


def cpio_file(name, data, inode):
    path = name.encode() + b"\0"
    fields = (inode, stat.S_IFREG | 0o644, 0, 0, 1, 0, len(data), 0, 0, 0, 0, len(path), 0)
    header = b"070701" + b"".join(f"{field:08x}".encode() for field in fields) + path
    return header.ljust(align(len(header)), b"\0") + data.ljust(align(len(data)), b"\0")


def module_files(build_dir, strip_cmd):
    exports = {}
    for row in (build_dir / "Module.symvers").read_text().splitlines():
        crc, name, *_ = row.split()
        exports.setdefault(name, set()).add(int(crc, 16))
    release = (build_dir / "include/config/kernel.release").read_text().strip()
    reference = "${MAGISKTMP}"
    commands = ["on post-fs-data"]
    files = {}

    with tempfile.TemporaryDirectory() as work_dir:
        for module in MODULES:
            name = "pipa-" + Path(module).name
            stripped = Path(work_dir) / name
            subprocess.run([strip_cmd, "--strip-debug", "-o", stripped, build_dir / module], check=True)
            vermagic = subprocess.check_output(["modinfo", "-F", "vermagic", stripped], text=True).split()
            if not vermagic or vermagic[0] != release or "modversions" not in vermagic:
                raise ValueError(f"Unexpected module version: {module}")
            records = subprocess.check_output(["modprobe", "--show-modversions", stripped], text=True)
            versions = {symbol: int(crc, 16) for crc, symbol in map(str.split, records.splitlines())}
            if "module_layout" not in versions or any(
                crc not in exports.get(symbol, ()) for symbol, crc in versions.items()
            ):
                raise ValueError(f"Incompatible module ABI: {module}")
            files["overlay.d/sbin/" + name] = stripped.read_bytes()
            commands.append(f"    exec u:r:magisk:s0 root root -- /system/bin/insmod {reference}/{name}")

    files["overlay.d/pipa-kernel-modules.rc"] = ("\n".join(commands) + "\n").encode()
    return files


def repack(stock, kernel, additions):
    if len(stock) < PAGE or stock[:8] != b"ANDROID!":
        raise ValueError("Expected an Android boot image")
    old_kernel_size, old_ramdisk_size, _, header_size = struct.unpack_from("<4I", stock, 8)
    version = struct.unpack_from("<I", stock, 40)[0]
    if version != 3 or header_size != GKI_HEADER_SIZE or not old_kernel_size or not old_ramdisk_size:
        raise ValueError("Expected a populated Android boot image v3")
    if kernel[56:60] != b"ARMd":
        raise ValueError("Expected an uncompressed ARM64 kernel Image")

    start = PAGE + align(old_kernel_size, PAGE)
    ramdisk_end = start + old_ramdisk_size
    if ramdisk_end > len(stock):
        raise ValueError("Truncated boot image")
    ramdisk = stock[start:ramdisk_end]
    raw = gzip.decompress(ramdisk)
    if additions is None:
        if any(marker in raw for marker in (b".backup/.magisk", b"magiskinit", b"overlay.d/pipa-kernel-modules.rc")):
            raise ValueError("Expected the original HyperOS ramdisk without Magisk")
    else:
        ramdisk = append_magisk_modules(raw, additions)
    header = bytearray(stock[:PAGE])
    struct.pack_into("<II", header, 8, len(kernel), len(ramdisk))
    return bytes(header) + kernel.ljust(align(len(kernel), PAGE), b"\0") + ramdisk.ljust(align(len(ramdisk), PAGE), b"\0")


def append_magisk_modules(raw, additions):
    original = list(cpio_entries(raw))
    names = {name for name, *_ in original}
    if not {".backup/.magisk", "overlay.d", "overlay.d/sbin"} <= names:
        raise ValueError("Expected a stock image already patched with Magisk")
    if names.intersection(additions):
        raise ValueError("Ramdisk already contains this project's module files")

    inode = max(number for _, number, _, _ in original)
    trailer = original[-1][3]
    files = b"".join(cpio_file(name, data, inode + i) for i, (name, data) in enumerate(additions.items(), 1))
    updated = raw[:trailer] + files + raw[trailer:]
    written = {name: data for name, _, data, _ in cpio_entries(updated)}
    for name, data in additions.items():
        if written.get(name) != data:
            raise ValueError(f"Module or init entry was not written correctly: {name}")

    return gzip.compress(updated, compresslevel=5, mtime=0)


def main():
    parser = argparse.ArgumentParser(description="Build a RAM-boot image for Xiaomi Pad 6")
    parser.add_argument("stock_boot", type=Path)
    parser.add_argument("build_dir", type=Path)
    parser.add_argument("output", type=Path)
    llvm_bin = os.environ.get("LLVM_BIN")
    strip_tool = str(Path(llvm_bin) / "llvm-strip") if llvm_bin else "llvm-strip-21"
    parser.add_argument("--strip", default=strip_tool, help="path to llvm-strip")
    parser.add_argument("--stock-ramdisk", action="store_true", help="keep the original ramdisk and use built-in drivers")
    args = parser.parse_args()

    additions = None
    if args.stock_ramdisk:
        config = (args.build_dir / ".config").read_text().splitlines()
        if any(line.startswith("CONFIG_") and line.endswith("=m") for line in config):
            parser.error("--stock-ramdisk requires a build with no configured loadable modules")
    else:
        additions = module_files(args.build_dir, args.strip)
    kernel = (args.build_dir / "arch/arm64/boot/Image").read_bytes()
    image = repack(args.stock_boot.read_bytes(), kernel, additions)
    with args.output.open("xb") as output:
        output.write(image)
    print(f"{args.output}: {len(image)} bytes")


if __name__ == "__main__":
    main()
