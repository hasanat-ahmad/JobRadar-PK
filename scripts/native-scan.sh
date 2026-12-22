#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/.local:$PATH"
case "${1:-all}" in
  android|ios|all) ;;
  *) echo "Usage: $0 [android|ios|all]" >&2; exit 2 ;;
esac
if [[ ${1:-all} != ios ]]; then
  (cd mobile/android && ./gradlew -q --no-configuration-cache -I ../../scripts/android-dependencies.gradle :app:reportReleaseDependencies)
  osv-scanner scan source -L mobile/build/security/gradle.lockfile
fi
if [[ ${1:-all} != android ]]; then
  swift=mobile/ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved
  project=mobile/ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved
  if [[ ! -s "$swift" ]]; then
    swift="$project"
  elif [[ -s "$project" ]] && ! cmp -s "$project" "$swift"; then
    echo 'Resolve the conflicting Swift package locks before scanning.' >&2
    exit 1
  fi
  test -s "$swift" || { echo 'Resolve the iOS Swift packages with Xcode first.' >&2; exit 1; }
  osv-scanner scan source -L "$swift"
fi
