# Changelog

## pipa 4.19.325-r3

- Reproducible build metadata, output paths, 32-bit vDSO and embedded headers archive.
- Fixed DTB and DTBO discovery for an out-of-tree Image build.
- Preserved the r2 configuration, built-in driver list and exported-symbol CRCs.

## pipa 4.19.325-r2

- Built Bluetooth UART and the ten previously separate drivers into the kernel.
- Added packaging with the original HyperOS ramdisk.
- Kept the scoped Polly profile and existing runtime settings.

## pipa 4.19.325-r1

- Adopted the pipa release name, fixed driver build warnings and corrected ZRAM compressor reporting.
- Retained the CIP 137 baseline and Clang/LLD 21.1.8 with ThinLTO.
