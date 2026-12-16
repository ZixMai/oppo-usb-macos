import AppKit
import Foundation
import SwiftUI

final class LinkModel: ObservableObject {
  @Published var useTunnel = UserDefaults.standard.bool(forKey: "FlClash") {
    didSet { UserDefaults.standard.set(useTunnel, forKey: "FlClash") }
  }
  @Published var link = Snapshot()
  @Published var loaded = false
  @Published var busy = ""
  @Published var message = ""
  @Published var results = [String: String]()
  @Published var down: Double = 0
  @Published var up: Double = 0
  @Published var token: URL?
  var previous = Rates.sample()
  var tick = 0
  var monitoring = false
  var onChange: (() -> Void)?
  var stopRequested = false
  var exiting = false
  var online: Bool { link.connected && link.active && (!useTunnel || link.hasTUN) }
  var primary: String {
    if !busy.isEmpty { return busy }
    if token != nil { return "Отключить USB" }
    return "Подключить USB"
  }
  var canStart: Bool { loaded && !link.hasUSB && link.phone == 2 && (!useTunnel || link.hasTUN) }
  var title: String {
    if !loaded { return "Проверка подключения" }
    if !busy.isEmpty && token != nil && !link.connected { return busy }
    if link.owned && !link.connected { return "Получаем IP-адрес" }
    if link.connected {
      if useTunnel && !link.hasTUN { return "Проверьте TUN" }
      if !link.active { return "USB готов" }
      return "Интернет через USB"
    }
    if link.hasUSB { return "Интерфейс USB занят" }
    if link.phone == 2 { return (!useTunnel || link.hasTUN) ? "Телефон готов" : "Включите TUN" }
    return link.phone == 1 ? "Включите USB-модем" : "Подключите OPPO"
  }
  var hint: String {
    if !loaded { return "Ищем телефон и проверяем настройки сети." }
    if link.hasUSB && !link.owned {
      return "Интерфейс feth0 уже используется. Завершите другое USB-подключение."
    }
    if link.phone < 2 && !link.connected {
      return link.phone == 0
        ? "Подключите телефон кабелем с передачей данных и включите USB-модем."
        : "На телефоне включите мобильные данные и режим USB-модема."
    }
    if useTunnel && !link.hasTUN {
      return "Включите TUN в FlClash. Приложение не блокирует трафик при остановке туннеля."
    }
    if link.connected && !link.active {
      return link.base == "en0"
        ? "Сейчас используется Wi-Fi. Выключите его на Mac для перехода на USB."
        : "USB готов, но macOS пока использует другой канал."
    }
    if link.connected && useTunnel && link.dns != "198.18.0.2" {
      return "Используется DNS телефона. Для DNS через TUN проверьте Fake IP в FlClash."
    }
    if link.connected && !useTunnel {
      return "Можно закрыть окно. Приложение продолжит работу в строке меню."
    }
    if link.connected {
      return "Если часть сайтов не открывается после смены сети, переподключите FlClash."
    }
    return "macOS запросит права администратора для подключения. Wi-Fi останется без изменений."
  }
  func update() {
    let cur = Rates.sample()
    let dt = cur.stamp - previous.stamp
    if dt > 0.3 {
      let r = Double(cur.rx &- previous.rx) * 8 / dt / 1e6
      let t = Double(cur.tx &- previous.tx) * 8 / dt / 1e6
      down = link.connected && r < 10000 ? r : 0
      up = link.connected && t < 10000 ? t : 0
      previous = cur
    }
    tick += 1
    let visible = NSApp.windows.contains(where: { $0.isVisible && $0.title == "OPPO USB" })
    if tick % (visible ? 3 : 15) == 0 || !loaded || !busy.isEmpty { refresh() }
  }
  func refresh() {
    guard !monitoring else { return }
    monitoring = true
    DispatchQueue.global(qos: .utility).async {
      let s = Snapshot.read()
      DispatchQueue.main.async {
        if self.link.base != s.base || self.link.tun != s.tun || self.link.ip != s.ip {
          self.results = [:]
          if self.loaded && self.busy.isEmpty { self.message = "" }
        }
        var observed = s
        observed.owned = self.token != nil
        self.link = observed
        self.loaded = true
        self.monitoring = false
        if observed.connected && self.token != nil && self.busy == "Подключение…" { self.busy = "" }
        self.onChange?()
      }
    }
  }
  func start() {
    guard canStart && token == nil && busy.isEmpty else { return }
    let key = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
      .appendingPathComponent("OPPO-" + UUID().uuidString)
    do { try Data().write(to: key, options: .withoutOverwriting) } catch {
      message = "Не удалось создать файл сеанса."
      return
    }
    token = key
    busy = "Подключение…"
    message = ""
    results = [:]
    stopRequested = false
    let args = ["start"] + driverArgs + [String(getpid()), key.path, useTunnel ? "tun" : "plain"]
    DispatchQueue.global(qos: .userInitiated).async {
      let status = admin(args, "OPPO USB создаст временный сетевой интерфейс для USB-модема.")
      DispatchQueue.main.async {
        _ = unlink(key.path)
        self.token = nil
        self.busy = ""
        if !self.stopRequested {
          self.message =
            [
              "CANCEL": "Запуск отменён.", "AUTH": "Не удалось получить разрешение macOS.",
              "HASH": "Не удалось проверить компоненты приложения.",
              "TUN": "Включите TUN в FlClash.", "BUSY": "Другой драйвер уже работает.",
              "PHONE": "Включите USB-модем на OPPO.",
              "DHCP": "Телефон не выдал адрес. Переключите USB-модем.",
              "ENDED": "USB-соединение завершено. Проверьте кабель и режим модема.",
            ][status] ?? "Сеанс завершён. Проверьте режим USB-модема."
        }
        self.refresh()
        if self.exiting { NSApp.terminate(nil) }
      }
    }
  }
  func confirm(_ prompt: String, _ body: String, _ action: String) -> Bool {
    let dialog = NSAlert()
    dialog.messageText = prompt
    dialog.informativeText = body
    dialog.addButton(withTitle: "Отмена")
    dialog.addButton(withTitle: action)
    return dialog.runModal() == .alertSecondButtonReturn
  }
  func stop() {
    guard busy.isEmpty else { return }
    let detail =
      link.active
      ? "Сейчас интернет идёт через OPPO. Если нужен непрерывный доступ, сначала включите Wi-Fi на Mac."
      : "Текущий сеанс USB-модема будет завершён."
    if !confirm("Отключить USB-модем?", detail, "Отключить") { return }
    if let key = token {
      stopRequested = true
      busy = "Отключение…"
      _ = unlink(key.path)
    }
  }
  func check() {
    guard busy.isEmpty && online else { return }
    let requireTUN = useTunnel
    message = ""
    results = [:]
    busy = "Проверка сайтов…"
    DispatchQueue.global().async {
      let r = testSites(requireTUN: requireTUN)
      DispatchQueue.main.async {
        self.busy = ""
        self.results = r
        if r.isEmpty { self.message = "Маршрут изменился. Повторите проверку." }
        self.refresh()
      }
    }
  }
  func quit() -> Bool {
    if exiting || token == nil { return true }
    if !confirm(
      "Завершить OPPO USB?",
      "Собственный сеанс USB будет отключён. Для работы в фоне просто закройте окно.", "Завершить")
    {
      return false
    }
    exiting = true
    if let key = token { _ = unlink(key.path) }
    return true
  }
}
