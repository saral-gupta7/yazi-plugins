# grab.yazi

Open `~/Downloads` (or any folder) in an **isolated Yazi buffer** sorted newest-first, visually pick files using Yazi's native previews, and move or copy them directly into your current working directory.

Because the picker runs in an isolated nested Yazi process:
- Pressing `q` or cancelling only closes the picker — your main Yazi session, tabs, yank register, and shell `cwd` wrapper (like `yazi --cwd-file`) are never affected.
- You get full native Yazi previews (images, PDFs, videos, folders) so you never have to remember filenames or switch to Finder.
- Destination collisions are automatically renamed (`file (1).ext`) instead of silently overwriting existing files.

![grab.yazi demo](../assets/grab-demo.gif)

> Full HD video: [assets/grab-demo.mp4](../assets/grab-demo.mp4)

## Requirements

- Yazi `>= 25.5.31`
- Unix-like environment (macOS / Linux) with `mv` and `cp`

## Installation

```sh
ya pkg add saral-gupta7/yazi-plugins:grab
```

## Usage

### 1. Add keybindings to `~/.config/yazi/keymap.toml`

```toml
[[mgr.prepend_keymap]]
on   = "m"
run  = "plugin grab"
desc = "Grab from Downloads (move)"

[[mgr.prepend_keymap]]
on   = "c"
run  = "plugin grab -- copy"
desc = "Grab from Downloads (copy)"
```

> [!NOTE]
> The keybindings above override Yazi's default `m` (linemode) and `c` (copy path) prefixes for fast single-key access. Tune them (for example `M` / `C`, or `[ "g", "d" ]`) if you want to keep those defaults.

You can also target a different source folder per keybinding with `--from`:

```toml
[[mgr.prepend_keymap]]
on   = [ "g", "s" ]
run  = "plugin grab --from=/Users/you/Desktop"
desc = "Grab from Desktop"
```

### 2. Optional: enable header badge, auto newest-first sort & custom default folder in `~/.config/yazi/init.lua`

```lua
require("grab"):setup({
	source = os.getenv("HOME") .. "/Downloads",
})
```

### Workflow

1. From your working directory in Yazi, press **`m`** (or **`c`**) to open the isolated `~/Downloads` buffer sorted newest-first.
2. Browse visually with Yazi's normal previews (`j`/`k`, `l` into subfolders, `Space` to multi-select).
3. Press **`m`** to **move** or **`c`** to **copy** the selected (or hovered) item(s) straight into your working directory.
4. Press **`q`** at any time to cancel and return cleanly to your main Yazi session.

## License

This plugin is MIT-licensed. For more information check the [LICENSE](LICENSE) file.
