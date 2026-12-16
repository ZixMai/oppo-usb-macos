#!/bin/bash
# Build the app from versioned source archives. No root privileges required.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
[[ "$(uname -m)" == arm64 ]] || { echo 'Build on Apple Silicon.' >&2; exit 1; }
export MACOSX_DEPLOYMENT_TARGET=15.0 COPYFILE_DISABLE=1
mkdir -p .build/{cache,modules}
cache="$root/.build/cache"
build=$(mktemp -d "$root/.build/run.XXXXXXXX")
app="$build/OPPO USB.app"
c="$app/Contents"
mkdir -p "$c"/{MacOS,Resources,Helpers,Frameworks}
fetch(){
  if [[ ! -f "$cache/$1" ]]; then
    curl -fL --retry 2 --proto '=https' "$2" -o "$build/download"
    echo "$3  $build/download" | shasum -a 256 -c -
    mv "$build/download" "$cache/$1"
  fi
  echo "$3  $cache/$1" | shasum -a 256 -c -
}
fetch libusb-1.0.30.tar.bz2 https://github.com/libusb/libusb/releases/download/v1.0.30/libusb-1.0.30.tar.bz2 fea36f34f9156400209595e300840767ab1a385ede1dc7ee893015aea9c6dbaf
fetch TetherKit-0.1.5.tar.gz https://codeload.github.com/XiaoMiku01/TetherKit/tar.gz/refs/tags/v0.1.5 a99d5c8497fa9dc145ebbaf307350a7c9a8b5ae0be638a000f88cb627234690e
tar -xjf "$cache/libusb-1.0.30.tar.bz2" -C "$build"
tar -xzf "$cache/TetherKit-0.1.5.tar.gz" -C "$build"
(
  cd "$build/libusb-1.0.30"
  lt_cv_sys_max_cmd_len=131072 ./configure --prefix="$build/usb" --disable-static --disable-dependency-tracking CFLAGS="-O2 -ffile-prefix-map=$root=."
  make -j 4
  make install
)
(
  cd "$build/TetherKit-0.1.5"
  patch -p1 < "$root/Tools/TetherKit.patch"
)
lib="$build/usb/lib/libusb-1.0.0.dylib"
cmake -S "$build/TetherKit-0.1.5" -B "$build/tk" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
  "-DCMAKE_CXX_FLAGS=-ffile-prefix-map=$root=." -DTETHERKIT_BUILD_BENCHMARKS=OFF \
  -DTETHERKIT_BUILD_SHARED_LIB=OFF "-DLibUSB_LIBRARY=$lib" \
  "-DLibUSB_INCLUDE_DIR=$build/usb/include/libusb-1.0"
cmake --build "$build/tk" -j 5
ctest --test-dir "$build/tk" --output-on-failure
bash Tools/package.sh "$build"
