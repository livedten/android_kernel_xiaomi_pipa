# Build pipa r4

Build on Ubuntu 24.04 or WSL 2 on a case-sensitive Linux filesystem. Required tools include Clang and LLD 21.1.8, LLVM binutils, the AArch64 GNU cross-binutils, GNU Make, GCC and common host build dependencies.

```bash
sudo apt install git build-essential clang-21 llvm-21 lld-21 \
  binutils-aarch64-linux-gnu bc bison flex cpio kmod python3 xz-utils \
  libssl-dev libelf-dev rsync device-tree-compiler
SOURCE_DATE_EPOCH=1798401556 bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-r4"
```

Set LLVM_BIN if your compiler is installed outside /usr/lib/llvm-21/bin. Use an empty output directory. Use the explicit epoch above when reproducing the r4 artifacts from the release checkout.

The local r4 build used Clang/LLD 21.1.8. For the r3 build instructions and its two-build reproducibility check, see [BUILD.md at the r3 tag](https://github.com/livedten/android_kernel_xiaomi_pipa/blob/v4.19.325-r3/BUILD.md).
