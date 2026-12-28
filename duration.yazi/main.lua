--- @since 25.5.31

local DEFAULT_EXTENSIONS = {
	mp4 = true, mkv = true, webm = true, mov = true, avi = true,
	m4v = true, flv = true, wmv = true, ts = true, m2ts = true,
	ogv = true, ["3gp"] = true, mpg = true, mpeg = true,
}

local function format_duration(seconds)
	if not seconds or seconds < 0 or seconds ~= seconds then
		return ""
	end

	local total = math.floor(seconds + 0.5)
	local h = math.floor(total / 3600)
	local m = math.floor((total % 3600) / 60)
	local s = total % 60

	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%02d:%02d", m, s)
end

local function is_supported(path, ext_set)
	local ext = path:match("%.([^%.\\/]+)$")
	if not ext then
		return false
	end
	return ext_set[ext:lower()] == true
end

local is_duration_active = ya.sync(function()
	return cx.active.pref.linemode == "duration"
end)

local get_extensions = ya.sync(function(st)
	return st.extensions or DEFAULT_EXTENSIONS
end)

local is_cached = ya.sync(function(st, key, mtime)
	st.cache = st.cache or {}
	local entry = st.cache[key]
	return entry ~= nil and entry.mtime == mtime
end)

local collect_current_media = ya.sync(function(st)
	local ext_set = st.extensions or DEFAULT_EXTENSIONS
	local files = cx.active.current.files
	local out = {}
	for i = 1, #files do
		local f = files[i]
		if f and not f.cha.is_dir then
			local key = tostring(f.url)
			if is_supported(key, ext_set) then
				out[#out + 1] = { key = key, mtime = f.cha.mtime or 0 }
			end
		end
	end
	return out
end)

local save_batch = ya.sync(function(st, entries)
	st.cache = st.cache or {}
	local changed = false
	for key, item in pairs(entries) do
		local prev = st.cache[key]
		if not prev or prev.mtime ~= item.mtime or prev.text ~= item.text then
			st.cache[key] = item
			changed = true
		end
	end
	if changed then
		ui.render()
	end
end)

local function probe_items(items, stop_if_inactive)
	local updates = {}
	local count = 0

	for idx, item in ipairs(items) do
		-- Stop early if user switched away from duration linemode mid-scan
		if stop_if_inactive and idx > 1 and not is_duration_active() then
			break
		end

		if not is_cached(item.key, item.mtime) then
			local output = Command("ffprobe")
				:arg({
					"-v", "error",
					"-show_entries", "format=duration",
					"-of", "default=noprint_wrappers=1:nokey=1",
					"-i", item.key,
				})
				:stdout(Command.PIPED)
				:stderr(Command.NULL)
				:output()

			local text = ""
			if output and output.status.success then
				local secs = tonumber(output.stdout:match("%s*([%d%.]+)"))
				if secs then
					text = format_duration(secs)
				end
			end

			updates[item.key] = { mtime = item.mtime, text = text }
			count = count + 1

			if count % 6 == 0 then
				save_batch(updates)
				updates = {}
			end
		end
	end

	if next(updates) ~= nil then
		save_batch(updates)
	end
end

local function setup(st, opts)
	opts = opts or {}
	st.cache = st.cache or {}
	local fallback = opts.fallback or "none"

	if opts.extensions then
		local set = {}
		for _, ext in ipairs(opts.extensions) do
			set[tostring(ext):lower():gsub("^%.", "")] = true
		end
		st.extensions = set
	else
		st.extensions = DEFAULT_EXTENSIONS
	end

	function Linemode:duration()
		local file = self._file
		local key = tostring(file.url)
		local entry = st.cache and st.cache[key]

		if entry and entry.text ~= "" then
			return entry.text
		end

		if fallback == "size" then
			local size = file:size()
			return size and ya.readable_size(size) or ""
		end

		return ""
	end
end

local function entry()
	ya.emit("linemode", { "duration" })
	local items = collect_current_media()
	if #items > 0 then
		probe_items(items, true)
	end
end

local function fetch(_, job)
	-- Lazy: do zero ffprobe work unless duration linemode is currently active
	if not is_duration_active() then
		return false
	end

	local ext_set = get_extensions()
	local items = {}
	for _, file in ipairs(job.files) do
		if not file.cha.is_dir then
			local key = tostring(file.url)
			if is_supported(key, ext_set) then
				items[#items + 1] = { key = key, mtime = file.cha.mtime or 0 }
			end
		end
	end

	if #items > 0 then
		probe_items(items, true)
	end

	return true
end

return { setup = setup, entry = entry, fetch = fetch }
