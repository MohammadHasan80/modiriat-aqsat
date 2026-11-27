#!/usr/bin/env bash
# ساخت APK برای مدیریت اقساط
# استفاده: bash scripts/build.sh [release|debug|split]
set -euo pipefail

MODE="${1:-release}"

case "$MODE" in
  release)
    flutter pub get
    flutter build apk --release
    echo ""
    echo "خروجی: build/app/outputs/flutter-apk/app-release.apk"
    ;;
  split)
    flutter pub get
    flutter build apk --release --split-per-abi
    echo ""
    echo "خروجی‌ها: build/app/outputs/flutter-apk/app-*-release.apk"
    ;;
  debug)
    flutter pub get
    flutter build apk --debug
    echo ""
    echo "خروجی: build/app/outputs/flutter-apk/app-debug.apk"
    ;;
  *)
    echo "حالت نامعتبر. از release | split | debug استفاده کنید."
    exit 1
    ;;
esac
