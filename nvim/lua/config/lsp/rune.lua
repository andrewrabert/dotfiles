-- Rune's own language server

vim.api.nvim_create_autocmd("FileType", {
	pattern = "rune",
	callback = function(args)
		if vim.fn.executable("rune") == 0 then
			return
		end
		vim.lsp.start({
			name = "rune",
			cmd = { "rune", "language-server" },
			root_dir = vim.fs.root(args.buf, { "Rune.toml" }),
		}, { bufnr = args.buf })
	end,
})
