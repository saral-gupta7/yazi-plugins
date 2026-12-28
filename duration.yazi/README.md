# duration.yazi

Show video durations right in Yazi's file list via a native, **lazy-loaded** **`m` + `d`** (`Linemode: duration`) linemode.

- **Zero background overhead when idle:** Does **not** run `ffprobe` while you're in `size`, `mtime`, `none`, or any other linemode.
- **Activates on demand:** Probes durations asynchronously only when you switch to `m` + `d` (and automatically while navigating other video folders in `duration` mode), cached by `(path, mtime)`.

![duration.yazi demo](../assets/duration-demo.gif)

> Full HD video: [assets/duration-demo.mp4](../assets/duration-demo.mp4)

## Requirements

- Yazi `>= 25.5.31`
- [`ffprobe`](https://ffmpeg.org/) (included with `ffmpeg`) in your `PATH`

## Installation

```sh
ya pkg add saral-gupta7/yazi-plugins:duration
```

## Setup

### 1. Register the linemode in `~/.config/yazi/init.lua`

```lua
require("duration"):setup()
```

Optional configuration:

```lua
require("duration"):setup({
	fallback = "size", -- "none" (default) | "size"
	-- Optional: override supported extensions (e.g., include audio too)
	-- extensions = { "mp4", "mkv", "webm", "mov", "avi", "mp3", "flac", "wav" },
})
```

### 2. Register the lazy fetcher in `~/.config/yazi/yazi.toml`

```toml
[[plugin.prepend_fetchers]]
id  = "duration"
url = "*.{mp4,mkv,webm,mov,avi,m4v,flv,wmv,ts,m2ts,ogv,3gp,mpg,mpeg,MP4,MKV,WEBM,MOV,AVI,M4V}"
run = "duration"
```

### 3. Add `m` + `d` keybinding to `~/.config/yazi/keymap.toml`

```toml
[[mgr.prepend_keymap]]
on   = [ "m", "d" ]
run  = "plugin duration"
desc = "Linemode: duration"
```

Now press **`m`** to see `d -> Linemode: duration` in Yazi's linemode menu, and press **`d`** to activate duration mode on demand (`MM:SS` or `H:MM:SS`). Switch away (`m` + `s` / `m` + `n`) to pause probing again.

## License

This plugin is MIT-licensed. For more information check the [LICENSE](LICENSE) file.
