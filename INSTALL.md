# Temporary boot and recovery

This procedure applies to an already unlocked Xiaomi Pad 6 running Global HyperOS OS2.0.16.0.UMZMIXM. Keep a known-good boot backup and verify the checksum of the test image first. The local packaging command requires the original boot.img from that firmware.

```bash
python3 pipa-build/scripts/repack-test-boot.py /path/to/stock/boot.img \
  "$HOME/build/pipa-r3" pipa-4.19.325-r3-boot.img --stock-ramdisk
adb reboot bootloader
fastboot devices
fastboot boot pipa-4.19.325-r3-boot.img
```

Check Android startup, the kernel release and the device functions you rely on. A temporary boot leaves the installed boot partition intact. Reboot to return to the installed kernel. If Android does not start and the device is unresponsive, use the hardware power button to restart it.
