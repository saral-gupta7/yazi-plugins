# duration.yazi

Show video durations right in Yazi's file list via a native **`m` + `d`** (`Linemode: duration`) linemode.

Durations are probed asynchronously in the background using `ffprobe` and cached by `(path, mtime)`, so browsing large video folders stays instant and non-blocking.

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

Optional: show file size for non-video files instead of leaving them blank:

```lua
require("duration"):setup({
	fallback = "size", -- "none" (default) | "size"
})
```

### 2. Register the background fetcher in `~/.config/yazi/yazi.toml`

```toml
[[plugin.prepend_fetchers]]
id  = "duration"
url = "*.{mp4,mkv,webm,mov,avi,m4v,flv,wmv,ts,m2ts,ogv,3gp,mpg,mpeg,MP4,MKV,WEBM,MOV,AVI,M4V}"
run = "duration"
```

> [!TIP]
> Want audio durations too? Just add audio extensions (`mp3,wav,flac,m4a,ogg,opus`) to the `url` glob above — `ffprobe` supports both seamlessly.

### 3. Add `m` + `d` keybinding to `~/.config/yazi/keymap.toml`

```toml
[[mgr.prepend_keymap]]
on   = [ "m", "d" ]
run  = "linemode duration"
desc = "Linemode: duration"
```

Now press **`m`** to see `d -> Linemode: duration` in Yazi's linemode menu, and press **`d`** to display video durations (`MM:SS` or `H:MM:SS`).

## License

This plugin is MIT-licensed. For more information check the [LICENSE](LICENSE) file.
