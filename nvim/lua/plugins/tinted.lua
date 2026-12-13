local function is_tmux()
	return vim.env.TMUX ~= nil
end
local function is_ssh()
	return vim.env.SSH_CONNECTION ~= nil or vim.env.SSH_CLIENT ~= nil or vim.env.SSH_TTY ~= nil
end

local colorscheme = "base16-default-dark"

-- Use the terminal's ANSI palette (tinted-shell slots 0-21) instead of hex
local ansi = vim.env.BASE16_THEME ~= nil or is_tmux() or is_ssh()
vim.o.termguicolors = not ansi

local base16_path = vim.fs.normalize("~/.base16_theme")
if vim.fn.filereadable(base16_path) == 1 then
	local base16_path_resolved = vim.fn.resolve(base16_path)
	if base16_path_resolved ~= "" and base16_path_resolved ~= base16_path then
		colorscheme = vim.fn.fnamemodify(base16_path_resolved, ":t:r")
	end
end

-- tinted-nvim has no global italic/strikethrough switch, so strip them from
-- every group after a scheme loads
vim.api.nvim_create_autocmd("ColorScheme", {
	group = vim.api.nvim_create_augroup("tinted_overrides", {}),
	callback = function()
		for name, hl in pairs(vim.api.nvim_get_hl(0, {})) do
			local cterm = hl.cterm or {}
			if hl.italic or hl.strikethrough or cterm.italic or cterm.strikethrough then
				hl.italic = nil
				hl.strikethrough = nil
				cterm.italic = nil
				cterm.strikethrough = nil
				vim.api.nvim_set_hl(0, name, hl)
			end
		end
		vim.api.nvim_set_hl(0, "DiagnosticDeprecated", {
			ctermbg = 17,
		})
	end,
})

require("tinted-nvim").setup({
	default_scheme = colorscheme,
	capabilities = {
		truecolor = not ansi,
	},
	styles = {
		comments = { italic = false },
	},
})
