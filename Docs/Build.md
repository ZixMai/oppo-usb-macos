# Build OPPO USB

Use an Apple Silicon Mac with macOS 15+, Xcode 16.3 or compatible Apple Clang and Swift toolchains, CMake 3.24+, Ninja and the standard macOS command line utilities. Build from a path without spaces, as required by the libusb configure step. No administrator access is required for compilation or unit tests.

```sh
git clone https://github.com/ZixMai/oppo-usb-macos.git
cd oppo-usb-macos
brew install cmake ninja
bash Tests/session.sh
bash Tools/build.sh
```

The build script verifies two source archives against fixed SHA-256 digests before extraction. It compiles libusb, applies the patch to TetherKit, runs CTest, builds the SwiftUI app, signs the components locally and writes the ZIP, source archives and SHA-256 manifest to `.build/release/`. You can also place the two original source archives from the release into `.build/cache/` before starting an offline build.

The shell tests use a simulated driver with no network changes. They check session ownership, component hash rejection, the optional tunnel requirement and cleanup after cancellation. TetherKit tests include a regression test for a USB stall during unsolicited RNDIS polling. Root-only hardware tests are not enabled. The executable's `--diagnose` mode reads interface state, checks the embedded component hashes and reports the driver version without starting a session.

For a hardware test, close other tethering software, enable USB tethering on an OPPO and run the new app. Verify DHCP, reconnect after a Wi-Fi change, run the site checks and confirm that Disconnect removes the temporary interfaces. Repeat with FlClash enabled if available. Do not disconnect a network needed by another session.

## Project layout

- `Sources/` contains the SwiftUI app and the embedded session script. The main UI runs as the logged-in user. Only a user-confirmed session uses administrator privileges.
- `Tools/TetherKit.patch` changes the driver's handling of unsolicited control stalls and its DHCP lifecycle. The build dynamically links libusb and regenerates the embedded hashes from the packaged binaries.
- `Tools/preview.sh .build/run.XXXXXXXX` generates the README image from the SwiftUI view using example data. Supply a completed build directory.
- `Licenses/` and [NOTICE.md](../NOTICE.md) identify bundled components and their license terms.

The ZIP uses local ad hoc signatures. Developer ID signing and Apple notarization are separate release steps and are not part of this script.
