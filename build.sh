#!/bin/bash
set -e; cd "$(dirname "$0")"; mkdir -p out
for A in "x86_64 10.14" "arm64 11.0"; do set -- $A
  clang -target $1-apple-macos$2 -fobjc-arc -fblocks -fobjc-exceptions -fexceptions -Os -Wall -Wno-objc-root-class -Wno-unused-value -c src/main.m -o out/$1.o
  ${LLD:-ld64.lld} -arch $1 -platform_version macos $2 11.3 -undefined dynamic_lookup -no_fixup_chains -headerpad 1000 $([ $1 = arm64 ] && echo -adhoc_codesign || echo -no_adhoc_codesign) -o out/$1 out/$1.o stub/{System,objc,CoreFoundation,Foundation,AppKit,QuartzCore,IOKit,ImageIO}.tbd
done
${LIPO:-llvm-lipo} -create out/x86_64 out/arm64 -output "out/Lost Island"
