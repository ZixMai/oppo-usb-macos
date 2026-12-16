import AppKit
import Foundation
import SwiftUI

final class Agent: NSObject, NSApplicationDelegate, NSWindowDelegate {
  var status: NSStatusItem!
  var win: NSWindow!
  var timer: Timer!
  let model = LinkModel()
  func applicationDidFinishLaunching(_ notification: Notification) {
    if let path = Bundle.main.path(forResource: "OPPO", ofType: "icns"),
      let icon = NSImage(contentsOfFile: path)
    {
      NSApp.applicationIconImage = icon
    }
    let host = NSHostingController(rootView: Panel(model: model))
    host.sizingOptions = [.preferredContentSize, .minSize, .maxSize]
    win = NSWindow(contentViewController: host)
    win.styleMask = [.titled, .closable, .miniaturizable]
    win.title = "OPPO USB"
    win.titleVisibility = .hidden
    win.titlebarAppearsTransparent = true
    win.isReleasedWhenClosed = false
    win.delegate = self
    win.isMovableByWindowBackground = true
    win.center()
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    if let btn = status.button {
      btn.target = self
      btn.action = #selector(toggle)
      btn.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }
    let menu = NSMenu()
    let main = NSMenuItem()
    menu.addItem(main)
    let appMenu = NSMenu()
    appMenu.addItem(
      withTitle: "Закрыть окно", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    appMenu.addItem(
      withTitle: "Завершить OPPO USB", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    main.submenu = appMenu
    NSApp.mainMenu = menu
    model.onChange = { [weak self] in self?.updateStatus() }
    updateStatus()
    model.refresh()
    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
      self?.model.update()
    }
    show()
  }
  func updateStatus() {
    let symbol = model.online ? "cable.connector.horizontal" : "cable.connector"
    let img =
      NSImage(systemSymbolName: symbol, accessibilityDescription: "OPPO USB")
      ?? NSImage(systemSymbolName: "iphone", accessibilityDescription: "OPPO USB")
    img?.isTemplate = true
    status.button?.image = img
    status.button?.toolTip = "OPPO USB · " + model.title
  }
  @objc func show() {
    model.refresh()
    NSApp.activate(ignoringOtherApps: true)
    win.makeKeyAndOrderFront(nil)
  }
  @objc func toggle() {
    if NSApp.currentEvent?.type == .rightMouseUp {
      let menu = NSMenu()
      let open = menu.addItem(
        withTitle: "Открыть OPPO USB", action: #selector(show), keyEquivalent: "")
      open.target = self
      menu.addItem(
        withTitle: "Завершить OPPO USB", action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "q")
      status.menu = menu
      status.button?.performClick(nil)
      status.menu = nil
    } else if win.isKeyWindow {
      win.orderOut(nil)
    } else {
      show()
    }
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    show()
    return true
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    model.quit() ? .terminateNow : .terminateCancel
  }
}
if CommandLine.arguments.contains("--diagnose") {
  let snap = Snapshot.read()
  print("OPPO", snap.phone, "base", snap.base, "tunnel", snap.tun)
  print("driver", run(driver, ["--version"]))
  print("validation", run("/bin/sh", ["-c", shell(["verify"] + driverArgs)]))

  exit(0)
}
let app = NSApplication.shared
let agent = Agent()
app.setActivationPolicy(.accessory)
app.delegate = agent
app.run()
