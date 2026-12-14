local M = {}

local uv = vim.uv or vim.loop
local root_cache = {}
local cache_group = vim.api.nvim_create_augroup("SkylineProjectRootCache", { clear = true })

vim.api.nvim_create_autocmd("DirChanged", {
	group = cache_group,
	callback = function()
		root_cache = {}
	end,
})

vim.api.nvim_create_autocmd({ "BufFilePost", "BufWipeout" }, {
	group = cache_group,
	callback = function(ev)
		root_cache[ev.buf] = nil
	end,
})

local default_markers = {
	".git",
	"package.json",
	"Cargo.toml",
	"go.mod",
	"pyproject.toml",
	"deno.json",
	"deno.jsonc",
	"stylua.toml",
	"Makefile",
}

local function has_marker(path, markers)
	for _, marker in ipairs(markers) do
		if uv.fs_stat(vim.fs.joinpath(path, marker)) then
			return true
		end
	end
	return false
end

function M.find_root(path, markers)
	markers = markers or default_markers
	local current = path
	while current and current ~= "" do
		if has_marker(current, markers) then
			return current
		end
		local parent = vim.fs.dirname(current)
		if not parent or parent == current then
			return nil
		end
		current = parent
	end
	return nil
end

function M.clear_cache(bufnr)
	if bufnr then
		root_cache[bufnr] = nil
	else
		root_cache = {}
	end
end

function M.root_for_buf(bufnr)
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	local file = vim.api.nvim_buf_get_name(bufnr)
	local cwd = uv.cwd()
	local cached = root_cache[bufnr]
	if cached and cached.file == file and cached.cwd == cwd then
		return cached.root
	end
	local start = file == "" and cwd or vim.fs.dirname(file)
	local root = M.find_root(start) or cwd
	root_cache[bufnr] = { file = file, cwd = cwd, root = root }
	return root
end

function M.root_name(bufnr)
	local root = M.root_for_buf(bufnr)
	return root and vim.fs.basename(root) or vim.fs.basename(vim.uv.cwd())
end

function M.relative_path(bufnr)
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	local file = vim.api.nvim_buf_get_name(bufnr)
	if file == "" then
		return "[No Name]"
	end
	local root = M.root_for_buf(bufnr)
	if root and vim.startswith(file, root .. "/") then
		return file:sub(#root + 2)
	end
	return vim.fn.fnamemodify(file, ":~:.")
end

return M
