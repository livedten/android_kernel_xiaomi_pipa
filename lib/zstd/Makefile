obj-$(CONFIG_ZSTD_COMPRESS) += zstd_compress.o
obj-$(CONFIG_ZSTD_DECOMPRESS) += zstd_decompress.o

ccflags-y += -O3

# Optimise the compression loop in a native object before the ThinLTO link.
ifeq ($(CONFIG_MACH_XIAOMI_PIPA)$(CONFIG_THINLTO)$(PIPA_POLLY_ZSTD_NATIVE),yy1)
CFLAGS_compress.o += $(DISABLE_LTO) -mllvm -polly -mllvm -polly-only-func=ZSTD_compressStream_generic
endif

zstd_compress-y := fse_compress.o huf_compress.o compress.o \
		   entropy_common.o fse_decompress.o zstd_common.o
zstd_decompress-y := huf_decompress.o decompress.o \
		     entropy_common.o fse_decompress.o zstd_common.o
