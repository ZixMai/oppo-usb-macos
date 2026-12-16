# Third-party software

OPPO USB by ZixMai uses the following components.

* [TetherKit v0.1.5](https://github.com/XiaoMiku01/TetherKit/releases/tag/v0.1.5), copyright 2026 TetherKit contributors, [MIT](Licenses/TetherKit.txt). Local changes to control notifications, DHCP and the test suite are in `Tools/TetherKit.patch`. TetherKit runs as a separate executable.
* [libusb 1.0.30](https://github.com/libusb/libusb/releases/tag/v1.0.30), copyright the libusb authors, [LGPL 2.1 or later](Licenses/libusb.txt). TetherKit dynamically links the bundled shared library. The library source is unmodified. Its macOS install name points to the app's Frameworks directory.

The release includes both upstream source archives alongside the app. A source checkout includes the app, the driver patch and build scripts. To use a modified library, apply your changes in `Tools/build.sh` after extraction and rebuild with `bash Tools/build.sh`. This regenerates the embedded hashes and local signatures. The app does not restrict modification or reverse engineering for debugging such changes.

Independent project. OPPO and FlClash are trademarks or project names of their respective owners.
