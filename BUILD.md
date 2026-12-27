# Build pipa r3

Build on Ubuntu 24.04 or WSL 2 on a case-sensitive Linux filesystem. Required tools include Clang and LLD 21.1.8, LLVM binutils, the AArch64 GNU cross-binutils, GNU Make, GCC and common host build dependencies.

```bash
sudo apt install git build-essential clang-21 llvm-21 lld-21 \
  binutils-aarch64-linux-gnu bc bison flex cpio kmod python3 xz-utils \
  libssl-dev libelf-dev rsync device-tree-compiler
SOURCE_DATE_EPOCH=1798399087 bash pipa-build/scripts/build.sh "$PWD" "$HOME/build/pipa-r3"
```

Set LLVM_BIN if your compiler is installed outside /usr/lib/llvm-21/bin. Use an empty output directory. Use the explicit epoch above when reproducing the tested r3 artifacts from the release checkout or source archive. The tested kernel and build scripts are from commit `1e98d1477bd4b15719caef334cf65a745029705e`. The release documentation commit preserves those build inputs.

The verified build used Clang/LLD 21.1.8 and GNU binutils 2.42. Reproducibility was checked in two output directories with the same source checkout and host toolchain. See the accompanying build information for the exact commit and epoch.
