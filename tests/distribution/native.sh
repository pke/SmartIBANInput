#!/bin/sh
set -eu
cd build/distribution
cp ../../tests/distribution/main.* ../../tests/distribution/Standalone.dpr .
for lang in c c++ objective-c; do
  case "$lang" in
    c++) compiler=clang++; std=c++17 ;;
    *) compiler=clang; std=c11 ;;
  esac
  "$compiler" -Wall -Wextra -Werror -pedantic -x "$lang" -std="$std" main.c -o check-c
  ./check-c
  echo "$lang passed"
done
rustc --edition 2021 main.rs -o check-rust
./check-rust
echo "Rust passed"
# FPCFLAGS supports relocated Free Pascal installations.
fpc ${FPCFLAGS:-} -B -Mdelphi -Cr -Co Standalone.dpr
./Standalone
echo "Pascal passed"
for file in SmartIBAN*.swift; do
  swiftc -swift-version 6 "$file" main.swift -o check-swift
  ./check-swift < vectors.tsv
  case "$file" in
    SmartIBANField.swift|SmartIBANTextField.swift)
      xcrun swiftc -swift-version 6 -typecheck -target arm64-apple-ios16.0 -sdk "$(xcrun --sdk iphoneos --show-sdk-path)" "$file" ;;
  esac
  echo "$file passed"
done
