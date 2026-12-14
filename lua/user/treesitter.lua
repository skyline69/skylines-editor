local M = {}

local util = require("user.util")

local function as_list(value)
	local result = util.as_list(value)
	if value ~= nil and type(value) == "table" then
		return vim.deepcopy(result)
	end
	return result
end

local function as_set(values)
	local result = {}
	for _, value in ipairs(as_list(values)) do
		result[value] = true
	end
	return result
end

local function installed_parser_set(install_dir)
	local installed = {}
	for _, path in ipairs(vim.api.nvim_get_runtime_file("parser/*", true)) do
		local name = vim.fs.basename(path):match("^([^.]+)%.")
		if name then
			installed[name] = true
		end
	end
	if install_dir then
		for _, path in ipairs(vim.fn.glob(install_dir .. "/parser/*", false, true)) do
			local name = vim.fs.basename(path):match("^([^.]+)%.")
			if name then
				installed[name] = true
			end
		end
	end
	return installed
end

local function missing_languages(languages, install_dir)
	local installed = installed_parser_set(install_dir)
	local missing = {}
	for _, lang in ipairs(languages) do
		if not installed[lang] then
			missing[#missing + 1] = lang
		end
	end
	return missing
end

local warned_missing_cli = false

function M.has_cli()
	return vim.fn.executable("tree-sitter") == 1
end

local function lsp_bundle_active()
	return vim.tbl_contains(vim.g.skyline_active_bundles or {}, "lsp")
end

local function notify_missing_cli(has_lsp)
	if warned_missing_cli then
		return
	end
	warned_missing_cli = true
	local advice = has_lsp and "Run :MasonInstall tree-sitter-cli or install it via your system package manager."
		or "Install tree-sitter CLI via your system package manager to build parsers."
	vim.notify(("Treesitter parser install skipped: tree-sitter CLI not found. %s"):format(advice), vim.log.levels.WARN)
end

local function install_languages(treesitter, languages, install_dir)
	local missing = missing_languages(languages, install_dir)
	if #missing == 0 or type(treesitter.install) ~= "function" then
		return
	end

	if not M.has_cli() then
		local has_lsp = lsp_bundle_active()
		if has_lsp and not vim.g.skyline_mason_tools_done then
			vim.api.nvim_create_autocmd("User", {
				group = vim.api.nvim_create_augroup("SkylineTreesitterMason", { clear = true }),
				pattern = "MasonToolsUpdateCompleted",
				once = true,
				callback = function()
					if M.has_cli() then
						install_languages(treesitter, languages, install_dir)
					else
						notify_missing_cli(true)
					end
				end,
			})
			return
		end
		notify_missing_cli(has_lsp)
		return
	end

	local ok, err = pcall(treesitter.install, missing)
	if not ok then
		vim.notify(("Treesitter parser install failed: %s"):format(err), vim.log.levels.WARN)
	end
end

function M.update()
	if not M.has_cli() then
		return false
	end

	if vim.fn.exists(":TSUpdate") ~= 2 then
		local ok_manager, manager = pcall(require, "user.plugin_manager")
		if ok_manager and type(manager.is_native_active) == "function" and manager.is_native_active() then
			manager.load("nvim-treesitter")
		end
	end

	if vim.fn.exists(":TSUpdate") == 2 then
		local ok, err = pcall(vim.cmd, "TSUpdate")
		if not ok then
			vim.notify(("Treesitter parser update failed: %s"):format(err), vim.log.levels.WARN)
			return false
		end
		return true
	end

	local ok, treesitter = pcall(require, "nvim-treesitter")
	if ok and type(treesitter.update) == "function" then
		local update_ok, err = pcall(treesitter.update)
		if not update_ok then
			vim.notify(("Treesitter parser update failed: %s"):format(err), vim.log.levels.WARN)
			return false
		end
		return true
	end

	return false
end

function M.setup(opts)
	opts = opts or {}
	local ok, treesitter = pcall(require, "nvim-treesitter")
	if not ok or type(treesitter.setup) ~= "function" then
		local ok_legacy, configs = pcall(require, "nvim-treesitter.configs")
		if ok_legacy then
			configs.setup(opts)
			return
		end
		error(treesitter)
	end

	local setup_opts = {}

	if opts.install_dir then
		setup_opts.install_dir = opts.install_dir
	end
	treesitter.setup(setup_opts)

	local languages = as_list(opts.ensure_installed)
	if opts.auto_install ~= false then
		install_languages(treesitter, languages, opts.install_dir)
	end

	local highlight_enabled = opts.highlight and opts.highlight.enable == true
	local indent_enabled = opts.indent and opts.indent.enable == true
	local indent_disabled = as_set(opts.indent and opts.indent.disable)
	if not highlight_enabled and not indent_enabled then
		return
	end

	vim.api.nvim_create_autocmd("FileType", {
		group = vim.api.nvim_create_augroup("SkylineTreesitter", { clear = true }),
		pattern = languages,
		callback = function(event)
			if vim.b[event.buf].skyline_large_file then
				return
			end
			local filetype = vim.bo[event.buf].filetype
			if highlight_enabled then
				pcall(vim.treesitter.start, event.buf)
			end
			if indent_enabled and not indent_disabled[filetype] then
				vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
			end
		end,
	})
end

return M
