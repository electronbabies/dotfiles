local function setup()
	local home = os.getenv("HOME")

	local recent_dirs = {
		home .. "/Pictures/Screenshots",
		home .. "/Downloads",
		home .. "/code/reports",
	}

	ps.sub("ind-sort", function(opt)
		local cwd = cx.active.current.cwd

		for _, dir in ipairs(recent_dirs) do
			if cwd:starts_with(dir) then
				opt.by = "mtime"
				opt.reverse = true
				opt.dir_first = false
				return opt
			end
		end

		opt.by = "natural"
		opt.reverse = false
		opt.dir_first = true

		return opt
	end)
end

return { setup = setup }
