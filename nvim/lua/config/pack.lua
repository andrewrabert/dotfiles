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

vim.api.nvim_create_user_command("PackCleanup", pack_cleanup, {})
vim.api.nvim_create_user_command("PackSync", function()
	pack_cleanup()
	vim.cmd("packupdate!")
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
