import Cocoa

func checkBoard() -> Bool {
  var passed = true
  func check(_ result: Bool, _ label: String) { if !result { passed = false } }
  let pb = NSPasteboard.withUniqueName()
  defer { pb.releaseGlobally() }
  let engine = Engine(pb)
  func copy(_ s: String) {
    pb.clearContents()
    _ = pb.setString(s, forType: .string)
    engine.poll()
  }
  for i in 1...25 { copy("Item \(i)") }

  check(engine.history.entries.count == 20, "real pasteboard: capture and evict")
  check(
    engine.stage(4) && pb.string(forType: .string) == "Item 21",
    "real pasteboard: fifth item staged")
  engine.poll()
  engine.restore()
  engine.poll()
  check(
    pb.string(forType: .string) == "Item 25" && engine.history.entries.count == 20
      && engine.history.entries[1].label == "Item 24", "restore current copy without self-recording"
  )
  _ = engine.stage(2)
  pb.clearContents()
  pb.setString("newer", forType: .string)
  engine.restore()
  engine.poll()
  check(
    pb.string(forType: .string) == "newer" && engine.history.entries.first?.label == "newer",
    "never restore over another copy")
  let concealed = NSPasteboardItem()
  concealed.setString("test", forType: .string)
  concealed.setString("", forType: Kind("org.nspasteboard.ConcealedType"))
  pb.clearContents()
  pb.writeObjects([concealed])
  engine.poll()
  check(!engine.history.usable && !engine.stage(2), "concealed item: native passthrough")
  let rich = NSPasteboardItem()
  rich.setString("한글", forType: .string)
  rich.setString("<b>한글</b>", forType: .html)
  pb.clearContents()
  pb.writeObjects([rich])
  engine.poll()
  copy("later")
  check(
    engine.stage(1) && pb.string(forType: .html) == "<b>한글</b>"
      && pb.string(forType: .string) == "한글", "preserve Unicode and rich representations")
  engine.clear()
  check(
    engine.history.entries.isEmpty && pb.string(forType: .string) == "later",
    "clear history, leave latest system copy alone")
  return passed
}
