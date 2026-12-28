--- @since 25.5.31
--- @sync entry

local DEFAULT_OPTS = {
	style = "pill", -- "pill" (Header.RIGHT, independent of preview) | "status" (Status.RIGHT) | "card" (floating overlay)
	position = "top-right", -- Only used when style == "card": "top-right" | "bottom-right" | "top-center"
	max_width = 56,
	min_width = 30,
	max_visible = 4,
	margin_x = 2,
	margin_y = 2,
	gap = 1,
	border = ui.Border.ROUNDED,
	pill_open = "",
	pill_close = "",
	bg = "#1c1c24",
	badge_fg = "#141415",
	border_fg = "#3a3a46",
	title_fg = "#aeaed1",
	text_fg = "#cdcdcd",
	muted_fg = "#90a0b5",
	accent_bar = "▎",
	levels = {
		info = { icon = "󰗠", fg = "#7fa563" },
		warn = { icon = "󰀦", fg = "#f3be7c" },
		error = { icon = "󰅙", fg = "#d8647e" },
	},
}

local function merge_opts(user)
	local o = {}
	for k, v in pairs(DEFAULT_OPTS) do
		o[k] = v
	end
	o.levels = {
		info = { icon = DEFAULT_OPTS.levels.info.icon, fg = DEFAULT_OPTS.levels.info.fg },
		warn = { icon = DEFAULT_OPTS.levels.warn.icon, fg = DEFAULT_OPTS.levels.warn.fg },
		error = { icon = DEFAULT_OPTS.levels.error.icon, fg = DEFAULT_OPTS.levels.error.fg },
	}
	if type(user) == "table" then
		for k, v in pairs(user) do
			if k == "levels" and type(v) == "table" then
				for lk, lv in pairs(v) do
					if o.levels[lk] and type(lv) == "table" then
						o.levels[lk].icon = lv.icon or o.levels[lk].icon
						o.levels[lk].fg = lv.fg or o.levels[lk].fg
					end
				end
			else
				o[k] = v
			end
		end
	end
	return o
end

local function disp_width(s)
	if ui and ui.width then
		return ui.width(s)
	end
	return #s
end

local function truncate_text(s, max_w)
	s = tostring(s or ""):gsub("[\r\n]+", " ")
	if max_w <= 1 or disp_width(s) <= max_w then
		return s
	end
	if ui and ui.truncate then
		return ui.truncate(s, { max = max_w })
	end
	return s:sub(1, math.max(1, max_w - 1)) .. "…"
end

