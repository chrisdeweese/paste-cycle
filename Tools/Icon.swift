import Cocoa

let base = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let n = size * scale
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let g = NSGraphicsContext.current!.cgContext
    g.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
    let outer = NSBezierPath(
      roundedRect: NSRect(x: 64, y: 64, width: 896, height: 896), xRadius: 206, yRadius: 206)
    NSGradient(
      starting: NSColor(srgbRed: 0.08, green: 0.23, blue: 0.63, alpha: 1),
      ending: NSColor(srgbRed: 0.1, green: 0.81, blue: 0.8, alpha: 1))!.draw(in: outer, angle: 70)
    func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ r: CGFloat, _ color: NSColor) {
      color.setFill()
      NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
        .fill()
    }
    rect(220, 307, 477, 500, 72, .white.withAlphaComponent(0.52))
    rect(320, 213, 482, 502, 72, .white)
    rect(425, 662, 265, 109, 41, NSColor(srgbRed: 0.05, green: 0.22, blue: 0.45, alpha: 1))
    for j in 0...2 {
      rect(
        403, 530 - j * 93, j == 2 ? 205 : 310, 39, 19,
        NSColor(srgbRed: 0.05, green: 0.44, blue: 0.65, alpha: 1))
    }
    NSGraphicsContext.current = nil
    try bitmap.representation(using: .png, properties: [:])!.write(
      to: base.appendingPathComponent("icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"))
  }
}
func chunk(_ code: String, _ contents: Data) -> Data {
  var length = UInt32(contents.count + 8).bigEndian
  return Data(code.utf8) + Data(bytes: &length, count: 4) + contents
}
var all = Data()
for (size, id) in [(16, "icp4"), (32, "icp5"), (128, "ic07"), (256, "ic08"), (512, "ic09")] {
  all += chunk(id, try Data(contentsOf: base.appendingPathComponent("icon_\(size)x\(size).png")))
}
for (size, id) in [(16, "ic11"), (32, "ic12"), (128, "ic13"), (256, "ic14"), (512, "ic10")] {
  all += chunk(id, try Data(contentsOf: base.appendingPathComponent("icon_\(size)x\(size)@2x.png")))
}
try chunk("icns", all).write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
