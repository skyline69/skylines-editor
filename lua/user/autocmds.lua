-- Highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
	desc = "Highlight on yank",
	group = vim.api.nvim_create_augroup("skyline-yank", { clear = true }),
	callback = function()
		local highlight_yank = (vim.hl and (vim.hl.hl_op or vim.hl.on_yank)) or vim.highlight.on_yank
		highlight_yank()
	end,
})

-- Guard against huge files freezing highlighters, undo, and linters
local large_file_bytes = 1536 * 1024 -- 1.5 MiB
local large_file_group = vim.api.nvim_create_augroup("skyline-large-file", { clear = true })

vim.api.nvim_create_autocmd("BufReadPre", {
	desc = "Disable expensive buffer features for large files",
	group = large_file_group,
	callback = function(ev)
		local stat = (vim.uv or vim.loop).fs_stat(ev.match)
		if not stat or stat.size <= large_file_bytes then
			return
		end
		vim.b[ev.buf].skyline_large_file = true
		vim.bo[ev.buf].swapfile = false
		vim.bo[ev.buf].undofile = false
		vim.bo[ev.buf].bufhidden = "unload"
	end,
})

vim.api.nvim_create_autocmd("BufReadPost", {
	desc = "Disable syntax and folding for large files",
	group = large_file_group,
	callback = function(ev)
		if not vim.b[ev.buf].skyline_large_file then
			return
		end
		vim.bo[ev.buf].syntax = "OFF"
		for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
			vim.wo[win].foldmethod = "manual"
			vim.wo[win].spell = false
		end
	end,
})
