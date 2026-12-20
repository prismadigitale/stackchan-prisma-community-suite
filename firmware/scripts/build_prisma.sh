#!/usr/bin/env bash
# Build StackChan Prisma Community Suite 1.6.2 (ESP-IDF 6.1, target esp32s3).
# Run from firmware/ with ESP-IDF exported:
#   source /path/to/esp-idf/export.sh
set -euo pipefail
cd "$(dirname "$0")/.."

python3 fetch_repos.py

if [ ! -d managed_components/78__esp-ml307 ]; then
  idf.py set-target esp32s3
fi
if [ -d managed_components/78__esp-ml307 ] && [ ! -f managed_components/78__esp-ml307/.prisma_patched ]; then
  if patch -d managed_components/78__esp-ml307 -p1 -R --dry-run --silent < patches/78__esp-ml307.patch >/dev/null 2>&1; then
    echo "78__esp-ml307 patch already applied"
  else
    patch -d managed_components/78__esp-ml307 -p1 < patches/78__esp-ml307.patch
  fi
  touch managed_components/78__esp-ml307/.prisma_patched
fi
if [ ! -d managed_components ]; then
  idf.py set-target esp32s3
fi

rm -f sdkconfig sdkconfig.old
idf.py set-target esp32s3
idf.py build
idf.py merge-bin -o stackchan-community-suite-merged.bin
echo "Built: firmware/build/stack-chan.bin and firmware/build/stackchan-community-suite-merged.bin"
