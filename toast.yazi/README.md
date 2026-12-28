# toast.yazi

Revamped notification popups for Yazi — sleek rounded powerline pills that stay **100% independent of your preview pane** (never covering code, PDFs, or images and never causing preview reflow/flicker).

- **Independent by default (`style = "pill"`):** Renders in the top-right header bar (`Header.RIGHT`) with a semantic accent badge (`info` / `warn` / `error`), elevated `#1c1c24` message body, and a `+N` counter when multiple notifications queue up.
- **Alternative styles:** Switch to `style = "status"` (status-bar pill, also preview-independent) or `style = "card"` (floating stacked cards) in `init.lua`.
- **Zero task-bar clutter & instant quit:** Auto-dismisses cleanly via `ya.async` timers without triggering Yazi's running-task progress bar or quit confirmation.

![toast.yazi demo](../assets/toast-demo.gif)

> Full HD video: [assets/toast-demo.mp4](../assets/toast-demo.mp4)

## Requirements

- Yazi `>= 25.5.31`
- A Nerd Font for pill caps and level icons (or customize `pill_open`, `pill_close`, and `levels.*.icon`)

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
	style = "pill", -- "pill" (header, independent of preview) | "status" | "card"
	max_width = 56,
	max_visible = 4,
	pill_open = "",
	pill_close = "",
	bg = "#1c1c24",
	badge_fg = "#141415",
	text_fg = "#cdcdcd",
	muted_fg = "#90a0b5",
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