local function wrap_text(text, max_w)
	local lines = {}
	text = tostring(text or "")
	if max_w < 8 then
		max_w = 8
	end

	for raw_line in (text .. "\n"):gmatch("(.-)\n") do
		if raw_line == "" then
			lines[#lines + 1] = ""
		else
			local current = ""
			for word in raw_line:gmatch("%S+") do
				if current == "" then
					if disp_width(word) <= max_w then
						current = word
					else
						local rem = word
						while #rem > max_w do
							lines[#lines + 1] = rem:sub(1, max_w)
							rem = rem:sub(max_w + 1)
						end
						current = rem
					end
				elseif disp_width(current) + 1 + disp_width(word) <= max_w then
					current = current .. " " .. word
				else
					lines[#lines + 1] = current
					current = word
				end
			end
			if current ~= "" then
				lines[#lines + 1] = current
			end
		end
	end

	if #lines == 0 then
		lines[1] = ""
	end
	return lines
end

local function pad_right(str, target_w)
	local w = disp_width(str)
	if w >= target_w then
		return str
	end
	return str .. string.rep(" ", target_w - w)
end

local function show_toast(st, title, content, level, timeout)
	st.opts = st.opts or merge_opts(nil)
	st.items = st.items or {}
	st.next_id = (st.next_id or 0) + 1
	local id = st.next_id

	for i = #st.items, 1, -1 do
		local it = st.items[i]
		if it.title == title and it.content == content and it.level == level then
			table.remove(st.items, i)
		end
	end

	st.items[#st.items + 1] = {
		id = id,
		title = title,
		content = content,
		level = level,
	}

	local max_visible = st.opts.max_visible or DEFAULT_OPTS.max_visible
	while #st.items > max_visible do
		table.remove(st.items, 1)
	end

	ui.render()

	if timeout and timeout > 0 then
		st.timers = st.timers or {}
		st.timers[id] = ya.async(function()
			ya.sleep(timeout)
			if st.timers then
				st.timers[id] = nil
			end
			if not st.items then
				return
			end
			for i = #st.items, 1, -1 do
				if st.items[i].id == id then
					table.remove(st.items, i)
					ui.render()
					return
				end
			end
		end)
	end
end

local function build_pill(items, opts, area_w)
	if not items or #items == 0 then
		return ui.Line {}
	end

	local item = items[#items]
	local lvl = opts.levels[item.level] or opts.levels.info
	local title_str = tostring(item.title or "Notice")
	local content_str = tostring(item.content or "")
	local extra = #items - 1
	local extra_str = extra > 0 and string.format(" +%d", extra) or ""

	local max_total = math.min(opts.max_width + 24, math.max(24, math.floor((area_w or 100) * 0.65)))
	local badge_text = string.format("%s %s", lvl.icon, title_str)
	local overhead = disp_width(opts.pill_open) + disp_width(badge_text) + disp_width(opts.pill_close) + disp_width(extra_str) + 4
	local max_msg = math.max(12, max_total - overhead)
	local msg = content_str ~= "" and truncate_text(content_str, max_msg) or ""

	local spans = {
		ui.Span(" "),
		ui.Span(opts.pill_open):fg(lvl.fg),
		ui.Span(badge_text):fg(opts.badge_fg):bg(lvl.fg):bold(),
	}

	if msg ~= "" then
		spans[#spans + 1] = ui.Span(opts.pill_close):fg(lvl.fg):bg(opts.bg)
		spans[#spans + 1] = ui.Span(" " .. msg):fg(opts.text_fg):bg(opts.bg)
		if extra_str ~= "" then
			spans[#spans + 1] = ui.Span(extra_str):fg(opts.muted_fg):bg(opts.bg):bold()
		end
		spans[#spans + 1] = ui.Span(" "):bg(opts.bg)
		spans[#spans + 1] = ui.Span(opts.pill_close):fg(opts.bg)
	else
		if extra_str ~= "" then
			spans[#spans + 1] = ui.Span(extra_str):fg(opts.badge_fg):bg(lvl.fg):bold()
		end
		spans[#spans + 1] = ui.Span(opts.pill_close):fg(lvl.fg)
	end

	spans[#spans + 1] = ui.Span(" ")
	return ui.Line(spans)
end

local function build_card(item, opts, area_w)
	local lvl = opts.levels[item.level] or opts.levels.info
	local title_str = tostring(item.title or "Notice")
	local content_str = tostring(item.content or "")

	local max_card_w = math.min(opts.max_width, math.max(18, area_w - opts.margin_x * 2))
	local prefix_w = 3
	local right_pad_w = 1
	local max_content_w = math.max(10, max_card_w - 2 - prefix_w - right_pad_w)

	local body_lines = content_str ~= "" and wrap_text(content_str, max_content_w) or {}

	local header_w = disp_width(lvl.icon) + 2 + disp_width(title_str)
	local content_w = header_w
	for _, line in ipairs(body_lines) do
		local w = disp_width(line)
		if w > content_w then
			content_w = w
		end
	end

	local min_inner_text = math.max(1, opts.min_width - 2 - prefix_w - right_pad_w)
	local inner_text_w = math.max(min_inner_text, math.min(content_w, max_content_w))
	local card_w = math.min(max_card_w, prefix_w + inner_text_w + right_pad_w + 2)
	inner_text_w = math.max(1, card_w - 2 - prefix_w - right_pad_w)

	local bg = opts.bg
	local accent_style = ui.Style():fg(lvl.fg):bg(bg):bold()
	local title_style = ui.Style():fg(opts.title_fg):bg(bg):bold()
	local text_style = ui.Style():fg(opts.text_fg):bg(bg)
	local pad_style = ui.Style():bg(bg)

	local ui_lines = {}
	local header_pad = math.max(0, inner_text_w - disp_width(lvl.icon) - 2 - disp_width(title_str))
	ui_lines[#ui_lines + 1] = ui.Line {
		ui.Span(" "):style(pad_style),
		ui.Span(opts.accent_bar):style(accent_style),
		ui.Span(" "):style(pad_style),
		ui.Span(lvl.icon):style(accent_style),
		ui.Span("  "):style(pad_style),
		ui.Span(title_str):style(title_style),
		ui.Span(string.rep(" ", header_pad + right_pad_w)):style(pad_style),
	}

	for _, line in ipairs(body_lines) do
		ui_lines[#ui_lines + 1] = ui.Line {
			ui.Span(" "):style(pad_style),
			ui.Span(opts.accent_bar):style(accent_style),
			ui.Span(" "):style(pad_style),
			ui.Span(pad_right(line, inner_text_w + right_pad_w)):style(text_style),
		}
	end

	return {
		w = card_w,
		h = #ui_lines + 2,
		lines = ui_lines,
		border_style = ui.Style():fg(opts.border_fg):bg(bg),
	}
end

local function setup(st, opts)
	st.opts = merge_opts(opts)
	st.items = st.items or {}
	st.next_id = st.next_id or 0
	st.timers = st.timers or {}
	_G.__yazi_toast_loaded = true

	-- Intercept sync ya.notify calls automatically
	if not _G.__yazi_toast_orig_notify and ya and ya.notify then
		_G.__yazi_toast_orig_notify = ya.notify
		ya.notify = function(opt)
			if type(opt) ~= "table" then
				return _G.__yazi_toast_orig_notify(opt)
			end
			show_toast(
				st,
				tostring(opt.title or "Notice"),
				tostring(opt.content or ""),
				tostring(opt.level or "info"),
				tonumber(opt.timeout) or 3
			)
		end
	end

	local style = st.opts.style or "pill"

	if style == "pill" then
		-- Independent header pill: never overlaps or resizes the preview pane
		Header:children_add(function(self)
			return build_pill(st.items, st.opts, self._area and self._area.w or 100)
		end, 600, Header.RIGHT)
		return
	end

	if style == "status" then
		-- Independent status-bar pill: never overlaps or resizes the preview pane
		Status:children_add(function(self)
			return build_pill(st.items, st.opts, self._area and self._area.w or 100)
		end, 400, Status.RIGHT)
		return
	end

	-- Optional floating card overlay (style = "card")
	local ToastOverlay = { _id = "toast" }

	function ToastOverlay:new(area)
		return setmetatable({ _area = area }, { __index = self })
	end

	function ToastOverlay:reflow()
		return {}
	end

	function ToastOverlay:redraw()
		local items = st.items
		if not items or #items == 0 then
			return {}
		end

		local area = self._area
		local o = st.opts
		if area.w < 20 or area.h < 6 then
			return {}
		end

		local cards = {}
		for _, item in ipairs(items) do
			cards[#cards + 1] = build_card(item, o, area.w)
		end

		local elements = {}
		local pos = o.position or "top-right"
		local is_bottom = pos == "bottom-right"
		local cursor_y = is_bottom and (area.y + area.h - o.margin_y) or (area.y + o.margin_y)

		for i = #cards, 1, -1 do
			local card = cards[i]
			local y
			if is_bottom then
				y = cursor_y - card.h
				if y < area.y + 1 then
					break
				end
				cursor_y = y - o.gap
			else
				y = cursor_y
				if y + card.h > area.y + area.h - 1 then
					break
				end
				cursor_y = y + card.h + o.gap
			end

			local x
			if pos == "top-center" then
				x = area.x + math.floor((area.w - card.w) / 2)
			else
				x = area.x + area.w - card.w - o.margin_x
			end
			x = math.max(area.x, x)

			local rect = ui.Rect { x = x, y = y, w = card.w, h = card.h }
			local inner = ui.Rect { x = x + 1, y = y + 1, w = card.w - 2, h = card.h - 2 }

			elements[#elements + 1] = ui.Clear(rect)
			elements[#elements + 1] = ui.Border(ui.Edge.ALL):area(rect):type(o.border):style(card.border_style)
			elements[#elements + 1] = ui.Text(card.lines):area(inner)
		end

		return elements
	end

	Modal:children_add(ToastOverlay, 9000)
end

local function entry(st, job)
	local args = (job and job.args) or {}
	local title = tostring(args.title or args[1] or "Notice")
	local content = tostring(args.content or args[2] or "")
	local level = tostring(args.level or "info")
	local timeout = tonumber(args.timeout) or 3
	show_toast(st, title, content, level, timeout)
end

return { setup = setup, entry = entry }
