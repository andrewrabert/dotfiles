-- Delete plugins on disk but no longer in add() calls
-- `:packdel ++all` fails with E5809 when there are none, so only run it when
-- there are some
local function pack_cleanup()
	local stale = vim.iter(vim.pack.get()):any(function(plugin)
		return not plugin.active
	end)
	if stale then
		vim.cmd("packdel ++all")
	end
end

-- Headless nvim leaves its last message without a newline, so the update's
-- final progress report would run into whatever prints next
local function end_headless_progress()
	local headless = #vim.api.nvim_list_uis() == 0
	local reported_progress = #vim.pack.get() > 0
	if headless and reported_progress then
		io.stderr:write("\n")
	end
end

vim.api.nvim_create_user_command("PackCleanup", pack_cleanup, {})
vim.api.nvim_create_user_command("PackSync", function()
	pack_cleanup()
	vim.cmd("packupdate!")
	end_headless_progress()
end, {})

vim.pack.add({
	"https://github.com/tinted-theming/tinted-nvim",
	"https://github.com/ibhagwan/fzf-lua",
	{ src = "https://github.com/andrewrabert/yazi.nvim", version = "feature/remove-plenary-dependency" },
})

-- Plugin configurations
require("plugins.tinted")
require("plugins.fuzzy")
require("plugins.yazi")
