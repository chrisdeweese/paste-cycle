import Cocoa
import ImageIO

final class Preview {
  let panel = NSPanel(
    contentRect: NSRect(x: 0, y: 0, width: 380, height: 92),
    styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
  let image = NSImageView(frame: NSRect(x: 16, y: 21, width: 50, height: 50))
  let header = NSTextField(labelWithString: "")
  let body = NSTextField(wrappingLabelWithString: "")
  init() {
    panel.isFloatingPanel = true
    panel.level = .popUpMenu
    panel.hidesOnDeactivate = false
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.ignoresMouseEvents = true
    panel.sharingType = .none
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient]
    let v = NSVisualEffectView(frame: panel.contentView!.bounds)
    v.material = .hudWindow
    v.state = .active
    v.wantsLayer = true
    v.layer?.cornerRadius = 20
    v.layer?.masksToBounds = true
    v.layer?.borderWidth = 0.6
    v.layer?.borderColor = NSColor.white.withAlphaComponent(0.22).cgColor
    v.appearance = NSAppearance(named: .darkAqua)
    panel.contentView = v
    header.frame = NSRect(x: 80, y: 58, width: 282, height: 18)
    header.font = .systemFont(ofSize: 12, weight: .semibold)
    header.textColor = .secondaryLabelColor
    body.frame = NSRect(x: 80, y: 13, width: 282, height: 41)
    body.font = .systemFont(ofSize: 15, weight: .medium)
    body.maximumNumberOfLines = 2
    body.lineBreakMode = .byTruncatingTail
    image.imageScaling = .scaleProportionallyUpOrDown
    [header, body, image].forEach(v.addSubview)
  }
  func show(_ clip: Clip, _ cycle: Cycle) {
    header.stringValue = "\(cycle.index+1) of \(cycle.count)    ·    ⌘V next    ·    Esc cancel"
    body.stringValue = clip.label
    image.image = NSImage(systemSymbolName: clip.symbol, accessibilityDescription: nil)?
      .withSymbolConfiguration(.init(pointSize: 26, weight: .medium))
    image.contentTintColor = .systemTeal
    if let data = clip.thumbnail, let src = CGImageSourceCreateWithData(data as CFData, nil),
      let thumb = CGImageSourceCreateThumbnailAtIndex(
        src, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceThumbnailMaxPixelSize: 100,
          kCGImageSourceCreateThumbnailWithTransform: true,
        ] as CFDictionary)
    {
      image.contentTintColor = nil
      image.image = NSImage(cgImage: thumb, size: .zero)
    }
    if let f =
      (NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main)?
      .visibleFrame
    {
      panel.setFrameOrigin(NSPoint(x: f.midX - 190, y: f.minY + 76))
    }
    panel.orderFrontRegardless()
  }
  func hide() {
    panel.orderOut(nil)
    image.image = nil
    body.stringValue = ""
  }
}
