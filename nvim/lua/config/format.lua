-- Formatting through external filters, falling back to the attached language
-- server; a filetype's filters run in order, each reading the previous output

local TIMEOUT_MS = 500

---@type table<string, fun(path: string): string[][]>
local filters = {
	lua = function(path)
		return { { "stylua", "--search-parent-directories", "--stdin-filepath", path, "-" } }
	end,
	python = function(path)
		return {
			{ "ruff", "format", "--stdin-filename", path, "-" },
			{ "ruff", "check", "--fix", "--exit-zero", "--stdin-filename", path, "-" },
		}
	end,
}

-- Pipe the buffer through each command, then write back only the changed
-- lines, so marks and the cursor outside them stay put
---@param buf integer
---@param cmds string[][]
local function run(buf, cmds)
	local original = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
	local text = original
	for _, cmd in ipairs(cmds) do
		local result = vim.system(cmd, { stdin = text, text = true }):wait(TIMEOUT_MS)
		if result.code ~= 0 then
			vim.notify(cmd[1] .. ": " .. vim.trim(result.stderr or ""), vim.log.levels.ERROR)
			return
		end
		text = result.stdout
	end
	if text == original then
		return
	end

	local lines = vim.split(text, "\n", { plain = true })
	if lines[#lines] == "" then
		table.remove(lines)
	end
	local hunks = vim.text.diff(original, text, { result_type = "indices" }) --[[@as integer[][] ]]
	for i = #hunks, 1, -1 do
		local start_a, count_a, start_b, count_b = unpack(hunks[i])
		local first = count_a == 0 and start_a or start_a - 1
		vim.api.nvim_buf_set_lines(buf, first, first + count_a, false, vim.list_slice(lines, start_b, start_b + count_b - 1))
	end
end

---@param buf integer
---@return string[][]?
local function filters_for(buf)
	local filter = filters[vim.bo[buf].filetype]
	return filter and filter(vim.api.nvim_buf_get_name(buf))
end

vim.api.nvim_create_autocmd("BufWritePre", {
	group = vim.api.nvim_create_augroup("FormatOnSave", {}),
	callback = function(args)
		local cmds = filters_for(args.buf)
		if cmds then
			run(args.buf, cmds)
		end
	end,
})

vim.keymap.set("", "<leader>f", function()
	local buf = vim.api.nvim_get_current_buf()
	local cmds = filters_for(buf)
	if cmds then
		run(buf, cmds)
	else
		vim.lsp.buf.format({ async = true })
	end
end, { desc = "Format buffer" })

vim.api.nvim_create_user_command("JSON", function()
	vim.bo.filetype = "json"
	local jq = vim.fn.executable("jaq") == 1 and "jaq" or "jq"
	run(vim.api.nvim_get_current_buf(), { { jq, "-S", "--indent", tostring(vim.fn.shiftwidth()), "." } })
end, { desc = "Sort and indent the buffer as JSON" })
