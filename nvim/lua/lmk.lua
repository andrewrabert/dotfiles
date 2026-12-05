local M = {}

local uv = vim.uv
local O_WRONLY = uv.constants.O_WRONLY
local O_NONBLOCK = uv.constants.O_NONBLOCK

-- A subscriber between reads has no reader on its FIFO; retry instead of blocking.
local RETRY_MS = 20
local RETRY_LIMIT = 50

local function pipe_dir()
	return uv.os_getenv("TMPDIR") or "/tmp"
end

local function owner_is_gone(pid)
	local _, _, name = uv.kill(pid, 0)
	return name == "ESRCH"
end

-- Removes FIFOs whose owner has exited and returns the live subscribers of topic.
local function subscribers(topic)
	local dir = pipe_dir()
	local handle = uv.fs_scandir(dir)
	if not handle then
		return {}
	end
	local paths = {}
	while true do
		local name, kind = uv.fs_scandir_next(handle)
		if not name then
			break
		end
		local pipe_topic, pid = name:match("^fanpipe%-(.+)%-(%d+)$")
		if kind == "fifo" and pipe_topic then
			local path = dir .. "/" .. name
			if owner_is_gone(tonumber(pid)) then
				os.remove(path)
			elseif pipe_topic == topic then
				table.insert(paths, path)
			end
		end
	end
	return paths
end

local function deliver(path, message, attempt)
	local fd, _, name = uv.fs_open(path, O_WRONLY + O_NONBLOCK, 0)
	if fd then
		if message ~= "" then
			uv.fs_write(fd, message)
		end
		uv.fs_close(fd)
	elseif name == "ENXIO" and attempt < RETRY_LIMIT then
		vim.defer_fn(function()
			deliver(path, message, attempt + 1)
		end, RETRY_MS)
	end
end

local function publish(topic, message)
	for _, path in ipairs(subscribers(topic)) do
		deliver(path, message or "", 1)
	end
end

function M.notify()
	publish("lmk", "")
end

function M.run()
	M.notify()
end

return M
