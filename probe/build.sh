#!/bin/sh
set -e
cd "$(dirname "$0")"
T=${THEOS_BIN:-$HOME/theos/toolchain/linux/iphone/bin}
mkdir -p build
"$T/clang" --target=arm64-apple-ios12.0 -Wall -O2 -ffreestanding -U__nonnull -nostdlibinc \
  -c main.c -o build/main.o
"$T/ld" -arch arm64 -ios_version_min 12.0 -static -kext -Z -o build/a32probe build/main.o
