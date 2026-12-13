-- Native completion: a language server drives the menu in buffers it attaches
-- to, and 'autocomplete' offers buffer words everywhere else

vim.o.completeopt = { "menuone", "noinsert", "popup", "fuzzy" }
vim.o.autocomplete = true

-- Servers are only asked after their own trigger characters ("." and the
-- like); adding every word character asks them on each keypress
local WORD_CHARS = {}
for char in ("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_"):gmatch(".") do
	table.insert(WORD_CHARS, char)
end

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("LspCompletion", {}),
	callback = function(args)
		local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
		if not client:supports_method("textDocument/completion") then
			return
		end
		local provider = client.server_capabilities.completionProvider
		provider.triggerCharacters = vim.list.unique(vim.list_extend(provider.triggerCharacters or {}, WORD_CHARS))
		-- the server's menu replaces the buffer-word one rather than fighting it
		vim.bo[args.buf].autocomplete = false
		vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
	end,
})

vim.keymap.set("i", "<Tab>", function()
	if vim.fn.pumvisible() == 1 then
		-- 'autocomplete' leaves nothing selected, so take the first item
		return vim.fn.complete_info({ "selected" }).selected == -1 and "<C-n><C-y>" or "<C-y>"
	end
	if vim.snippet.active({ direction = 1 }) then
		return "<Cmd>lua vim.snippet.jump(1)<CR>"
	end
	return "<Tab>"
end, { expr = true, desc = "Accept completion, else jump to the next snippet field" })
