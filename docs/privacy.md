# Privacy and behavior

## What the app can see

- **Clipboard access** lets PasteCycle read new copies from other apps. It polls for changes about every 75 ms, starting after permission is granted. Very fast changes can be missed. It does not import your earlier history.
- **Accessibility** lets a system event tap recognize Command-V, modifier changes, Escape, and the next input that ends a cycle. PasteCycle sends the resulting paste to the foreground app. It doesn't store typed keys or read document text.
- History is in memory only. No analytics, accounts, clipboard logs, cloud sync, or network requests. macOS preferences store setup flags, not copies. This doesn't control other clipboard managers, system clipboard history, or Universal Clipboard.

## Website analytics

The PasteCycle website uses DataFast in cookieless mode to measure page visits, referral sources and download clicks. The demo uses sample text. The site's permissions policy disables clipboard access. The native Mac app does not include DataFast or send clipboard data to this website.

The website also counts visits with Chris DeWeese's own first-party analytics. It keeps a random ID in a cookie for up to 400 days to tell a return visit from a new one and to connect visits across Chris DeWeese's other sites. It records the pages you view, the links and buttons you press, the site you came from, your device type and country. It doesn't store your IP address, isn't used for ads and isn't shared, and it's off when your browser sends Do Not Track or Global Privacy Control.

## Limits

History holds up to 20 copies (16 MiB per copy, 64 MiB total payload). Entries can have multiple representations such as formatted text, images, and file references. A reference doesn't back up the original file. Unsupported or oversized items use the normal paste path instead of cycling.

PasteCycle skips common concealed, transient, and generated clipboard markers. Not all apps mark private data. **Unmarked secrets can enter history, and previews can be visible on a shared screen.** Choose **Pause & Clear History** before sensitive work. Clearing history doesn't erase your current system clipboard. History also clears on sleep, session deactivation, and quit.

When cycling, the app waits 340 ms after Command is released. Another tap during that window advances the selection. Typing or clicking can commit the selection sooner. Escape cancels a pending cycle; switching apps or copying something new cancels it too. A held selection expires after 30 seconds without a tap.

To paste an older item the app temporarily writes it to the system clipboard. It tries to restore the newest copy after 420 ms unless something else has taken ownership. Other clipboard readers may see the temporary item. A crash, delayed paste, or failed restore can leave a different value than expected. Secure fields, remote desktops, nonstandard keyboard layouts, and apps that reject simulated shortcuts may behave differently. Test with harmless text before using it for important work.

## Troubleshooting and removal

Copy two new short strings after enabling permissions. If cycling doesn't start, check **How to Use & Status** in the menu bar, verify both permissions, and reopen the app. Run only one copy. A new build may need fresh approval. The startup clipboard check uses dummy values on a separate pasteboard, not your system clipboard.

The app requests Open at Login on first launch. To change this, use the clipboard menu or **System Settings → General → Login Items & Extensions**. To uninstall, turn off Open at Login, quit PasteCycle, remove its permissions, and move the app to Trash.
