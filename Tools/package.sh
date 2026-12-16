#!/bin/bash
set -euo pipefail
root=$PWD
build="$1"
app="$build/OPPO USB.app"
c="$app/Contents"
lib="$c/Frameworks/libusb-1.0.0.dylib"
driver="$c/Helpers/tetherkit-usb"
cp Sources/Info.plist "$c/"
cp "$build/usb/lib/libusb-1.0.0.dylib" "$lib"
cp "$build/tk/bin/tetherkit-cli" "$driver"
chmod u+w "$lib" "$driver"
old=$(otool -L "$driver" | sed -n 's/^[[:space:]]*\(.*libusb-1.0.0.dylib\) (compatibility.*/\1/p')
test -n "$old"
new='@executable_path/../Frameworks/libusb-1.0.0.dylib'
install_name_tool -id "$new" "$lib"
install_name_tool -change "$old" "$new" "$driver"
for target in "$lib" "$driver"; do
  codesign --force --sign - "$target"
done
cp -R Licenses "$c/Resources/"
cp LICENSE Tools/TetherKit.patch NOTICE.md "$c/Resources/"
(
  cd "$build"
  swift -module-cache-path "$root/.build/modules" "$root/Tools/Icon.swift"
  iconutil -c icns -o "$c/Resources/OPPO.icns" OPPO.iconset
)
bash -n Sources/session.sh
{
  echo 'let sessionCode = #"""'
  cat Sources/session.sh
  echo '"""#'
  printf 'let driverHash = "%s"\n' "$(shasum -a 256 "$driver" | cut -d ' ' -f1)"
  printf 'let libraryHash = "%s"\n' "$(shasum -a 256 "$lib" | cut -d ' ' -f1)"
} > "$build/Embedded.swift"
swiftc -swift-version 5 -target arm64-apple-macosx15.0 -O -module-cache-path "$root/.build/modules" \
  -file-prefix-map "$root"=. Sources/*.swift "$build/Embedded.swift" -o "$c/MacOS/OppoUSB"
codesign --force --sign - "$app"
codesign --verify --deep --strict --verbose "$app"
"$driver" --version
"$c/MacOS/OppoUSB" --diagnose | grep 'validation VERIFIED'
for file in "$lib" "$driver" "$c/MacOS/OppoUSB"; do
  if strings "$file" | grep -E '^/Users/|/Users/[^/]+/|/opt/homebrew/|/usr/local/Cellar/' > "$build/paths.txt"; then
    echo "Unexpected local path in $file" >&2; exit 1
  fi
done
mkdir -p .build/release
ditto -c -k --norsrc --keepParent "$app" .build/release/OPPO-USB-macOS-arm64.zip
cp .build/cache/{libusb-1.0.30.tar.bz2,TetherKit-0.1.5.tar.gz} .build/release/
(cd .build/release && shasum -a 256 *.zip *.tar.* > SHA256SUMS)
echo "Release files in .build/release"
