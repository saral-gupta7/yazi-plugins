# clip.yazi

Copy selected (or hovered) files and folders straight to your **system clipboard as native file objects** — just like `Cmd+C` in Finder — so you can paste them into **any app** (Finder, Slack, Discord, WhatsApp, Mail, Messages, Notes, Chrome, Figma, etc.) with full multi-selection support.

- **macOS:** Uses `NSPasteboard.generalPasteboard.writeObjects([NSURL])` via built-in JXA (`osascript -l JavaScript`). Writes native `public.file-url` + `NSFilenamesPboardType` without polluting plain-text clipboard, supports single & multiple files/folders, spaces, quotes, and Unicode — zero external dependencies.
- **Linux:** Falls back to `wl-copy -t text/uri-list` (Wayland) or `xclip -selection clipboard -t text/uri-list` (X11).

![clip.yazi demo](../assets/clip-demo.gif)

> Full HD video: [assets/clip-demo.mp4](../assets/clip-demo.mp4)

## Requirements

- Yazi `>= 25.5.31`
- **macOS:** None (uses built-in `osascript` / AppKit)
- **Linux:** `wl-copy` (Wayland) or `xclip` (X11)

## Installation

```sh
ya pkg add saral-gupta7/yazi-plugins:clip
```

## Usage

Add a keybinding to `~/.config/yazi/keymap.toml`:

```toml
[[mgr.prepend_keymap]]
on   = "<C-y>"
run  = "plugin clip"
desc = "Copy selected files to system clipboard"
```

1. Hover a file/folder — or select multiple items with `Space`.
2. Press **`<C-y>`** (copies native file references to the system clipboard).
3. Switch to Finder, Slack, Discord, Mail, Chrome, or any other app and press **`Cmd+V`**.

## License

This plugin is MIT-licensed. For more information check the [LICENSE](LICENSE) file.
