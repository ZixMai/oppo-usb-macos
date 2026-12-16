import AppKit
import Foundation
import IOKit
import SystemConfiguration

let contents = Bundle.main.bundleURL.appendingPathComponent("Contents")
let driver = contents.appendingPathComponent("Helpers/tetherkit-usb").path
let library = contents.appendingPathComponent("Frameworks/libusb-1.0.0.dylib").path
let driverArgs = [driver, library, driverHash, libraryHash]
func run(_ program: String, _ args: [String]) -> String {
  let task = Process()
  let pipe = Pipe()
  task.executableURL = URL(fileURLWithPath: program)
  task.arguments = args
  task.standardInput = FileHandle.nullDevice
  task.standardOutput = pipe
  task.standardError = FileHandle.nullDevice
  task.environment = [
    "PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "HOME": NSHomeDirectory(), "LANG": "en_US.UTF-8",
  ]
  do { try task.run() } catch { return "" }
  let data = pipe.fileHandleForReading.readDataToEndOfFile()
  task.waitUntilExit()
  return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
}
func quote(_ arg: String) -> String { "'" + arg.replacingOccurrences(of: "'", with: "'\\''") + "'" }
func shell(_ args: [String]) -> String {
  (["/bin/bash", "-c", sessionCode, "oppo"] + args).map(quote).joined(separator: " ")
}
let authorization = """
  on run argv
      try
          with timeout of 604800 seconds
              return do shell script (item 1 of argv) with administrator privileges with prompt (item 2 of argv)
          end timeout
      on error errMsg number errNum
          if errNum is -128 then return "CANCEL"
          return "AUTH"
      end try
  end run
  """
func admin(_ args: [String], _ reason: String) -> String {
  run("/usr/bin/osascript", ["-e", authorization, shell(args), reason])
}
func route(_ target: String) -> String {
  let s = run("/sbin/route", ["-n", "get", target])
  for l in s.split(separator: "\n") where l.contains("interface:") {
    return String(l.split(separator: " ").last ?? "")
  }
  return ""
}
func usbStatus() -> Int {
  var iter: io_iterator_t = 0
  guard
    IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOUSBHostInterface"), &iter)
      == KERN_SUCCESS
  else { return 0 }
  defer { IOObjectRelease(iter) }
  var status = 0
  while true {
    let obj = IOIteratorNext(iter)
    if obj == 0 { break }
    defer { IOObjectRelease(obj) }
    func val(_ name: String) -> Int {
      (IORegistryEntryCreateCFProperty(obj, name as CFString, kCFAllocatorDefault, 0)?
        .takeRetainedValue() as? NSNumber)?.intValue ?? -1
    }
    guard val("idVendor") == 0x22d9 else { continue }
    status = 1
    if val("bInterfaceClass") == 224 && val("bInterfaceSubClass") == 1
      && val("bInterfaceProtocol") == 3
    {
      return 2
    }
  }
  return status
}
struct Rates {
  var rx: UInt32 = 0, tx: UInt32 = 0
  var stamp = ProcessInfo.processInfo.systemUptime
  static func sample() -> Rates {
    var ptr: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&ptr) == 0, let head = ptr else { return Rates() }
    defer { freeifaddrs(head) }
    var it = ptr
    while let p = it {
      let item = p.pointee
      if String(cString: item.ifa_name) == "feth0",
        item.ifa_addr?.pointee.sa_family == UInt8(AF_LINK), let data = item.ifa_data
      {
        let stat = data.assumingMemoryBound(to: if_data.self).pointee
        return Rates(rx: stat.ifi_ibytes, tx: stat.ifi_obytes)
      }
      it = item.ifa_next
    }
    return Rates()
  }
}
struct Snapshot {
  var phone = 0
  var base = "", tun = "", ip = "", gw = "", dns = ""
  var hasUSB = false
  var owned = false
  var connected: Bool { hasUSB && owned && !ip.isEmpty && !ip.hasPrefix("169.254.") }
  var hasTUN: Bool { tun.hasPrefix("utun") }
  var active: Bool { connected && base == "feth0" }
  static func read() -> Snapshot {
    var s = Snapshot()
    s.phone = usbStatus()
    s.hasUSB = if_nametoindex("feth0") != 0
    let store = SCDynamicStoreCreate(nil, "OPPO USB" as CFString, nil, nil)
    func dict(_ key: String) -> [String: Any] {
      SCDynamicStoreCopyValue(store, key as CFString) as? [String: Any] ?? [:]
    }
    s.base = dict("State:/Network/Global/IPv4")["PrimaryInterface"] as? String ?? ""
    if s.base.isEmpty { s.base = route("default") }
    let iface = route("1.1.1.1")
    s.tun = iface.hasPrefix("utun") && route("208.67.222.222") == iface ? iface : ""
    if s.hasUSB {
      let keys =
        SCDynamicStoreCopyKeyList(store, "State:/Network/Service/[^/]+/IPv4" as CFString)
        as? [String] ?? []
      for key in keys {
        let ip = dict(key)
        guard ip["InterfaceName"] as? String == "feth0",
          let a = (ip["Addresses"] as? [String])?.first, !a.hasPrefix("169.254.")
        else { continue }
        s.ip = a
        s.gw = ip["Router"] as? String ?? ""
        s.dns = (dict(String(key.dropLast(4)) + "DNS")["ServerAddresses"] as? [String])?.first ?? ""
        break
      }
      if s.ip.isEmpty { s.ip = run("/usr/sbin/ipconfig", ["getifaddr", "feth0"]) }
    }
    return s
  }
}
let sites = ["www.youtube.com", "github.com", "www.apple.com", "ya.ru"]
func testSites(requireTUN: Bool) -> [String: String] {
  var result = [String: String]()
  let s = Snapshot.read()
  guard s.hasUSB && s.base == "feth0" && (!requireTUN || s.hasTUN) else { return result }
  let lock = NSLock()
  DispatchQueue.concurrentPerform(iterations: sites.count) { i in
    let site = sites[i]
    let code = run(
      "/usr/bin/curl",
      [
        "-q", "-4", "-s", "--noproxy", "*", "-o", "/dev/null", "--max-time", "8",
        "--connect-timeout", "6", "-w", "%{http_code}", "https://" + site + "/",
      ])
    lock.lock()
    result[site] = code
    lock.unlock()
  }
  guard route("default") == "feth0", !requireTUN || route("1.1.1.1") == s.tun else { return [:] }
  return result
}
func success(_ status: String) -> Bool {
  guard let n = Int(status) else { return false }
  return (200...399).contains(n)
}
