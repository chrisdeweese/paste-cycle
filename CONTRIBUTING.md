# Contributing

Use a Mac with Xcode 16.3+ and the macOS 15.4 SDK or newer. No third-party packages are needed. Run `bash test.sh` for deterministic tests and `bash build.sh` for an ad-hoc signed universal app. Run `bash test.sh --with-pasteboard` in a graphical login session to exercise a separate pasteboard with synthetic samples. Never include real clipboard contents, key logs, or account data in issues or tests.

`Sources/Engine.swift` handles the shortcut and temporary clipboard writes. `History.swift` handles filtering and retention. `Preview.swift` draws the nonactivating panel. `main.swift` owns permissions and the menu. `Tools/Icon.swift` generates the icon.

Before submitting changes to the gesture, try these in TextEdit with dummy text:

- Copy A, B, C. Paste once for C. Hold Command and tap V three times, then release for A. A later single paste should still produce C.
- Check Escape, switching apps, and copying a newer value during a pending paste. An unrelated copy must not be overwritten.
- Confirm Pause & Clear History, resume, and quit. Test with a second clipboard manager disabled.

For bugs, include the macOS version, Mac architecture, destination app, and minimal steps. For security or privacy concerns, avoid public reports containing sensitive details. Use a private GitHub security report if available or contact the maintainer privately first.
