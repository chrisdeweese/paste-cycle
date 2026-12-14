import Cocoa
import ServiceManagement

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
  let engine = Engine(.general)
  let login = SMAppService.mainApp
  let menu = NSMenu()
  let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  var window: NSWindow?
  var statusText = NSTextField(wrappingLabelWithString: "")
  var ticks = 0
  var checked = false
  var ready: Bool { engine.tap != nil && engine.pb.accessBehavior != .alwaysDeny }
  func applicationDidFinishLaunching(_ notification: Notification) {
    checked = checkBoard()
    engine.onRestoreFailure = { [weak self] in
      DispatchQueue.main.async {
        self?.status.button?.image = NSImage(
          systemSymbolName: "exclamationmark.triangle",
          accessibilityDescription: "Clipboard restore failed")
        self?.status.button?.toolTip =
          "Could not restore your latest copy. Copy it again before pasting."
      }
    }
    status.button?.image = NSImage(
      systemSymbolName: "clipboard", accessibilityDescription: "PasteCycle")
    status.button?.toolTip = "PasteCycle"
    menu.delegate = self
    status.menu = menu
    let prefs = UserDefaults.standard
    let firstLaunch = !prefs.bool(forKey: "shownIntro")
    prefs.set(true, forKey: "shownIntro")
    if !prefs.bool(forKey: "loginInitialized") {
      if login.status == .notRegistered { try? login.register() }
      if login.status == .enabled || login.status == .requiresApproval {
        prefs.set(true, forKey: "loginInitialized")
      }
    }
    let nc = NSWorkspace.shared.notificationCenter
    for n in [
      NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification,
      NSWorkspace.screensDidSleepNotification,
    ] { nc.addObserver(self, selector: #selector(suspend), name: n, object: nil) }
    for n in [
      NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification,
      NSWorkspace.screensDidWakeNotification,
    ] { nc.addObserver(self, selector: #selector(resume), name: n, object: nil) }
    nc.addObserver(
      self, selector: #selector(focusChanged), name: NSWorkspace.didActivateApplicationNotification,
      object: nil)
    engine.install()
    let timer = Timer(timeInterval: 0.075, repeats: true) { [weak self] _ in self?.tick() }
    timer.tolerance = 0.012
    RunLoop.main.add(timer, forMode: .common)
    if firstLaunch || !ready { showStatus() }
    if !AXIsProcessTrusted() && !prefs.bool(forKey: "askedAX") {
      prefs.set(true, forKey: "askedAX")
      let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
      _ = AXIsProcessTrustedWithOptions(opts as CFDictionary)
    }
  }
  @objc func suspend() {
    engine.suspended = true
    engine.clear()
  }
  @objc func resume() {
    engine.seen = engine.pb.changeCount
    engine.suspended = false
  }
  @objc func focusChanged() {
    if let c = engine.cycle, c.pid != NSWorkspace.shared.frontmostApplication?.processIdentifier {
      engine.cancel()
    }
  }
  func tick() {
    ticks += 1
    if ticks % 14 == 0 {
      if let p = engine.tap, !AXIsProcessTrusted() || !CGEvent.tapIsEnabled(tap: p) {
        CFMachPortInvalidate(p)
        engine.tap = nil
        engine.clear()
      }
      engine.install()
      if window?.isVisible == true { refresh() }
    }
    if engine.tap != nil && engine.active {
      engine.checkPending()
      engine.poll()
    } else {
      engine.seen = engine.pb.changeCount
    }
  }
  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    func row(_ title: String, _ action: Selector? = nil) -> NSMenuItem {
      let i = NSMenuItem(title: title, action: action, keyEquivalent: "")
      i.target = self
      menu.addItem(i)
      return i
    }
    _ = row("PasteCycle   ·   \(engine.history.entries.count) of 20")
    _ = row(ready ? "How to Use & Status…" : "Finish Setup…", #selector(showStatus))
    menu.addItem(.separator())
    _ = row(engine.enabled ? "Pause & Clear History" : "Resume", #selector(toggle))
    _ = row("Clear History", #selector(clear))
    let item = row("Open at Login", #selector(toggleLogin))
    item.state = login.status == .enabled ? .on : .off
    menu.addItem(.separator())
    _ = row("Quit PasteCycle", #selector(quit))
  }
  @objc func clear() { engine.clear() }
  @objc func toggle() {
    engine.enabled.toggle()
    engine.clear()
    status.button?.appearsDisabled = !engine.enabled
  }
  @objc func toggleLogin() {
    if login.status == .requiresApproval {
      SMAppService.openSystemSettingsLoginItems()
      return
    }
    do {
      if login.status == .enabled { try login.unregister() } else { try login.register() }
      UserDefaults.standard.set(true, forKey: "loginInitialized")
    } catch { showStatus() }
    refresh()
  }
  @objc func quit() { NSApp.terminate(nil) }
  func applicationWillTerminate(_ notification: Notification) { engine.clear() }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    showStatus()
    return true
  }
  @objc func privacy() {
    let anchor = engine.tap == nil ? "Privacy_Accessibility" : "Privacy_Pasteboard"
    NSWorkspace.shared.open(
      URL(string: "x-apple.systempreferences:com.apple.preference.security?" + anchor)!)
  }
  func refresh() {
    let ax =
      engine.tap != nil
      ? "Ready"
      : (AXIsProcessTrusted()
        ? "Waiting for macOS. Reopen PasteCycle if needed."
        : "Turn on PasteCycle in Privacy & Security → Accessibility or Device Control and Data Access.")
    let board: String
    switch engine.pb.accessBehavior {
    case .alwaysDeny, .ask:
      board = "Select Always Allow in Privacy & Security → Paste from Other Apps."
    case .alwaysAllow: board = "Allowed"
    default: board = "On your first copy, allow clipboard access if asked."
    }
    let startup =
      login.status == .enabled
      ? "On"
      : (login.status == .requiresApproval
        ? "Allow PasteCycle in Login Items & Extensions."
        : "Off. Use the clipboard menu to turn it on.")
    statusText.stringValue =
      "Accessibility:  \(ax)\nClipboard:  \(board)\nOpen at login:  \(startup)\nHistory:  \(engine.history.entries.count) of 20     ·     Clipboard test: \(checked ? "Passed" : "Unavailable")"
  }
  @objc func showStatus() {
    if window == nil {
      let w = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 490, height: 382), styleMask: [.titled, .closable],
        backing: .buffered, defer: false)
      w.isReleasedWhenClosed = false
      w.title = "PasteCycle"
      w.center()
      window = w
      let v = w.contentView!
      let icon = NSImageView(frame: NSRect(x: 24, y: 318, width: 34, height: 34))
      icon.image = NSImage(systemSymbolName: "clipboard", accessibilityDescription: nil)
      icon.imageScaling = .scaleProportionallyUpOrDown
      icon.contentTintColor = .controlAccentColor
      v.addSubview(icon)
      let title = NSTextField(labelWithString: "Hold ⌘ and tap V to cycle")
      title.font = .systemFont(ofSize: 22, weight: .semibold)
      title.frame = NSRect(x: 68, y: 319, width: 400, height: 30)
      v.addSubview(title)
      let intro = NSTextField(
        wrappingLabelWithString:
          "Copy as usual. Tap V once for the newest copy, twice for the previous one, and so on. Release ⌘ to paste once, or press Esc to cancel. Use the clipboard icon in the menu bar to pause or clear history."
      )
      intro.frame = NSRect(x: 26, y: 236, width: 436, height: 70)
      intro.font = .systemFont(ofSize: 14)
      v.addSubview(intro)
      statusText.frame = NSRect(x: 26, y: 107, width: 436, height: 123)
      statusText.font = .systemFont(ofSize: 13, weight: .medium)
      v.addSubview(statusText)
      let note = NSTextField(
        wrappingLabelWithString:
          "History stays in memory on this Mac. Items marked confidential are skipped. Unmarked secrets can still be copied."
      )
      note.font = .systemFont(ofSize: 12)
      note.textColor = .secondaryLabelColor
      note.frame = NSRect(x: 26, y: 62, width: 436, height: 40)
      v.addSubview(note)
      let button = NSButton(title: "Privacy Settings…", target: self, action: #selector(privacy))
      button.frame = NSRect(x: 20, y: 14, width: 162, height: 34)
      v.addSubview(button)
      let done = NSButton(title: "Done", target: w, action: #selector(NSWindow.performClose(_:)))
      done.keyEquivalent = "\r"
      done.frame = NSRect(x: 372, y: 14, width: 96, height: 34)
      v.addSubview(done)
    }
    refresh()
    window?.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = App()
app.delegate = delegate
app.run()
