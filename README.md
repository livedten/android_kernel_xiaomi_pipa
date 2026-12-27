# pipa — Xiaomi Pad 6 kernel

pipa targets the Xiaomi Pad 6 (pipa) running Global HyperOS OS2.0.16.0.UMZMIXM (Android 14). The current kernel release is **4.19.325-pipa-r4**, based on Linux 4.19.325 and CIP 137.

## Highlights

- r4 adds built-in USB Attached SCSI for compatible USB–SATA and USB–NVMe enclosures.
- r4 lets cpuset reapply an unchanged CPU mask to a performance-critical task, addressing the SurfaceFlinger warning seen at startup. The policy still restricts changes to the task's CPU mask.

- Qualcomm GENI UART, Wi-Fi QCA6390, exFAT, rmnet and the other drivers previously loaded through Magisk are built into the kernel. Bluetooth uses the original HyperOS service.
- Clang and LLD 21.1.8 build the kernel with ThinLTO. Polly is scoped to one Zstandard compression function. KASLR and RELR remain enabled.
- Multi-Gen LRU, LZ4 for ZRAM, UFS WriteBooster, the TEO idle governor and power-efficient workqueues remain enabled. TCP CUBIC is the default, with BBR available.
- r3 normalizes build metadata, output paths and the embedded headers archive. It also fixes DTB/DTBO discovery during a plain Image build.

## Branches and images

- The default branch, `pipa-hyperos2-cip137`, tracks the current standalone kernel. [r4 release](https://github.com/livedten/android_kernel_xiaomi_pipa/releases/tag/v4.19.325-r4) · [r3 release](https://github.com/livedten/android_kernel_xiaomi_pipa/releases/tag/v4.19.325-r3)
- [Standalone r2 source](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/a51018d28c6bf8fc0f45b5814e4dddd11775fd47)
- [Historical CIP 136 branch](https://github.com/livedten/android_kernel_xiaomi_pipa/tree/pipa-hyperos2-4.19.325)
- The standalone image combines the built kernel with the original HyperOS ramdisk. An installation with Magisk may use the same kernel for optional root.

## Build and package

Use Ubuntu 24.04 or WSL 2, Clang and LLD 21.1.8, LLVM utilities, the AArch64 GNU cross-binutils, and the dependencies listed in [BUILD.md](BUILD.md). Package the kernel locally using the boot.img from your own copy of the exact supported HyperOS firmware. See [INSTALL.md](INSTALL.md) for a temporary boot and recovery.

## Verification and limitations

A clean r4 build linked the UAS driver. The project owner confirmed that r4 boots and works on the tablet. No result from a dedicated UAS enclosure test has been recorded.

For r3, two independent clean output directories on the same host produced identical Image, vmlinux, configuration, symbol maps, built-in driver list and packaged boot image. The configuration, exported-symbol CRC file and built-in driver list also match the tested standalone r2 reference.

On the test tablet, Android finished booting r3 with SELinux Enforcing. ADB showed Bluetooth ON with no recorded crashes at the time of inspection, a Wi-Fi connection on 5280 MHz, four camera devices and an empty loaded-module list. Camera capture, long-duration battery and thermal behaviour, and a complete peripheral regression run were not independently verified. The boot-time cpuset warning was also observed on r3.

## Credits and license

The tree derives from [utziacre/android_kernel_xiaomi_pipa](https://github.com/utziacre/android_kernel_xiaomi_pipa), with device sources from [Xiaomi](https://github.com/MiCode/Xiaomi_Kernel_OpenSource) and maintenance patches from the [Civil Infrastructure Platform](https://git.kernel.org/pub/scm/linux/kernel/git/cip/linux-cip.git/). Original authorship and license notices are retained. The kernel tree license is in [COPYING](COPYING).
