# yazi-plugins

A collection of custom plugins for [Yazi](https://yazi-rs.github.io/), structured as a monorepo so each plugin can be installed independently with [`ya pkg`](https://yazi-rs.github.io/docs/cli#pm).

## Plugins

- [grab.yazi](grab.yazi) - Open `~/Downloads` (or any source folder) in an isolated Yazi buffer sorted newest-first, visually pick files with native previews, and move or copy them straight into your current directory without affecting your main Yazi session or shell cwd.
- [duration.yazi](duration.yazi) - Lazy-loaded `m` + `d` (`Linemode: duration`) linemode that displays video (and optionally audio) durations in Yazi's file list via `ffprobe`, activating only on demand and caching by mtime.
- [clip.yazi](clip.yazi) - Copy single or multiple selected files and folders directly to the system clipboard as native file objects (just like `Cmd+C` in Finder) so you can paste them into any app.
- [toast.yazi](toast.yazi) - Revamped floating toast notification popups with elevated dark cards, semantic left accent bars, word wrapping, stacking, and auto-dismissal.

## Installation

Install any plugin individually using `ya pkg add`:

```sh
ya pkg add saral-gupta7/yazi-plugins:<plugin-name>
```

For example:

```sh
ya pkg add saral-gupta7/yazi-plugins:grab
```

See each plugin's `README.md` for keybindings and configuration.

## Adding a new plugin

Each plugin lives in its own `<name>.yazi/` directory at the repository root:

```text
yazi-plugins/
├── assets/                 # Demo videos / GIFs (kept outside *.yazi so ya pkg stays lightweight)
├── <plugin-name>.yazi/
│   ├── main.lua
│   ├── README.md
│   └── LICENSE
└── README.md
```

## License

MIT — see [LICENSE](LICENSE).
