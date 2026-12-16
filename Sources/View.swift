import AppKit
import SwiftUI

let jade = Color(red: 0.02, green: 0.51, blue: 0.43)
let sea = Color(red: 0.01, green: 0.28, blue: 0.31)
struct Panel: View {
  @ObservedObject var model: LinkModel
  var link: Snapshot { model.link }
  var locked: Bool { !model.busy.isEmpty }
  func rate(_ n: Double, _ icon: String, _ label: String) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Label(label, systemImage: icon).font(.system(size: 12, weight: .medium)).opacity(0.82)
      HStack(alignment: .firstTextBaseline, spacing: 4) {
        Text(n.formatted(.number.precision(.fractionLength(n >= 100 ? 1 : 2)))).font(
          .system(size: 24, weight: .semibold, design: .rounded)
        ).monospacedDigit()
        Text("Мбит/с").font(.caption).opacity(0.8)
      }.lineLimit(1).minimumScaleFactor(0.75)
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
  func line(_ symbol: String, _ title: String, _ detail: String, good: Bool? = nil) -> some View {
    HStack(spacing: 9) {
      Image(systemName: symbol).foregroundStyle(.secondary).frame(width: 18)
      Text(title)
      Spacer()
      Text(detail).font(.system(size: 12, weight: .medium, design: .monospaced)).foregroundStyle(
        .secondary)
      if let ok = good {
        Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
          .foregroundColor(ok ? jade : .orange)
      }
    }.lineLimit(1).minimumScaleFactor(0.8).frame(height: 32)
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 13) {
      HStack {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 34, height: 34)
        Text("OPPO USB").font(.system(size: 17, weight: .bold))
        Spacer()
        Menu {
          Button("Открыть FlClash") {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications/FlClash.app"))
          }
          Button("Инструкция на GitHub") {
            NSWorkspace.shared.open(URL(string: "https://github.com/ZixMai/oppo-usb-macos")!)
          }
          Divider()
          Button("Завершить OPPO USB") { NSApp.terminate(nil) }.keyboardShortcut("q")
        } label: {
          Image(systemName: "ellipsis.circle").font(.system(size: 18)).frame(width: 27, height: 27)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 29).help("Действия")
      }
      VStack(alignment: .leading, spacing: 14) {
        HStack(spacing: 8) {
          Circle().fill(
            model.online ? Color(red: 0.73, green: 1, blue: 0.58) : Color.white.opacity(0.7)
          ).frame(width: 9, height: 9)
          Text(model.title).font(.system(size: 18, weight: .semibold)).lineLimit(1)
            .minimumScaleFactor(0.8)
          Spacer()
          if locked { ProgressView().controlSize(.small).colorScheme(.dark) }
        }
        Divider().overlay(Color.white.opacity(0.2))
        HStack(spacing: 14) {
          rate(model.down, "arrow.down", "Приём")
          Divider().frame(height: 40).overlay(Color.white.opacity(0.22))
          rate(model.up, "arrow.up", "Отправка")
        }
      }.foregroundColor(.white).padding(17).background(
        LinearGradient(colors: [sea, jade], startPoint: .bottomLeading, endPoint: .topTrailing),
        in: RoundedRectangle(cornerRadius: 16))
      VStack(spacing: 0) {
        line(
          "iphone", "Телефон OPPO",
          link.phone == 2 ? "RNDIS" : link.phone == 1 ? "USB" : "Нет связи", good: link.phone == 2)
        Divider()
        line(
          "cable.connector", "Канал",
          link.base == "feth0"
            ? "USB · feth0"
            : link.base == "en0" ? "Wi-Fi · en0" : link.base.isEmpty ? "—" : link.base)
        Divider()
        line(
          "shield.lefthalf.filled", "Маршруты TUN", link.hasTUN ? link.tun : "—",
          good: model.useTunnel ? link.hasTUN : nil)
        Divider()
        line("network", "IP по USB", link.ip.isEmpty ? "—" : link.ip)
        Divider()
        line(
          "globe", "DNS по USB", link.dns.isEmpty ? "—" : link.dns,
          good: link.connected && model.useTunnel ? link.dns == "198.18.0.2" : nil)
      }.padding(.horizontal, 13).padding(.vertical, 4).background(
        Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
      Toggle("Режим FlClash", isOn: $model.useTunnel).toggleStyle(.switch).controlSize(.small)
        .disabled(model.token != nil || locked)
        .help("Требовать маршруты TUN и проверять DNS через Fake IP. Меняйте до подключения.")
      if !model.results.isEmpty {
        VStack(alignment: .leading, spacing: 6) {
          ForEach(sites, id: \.self) { s in
            let code = model.results[s] ?? ""
            HStack {
              Image(systemName: success(code) ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(success(code) ? jade : .orange)
              Text(s.replacingOccurrences(of: "www.", with: ""))
              Spacer()
              Text(code == "000" || code.isEmpty ? "Нет ответа" : "HTTP " + code).monospacedDigit()
                .foregroundStyle(.secondary)
            }
          }
        }.font(.callout)
      }
      Text(model.message.isEmpty ? model.hint : model.message).font(.callout).foregroundStyle(
        .secondary
      ).lineSpacing(2).fixedSize(horizontal: false, vertical: true).frame(
        maxWidth: .infinity, alignment: .leading)
      HStack(spacing: 10) {
        Button {
          model.check()
        } label: {
          Text("Проверить").frame(maxWidth: .infinity)
        }.disabled(locked || !model.online).help(
          "Проверить YouTube, GitHub, Apple и Яндекс через текущий канал")
        Button {
          if model.token != nil { model.stop() } else { model.start() }
        } label: {
          Text(model.primary).frame(maxWidth: .infinity).lineLimit(1).minimumScaleFactor(0.8)
        }
        .buttonStyle(.borderedProminent).tint(jade).disabled(
          locked || (!model.canStart && model.token == nil))
      }.controlSize(.large)
    }.frame(width: 340).padding(.horizontal, 18).padding(.vertical, 16).background(
      Color(nsColor: .windowBackgroundColor)
    ).fixedSize()
  }
}
