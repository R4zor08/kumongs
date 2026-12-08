#!/usr/bin/env bash
# Fail if likely signing secrets appear in tracked source (Phase 24).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

echo "== secret scan (tracked files) =="
FORBIDDEN_PATHS=(
  "flutter_app/android/key.properties"
  "flutter_app/android/local.properties"
)
for p in "${FORBIDDEN_PATHS[@]}"; do
  if git ls-files --error-unmatch "$p" >/dev/null 2>&1; then
    echo "FAIL: tracked secret path: $p"
    exit 1
  fi
done

HITS=$(git grep -nI -E '(storePassword|keyPassword)\s*=\s*[^$\s{].+' \
  -- ':!flutter_app/android/key.properties.example' \
  -- ':!flutter_app/docs/**' \
  -- ':!.github/**' \
  -- ':!flutter_app/android/app/build.gradle.kts' \
  -- ':!flutter_app/scripts/**' \
  || true)

FILTERED=$(echo "$HITS" | grep -vE 'YOUR_|keystoreProperties\[|secrets\.|getenv|Environment' || true)
FILTERED=$(echo "$FILTERED" | sed '/^\s*$/d' || true)

if [ -n "${FILTERED}" ]; then
  echo "FAIL: possible secret material in tracked files:"
  echo "$FILTERED"
  exit 1
fi

if git ls-files '*.jks' '*.keystore' | grep -q .; then
  echo "FAIL: keystore binary tracked by git"
  git ls-files '*.jks' '*.keystore'
  exit 1
fi

echo "PASS: no tracked signing credentials detected"
