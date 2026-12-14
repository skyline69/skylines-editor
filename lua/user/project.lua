local M = {}

local uv = vim.uv or vim.loop
local cached_cwd = uv.cwd()
local root_cache = {}
local cache_group = vim.api.nvim_create_augroup("SkylineProjectRootCache", { clear = true })

vim.api.nvim_create_autocmd("DirChanged", {
	group = cache_group,
	callback = function()
		cached_cwd = uv.cwd()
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
	cached_cwd = uv.cwd()
	if bufnr then
		root_cache[bufnr] = nil
	else
		root_cache = {}
	end
end

local function buf_entry(bufnr)
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	local file = vim.api.nvim_buf_get_name(bufnr)
	local cwd = cached_cwd
	local cached = root_cache[bufnr]
	if cached and cached.file == file and cached.cwd == cwd then
		return cached
	end
	local start = file == "" and cwd or vim.fs.dirname(file)
	local root = M.find_root(start) or cwd
	local rel
	if file == "" then
		rel = "[No Name]"
	elseif root and vim.startswith(file, root .. "/") then
		rel = file:sub(#root + 2)
	else
		rel = vim.fn.fnamemodify(file, ":~:.")
	end
	local entry = {
		file = file,
		cwd = cwd,
		root = root,
		root_name = root and vim.fs.basename(root) or vim.fs.basename(cwd),
		relative_path = rel,
	}
	root_cache[bufnr] = entry
	return entry
end

function M.root_for_buf(bufnr)
	return buf_entry(bufnr).root
end

function M.root_name(bufnr)
	return buf_entry(bufnr).root_name
end

function M.relative_path(bufnr)
	return buf_entry(bufnr).relative_path
end

return M
