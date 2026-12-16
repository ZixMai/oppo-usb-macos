// Documentation image. Only synthetic display data is used.
import AppKit
import SwiftUI

let viewer = NSApplication.shared
viewer.setActivationPolicy(.accessory)
viewer.appearance = NSAppearance(named: .darkAqua)
viewer.applicationIconImage = NSImage(contentsOfFile: CommandLine.arguments[1])!
let model = LinkModel()
model.loaded = true
model.link = Snapshot(
  phone: 2, base: "feth0", tun: "", ip: "192.0.2.10", gw: "192.0.2.1", dns: "192.0.2.1",
  hasUSB: true, owned: true)
model.down = 23.18
model.up = 1.42
model.token = URL(fileURLWithPath: "/example")
let host = NSHostingController(rootView: Panel(model: model))
let w = NSWindow(contentViewController: host)
w.styleMask = [.titled, .closable, .miniaturizable]
w.titleVisibility = .hidden
w.titlebarAppearsTransparent = true
w.center()
CFRunLoopRunInMode(.defaultMode, 0.35, false)
let v = host.view
v.layoutSubtreeIfNeeded()
let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds)!
v.cacheDisplay(in: v.bounds, to: rep)
try! rep.representation(using: .png, properties: [:])!.write(
  to: URL(fileURLWithPath: "Docs/preview.png"))
