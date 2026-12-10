-- Delete plugins on disk but no longer in add() calls
vim.api.nvim_create_user_command("PackCleanup", "packdel ++all", {})
vim.api.nvim_create_user_command("PackSync", function()
	vim.cmd("packdel ++all")
	vim.cmd("packupdate!")
end, {})

vim.pack.add({
	"https://github.com/tinted-theming/tinted-vim",
	"https://github.com/ibhagwan/fzf-lua",
	{ src = "https://github.com/andrewrabert/yazi.nvim", version = "feature/remove-plenary-dependency" },
})

-- Plugin configurations
require("plugins.tinted")
require("plugins.fuzzy")
require("plugins.yazi")
