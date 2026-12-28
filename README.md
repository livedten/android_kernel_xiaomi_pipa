# pipa — Xiaomi Pad 6 kernel

pipa targets the Xiaomi Pad 6 (pipa) running Global HyperOS OS2.0.16.0.UMZMIXM (Android 14). The current kernel version is **4.19.325-pipa-r7**, based on Linux 4.19.325 and CIP 137.

## Highlights

- r7 propagates F2FS checkpoint re-enable errors and fixes extent precaching. It includes the Netfilter TTL and IPv6 hop-limit targets.
- r6 adds built-in CH340/CH341, CP210x and FTDI USB serial drivers and rechecks the Wi-Fi PCIe link before requesting a firmware crash dump.
- r5 disables default debug logging for the built-in Awinic amplifier driver on pipa. Dynamic debug remains available, and error reporting and amplifier protection are unchanged.
- The release packaging script checks that the raw Image matches the kernel in boot.img and generates SHA256SUMS.txt.
- r4 adds built-in USB Attached SCSI for compatible USB–SATA and USB–NVMe enclosures.
- r4 lets cpuset reapply an unchanged CPU mask to a performance-critical task, addressing the SurfaceFlinger warning seen at startup. The policy still restricts changes to the task's CPU mask.
- Qualcomm GENI UART, Wi-Fi QCA6390, exFAT, rmnet and the other drivers previously loaded through Magisk are built into the kernel. Bluetooth uses the original HyperOS service.
- Clang and LLD 21.1.8 build the kernel with ThinLTO. Polly is scoped to one Zstandard compression function. KASLR and RELR remain enabled.
- Multi-Gen LRU, LZ4 for ZRAM, UFS WriteBooster, the TEO idle governor and power-efficient workqueues remain enabled. TCP CUBIC is the default, with BBR available.
- r3 normalizes build metadata, output paths and the embedded headers archive. It also fixes DTB/DTBO discovery during a plain Image build.

## Branches and images

- The default branch, `pipa-hyperos2-cip137`, tracks the current standalone kernel. [r7 release](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/v4.19.325-r7) / [r6 release](https://github.com/livedten/android_kernel_xiaomi_pipa/releases/tag/v4.19.325-r6) / [r5 release](https://github.com/livedten/android_kernel_xiaomi_pipa/releases/tag/v4.19.325-r5) / [r4 release](https://github.com/livedten/android_kernel_xiaomi_pipa/releases/tag/v4.19.325-r4) · [r3 release](https://github.com/livedten/android_kernel_xiaomi_pipa/releases/tag/v4.19.325-r3)
- [Standalone r2 source](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/a51018d28c6bf8fc0f45b5814e4dddd11775fd47)
- [Historical CIP 136 branch](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-4.19.325)
- The standalone image combines the built kernel with the original HyperOS ramdisk. An installation with Magisk may use the same kernel for optional root.

## Build and package

Use Ubuntu 24.04 or WSL 2, Clang and LLD 21.1.8, LLVM utilities, the AArch64 GNU cross-binutils, and the dependencies listed in [BUILD.md](BUILD.md). Package the kernel locally using the boot.img from your own copy of the exact supported HyperOS firmware. See [INSTALL.md](INSTALL.md) for a temporary boot and recovery.

## Verification and limitations

The r7 Magisk 31.1 image completed a temporary boot and an installed boot from slot A. ADB confirmed SELinux Enforcing, a writable F2FS /data mount, and registration of the TTL and HL targets. F2FS checkpoint error handling has not been exercised on hardware. The standalone r7 image has been checked against the raw kernel Image.
A clean r5 build produced the standalone boot image and raw kernel Image. The two artifacts contain the same kernel.

The Magisk 31.1 variant of r5 completed a temporary boot and then booted from the installed boot_a partition on the test tablet. ADB confirmed root, SELinux Enforcing, and that four previously noisy Awinic debug sites were disabled after reboot. The standalone r5 image and audio playback have yet to be verified on hardware.

For the earlier r3 reproducibility checks, see the [r3 release notes](https://github.com/livedten/android_kernel_xiaomi_pipa/releases/tag/v4.19.325-r3).

## Credits and license

The tree derives from [utziacre/android_kernel_xiaomi_pipa](https://github.com/utziacre/android_kernel_xiaomi_pipa), with device sources from [Xiaomi](https://github.com/MiCode/Xiaomi_Kernel_OpenSource) and maintenance patches from the [Civil Infrastructure Platform](https://git.kernel.org/pub/scm/linux/kernel/git/cip/linux-cip.git/). Original authorship and license notices are retained. The kernel tree license is in [COPYING](COPYING).
