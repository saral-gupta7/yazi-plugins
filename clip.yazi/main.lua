--- @since 25.5.31

local JXA_COPY = [[
ObjC.import("AppKit");
ObjC.import("Foundation");

function run(argv) {
	if (argv.length === 0) {
		throw new Error("No paths provided");
	}
	const pb = $.NSPasteboard.generalPasteboard;
	pb.clearContents;
	const urls = $.NSMutableArray.alloc.init;
	for (let i = 0; i < argv.length; i++) {
		urls.addObject($.NSURL.fileURLWithPath(argv[i]));
	}
	if (!pb.writeObjects(urls)) {
		throw new Error("NSPasteboard writeObjects returned false");
	}
	// Materialize all pasteboard items before process exit so pboard retains multi-file selections
	const items = pb.pasteboardItems;
	for (let i = 0; i < items.count; i++) {
		items.objectAtIndex(i).stringForType("public.file-url");
	}
}
]]

local function basename(path)
	local clean = (tostring(path):gsub("/+$", ""))
	return clean:match("([^/]+)$") or clean
end

local function uri_encode(path)
	return "file://" .. path:gsub("([^%w%-%._~/])", function(c)
		return string.format("%%%02X", string.byte(c))
	end)
end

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

local function copy_macos(paths)
	local output, err = Command("osascript")
		:arg({ "-l", "JavaScript", "-e", JXA_COPY, "--" })
		:arg(paths)
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:output()

	if not output then
		return false, "Cannot spawn osascript: " .. tostring(err)
	end
	if not output.status.success then
		local msg = (output.stderr and output.stderr ~= "") and output.stderr or "osascript exited with error"
		return false, msg:gsub("%s+$", "")
	end
	return true
end

local function copy_linux(paths)
	local uris = {}
	for _, p in ipairs(paths) do
		uris[#uris + 1] = uri_encode(p)
	end
	local payload = table.concat(uris, "\n") .. "\n"

	local cmds = {}
	if os.getenv("WAYLAND_DISPLAY") then
		cmds[#cmds + 1] = { "wl-copy", { "-t", "text/uri-list" } }
	end
	cmds[#cmds + 1] = { "xclip", { "-selection", "clipboard", "-t", "text/uri-list" } }
	cmds[#cmds + 1] = { "xsel", { "--clipboard", "--input" } }

	local last_err = "No clipboard tool found (install wl-copy or xclip)"
	for _, spec in ipairs(cmds) do
		local child, err = Command(spec[1])
			:arg(spec[2])
			:stdin(Command.PIPED)
			:stdout(Command.NULL)
			:stderr(Command.PIPED)
			:spawn()
		if child then
			child:write_all(payload)
			child:flush()
			local output = child:wait_with_output()
			if output and output.status.success then
				return true
			end
			last_err = (output and output.stderr ~= "") and output.stderr or (spec[1] .. " failed")
		else
			last_err = tostring(err)
		end
	end
	return false, last_err
end

local has_toast = ya.sync(function()
	return _G.__yazi_toast_loaded == true
end)

local function notify(opt)
	if has_toast() then
		local arg_str = string.format(
			"--title=%s --content=%s --level=%s --timeout=%s",
			ya.quote(opt.title or "clip.yazi"),
			ya.quote(opt.content or ""),
			ya.quote(opt.level or "info"),
			tostring(opt.timeout or 3)
		)
		ya.emit("plugin", { "toast", arg_str })
	else
		ya.notify(opt)
	end
end

local function entry()
	local paths = collect_targets()
	if #paths == 0 then
		notify {
			title = "clip.yazi",
			content = "No file selected",
			level = "warn",
			timeout = 3,
		}
		return
	end

	local os_name = ya.target_os()
	local ok, err
	if os_name == "macos" then
		ok, err = copy_macos(paths)
	elseif os_name == "linux" then
		ok, err = copy_linux(paths)
	else
		ok, err = false, "Unsupported OS: " .. tostring(os_name)
	end

	if not ok then
		notify {
			title = "clip.yazi",
			content = "Copy failed: " .. tostring(err),
			level = "error",
			timeout = 4,
		}
		return
	end

	local label = #paths == 1 and basename(paths[1]) or (#paths .. " items")
	notify {
		title = "clip.yazi",
		content = "Copied " .. label .. " to system clipboard",
		timeout = 3,
	}
end

return { entry = entry }
