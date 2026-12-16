# OPPO USB for macOS

[Download the Apple Silicon app](https://github.com/ZixMai/oppo-usb-macos/releases/latest/download/OPPO-USB-macOS-arm64.zip) · [Checksums](https://github.com/ZixMai/oppo-usb-macos/releases/latest) · [Русский](../README.md)

A Russian-language menu bar app for USB tethering from OPPO phones. The ZIP includes the driver and libusb. It requires an Apple Silicon Mac running macOS 15 or later, administrator access, and a single RNDIS phone with USB vendor ID `22d9`. Development hardware was an OPPO Find X9 Pro running Android 17 and a Mac running macOS 15.8.3. This early public build has not been tested end to end on a second Mac.

**Download only `OPPO-USB-macOS-arm64.zip`.** The app bundles TetherKit and libusb. You can skip DroidTether and all source archives.

1. Unzip the app, move it to Applications, and launch it. This build is ad hoc signed and not notarized. If macOS cannot verify the developer, check the download source before following [Apple’s Open Anyway instructions](https://support.apple.com/en-us/102445).
2. Connect an unlocked OPPO over a data cable and enable mobile data and USB tethering. USB debugging is unnecessary.
3. Leave **Режим FlClash** off for regular tethering. Click **Подключить USB** (Connect USB) and approve the macOS prompt. The driver needs temporary administrator privileges to create the network interface.
4. Wait for a USB address. If Wi-Fi remains primary, turn it off on the Mac. **Проверить** (Test) checks HTTPS responses from YouTube, GitHub, Apple and Yandex when USB is primary.
5. Closing the window keeps the app in the menu bar. Click **Отключить USB** (Disconnect USB) or quit the app to stop. Quit before moving the app to Trash.

FlClash is optional. Enable its TUN first, then select FlClash mode before connecting. Reconnect FlClash after switching networks if necessary. Two test routes must use the same utun. This is not a kill switch. Your existing rules control proxy selection. The app compares DNS responses for www.youtube.com from 127.0.0.1:1053 and 198.18.0.2 via TUN. Matching Fake IP responses in 198.18.x.x allow it to use 198.18.0.2 for this USB session. If TUN stops, reconnect it or start a new session in regular mode.

[Build and tests](Build.md) · [MIT](../LICENSE) · [Third-party notices](../NOTICE.md)
