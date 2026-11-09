#!/usr/bin/env bash
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

echo "==> Running DaywellCore unit and integration tests (swift test)..."
SWIFTPM_MODULECACHE_OVERRIDE=/tmp/swiftpm-module-cache \
  swift test \
  --disable-sandbox \
  --cache-path /tmp/swiftpm-cache \
  -Xswiftc -module-cache-path \
  -Xswiftc /tmp/clang-module-cache \
  -Xswiftc -warnings-as-errors

echo "==> Generating Daywell.xcodeproj via XcodeGen..."
xcodegen generate

SIMULATOR_NAME="${DAYWELL_SIMULATOR_NAME:-iPhone 18 Pro}"
DERIVED_DATA_PATH="${DAYWELL_DERIVED_DATA_PATH:-/tmp/daywell-derived}"
echo "==> Running Xcode build and UI tests on simulator (${SIMULATOR_NAME})..."
SWIFTPM_MODULECACHE_OVERRIDE=/tmp/swiftpm-module-cache \
  xcodebuild test \
  -IDEPackageSupportDisableManifestSandbox=YES \
  -project Daywell.xcodeproj \
  -scheme Daywell \
  -destination "platform=iOS Simulator,name=${SIMULATOR_NAME}" \
  -derivedDataPath "${DERIVED_DATA_PATH}" \
  CLANG_MODULE_CACHE_PATH=/tmp/clang-module-cache \
  OTHER_SWIFT_FLAGS='$(inherited) -disable-sandbox' \
  ARCHS=arm64 \
  ONLY_ACTIVE_ARCH=YES
