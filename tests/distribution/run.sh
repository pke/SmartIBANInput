#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
npm run generate
node tests/distribution/prepare.mjs
node_modules/.bin/tsc --strict --skipLibCheck --target ES2022 --module nodenext --experimentalDecorators --noEmit dist/*.ts dist/*.tsx js/*.ts
node --test tests/distribution/web.mjs
node --test build/distribution/web/ui.test.js
sh tests/distribution/native.sh
sh tests/distribution/delphi/run.sh
./gradlew -p build/distribution/android :SmartIBAN:test :SmartIBANField:testDebugUnitTest :SmartIBANEditText:testDebugUnitTest :NativeIbanField:testDebugUnitTest
