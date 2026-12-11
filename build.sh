#!/usr/bin/env bash
set -euo pipefail
srcdir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
theosdir=${THEOS:-$HOME/theos}
toolbin=${IOS_TOOLBIN:-$theosdir/toolchain/linux/iphone/bin}
sdk=${IOS_SDK:-$theosdir/sdks/iPhoneOS16.5.sdk}
builddir=${BUILD_DIR:-$srcdir/build}
mkdir -p "$builddir"
builddir=$(cd -- "$builddir" && pwd -P)
stage=$(mktemp -d "$builddir/stage.XXXXXXXX")
[[ "$(cd -- "$stage" && pwd -P)" == "$builddir"/stage.* ]]
trap 'rm -rf -- "$stage"' EXIT
app="$stage/Payload/OneTapLock.app"
mkdir -p "$app"
python3 "$srcdir/make_icons.py" "$app"
"$toolbin/clang" -target arm64-apple-ios14.0 -isysroot "$sdk" -fobjc-arc -O2 -Wall -Wextra -Wno-unused-parameter -framework UIKit -framework Foundation "$srcdir/main.m" -o "$app/OneTapLock"
"$toolbin/ldid" -S"$srcdir/entitlements.plist" "$app/OneTapLock"
cp "$srcdir/Info.plist" "$app/Info.plist"
chmod 755 "$app/OneTapLock"
python3 - "$stage" "$builddir" <<'PY'
import pathlib
import plistlib
import sys
import zipfile

stage, build_dir = map(pathlib.Path, sys.argv[1:])
app = stage / "Payload/OneTapLock.app"
with (app / "Info.plist").open("rb") as info:
    version = plistlib.load(info)["CFBundleShortVersionString"]

output = build_dir / f"OneTapLock-{version}.ipa"
archive = stage / output.name
with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as package:
    for file in sorted(app.iterdir()):
        package.write(file, file.relative_to(stage))
archive.replace(output)
print(output)
PY
