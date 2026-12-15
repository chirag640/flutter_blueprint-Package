#!/usr/bin/env bash
# Quality gate verification script for flutter_blueprint (Dart CLI package).
# Runs dependency resolution, formatting check, static analysis, tests,
# and pub.dev publish dry-run validation.
set -euo pipefail

if ! command -v dart >/dev/null 2>&1; then
  echo "ERROR: 'dart' executable not found in PATH. Install Dart SDK >=3.5.0 <4.0.0." >&2
  exit 127
fi

echo "[1/5] Checking Dart SDK version..."
dart --version

echo "[2/5] Installing dependencies (dart pub get)..."
dart pub get

echo "[3/5] Verifying code formatting..."
dart format --output=none --set-exit-if-changed .

echo "[4/5] Running static analyzer..."
dart analyze

echo "[5/5] Running tests & publish dry-run..."
dart test
dart pub publish --dry-run

echo "All quality gates passed."
