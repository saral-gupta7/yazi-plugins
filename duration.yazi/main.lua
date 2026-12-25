--- @since 25.5.31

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

local is_cached = ya.sync(function(st, key, mtime)
	st.cache = st.cache or {}
	local entry = st.cache[key]
	return entry ~= nil and entry.mtime == mtime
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

local function setup(st, opts)
	opts = opts or {}
	st.cache = st.cache or {}
	local fallback = opts.fallback or "none"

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

local function fetch(_, job)
	local updates = {}
	local count = 0

	for _, file in ipairs(job.files) do
		if not file.cha.is_dir then
			local key = tostring(file.url)
			local mtime = file.cha.mtime or 0

			if not is_cached(key, mtime) then
				local output = Command("ffprobe")
					:arg({
						"-v", "error",
						"-show_entries", "format=duration",
						"-of", "default=noprint_wrappers=1:nokey=1",
						"-i", key,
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

				updates[key] = { mtime = mtime, text = text }
				count = count + 1

				-- Flush periodically so durations appear progressively in huge folders
				if count % 6 == 0 then
					save_batch(updates)
					updates = {}
				end
			end
		end
	end

	if next(updates) ~= nil then
		save_batch(updates)
	end

	return true
end

return { setup = setup, fetch = fetch }
