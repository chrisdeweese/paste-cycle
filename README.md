# PasteCycle

**Copied over something you still need?** Hold **⌘** and tap **V** to cycle through your last 20 copies. Release **⌘** to paste just the one you want.

![Animated demo: three taps step through a time, a day, and a café name. Releasing Command pastes only Willow Café.](docs/demo.svg)

**[Download for Mac](https://github.com/chrisdeweese/paste-cycle/releases/download/v0.1.1/PasteCycle-0.1.1-macOS.zip)** · [Try the demo](https://pastecycle.vercel.app/) · macOS 15.4+ · Apple silicon and Intel · [Build from source](#build-from-source)

## Get started

1. Unzip **PasteCycle**, move it to **Applications**, and open it. The [official release](https://github.com/chrisdeweese/paste-cycle/releases/tag/v0.1.1) is signed with Developer ID and notarized by Apple. If upgrading, quit the old copy before replacing it.
2. In **System Settings → Privacy & Security**, enable PasteCycle under **Accessibility** or **Device Control and Data Access**. Allow clipboard access if prompted.
3. Copy a few things. Try **⌘V** for the newest, or hold **⌘** and tap **V** five times for the fifth. **Esc** cancels.

Quick back-to-back presses work too. PasteCycle waits briefly after you release Command so it can paste **once**, rather than inserting every item you pass. Your newest copy stays on the clipboard.

## Private by design

History lives in memory on your Mac. No account, network calls, or clipboard database. Use the menu bar clipboard icon to pause or clear history.

**Unmarked passwords can still appear in previews.** Pause before copying secrets. [Privacy, limits, and uninstall](docs/privacy.md)

## Build from source

With Xcode 16.3 or later selected on your Mac:

```sh
git clone https://github.com/chrisdeweese/paste-cycle.git
cd paste-cycle
bash test.sh && bash build.sh
open build/Release
```

Local builds are ad-hoc signed, not notarized. Move `PasteCycle.app` to Applications before opening it. [Contributing](CONTRIBUTING.md) · [Report a bug](https://github.com/chrisdeweese/paste-cycle/issues/new)
