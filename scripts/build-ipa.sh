#!/usr/bin/env bash
# Build an unsigned IPA on macOS with Xcode installed.
# The resulting IPA must be re-signed before installation
# (Xcode + Apple ID, AltStore/SideStore, or an Apple Developer certificate).
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "错误：未找到 xcodebuild。IPA 只能在装有 Xcode 的 macOS 上编译。" >&2
  exit 1
fi

BUILD_DIR="${BUILD_DIR:-$PWD/build}"
ARCHIVE_PATH="$BUILD_DIR/ZhishengWeather.xcarchive"
IPA_PATH="$BUILD_DIR/ZhishengWeather-unsigned.ipa"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR/Payload"

xcodebuild \
  -project ZhishengWeather.xcodeproj \
  -scheme ZhishengWeather \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE_PATH" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  archive

APP_PATH="$(find "$ARCHIVE_PATH/Products/Applications" -maxdepth 1 -name '*.app' | head -n 1)"
if [ -z "$APP_PATH" ]; then
  echo "错误：归档中没有找到 .app" >&2
  exit 1
fi

cp -R "$APP_PATH" "$BUILD_DIR/Payload/"
(
  cd "$BUILD_DIR"
  /usr/bin/zip -qry "$IPA_PATH" Payload
)

echo "未签名 IPA 已生成：$IPA_PATH"
echo "安装前需要用你的 Apple ID / 开发者证书重新签名。"
