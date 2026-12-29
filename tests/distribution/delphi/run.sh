#!/bin/sh
set -eu
node tests/distribution/delphi/prepare.mjs
for platform in VCL FMX; do
  (
    cd "build/distribution/mock/$platform"
    fpc ${FPCFLAGS:-} -B -Mdelphiunicode -Cr -Co "Test$platform.dpr"
    "./Test$platform"
    fpc ${FPCFLAGS:-} -B -Mdelphiunicode -Cr -Co "TestDemo$platform.dpr"
    "./TestDemo$platform"
  )
done
