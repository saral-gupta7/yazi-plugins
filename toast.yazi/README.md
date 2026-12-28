# toast.yazi

Revamped floating toast notification popups for Yazi — elevated dark cards with a semantic left accent stripe, rounded borders, padded typography, automatic word-wrapping, clean vertical stacking, and auto-dismissal.

- Styled out of the box for dark themes (tuned to Vague's `#1c1c24` elevated card surface and `#3a3a46` subtle borders), fully customizable in `init.lua`.
- Configurable placement (`top-right`, `bottom-right`, `top-center`), width, margins, colors, and Nerd Font icons.
- Automatically intercepts synchronous `ya.notify` calls and integrates seamlessly with `grab.yazi` and `clip.yazi`.

![toast.yazi demo](../assets/toast-demo.gif)

> Full HD video: [assets/toast-demo.mp4](../assets/toast-demo.mp4)

## Requirements

- Yazi `>= 25.5.31`
- A Nerd Font for level icons (or customize `levels.*.icon` to ASCII/Unicode)

## Installation

```sh
ya pkg add saral-gupta7/yazi-plugins:toast
```

## Setup

Add to `~/.config/yazi/init.lua`:

```lua
require("toast"):setup()
```

### Customization

All options are optional:

```lua
require("toast"):setup({
	position = "top-right", -- "top-right" | "bottom-right" | "top-center"
	max_width = 48,
	min_width = 28,
	max_visible = 4,
	margin_x = 2,
	margin_y = 2,
	gap = 1,
	border = ui.Border.ROUNDED,
	bg = "#1c1c24",
	border_fg = "#3a3a46",
	title_fg = "#aeaed1",
	text_fg = "#cdcdcd",
	accent_bar = "▎",
	levels = {
		info  = { icon = "󰗠", fg = "#7fa563" },
		warn  = { icon = "󰀦", fg = "#f3be7c" },
		error = { icon = "󰅙", fg = "#d8647e" },
	},
})
```

### Triggering from keymaps or other plugins

```toml
# keymap.toml
[[mgr.prepend_keymap]]
on   = "<C-t>"
run  = "plugin toast -- --title='Hello' --content='Revamped toast notification' --level=info --timeout=3"
desc = "Show a toast"
```

```lua
-- From any Lua plugin:
ya.emit("plugin", {
	"toast",
	string.format(
		"--title=%s --content=%s --level=%s --timeout=%s",
		ya.quote("My Plugin"),
		ya.quote("Done!"),
		ya.quote("info"), -- "info" | "warn" | "error"
		"3"
	),
})
```

## License

This plugin is MIT-licensed. For more information check the [LICENSE](LICENSE) file.
