#!/usr/bin/env bash
#
# build-ipa.sh — 打一个未签名的 iOS IPA（和 .github/workflows/release.yml 里
# "Build unsigned iOS IPA" 那一步完全一致），用于 AltStore / SideStore / TrollStore
# 侧载，或自己再用证书重签。
#
# 只在 macOS + Xcode 上能跑：iOS 构建需要 iPhoneOS SDK，Linux/Windows 上没有。
# 需要 iOS 26 SDK（项目用了 iOS 26 的 API），即 Xcode 26 及以上。
#
# 用法（在仓库根目录）：
#   bash Scripts/build-ipa.sh
#
# 可覆盖的环境变量：
#   VERSION       版本号，写进 CFBundleShortVersionString（默认取最近 tag）
#   BUILD_NUMBER  构建号，写进 CFBundleVersion（默认 git 提交数）
#   CONFIG        Release（默认）或 Debug
#   OUT_DIR       产物目录，默认 dist
#   DERIVED       DerivedData 目录，默认 .build/ios-dd
#
# 产物：$OUT_DIR/Heartbeat-iOS-$VERSION.ipa

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

APP_NAME="Heartbeat"
SCHEME="Heartbeat"
WORKSPACE="ios/Heartbeat.xcworkspace"
CONFIG="${CONFIG:-Release}"
OUT_DIR="${OUT_DIR:-dist}"
DERIVED="${DERIVED:-$REPO_ROOT/.build/ios-dd}"

VERSION="${VERSION:-}"
if [ -z "$VERSION" ]; then
  # 没有 tag（浅克隆、或直接改代码打包）时退回 0.0.0，不让 set -e 把脚本带走。
  TAG="$(git describe --tags --abbrev=0 2>/dev/null || true)"
  VERSION="${TAG#v}"
  [ -n "$VERSION" ] || VERSION="0.0.0"
fi

BUILD_NUMBER="${BUILD_NUMBER:-}"
if [ -z "$BUILD_NUMBER" ]; then
  BUILD_NUMBER="$(git rev-list --count HEAD 2>/dev/null || true)"
  [ -n "$BUILD_NUMBER" ] || BUILD_NUMBER="1"
fi

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "error: 找不到 xcodebuild。iOS 构建只能在装好 Xcode 的 macOS 上做。" >&2
  echo "       想不经过本机出包，可以推 tag 用 .github/workflows/release.yml，" >&2
  echo "       或在 GitHub Actions 里手动跑 .github/workflows/ios-ipa.yml。" >&2
  exit 1
fi

# CarPlay 是受限 entitlement，默认关掉；配置脚本是幂等的。
bash Scripts/configure-ios.sh >/dev/null

echo "▸ ${APP_NAME} ${VERSION} (${BUILD_NUMBER}), config=${CONFIG}, destination=generic/platform=iOS"
xcodebuild \
  -workspace "$WORKSPACE" \
  -scheme "$SCHEME" \
  -configuration "$CONFIG" \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  MARKETING_VERSION="$VERSION" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  build

APP="$DERIVED/Build/Products/$CONFIG-iphoneos/$APP_NAME.app"
if [ ! -d "$APP" ]; then
  echo "error: 构建完成但找不到 $APP" >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
# 转成绝对路径：下面要在 $STAGE 里跑 zip，相对路径会落错地方。
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/Payload"
cp -R "$APP" "$STAGE/Payload/"

IPA="$OUT_DIR/$APP_NAME-iOS-$VERSION.ipa"
rm -f "$IPA"
(cd "$STAGE" && zip -qry "$IPA" Payload)

echo "✅ 已生成：$IPA"
ls -lh "$IPA"
echo
echo "这个包未签名：用 AltStore / SideStore 安装，或用自己的证书重签："
echo "  codesign -f -s 'Apple Development: ...' \\"
echo "    --entitlements 'Sources/iOS&iPadOS/Config/Heartbeat.entitlements' 'Payload/$APP_NAME.app'"
