import Carbon.HIToolbox
import Cocoa

private let tag: Int64 = 0x50_4353_5445
private let eventHandler: CGEventTapCallBack = { proxy, type, event, pointer in
  let engine = Unmanaged<Engine>.fromOpaque(pointer!).takeUnretainedValue()
  if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
    engine.cancel()
    if let tap = engine.tap { CGEvent.tapEnable(tap: tap, enable: true) }
  } else if event.getIntegerValueField(.eventSourceUserData) != tag,
    engine.handle(type, event, proxy)
  {
    return nil
  }
  return Unmanaged.passUnretained(event)
}

final class Engine {
  let pb: NSPasteboard
  var seen: Int
  var history = History()
  // Only restore if the board still holds exactly the change we staged.
  var temporary: Int?
  var onRestoreFailure: (() -> Void)?
  var restoreJob: DispatchWorkItem?
  var cycle: Cycle?
  var heldV = false
  var lastTap: Double = 0
  var tap: CFMachPort?
  var enabled = true
  var suspended = false
  lazy var preview = Preview()
  var work: DispatchWorkItem?
  var hint: DispatchWorkItem?
  var now: Double { ProcessInfo.processInfo.systemUptime }
  var active: Bool { enabled && !suspended }
  init(_ board: NSPasteboard) {
    pb = board
    seen = board.changeCount
  }
  func install() {
    guard tap == nil, AXIsProcessTrusted() else { return }
    let events: [CGEventType] = [
      .keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown,
    ]
    let mask = events.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
    guard
      let port = CGEvent.tapCreate(
        tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
        eventsOfInterest: mask, callback: eventHandler,
        userInfo: Unmanaged.passUnretained(self).toOpaque())
    else { return }
    tap = port
    let src = CFMachPortCreateRunLoopSource(nil, port, 0)
    CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
    CGEvent.tapEnable(tap: port, enable: true)
  }
  // Ignore our own writes and never re-enable a skipped copy on a later tick.
  func poll() {
    let stamp = pb.changeCount
    guard stamp != seen else { return }
    cancel()
    seen = stamp
    temporary = nil
    restoreJob?.cancel()
    history.usable = false
    guard active, !IsSecureEventInputEnabled(), pb.accessBehavior != .alwaysDeny else { return }
    let clip = Clip.read(pb)
    if pb.changeCount == stamp && stamp == seen && active { history.add(clip) }
  }
  func clear() {
    cancel()
    restore()
    history = History()
    seen = pb.changeCount
  }
  func restore() {
    restoreJob?.cancel()
    guard let stamp = temporary else { return }
    temporary = nil
    guard stamp == pb.changeCount, let latest = history.entries.first else { return }
    let ok = latest.write(pb)
    seen = pb.changeCount
    history.usable = ok
    if !ok { onRestoreFailure?() }
  }
  func stage(_ index: Int) -> Bool {
    guard seen == pb.changeCount, history.usable, history.entries.indices.contains(index) else {
      return false
    }
    if index == 0 {
      restore()
      return history.usable
    }
    restoreJob?.cancel()
    let ok = history.entries[index].write(pb)
    seen = pb.changeCount
    temporary = seen
    if !ok {
      restore()
      return false
    }
    let job = DispatchWorkItem { [weak self] in self?.restore() }
    restoreJob = job
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.42, execute: job)
    return true
  }
  func cancel() {
    work?.cancel()
    hint?.cancel()
    work = nil
    hint = nil
    if cycle != nil {
      cycle = nil
      preview.hide()
    }
  }
  func release() {
    cycle?.release(at: now)
    work?.cancel()
    let job = DispatchWorkItem { [weak self] in self?.commit(nil) }
    work = job
    DispatchQueue.main.asyncAfter(deadline: .now() + Cycle.gap, execute: job)
  }
  func commit(_ proxy: CGEventTapProxy?) {
    guard let s = cycle else { return }
    cancel()
    guard active, s.pid == NSWorkspace.shared.frontmostApplication?.processIdentifier,
      !IsSecureEventInputEnabled(),
      let down = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: true),
      let up = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: false), stage(s.index)
    else { return }
    for e in [down, up] {
      e.flags = .maskCommand
      e.setIntegerValueField(.eventSourceUserData, value: tag)
      if let p = proxy { e.tapPostEvent(p) } else { e.postToPid(s.pid) }
    }
  }
  func show() {
    guard let s = cycle, history.entries.indices.contains(s.index) else { return }
    preview.show(history.entries[s.index], s)
  }
  // A lost modifier-up event must never leave a paste pending indefinitely.
  func checkPending() {
    guard let s = cycle else { return }
    if now - lastTap > 30 || IsSecureEventInputEnabled() {
      cancel()
      return
    }
    if s.deadline == nil && now - lastTap > 0.1
      && !CGEventSource.flagsState(.combinedSessionState).contains(.maskCommand)
    {
      release()
    }
  }
  // Never record key text. Swallow only the paste gesture and pending cancellation.
  func handle(_ type: CGEventType, _ e: CGEvent, _ proxy: CGEventTapProxy) -> Bool {
    let key =
      (type == .keyDown || type == .keyUp) ? e.getIntegerValueField(.keyboardEventKeycode) : -1
    if type == .keyUp && key == 9 && heldV {
      heldV = false
      return true
    }
    guard active else { return false }
    if type == .flagsChanged {
      if cycle != nil && !e.flags.contains(.maskCommand) && cycle?.deadline == nil { release() }
      return false
    }
    if type == .keyUp { return false }
    if cycle != nil && key == 53 {
      cancel()
      return true
    }
    // Avoid sending a pending paste to a new target during app or window switching.
    if cycle != nil && ((key == 48 || key == 50) && e.flags.contains(.maskCommand)) {
      cancel()
      return false
    }
    let modifiers: CGEventFlags = [
      .maskCommand, .maskControl, .maskAlternate, .maskShift, .maskSecondaryFn,
    ]
    let paste = key == 9 && e.flags.intersection(modifiers) == .maskCommand
    if !paste {
      if cycle != nil { commit(proxy) }
      return false
    }
    if e.getIntegerValueField(.keyboardEventAutorepeat) != 0 { return heldV }
    guard history.usable, history.entries.count > 1, pb.changeCount == seen,
      !IsSecureEventInputEnabled(),
      let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != getpid()
    else {
      cancel()
      return false
    }
    if cycle?.pid != app.processIdentifier { cancel() }
    if cycle?.expired(at: now) == true { commit(proxy) }
    lastTap = now
    heldV = true
    work?.cancel()
    hint?.cancel()
    let delay: Double
    if cycle == nil {
      cycle = Cycle(pid: app.processIdentifier, count: history.entries.count)
      delay = 0.19
    } else {
      cycle?.advance()
      delay = 0
    }
    let job = DispatchWorkItem { [weak self] in
      guard let self, let s = self.cycle else { return }
      if s.deadline == nil || delay == 0 { self.show() }
    }
    hint = job
    DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: job)
    return true
  }
}
