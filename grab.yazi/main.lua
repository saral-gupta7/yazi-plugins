--- @since 25.5.31

local function normalize(path)
	return (tostring(path):gsub("/+$", ""))
end

local function basename(path)
	local clean = normalize(path)
	return clean:match("([^/]+)$") or clean
end

local function split_ext(name)
	-- Keep dotfiles like ".env" intact without splitting leading dot
	local stem, ext = name:match("^(.+)(%.[^%.]+)$")
	if stem and stem ~= "" then
		return stem, ext
	end
	return name, ""
end

local function unique_dest(dir, name)
	local candidate = dir .. "/" .. name
	if not fs.cha(Url(candidate)) then
		return candidate
	end

	local stem, ext = split_ext(name)
	local i = 1
	while true do
		local next_path = string.format("%s/%s (%d)%s", dir, stem, i, ext)
		if not fs.cha(Url(next_path)) then
			return next_path
		end
		i = i + 1
	end
end

local get_context = ya.sync(function(state)
	return {
		cwd = normalize(cx.active.current.cwd),
		source = state.source or normalize((os.getenv("HOME") or "") .. "/Downloads"),
	}
end)

local collect_targets = ya.sync(function()
	local paths = {}
	for _, url in pairs(cx.active.selected) do
		paths[#paths + 1] = tostring(url)
	end
	if #paths == 0 then
		local h = cx.active.current.hovered
		if h then
			paths[1] = tostring(h.url)
		end
	end
	return paths
end)

local function write_result(out_path, action, paths)
	local f, err = io.open(out_path, "wb")
	if not f then
		return false, err
	end
	f:write(action)
	for _, p in ipairs(paths) do
		f:write("\0", p)
	end
	f:close()
	return true
end

local function read_result(out_path)
	local f = io.open(out_path, "rb")
	if not f then
		return nil, {}
	end
	local raw = f:read("*a")
	f:close()
	os.remove(out_path)

	if not raw or raw == "" then
		return nil, {}
	end

	local parts = {}
	local start = 1
	while true do
		local idx = raw:find("\0", start, true)
		if not idx then
			parts[#parts + 1] = raw:sub(start)
			break
		end
		parts[#parts + 1] = raw:sub(start, idx - 1)
		start = idx + 1
	end

	local action = parts[1]
	local paths = {}
	for i = 2, #parts do
		if parts[i] ~= "" then
			paths[#paths + 1] = parts[i]
		end
	end
	return action, paths
end

local function setup(state, opts)
	opts = opts or {}
	state.source = normalize(opts.source or ((os.getenv("HOME") or "") .. "/Downloads"))

	local grab_dest = os.getenv("YAZI_GRAB_DEST")
	if grab_dest then
		local sorted = false
		Header:children_add(function()
			if not sorted then
				sorted = true
				ya.emit("sort", { "mtime", reverse = true, dir_first = false })
			end
			return ui.Line {
				ui.Span(" GRAB -> " .. grab_dest .. " "):fg("black"):bg("yellow"):bold(),
				ui.Span(" [m]ove [c]opy [q]uit "):fg("gray"),
			}
		end, 500, Header.RIGHT)
	end
end

local has_toast = ya.sync(function()
	return _G.__yazi_toast_loaded == true
end)

local function notify(opt)
	if has_toast() then
		local arg_str = string.format(
			"--title=%s --content=%s --level=%s --timeout=%s",
			ya.quote(opt.title or "grab.yazi"),
			ya.quote(opt.content or ""),
			ya.quote(opt.level or "info"),
			tostring(opt.timeout or 3)
		)
		ya.emit("plugin", { "toast", arg_str })
	else
		ya.notify(opt)
	end
end

local function entry(_, job)
	local action = (job and job.args and job.args[1]) or "move"
	local out_path = os.getenv("YAZI_GRAB_OUT")

	-- Inside the isolated grab buffer: confirm selection or cancel
	if out_path then
		if action == "cancel" then
			ya.emit("quit", { no_cwd_file = true })
			return
		end

		local paths = collect_targets()
		if #paths == 0 then
			notify {
				title = "grab.yazi",
				content = "No file selected",
				level = "warn",
				timeout = 3,
			}
			return
		end

		local mode = action == "copy" and "copy" or "move"
		local ok, err = write_result(out_path, mode, paths)
		if not ok then
			notify {
				title = "grab.yazi",
				content = "Failed to save selection: " .. tostring(err),
				level = "error",
				timeout = 4,
			}
			return
		end

		ya.emit("quit", { no_cwd_file = true })
		return
	end

	-- Inside the main Yazi session: launch isolated grab buffer
	local ctx = get_context()
	local source = ctx.source
	local cwd = ctx.cwd

	if job and job.args and job.args.from then
		source = normalize(job.args.from)
	end

	if cwd == source then
		notify {
			title = "grab.yazi",
			content = "Already in " .. basename(source),
			level = "warn",
			timeout = 3,
		}
		return
	end

	local tmp_out = os.tmpname()
	os.remove(tmp_out)

	local permit = ui.hide()
	local child, spawn_err = Command("yazi")
		:arg(source)
		:env("YAZI_GRAB_OUT", tmp_out)
		:env("YAZI_GRAB_DEST", basename(cwd))
		:stdin(Command.INHERIT)
		:stdout(Command.INHERIT)
		:stderr(Command.INHERIT)
		:spawn()

	if child then
		child:wait()
	end
	permit:drop()

	if not child then
		os.remove(tmp_out)
		notify {
			title = "grab.yazi",
			content = "Failed to launch isolated Yazi: " .. tostring(spawn_err),
			level = "error",
			timeout = 4,
		}
		return
	end

	local chosen_action, paths = read_result(tmp_out)
	if not chosen_action or #paths == 0 then
		return
	end

	local is_copy = chosen_action == "copy"
	local moved = 0
	local last_dst = nil
	local first_err = nil

	for _, src in ipairs(paths) do
		local dst = unique_dest(cwd, basename(src))
		local cmd = is_copy
			and Command("cp"):arg("-R"):arg("--"):arg(src):arg(dst)
			or Command("mv"):arg("--"):arg(src):arg(dst)

		local output, err = cmd:output()
		if output and output.status.success then
			moved = moved + 1
			last_dst = dst
		else
			first_err = first_err or (output and output.stderr ~= "" and output.stderr or tostring(err))
		end
	end

	if last_dst then
		ya.emit("reveal", { last_dst })
	end

	if moved > 0 then
		local label = moved == 1 and basename(last_dst) or (moved .. " items")
		notify {
			title = "grab.yazi",
			content = (is_copy and "Copied " or "Moved ") .. label .. " -> " .. basename(cwd),
			timeout = 3,
		}
	end

	if first_err then
		notify {
			title = "grab.yazi",
			content = "Some items failed: " .. first_err,
			level = "error",
			timeout = 5,
		}
	end
end

return { setup = setup, entry = entry }
