#!/bin/sh
# Public build (RELEASE, see src/main.asm): release/hero-beta.prg
set -e
cd "$(dirname "$0")/.."
mkdir -p build release
cd build
acme --msvc --maxerrors 99 -DRELEASE=1 -f cbm --cpu 6510 -I .. -I . \
  -r Hero-release.report -l Hero-release.labels -o ../release/hero-beta.prg ../src/main.asm
ls -l ../release/hero-beta.prg
